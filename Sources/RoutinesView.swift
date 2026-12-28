import SwiftUI

// MARK: - Rutinas propias

struct RoutineMenu: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        if !m.routines.isEmpty {
            Menu("Rutinas") {
                ForEach(m.routines) { r in
                    Button("\(r.name) · \(durText(r.sec))") { m.start(r) }.disabled(r.ids.isEmpty)
                }
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
    }
}

struct RoutinesView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Rutinas").font(.system(size: 32, weight: .heavy))
                    Text("Combinaciones tuyas para empezar cuando quieras, desde aquí o desde la barra de menú.")
                        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Button("Nueva rutina") { m.routines.append(Routine(name: "Mi rutina", ids: [])) }
                }
                if m.routines.isEmpty {
                    Text("Aún no tienes rutinas. Crea una y añádele ejercicios.").foregroundStyle(.secondary)
                }
                ForEach(m.routines) { r in RoutineCard(routine: r) }
            }
            .padding(28)
            .frame(maxWidth: 820, alignment: .leading)
        }
    }
}

struct RoutineCard: View {
    @EnvironmentObject var m: AppModel
    @State private var askDelete = false
    let routine: Routine

    func change(_ f: (inout Routine) -> Void) {
        guard let i = m.routines.firstIndex(where: { $0.id == routine.id }) else { return }
        f(&m.routines[i])
    }

    var body: some View {
        let r = routine
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                TextField("Nombre", text: Binding(get: { r.name }, set: { v in change { $0.name = v } }))
                    .font(.title3.weight(.bold))
                    .accessibilityLabel("Nombre de la rutina")
                Text(durText(r.sec)).foregroundStyle(.secondary).monospacedDigit()
                Button("Empezar") { m.start(r) }
                    .buttonStyle(.borderedProminent).tint(Color.pTeal)
                    .disabled(r.ids.isEmpty || m.session != nil)
            }
            ForEach(r.ids.indices, id: \.self) { i in line(i) }
            HStack {
                Menu("Añadir ejercicio") {
                    ForEach(Goal.allCases) { g in
                        Menu(g.name) {
                            ForEach(g.exercises) { e in
                                Button("\(e.name) · \(durText(ex(e.id).sec))") { change { $0.ids.append(e.id) } }
                            }
                        }
                    }
                }
                .fixedSize()
                Spacer()
                Button("Borrar rutina…") { askDelete = true }.buttonStyle(.borderless)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .confirmationDialog("¿Borrar «\(r.name)»?", isPresented: $askDelete) {
            Button("Borrar", role: .destructive) { m.routines.removeAll { $0.id == r.id } }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Los ejercicios siguen disponibles; solo se borra la combinación.")
        }
    }

    @ViewBuilder func line(_ i: Int) -> some View {
        if i < routine.ids.count {
            let e = ex(routine.ids[i])
            HStack(spacing: 10) {
                FigureThumb(exercise: e).frame(width: 40, height: 40)
                    .background(Color(hex: 0xe4eee8), in: RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 0) {
                    Text(e.name).fontWeight(.semibold)
                    if let a = m.blocker(e.id) {
                        Text("Se salta: molestia de \(a.area.name.lowercased())").font(.caption).foregroundStyle(.orange)
                    }
                }
                Spacer()
                Text(durText(e.sec)).font(.callout).foregroundStyle(.secondary).monospacedDigit()
                Button { change { $0.ids.swapAt(i, i - 1) } } label: { Image(systemName: "arrow.up") }
                    .disabled(i == 0).help("Subir").accessibilityLabel("Subir \(e.name)")
                Button { change { $0.ids.swapAt(i, i + 1) } } label: { Image(systemName: "arrow.down") }
                    .disabled(i == routine.ids.count - 1).help("Bajar").accessibilityLabel("Bajar \(e.name)")
                Button { change { $0.ids.remove(at: i) } } label: { Image(systemName: "minus.circle") }
                    .help("Quitar").accessibilityLabel("Quitar \(e.name)")
            }
            .buttonStyle(.borderless)
        }
    }
}
