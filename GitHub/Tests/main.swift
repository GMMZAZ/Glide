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
