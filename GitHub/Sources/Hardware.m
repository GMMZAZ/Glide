#import "Hardware.h"
#import <Cocoa/Cocoa.h>
#import <AudioToolbox/AudioToolbox.h>
#import <CoreAudio/CoreAudio.h>
#import <dlfcn.h>
#import <stdatomic.h>
#import <fcntl.h>
#import <unistd.h>
#import <errno.h>

// Each connected Chrome profile holds a shared lock. Closing the native
// messaging pipe exits the host and releases its lock, even after a crash.
static NSString *tabsLockPath(void){
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Glide Tabs/active.lock"];
}
void setTabsConnected(bool ready){
    static int fd=-1;
    if(ready && fd<0){
        fd=open(tabsLockPath().fileSystemRepresentation,O_RDONLY|O_CREAT|O_SHLOCK|O_CLOEXEC|O_NOFOLLOW,0600);
    }else if(!ready && fd>=0){
        close(fd);
        fd=-1;
    }
}
bool tabsConnected(void){
    int fd=open(tabsLockPath().fileSystemRepresentation,O_RDWR|O_EXLOCK|O_NONBLOCK|O_CLOEXEC|O_NOFOLLOW);
    if(fd<0)return errno==EWOULDBLOCK;
    close(fd);
    return false;
}

// Private interfaces are resolved at runtime. Unsupported features fail independently.
static void *load(NSString *lib){
    NSString *path=[NSString stringWithFormat:@"/System/Library/PrivateFrameworks/%@.framework/%@",lib,lib];
    return dlopen(path.UTF8String, RTLD_LAZY|RTLD_LOCAL);
}
typedef struct {
    int frame; double time;
    int path, state, finger, hand;
    float x,y,dx,dy, rest[12];
} Touch;
_Static_assert(sizeof(Touch)==96,"Check MT touch ABI");
typedef const void *Device;
typedef void (*Frame)(Device,Touch *,int,double,int);
static CFArrayRef devices;
static Device pad;
static _Atomic(Sample) sendSample;
static void (*stopDevice)(Device);
static void (*unregisterFrame)(Device,Frame);
static void receive(Device device,Touch *t,int n,double time,int frame){
    Sample handler=atomic_load(&sendSample);
    if(!handler)return;
    // Never inspect a second contact. Ignore the entire gesture until release.
    if(n==1 && t && (t->state==3 || t->state==4)){
        handler(1,t->path,t->x,t->y,time);
    }else handler(n>1?2:0,0,0,0,time);
}
void disconnectPad(void){
    atomic_store(&sendSample,NULL);
    if(pad){unregisterFrame(pad,receive);stopDevice(pad);pad=NULL;}
    if(devices){CFRelease(devices);devices=NULL;}
}
bool connectPad(Sample handler){
    disconnectPad();
    static void *lib;
    if(!lib)lib=load(@"MultitouchSupport");
    if(!lib)return false;
    CFArrayRef (*list)(void)=dlsym(lib,"MTDeviceCreateList");
    bool (*internal)(Device)=dlsym(lib,"MTDeviceIsBuiltIn");
    void (*dims)(Device,int*,int*)=dlsym(lib,"MTDeviceGetSensorDimensions");
    void (*reg)(Device,Frame)=dlsym(lib,"MTRegisterContactFrameCallback");
    unregisterFrame=dlsym(lib,"MTUnregisterContactFrameCallback");
    void (*start)(Device,int)=dlsym(lib,"MTDeviceStart");
    bool (*running)(Device)=dlsym(lib,"MTDeviceIsRunning");
    stopDevice=dlsym(lib,"MTDeviceStop");
    if(!list||!internal||!reg||!start||!stopDevice||!unregisterFrame)return false;
    devices=list();
    if(!devices)return false;
    for(int i=0;i<CFArrayGetCount(devices);i++){
        Device d=CFArrayGetValueAtIndex(devices,i);
        int a=0,b=0;
        if(!internal(d))continue;
        if(dims){dims(d,&a,&b);if(a<10||b<10)continue;}
        pad=d;atomic_store(&sendSample,handler);
        reg(pad,receive);start(pad,0);
        if(!running||running(pad))return true;
        break;
    }
    disconnectPad();return false;
}
#ifndef GLIDE_PAD_ONLY
// Same Dock notification as Mission Control's Show Desktop command.
bool toggleDesktop(void){
    void (*send)(CFStringRef,void*)=dlsym(RTLD_DEFAULT,"CoreDockSendNotification");
    if(!send)return false;
    send(CFSTR("com.apple.showdesktop.awake"),NULL);
    return true;
}

typedef struct {bool active, enabled, sun;int mode, schedule[4];uint64_t stamp;bool flag;} NightStatus;
@protocol Controls
-(NSArray*)copyKeyboardBacklightIDs;
-(BOOL)isKeyboardBuiltIn:(uint64_t)k;
-(float)brightnessForKeyboard:(uint64_t)k;
-(BOOL)setBrightness:(float)b forKeyboard:(uint64_t)k;
-(BOOL)getBlueLightStatus:(NightStatus*)status;
-(BOOL)setEnabled:(BOOL)b;
-(BOOL)enabled;
-(BOOL)available;
@end
static id<Controls> keyboard,blue,tone;
static uint64_t kid;
static int (*getScreen)(CGDirectDisplayID,float*);
static int (*setScreen)(CGDirectDisplayID,float);
static void prepare(void){
    static dispatch_once_t once;
    dispatch_once(&once,^{
        void *ds=load(@"DisplayServices");
        if(ds){getScreen=dlsym(ds,"DisplayServicesGetBrightness");setScreen=dlsym(ds,"DisplayServicesSetBrightness");}
        if(!load(@"CoreBrightness"))return;
        keyboard=[NSClassFromString(@"KeyboardBrightnessClient") new];
        blue=[NSClassFromString(@"CBBlueLightClient") new];
        tone=[NSClassFromString(@"CBTrueToneClient") new];
        @try {
            for(NSNumber *k in [keyboard copyKeyboardBacklightIDs]){
                if([keyboard isKeyboardBuiltIn:k.unsignedLongLongValue]){kid=k.unsignedLongLongValue;return;}
            }
            keyboard=nil;
        }@catch(NSException *e){keyboard=nil;}
    });
}
int toggleTone(bool night){
    prepare();
    @try{
        NightStatus s={0};
        if(night){
            if(![blue getBlueLightStatus:&s])return -1;
            return [blue setEnabled:!s.enabled] ? !s.enabled:-1;
        }
        if(![tone available])return -1;
        BOOL value=![tone enabled];
        return [tone setEnabled:value]?value:-1;
    }@catch(NSException *e){return -1;}
}
static CGDirectDisplayID screenID(void){
    CGDirectDisplayID ids[16];uint32_t n=0;
    CGGetActiveDisplayList(16,ids,&n);
    for(int i=0;i<n;i++)if(CGDisplayIsBuiltin(ids[i]))return ids[i];
    return 0;
}
static bool audio(AudioObjectID id,UInt32 selector,UInt32 scope,void *v,bool write){
    AudioObjectPropertyAddress prop={selector,scope,kAudioObjectPropertyElementMain};
    UInt32 size=4;
    return (write?AudioObjectSetPropertyData(id,&prop,0,NULL,size,v):AudioObjectGetPropertyData(id,&prop,0,NULL,&size,v))==0;
}
static AudioObjectID output(void){
    AudioObjectID id=0;
    audio(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice,kAudioObjectPropertyScopeGlobal,&id,false);
    return id;
}
float level(int type){
    prepare();float v=-1;
    if(type==0){
        AudioObjectID dev=output();
        UInt32 muted=0;
        if(!audio(dev,kAudioHardwareServiceDeviceProperty_VirtualMainVolume,kAudioObjectPropertyScopeOutput,&v,false))return -1;
        audio(dev,kAudioDevicePropertyMute,kAudioObjectPropertyScopeOutput,&muted,false);
        if(muted)return 0;
    }else if(type==1){
        CGDirectDisplayID d=screenID();
        if(!d||!getScreen||getScreen(d,&v))return -1;
    }else if(keyboard){
        @try{v=[keyboard brightnessForKeyboard:kid];}@catch(NSException *e){return -1;}
    }
    return isfinite(v)&&v>=0&&v<=1?v:-1;
}
bool setLevel(int type,float value){
    if(!isfinite(value)||value<0||value>1)return false;
    prepare();
    if(type==0){
        AudioObjectID dev=output();
        if(!audio(dev,kAudioHardwareServiceDeviceProperty_VirtualMainVolume,kAudioObjectPropertyScopeOutput,&value,true))return false;
        UInt32 mute=value==0;
        audio(dev,kAudioDevicePropertyMute,kAudioObjectPropertyScopeOutput,&mute,true);
        return true;
    }
    if(type==1){CGDirectDisplayID d=screenID();return d&&setScreen&&!setScreen(d,value);}
    @try{return [keyboard setBrightness:value forKeyboard:kid];}@catch(NSException *e){return false;}
}

#endif
