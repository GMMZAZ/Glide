import Foundation

enum Zone: String, CaseIterable, Identifiable {
    case left = "Izquierda", right = "Derecha", top = "Superior", bottom = "Inferior"
    case nw = "Arriba izquierda", ne = "Arriba derecha", sw = "Abajo izquierda", se = "Abajo derecha"
    var id: String { rawValue }
    var horizontal: Bool { self == .top || self == .bottom }
    var corner: Bool { !horizontal && self != .left && self != .right }
    var gesture: String { corner ? "Un dedo" : horizontal ? "Desliza ← →" : "Desliza ↓ ↑" }
    var initial: Action {
        switch self {
        case .nw: return .launcher
        case .left: return .volume
        case .right: return .brightness
        case .bottom: return .apps
        default: return .off
        }
    }
}

enum Action: String, CaseIterable, Identifiable {
    case volume = "Volumen", brightness = "Brillo", apps = "Aplicaciones"
    case keyboard = "Luz del teclado", seek = "Recorrer vídeo o audio", speed = "Velocidad del vídeo"
    case scroll = "Scroll horizontal", zoom = "Zoom de lectura", outputs = "Salida de audio"
    case timer = "Temporizador", resize = "Tamaño de ventana", opacity = "Referencia translúcida"
    case lock = "Bloquear pantalla", launcher = "Mostrar todas las apps", night = "Night Shift", tone = "True Tone"
    case note = "Nota rápida", clipboard = "App de portapapeles", color = "Cuentagotas HEX"
    case ruler = "Regla de pantalla", focus = "Concentración", hide = "Ocultar app"
    case minimize = "Minimizar ventana", desktop = "Mostrar escritorio", close = "Cerrar pestaña"
    case duplicate = "Duplicar pestaña", back = "Página anterior", shortcut = "Atajo de Apple", off = "Sin acción"
    var id: String { rawValue }
    var instant: Bool { Self.allCases.firstIndex(of:self)! >= Self.allCases.firstIndex(of:.lock)! }
    var symbol: String {
        switch self {
        case .volume: return "speaker.wave.2.fill"
        case .brightness: return "sun.max.fill"
        case .keyboard: return "keyboard"
        case .apps: return "square.grid.2x2.fill"
        case .seek: return "forward.end.fill"
        case .speed: return "speedometer"
        case .scroll: return "arrow.left.and.right"
        case .zoom: return "textformat.size"
        case .outputs: return "hifispeaker"
        case .timer: return "timer"
        case .resize: return "arrow.up.left.and.arrow.down.right"
        case .opacity: return "square.on.square.dashed"
        case .launcher: return "square.grid.3x3.fill"
        case .lock: return "lock.fill"
        case .night: return "moon.stars.fill"
        case .tone: return "circle.lefthalf.filled"
        case .note: return "note.text"
        case .clipboard: return "doc.on.clipboard"
        case .color: return "eyedropper"
        case .ruler: return "ruler"
        case .focus: return "moon.fill"
        case .hide: return "eye.slash"
        case .minimize: return "minus.rectangle"
        case .desktop: return "desktopcomputer"
        case .close: return "xmark.square"
        case .duplicate: return "plus.square.on.square"
        case .back: return "chevron.left"
        case .shortcut: return "command"
        case .off: return "minus"
        }
    }
    var help: String {
        switch self {
        case .volume: return "Ajusta la salida de audio actual."
        case .brightness: return "Regula la pantalla integrada. Mínimo del 3 %."
        case .keyboard: return "Ajusta la luz del teclado integrado."
        case .apps: return "Recorre las apps abiertas. Suelta para activar la elegida."
        case .seek: return "Envía flechas ← → al reproductor activo. Haz clic antes en el vídeo."
        case .speed: return "Envía < y > al vídeo de YouTube enfocado."
        case .scroll: return "Desplaza lateralmente el contenido bajo el puntero."
        case .zoom: return "Envía ⌘− y ⌘+ a la aplicación activa."
        case .outputs: return "Elige un dispositivo de salida conectado. Suelta para cambiar."
        case .timer: return "Elige hasta 60 min y suelta para iniciar. Desde la barra de menús puedes pausar, sumar 5 min y elegir el sonido."
        case .resize: return "Amplía o reduce la ventana activa desde la esquina inferior derecha."
        case .opacity: return "Fija una copia en vivo de la ventana activa. Requiere grabación de pantalla. Sube al 100 % para quitarla."
        case .launcher: return "Abre la vista de todas las aplicaciones."
        case .lock: return "Bloquea el Mac. Solo disponible en las esquinas."
        case .night,.tone: return "Alterna este ajuste en equipos compatibles."
        case .note: return "Abre una nota rápida con Fn + Q."
        case .clipboard: return "Elige una app instalada, por ejemplo Maccy o Paste."
        case .color: return "Selecciona un color para copiar su valor HEX en sRGB."
        case .ruler: return "Arrastra para medir en cm sobre la pantalla. Suelta para copiar ancho, alto y diagonal. Un clic cancela."
        case .focus: return "Indica el nombre de un atajo que alterne No molestar u otro modo."
        case .hide: return "Oculta la aplicación activa."
        case .minimize: return "Minimiza la ventana activa."
        case .desktop: return "Usa el atajo de macOS para mostrar el escritorio (⌘F3)."
        case .close: return "Cierra la pestaña del navegador activo. Solo en esquinas."
        case .duplicate: return "Abre la URL actual en una nueva pestaña de Chrome. Requiere Automatización."
        case .back: return "Vuelve a la página anterior del navegador."
        case .shortcut: return "Escribe el nombre exacto de un atajo de la app Atajos."
        case .off: return "Esta zona queda libre para los gestos normales."
        }
    }
    func allowed(_ zone: Zone) -> Bool {
        if zone.corner { return instant }
        return self != .lock && self != .close && self != .launcher
    }
}

struct CornerGesture: Equatable {
    var doubleTap: Bool
    var tenths: Int = 7
    static func initial(_ action:Action) -> Self { Self(doubleTap:action == .launcher) }
}

enum Signal: Equatable {
    case start(Zone, Action, Bool), move(Double), fire(Zone, Action), finish, cancel
}

struct Recognizer {
    private var blocked = false
    private var path: Int?
    private var origin = (0.0,0.0)
    private var startTime = 0.0
    private var previous = 0.0
    private var selection: (Zone, Action)?
    private var moving = false
    var waitingForSecondTap:Bool { tap != nil }
    private var gesture = CornerGesture.initial(.off)
    private var tap: (zone: Zone, action: Action, lifted: Double, x: Double, y: Double)?

    mutating func feed(_ n:Int, _ finger:Int, _ x:Double, _ y:Double, _ time:Double,
                       width:Double, reserveTop: @autoclosure () -> Bool = false,
                       cornerGesture:(Zone,Action)->CornerGesture = { _,a in .initial(a) },
                       action:(Zone)->Action) -> Signal? {
        if n == 0 {
            // The trackpad can send several empty frames between two taps.
            if path == nil && !blocked { return nil }
            let previousTap = tap
            let mode = gesture
            let candidate = selection
            let point = origin
            let began = startTime
            let duration = time-began
            let blockedOnLift = blocked
            let clean = (0...0.36).contains(duration)
            let result: Signal? = moving ? .finish : nil
            self = Recognizer()
            if !blockedOnLift, let (zone, kind) = candidate, zone.corner, action(zone) == kind,
               cornerGesture(zone,kind) == mode {
                if !mode.doubleTap {
                    return duration >= Double(mode.tenths)/10 ? .fire(zone,kind) : nil
                }
                guard clean else { return nil }
                if let first = previousTap, first.zone == zone, first.action == kind,
                   (0...0.50).contains(began-first.lifted),
                   hypot(first.x-point.0,first.y-point.1) <= 0.125 {
                    return .fire(zone,kind)
                }
                tap = (zone,kind,time,point.0,point.1)
            }
            return result
        }
        guard !blocked else { return nil }
        guard n == 1, x.isFinite, y.isFinite, (-0.05...1.05).contains(x),
              (-0.05...1.05).contains(y), path == nil || path == finger else {
            blocked = true
            if moving { moving = false; return .cancel }
            return nil
        }
        if path == nil {
            path = finger
            let l = x <= width, r = x >= 1-width, b = y <= width, t = y >= 1-width
            var candidates: [Zone] = []
            let corner: Zone = y >= 0.5 ? (x < 0.5 ? .nw:.ne) : (x < 0.5 ? .sw:.se)
            // Taps need a fingertip-sized target even with very narrow slider bands.
            gesture = cornerGesture(corner,action(corner))
            let size = gesture.doubleTap || gesture.tenths == 0 ? max(0.13,width) : width
            if min(x,1-x) <= size && min(y,1-y) <= size { candidates.append(corner) }
            if l || r { candidates.append(l ? .left:.right) }
            if t || b { candidates.append(t ? .top:.bottom) }
            for zone in candidates where action(zone) != .off {
                // Leave selection empty until lift, even if Chrome loses focus.
                if zone == .top && reserveTop() { break }
                selection = (zone,action(zone)); break
            }
            origin = (x,y); startTime = time
            return nil
        }
        guard let (zone,kind) = selection else { return nil }
        let dx = x-origin.0, dy = y-origin.1
        let travel = zone.horizontal ? dx:dy, drift = zone.horizontal ? dy:dx
        if zone.corner {
            guard action(zone) == kind, cornerGesture(zone,kind) == gesture else { blocked=true; return nil }
            let tapping = gesture.doubleTap || gesture.tenths == 0
            if hypot(dx,dy) > (tapping ? 0.055 : 0.032) { blocked = true; return nil }
            if tapping { return nil }
            if time-startTime >= Double(gesture.tenths)/10 { blocked = true; return .fire(zone,kind) }
        } else if !moving {
            if abs(drift) > 0.045 { blocked = true; return nil }
            if abs(travel) >= (kind.instant ? 0.12:0.038) && abs(travel) > abs(drift)*1.5 {
                if kind.instant { blocked = true; return .fire(zone,kind) }
                moving = true; previous = travel
                return .start(zone,kind,travel>0)
            }
        } else {
            let delta = travel-previous
            previous = travel
            return .move(delta)
        }
        return nil
    }
}
