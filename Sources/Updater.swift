import AppKit
import SwiftUI

// MARK: - Actualizaciones: estado e interfaz

@MainActor
final class Updater: ObservableObject {
    static let shared = Updater()

    enum State: Equatable {
        case idle, checking, upToDate, available(Release), installing(Release), failed(String)
    }

    @Published private(set) var state: State = .idle
    let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    private let lastKey = "pausa-activa-ultima-busqueda"

    var pending: Release? {
        switch state {
        case .available(let r), .installing(let r): return r
        default: return nil
        }
    }
    var busy: Bool {
        switch state {
        case .checking, .installing: return true
        default: return false
        }
    }

    /// Una vez al día, sin molestar: si falla, no dice nada.
    func checkQuietly() {
        let last = UserDefaults.standard.double(forKey: lastKey)
        guard !busy, pending == nil, Date().timeIntervalSince1970 - last > 24 * 3600 else { return }
        Task { await check(quiet: true) }
    }

    func check(quiet: Bool = false) async {
        guard !busy else { return }
        let before = state
        if !quiet { state = .checking }
        do {
            var q = URLRequest(url: UpdateCore.feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            q.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            let (data, res) = try await URLSession.shared.data(for: q)
            let code = (res as? HTTPURLResponse)?.statusCode ?? 0
            if code == 404 { throw UpdateError("Todavía no hay versiones publicadas.") }
            guard code == 200 else { throw UpdateError("GitHub no respondió bien (código \(code)). Prueba más tarde.") }
            let r = try UpdateCore.parse(data)
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastKey)
            state = UpdateCore.isNewer(r.version, than: current) ? .available(r) : .upToDate
        } catch {
            state = quiet ? before : .failed(message(error))
        }
    }

    func install() async {
        guard case .available(let r) = state else { return }
        state = .installing(r)
        do {
            let (tmp, res) = try await URLSession.shared.download(from: r.url)
            defer { try? FileManager.default.removeItem(at: tmp) }
            guard (res as? HTTPURLResponse)?.statusCode == 200 else { throw UpdateError("No se pudo descargar la versión nueva.") }
            let app = Bundle.main.bundleURL
            try await Task.detached { try UpdateCore.install(zip: tmp, release: r, over: app) }.value
            relaunch(app)
        } catch {
            state = .failed(message(error))
        }
    }

    private func message(_ e: Error) -> String {
        (e as? UpdateError)?.text ?? "No hay conexión con GitHub. Revisa tu internet y vuelve a intentarlo."
    }

    /// Espera a que esta copia se cierre y abre la nueva.
    private func relaunch(_ app: URL) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; /usr/bin/open \"$2\"",
                       "sh", String(ProcessInfo.processInfo.processIdentifier), app.path]
        try? p.run()
        NSApp.terminate(nil)
    }
}

/// Primera sección de Ajustes.
struct UpdateSection: View {
    @EnvironmentObject var m: AppModel
    @ObservedObject var updater = Updater.shared

    var body: some View {
        Section("Actualizaciones") {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    if let d = detail { Text(d).font(.caption).foregroundStyle(.secondary).textSelection(.enabled) }
                }
                Spacer()
                if updater.busy { ProgressView().controlSize(.small) }
                if case .available = updater.state {
                    Button("Actualizar y reabrir") { Task { await updater.install() } }
                        .buttonStyle(.borderedProminent)
                } else {
                    Button("Buscar actualizaciones") { Task { await updater.check() } }
                        .disabled(updater.busy)
                }
            }
            Toggle("Buscar una vez al día", isOn: Binding(get: { m.settings.checksUpdates }, set: { m.settings.autoUpdate = $0 }))
        }
    }

    var title: String {
        switch updater.state {
        case .idle: return "Versión \(updater.current)"
        case .checking: return "Buscando…"
        case .upToDate: return "Tienes la última versión (\(updater.current))"
        case .available(let r): return "Hay una versión nueva: \(r.version)"
        case .installing(let r): return "Instalando \(r.version)…"
        case .failed: return "No se pudo actualizar"
        }
    }

    var detail: String? {
        switch updater.state {
        case .available(let r): return r.notes.isEmpty ? nil : r.notes
        case .installing: return "La app se cerrará y volverá a abrirse sola."
        case .failed(let t): return t
        default: return nil
        }
    }
}

/// Aviso discreto en el panel de la barra de menú.
struct UpdateRow: View {
    @ObservedObject var updater = Updater.shared

    var body: some View {
        if let r = updater.pending {
            HStack {
                Label("Versión \(r.version) disponible", systemImage: "arrow.down.circle.fill").font(.callout)
                Spacer()
                if updater.busy { ProgressView().controlSize(.small) }
                else { Button("Actualizar") { Task { await updater.install() } } }
            }
        }
    }
}
