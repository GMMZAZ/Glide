import Cocoa
import CoreAudio
import Carbon.HIToolbox

let prefs = UserDefaults.standard
func argument(_ z: Zone,_ a: Action) -> String {
    prefs.string(forKey:"arg.\(z.id).\(a.id)") ?? (a == .focus ? "Glide · Concentración":"")
}
func haptic() {
    if !prefs.bool(forKey:"noHaptics") { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime:.now) }
}

struct Output {
    let name:String
    let id:AudioDeviceID
    static var target = AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyDefaultOutputDevice,mScope:kAudioObjectPropertyScopeGlobal,mElement:0)
    static func list() -> ([Output],Int) {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var prop = target, selected:UInt32 = 0, bytes:UInt32 = 4
        AudioObjectGetPropertyData(system,&prop,0,nil,&bytes,&selected)
        prop.mSelector = kAudioHardwarePropertyDevices
        guard AudioObjectGetPropertyDataSize(system,&prop,0,nil,&bytes)==0,bytes>0 else {return ([],0)}
        var ids = [AudioDeviceID](repeating:0,count:Int(bytes)/4)
        guard AudioObjectGetPropertyData(system,&prop,0,nil,&bytes,&ids)==0 else {return ([],0)}
        var devices:[Output] = []
        for id in ids {
            var stream = AudioObjectPropertyAddress(mSelector:kAudioDevicePropertyStreams,mScope:kAudioDevicePropertyScopeOutput,mElement:0)
            guard AudioObjectGetPropertyDataSize(id,&stream,0,nil,&bytes)==0,bytes>0 else {continue}
            var title = target
            title.mSelector = kAudioObjectPropertyName
            var value:Unmanaged<CFString>?
            bytes = UInt32(MemoryLayout.size(ofValue:value))
            if AudioObjectGetPropertyData(id,&title,0,nil,&bytes,&value)==0,let value {
                devices.append(Output(name:value.takeRetainedValue() as String,id:id))
            }
        }
        return (devices,devices.firstIndex{$0.id==selected} ?? 0)
    }
    func select() -> Bool {
        var prop = Self.target, device = id
        return AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject),&prop,0,nil,4,&device)==0
    }
}

func sendKey(_ key: Int, _ flags:CGEventFlags = []) {
    guard AXIsProcessTrusted() else { hud("Activa Accesibilidad para Glide"); return }
    for down in [true,false] {
        let e = CGEvent(keyboardEventSource:nil,virtualKey:CGKeyCode(key),keyDown:down)
        e?.flags = flags
        e?.post(tap:.cghidEventTap)
    }
}

// Determine the physical key for punctuation on Spanish and other layouts.
func sendCharacter(_ character:String, command:Bool=false) {
    let input = TISCopyCurrentKeyboardLayoutInputSource().takeRetainedValue()
    if let raw = TISGetInputSourceProperty(input,kTISPropertyUnicodeKeyLayoutData) {
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue()
        let ptr = UnsafeRawPointer(CFDataGetBytePtr(data)!).assumingMemoryBound(to:UCKeyboardLayout.self)
        for shift in [false,true] {
            for code in UInt16(0)...50 {
                var state:UInt32=0, len=0, chars=[UniChar](repeating:0,count:4)
                let err = UCKeyTranslate(ptr,code,UInt16(kUCKeyActionDown),shift ? 2:0,UInt32(LMGetKbdType()),1,&state,4,&len,&chars)
                if err==0 && String(utf16CodeUnits:chars,count:len)==character {
                    var flags:CGEventFlags = command ? .maskCommand:[]
                    if shift { flags.insert(.maskShift) }
                    sendKey(Int(code),flags);return
                }
            }
        }
    }
    hud("Tecla no disponible · "+character)
}

func activeWindow() -> AXUIElement? {
    guard AXIsProcessTrusted(), let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier else {return nil}
    var ref:CFTypeRef?
    guard AXUIElementCopyAttributeValue(AXUIElementCreateApplication(pid),kAXFocusedWindowAttribute as CFString,&ref) == .success, let ref else {return nil}
    return (ref as! AXUIElement)
}
func resizeWindow(_ amount:Double) -> Bool {
    var ref:CFTypeRef?, size = CGSize.zero
    guard let win=activeWindow(),AXUIElementCopyAttributeValue(win,kAXSizeAttribute as CFString,&ref) == .success,
          let ref, AXValueGetValue(ref as! AXValue,.cgSize,&size) else {return false}
    let bounds = NSScreen.main?.visibleFrame.size ?? CGSize(width:2000,height:1200)
    size.width = min(bounds.width,max(280,size.width+amount*900))
    size.height = min(bounds.height,max(180,size.height+amount*600))
    guard let v = AXValueCreate(.cgSize,&size) else {return false}
    return AXUIElementSetAttributeValue(win,kAXSizeAttribute as CFString,v) == .success
}

func runShortcut(_ name:String) {
    guard !name.isEmpty else {hud("Escribe el nombre del atajo en Glide");return}
    let process = Process()
    process.executableURL = URL(fileURLWithPath:"/usr/bin/shortcuts")
    process.arguments = ["run",name]
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = FileHandle.nullDevice
    process.terminationHandler = { p in
        if p.terminationStatus != 0 {DispatchQueue.main.async{hud("Revisa el atajo «"+name+"»")}}
    }
    do{try process.run()}catch{hud("No se pudo ejecutar Atajos")}
}

let browsers = ["com.google.Chrome","com.apple.Safari","org.mozilla.firefox","com.microsoft.edgemac","com.brave.Browser"]
var frontID:String {NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""}
func browserOK() -> Bool {
    if browsers.contains(frontID) {return true}
    hud("Abre un navegador compatible");return false
}

final class Commands {
    var action = Action.off
    var value = 0.0, sum = 0.0
    var apps:[NSRunningApplication]=[], devices:[Output]=[]
    var selection:BoundedSelection?
    var appOrder:[pid_t]=[]
    var lastMark=0
    let alarm=Alarm()
    var target:pid_t?
    var sampler:NSColorSampler?
    var recent:[pid_t]=[]
    func activated(_ app:NSRunningApplication){
        if app.activationPolicy == .regular {
            recent.removeAll{$0==app.processIdentifier}
            recent.insert(app.processIdentifier,at:0)
            recent = Array(recent.prefix(64))
        }
    }
    func start(_ a:Action,_ forward:Bool) {
        action=a; sum=0; selection=nil; value=0
        target=NSWorkspace.shared.frontmostApplication?.processIdentifier
        switch a {
        case .volume,.brightness,.keyboard:
            value = Double(level(a == .volume ? 0:a == .brightness ? 1:2))
            if value<0 {fail(); return}
            lastMark=Int(value*20)
        case .apps:
            apps = NSWorkspace.shared.runningApplications.filter{$0.activationPolicy == .regular && !$0.isTerminated}
                .sorted{ (recent.firstIndex(of:$0.processIdentifier) ?? 100) < (recent.firstIndex(of:$1.processIdentifier) ?? 100) }
            let running=Dictionary(uniqueKeysWithValues:apps.map{($0.processIdentifier,$0)})
            appOrder=stableOrder(appOrder,available:apps.map{$0.processIdentifier})
            apps=appOrder.compactMap{running[$0]}
            guard apps.count>1 else {fail();return}
            let active=apps.firstIndex(where:{$0.processIdentifier==target}) ?? 0
            selection=BoundedSelection(count:apps.count,origin:active,forward:forward)
        case .outputs:
            let (outputs,active)=Output.list()
            devices=outputs
            guard !devices.isEmpty else {fail();return}
            selection=BoundedSelection(count:devices.count,origin:active,forward:forward)
        case .timer: value = min(60,round(alarm.countdown.remaining(at:Date())/60))
        case .opacity: reference.denied=false;value = reference.alpha
        case .speed: if !browserOK(){action = .off;return}
        default: break
        }
        if selection?.origin != selection?.index || selection == nil {haptic()}
        display()
    }
    func display(){
        if let selection {
            let index=selection.index
            let name=action == .apps ? (apps[index].localizedName ?? "App") : devices[index].name
            hud("\(name)   ·   \(index+1)/\(selection.count)", action == .apps ? apps[index].icon:nil)
            return
        }
        switch action {
        case .volume,.brightness,.keyboard,.opacity: hud("\(action.id)   \(Int(round(value*100))) %")
        case .timer: hud(value.rounded()<=0 ? "Sin temporizador":"\(Int(value.rounded())) min")
        default: break
        }
    }
    func fail(){
        hud(action.id + " · No disponible");action = .off
    }
    func move(_ delta:Double) {
        guard action != .off else{return}
        if action != .apps && NSWorkspace.shared.frontmostApplication?.processIdentifier != target {action = .off;return}
        if selection != nil {
            if selection?.move(delta) == true {haptic();display()}
            return
        }
        sum += delta
        switch action {
        case .volume,.brightness,.keyboard,.opacity:
            let minimum = action == .brightness ? 0.03:action == .opacity ? 0.1:0
            value=min(1,max(minimum,value+delta*1.35))
            if action == .opacity {
                if reference.denied {action = .off;return}
                reference.update(value)
                if value==1 {hud("Referencia retirada");action = .off;return}
            }
            else if !setLevel(action == .volume ? 0:action == .brightness ? 1:2,Float(value)){fail();return}
            if Int(value*20) != lastMark {haptic();lastMark=Int(value*20)}
            display()
        case .timer:
            let before=value.rounded()
            value=min(60,max(0,value+delta*75))
            if before != value.rounded(){haptic();display()}
        case .scroll:
            guard AXIsProcessTrusted() else {fail();return}
            let pixels = Int(sum*1500)
            if pixels != 0 {
                CGEvent(scrollWheelEvent2Source:nil,units:.pixel,wheelCount:2,wheel1:0,wheel2:Int32(-pixels),wheel3:0)?.post(tap:.cghidEventTap)
                sum -= Double(pixels)/1500
            }
        case .resize:
            if abs(sum)>0.004 { if !resizeWindow(sum){fail()};sum=0 }
        default:
            let step = action == .seek ? 0.055 : 0.092
            guard abs(sum)>=step else{return}
            let forward=sum>0, direction=forward ? 1:-1
            sum -= Double(direction)*step
            switch action {
            case .zoom: sendCharacter(forward ? "+":"-",command:true)
            case .seek,.speed:
                guard AXIsProcessTrusted() else {fail();return}
                if action == .speed && !browsers.contains(frontID) {fail();return}
                if focusedEditor(){hud("Selecciona el reproductor");action = .off;return}
                if action == .speed {sendCharacter(forward ? ">":"<")}
                else {sendKey(forward ? kVK_RightArrow:kVK_LeftArrow)}
            default:break
            }
            haptic();display()
        }
    }
    func focusedEditor()->Bool {
        var field:CFTypeRef?,role:CFTypeRef?
        guard AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(),kAXFocusedUIElementAttribute as CFString,&field) == .success,let field else{return false}
        AXUIElementCopyAttributeValue(field as! AXUIElement,kAXRoleAttribute as CFString,&role)
        return ["AXTextField","AXTextArea","AXComboBox"].contains(role as? String ?? "")
    }
    func finish(_ commit:Bool){
        defer { action = .off; selection=nil; apps=[]; devices=[] }
        guard commit else{return}
        if let selection {
            guard selection.index != selection.origin else {return}
            if action == .apps { _ = apps[selection.index].activate(options:[]) }
            else if action == .outputs && !devices[selection.index].select(){fail()}
            return
        }
        switch action {
        case .timer:
            let seconds = value.rounded()*60
            alarm.set(seconds:seconds)
            if seconds>0 {
                hud("Temporizador · \(Int(seconds/60)) min")
            }else{hud("Temporizador cancelado")}
        default: break
        }
    }
    func fire(_ z:Zone,_ a:Action) {
        let arg=argument(z,a)
        haptic()
        switch a {
        case .launcher:
            let candidates = ["/System/Applications/Apps.app", "/System/Applications/Launchpad.app"]
            guard let path = candidates.first(where: { FileManager.default.fileExists(atPath:$0) }) else {
                hud("Lanzador de apps no disponible")
                return
            }
            NSWorkspace.shared.openApplication(at:URL(fileURLWithPath:path),configuration:.init()) { _,error in
                if error != nil { DispatchQueue.main.async { hud("No se pudo abrir el lanzador") } }
            }
        case .lock: sendKey(kVK_ANSI_Q,[.maskControl,.maskCommand])
        case .tone,.night:
            let state=toggleTone(a == .night)
            hud(a.id + (state<0 ? " · No disponible":state==1 ? " · Sí":" · No"))
        case .note: sendKey(kVK_ANSI_Q,.maskSecondaryFn)
        case .clipboard:
            guard !arg.isEmpty,FileManager.default.fileExists(atPath:arg) else{hud("Elige la app en Glide");return}
            NSWorkspace.shared.open(URL(fileURLWithPath:arg))
        case .color:
            sampler=NSColorSampler()
            sampler?.show { [weak self] picked in
                self?.sampler=nil
                guard let color=picked?.usingColorSpace(.sRGB) else{return}
                let hex = "#"+[color.redComponent,color.greenComponent,color.blueComponent].map{String(format:"%02X",Int(round($0*255)))}.joined()
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(hex,forType:.string);hud("Copiado · "+hex)
            }
        case .ruler: showRuler()
        case .focus,.shortcut: runShortcut(arg)
        case .hide: _ = NSWorkspace.shared.frontmostApplication?.hide()
        case .minimize: sendKey(kVK_ANSI_M,.maskCommand)
        case .desktop:
            if !toggleDesktop() { hud("Mostrar escritorio no disponible") }
        case .close: if browserOK(){ sendKey(kVK_ANSI_W,.maskCommand) }
        case .back: if browserOK(){ sendKey(kVK_LeftArrow,.maskCommand) }
        case .duplicate:
            guard frontID=="com.google.Chrome" else {hud("Abre Google Chrome");return}
            var error:NSDictionary?
            NSAppleScript(source:"tell application \"Google Chrome\" to tell front window to make new tab with properties {URL:(URL of active tab)}")?.executeAndReturnError(&error)
            if error != nil {hud("Revisa Automatización para Chrome")}
        default:break
        }
    }
}
