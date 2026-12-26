#import <Cocoa/Cocoa.h>
#import <unistd.h>
#import "Hardware.h"
#import "Swipe.h"
#import "Origin.h"

static int channel;
static double sensitivity=1.6;
static Swipe swipe;
static double coastUntil;
static bool focused;
static bool connected;
static unsigned generation;

static void sendMessage(const char *json){
    uint32_t len=(uint32_t)strlen(json);
    if(write(channel,&len,4)!=4 || write(channel,json,len)!=len) _exit(0);
}

// Chrome frames each JSON message with a 32-bit native-endian length.
// Read on a background queue, apply the setting on the gesture queue.
static void readSettings(void){
    uint32_t length;
    unsigned char buffer[256];
    while(fread(&length,sizeof(length),1,stdin)==1){
        if(!length || length>sizeof(buffer) || fread(buffer,1,length,stdin)!=length)break;
        @autoreleasepool {
            NSData *data=[NSData dataWithBytes:buffer length:length];
            id request=[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
            if(![request isKindOfClass:NSDictionary.class])continue;
            NSNumber *number=request[@"sensitivity"];
            if(![number isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)number)==CFBooleanGetTypeID())continue;
            double value=number.doubleValue;
            if(!isfinite(value) || value<0.5 || value>3.0)continue;
            dispatch_async(dispatch_get_main_queue(),^{
                sensitivity=value;
                NSData *reply=[NSJSONSerialization dataWithJSONObject:@{@"sensitivity":@(value)} options:0 error:NULL];
                sendMessage([[NSString alloc] initWithData:reply encoding:NSUTF8StringEncoding].UTF8String);
            });
        }
    }
    _exit(0);
}

static void brake(void){
    if(coastUntil>NSProcessInfo.processInfo.systemUptime)sendMessage("{\"brake\":true}");
    coastUntil=0;
}

static void sample(int count,int path,float x,float y,double time){
    dispatch_async(dispatch_get_main_queue(),^{
        if(!connected)return;
        if(!focused){
            // A gesture that started in another app belongs to that app until lift.
            swipe=(Swipe){.blocked=count>0};
            return;
        }
        bool released=NSEvent.pressedMouseButtons==0;
        if(count>0 && coastUntil>0)brake();
        if(count==0 && released){
            int extra=momentum(&swipe,time);
            if(extra){
                char payload[32];
                snprintf(payload,sizeof(payload),"{\"coast\":%d}",extra);
                sendMessage(payload);
                coastUntil=NSProcessInfo.processInfo.systemUptime+1.0;
            }
        }
        int direction=step(&swipe,count,path,x,y,time,released,sensitivity);
        if(direction){
            sendMessage(direction>0 ? "{\"step\":1}" : "{\"step\":-1}");
        }
    });
}
static void checkFocus(void){
    bool active=[NSWorkspace.sharedWorkspace.frontmostApplication.bundleIdentifier isEqualToString:@"com.google.Chrome"];
    if(active==focused)return;
    brake();
    focused=active;
    swipe=(Swipe){.blocked=swipe.started || swipe.blocked};
}
static void start(void){
    generation++;
    connected=false;
    swipe=(Swipe){0};
    connected=connectPad(sample);
    setTabsConnected(connected);
    checkFocus();
    sendMessage(connected?"{\"state\":\"ready\"}":"{\"state\":\"unavailable\"}");
}
int main(int argc,char **argv){
    @autoreleasepool{
        if(argc<2 || strcmp(argv[1],ORIGIN)!=0)return 1;
        // Keep any private framework debug output away from Chrome's binary protocol.
        channel=dup(STDOUT_FILENO);
        if(channel<0 || !freopen("/dev/null","w",stdout))return 2;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
            readSettings();
        });
        NSNotificationCenter *center=NSWorkspace.sharedWorkspace.notificationCenter;
        [center addObserverForName:NSWorkspaceDidActivateApplicationNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){checkFocus();}];
        [center addObserverForName:NSWorkspaceWillSleepNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){
            brake();generation++;connected=false;setTabsConnected(false);disconnectPad();
        }];
        [center addObserverForName:NSWorkspaceDidWakeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){
            unsigned token=++generation;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC),dispatch_get_main_queue(),^{if(token==generation)start();});
        }];
        start();
        CFRunLoopRun();
    }
}
