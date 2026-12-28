import SwiftUI

// MARK: - Qué ejercicios quiero, por categoría

struct ExercisesView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        let on = EXERCISES.filter { m.settings.isOn($0.id) }.count
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Ejercicios").font(.system(size: 32, weight: .heavy))
                    Text("Solo te sugerimos los que están a color. Haz clic en uno para quitarlo o volver a ponerlo; si quitas todos los de una categoría, queda apagada.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 10) {
                        Text("\(on) de \(EXERCISES.count) marcados").fontWeight(.semibold).monospacedDigit()
                        if on < EXERCISES.count {
                            Button("Marcar todos") { m.settings.disabled = nil }
                        }
                        Spacer()
                        Menu("Prioridades rápidas") {
                            ForEach(PRESETS) { p in Button(p.name) { m.applyPreset(p) } }
                        }
                        .fixedSize()
                    }
                }
                ForEach(Goal.allCases) { g in CategorySection(goal: g) }
            }
            .padding(28)
        }
    }
}

struct CategorySection: View {
    @EnvironmentObject var m: AppModel
    let goal: Goal

    var body: some View {
        let list = goal.exercises
        let on = list.filter { m.settings.isOn($0.id) }.count
        let active = on > 0
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Button { m.toggle(goal) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: on == list.count ? "checkmark.square.fill" : (active ? "minus.square.fill" : "square"))
                            .font(.title2)
                            .foregroundStyle(active ? goal.color : Color.secondary)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(goal.name).font(.title3.weight(.bold))
                                .foregroundStyle(active ? Color.primary : Color.secondary)
                            Text(active ? "\(goal.detail) · \(on) de \(list.count)" : "Apagada: no se sugiere nada de esta categoría")
                                .font(.callout).foregroundStyle(.secondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(on == list.count ? "Quitar toda la categoría" : "Marcar toda la categoría")
                .accessibilityLabel(goal.name)
                .accessibilityValue(active ? "\(on) de \(list.count) marcados" : "Apagada")
                Spacer()
                if active {
                    Picker("Frecuencia de \(goal.name)", selection: Binding(get: { m.settings.level(goal) },
                                                                            set: { m.settings.weights[goal.rawValue] = $0 })) {
                        Text("Poco").tag(1); Text("Normal").tag(2); Text("Mucho").tag(3)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                    .help("Cada cuánto sale esta categoría")
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12, alignment: .top)], alignment: .leading, spacing: 12) {
                ForEach(list) { e in ExerciseTile(exercise: e) }
            }
        }
    }
}

struct ExerciseTile: View {
    @EnvironmentObject var m: AppModel
    @State private var showInfo = false
    let exercise: Exercise

    var body: some View {
        let e = ex(exercise.id)
        let on = m.settings.isOn(e.id)
        let color = e.goals[0].color
        VStack(alignment: .leading, spacing: 0) {
            Button { m.toggle(e) } label: {
                VStack(alignment: .leading, spacing: 6) {
                    FigureThumb(exercise: e)
                        .frame(height: 116)
                        .frame(maxWidth: .infinity)
                        .background(Color(hex: 0xe4eee8), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(on ? color : Color.gray)
                                .padding(6)
                        }
                    Text(e.name).font(.callout.weight(.semibold)).lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 34, alignment: .topLeading)
                }
                .contentShape(Rectangle())
                .grayscale(on ? 0 : 1)
                .opacity(on ? 1 : 0.62)
            }
            .buttonStyle(.plain)
            .help(on ? "Quitar de mis pausas" : "Volver a sugerirlo")
            .accessibilityLabel(e.name)
            .accessibilityValue(on ? "Marcado" : "Desmarcado, no se sugiere")
            .accessibilityAddTraits(on ? .isSelected : [])
            HStack(spacing: 6) {
                Text(durText(e.sec)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                Spacer()
                Button { showInfo = true } label: { Image(systemName: "info.circle") }
                    .buttonStyle(.borderless)
                    .help("Cómo se hace")
                    .accessibilityLabel("Cómo se hace \(e.name)")
                    .popover(isPresented: $showInfo) { info(e) }
                Button { m.start(ids: [e.id]) } label: { Image(systemName: "play.fill") }
                    .buttonStyle(.borderless)
                    .help("Hacer ahora")
                    .accessibilityLabel("Hacer ahora \(e.name)")
            }
            if on, let why = m.exclusion(e) {
                Text(why).font(.caption).foregroundStyle(.orange).padding(.top, 2)
            }
        }
        .padding(10)
        .background(on ? color.opacity(0.10) : Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? color.opacity(0.55) : Color.secondary.opacity(0.18), lineWidth: 1.5))
    }

    func info(_ e: Exercise) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(e.name).font(.headline)
            Chips(goals: e.goals, seat: e.seat)
            Text(e.how).fixedSize(horizontal: false, vertical: true)
            if Tuning.canTune(e) {
                Picker("Tu medida", selection: Binding(get: { m.tune[e.id] ?? 0 }, set: { m.setTune(e.id, $0) })) {
                    ForEach(Array(Tuning.range), id: \.self) { Text(Tuning.label($0)).tag($0) }
                }
                .disabled(m.session != nil)
            }
            Button("Hacer ahora") { showInfo = false; m.start(ids: [e.id]) }
        }
        .padding(16)
        .frame(width: 320)
    }
}
