import SwiftUI

// MARK: - Puente entre la escena y SwiftUI

extension RGBA { var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) } }

extension GraphicsContext {
    func paint(_ ops: [Op]) {
        for op in ops {
            var p = Path()
            for s in op.segs {
                switch s {
                case .move(let a): p.move(to: a)
                case .line(let a): p.addLine(to: a)
                case .curve(let a, let b, let c): p.addCurve(to: c, control1: a, control2: b)
                case .close: p.closeSubpath()
                }
            }
            let shading: Shading
            switch op.paint {
            case .solid(let c): shading = .color(c.color)
            case .linear(let a, let b, let s, let e):
                shading = .linearGradient(Gradient(colors: [a.color, b.color]), startPoint: s, endPoint: e)
            case .radial(let a, let b, let c, let r):
                shading = .radialGradient(Gradient(colors: [a.color, b.color]), center: c, startRadius: 0, endRadius: r)
            }
            if let w = op.stroke {
                stroke(p, with: shading, style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
            } else {
                fill(p, with: shading)
            }
        }
    }
}

private func hourOf(_ d: Date) -> Double {
    let c = Calendar.current.dateComponents([.hour, .minute], from: d)
    return Double(c.hour ?? 12) + Double(c.minute ?? 0) / 60
}

/// La oficina con el personaje haciendo el paso actual, al ritmo del sonido.
struct SceneView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var memory = StageMemory()
    let session: Session

    var body: some View {
        let e = ex(session.ids[session.i])
        let step = e.steps[min(session.st, e.steps.count - 1)]
        let r = rhythm(for: e, step: step)
        let look = m.settings.look ?? Look()
        let light: Double? = m.settings.followsDaylight ? nil : 11
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !session.running)) { ctx in
            let input = SceneInput(exercise: e, step: step, rhythm: r, elapsed: m.elapsed(session, at: ctx.date),
                                   stepKey: "\(session.i)-\(e.id)-\(session.st)",
                                   clock: ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 86400),
                                   hour: hourOf(ctx.date), lightHour: light, look: look, reduceMotion: reduceMotion)
            Canvas { g, size in
                g.paint(composeScene(input, width: Double(size.width), height: Double(size.height), memory: memory))
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Lo que toca ahora, sobre la escena.
struct StepCard: View {
    @EnvironmentObject var m: AppModel
    let session: Session
    var title: CGFloat = 27

    var body: some View {
        let e = ex(session.ids[session.i])
        let step = e.steps[min(session.st, e.steps.count - 1)]
        let r = rhythm(for: e, step: step)
        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !session.running)) { ctx in
            let phase = r.state(at: m.elapsed(session, at: ctx.date)).phase.name
            VStack(alignment: .leading, spacing: 2) {
                Text(step.label)
                    .font(.system(size: title, weight: .heavy))
                    .foregroundStyle(Color(hex: 0x22303a))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if !step.label.lowercased().hasPrefix(phase.lowercased()) {
                    Text(phase).font(.title3.weight(.bold)).foregroundStyle(Color.pTeal)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: 230, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

/// Cuenta atrás del paso, pequeña y en la esquina.
struct TimerRing: View {
    @EnvironmentObject var m: AppModel
    let session: Session
    let size: CGFloat

    var body: some View {
        let e = ex(session.ids[session.i])
        let sec = Double(max(1, e.steps[min(session.st, e.steps.count - 1)].sec))
        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !session.running)) { ctx in
            let left = max(0, sec - m.elapsed(session, at: ctx.date))
            ZStack {
                Circle().fill(Color.white.opacity(0.92))
                Circle().stroke(Color.pTeal.opacity(0.18), lineWidth: size * 0.09).padding(size * 0.09)
                Circle().trim(from: 0, to: CGFloat(left / sec))
                    .stroke(Color.pTeal, style: StrokeStyle(lineWidth: size * 0.09, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(size * 0.09)
                if session.running {
                    Text("\(Int(ceil(left)))")
                        .font(.system(size: size * 0.34, weight: .heavy, design: .rounded)).monospacedDigit()
                } else {
                    Image(systemName: "pause.fill").font(.system(size: size * 0.30))
                }
            }
            .foregroundStyle(Color(hex: 0x22303a))
            .frame(width: size, height: size)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(session.running ? "Quedan \(Int(ceil(left))) segundos" : "En pausa")
        }
    }
}

/// Miniatura quieta con la postura más representativa.
struct FigureThumb: View {
    @EnvironmentObject var m: AppModel
    let exercise: Exercise

    var body: some View {
        let look = m.settings.look ?? Look()
        let e = exercise
        Canvas { g, size in
            g.paint(composeThumb(e, width: Double(size.width), height: Double(size.height), look: look))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Personaje y luz, en Ajustes

struct CharacterSection: View {
    @EnvironmentObject var m: AppModel

    private var look: Look { m.settings.look ?? Look() }
    private func bind<T>(_ k: WritableKeyPath<Look, T>) -> Binding<T> {
        Binding(get: { look[keyPath: k] }, set: { v in
            var l = look
            l[keyPath: k] = v
            m.settings.look = l
        })
    }

    var body: some View {
        Section {
            HStack(alignment: .center, spacing: 20) {
                FigureThumb(exercise: ex("latraise"))
                    .frame(width: 170, height: 170)
                    .background(Color(hex: 0xe4eee8), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 10) {
                    swatches("Piel", Look.skins, Look.skinNames, bind(\.skin))
                    swatches("Color de pelo", Look.hairColors, Look.hairNames, bind(\.hairColor))
                    swatches("Camiseta", Look.shirts, Look.shirtNames, bind(\.shirt))
                }
            }
            Picker("Peinado", selection: bind(\.hair)) {
                ForEach(Hair.allCases, id: \.self) { h in Text(h.title).tag(h.rawValue) }
            }
            .pickerStyle(.segmented)
            Toggle("Barba", isOn: bind(\.beard))
            Toggle("La luz de la oficina cambia con la hora", isOn: Binding(get: { m.settings.followsDaylight },
                                                                         set: { m.settings.daylight = $0 }))
        } header: {
            Text("Personaje y oficina")
        }
    }

    private func swatches(_ title: String, _ colors: [UInt32], _ names: [String], _ sel: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.callout)
            HStack(spacing: 8) {
                ForEach(colors.indices, id: \.self) { i in
                    Button { sel.wrappedValue = i } label: {
                        Circle().fill(Color(hex: colors[i]))
                            .frame(width: 24, height: 24)
                            .overlay(Circle().stroke(Color.secondary.opacity(0.4), lineWidth: 1))
                            .padding(3)
                            .overlay(Circle().stroke(sel.wrappedValue == i ? Color.pTeal : Color.clear, lineWidth: 2.5))
                    }
                    .buttonStyle(.plain)
                    .help(names[i])
                    .accessibilityLabel("\(title): \(names[i])")
                    .accessibilityAddTraits(sel.wrappedValue == i ? .isSelected : [])
                }
            }
        }
    }
}
