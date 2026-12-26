import Foundation
precondition(Zone.top.initial == .off && Action(rawValue:"Pestañas") == nil)
var r = Recognizer()
func sample(_ x:Double,_ y:Double,_ count:Int=1,_ t:Double=0) -> Signal? {
    r.feed(count,4,x,y,t,width:0.1){ $0 == .nw ? .lock : ($0 == .top ? .timer : $0.initial) }
}
func lift(){ _ = sample(0,0,0) }
precondition(sample(0.5,0.5)==nil && sample(0.02,0.6)==nil && sample(0.02,0.8)==nil)
lift()
for (x,y,u,v,z) in [(0.01,0.5,0.01,0.6,Zone.left),(0.96,0.4,0.96,0.3,.right),(0.6,0.96,0.5,0.96,.top),(0.4,0.02,0.7,0.03,.bottom)] {
    precondition(sample(x,y)==nil && sample(u,v) == .start(z,z == .top ? .timer:z.initial,z.horizontal ? u>x:v>y))
    precondition(sample(0,0,0) == .finish)
}
_ = sample(0.02,0.94)
precondition(sample(0.02,0.94,1,0.5)==nil && sample(0.02,0.94,1,0.8) == .fire(.nw,.lock))
precondition(sample(0.02,0.94,1,1.1)==nil)
lift()
_ = sample(0.99,0.4); _ = sample(0.99,0.5)
precondition(sample(0.99,0.5,2) == .cancel && sample(0.99,0.7)==nil)
lift()
_ = sample(0.01,0.5)
precondition(sample(0.2,0.5)==nil && sample(0.22,0.7)==nil)
print("OK: 4 bordes, centro, esquinas, bloqueo lateral y cancelación multitáctil")
for z in Zone.allCases {
    precondition(z.initial.allowed(z))
    precondition(Action.lock.allowed(z)==z.corner && Action.close.allowed(z)==z.corner)
}
var one = Recognizer()
for (x,expected) in [(0.3,false),(0.37,false),(0.5,true),(0.7,false)] {
    let v=one.feed(1,1,x,0.96,1,width:0.1){_ in .shortcut}
    precondition((v == .fire(.top,.shortcut)) == expected)
}
var bad = Recognizer()
precondition(bad.feed(1,1,Double.nan,0.4,1,width:0.1){$0.initial} == nil)
precondition(bad.feed(1,1,0.0,0.6,2,width:0.1){$0.initial} == nil)
print("OK: acciones seguras, disparo único y muestras inválidas. Catálogo de \(Action.allCases.count-1) acciones.")

let start = Date(timeIntervalSinceReferenceDate:5000)
var clock = Countdown.running(until:start.addingTimeInterval(60))
precondition(clock.title(at:start)=="01:00")
clock.togglePause(at:start.addingTimeInterval(1.25))
precondition(clock.isPaused && clock.remaining(at:start.addingTimeInterval(500))==58.75)
clock.extend()
precondition(clock.isPaused && clock.title(at:start)=="Ⅱ 05:59")
clock.togglePause(at:start.addingTimeInterval(550))
clock.extend()
precondition(clock.title(at:start.addingTimeInterval(550))=="10:59")
precondition(!clock.expire(at:start.addingTimeInterval(1208.74)))
precondition(clock.expire(at:start.addingTimeInterval(1208.75)))
precondition(!clock.expire(at:start.addingTimeInterval(1210)) && clock.title(at:start)=="")
let m = Measurement(from:CGPoint(x:6,y:1),to:CGPoint(x:3,y:5))
precondition(m.text=="3 × 4 pt · Diagonal 5 pt")
precondition(Measurement(from:CGPoint(x:0,y:0),to:CGPoint(x:0,y:0)).distance==0)
print("OK: pausa, ampliación, reanudación, aviso único y cálculo de distancias")

let ordered=stableOrder([3,1,2],available:[2,3,1])
precondition(ordered == [3,1,2])
precondition(stableOrder(ordered,available:[4,1,3]) == [3,1,4])
for n in [1,2,3,12] {
    var right=BoundedSelection(count:n,origin:n-1,forward:true)
    var left=BoundedSelection(count:n,origin:0,forward:false)
    for delta in [0.05,0.12,0.55,0.003] {
        precondition(!right.move(delta) && right.index==n-1)
        precondition(!left.move(-delta) && left.index==0)
    }
    if n>1 {
        precondition(right.move(-0.093) && right.index==n-2)
        precondition(left.move(0.093) && left.index==1)
        var selected=BoundedSelection(count:n,origin:0,forward:true)
        precondition(selected.index==1)
        _=selected.move(2)
        precondition(selected.index==n-1)
        _=selected.move(-2)
        precondition(selected.index==0)
    }
}
print("OK: extremos, inversión tras exceso de recorrido, orden entre gestos y dispositivo único")

func checkCorner(_ z:Zone,_ x:Double,_ y:Double){
    var detector=Recognizer()
    func touch(_ t:Double,_ n:Int=1,_ dx:Double=0)->Signal?{
        detector.feed(n,1,x+dx,y,t,width:0.18){$0 == z ? .launcher : .off}
    }
    precondition(touch(0)==nil && touch(0.08,0)==nil)
    precondition(touch(0.10,0)==nil && touch(0.2)==nil)
    precondition(touch(0.28,0) == .fire(z,.launcher))
    precondition(touch(0.3,0)==nil && touch(0.4)==nil && touch(0.5,0)==nil)
    precondition(touch(1.05)==nil && touch(1.1,0)==nil)
    precondition(touch(1.2)==nil && touch(2.0)==nil && touch(2.1,0)==nil)
    precondition(touch(2.2)==nil && touch(2.3,0)==nil)
    precondition(touch(2.4)==nil && touch(2.45,2)==nil && touch(2.5,0)==nil)
    precondition(touch(2.6)==nil && touch(2.7,0)==nil)
    precondition(touch(2.8)==nil && touch(2.85,1,0.08)==nil && touch(2.9,0)==nil)
}
checkCorner(.nw,0.07,0.93)
checkCorner(.ne,0.93,0.93)
checkCorner(.sw,0.07,0.07)
checkCorner(.se,0.93,0.07)
precondition(Zone.nw.initial == .launcher && !Action.launcher.allowed(.top))
print("OK: doble toque en las cuatro esquinas, tiempos, arrastre, segundo dedo y triple toque")

var relaxed=Recognizer()
func pad(_ t:Double,_ n:Int,_ x:Double=0.1,_ y:Double=0.9)->Signal? {
    relaxed.feed(n,1,x,y,t,width:0.05){$0.initial}
}
precondition(pad(0,1)==nil && pad(0.2,1,0.14)==nil && pad(0.3,0)==nil)
precondition(relaxed.waitingForSecondTap)
precondition(pad(0.77,1,0.025,0.98)==nil && pad(0.92,0) == .fire(.nw,.launcher))
precondition(pad(1,1)==nil && pad(1.1,0)==nil && pad(1.7,1)==nil && pad(1.8,0)==nil)
precondition(pad(2,1,0.25)==nil && pad(2.1,0)==nil && !relaxed.waitingForSecondTap)
print("OK: borde al 5 %, separación entre toques, deriva, pausa y zona exterior")

// A swipe beginning in the shared area must never start a second action,
// even if it leaves the area or the reader disconnects before lift.
var shared = Recognizer()
var checks = 0
func reserve(_ active:Bool) -> Bool { checks += 1; return active }
func topSwipe(_ x:Double,_ active:Bool,_ n:Int=1,_ y:Double=0.98) -> Signal? {
    shared.feed(n,1,x,y,0,width:0.05,reserveTop:reserve(active)){
        $0 == .top ? .keyboard : $0.initial
    }
}
for dx in [-0.1,0.1] {
    precondition(topSwipe(0.5,true) == nil)
    precondition(topSwipe(0.5+dx,false) == nil && topSwipe(0.5+4*dx,false) == nil)
    precondition(topSwipe(0,false,0) == nil)
    precondition(topSwipe(0.5,false) == nil)
    precondition(topSwipe(0.5+dx,false) == .start(.top,.keyboard,dx>0))
    precondition(topSwipe(0,false,0) == .finish)
}
precondition(topSwipe(0.02,true,1,0.4) == nil)
precondition(topSwipe(0.02,true,1,0.5) == .start(.left,.volume,true))
precondition(topSwipe(0,true,0) == .finish && checks == 4)
print("OK: Glide Tabs tiene prioridad hasta soltar, luz al pausar y laterales independientes")

let cmScale=RulerScale(points:CGSize(width:1500,height:1000),millimeters:CGSize(width:300,height:200))!
let cm=Measurement(from:CGPoint(x:150,y:0),to:CGPoint(x:0,y:200),scale:cmScale)
precondition(cm.text=="3,00 × 4,00 cm · Diagonal 5,00 cm")
let mac=RulerScale(points:CGSize(width:1470,height:956),millimeters:CGSize(width:290.568089,height:188.96809))!
let full=Measurement(from:CGPoint(x:0,y:0),to:CGPoint(x:1470,y:956),scale:mac)
precondition(full.text=="29,06 × 18,90 cm · Diagonal 34,66 cm")
let rotated=RulerScale(points:CGSize(width:1000,height:1500),millimeters:CGSize(width:300,height:200))!
precondition(rotated.x==cmScale.x && rotated.y==cmScale.y)
precondition(RulerScale(points:CGSize(width:1000,height:1500),millimeters:CGSize(width:0,height:0)) == nil)
print("OK: centímetros, pantalla integrada, rotación y monitor sin datos físicos")

func configurableCorner(_ z:Zone,_ a:Action,_ x:Double,_ y:Double){
    var detector=Recognizer()
    var setting=CornerGesture(doubleTap:false,tenths:0)
    func touch(_ t:Double,_ n:Int=1,_ offset:Double=0)->Signal?{
        detector.feed(n,1,x+offset,y,t,width:0.05,cornerGesture:{_,_ in setting}){$0 == z ? a:.off}
    }
    precondition(touch(0)==nil && touch(0.06,0) == .fire(z,a))
    precondition(touch(1)==nil && touch(1.05,1,0.07)==nil && touch(1.1,0)==nil)
    for ticks in 1...20 {
        setting.tenths=ticks
        let threshold=Double(ticks)/10
        precondition(touch(0)==nil && touch(threshold-0.01,0)==nil)
        precondition(touch(0)==nil && touch(threshold) == .fire(z,a))
        precondition(touch(threshold+0.1)==nil && touch(threshold+0.2,0)==nil)
    }
    setting.doubleTap=true
    precondition(touch(0)==nil && touch(0.1,0)==nil && detector.waitingForSecondTap)
    precondition(touch(0.2)==nil && touch(0.3,0) == .fire(z,a))
    precondition(touch(1)==nil && touch(1.1,2)==nil && touch(1.2,0)==nil && !detector.waitingForSecondTap)
}
configurableCorner(.nw,.launcher,0.02,0.98)
configurableCorner(.ne,.desktop,0.98,0.98)
configurableCorner(.sw,.hide,0.02,0.02)
configurableCorner(.se,.close,0.98,0.02)
print("OK: toque al soltar, 20 duraciones, doble toque y cancelación en cada esquina")
