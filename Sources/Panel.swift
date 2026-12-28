import SwiftUI

/// Panel de la barra de menú: estado arriba, una acción principal, el resto discreto.
struct PanelView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let phase = m.phase
        VStack(alignment: .leading, spacing: 14) {
            header(phase)
            if m.onHold && phase != .session {
                HoldCard { open(.aches) }
            } else {
                hero(phase)
                if phase != .session && phase != .offHours && m.mutedUntil == nil { upcoming }
                actions(phase)
            }
            if phase != .session {
                if !m.toRate.isEmpty { RatingCard() }
                FollowUpCard()
                HStack {
                    RoutineMenu()
                    Spacer()
                    Button("Hoy me molesta…") { open(.aches); m.report = ReportRequest() }.buttonStyle(.borderless)
                }
                .font(.callout)
            }
            UpdateRow()
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 320)
        .onAppear { m.openWindowAction = { openWindow(id: "main") } }
    }

    // MARK: Cabecera

    func status(_ phase: Phase) -> (String, Color) {
        switch phase {
        case .session: return ("Pausa en curso", .pTeal)
        case .due: return ("Toca moverse", .pClaret)
        case .offHours: return ("Fuera de tu jornada", .secondary)
        case .idle:
            if m.mutedUntil != nil { return ("Silenciado hasta las \(m.timeText(m.next))", .orange) }
            if m.held { return ("En reunión: te aviso al terminar", .orange) }
            let end = Calendar.current.startOfDay(for: m.now).addingTimeInterval(Double(m.settings.end * 60))
            return ("En jornada hasta las \(m.timeText(end))", .green)
        }
    }

    func header(_ phase: Phase) -> some View {
        let st = status(phase)
        return HStack(spacing: 10) {
            ZStack {
                Circle().fill(Color.pTeal)
                Image(systemName: "figure.walk").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
            }
            .frame(width: 30, height: 30)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Pausa activa").font(.headline)
                HStack(spacing: 5) {
                    Circle().fill(st.1).frame(width: 7, height: 7)
                    Text(st.0).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Menu {
                Picker("Sonido", selection: Binding(get: { m.settings.soundMode },
                                                    set: { m.settings.soundModeRaw = $0.rawValue })) {
                    ForEach(SoundMode.allCases) { Label($0.title, systemImage: $0.icon).tag($0) }
                }
                Divider()
                Button("Elegir ejercicios…") { open(.exercises) }
                Button("Ajustes…") { open(.settings) }
                Button("Buscar actualizaciones…") { m.openWindowAction = { openWindow(id: "main") }; m.lookForUpdates() }
            } label: {
                Image(systemName: "gearshape")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Ajustes")
        }
    }

    // MARK: Zona principal

    @ViewBuilder func hero(_ phase: Phase) -> some View {
        switch phase {
        case .session:
            if let s = m.session {
                let e = ex(s.ids[s.i])
                let step = e.steps[min(s.st, e.steps.count - 1)]
                VStack(spacing: 6) {
                    SceneView(session: s)
                        .frame(height: 196)
                        .overlay(alignment: .topTrailing) { TimerRing(session: s, size: 46).padding(8) }
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    Text(step.label).font(.title3.weight(.bold)).multilineTextAlignment(.center)
                    Text(e.name + (s.ids.count > 1 ? " · \(s.i + 1) de \(s.ids.count)" : ""))
                        .font(.callout).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        case .offHours:
            HStack(spacing: 14) {
                Image(systemName: "moon.zzz.fill").font(.system(size: 30)).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hasta mañana").font(.title3.weight(.bold))
                    Text("La próxima pausa llega \(nextText).").font(.callout).foregroundStyle(.secondary)
                }
            }
        default:
            let due = phase == .due
            let left = Int(m.next.timeIntervalSince(m.now))
            let prog = due ? 1 : min(1, max(0, Double(left) / Double(m.settings.interval * 60)))
            let tint: Color = due ? .pClaret : .pTeal
            HStack(spacing: 16) {
                ZStack {
                    Circle().stroke(tint.opacity(0.18), lineWidth: 8)
                    Circle().trim(from: 0, to: prog)
                        .stroke(tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(due ? "Ya" : (m.mutedUntil != nil || m.held ? "—" : "\(max(1, Int(ceil(Double(left) / 60))))"))
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                }
                .frame(width: 84, height: 84)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(due ? "La pausa ya toca" : "Faltan \(max(1, left / 60)) minutos")
                VStack(alignment: .leading, spacing: 3) {
                    Text(due ? "Hora de tu pausa" : (m.mutedUntil != nil ? "Avisos silenciados" : (m.held ? "Tu pausa espera" : "Próxima pausa")))
                        .font(.title3.weight(.bold))
                    Text(due ? "\(durText(planSeconds)) en total"
                             : (m.mutedUntil != nil ? "Vuelven a las \(m.timeText(m.next))"
                                                     : m.held ? "Al terminar la reunión · \(durText(planSeconds))"
                                                     : "a las \(m.timeText(m.next)) · \(durText(planSeconds))"))
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
    }

    var planSeconds: Int { (m.plan ?? []).reduce(0) { $0 + ex($1).sec } }

    var nextText: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "es")
        let cal = Calendar.current
        f.dateFormat = cal.isDateInToday(m.next) ? "'hoy a las' HH:mm"
            : cal.isDateInTomorrow(m.next) ? "'mañana a las' HH:mm" : "'el' EEEE 'a las' HH:mm"
        return f.string(from: m.next)
    }

    var upcoming: some View {
        VStack(spacing: 6) {
            ForEach(m.plan ?? [], id: \.self) { id in
                let e = ex(id)
                HStack(spacing: 10) {
                    FigureThumb(exercise: e)
                        .frame(width: 40, height: 40)
                        .background(Color(hex: 0xe4eee8), in: RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(e.name).font(.callout.weight(.semibold)).lineLimit(1)
                        Text(e.goals.map { $0.name }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Text(durText(e.sec)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                }
            }
        }
    }

    // MARK: Acciones

    func primary(_ title: String, tint: Color = .pTeal, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).fontWeight(.semibold).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .tint(tint)
        .controlSize(.large)
        .keyboardShortcut(.defaultAction)
    }

    func secondary(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).frame(maxWidth: .infinity) }
            .buttonStyle(.bordered)
            .controlSize(.regular)
    }

    @ViewBuilder func actions(_ phase: Phase) -> some View {
        switch phase {
        case .session:
            if let s = m.session {
                primary(s.running ? L.pause : L.resume) { m.togglePause() }
                HStack {
                    secondary(L.nextStep) { m.nextStep() }
                    secondary(L.finish) { m.finish(done: false) }
                }
            }
        case .due:
            primary(L.start, tint: .pClaret) { m.start() }
            HStack {
                secondary(L.snooze) { m.snooze(10) }
                secondary(L.skip) { m.skip() }
            }
        case .idle:
            if m.mutedUntil != nil {
                primary(L.unmute) { m.unmute() }
            } else {
                primary(L.start) { m.start() }
                HStack {
                    secondary(L.reroll) { m.reroll() }
                    secondary(L.mute) { m.snooze(60) }
                }
            }
        case .offHours:
            secondary("Hacer una pausa igualmente") { m.start() }
        }
    }

    // MARK: Pie

    var footer: some View {
        let done = m.todayDone
        let mins = done.reduce(0) { $0 + $1.sec } / 60
        return HStack(spacing: 14) {
            Text(done.isEmpty ? "Aún sin pausas hoy" : "Hoy: \(done.count) \(done.count == 1 ? "pausa" : "pausas") · \(mins) min")
                .font(.caption).foregroundStyle(.secondary)
            Spacer()
            Button { open(.pause) } label: { Image(systemName: "macwindow") }
                .buttonStyle(.borderless).help(L.open).accessibilityLabel(L.open)
            Button { NSApplication.shared.terminate(nil) } label: { Image(systemName: "power") }
                .buttonStyle(.borderless).help("Salir de Pausa activa").accessibilityLabel("Salir")
        }
    }

    func open(_ pane: Pane) {
        m.applyDockPolicy(windowOpen: true)
        m.pane = pane
        NSApp.activate(ignoringOtherApps: true)
        if let w = NSApp.windows.first(where: { $0.title == "Pausa activa" }) {
            w.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
    }
}
