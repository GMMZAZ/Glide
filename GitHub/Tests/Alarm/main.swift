import Cocoa
// Exercise the real run loop without making a sound or using the user's settings.
let prefs = UserDefaults(suiteName:"local.Glide.Test.\(UUID().uuidString)")!
class NSSound {
    static var count = 0
    static func beep(){ count += 1 }
    init?(contentsOf:URL,byReference:Bool){}
    func play()->Bool{Self.count += 1;return true}
    func stop(){}
}
func hud(_ label:String,_ icon:NSImage?,_ seconds:Double){}
let clock = Alarm()
var seen=[String]()
clock.onTitle={seen.append($0)}
clock.set(seconds:1.25)
RunLoop.main.run(until: Date().addingTimeInterval(0.55))
precondition(seen==["00:02","00:01"])
clock.pauseOrResume()
clock.addFive()
precondition(seen.last=="Ⅱ 05:01")
clock.cancel()
RunLoop.main.run(until: Date().addingTimeInterval(0.9))
precondition(seen.last=="" && NSSound.count==0)
clock.set(seconds:0.2)
RunLoop.main.run(until: Date().addingTimeInterval(0.55))
precondition(seen.last=="" && NSSound.count==1 && clock.countdown == .idle)
print("OK: actualizaciones de la barra, pausa, +5, cancelación y una sola alarma")
