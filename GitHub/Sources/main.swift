import SwiftUI

func openAccess(){
    let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String:true] as CFDictionary
    _ = AXIsProcessTrustedWithOptions(options)
    NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
}
var freezeUntil=0.0
var tap:CFMachPort?
func attachTap(){
    guard tap==nil,AXIsProcessTrusted() else{return}
    tap=CGEvent.tapCreate(tap:.cgSessionEventTap,place:.headInsertEventTap,options:.defaultTap,
        eventsOfInterest:1<<CGEventType.mouseMoved.rawValue,callback:{ _,type,event,_ in
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap {CGEvent.tapEnable(tap:tap,enable:true)}
            }else if type == .mouseMoved && ProcessInfo.processInfo.systemUptime < freezeUntil {return nil}
            return Unmanaged.passUnretained(event)
        },userInfo:nil)
    if let tap {
        CFRunLoopAddSource(CFRunLoopGetMain(),CFMachPortCreateRunLoopSource(nil,tap,0),.commonModes)
        CGEvent.tapEnable(tap:tap,enable:true)
    }
}
func detachTap(){
    if let tap {CFMachPortInvalidate(tap)}
    tap=nil;freezeUntil=0
}
final class App:NSObject,NSApplicationDelegate,NSWindowDelegate,NSMenuDelegate {
    let model=Model()
    let commands=Commands()
    var recognizer=Recognizer()
    var window:NSWindow!
    var item:NSStatusItem!
    var tracking=false
    var lastTest=false
    var sleeping=false
    var lastTime=0.0
    var monitoring:Timer?
    var observing=false
    func applicationDidFinishLaunching(_ notification:Notification){
        window=NSWindow(contentRect:.init(x:0,y:0,width:800,height:550),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
        window.title="Glide";window.titleVisibility = .hidden;window.titlebarAppearsTransparent=true
        window.appearance=NSAppearance(named:.darkAqua)
        window.backgroundColor=NSColor(red:0.105,green:0.127,blue:0.157,alpha:1)
        window.isReleasedWhenClosed=false;window.delegate=self
        let view=NSHostingView(rootView:Editor(model:model))
        window.contentView=view;window.setContentSize(view.fittingSize);window.center()
        if CommandLine.arguments.contains("--preview") {
            let check=connectPad { _,_,_,_,_ in }
            model.online=check
            let outputs=Output.list()
            print("Trackpad:",check,"Salidas:",outputs.0.count,"Lecturas válidas:",[0,1,2].map{level(Int32($0)) >= 0})
            disconnectPad()
            window.orderFrontRegardless()
            DispatchQueue.main.asyncAfter(deadline:.now()+0.8){
                view.layoutSubtreeIfNeeded()
                if let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds){
                    view.cacheDisplay(in:view.bounds,to:rep)
                    try? rep.representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:"build/preview.png"))
                }
                NSApp.terminate(nil)
            }
            return
        }
        let menu=NSMenu()
        let edit=NSMenuItem();menu.addItem(edit);edit.submenu=NSMenu(title:"Edición")
        for (s,k,f) in [("Copiar","c",#selector(NSText.copy(_:))),("Cortar","x",#selector(NSText.cut(_:))),("Pegar","v",#selector(NSText.paste(_:))),("Seleccionar todo","a",#selector(NSText.selectAll(_:)))]{
            edit.submenu?.addItem(withTitle:s,action:f,keyEquivalent:k)
        }
        NSApp.mainMenu=menu
        item=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        item.button?.image=NSImage(systemSymbolName:"wind",accessibilityDescription:"Glide")
        item.button?.toolTip="Glide"
        item.button?.font = .monospacedDigitSystemFont(ofSize:13,weight:.medium)
        commands.alarm.onTitle = { [weak self] clock in
            guard let button=self?.item.button else{return}
            button.imagePosition=clock.isEmpty ? .imageOnly:.imageLeading
            button.title=clock.isEmpty ? "":" " + clock
            button.toolTip=clock.isEmpty ? "Glide":"Glide · Temporizador " + clock
        }
        item.menu=NSMenu();item.menu?.delegate=self
        model.change={ [weak self] in self?.restart() }
        let center=NSWorkspace.shared.notificationCenter
        center.addObserver(self,selector:#selector(sleepNow),name:NSWorkspace.willSleepNotification,object:nil)
        center.addObserver(self,selector:#selector(wake),name:NSWorkspace.didWakeNotification,object:nil)
        center.addObserver(self,selector:#selector(sleepNow),name:NSWorkspace.sessionDidResignActiveNotification,object:nil)
        center.addObserver(self,selector:#selector(wake),name:NSWorkspace.sessionDidBecomeActiveNotification,object:nil)
        center.addObserver(self,selector:#selector(changed(_:)),name:NSWorkspace.didActivateApplicationNotification,object:nil)
        if let app=NSWorkspace.shared.frontmostApplication {commands.activated(app)}
        monitoring=Timer.scheduledTimer(withTimeInterval:2,repeats:true){[weak self] _ in
            guard let self else{return}
            let current=AXIsProcessTrusted()
            if self.model.trusted != current {
                self.model.trusted=current
                if current && self.model.online {attachTap()}else{detachTap()}
            }
        }
        restart()
        show()
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool{show();return true}
    @objc func changed(_ n:Notification){
        if let a=n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {commands.activated(a)}
    }
    @objc func sleepNow(){sleeping=true;restart();reference.stop()}
    @objc func wake(){commands.alarm.refresh();sleeping=false;DispatchQueue.main.asyncAfter(deadline:.now()+1){self.restart()}}
    func reset(){
        tracking=false;freezeUntil=0
        commands.finish(false);recognizer=Recognizer();model.point=nil
    }
    func restart(){
        observing=false;reset();disconnectPad();detachTap()
        model.online=false
        if !model.enabled || sleeping {model.test=false;reference.stop();return}
        model.online=connectPad { n,f,x,y,t in
            DispatchQueue.main.async{controller.sample(Int(n),Int(f),Double(x),Double(y),t)}
        }
        observing=model.online
        if observing {attachTap()}
    }
    func sample(_ count:Int,_ finger:Int,_ x:Double,_ y:Double,_ time:Double){
        guard observing else{return}
        if lastTest != model.test {reset();lastTest=model.test}
        if time-lastTime>0.6 && count>0 {reset()}
        lastTime=time
        if model.test {model.point=count==1 ? CGPoint(x:x,y:y):nil}
        let blocked=NSEvent.pressedMouseButtons != 0 || !NSEvent.modifierFlags.intersection([.command,.option,.control,.shift]).isEmpty || rulerPanel != nil
        let n=count==0 ? 0:blocked ? 2:count
        let signal=recognizer.feed(n,finger,x,y,time,width:model.width,
            reserveTop: inTabZone(x,y) && NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.google.Chrome" && tabsConnected(),
            cornerGesture: { zone,_ in model.gesture(zone) }
        ){model.assignments[$0] ?? .off}
        if model.test && count==0 && recognizer.waitingForSecondTap {
            model.hint="Primer toque · Toca otra vez"
        }
        guard let signal else{return}
        if model.test {
            switch signal {
            case let .start(z,a,_),let .fire(z,a):model.hint=z.id+" · "+a.id;haptic()
            case .cancel:model.hint="Gesto cancelado"
            default:break
            }
            return
        }
        switch signal {
        case let .start(_,a,forward):
            tracking=true;commands.start(a,forward)
        case let .move(delta):
            if tracking {commands.move(delta*model.sensitivity)}
        case let .fire(z,a):commands.fire(z,a)
        case .cancel,.finish:
            tracking=false;commands.finish(signal == .finish)
        }
        freezeUntil=tracking ? ProcessInfo.processInfo.systemUptime+0.12:0
    }
    func windowWillClose(_ notification:Notification){model.test=false;reset()}
    func menuNeedsUpdate(_ menu:NSMenu){
        menu.removeAllItems()
        func add(_ name:String,_ sel:Selector){
            menu.addItem(withTitle:name,action:sel,keyEquivalent:"").target=self
        }
        add("Configurar Glide…",#selector(show))
        add(model.enabled ? "Pausar gestos":"Activar gestos",#selector(toggle))
        commands.alarm.appendItems(to:menu)
        if reference.display != nil {add("Quitar referencia",#selector(unpin))}
        if !model.trusted {add("Permitir Accesibilidad…",#selector(permissions))}
        menu.addItem(.separator());add("Salir de Glide",#selector(quit))
    }
    @objc func unpin(){reference.stop()}
    @objc func permissions(){openAccess()}
    @objc func toggle(){model.enabled.toggle()}
    @objc func show(){NSApp.activate(ignoringOtherApps:true);window.makeKeyAndOrderFront(nil)}
    @objc func quit(){NSApp.terminate(nil)}
    func applicationWillTerminate(_ notification:Notification){disconnectPad();detachTap();reference.stop()}
}

let app=NSApplication.shared
let controller=App()
app.setActivationPolicy(.accessory)
app.delegate=controller
app.run()
