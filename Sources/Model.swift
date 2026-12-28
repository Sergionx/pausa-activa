import SwiftUI
import AppKit
import UserNotifications

struct Settings: Codable, Equatable {
    var interval = 30
    var duration = 3
    var start = 9 * 60
    var end = 18 * 60
    var days: [Int] = [2, 3, 4, 5, 6]   // Calendar: 1 = domingo
    var quiet = false
    var chairWheels: Bool? = nil          // nil = no respondido → se asume que sí tiene ruedas
    var hasWheels: Bool { chairWheels ?? true }
    var showInDock: Bool? = nil
    var bringToFront: Bool? = nil
    var showsInDock: Bool { showInDock ?? false }
    var bringsToFront: Bool { bringToFront ?? false }
    var soundModeRaw: String? = nil
    var volume: Double? = nil
    var soundMode: SoundMode { SoundMode(rawValue: soundModeRaw ?? "") ?? .full }
    var soundVolume: Double { volume ?? 0.3 }
    var weights: [String: Int] = ["cardio": 2, "metab": 2, "core": 1, "chest": 1, "neck": 2,
                                  "legs": 1, "pelvic": 1, "mobility": 1, "mind": 2]
    /// Ejercicios desmarcados: nunca se sugieren.
    var disabled: [String]? = nil
    var look: Look? = nil
    var daylight: Bool? = nil
    var followsDaylight: Bool { daylight ?? true }
    var autoUpdate: Bool? = nil
    var checksUpdates: Bool { autoUpdate ?? true }
    var waitMeetings: Bool? = nil
    var waitsMeetings: Bool { waitMeetings ?? true }
    var resetAway: Bool? = nil
    var resetsAway: Bool { resetAway ?? true }
    var preNotice: Bool? = nil
    var warnsBefore: Bool { preNotice ?? true }

    func isOn(_ id: String) -> Bool { !(disabled ?? []).contains(id) }
    /// Cuánto pesa la categoría (1 poco, 2 normal, 3 mucho).
    func level(_ g: Goal) -> Int { min(3, max(1, weights[g.rawValue] ?? 1)) }
    /// Una categoría sin ningún ejercicio marcado está apagada.
    func isOn(_ g: Goal) -> Bool { g.exercises.contains { isOn($0.id) } }
    func w(_ g: Goal) -> Int { isOn(g) ? level(g) : 0 }
}

struct LogEntry: Codable {
    var at: Date
    var ids: [String]
    var done: Bool
    var sec: Int
}

struct Session: Codable {
    var ids: [String]
    var i = 0
    var st = 0
    var left: Int
    var running = true
    /// Inicio virtual del paso actual (alta precisión para el ritmo). nil si está en pausa.
    var stepStart: Date? = nil
    var pausedElapsed: Double? = nil
}

enum SoundMode: String, CaseIterable, Identifiable {
    case full, transitions, silent
    var id: String { rawValue }
    var title: String {
        switch self {
        case .full: return "Ritmo completo"
        case .transitions: return "Solo cambios"
        case .silent: return "Silencio"
        }
    }
    var icon: String {
        switch self {
        case .full: return "speaker.wave.2.fill"
        case .transitions: return "speaker.wave.1.fill"
        case .silent: return "speaker.slash.fill"
        }
    }
}

struct Persisted: Codable {
    var settings: Settings
    var next: Date
    var plan: [String]?
    var log: [LogEntry]
    var lastGoal: [String: Date]
    var recent: [String]
    var session: Session?
    var onboarded: Bool?
    var mutedUntil: Date?
    var aches: [Ache]?
    var tune: [String: Int]?
    var routines: [Routine]?
}

enum UndoKind { case skip(prevNext: Date, prevPlan: [String]?) }

struct Toast: Identifiable {
    let id = UUID()
    let text: String
    var undo: UndoKind? = nil
}

struct GoalPreset: Identifiable {
    let id: String
    let name: String
    let weights: [String: Int]
}

let PRESETS: [GoalPreset] = [
    GoalPreset(id: "balanced", name: "Equilibrado",
               weights: ["cardio": 2, "metab": 2, "core": 2, "chest": 2, "neck": 2, "legs": 2, "pelvic": 2, "mobility": 2, "mind": 2]),
    GoalPreset(id: "neck", name: "Dolor de cuello y espalda",
               weights: ["cardio": 1, "metab": 1, "core": 2, "chest": 1, "neck": 3, "legs": 1, "pelvic": 1, "mobility": 3, "mind": 2]),
    GoalPreset(id: "cardio", name: "Más cardio",
               weights: ["cardio": 3, "metab": 3, "core": 1, "chest": 1, "neck": 1, "legs": 2, "pelvic": 1, "mobility": 1, "mind": 1]),
    GoalPreset(id: "strength", name: "Fuerza",
               weights: ["cardio": 1, "metab": 1, "core": 3, "chest": 3, "neck": 2, "legs": 3, "pelvic": 1, "mobility": 1, "mind": 1]),
]

enum Pane: String, CaseIterable, Identifiable {
    case pause, today, exercises, routines, aches, settings, science
    var id: String { rawValue }
    var title: String {
        switch self {
        case .pause: return "Pausa"
        case .today: return "Hoy"
        case .exercises: return "Ejercicios"
        case .routines: return "Rutinas"
        case .aches: return "Molestias"
        case .settings: return "Ajustes"
        case .science: return "Ciencia"
        }
    }
    var icon: String {
        switch self {
        case .pause: return "timer"
        case .today: return "chart.bar.fill"
        case .exercises: return "checklist"
        case .routines: return "list.star"
        case .aches: return "bandage.fill"
        case .settings: return "gearshape"
        case .science: return "book.closed"
        }
    }
}

enum Phase { case session, due, idle, offHours }

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var settings = Settings() {
        didSet {
            guard !loading, settings != oldValue else { return }
            let timing = settings.interval != oldValue.interval || settings.start != oldValue.start
                || settings.end != oldValue.end || settings.days != oldValue.days
            if settings.end < settings.start + 30 { settings.end = min(24 * 60 - 1, settings.start + 60) }
            if timing && session == nil {
                schedule()
                let tf = DateFormatter(); tf.locale = Locale(identifier: "es"); tf.dateFormat = "EEEE HH:mm"
                let same = cal.isDateInToday(next)
                showToast("Próxima pausa movida a " + (same ? "las " + timeText(next) : tf.string(from: next)))
            } else if settings.disabled != oldValue.disabled || settings.weights != oldValue.weights || settings.quiet != oldValue.quiet
                        || settings.chairWheels != oldValue.chairWheels || settings.duration != oldValue.duration {
                plan = makePlan(); save()
            } else { save() }
        }
    }
    @Published var next = Date()
    @Published var plan: [String]? = nil
    @Published var session: Session? = nil
    @Published var log: [LogEntry] = []
    @Published var now = Date()
    @Published var pane: Pane? = .pause
    @Published var toast: Toast? = nil
    @Published var notificationsAllowed: Bool? = nil
    @Published var loginError: String? = nil
    @Published var onboarded = false
    @Published var mutedUntil: Date? = nil

    /// La pausa ya tocaba, pero estás en una reunión.
    @Published private(set) var held = false
    /// Pregunta al Mac si estás delante; se cambia en las pruebas.
    var presence: () -> PresenceReading = Presence.read
    private(set) var away = false
    private var lastPresent = Date()
    static let awayAfter = 5.0 * 60

    /// Registro de molestias, de la más antigua a la más reciente.
    @Published private(set) var aches: [Ache] = []
    /// Medida de cada ejercicio, de -2 (mucho más corto) a 2.
    @Published private(set) var tune: [String: Int] = [:]
    @Published var routines: [Routine] = Routine.samples { didSet { if !loading && routines != oldValue { save() } } }
    /// Ejercicios recién hechos que esperan un "Fácil / Bien / Difícil".
    @Published private(set) var toRate: [String] = []
    /// Hoja "Hoy me molesta…" abierta, con la zona ya elegida si viene de un episodio.
    @Published var report: ReportRequest? = nil

    var lastGoal: [String: Date] = [:]
    var recent: [String] = []
    var notifiedFor: Date? = nil
    var openWindowAction: (() -> Void)?

    private var loading = false
    private var activity: NSObjectProtocol?
    private var timer: Timer?
    private let key = "pausa-activa-v1"
    private let cal = Calendar.current

    init() {
        load()
        retune()
        if session == nil && next < Date().addingTimeInterval(-20 * 60) { schedule() }
        if plan == nil { plan = makePlan() }
        if var s = session, s.running, s.stepStart == nil {
            let e = ex(s.ids[s.i]); let st = e.steps[min(s.st, e.steps.count - 1)]
            s.stepStart = Date().addingTimeInterval(-Double(st.sec - s.left))
            session = s
        }
        RhythmEngine.shared.start()
        // Evita que App Nap duerma los temporizadores con la ventana cerrada (la Mac sí puede dormir).
        activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiatedAllowingIdleSystemSleep],
                                                         reason: "Avisar de las pausas activas a su hora")
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: nil, queue: .main) { n in
            let w = n.object as? NSWindow
            Task { @MainActor in
                if w?.title == "Pausa activa" { AppModel.shared.applyDockPolicy(windowOpen: false) }
            }
        }
        let t = Timer(timeInterval: 0.1, repeats: true) { _ in
            Task { @MainActor in AppModel.shared.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    // MARK: Actualizaciones

    func lookForUpdates() {
        showWindow(.settings)
        Task { await Updater.shared.check() }
    }

    // MARK: Persistencia

    private func load() {
        loading = true
        defer { loading = false }
        guard let data = UserDefaults.standard.data(forKey: key),
              let p = try? JSONDecoder().decode(Persisted.self, from: data) else { return }
        settings = p.settings
        // Versiones anteriores apagaban un objetivo con peso 0: ahora se desmarcan sus ejercicios.
        for g in Goal.allCases where settings.weights[g.rawValue] == 0 {
            settings.disabled = Array(Set(settings.disabled ?? []).union(g.exercises.map { $0.id })).sorted()
            settings.weights[g.rawValue] = 1
        }
        if !EXERCISES.contains(where: { settings.isOn($0.id) }) { settings.disabled = nil }
        next = p.next
        plan = p.plan
        log = p.log
        lastGoal = p.lastGoal
        recent = p.recent
        session = p.session
        onboarded = p.onboarded ?? false
        mutedUntil = p.mutedUntil
        aches = p.aches ?? []
        tune = p.tune ?? [:]
        routines = p.routines ?? Routine.samples
    }

    func save() {
        let p = Persisted(settings: settings, next: next, plan: plan, log: log,
                          lastGoal: lastGoal, recent: recent, session: session,
                          onboarded: onboarded, mutedUntil: mutedUntil,
                          aches: aches, tune: tune, routines: routines)
        if let data = try? JSONEncoder().encode(p) { UserDefaults.standard.set(data, forKey: key) }
    }

    // MARK: Horario

    func inWork(_ d: Date) -> Bool {
        let c = cal.dateComponents([.weekday, .hour, .minute], from: d)
        let m = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        return settings.days.contains(c.weekday ?? 0) && m >= settings.start && m < settings.end
    }

    func nextStart(after d: Date) -> Date {
        let day0 = cal.startOfDay(for: d)
        for i in 0..<9 {
            guard let day = cal.date(byAdding: .day, value: i, to: day0) else { continue }
            let c = day.addingTimeInterval(Double(settings.start * 60))
            if settings.days.contains(cal.component(.weekday, from: c)) && c > d { return c }
        }
        return d.addingTimeInterval(86400)
    }

    func schedule(from: Date = Date(), minutes: Int? = nil) {
        var n = from.addingTimeInterval(Double((minutes ?? settings.interval) * 60))
        if !inWork(n) { n = nextStart(after: n).addingTimeInterval(Double(settings.interval * 60)) }
        next = n
        notifiedFor = nil
        held = false
        mutedUntil = nil
        retune()
        plan = makePlan()
        NSApp?.dockTile.badgeLabel = nil
        save()
    }

    var phase: Phase {
        if session != nil { return .session }
        if now >= next { return .due }
        return inWork(now) ? .idle : .offHours
    }

    var menuTitle: String {
        switch phase {
        case .session: return "En pausa"
        case .due: return "¡Pausa!"
        case .idle:
            if mutedUntil != nil { return "Silenciado" }
            if held { return "En reunión" }
            return soon ? "Pausa en 1 min" : "\(Int(ceil(next.timeIntervalSince(now) / 60))) min"
        case .offHours: return ""
        }
    }

    /// Último minuto antes de la pausa: aviso discreto en la barra de menú.
    var soon: Bool {
        settings.warnsBefore && !held && mutedUntil == nil && phase == .idle && next.timeIntervalSince(now) <= 60
    }

    // MARK: Buen momento

    /// Una vez por segundo: reuniones y ausencias.
    private func sense(_ d: Date) {
        guard session == nil else { lastPresent = d; away = false; return }
        guard settings.waitsMeetings || settings.resetsAway else { held = false; away = false; return }
        let r = presence()
        let here = r.idle < 5 || r.meeting || r.watching
        let gone = d.timeIntervalSince(lastPresent)
        if settings.resetsAway && gone >= Self.awayAfter && mutedUntil == nil && inWork(d) {
            if here {
                schedule(from: d)
                showToast("Estuviste fuera \(Int(gone / 60)) min: la cuenta empieza de nuevo")
            } else { away = true }
        }
        if here { lastPresent = d; away = false }

        let busy = r.meeting && settings.waitsMeetings
        if held && !busy {
            // Un minuto para despedirte antes de avisar.
            held = false; next = d.addingTimeInterval(60); notifiedFor = nil; save()
        } else if d >= next && notifiedFor != next && (busy || away) {
            held = busy
            if inWork(d) { next = d.addingTimeInterval(60) } else { schedule(from: d) }
        }
    }

    // MARK: Rotación

    var todayDone: [LogEntry] { log.filter { $0.done && cal.isDateInToday($0.at) } }

    func pool() -> [Exercise] {
        if onHold { return [] }
        // Ni lo desmarcado ni lo que carga una molestia fuerte vuelve, aunque no quede nada más.
        let on = EXERCISES.filter { settings.isOn($0.id) && blocker($0.id) == nil }.map { ex($0.id) }
        let p = on.filter { exclusion($0) == nil }
        return p.isEmpty ? on : p
    }

    /// Por qué otro ajuste deja fuera un ejercicio, aunque esté marcado.
    func exclusion(_ e: Exercise) -> String? {
        if let a = blocker(e.id) { return "Descansa: molestia de \(a.area.name.lowercased())" }
        if settings.quiet && !e.seat { return "Fuera por el modo discreto" }
        if settings.hasWheels && e.needsFixedChair { return "Pide una silla sin ruedas" }
        return nil
    }

    /// Marca o desmarca un ejercicio. Devuelve false si era el último que quedaba.
    @discardableResult func toggle(_ e: Exercise) -> Bool { setOn([e], !settings.isOn(e.id)) }

    /// Marca toda la categoría, o la apaga si ya estaba completa.
    @discardableResult func toggle(_ g: Goal) -> Bool { setOn(g.exercises, !g.exercises.allSatisfy { settings.isOn($0.id) }) }

    private func setOn(_ list: [Exercise], _ on: Bool) -> Bool {
        var off = Set(settings.disabled ?? [])
        for e in list { if on { off.remove(e.id) } else { off.insert(e.id) } }
        if off.count >= EXERCISES.count {
            showToast("Deja al menos un ejercicio marcado")
            return false
        }
        settings.disabled = off.sorted()
        return true
    }

    func makePlan() -> [String] {
        let P = pool()
        if P.isEmpty { return [] }
        let t = todayDone
        let lastGoals: [Goal] = t.last.map { $0.ids.flatMap { ex($0).goals } } ?? []
        let recentSet = Set(recent.suffix(10))
        let nowD = Date()

        func score(_ g: Goal) -> Double {
            let w = Double(settings.w(g))
            if w == 0 { return 0 }
            let h = nowD.timeIntervalSince(lastGoal[g.rawValue] ?? .distantPast) / 3600
            return w * (1 + min(h, 6) / 2) * (lastGoals.contains(g) ? 0.35 : 1) * Double.random(in: 0.75...1.25)
        }
        let helpful = helpfulIDs, gentle = gentleIDs
        func pick(_ c: [Exercise]) -> Exercise {
            let f = c.filter { !recentSet.contains($0.id) }
            let list = f.isEmpty ? c : f
            // Con una molestia leve, lo que carga la zona sale menos y lo que ayuda, más.
            let w = list.map { gentle.contains($0.id) ? 0.25 : (helpful.contains($0.id) ? 2 : 1) }
            var r = Double.random(in: 0..<max(0.01, w.reduce(0, +)))
            for (e, x) in zip(list, w) { r -= x; if r < 0 { return e } }
            return list[list.count - 1]
        }

        let order = Goal.allCases.map { ($0, score($0)) }.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }.map { $0.0 }

        var first: Exercise? = nil
        // Dos de cada tres pausas empiezan por algo que alivie la molestia.
        let relief = P.filter { helpful.contains($0.id) }
        if !relief.isEmpty && Double.random(in: 0..<1) < 0.67 {
            first = pick(relief)
        } else if t.count % 3 == 2 && (settings.w(.cardio) > 0 || settings.w(.metab) > 0) && !settings.quiet {
            let c = P.filter { $0.k == 3 && ($0.goals.contains(.cardio) || $0.goals.contains(.metab)) }
            if !c.isEmpty { first = pick(c) }
        }
        if first == nil {
            for g in order {
                var c = P.filter { $0.goals.first == g }
                if c.isEmpty { c = P.filter { $0.goals.contains(g) } }
                if !c.isEmpty { first = pick(c); break }
            }
        }
        let f = first ?? pick(P)
        var ids = [f.id]
        var left = settings.duration * 60 - f.sec

        if left >= 45 {
            for g in order where !f.goals.contains(g) {
                let c = P.filter { e in
                    e.goals.contains(g) && !e.goals.contains(where: { f.goals.contains($0) })
                        && e.sec <= left + 30 && e.id != f.id
                }
                if !c.isEmpty { let e = pick(c); ids.append(e.id); left -= e.sec; break }
            }
        }
        if left >= 60 && settings.duration >= 5 {
            let used = ids.flatMap { ex($0).goals }
            let c = P.filter { e in !ids.contains(e.id) && !e.goals.contains(where: { used.contains($0) }) && e.sec <= left + 30 }
            if !c.isEmpty { ids.append(pick(c).id) }
        }
        return ids
    }

    func reroll() { plan = makePlan(); save() }

    // MARK: Sesión

    func start(ids: [String]? = nil) {
        held = false
        if onHold { showWindow(.aches); return }
        let list = ids ?? plan ?? makePlan()
        guard let first = list.first else {
            showToast("Con tus molestias no queda ningún ejercicio marcado. Marca alguno suave en Ejercicios.")
            return
        }
        toRate = []
        if session == nil { retune() }
        var s = Session(ids: list, left: ex(first).steps[0].sec)
        s.stepStart = Date()
        session = s
        pane = .pause
        NSApp?.dockTile.badgeLabel = nil
        save()
    }

    func finish(done: Bool) {
        guard let s = session else { return }
        let ids = done ? s.ids : Array(s.ids.prefix(s.i))
        if !ids.isEmpty {
            log.append(LogEntry(at: Date(), ids: ids, done: true, sec: ids.reduce(0) { $0 + ex($1).sec }))
            for i in ids {
                for g in ex(i).goals { lastGoal[g.rawValue] = Date() }
                recent.append(i)
            }
            recent = Array(recent.suffix(20))
            for i in aches.indices where aches[i].end == nil { aches[i].breaks += 1 }
        }
        var seen = Set<String>()
        toRate = ids.filter { Tuning.canTune(ex($0)) && seen.insert($0).inserted }
        let limit = Date().addingTimeInterval(-40 * 86400)
        log.removeAll { $0.at < limit }
        session = nil
        NSSound(named: "Hero")?.play()
        schedule()
        if ids.isEmpty {
            showToast("Pausa terminada sin completar ejercicios. Próxima a las \(timeText(next))")
        } else {
            let goals = Array(Set(ids.flatMap { ex($0).goals })).sorted { $0.rawValue < $1.rawValue }.prefix(3).map { $0.name }
            let mins = max(1, ids.reduce(0) { $0 + ex($1).sec } / 60)
            showToast("Pausa hecha · \(mins) min · " + goals.joined(separator: ", "))
        }
    }

    func skip() {
        let prevNext = next, prevPlan = plan
        log.append(LogEntry(at: Date(), ids: [], done: false, sec: 0))
        session = nil
        schedule()
        showToast("Pausa saltada. Próxima a las \(timeText(next))", undo: .skip(prevNext: prevNext, prevPlan: prevPlan))
    }

    func snooze(_ m: Int) {
        session = nil
        schedule(from: Date(), minutes: m)
        if m >= 60 {
            mutedUntil = next
            save()
        } else {
            showToast("Pausa pospuesta a las \(timeText(next))")
        }
    }

    func unmute() {
        mutedUntil = nil
        schedule()
        showToast("Avisos reactivados. Próxima pausa a las \(timeText(next))")
    }

    func undo(_ kind: UndoKind) {
        switch kind {
        case let .skip(prevNext, prevPlan):
            if let i = log.lastIndex(where: { !$0.done }) { log.remove(at: i) }
            next = prevNext
            plan = prevPlan
            notifiedFor = prevNext   // ya avisó; no volver a sonar
            save()
        }
        toast = nil
    }

    func showToast(_ text: String, undo: UndoKind? = nil) {
        let t = Toast(text: text, undo: undo)
        toast = t
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            if self.toast?.id == t.id { self.toast = nil }
        }
    }

    func timeText(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "es"); f.dateFormat = "HH:mm"
        return f.string(from: d)
    }

    func applyPreset(_ p: GoalPreset) {
        settings.weights = p.weights
        showToast("Prioridades ajustadas: \(p.name)")
    }

    // MARK: Permisos y bienvenida

    func refreshNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { s in
            let ok = s.authorizationStatus == .authorized || s.authorizationStatus == .provisional
            let asked = s.authorizationStatus != .notDetermined
            Task { @MainActor in AppModel.shared.notificationsAllowed = asked ? ok : nil }
        }
    }

    func requestNotifications(then done: (() -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
            Task { @MainActor in
                AppModel.shared.refreshNotificationStatus()
                done?()
            }
        }
    }

    func openNotificationSettings() {
        if let u = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
            NSWorkspace.shared.open(u)
        }
    }

    func finishOnboarding() {
        onboarded = true
        save()
    }

    func togglePause() {
        guard var s = session else { return }
        if s.running {
            s.pausedElapsed = elapsed(s)
            s.stepStart = nil
            s.running = false
        } else {
            s.stepStart = Date().addingTimeInterval(-(s.pausedElapsed ?? 0))
            s.pausedElapsed = nil
            s.running = true
        }
        session = s
        save()
    }

    /// Segundos transcurridos en el paso actual, con decimales.
    func elapsed(_ s: Session, at d: Date = Date()) -> Double {
        if s.running, let st = s.stepStart { return max(0, d.timeIntervalSince(st)) }
        if let p = s.pausedElapsed { return p }
        let e = ex(s.ids[s.i])
        return Double(e.steps[min(s.st, e.steps.count - 1)].sec - s.left)
    }

    private func resetStepClock(_ s: inout Session) {
        if s.running { s.stepStart = Date(); s.pausedElapsed = nil } else { s.stepStart = nil; s.pausedElapsed = 0 }
    }

    func previousStep() {
        guard var s = session else { return }
        if s.st > 0 {
            s.st -= 1
        } else if s.i > 0 {
            s.i -= 1
            s.st = ex(s.ids[s.i]).steps.count - 1
        } else { return }
        s.left = ex(s.ids[s.i]).steps[s.st].sec
        resetStepClock(&s)
        session = s
        save()
    }

    func nextStep() {
        guard var s = session else { return }
        let e = ex(s.ids[s.i])
        if s.st + 1 < e.steps.count {
            s.st += 1
            s.left = e.steps[s.st].sec
            resetStepClock(&s)
            session = s
            save()
        } else {
            nextExercise()
        }
    }

    /// "Luego" y "Después" para que no haya que recordar lo que viene.
    func upcoming() -> (then: String?, after: String?) {
        guard let s = session else { return (nil, nil) }
        let e = ex(s.ids[s.i])
        var then: String? = nil
        if s.st + 1 < e.steps.count {
            let st = e.steps[s.st + 1]
            then = "\(st.label) · \(durText(st.sec))"
        }
        var after: String? = nil
        if s.i + 1 < s.ids.count { after = ex(s.ids[s.i + 1]).name }
        return (then, after)
    }

    func nextExercise() {
        guard var s = session else { return }
        s.i += 1
        s.st = 0
        if s.i >= s.ids.count { session = s; finish(done: true); return }
        s.left = ex(s.ids[s.i]).steps[0].sec
        resetStepClock(&s)
        session = s
        save()
    }

    func swap() {
        guard var s = session else { return }
        let cur = ex(s.ids[s.i])
        var c = pool().filter { $0.goals.first == cur.goals.first && $0.id != cur.id && !s.ids.contains($0.id) }
        if c.isEmpty { c = pool().filter { e in e.id != cur.id && e.goals.contains(where: { cur.goals.contains($0) }) } }
        guard let e = c.randomElement() else { return }
        s.ids[s.i] = e.id
        s.st = 0
        s.left = e.steps[0].sec
        resetStepClock(&s)
        session = s
        save()
    }

    // MARK: Molestias

    var openAches: [Ache] { aches.filter { $0.end == nil } }
    /// Hay una señal de alarma sin consultar.
    var onHold: Bool { aches.contains { $0.end == nil && $0.alarm } }

    func blocker(_ id: String) -> Ache? { openAches.first { $0.strong && $0.area.avoid.contains(id) } }

    private var helpfulIDs: Set<String> {
        Set(openAches.flatMap { $0.area.prefer + ($0.strong ? [] : $0.area.preferMild) }).subtracting(gentleIDs)
    }
    private var gentleIDs: Set<String> {
        Set(openAches.filter { !$0.strong }.flatMap { a in a.area.avoid.filter { !a.area.preferMild.contains($0) } })
    }

    /// Anota una molestia. Si la zona ya tenía un episodio abierto, lo actualiza en vez de duplicarlo.
    func record(_ area: BodyArea, side: String?, strong: Bool, alarm: Bool, note: String) {
        if let i = aches.firstIndex(where: { $0.end == nil && $0.area == area }) {
            aches[i].strong = strong
            aches[i].alarm = alarm
            if side != nil { aches[i].side = side }
            if !note.isEmpty { aches[i].note = note }
        } else {
            aches.append(Ache(area: area, side: side, strong: strong, note: note, start: now, alarm: alarm))
        }
        achesChanged()
        if !alarm {
            showToast(strong ? "Anotado. Descansamos \(area.name.lowercased()) hasta que me digas."
                             : "Anotado. Tus pausas ya se adaptan a \(area.name.lowercased()).")
        }
    }

    func updateAche(_ id: UUID, _ change: (inout Ache) -> Void) {
        guard let i = aches.firstIndex(where: { $0.id == id }) else { return }
        change(&aches[i])
        achesChanged()
    }

    func closeAche(_ id: UUID) {
        updateAche(id) { $0.end = now; $0.alarm = false }
        showToast("Me alegro. Esos ejercicios vuelven a tus pausas.")
    }

    func deleteAche(_ id: UUID) { aches.removeAll { $0.id == id }; achesChanged() }
    func deleteAllAches() { aches = []; achesChanged() }

    private func achesChanged() {
        if var s = session {
            // En plena pausa: fuera lo que carga la zona, empezando por el ejercicio actual.
            let was = s.ids[s.i]
            let rest = onHold ? [] : s.ids[s.i...].filter { blocker($0) == nil }
            s.ids = Array(s.ids.prefix(s.i)) + rest
            if rest.isEmpty {
                session = s
                finish(done: true)
            } else {
                if rest[0] != was {
                    s.st = 0
                    s.left = ex(rest[0]).steps[0].sec
                    resetStepClock(&s)
                }
                session = s
            }
        }
        if session == nil { retune(); plan = makePlan() }
        toRate = toRate.filter { blocker($0) == nil }
        save()
    }

    enum FollowUp: Equatable { case week(Ache), consult(Ache) }

    /// Una sola pregunta a la semana del inicio, y un solo consejo de consultar si se alarga.
    var followUp: FollowUp? {
        for a in openAches where !a.alarm {
            let days = now.timeIntervalSince(a.start) / 86400
            if days >= Double(a.area.weeks * 7) && !a.advised { return .consult(a) }
            if days >= 7 && !a.asked { return .week(a) }
        }
        return nil
    }

    /// Texto para llevar a una consulta: una fila por episodio.
    func achesCSV() -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "es"); f.dateFormat = "yyyy-MM-dd"
        func q(_ s: String) -> String { "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        let rows = aches.map { a in
            [a.area.name, a.side ?? "", a.strong ? "Fuerte" : "Leve", f.string(from: a.start),
             a.end.map { f.string(from: $0) } ?? "Sigue", "\(a.days(until: now))", "\(a.breaks)", a.note].map(q).joined(separator: ",")
        }
        return (["Zona,Lado,Intensidad,Inicio,Fin,Días,Pausas hechas,Nota"] + rows).joined(separator: "\n") + "\n"
    }

    // MARK: Medida de cada ejercicio

    private func retune() {
        guard session == nil else { return }
        var out: [String: Exercise] = [:]
        let gentle = gentleIDs
        for e in EXERCISES {
            var l = tune[e.id] ?? 0
            if gentle.contains(e.id) { l = min(l, 0) - 1 }
            if l != 0 { out[e.id] = Tuning.apply(e, level: l) }
        }
        TUNED = out
    }

    func rate(_ id: String, _ change: Int) {
        if change != 0 { setTune(id, (tune[id] ?? 0) + change) }
        toRate.removeAll { $0 == id }
    }

    func setTune(_ id: String, _ level: Int) {
        let l = min(Tuning.range.upperBound, max(Tuning.range.lowerBound, level))
        tune[id] = l == 0 ? nil : l
        retune()
        save()
    }

    func dismissRating() { toRate = [] }

    // MARK: Rutinas

    /// Hace la rutina, sin lo que cargue una molestia fuerte.
    func start(_ r: Routine) {
        if onHold { showWindow(.aches); return }
        let ids = r.ids.filter { EXBY[$0] != nil && blocker($0) == nil }
        guard !ids.isEmpty else { showToast("Todos los ejercicios de «\(r.name)» cargan una zona que te molesta."); return }
        start(ids: ids)
        if ids.count < r.ids.count { showToast("Quité \(r.ids.count - ids.count) de «\(r.name)» por tus molestias") }
    }

    // MARK: Reloj

    func tick(at d: Date = Date()) {
        // Publicar "now" una vez por segundo basta para la interfaz general.
        if Int(d.timeIntervalSince1970) != Int(now.timeIntervalSince1970) {
            now = d
            sense(d)
        }
        if var s = session {
            guard s.running, let start = s.stepStart else { return }
            let e = ex(s.ids[s.i])
            let step = e.steps[min(s.st, e.steps.count - 1)]
            let el = d.timeIntervalSince(start)
            if el >= Double(step.sec) {
                if s.st + 1 < e.steps.count {
                    s.st += 1
                    s.left = e.steps[s.st].sec
                    s.stepStart = start.addingTimeInterval(Double(step.sec))   // sin deriva
                    session = s
                    save()
                } else {
                    session = s
                    nextExercise()
                }
                return
            }
            let left = max(0, Int(ceil(Double(step.sec) - el)))
            if left != s.left {
                s.left = left
                session = s
                if left % 5 == 0 { save() }
            }
        } else if d >= next && notifiedFor != next {
            if onHold { schedule(from: d); return }   // hasta que consulte, sin avisos de ejercicio
            notifiedFor = next
            fireDue()
        }
    }

    private func fireDue() {
        if plan == nil { plan = makePlan() }
        NSSound(named: "Glass")?.play()
        NSApp?.dockTile.badgeLabel = "1"
        let content = UNMutableNotificationContent()
        content.title = "Hora de tu pausa activa"
        content.body = (plan ?? []).map { ex($0).name }.joined(separator: " + ")
        if content.body.isEmpty { content.body = "Levántate un momento y muévete suave." }
        content.sound = .default
        content.categoryIdentifier = "PAUSA"
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "pausa-due", content: content, trigger: nil),
                                               withCompletionHandler: nil)
        // Sin permiso de notificaciones, la ventana es la única forma de avisar.
        if settings.bringsToFront || notificationsAllowed != true { showWindow() }
    }

    func applyDockPolicy(windowOpen: Bool) {
        NSApp?.setActivationPolicy(settings.showsInDock || windowOpen ? .regular : .accessory)
    }

    func showWindow(_ to: Pane = .pause) {
        pane = to
        applyDockPolicy(windowOpen: true)
        NSApp?.activate(ignoringOtherApps: true)
        if let w = NSApp?.windows.first(where: { $0.title == "Pausa activa" }) {
            w.makeKeyAndOrderFront(nil)
        } else {
            openWindowAction?()
        }
    }

    // MARK: Estadísticas

    func countsToday() -> [Goal: Int] {
        var c: [Goal: Int] = [:]
        for e in todayDone { for i in e.ids { for g in ex(i).goals { c[g, default: 0] += 1 } } }
        return c
    }

    var streak: Int {
        var n = 0
        for i in 0..<60 {
            guard let d = cal.date(byAdding: .day, value: -i, to: Date()) else { break }
            let has = log.contains { $0.done && cal.isDate($0.at, inSameDayAs: d) }
            if has { n += 1 } else if i > 0 { break }
        }
        return n
    }

    struct DayCount: Identifiable {
        let id: Date
        let label: String
        let count: Int
    }

    var week: [DayCount] {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es")
        f.dateFormat = "EEE"
        return (0..<7).reversed().compactMap { i in
            guard let d = cal.date(byAdding: .day, value: -i, to: cal.startOfDay(for: Date())) else { return nil }
            let n = log.filter { $0.done && cal.isDate($0.at, inSameDayAs: d) }.count
            return DayCount(id: d, label: f.string(from: d), count: n)
        }
    }
}
