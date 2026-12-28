import AppKit
import Charts
import SwiftUI

struct ReportRequest: Identifiable, Equatable {
    let id = UUID()
    var area: BodyArea? = nil
    var side: String? = nil
    var strong: Bool? = nil
}

/// Tarjeta clara sobre el fondo de color de la pantalla de pausa.
struct LightCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(maxWidth: 580, alignment: .leading)
            .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(Color(nsColor: .labelColor))
    }
}

// MARK: - Tarjetas breves

/// Un clic por ejercicio. Si no contestas, no cambia nada.
struct RatingCard: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("¿Cómo te fue?").font(.headline)
                Spacer()
                Button { m.dismissRating() } label: { Image(systemName: "xmark") }
                    .buttonStyle(.borderless).accessibilityLabel("Cerrar sin contestar")
            }
            ForEach(m.toRate, id: \.self) { id in
                VStack(alignment: .leading, spacing: 4) {
                    Text(ex(id).name).font(.callout).lineLimit(1)
                    HStack(spacing: 6) {
                        Button("Fácil") { m.rate(id, 1) }.help("La próxima vez durará un poco más")
                        Button("Bien") { m.rate(id, 0) }.help("Se queda como está")
                        Button("Difícil") { m.rate(id, -1) }.help("La próxima vez será más corto y con más descanso")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(ex(id).name)
            }
        }
    }
}

struct FollowUpCard: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        switch m.followUp {
        case .week(let a):
            VStack(alignment: .leading, spacing: 8) {
                Text("¿Sigue la molestia de \(a.area.name.lowercased())?").font(.headline)
                HStack {
                    Button("Ya pasó") { m.closeAche(a.id) }
                    Button("Sigue") { m.updateAche(a.id) { $0.asked = true } }
                }
            }
        case .consult(let a):
            VStack(alignment: .leading, spacing: 8) {
                Text("\(a.area.name): más de \(a.area.weeks) semanas").font(.headline)
                Text("Cuando una molestia dura tanto, conviene que la vea un profesional. Puedes llevarle tu registro.")
                    .font(.callout).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("Ya pasó") { m.closeAche(a.id) }
                    Button("Entendido") { m.updateAche(a.id) { $0.advised = true; $0.asked = true } }
                }
            }
        case nil:
            EmptyView()
        }
    }
}

/// Señal de alarma marcada: nada de ejercicio hasta consultar.
struct HoldCard: View {
    @EnvironmentObject var m: AppModel
    let openAches: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Primero, consulta", systemImage: "cross.case.fill").font(.headline).foregroundStyle(Color.pClaret)
            Text("Marcaste una señal que necesita atención médica. No te propondremos ejercicios hasta que nos digas que ya consultaste.")
                .font(.callout).fixedSize(horizontal: false, vertical: true)
            Button("Ver mis molestias", action: openAches)
        }
    }
}

// MARK: - Pantalla Molestias

struct AchesView: View {
    @EnvironmentObject var m: AppModel
    @State private var askDelete = false

    var body: some View {
        let open = m.openAches
        let past = Array(m.aches.filter { $0.end != nil }.reversed())
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Molestias").font(.system(size: 32, weight: .heavy))
                    Text("Dinos qué te molesta y tus pausas se adaptan. No te preguntamos cada día: estar pendiente del dolor a diario puede retrasar la recuperación.")
                        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Button("Hoy me molesta…") { m.report = ReportRequest() }
                        .buttonStyle(.borderedProminent).tint(Color.pTeal).controlSize(.large)
                }
                FollowUpCard()
                if !open.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Ahora").font(.title3.weight(.bold))
                        ForEach(open) { a in AcheCard(ache: a) }
                    }
                }
                if m.aches.count >= 3 { chart }
                if !past.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Registro").font(.title3.weight(.bold))
                        ForEach(past) { a in row(a) }
                    }
                }
                if !m.aches.isEmpty {
                    HStack {
                        Button("Exportar para una consulta…") { export() }
                        Button("Borrar todo el registro…") { askDelete = true }
                    }
                    .confirmationDialog("¿Borrar todo el registro de molestias?", isPresented: $askDelete) {
                        Button("Borrar todo", role: .destructive) { m.deleteAllAches() }
                        Button("Cancelar", role: .cancel) {}
                    } message: {
                        Text("No se puede deshacer. Tus pausas dejarán de adaptarse.")
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Cuándo consultar").font(.title3.weight(.bold))
                    ForEach(BodyArea.allCases) { a in
                        DisclosureGroup(a.name) { AlarmList(area: a).padding(.vertical, 6) }
                    }
                }
                Text("Esto es información general, no un diagnóstico: solo un profesional puede confirmar la causa. El registro se guarda únicamente en este Mac.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .padding(28)
            .frame(maxWidth: 820, alignment: .leading)
        }
        .sheet(item: $m.report) { r in ReportSheet(request: r).environmentObject(m) }
    }

    struct MonthCount: Identifiable { let id: Date; let label: String; let count: Int }

    var months: [MonthCount] {
        let cal = Calendar.current
        let f = DateFormatter(); f.locale = Locale(identifier: "es"); f.dateFormat = "MMM"
        guard let first = cal.date(from: cal.dateComponents([.year, .month], from: m.now)) else { return [] }
        return (0..<6).reversed().compactMap { i in
            guard let d = cal.date(byAdding: .month, value: -i, to: first) else { return nil }
            return MonthCount(id: d, label: f.string(from: d),
                              count: m.aches.filter { cal.isDate($0.start, equalTo: d, toGranularity: .month) }.count)
        }
    }

    var chart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Molestias nuevas por mes").font(.headline)
            Chart(months) { d in
                BarMark(x: .value("Mes", d.label), y: .value("Molestias", d.count))
                    .foregroundStyle(Color.pTeal)
                    .annotation(position: .top) { Text("\(d.count)").font(.caption) }
            }
            .chartYAxis(.hidden)
            .frame(height: 140)
        }
    }

    func row(_ a: Ache) -> some View {
        HStack(spacing: 12) {
            Image(systemName: a.area.icon).frame(width: 22).foregroundStyle(Color.pTeal)
            VStack(alignment: .leading, spacing: 1) {
                Text(a.title).fontWeight(.semibold)
                Text("\(a.strong ? "Fuerte" : "Leve") · desde el \(dayText(a.start)) · \(daysText(a.days())) · \(breaksText(a.breaks))")
                    .font(.callout).foregroundStyle(.secondary)
                if !a.note.isEmpty { Text(a.note).font(.callout) }
            }
            Spacer()
            Button { m.deleteAche(a.id) } label: { Image(systemName: "trash") }
                .buttonStyle(.borderless).help("Borrar este episodio").accessibilityLabel("Borrar \(a.title)")
        }
        .padding(.vertical, 6)
    }

    func export() {
        let p = NSSavePanel()
        p.nameFieldStringValue = "Registro de molestias.csv"
        guard p.runModal() == .OK, let u = p.url else { return }
        do {
            // La marca inicial hace que Excel lea bien los acentos.
            try ("\u{FEFF}" + m.achesCSV()).write(to: u, atomically: true, encoding: .utf8)
            m.showToast("Registro guardado")
        } catch {
            m.showToast("No se pudo guardar ahí. Prueba en otra carpeta.")
        }
    }
}

func dayText(_ d: Date) -> String {
    let f = DateFormatter(); f.locale = Locale(identifier: "es"); f.dateFormat = "d 'de' MMMM"
    return f.string(from: d)
}
func daysText(_ n: Int) -> String { n == 1 ? "1 día" : "\(n) días" }
func breaksText(_ n: Int) -> String { n == 1 ? "1 pausa hecha" : "\(n) pausas hechas" }

struct AcheCard: View {
    @EnvironmentObject var m: AppModel
    let ache: Ache

    var body: some View {
        let a = ache
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: a.area.icon).font(.title2).foregroundStyle(a.strong ? Color.pClaret : Color.pTeal)
                VStack(alignment: .leading, spacing: 1) {
                    Text(a.title).font(.headline)
                    Text("\(a.strong ? "Fuerte" : "Leve") · desde el \(dayText(a.start)) · \(breaksText(a.breaks))")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Ya pasó") { m.closeAche(a.id) }.buttonStyle(.borderedProminent).tint(Color.pTeal)
            }
            if a.alarm {
                Text("Marcaste una señal de alarma. Consulta antes de volver a los ejercicios.")
                    .fontWeight(.semibold).foregroundStyle(Color.pClaret).fixedSize(horizontal: false, vertical: true)
                AlarmList(area: a.area)
                Button("Ya consulté: volver a las pausas") { m.updateAche(a.id) { $0.alarm = false } }
            } else {
                Text(a.area.tip).font(.callout).fixedSize(horizontal: false, vertical: true)
                Text(effect).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack {
                    if a.strong {
                        Button("Ya es leve") { m.updateAche(a.id) { $0.strong = false } }
                    } else {
                        Button("Ha empeorado") { m.report = ReportRequest(area: a.area, side: a.side, strong: true) }
                    }
                    Button("Borrar") { m.deleteAche(a.id) }
                }
            }
            if !a.note.isEmpty { Text(a.note).font(.callout).italic() }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }

    var effect: String {
        let names = ache.area.avoid.filter { ache.strong || !ache.area.preferMild.contains($0) }.map { ex($0).name.lowercased() }
        if names.isEmpty { return "Saldrán más los ejercicios que alivian esta zona." }
        return (ache.strong ? "Por ahora no salen: " : "Salen menos y duran menos: ") + names.joined(separator: ", ") + "."
    }
}

struct AlarmList: View {
    let area: BodyArea
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !area.emergency.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Llama a emergencias o ve a urgencias", systemImage: "phone.fill").fontWeight(.bold).foregroundStyle(Color.pClaret)
                    bullets(area.emergency)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Pide una cita cuanto antes").fontWeight(.bold)
                bullets(area.urgent)
            }
            Text("Pide una cita normal si no mejora en \(area.weeks) semanas o si vuelve una y otra vez.")
                .fixedSize(horizontal: false, vertical: true)
            if let u = area.link { Link("Fuente: NHS (en inglés)", destination: u) }
        }
        .font(.callout)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    func bullets(_ l: [String]) -> some View {
        ForEach(l, id: \.self) { t in
            HStack(alignment: .top, spacing: 6) {
                Text("•")
                Text(t).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Hoy me molesta…

struct ReportSheet: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.dismiss) private var dismiss
    let request: ReportRequest
    @State private var area: BodyArea? = nil
    @State private var side = ""
    @State private var strong: Bool? = nil
    @State private var note = ""
    @State private var page = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch page {
                    case 0: choose
                    case 1: alarms
                    default: stop
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack { buttons }
        }
        .padding(24)
        .frame(width: 520, height: 520)
        .onAppear {
            area = request.area
            side = request.side ?? ""
            strong = request.strong
        }
    }

    @ViewBuilder var choose: some View {
        Text("¿Qué te molesta?").font(.title2.bold())
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10, alignment: .top)], alignment: .leading, spacing: 10) {
            ForEach(BodyArea.allCases) { a in option(a.name, a.icon, area == a) { area = a; if !a.hasSide { side = "" } } }
        }
        if let a = area, a.hasSide {
            Picker("Lado", selection: $side) {
                Text("Sin indicar").tag(""); Text("Izquierdo").tag("izq."); Text("Derecho").tag("der."); Text("Ambos").tag("ambos")
            }
            .pickerStyle(.segmented)
        }
        Text("¿Cuánto?").font(.headline)
        HStack(spacing: 10) {
            option("Leve", "circle.bottomhalf.filled", strong == false) { strong = false }
            option("Fuerte", "circle.fill", strong == true) { strong = true }
        }
        Text(strong == true ? "Descansamos esa zona hasta que nos digas que mejoró." : "Bajamos la carga de esa zona, sin pararla.")
            .font(.callout).foregroundStyle(.secondary)
        TextField("Nota opcional: qué la empezó, cuándo empeora…", text: $note)
    }

    @ViewBuilder var alarms: some View {
        Text("¿Tienes alguna de estas señales?").font(.title2.bold())
        if let a = area { AlarmList(area: a) }
    }

    @ViewBuilder var stop: some View {
        Label("Primero, consulta", systemImage: "cross.case.fill").font(.title2.bold()).foregroundStyle(Color.pClaret)
        if let a = area {
            if !a.emergency.isEmpty {
                Text("Si es una de las señales de emergencia, llama a emergencias o ve a urgencias ahora. No conduzcas tú.").fontWeight(.semibold)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Si es otra de la lista, pide una cita cuanto antes. No te propondremos ejercicios hasta que nos digas que ya consultaste.")
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder var buttons: some View {
        switch page {
        case 0:
            Button("Cancelar") { dismiss() }.keyboardShortcut(.cancelAction)
            Spacer()
            Button(strong == true ? "Continuar" : "Anotar") {
                if strong == true { page = 1 } else { save(alarm: false); dismiss() }
            }
            .keyboardShortcut(.defaultAction)
            .disabled(area == nil || strong == nil)
        case 1:
            Button("Atrás") { page = 0 }
            Spacer()
            Button("Tengo alguna") { save(alarm: true); page = 2 }
            Button("Ninguna") { save(alarm: false); dismiss() }.buttonStyle(.borderedProminent)
        default:
            Spacer()
            Button("Entendido") { dismiss() }.keyboardShortcut(.defaultAction)
        }
    }

    func save(alarm: Bool) {
        guard let a = area, let s = strong else { return }
        m.record(a, side: side.isEmpty ? nil : side, strong: s, alarm: alarm,
                 note: note.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    func option(_ t: String, _ icon: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon).frame(width: 20)
                Text(t).fontWeight(on ? .bold : .regular)
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(on ? Color.pTeal.opacity(0.18) : Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(on ? Color.pTeal : Color.clear, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
