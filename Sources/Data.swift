import SwiftUI

// MARK: - Colores

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255)
    }
    static let pTeal = Color(hex: 0x0d7680)
    static let pClaret = Color(hex: 0x990f3d)
}

// MARK: - Objetivos

enum Goal: String, CaseIterable, Codable, Identifiable {
    case cardio, metab, core, chest, neck, legs, pelvic, mobility, mind

    var id: String { rawValue }

    var name: String {
        switch self {
        case .cardio: return "Cardiovascular"
        case .metab: return "Calorías y glucosa"
        case .core: return "Abdominales y core"
        case .chest: return "Pecho y brazos"
        case .neck: return "Cuello y hombros"
        case .legs: return "Piernas y glúteos"
        case .pelvic: return "Suelo pélvico"
        case .mobility: return "Movilidad"
        case .mind: return "Mente y ojos"
        }
    }

    var detail: String {
        switch self {
        case .cardio: return "Presión arterial y capacidad aeróbica"
        case .metab: return "Gasto energético y azúcar después de comer"
        case .core: return "Fuerza y estabilidad del tronco"
        case .chest: return "Empuje del tren superior"
        case .neck: return "Postura y dolor típico de oficina"
        case .legs: return "Fuerza del tren inferior"
        case .pelvic: return "Control y continencia, para todos"
        case .mobility: return "Cadera, espalda y muñecas"
        case .mind: return "Estrés, energía, creatividad y vista"
        }
    }

    var color: Color {
        switch self {
        case .cardio: return Color(hex: 0x990f3d)
        case .metab: return Color(hex: 0xb83c0c)
        case .core: return Color(hex: 0x0d7680)
        case .chest: return Color(hex: 0x2f5bd3)
        case .neck: return Color(hex: 0x8a5a00)
        case .legs: return Color(hex: 0x5c6f12)
        case .pelvic: return Color(hex: 0xb8327a)
        case .mobility: return Color(hex: 0x57606f)
        case .mind: return Color(hex: 0x6b4fbf)
        }
    }

    var symbol: String {
        switch self {
        case .cardio: return "heart.fill"
        case .metab: return "flame.fill"
        case .core: return "figure.core.training"
        case .chest: return "dumbbell.fill"
        case .neck: return "figure.stand"
        case .legs: return "figure.step.training"
        case .pelvic: return "circle.circle.fill"
        case .mobility: return "figure.flexibility"
        case .mind: return "figure.mind.and.body"
        }
    }

    var science: String {
        switch self {
        case .cardio: return "Los ejercicios isométricos (sentadilla en pared, plancha, apretón de manos) fueron los que más bajaron la presión en reposo en un análisis de 270 ensayos: unos 8/4 mmHg. Las pausas cortas e intensas repartidas en el día mejoran la capacidad aeróbica de adultos inactivos (certeza moderada)."
        case .metab: return "Moverse 2 minutos cada 20–30 minutos baja la glucosa y la insulina después de comer. Levantarse de la silla 10 veces cada 20 minutos subió el gasto energético un 17 %. El soleus pushup sentado es prometedor, pero viene de un solo laboratorio."
        case .core: return "Fortalece y estabiliza el tronco, pero no esperes que queme la grasa abdominal por sí solo: 6 semanas de abdominales no la redujeron. Para eso cuentan el gasto total y la dieta."
        case .chest: return "En hombres activos, hacer más de 40 flexiones se asoció con mucho menos riesgo cardiovascular a 10 años que hacer menos de 10. Es una asociación, no una prueba de causa."
        case .neck: return "Dos minutos diarios de fuerza con progresión (bandas o botellas) redujeron de forma clínica el dolor de cuello y hombros en 10 semanas. Fortalecer funciona mejor que solo estirar."
        case .legs: return "Repartir la fuerza en mini series a lo largo del día da resultados parecidos a una sesión entera, y se disfruta más. En trabajadoras de oficina mejoró la masa muscular."
        case .pelvic: return "Entrenar el suelo pélvico cura o mejora la incontinencia de esfuerzo y la mixta en mujeres (evidencia sólida, Cochrane) y también se usa en hombres. Conviene combinar contracciones lentas, rápidas, coordinadas con el movimiento y relajación."
        case .mobility: return "Hay menos evidencia directa. Sirve para la comodidad y para romper la postura sentada; el dolor responde mejor a la fuerza que al estiramiento solo."
        case .mind: return "Las micropausas suben la energía y bajan la fatiga (efecto pequeño). Respirar a unas 6 por minuto reduce estrés y ansiedad. Caminar duplicó las ideas creativas. Para la vista, mirar lejos con recordatorios alivió la sequedad ocular, aunque otro estudio no vio efecto."
        }
    }

    var links: [(String, String)] {
        switch self {
        case .cardio: return [("Edwards 2023, BJSM", "https://bjsm.bmj.com/content/bjsports/57/20/1317.full.pdf"),
                              ("Exercise snacks, BJSM 2025", "https://research.birmingham.ac.uk/en/publications/effect-of-exercise-snacks-on-fitness-and-cardiometabolic-health-i/")]
        case .metab: return [("Metaanálisis 2021", "https://pmc.ncbi.nlm.nih.gov/articles/PMC8343076"),
                             ("Sentadillas a la silla", "https://pubmed.ncbi.nlm.nih.gov/30058957/"),
                             ("Soleus pushup", "https://stories.uh.edu/2022-soleus-pushup/")]
        case .core: return [("Grasa localizada (NSCA)", "https://www.nsca.com/contentassets/60c4deb55cd640549806ed8f3f170b9e/trainertips_spot-reduction.pdf"),
                            ("Activación muscular", "https://pmc.ncbi.nlm.nih.gov/articles/PMC4922527")]
        case .chest: return [("Yang 2019, JAMA", "https://pmc.ncbi.nlm.nih.gov/articles/PMC6484614")]
        case .neck: return [("Andersen 2011, Pain", "https://research.regionh.dk/da/publications/effectiveness-of-small-daily-amounts-of-progressive-resistance-tr/"),
                            ("Metaanálisis 2024", "https://pubmed.ncbi.nlm.nih.gov/38219373/")]
        case .legs: return [("Snacks de fuerza en oficina", "https://pmc.ncbi.nlm.nih.gov/articles/PMC10877054")]
        case .pelvic: return [("Cochrane, mujeres", "https://pmc.ncbi.nlm.nih.gov/articles/6428911"),
                              ("Cochrane 2024, enfoques", "https://pubmed.ncbi.nlm.nih.gov/39704322/")]
        case .mobility: return [("Cochrane, pausas en el trabajo", "https://www.cochrane.org/CD012886/OCCHEALTH_work-breaks-preventing-musculoskeletal-symptoms-and-disorders-healthy-workers")]
        case .mind: return [("Micropausas 2022", "https://pmc.ncbi.nlm.nih.gov/articles/PMC9432722/"),
                            ("Respiración 2023", "https://pmc.ncbi.nlm.nih.gov/articles/PMC9828383/"),
                            ("Caminar y creatividad", "https://news.stanford.edu/stories/2014/04/walking-vs-sitting-042414"),
                            ("Regla 20-20-20", "https://pubmed.ncbi.nlm.nih.gov/35963776/")]
        }
    }
}

// MARK: - Ejercicios

struct Step {
    let label: String
    let sec: Int
    /// Cuánto cambia respecto a la medida normal; ajusta las repeticiones al mismo ritmo.
    let scale: Double
    init(_ label: String, _ sec: Int, scale: Double = 1) { self.label = label; self.sec = sec; self.scale = scale }
}

struct Exercise: Identifiable {
    let id: String
    let name: String
    let goals: [Goal]
    let k: Int          // intensidad 1–3
    let seat: Bool      // discreto, sentado
    let how: String
    let steps: [Step]
    var sec: Int { steps.reduce(0) { $0 + $1.sec } }
    /// Se apoya en una silla que no debe moverse.
    var needsFixedChair: Bool { id == "dips" }
    /// Pictograma (SF Symbol) para reconocer el ejercicio de un vistazo.
    var icon: String { EXERCISE_ICONS[id] ?? goals[0].symbol }

    init(_ id: String, _ name: String, _ goals: [Goal], k: Int, seat: Bool = false, _ how: String, _ steps: [Step]) {
        self.id = id; self.name = name; self.goals = goals; self.k = k; self.seat = seat; self.how = how; self.steps = steps
    }
}

func sets(_ label: String, _ n: Int, _ work: Int, _ rest: Int) -> [Step] {
    var out: [Step] = []
    for i in 0..<n {
        out.append(Step("\(label) · serie \(i + 1) de \(n)", work))
        if i < n - 1 { out.append(Step("Descansa", rest)) }
    }
    return out
}

func rep(_ n: Int, _ a: [Step]) -> [Step] {
    Array(repeating: a, count: n).flatMap { $0 }
}

let EXERCISES: [Exercise] = [
    Exercise("wallsit", "Sentadilla isométrica en pared", [.cardio, .legs], k: 2,
             "Espalda apoyada en la pared, baja hasta que las rodillas queden cerca de 90° (menos si molesta). Respira normal: no aguantes el aire.",
             sets("Mantén", 2, 40, 20)),
    Exercise("grip", "Apretón isométrico de manos", [.cardio], k: 1, seat: true,
             "Aprieta una pelota antiestrés, una toalla enrollada o tu puño contra la otra palma, a un 30–40 % de tu fuerza. Respira con calma.",
             [Step("Mano derecha", 45), Step("Suelta", 15), Step("Mano izquierda", 45), Step("Suelta", 15), Step("Mano derecha", 45), Step("Mano izquierda", 45)]),
    Exercise("march", "Marcha con rodillas altas", [.cardio, .metab], k: 2,
             "En tu sitio, sube las rodillas a la altura de la cadera y mueve los brazos. Sin saltos y sin ruido.",
             [Step("Ritmo cómodo", 30), Step("Rápido", 30), Step("Ritmo cómodo", 30), Step("Rápido", 30)]),
    Exercise("shadow", "Boxeo de sombra", [.cardio, .metab, .chest], k: 3,
             "Pies a la anchura de los hombros y rodillas sueltas. Golpes rectos alternos y rápidos, cubriéndote la cara al volver.",
             rep(4, [Step("Golpes rápidos", 20), Step("Suave", 10)])),
    Exercise("stepjack", "Jumping jacks sin salto", [.cardio, .metab], k: 2,
             "Da un paso al lado mientras subes los brazos por encima de la cabeza; vuelve y cambia de lado. Silencioso y cabe en 1 m.",
             [Step("Paso lateral con brazos", 45), Step("Más rápido", 30), Step("Suave", 15)]),
    Exercise("burst", "Ráfaga: sentadilla y puntillas", [.cardio, .metab, .legs], k: 3,
             "Sentadilla rápida y, al subir, ponte de puntillas. Lo más rápido que puedas con buena técnica. Es tu ráfaga intensa del día.",
             rep(3, [Step("A tope", 20), Step("Recupera", 20)])),
    Exercise("chairsq", "Sentadillas a la silla", [.metab, .legs], k: 2,
             "Siéntate y levántate a ritmo constante, sin usar las manos si puedes. Si la silla tiene ruedas, frénala contra el escritorio.",
             sets("10 repeticiones", 3, 30, 15)),
    Exercise("soleus", "Bombeo de gemelos sentado", [.metab], k: 1, seat: true,
             "Sentado, pies planos y rodillas a 90°. Sube el talón despacio con la punta del pie en el suelo y bájalo. Ritmo continuo, sin llegar a cansarte.",
             [Step("Ritmo continuo", 120)]),
    Exercise("calves", "Elevaciones de talones", [.metab, .legs], k: 1,
             "De pie, con una mano en el escritorio. Sube a puntillas en 1 s y baja en 2 s.",
             [Step("20 repeticiones", 45), Step("Descansa", 15), Step("20 repeticiones", 45)]),
    Exercise("walk", "Caminata corta", [.metab, .mind], k: 1,
             "Ve a por agua, al baño o recorre el pasillo, mejor a paso rápido.",
             [Step("Camina", 150)]),
    Exercise("deskplank", "Plancha inclinada en el escritorio", [.core, .cardio], k: 2,
             "Antebrazos en el borde de un escritorio firme y el cuerpo recto de la cabeza a los talones. Aprieta glúteos y abdomen y respira.",
             sets("Mantén", 3, 30, 15)),
    Exercise("sideplank", "Plancha lateral contra el escritorio", [.core], k: 2,
             "De lado, con el antebrazo en el escritorio y el cuerpo inclinado y recto. Mantén la cadera arriba.",
             [Step("Lado izquierdo", 25), Step("Cambia", 5), Step("Lado derecho", 25), Step("Descansa", 10), Step("Lado izquierdo", 25), Step("Cambia", 5), Step("Lado derecho", 25)]),
    Exercise("deadbug", "Brazo y pierna opuestos, sentado", [.core], k: 1, seat: true,
             "En el borde de la silla, espalda recta y un poco hacia atrás. Estira un brazo arriba y la pierna contraria al frente; vuelve y alterna. Abdomen firme.",
             [Step("Alterna despacio", 40), Step("Descansa", 15), Step("Alterna despacio", 40)]),
    Exercise("kneeraise", "Elevación de rodillas sentado", [.core], k: 2, seat: true,
             "Sentado en el borde, manos a los lados de la silla. Sube ambas rodillas hacia el pecho sin encorvarte y baja controlado.",
             sets("11 repeticiones", 2, 40, 20)),
    Exercise("standcrunch", "Crunch de pie cruzado", [.core, .metab], k: 2,
             "De pie, lleva el codo derecho a la rodilla izquierda girando el tronco y alterna. Rápido pero controlado.",
             [Step("Alterna", 40), Step("Descansa", 15), Step("Alterna", 40)]),
    Exercise("deskpush", "Flexiones en el escritorio", [.chest, .core], k: 2,
             "Manos en el borde de un escritorio que no se mueva y cuerpo recto. Baja el pecho hacia el borde y empuja.",
             sets("12 repeticiones", 2, 40, 20)),
    Exercise("wallpush", "Flexiones en la pared", [.chest], k: 1,
             "Manos en la pared a la altura de los hombros, un paso atrás. Baja el pecho hacia la pared y empuja.",
             sets("15 repeticiones", 2, 40, 20)),
    Exercise("palm", "Presión de palmas", [.chest], k: 1, seat: true,
             "Junta las palmas delante del pecho con los codos abiertos y empuja una contra otra con fuerza. No aguantes el aire.",
             rep(5, [Step("Empuja", 10), Step("Suelta", 5)])),
    Exercise("dips", "Fondos en silla fija", [.chest], k: 3,
             "Solo con una silla SIN ruedas apoyada contra la pared. Manos en el borde, baja doblando los codos hasta 90° y sube.",
             sets("10 repeticiones", 2, 40, 20)),
    Exercise("chintuck", "Retracción de cuello", [.neck], k: 1, seat: true,
             "Mirando al frente, lleva la barbilla hacia atrás (como haciendo doble papada) sin inclinar la cabeza. Mantén 3 s cada vez.",
             [Step("10 repeticiones de 3 s", 45), Step("Descansa", 10), Step("10 repeticiones de 3 s", 45)]),
    Exercise("scap", "Aprieta las escápulas", [.neck], k: 1, seat: true,
             "Lleva los hombros atrás y abajo, como si sujetaras un lápiz entre las escápulas. Mantén 3–5 s y suelta.",
             [Step("Aprieta y suelta", 45), Step("Descansa", 10), Step("Aprieta y suelta", 45)]),
    Exercise("angels", "Ángeles en la pared", [.neck, .mobility], k: 1,
             "Espalda contra la pared y brazos en W. Deslízalos hacia arriba hasta una Y sin despegar codos ni muñecas, si puedes.",
             [Step("10 repeticiones lentas", 50), Step("Descansa", 10), Step("10 repeticiones lentas", 50)]),
    Exercise("shrug", "Encogimientos con botellas", [.neck], k: 2,
             "Una botella de agua o la mochila en cada mano. Sube los hombros hacia las orejas, pausa 1 s y baja lento. Sube el peso con las semanas.",
             sets("15 repeticiones", 2, 40, 20)),
    Exercise("latraise", "Elevaciones laterales con botellas", [.neck, .chest], k: 2,
             "Botellas en las manos y codos un poco doblados. Sube los brazos por los lados hasta la altura de los hombros y baja lento.",
             sets("12 repeticiones", 2, 40, 20)),
    Exercise("lunge", "Zancada estática", [.legs], k: 2,
             "Un pie delante y otro detrás (cabe en 1 m). Baja la rodilla de atrás hacia el suelo y sube. Apóyate en el escritorio si hace falta.",
             [Step("Izquierda delante", 35), Step("Cambia", 5), Step("Derecha delante", 35), Step("Descansa", 15), Step("Izquierda delante", 35), Step("Cambia", 5), Step("Derecha delante", 35)]),
    Exercise("kickback", "Patada de glúteo", [.legs], k: 1,
             "Manos en el escritorio. Lleva una pierna recta hacia atrás apretando el glúteo, sin arquear la espalda.",
             [Step("Pierna izquierda", 40), Step("Pierna derecha", 40)]),
    Exercise("balance", "Equilibrio a una pierna", [.legs, .mind], k: 1,
             "Sobre un pie, cerca del escritorio por seguridad. Si te resulta fácil, cierra los ojos.",
             [Step("Pie izquierdo", 30), Step("Pie derecho", 30), Step("Izquierdo, ojos cerrados", 20), Step("Derecho, ojos cerrados", 20)]),
    Exercise("kslow", "Suelo pélvico: contracciones lentas", [.pelvic], k: 1, seat: true,
             "Aprieta y eleva los músculos que usarías para cortar la orina y retener un gas, sin apretar glúteos ni aguantar el aire. Suelta del todo entre una y otra.",
             rep(10, [Step("Aprieta y eleva", 5), Step("Suelta del todo", 5)])),
    Exercise("kfast", "Suelo pélvico: contracciones rápidas", [.pelvic], k: 1, seat: true,
             "Aprieta fuerte y suelta enseguida, un segundo cada una. Después relaja por completo.",
             rep(3, [Step("10 rápidas", 15), Step("Relaja", 15)])),
    Exercise("knack", "Suelo pélvico coordinado", [.pelvic, .legs], k: 2,
             "Activa el suelo pélvico justo antes de levantarte de la silla y mantenlo al subir; suéltalo al sentarte. Es el mismo gesto que sirve al toser, estornudar o cargar algo.",
             sets("8 repeticiones", 2, 40, 15)),
    Exercise("pbreath", "Respiración y relajación pélvica", [.pelvic, .mind], k: 1, seat: true,
             "Inhala por la nariz dejando que la barriga y el suelo pélvico bajen y se suelten; exhala despacio y deja que suban solos. Relajar importa tanto como apretar.",
             rep(9, [Step("Inhala y suelta", 4), Step("Exhala", 6)])),
    Exercise("hipflex", "Estiramiento del flexor de cadera", [.mobility], k: 1,
             "En zancada corta, mete la pelvis como guardando la cola y empuja suave la cadera adelante. Lo notarás delante de la cadera de atrás.",
             [Step("Izquierda atrás", 30), Step("Derecha atrás", 30), Step("Izquierda atrás", 30), Step("Derecha atrás", 30)]),
    Exercise("thoracic", "Rotación de tronco sentado", [.mobility, .neck], k: 1, seat: true,
             "Sentado, brazos cruzados sobre el pecho. Gira el tronco hacia un lado sin mover la cadera, pausa y gira al otro.",
             [Step("Alterna despacio", 60)]),
    Exercise("wrists", "Muñecas y antebrazos", [.mobility], k: 1, seat: true,
             "Círculos de muñeca, abre y cierra los puños con fuerza y estira los antebrazos con la palma hacia fuera.",
             [Step("Círculos", 20), Step("Abre y cierra puños", 20), Step("Estira, palma arriba", 20), Step("Estira, palma abajo", 20)]),
    Exercise("catcow", "Gato-vaca sentado", [.mobility], k: 1, seat: true,
             "Manos sobre las rodillas. Al inhalar abre el pecho y arquea; al exhalar redondea la espalda.",
             rep(8, [Step("Inhala, abre", 4), Step("Exhala, redondea", 4)])),
    Exercise("fig4", "Glúteo sentado (figura 4)", [.mobility, .legs], k: 1, seat: true,
             "Tobillo sobre la rodilla contraria y espalda recta. Inclínate adelante hasta notar el glúteo.",
             [Step("Pierna izquierda", 40), Step("Pierna derecha", 40)]),
    Exercise("breathe", "Respiración lenta 5-5", [.mind, .cardio], k: 1, seat: true,
             "Inhala 5 s por la nariz y exhala 5 s: unas 6 respiraciones por minuto.",
             rep(12, [Step("Inhala", 5), Step("Exhala", 5)])),
    Exercise("eyes", "Descanso visual", [.mind], k: 1, seat: true,
             "Mira lo más lejos que puedas, idealmente por una ventana, y parpadea despacio y completo. Luego cierra los ojos.",
             [Step("Mira lejos", 20), Step("Parpadea lento", 10), Step("Mira lejos", 20), Step("Ojos cerrados", 15)]),
    Exercise("walkthink", "Caminar pensando", [.mind, .metab], k: 1,
             "Llévate un problema que estés resolviendo y camina sin el móvil. Las ideas siguen saliendo un rato después de volver.",
             [Step("Camina y piensa", 180)]),
    Exercise("shake", "Sacudida y estiramiento", [.mind, .mobility], k: 1,
             "Sacude manos, brazos y piernas; luego estírate hacia el techo y bosteza si te sale.",
             [Step("Sacude todo", 20), Step("Estírate alto", 15), Step("Inclínate a un lado", 10), Step("Al otro lado", 10)]),
]

let EXBY: [String: Exercise] = Dictionary(uniqueKeysWithValues: EXERCISES.map { ($0.id, $0) })

/// Ejercicios con la medida de cada quien. Solo cambia fuera de una pausa.
var TUNED: [String: Exercise] = [:]

func ex(_ id: String) -> Exercise { TUNED[id] ?? EXBY[id] ?? EXERCISES[0] }

extension Goal {
    /// Los ejercicios de la categoría: aquellos en los que es el objetivo principal.
    var exercises: [Exercise] { EXERCISES.filter { $0.goals.first == self } }
}

func durText(_ s: Int) -> String {
    if s >= 60 {
        let m = s / 60, r = s % 60
        return r > 0 ? "\(m) min \(r) s" : "\(m) min"
    }
    return "\(s) s"
}

func clock(_ seconds: Int) -> String {
    let s = max(0, seconds), m = s / 60
    if m >= 60 { return String(format: "%d h %02d", m / 60, m % 60) }
    return String(format: "%d:%02d", m, s % 60)
}

let EXERCISE_ICONS: [String: String] = [
    "wallsit": "figure.strengthtraining.functional", "grip": "hand.raised.fill", "march": "figure.walk",
    "shadow": "figure.boxing", "stepjack": "figure.mixed.cardio", "burst": "figure.highintensity.intervaltraining",
    "chairsq": "chair.fill", "soleus": "shoeprints.fill", "calves": "figure.stairs", "walk": "figure.walk",
    "deskplank": "figure.core.training", "sideplank": "figure.core.training", "deadbug": "figure.cooldown",
    "kneeraise": "figure.core.training", "standcrunch": "figure.core.training",
    "deskpush": "figure.strengthtraining.traditional", "wallpush": "figure.strengthtraining.traditional",
    "palm": "hands.clap.fill", "dips": "chair", "chintuck": "person.crop.circle", "scap": "figure.arms.open",
    "angels": "figure.arms.open", "shrug": "dumbbell.fill", "latraise": "dumbbell.fill",
    "lunge": "figure.step.training", "kickback": "figure.step.training", "balance": "figure.stand",
    "kslow": "circle.circle.fill", "kfast": "circle.circle.fill", "knack": "circle.circle.fill", "pbreath": "wind",
    "hipflex": "figure.flexibility", "thoracic": "arrow.triangle.2.circlepath", "wrists": "hand.wave.fill",
    "catcow": "figure.mind.and.body", "fig4": "figure.flexibility", "breathe": "wind", "eyes": "eye.fill",
    "walkthink": "lightbulb.fill", "shake": "figure.dance",
]
