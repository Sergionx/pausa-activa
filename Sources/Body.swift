import SwiftUI

// MARK: - Molestias: zonas, qué priorizar, qué evitar y cuándo consultar
// Señales de alarma: NHS (páginas de cada zona, revisadas en diciembre de 2026).
// Qué ejercicio va en cada lista es criterio propio a partir de guías clínicas; ningún estudio probó esta lista.

enum BodyArea: String, CaseIterable, Codable, Identifiable {
    case neck, shoulder, back, wrist, knee, eyes, head
    var id: String { rawValue }

    var name: String {
        switch self {
        case .neck: return "Cuello"
        case .shoulder: return "Hombro"
        case .back: return "Espalda baja"
        case .wrist: return "Muñeca y mano"
        case .knee: return "Rodilla"
        case .eyes: return "Ojos"
        case .head: return "Cabeza"
        }
    }

    var icon: String {
        switch self {
        case .neck: return "person.crop.circle"
        case .shoulder: return "figure.arms.open"
        case .back: return "figure.stand"
        case .wrist: return "hand.raised.fill"
        case .knee: return "figure.walk"
        case .eyes: return "eye.fill"
        case .head: return "brain.head.profile"
        }
    }

    var hasSide: Bool { [.shoulder, .wrist, .knee].contains(self) }

    /// Salen más mientras dura la molestia.
    var prefer: [String] {
        switch self {
        case .neck: return ["scap", "chintuck", "thoracic", "walk"]
        case .shoulder: return ["scap", "thoracic", "walk"]
        case .back: return ["walk", "catcow", "kickback", "breathe", "pbreath"]
        case .wrist: return ["walk", "scap", "calves", "kickback", "soleus"]
        case .knee: return ["kickback", "soleus", "calves", "scap", "wallpush"]
        case .eyes: return ["eyes", "walk", "breathe"]
        case .head: return ["breathe", "scap", "walk"]
        }
    }

    /// Con molestia leve también ayudan; con una fuerte, no.
    var preferMild: [String] {
        switch self {
        case .neck: return ["latraise", "shrug"]
        case .shoulder: return ["wallpush"]
        case .wrist: return ["wrists"]
        case .knee: return ["chairsq"]
        default: return []
        }
    }

    /// Fuerte: no salen. Leve: salen menos y duran menos.
    var avoid: [String] {
        switch self {
        case .neck: return ["shrug", "latraise", "shadow", "standcrunch", "angels"]
        case .shoulder: return ["dips", "deskpush", "wallpush", "deskplank", "sideplank", "angels", "latraise", "shrug", "shadow", "stepjack"]
        case .back: return ["kneeraise", "standcrunch", "burst", "lunge", "shrug", "fig4"]
        case .wrist: return ["deskpush", "wallpush", "dips", "grip", "palm", "shrug", "latraise", "wrists"]
        case .knee: return ["wallsit", "chairsq", "burst", "lunge", "march", "knack", "hipflex"]
        case .eyes: return []
        case .head: return ["burst", "shadow", "wallsit", "grip", "palm", "shrug", "dips"]
        }
    }

    var tip: String {
        switch self {
        case .neck: return "Sigue moviendo el cuello con suavidad. Si es leve, las botellas ayudan, pero con poco peso."
        case .shoulder: return "Muévelo sin forzar. Dejar de usarlo del todo suele empeorarlo."
        case .back: return "Mejor activo que en reposo: camina varias veces al día."
        case .wrist: return "Reduce lo que la irrita y evita agarrar con fuerza o cargar peso."
        case .knee: return "Si sale la sentadilla a la silla, baja solo hasta donde no moleste."
        case .eyes: return "Mira lejos y parpadea despacio varias veces al día."
        case .head: return "Bebe agua, afloja los hombros y descansa de la pantalla."
        }
    }

    /// Semanas sin mejorar a partir de las que conviene consultar.
    var weeks: Int { self == .shoulder || self == .wrist ? 2 : 3 }

    var emergency: [String] {
        switch self {
        case .back: return ["Dolor, hormigueo, debilidad o adormecimiento en ambas piernas",
                            "Pérdida de sensibilidad en los genitales o el ano, o cambios en la función sexual",
                            "Dificultad para orinar, o no controlar la orina o las heces",
                            "Dolor en el pecho",
                            "Empezó tras un accidente grave"]
        case .head: return ["Empezó de golpe y es muy intenso",
                            "Convulsiones",
                            "Debilidad o adormecimiento en la cara o el cuerpo",
                            "Problemas para hablar, caminar, mantener el equilibrio o recordar",
                            "Confusión o mucha somnolencia",
                            "Pérdida de visión",
                            "Fiebre muy alta, cuello rígido, molestia con la luz o manchas en la piel que no se borran al presionar",
                            "Un golpe en la cabeza en los últimos 3 meses"]
        case .eyes: return ["Ojo rojo con cambios en la vista: líneas onduladas, destellos o pérdida de visión",
                            "Ojo rojo y dolor al mirar la luz",
                            "Ojo rojo con dolor de cabeza fuerte y náuseas",
                            "Ojo de un rojo muy oscuro",
                            "Una pupila más grande que la otra",
                            "Un golpe, algo clavado o un producto químico en el ojo"]
        case .neck: return ["Fiebre muy alta con el cuello rígido",
                            "Debilidad en la cara o el cuerpo, o problemas para hablar o caminar"]
        default: return []
        }
    }

    var urgent: [String] {
        switch self {
        case .neck: return ["Hormigueo en el brazo, o el brazo frío"]
        case .shoulder: return ["Dolor súbito o muy fuerte", "No puedes mover el brazo", "Cambió de forma o está muy hinchado",
                                "Hormigueo que no se va, o falta de sensibilidad", "Está frío o caliente al tacto",
                                "Empezó tras una caída o un golpe", "Dolor intenso en ambos hombros", "Fiebre o malestar general"]
        case .back: return ["Fiebre, escalofríos o malestar general", "Dolor intenso que empezó de golpe o empeora rápido"]
        case .wrist: return ["Dolor intenso, o mareo y náuseas por el dolor", "No puedes moverla o sujetar cosas",
                             "Cambió de forma o de color", "Un bulto rojo o caliente que duele mucho",
                             "Perdiste sensibilidad en la mano", "Oíste un chasquido al lesionarte"]
        case .knee: return ["Dolor muy fuerte", "No puedes moverla o apoyar peso", "Muy hinchada o cambió de forma",
                            "Se bloquea, falla o chasquea con dolor", "Fiebre, con la rodilla roja o caliente"]
        case .eyes: return ["Ojo muy rojo y con dolor", "Ojo rojo y usas lentes de contacto"]
        case .head: return ["Problemas de visión o en los ojos", "Vómitos", "Aparece o empeora al toser, agacharte o hacer ejercicio",
                            "Dolor en la mandíbula al comer, o el cuero cabelludo sensible"]
        }
    }

    var link: URL? {
        let p: String
        switch self {
        case .neck: p = "neck-pain"
        case .shoulder: p = "shoulder-pain"
        case .back: p = "back-pain"
        case .wrist: p = "hand-pain/wrist-pain"
        case .knee: p = "knee-pain"
        case .eyes: p = "red-eye"
        case .head: p = "headaches"
        }
        return URL(string: "https://www.nhs.uk/conditions/\(p)/")
    }
}

/// Un episodio, no un diario: empieza, cambia de intensidad y termina.
struct Ache: Codable, Identifiable, Equatable {
    var id = UUID()
    var area: BodyArea
    var side: String? = nil
    var strong: Bool
    var note = ""
    var start = Date()
    var end: Date? = nil
    /// Marcó una señal de alarma: no se propone ejercicio hasta que diga que ya consultó.
    var alarm = false
    var asked = false
    var advised = false
    /// Pausas hechas mientras duró.
    var breaks = 0

    var title: String { area.name + (side.map { " (\($0))" } ?? "") }
    func days(until d: Date = Date()) -> Int {
        let c = Calendar.current
        return max(1, (c.dateComponents([.day], from: c.startOfDay(for: start), to: c.startOfDay(for: end ?? d)).day ?? 0) + 1)
    }
}

// MARK: - Rutinas

struct Routine: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var ids: [String]
    var sec: Int { ids.reduce(0) { $0 + ex($1).sec } }

    static let samples = [
        Routine(name: "Después de comer", ids: ["walk", "soleus"]),
        Routine(name: "Antes de una reunión", ids: ["scap", "breathe"]),
        Routine(name: "Para cerrar el día", ids: ["catcow", "hipflex", "eyes"]),
    ]
}

// MARK: - Fácil / Bien / Difícil: cada ejercicio con su medida

enum Tuning {
    static let range = -2...2
    private static let factor: [Int: Double] = [-2: 0.7, -1: 0.85, 0: 1, 1: 1.15, 2: 1.3]
    private static let rests = ["Descansa", "Recupera", "Relaja"]
    private static let gentle = ["Suave", "Ritmo cómodo", "Cambia", "Suelta"]
    /// Aquí alargar no hace el ejercicio más difícil.
    private static let fixed: Set<String> = ["walk", "walkthink", "eyes", "wrists", "shake"]

    private static func isWork(_ s: Step) -> Bool {
        s.sec >= 20 && !(rests + gentle).contains { s.label.hasPrefix($0) }
    }

    static func canTune(_ e: Exercise) -> Bool { !fixed.contains(e.id) && e.steps.contains(where: isWork) }

    static func label(_ level: Int) -> String {
        switch level {
        case ..<(-1): return "Mucho más corto"
        case -1: return "Más corto"
        case 0: return "Normal"
        case 1: return "Más largo"
        default: return "Mucho más largo"
        }
    }

    static func apply(_ e: Exercise, level: Int) -> Exercise {
        let l = min(range.upperBound, max(range.lowerBound, level))
        guard l != 0, canTune(e), let f = factor[l] else { return e }
        let steps = e.steps.map { s -> Step in
            if isWork(s) {
                var sec = Int((Double(s.sec) * f / 5).rounded()) * 5
                if sec == s.sec { sec += l > 0 ? 5 : -5 }
                let k = Double(sec) / Double(s.sec)
                return Step(relabel(s.label, k), sec, scale: k)
            }
            // Si cuesta, también más descanso.
            if l < 0 && rests.contains(where: { s.label.hasPrefix($0) }) { return Step(s.label, s.sec + 5 * -l) }
            return s
        }
        return Exercise(e.id, e.name, e.goals, k: e.k, seat: e.seat, e.how, steps)
    }

    static func reps(_ n: Int, _ k: Double) -> Int { max(1, Int((Double(n) * k).rounded())) }

    /// "12 repeticiones · serie 1 de 2" → "10 repeticiones · serie 1 de 2"
    private static func relabel(_ s: String, _ k: Double) -> String {
        let p = s.split(separator: " ", maxSplits: 1)
        guard p.count == 2, let n = Int(p[0]), p[1].hasPrefix("repeticiones") else { return s }
        return "\(reps(n, k)) \(p[1])"
    }
}
