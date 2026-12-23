import Cocoa

final class Alarm:NSObject {
    private(set) var countdown = Countdown.idle
    private var tick:Timer?
    private var player:NSSound?
    private var title = ""
    var onTitle: ((String)->Void)?
    var onFinish: ()->Void = { hud("Tiempo cumplido",nil,5) }
    private let directory = URL(fileURLWithPath:"/System/Library/Sounds")
    private lazy var sounds:[String] = {
        let names = (try? FileManager.default.contentsOfDirectory(at:directory,includingPropertiesForKeys:nil)) ?? []
        return names.filter{$0.pathExtension=="aiff"}.map{$0.deletingPathExtension().lastPathComponent}.sorted()
    }()
    private var choice:String { prefs.string(forKey:"alarmSound") ?? "" }

    func set(seconds:TimeInterval) {
        countdown = seconds > 0 ? .running(until:Date().addingTimeInterval(seconds)) : .idle
        refresh()
    }

    func refresh() {
        tick?.invalidate()
        tick=nil
        let now=Date()
        let ended=countdown.expire(at:now)
        let nextTitle=countdown.title(at:now)
        if title != nextTitle {
            title=nextTitle
            onTitle?(title)
        }
        if ended {
            play()
            onFinish()
        }
        guard case .running = countdown else {return}
        // Schedule the next change of the displayed second, including during menu tracking.
        let left=countdown.remaining(at:now)
        let interval=max(0.01,left-ceil(left)+1)
        let timer=Timer(timeInterval:interval,repeats:false){[weak self] _ in self?.refresh()}
        tick=timer
        RunLoop.main.add(timer,forMode:.common)
    }

    @objc func pauseOrResume(){
        countdown.togglePause(at:Date())
        refresh()
    }
    @objc func addFive(){
        refresh()
        countdown.extend()
        refresh()
    }
    @objc func cancel(){set(seconds:0)}
    @objc private func choose(_ sender:NSMenuItem){
        guard let name=sender.representedObject as? String else{return}
        prefs.set(name,forKey:"alarmSound")
        play()
    }
    @objc private func play(){
        player?.stop()
        guard sounds.contains(choice),
              let sound=NSSound(contentsOf:directory.appendingPathComponent(choice+".aiff"),byReference:false) else {
            NSSound.beep()
            return
        }
        player=sound
        if !sound.play(){ NSSound.beep() }
    }

    func appendItems(to menu:NSMenu) {
        refresh()
        menu.addItem(.separator())
        if countdown != .idle {
            let pause=countdown.isPaused
            menu.addItem(withTitle:pause ? "Reanudar temporizador":"Pausar temporizador",action:#selector(pauseOrResume),keyEquivalent:"").target=self
            menu.addItem(withTitle:"Añadir 5 minutos",action:#selector(addFive),keyEquivalent:"").target=self
            menu.addItem(withTitle:"Cancelar temporizador",action:#selector(cancel),keyEquivalent:"").target=self
        }
        let item=menu.addItem(withTitle:"Sonido del temporizador",action:nil,keyEquivalent:"")
        let list=NSMenu()
        item.submenu=list
        let selected=sounds.contains(choice) ? choice:""
        for name in [""]+sounds {
            let entry=list.addItem(withTitle:name.isEmpty ? "Alerta del sistema":name,action:#selector(choose(_:)),keyEquivalent:"")
            entry.representedObject=name
            entry.target=self
            entry.state = selected==name ? .on:.off
        }
        list.addItem(.separator())
        list.addItem(withTitle:"Escuchar sonido actual",action:#selector(play),keyEquivalent:"").target=self
    }
}
