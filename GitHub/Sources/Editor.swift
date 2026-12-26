import SwiftUI
import UniformTypeIdentifiers

let mint = Color(red:0.41,green:0.93,blue:0.79)
let ink = Color(red:0.065,green:0.077,blue:0.095)
let lilac = Color(red:0.71,green:0.68,blue:1)
let sky = Color(red:0.46,green:0.76,blue:1)
extension Zone {
    var tint:Color {
        switch self {
        case .left:return mint
        case .right:return Color(red:1,green:0.76,blue:0.4)
        case .top:return sky
        case .bottom:return lilac
        default:return Color(red:1,green:0.64,blue:0.75)
        }
    }
}

final class Model:ObservableObject {
    @Published var zone=Zone.top; @Published var arg=""; @Published var confirm=false
    @Published var assignments:[Zone:Action] = [:]
    @Published private var gestures:[Zone:CornerGesture] = [:]
    func gesture(_ z:Zone) -> CornerGesture {
        gestures[z] ?? .initial(assignments[z] ?? .off)
    }
    func configure(_ z:Zone,_ g:CornerGesture?) {
        gestures[z]=g
        let key="gesture."+z.id
        if let g { prefs.set(["double":g.doubleTap,"tenths":g.tenths],forKey:key) }
        else { prefs.removeObject(forKey:key) }
    }
    @Published var online=false
    @Published var enabled = !prefs.bool(forKey:"paused") { didSet {prefs.set(!enabled,forKey:"paused");change?()} }
    @Published var width = prefs.double(forKey:"width")==0 ? 0.1 : prefs.double(forKey:"width") {didSet{prefs.set(width,forKey:"width")}}
    @Published var sensitivity = prefs.double(forKey:"gain")==0 ? 1 : prefs.double(forKey:"gain") {didSet{prefs.set(sensitivity,forKey:"gain")}}
    @Published var trusted=AXIsProcessTrusted()
    @Published var test=false
    @Published var point:CGPoint?
    @Published var hint="Desliza por un borde"
    @Published var haptics = !prefs.bool(forKey:"noHaptics") {didSet{prefs.set(!haptics,forKey:"noHaptics")}}
    var change:(()->Void)?
    init(){
        for z in Zone.allCases {
            let saved = prefs.string(forKey:z.id)
            let a = saved.flatMap(Action.init(rawValue:)) ?? (saved == nil ? z.initial : .off)
            if let saved, Action(rawValue:saved) == nil {prefs.set(Action.off.id,forKey:z.id)}
            assignments[z] = a.allowed(z) ? a:z.initial
            if z.corner, let info=prefs.dictionary(forKey:"gesture."+z.id),
               let double=info["double"] as? Bool, let time=info["tenths"] as? Int, (0...20).contains(time) {
                gestures[z]=CornerGesture(doubleTap:double,tenths:time)
            }
        }
    }
    func set(_ a:Action,_ z:Zone){
        assignments[z]=a;prefs.set(a.id,forKey:z.id)
    }
    func reset(){
        for z in Zone.allCases {set(z.initial,z); if z.corner {configure(z,nil)}}
        width=0.1;sensitivity=1;haptics=true
    }
}
struct Editor:View {
    @ObservedObject var model:Model
    var zone:Zone { get { model.zone } nonmutating set { model.zone = newValue } }
    var arg:String { get { model.arg } nonmutating set { model.arg = newValue } }
    var action:Action {model.assignments[zone] ?? .off}
    var body:some View {
        VStack(spacing:21){
            HStack(spacing:12){
                Image(systemName:"wind").font(.system(size:25,weight:.semibold)).foregroundStyle(ink)
                    .frame(width:44,height:44).background(mint.gradient,in:RoundedRectangle(cornerRadius:13))
                Text("Glide").font(.system(size:26,weight:.bold,design:.rounded))
                Spacer()
                Circle().fill(model.enabled && model.online ? mint:.orange).frame(width:7,height:7)
                Text(!model.enabled ? "En pausa":model.online ? "Activo":"Sin conexión")
                if model.enabled && !model.online {Button("Reintentar"){model.change?()}}
                Toggle("Activo",isOn:$model.enabled).labelsHidden().toggleStyle(.switch).tint(mint)
            }
            HStack(alignment:.top,spacing:22){
                VStack(spacing:14){
                    HStack{
                        Text("Tu trackpad").font(.headline)
                        Spacer()
                        Button(model.test ? "Salir de prueba":"Probar gestos"){model.test.toggle()}
                            .disabled(!model.enabled || !model.online)
                    }
                    trackpad
                    Text(model.test ? "Modo de prueba · No se ejecutan acciones":"Selecciona un borde o una esquina para editarlo.")
                        .font(.callout).foregroundStyle(model.test ? mint:.secondary)
                }.frame(width:412)
                inspector
            }
            Divider()
            HStack(spacing:25){
                slider("Ancho de borde",$model.width,0.05...0.18,"\(Int(round(model.width*100))) %")
                slider("Sensibilidad",$model.sensitivity,0.5...2,String(format:"%.1f×",model.sensitivity))
                Toggle("Vibración",isOn:$model.haptics).toggleStyle(.switch).tint(mint).controlSize(.small)
            }
            HStack{
                if !model.trusted {
                    Button("Dar acceso"){openAccess()}
                    Text("Accesibilidad permite usar atajos e inmovilizar el cursor.").foregroundStyle(.secondary)
                } else {
                    Label("Accesibilidad activada",systemImage:"checkmark.circle").foregroundStyle(mint)
                }
                Spacer()
                Button("Restablecer"){model.confirm=true}.buttonStyle(.plain).foregroundStyle(.secondary)
            }.font(.callout)
        }.padding(26).frame(width:800)
        .background(LinearGradient(colors:[Color(red:0.105,green:0.127,blue:0.157),ink],startPoint:.topLeading,endPoint:.bottomTrailing))
        .preferredColorScheme(.dark)
        .onAppear{arg=argument(zone,action)}
        .alert("¿Restablecer las asignaciones y los ajustes de movimiento?",isPresented:$model.confirm){
            Button("Restablecer"){model.reset();arg=argument(zone,action)}
            Button("Cancelar",role:.cancel){}
        }
    }
    func slider(_ label:String,_ binding:Binding<Double>,_ range:ClosedRange<Double>,_ value:String)->some View {
        VStack(spacing:4){
            HStack{Text(label);Spacer();Text(value).monospacedDigit().foregroundStyle(mint)}
            Slider(value:binding,in:range).tint(mint).controlSize(.small)
        }
    }
    var trackpad:some View {
        let w=412.0,h=255.0
        let band=max(36,model.width*h+14)
        return ZStack{
            RoundedRectangle(cornerRadius:24).fill(.white.opacity(0.055))
                .overlay(RoundedRectangle(cornerRadius:24).stroke(.white.opacity(0.25)))
            VStack(spacing:8){
                Image(systemName:model.test ? "hand.draw":"wind").font(.system(size:27))
                Text(model.test ? model.hint:"Un dedo").font(.system(size:14,weight:.medium))
                if !model.test {Text("Selecciona una zona para ver el gesto").font(.caption)}
            }.foregroundStyle(model.test ? mint:Color.white.opacity(0.54)).frame(width:235)
            ForEach(Zone.allCases){z in
                let l = z == .left || z == .nw || z == .sw
                let t = z == .top || z == .ne || z == .nw
                let a=model.assignments[z] ?? .off
                let horizontal=z.horizontal
                Button{
                    zone=z;arg=argument(z,a)
                }label:{
                    HStack(spacing:6){
                        Image(systemName:a == .off && z.corner ? "plus":a.symbol)
                        if !z.corner {Text(a.id).lineLimit(1).minimumScaleFactor(0.65)}
                    }
                    .font(.system(size:13,weight:.semibold))
                    .foregroundStyle(zone==z ? ink:a == .off ? .gray:z.tint)
                    .frame(width:z.corner ? band:horizontal ? w-2*band-28:h-2*band-28,height:band)
                    .background(zone==z ? z.tint:a == .off ? .white.opacity(0.045):z.tint.opacity(0.13),in:RoundedRectangle(cornerRadius:13))
                    .rotationEffect(.degrees(z.corner || horizontal ? 0:l ? -90:90))
                }.buttonStyle(.plain).help(z.id+" · "+a.id)
                .position(x:horizontal ? w/2:l ? band/2+9:w-band/2-9,
                          y:(!horizontal && !z.corner) ? h/2:t ? band/2+9:h-band/2-9)
            }
            if model.test,let p=model.point {
                Circle().fill(.white).frame(width:13,height:13).shadow(color:mint,radius:5)
                    .position(x:p.x*w,y:(1-p.y)*h).allowsHitTesting(false)
            }
        }.frame(width:w,height:h)
    }
    var cornerControls:some View {
        let g=model.gesture(zone)
        return VStack(spacing:7){
            Picker("Activación",selection:Binding(get:{g.doubleTap},set:{ value in
                model.configure(zone,CornerGesture(doubleTap:value,tenths:g.tenths))
            })){
                Text("Un toque").tag(false)
                Text("Doble toque").tag(true)
            }.pickerStyle(.segmented).labelsHidden()
            if g.doubleTap {
                Text("Hasta 0,5 s entre toques, sin hacer clic.").font(.callout).foregroundStyle(.secondary)
            } else {
                HStack {
                    Text("Mantener")
                    Slider(value:Binding(get:{Double(g.tenths)},set:{ value in
                        model.configure(zone,CornerGesture(doubleTap:false,tenths:Int(value.rounded())))
                    }),in:0...20,step:1).tint(zone.tint).controlSize(.small).accessibilityLabel("Duración del toque")
                    Text(g.tenths==0 ? "Al soltar":"\(g.tenths/10),\(g.tenths%10) s")
                        .monospacedDigit().frame(width:58,alignment:.trailing)
                }.font(.callout)
            }
        }
    }
    var inspector:some View {
        VStack(alignment:.leading,spacing:zone.corner ? 8:13){
            Label(zone.corner ? "ESQUINA":"BORDE",systemImage:"slider.horizontal.3")
                .font(.system(size:11,weight:.bold)).tracking(1.3).foregroundStyle(zone.tint)
            Text(zone.id).font(.system(size:23,weight:.semibold,design:.rounded))
            if !zone.corner { Text(zone.gesture + (action.instant ? " · una vez":"")).foregroundStyle(.secondary) }
            Menu {
                ForEach([false,true],id:\.self){instant in
                    Section(instant ? "Acciones rápidas":"Controles deslizantes"){
                        ForEach(Action.allCases.filter{$0.allowed(zone) && $0.instant==instant && $0 != .off}){a in
                            option(a)
                        }
                    }
                }
                Divider()
                option(.off)
            }label:{Label(action.id,systemImage:action.symbol).frame(maxWidth:.infinity,alignment:.leading)}
            .menuStyle(.borderedButton).controlSize(.large)
            if zone.corner && action != .off { cornerControls }
            Text(action.help).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            if action == .shortcut || action == .focus {
                TextField("Nombre del atajo",text:Binding(get:{arg},set:{v in
                    arg=v;prefs.set(v,forKey:"arg.\(zone.id).\(action.id)")
                }))
                Button("Abrir Atajos"){NSWorkspace.shared.open(URL(fileURLWithPath:"/System/Applications/Shortcuts.app"))}
            }
            if action == .clipboard {
                Button(arg.isEmpty ? "Elegir aplicación…":URL(fileURLWithPath:arg).lastPathComponent){
                    let picker=NSOpenPanel()
                    picker.allowedContentTypes=[.application]
                    picker.directoryURL=URL(fileURLWithPath:"/Applications")
                    if picker.runModal() == .OK,let url=picker.url {
                        arg=url.path;prefs.set(arg,forKey:"arg.\(zone.id).\(action.id)")
                    }
                }
            }
            if action == .opacity { Button("Quitar referencia"){reference.stop()} }
            Spacer(minLength:0)
            if action != zone.initial || (zone.corner && model.gesture(zone) != .initial(zone.initial)) {
                Button("Recuperar valor inicial"){model.set(zone.initial,zone);if zone.corner {model.configure(zone,nil)};arg=argument(zone,zone.initial)}
                    .buttonStyle(.plain).foregroundStyle(zone.tint)
            }
        }.padding(19).frame(maxWidth:.infinity,alignment:.leading).frame(height:330)
            .background(.white.opacity(0.055),in:RoundedRectangle(cornerRadius:21))
    }
    func option(_ a:Action)->some View {
        Button{model.set(a,zone);arg=argument(zone,a)}label:{
            Label(a.id,systemImage:action==a ? "checkmark":a.symbol)
        }
    }
}
