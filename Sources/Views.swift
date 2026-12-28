import SwiftUI
import Charts
import ServiceManagement

// MARK: - Vocabulario único (H4): cada acción se llama igual en toda la app

enum L {
    static let start = "Empezar pausa"
    static let snooze = "Posponer 10 min"
    static let mute = "Silenciar 1 h"
    static let unmute = "Reactivar avisos"
    static let skip = "Saltar pausa"
    static let finish = "Terminar pausa"
    static let reroll = "Otra combinación"
    static let pause = "Pausar"
    static let resume = "Seguir"
    static let nextStep = "Siguiente paso"
    static let prevStep = "Paso anterior"
    static let swap = "Cambiar ejercicio"
    static let open = "Abrir Pausa activa"
}

// MARK: - Piezas comunes

struct GoalChip: View {
    let goal: Goal
    var body: some View {
        Text(goal.name)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(goal.color, in: Capsule())
            .foregroundStyle(.white)
            .fixedSize()
    }
}

struct Chips: View {
    let goals: [Goal]
    var seat = false
    var body: some View {
        HStack(spacing: 6) {
            ForEach(goals) { GoalChip(goal: $0) }
            if seat {
                Text("Discreto").font(.caption.weight(.semibold))
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color.black.opacity(0.7), in: Capsule())
                    .foregroundStyle(.white).fixedSize()
            }
        }
    }
}

struct HeroButton: ButtonStyle {
    var primary = false
    var tint: Color = .pTeal
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .padding(.horizontal, 16).padding(.vertical, 10)
            .frame(minHeight: 44)
            .background(primary ? Color.white : Color.white.opacity(configuration.isPressed ? 0.28 : 0.14),
                        in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white, lineWidth: primary ? 0 : 1.5))
            .foregroundStyle(primary ? tint : Color.white)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 1), value: configuration.isPressed)
    }
}

/// Banner cuando el Mac no deja avisar (H1, H9).
struct NotificationBanner: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        if m.notificationsAllowed == false {
            HStack(spacing: 12) {
                Image(systemName: "bell.slash.fill").font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Los avisos del Mac están desactivados").bold()
                    Text("Si la ventana está oculta, no sabrás cuándo toca la pausa. Actívalos en Ajustes del Sistema › Notificaciones › Pausa Activa.")
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Button("Abrir Ajustes del Sistema") { m.openNotificationSettings() }
            }
            .padding(12)
            .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.orange, lineWidth: 1.5))
            .foregroundStyle(Color(nsColor: .labelColor))
        }
    }
}

/// Mensaje breve con "Deshacer" (H1, H3).
struct ToastView: View {
    @EnvironmentObject var m: AppModel
    let toast: Toast
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: toast.undo == nil ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill")
            Text(toast.text)
            if let u = toast.undo {
                Button("Deshacer") { m.undo(u) }
                    .buttonStyle(.borderless)
                    .fontWeight(.semibold)
                    .keyboardShortcut("z", modifiers: .command)
            }
            Button { m.toast = nil } label: { Image(systemName: "xmark") }
                .buttonStyle(.borderless)
                .accessibilityLabel("Cerrar mensaje")
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(.regularMaterial, in: Capsule())
        .shadow(radius: 8, y: 3)
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Ventana principal

struct MainView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $m.pane) { p in
                Label(p.title, systemImage: p.icon).tag(p)
            }
            .navigationSplitViewColumnWidth(min: 170, ideal: 190)
        } detail: {
            switch m.pane ?? .pause {
            case .pause: PauseView()
            case .today: TodayView()
            case .exercises: ExercisesView()
            case .routines: RoutinesView()
            case .aches: AchesView()
            case .settings: SettingsView()
            case .science: ScienceView()
            }
        }
        .overlay(alignment: .bottom) {
            if let t = m.toast {
                ToastView(toast: t)
                    .padding(.bottom, 20)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    .id(t.id)
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.15) : .spring(response: 0.35, dampingFraction: 1), value: m.toast?.id)
        .sheet(isPresented: Binding(get: { !m.onboarded }, set: { if !$0 { m.finishOnboarding() } })) {
            OnboardingView().environmentObject(m)
        }
        .onAppear {
            m.openWindowAction = { openWindow(id: "main") }
            m.refreshNotificationStatus()
            m.applyDockPolicy(windowOpen: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            m.refreshNotificationStatus()
        }
    }
}

// MARK: - Bienvenida (H10)

struct OnboardingView: View {
    @EnvironmentObject var m: AppModel
    @State private var page = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 6) {
                ForEach(0..<3) { i in
                    Capsule().fill(i <= page ? Color.pTeal : Color.secondary.opacity(0.25)).frame(width: 28, height: 5)
                }
            }
            .accessibilityHidden(true)

            Group {
                switch page {
                case 0:
                    Image(systemName: "figure.walk.motion").font(.system(size: 44)).foregroundStyle(Color.pTeal)
                    Text("Pausas cortas que van rotando").font(.title.bold())
                    Text("Cada 30 minutos te propondremos 2–3 minutos de ejercicios que caben en un metro de oficina. En «Ejercicios» eliges cuáles quieres: los que desmarques no saldrán nunca.")
                case 1:
                    Image(systemName: "menubar.rectangle").font(.system(size: 44)).foregroundStyle(Color.pTeal)
                    Text("Vive en la barra de menú").font(.title.bold())
                    Text("Arriba a la derecha verás cuántos minutos faltan. Haz clic ahí para abrir el panel: desde él empiezas, pospones o sigues la pausa. Puedes cerrar esta ventana; la app sigue avisándote en segundo plano.")
                    Text("Durante una pausa: **Espacio** pausa o sigue, **→** pasa al siguiente paso. Todos los atajos están en el menú **Pausa**.")
                default:
                    Image(systemName: "bell.badge.fill").font(.system(size: 44)).foregroundStyle(Color.pTeal)
                    Text("Deja que te avisemos").font(.title.bold())
                    Text("Sin permiso de notificaciones, solo te enterarás de la pausa si tienes la ventana a la vista. Nunca enviamos nada fuera de tu Mac.")
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
            HStack {
                if page > 0 { Button("Atrás") { page -= 1 } }
                Spacer()
                if page < 2 {
                    Button("Continuar") { page += 1 }.keyboardShortcut(.defaultAction)
                } else {
                    Button("Ahora no") { m.finishOnboarding() }
                    Button("Permitir avisos") { m.requestNotifications { m.finishOnboarding() } }
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(28)
        .frame(width: 460, height: 380)
    }
}

// MARK: - Pausa (temporizador)

struct PauseView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let phase = m.phase
        let tint: Color = phase == .due ? .pClaret : .pTeal
        Group {
            if phase == .session, let s = m.session {
                SessionView(session: s)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        NotificationBanner()
                        if !m.toRate.isEmpty { RatingCard().modifier(LightCard()) }
                        if m.followUp != nil { FollowUpCard().modifier(LightCard()) }
                        if m.onHold {
                            HoldCard { m.pane = .aches }.modifier(LightCard())
                        } else if phase == .offHours {
                            offHours
                        } else {
                            ViewThatFits(in: .horizontal) {
                                HStack(alignment: .center, spacing: 40) { ring(phase); details(phase, tint) }
                                VStack(alignment: .leading, spacing: 24) { ring(phase).frame(maxWidth: .infinity); details(phase, tint) }
                            }
                        }
                    }
                    .padding(32)
                    .frame(maxWidth: 1000, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(tint)
        .foregroundStyle(.white)
    }

    // Fuera de horario: solo lo que aplica (H8)
    var offHours: some View {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es")
        let cal = Calendar.current
        df.dateFormat = cal.isDateInToday(m.next) ? "'hoy a las' HH:mm"
            : cal.isDateInTomorrow(m.next) ? "'mañana a las' HH:mm" : "'el' EEEE 'a las' HH:mm"
        return VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "moon.zzz.fill").font(.system(size: 44))
            Text("Fuera de tu jornada").font(.system(size: 40, weight: .heavy))
            Text("La próxima pausa llegará \(df.string(from: m.next)). Hasta entonces no sonará nada.")
                .font(.title3)
            Button("Hacer una pausa igualmente") { m.start() }
                .buttonStyle(HeroButton(primary: true))
        }
        .padding(.top, 40)
    }

    // Anillo
    @ViewBuilder func ring(_ phase: Phase) -> some View {
        let v = ringValues(phase)
        ZStack {
            Circle().stroke(Color.white.opacity(0.22), lineWidth: 14)
            Circle().trim(from: 0, to: v.progress)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .linear(duration: 0.9), value: v.progress)
            VStack(spacing: 4) {
                Text(v.kicker).font(.callout.weight(.medium))
                Text(v.big).font(.system(size: 58, weight: .heavy, design: .rounded)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.4)
                if !v.sub.isEmpty { Text(v.sub).font(.callout.weight(.medium)) }
            }
            .padding(34)
        }
        .frame(width: 260, height: 260)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(v.kicker)
        .accessibilityValue("\(v.big). \(v.sub)")
    }

    struct RingValues { var kicker: String; var big: String; var sub: String; var progress: Double }

    func ringValues(_ phase: Phase) -> RingValues {
        switch phase {
        case .session:
            guard let s = m.session else { return RingValues(kicker: "", big: "", sub: "", progress: 0) }
            let e = ex(s.ids[s.i])
            let step = e.steps[min(s.st, e.steps.count - 1)]
            return RingValues(kicker: s.running ? "Quedan" : "En pausa", big: clock(s.left),
                              sub: "Paso \(s.st + 1) de \(e.steps.count)",
                              progress: Double(s.left) / Double(max(step.sec, 1)))
        case .due:
            let tot = (m.plan ?? []).reduce(0) { $0 + ex($1).sec }
            return RingValues(kicker: "Ya toca", big: durText(tot), sub: "en total", progress: 1)
        case .idle, .offHours:
            let left = Int(m.next.timeIntervalSince(m.now))
            let p = Double(left) / Double(m.settings.interval * 60)
            if m.held { return RingValues(kicker: "En reunión", big: "Luego", sub: "te aviso al terminar", progress: 1) }
            return RingValues(kicker: m.mutedUntil != nil ? "Silenciado hasta" : "Próxima pausa en",
                              big: m.mutedUntil != nil ? m.timeText(m.next) : clock(left),
                              sub: m.mutedUntil != nil ? "" : "a las \(m.timeText(m.next))",
                              progress: min(1, max(0, p)))
        }
    }

    // Texto y botones
    @ViewBuilder func details(_ phase: Phase, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if m.mutedUntil != nil {
                Text("Avisos silenciados").font(.system(size: 40, weight: .heavy))
                Text("No sonará nada hasta las \(m.timeText(m.next)). Después volverá el ritmo normal.").font(.title3)
                HStack(spacing: 10) {
                    Button(L.unmute) { m.unmute() }.buttonStyle(HeroButton(primary: true, tint: tint))
                    Button(L.start) { m.start() }.buttonStyle(HeroButton())
                }
            } else {
                let list = (m.plan ?? []).map { ex($0) }
                let tot = list.reduce(0) { $0 + $1.sec }
                Text(phase == .due ? "Hora de tu pausa activa" : (m.held ? "Tu pausa espera" : "Lo que viene")).font(.system(size: 40, weight: .heavy))
                Text(phase == .due ? "Esto es lo que toca. Puedes cambiar cualquier ejercicio cuando empieces."
                                   : (list.isEmpty ? "Con tus molestias no queda ningún ejercicio marcado. Marca alguno suave en Ejercicios, o camina un poco."
                                                   : "Una pausa de \(durText(tot)). Si te apetece, adelántala."))
                    .font(.title3)
                VStack(spacing: 8) {
                    ForEach(list) { e in
                        HStack(spacing: 10) {
                            FigureThumb(exercise: e).frame(width: 48, height: 48)
                                .background(Color(hex: 0xe4eee8), in: RoundedRectangle(cornerRadius: 8))
                            Text(e.name).fontWeight(.semibold)
                            Spacer()
                            Text(durText(e.sec))
                        }
                        .padding(12)
                        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                    }
                }
                HStack(spacing: 10) {
                    Button(L.start) { m.start() }
                        .buttonStyle(HeroButton(primary: true, tint: tint))
                        .keyboardShortcut(.defaultAction)
                    if phase == .due {
                        Button(L.snooze) { m.snooze(10) }.buttonStyle(HeroButton())
                    }
                    Menu("Más") {
                        Button(L.reroll) { m.reroll() }
                        if phase == .due {
                            Button(L.skip) { m.skip() }
                        } else {
                            Button(L.mute) { m.snooze(60) }
                        }
                        Divider()
                        Button("Hoy me molesta…") { m.pane = .aches; m.report = ReportRequest() }
                    }
                    .menuStyle(.borderlessButton)
                    .tint(.white)
                    .foregroundStyle(.white)
                    .fixedSize()
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white, lineWidth: 1.5))
                }
            }
        }
        .frame(maxWidth: 580, alignment: .leading)
    }
}

// MARK: - Pausa en curso: la escena es la protagonista

struct SessionView: View {
    @EnvironmentObject var m: AppModel
    let session: Session

    var body: some View {
        let s = session
        let e = ex(s.ids[s.i])
        let step = e.steps[min(s.st, e.steps.count - 1)]
        // GeometryReader: la pausa se adapta a la ventana y nunca le pide más altura.
        GeometryReader { geo in
        VStack(spacing: 0) {
            SceneView(session: s)
                .frame(minHeight: 0, maxHeight: .infinity)
                .overlay(alignment: .topLeading) { StepCard(session: s, title: 27).padding(18) }
                .overlay(alignment: .topTrailing) { TimerRing(session: s, size: 78).padding(18) }
            VStack(alignment: .leading, spacing: 12) {
                NotificationBanner()
                HStack(spacing: 4) {
                    ForEach(e.steps.indices, id: \.self) { i in
                        Capsule().fill(Color.white.opacity(i <= s.st ? 1 : 0.3)).frame(height: 5)
                    }
                }
                .accessibilityHidden(true)
                HStack(spacing: 10) {
                    Text(e.name).font(.title2.weight(.heavy))
                    if s.ids.count > 1 { Text("\(s.i + 1) de \(s.ids.count)").font(.title3) }
                    Spacer()
                    Chips(goals: e.goals, seat: e.seat)
                }
                Text(e.how).font(.title3).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    controls(s)
                    Spacer()
                    // H6: lo que viene, para no tener que recordarlo
                    let up = m.upcoming()
                    VStack(alignment: .trailing, spacing: 2) {
                        if let t = up.then { Text("Luego: \(t)") }
                        if let a = up.after { Text("Después: \(a)") }
                    }
                    .font(.callout.weight(.medium))
                    .lineLimit(1)
                }
            }
            .padding(.horizontal, 24).padding(.vertical, 18)
            .background(Color.pTeal)
            .layoutPriority(1)
        }
        .frame(width: geo.size.width, height: geo.size.height)
        .clipped()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(e.name). \(step.label)")
    }

    // H8: un principal, un secundario y el resto en "Más"
    @ViewBuilder func controls(_ s: Session) -> some View {
        Button(s.running ? L.pause : L.resume) { m.togglePause() }
            .buttonStyle(HeroButton(primary: true))
            .keyboardShortcut(.space, modifiers: [])
            .help("Espacio")
        Button(L.nextStep) { m.nextStep() }
            .buttonStyle(HeroButton())
            .keyboardShortcut(.rightArrow, modifiers: [])
            .help("Flecha derecha")
        Button {
            let all = SoundMode.allCases
            let i = all.firstIndex(of: m.settings.soundMode) ?? 0
            m.settings.soundModeRaw = all[(i + 1) % all.count].rawValue
        } label: {
            Image(systemName: m.settings.soundMode.icon).frame(width: 22)
        }
        .buttonStyle(HeroButton())
        .help("Sonido: \(m.settings.soundMode.title). Pulsa para cambiar.")
        .accessibilityLabel("Sonido")
        .accessibilityValue(m.settings.soundMode.title)
        Menu("Más") {
            Button(L.prevStep) { m.previousStep() }
                .disabled(s.i == 0 && s.st == 0)
            Button(L.swap) { m.swap() }
            Button("No volver a sugerir este ejercicio") {
                let e = ex(s.ids[s.i])
                if m.settings.isOn(e.id) && m.toggle(e) { m.swap(); m.showToast("\(e.name) no volverá a salir. Puedes marcarlo otra vez en Ejercicios.") }
            }
            Button("Me molesta algo…") {
                if s.running { m.togglePause() }
                m.pane = .aches; m.report = ReportRequest()
            }
            Divider()
            Button(L.finish) { m.finish(done: false) }
        }
        .menuStyle(.borderlessButton)
        .tint(.white)
        .foregroundStyle(.white)
        .fixedSize()
        .padding(.horizontal, 12)
        .frame(minHeight: 44)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white, lineWidth: 1.5))
    }
}

// MARK: - Hoy

struct TodayView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        let done = m.todayDone
        let counts = m.countsToday()
        let mx = max(1, counts.values.max() ?? 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                Text("Hoy").font(.system(size: 32, weight: .heavy))
                if done.isEmpty {
                    // Estado vacío con siguiente paso
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Aún no has hecho pausas hoy.").font(.title3.weight(.semibold))
                        Text(m.inWork(m.now) ? "La próxima llega a las \(m.timeText(m.next))." : "Tu jornada aún no ha empezado.")
                            .foregroundStyle(.secondary)
                        Button(L.start) { m.start() }.buttonStyle(.borderedProminent).tint(Color.pTeal)
                    }
                } else {
                    HStack(spacing: 18) {
                        stat("\(done.count)", done.count == 1 ? "pausa hecha" : "pausas hechas")
                        stat("\(done.reduce(0) { $0 + $1.sec } / 60)", "minutos activos")
                        stat("\(m.streak)", m.streak == 1 ? "día seguido" : "días seguidos")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Ejercicios por objetivo").font(.headline)
                        ForEach(Goal.allCases) { g in
                            let n = counts[g] ?? 0
                            HStack {
                                Text(g.name).frame(width: 150, alignment: .leading)
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.secondary.opacity(0.2))
                                        Capsule().fill(g.color).frame(width: geo.size.width * CGFloat(n) / CGFloat(mx))
                                    }
                                }
                                .frame(height: 12)
                                Text("\(n)").monospacedDigit().frame(width: 28, alignment: .trailing)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(g.name): \(n)")
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Pausas por día").font(.headline)
                    Chart(m.week) { d in
                        BarMark(x: .value("Día", d.label), y: .value("Pausas", d.count))
                            .foregroundStyle(Color.pTeal)
                            .annotation(position: .top) { Text("\(d.count)").font(.caption) }
                    }
                    .chartYAxis(.hidden)
                    .frame(height: 180)
                }
            }
            .padding(28)
        }
    }

    func stat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(v).font(.system(size: 44, weight: .heavy, design: .rounded)).foregroundStyle(Color.pClaret)
            Text(l).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Ajustes

struct SettingsView: View {
    @EnvironmentObject var m: AppModel
    @State private var loginOn = SMAppService.mainApp.status == .enabled
    private let dayNames = [(2, "Lun"), (3, "Mar"), (4, "Mié"), (5, "Jue"), (6, "Vie"), (7, "Sáb"), (1, "Dom")]

    func date(_ minutes: Int) -> Date {
        Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(minutes * 60))
    }

    func time(_ kp: WritableKeyPath<Settings, Int>) -> Binding<Date> {
        Binding(
            get: { date(m.settings[keyPath: kp]) },
            set: { d in
                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                m.settings[keyPath: kp] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            })
    }

    var body: some View {
        Form {
            if m.notificationsAllowed == false {
                Section { NotificationBanner() }
            }
            UpdateSection()
            Section("Ritmo") {
                Picker("Cada cuánto avisar", selection: $m.settings.interval) {
                    Text("20 minutos").tag(20); Text("25 minutos").tag(25)
                    Text("30 minutos (recomendado)").tag(30); Text("45 minutos").tag(45); Text("60 minutos").tag(60)
                }
                Picker("Duración de cada pausa", selection: $m.settings.duration) {
                    Text("Unos 2 minutos").tag(2); Text("Unos 3 minutos").tag(3); Text("Unos 5 minutos").tag(5)
                }
            }
            Section {
                // H5: el fin solo puede ser al menos 30 min después del inicio
                DatePicker("Empiezo a trabajar", selection: time(\.start),
                           in: date(0)...date(m.settings.end - 30), displayedComponents: .hourAndMinute)
                DatePicker("Termino", selection: time(\.end),
                           in: date(m.settings.start + 30)...date(24 * 60 - 1), displayedComponents: .hourAndMinute)
                HStack {
                    ForEach(dayNames.indices, id: \.self) { idx in
                        let d = dayNames[idx]
                        Toggle(d.1, isOn: Binding(
                            get: { m.settings.days.contains(d.0) },
                            set: { on in
                                var s = m.settings.days.filter { $0 != d.0 }
                                if on { s.append(d.0) }
                                if s.isEmpty { return }   // al menos un día
                                m.settings.days = s.sorted()
                            }))
                        .toggleStyle(.button)
                        .accessibilityLabel(d.1)
                    }
                }
            } header: {
                Text("Jornada")
            } footer: {
                Text("La jornada dura al menos 30 minutos y tiene al menos un día. Las pausas solo suenan dentro de ella.")
            }
            Section {
                Picker("Sonidos de ritmo", selection: Binding(get: { m.settings.soundMode },
                                                              set: { m.settings.soundModeRaw = $0.rawValue })) {
                    ForEach(SoundMode.allCases) { Text($0.title).tag($0) }
                }
                HStack {
                    Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                    Slider(value: Binding(get: { m.settings.soundVolume }, set: { m.settings.volume = $0 }), in: 0...1)
                        .accessibilityLabel("Volumen")
                    Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
                    Button("Probar") { Sounds.preview() }
                }
                .disabled(m.settings.soundMode == .silent)
            } header: {
                Text("Sonido")
            } footer: {
                Text("Ritmo completo marca cada respiración, repetición y paso. Solo cambios suena al cambiar de paso y en la cuenta atrás. Con auriculares se nota el lado izquierdo y el derecho.")
            }
            Section {
                Toggle("Esperar si estoy en una reunión", isOn: Binding(get: { m.settings.waitsMeetings }, set: { m.settings.waitMeetings = $0 }))
                Toggle("Empezar la cuenta de nuevo si me levanto", isOn: Binding(get: { m.settings.resetsAway }, set: { m.settings.resetAway = $0 }))
                Toggle("Avisar en la barra de menú un minuto antes", isOn: Binding(get: { m.settings.warnsBefore }, set: { m.settings.preNotice = $0 }))
            } header: {
                Text("Buen momento")
            } footer: {
                Text("Estás en una reunión si otra app usa la cámara o el micrófono, y te levantaste si pasan 5 minutos sin teclado ni ratón. La app solo mira si están en uso: no graba, no escucha y no guarda nada.")
            }
            CharacterSection()
            Section("Tu espacio") {
                Toggle("Modo discreto: solo ejercicios que se hacen sentado sin llamar la atención", isOn: $m.settings.quiet)
                Toggle(isOn: Binding(get: { m.settings.hasWheels }, set: { m.settings.chairWheels = $0 })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Mi silla tiene ruedas")
                        Text("No te propondremos ejercicios que se apoyan en la silla, como los fondos.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Section {
                Toggle("Mostrar el icono en el Dock", isOn: Binding(get: { m.settings.showsInDock },
                                                                 set: { m.settings.showInDock = $0; m.applyDockPolicy(windowOpen: true) }))
                Toggle(isOn: Binding(get: { m.settings.bringsToFront }, set: { m.settings.bringToFront = $0 })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Traer esta ventana al frente cuando toque la pausa")
                        Text("Si está apagado, solo te avisa la notificación y el icono de la barra de menú.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Segundo plano")
            } footer: {
                Text("Cerrar la ventana no cierra la app: sigue en la barra de menú y te avisa a su hora.")
            }
            Section("Al iniciar sesión") {
                Toggle("Abrir Pausa activa al iniciar sesión", isOn: Binding(
                    get: { loginOn },
                    set: { on in
                        do {
                            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                            m.loginError = nil
                        } catch {
                            // H9: explicar qué pasó y cómo seguir
                            m.loginError = "macOS no permitió el cambio. Puedes añadir Pausa Activa a mano en Ajustes del Sistema › General › Ítems de inicio."
                        }
                        loginOn = SMAppService.mainApp.status == .enabled
                    }))
                if let e = m.loginError {
                    Label(e, systemImage: "exclamationmark.triangle").font(.callout).foregroundStyle(.orange)
                }
            }
            Section {
                Text("Necesitas como mucho 1 metro libre y, para algunos ejercicios, un escritorio firme o una pared. Todo se guarda solo en este Mac.")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Ciencia

struct ScienceView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Qué dice la ciencia").font(.system(size: 32, weight: .heavy))
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 18, alignment: .top)], alignment: .leading, spacing: 18) {
                    ForEach(Goal.allCases) { g in
                        VStack(alignment: .leading, spacing: 6) {
                            Rectangle().fill(g.color).frame(height: 4)
                            Text(g.name).font(.headline)
                            Text(g.science).font(.callout).fixedSize(horizontal: false, vertical: true)
                            ForEach(g.links.indices, id: \.self) { i in
                                if let u = URL(string: g.links[i].1) { Link(g.links[i].0, destination: u).font(.callout) }
                            }
                        }
                    }
                }
                Text("**Antes de empezar.** Esto no sustituye una consulta médica. Si tienes presión alta sin controlar, problemas cardíacos, embarazo, dolor pélvico o una lesión, consulta antes. En los ejercicios isométricos respira con normalidad y nunca aguantes el aire. Para molestias de suelo pélvico, lo más eficaz es la guía de un fisioterapeuta especializado.")
                    .font(.callout)
                    .padding(14)
                    .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            }
            .padding(28)
        }
    }
}

// MARK: - Barra de menú

struct MenuLabel: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        let t = m.menuTitle
        if t.isEmpty {
            Image(systemName: "figure.walk")
        } else {
            HStack(spacing: 4) {
                Image(systemName: m.phase == .due ? "figure.walk.motion" : (m.held ? "video.fill" : (m.soon ? "figure.walk.circle.fill" : "figure.walk")))
                Text(t).monospacedDigit()
            }
        }
    }
}

// MARK: - Menú "Pausa" con atajos (H7)

struct PausaCommands: Commands {
    @ObservedObject var m: AppModel

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button("Buscar actualizaciones…") { m.lookForUpdates() }
        }
        CommandMenu("Pausa") {
            Button(L.start) { m.start(); m.showWindow() }
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(m.session != nil)
            Button(m.session?.running == false ? L.resume : L.pause) { m.togglePause() }
                .disabled(m.session == nil)
            Button(L.nextStep) { m.nextStep() }
                .keyboardShortcut(.rightArrow, modifiers: .command)
                .disabled(m.session == nil)
            Button(L.prevStep) { m.previousStep() }
                .keyboardShortcut(.leftArrow, modifiers: .command)
                .disabled(m.session == nil)
            Button(L.swap) { m.swap() }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(m.session == nil)
            Button(L.finish) { m.finish(done: false) }
                .keyboardShortcut(".", modifiers: .command)
                .disabled(m.session == nil)
            Divider()
            Button(L.snooze) { m.snooze(10) }
                .keyboardShortcut("d", modifiers: .command)
                .disabled(m.session != nil)
            Button(L.reroll) { m.reroll() }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(m.session != nil)
            Button("Hoy me molesta…") { m.showWindow(.aches); m.report = ReportRequest() }
                .keyboardShortcut("m", modifiers: [.command, .shift])
        }
    }
}
