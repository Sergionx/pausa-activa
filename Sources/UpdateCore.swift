import CryptoKit
import Foundation

// MARK: - Actualizaciones: leer la versión publicada, comprobarla e instalarla (sin interfaz)

struct Release: Equatable {
    var version: String
    var notes: String
    var url: URL
    var sha256: String
}

struct UpdateError: Error, Equatable {
    let text: String
    init(_ text: String) { self.text = text }
}

enum UpdateCore {
    static let feed = URL(string: "https://api.github.com/repos/Sergionx/pausa-activa/releases/latest")!
    static let page = URL(string: "https://github.com/Sergionx/pausa-activa/releases/latest")!
    static let bundleID = "local.pausaactiva.app"
    static let assetName = "PausaActiva.zip"

    /// "1.10" es más nueva que "1.9.3".
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }

    /// Lee la respuesta de GitHub. Solo acepta un archivo con huella y servido por github.com.
    static func parse(_ data: Data) throws -> Release {
        struct Asset: Decodable { var name: String; var browser_download_url: URL; var digest: String? }
        struct Payload: Decodable { var tag_name: String; var body: String?; var assets: [Asset] }
        guard let p = try? JSONDecoder().decode(Payload.self, from: data),
              let a = p.assets.first(where: { $0.name == assetName }),
              a.browser_download_url.scheme == "https", a.browser_download_url.host == "github.com",
              let d = a.digest, d.hasPrefix("sha256:") else {
            throw UpdateError("La versión publicada está incompleta. Prueba más tarde.")
        }
        let v = p.tag_name.hasPrefix("v") ? String(p.tag_name.dropFirst()) : p.tag_name
        return Release(version: v, notes: (p.body ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
                       url: a.browser_download_url, sha256: String(d.dropFirst(7)).lowercased())
    }

    @discardableResult
    static func run(_ tool: String, _ args: [String]) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return false }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }

    /// Comprueba el archivo y cambia la app por la nueva. Si algo falla, deja la que había.
    static func install(zip: URL, release: Release, over target: URL) throws {
        let fm = FileManager.default
        guard let data = try? Data(contentsOf: zip) else { throw UpdateError("No se pudo leer la descarga.") }
        let sum = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard sum == release.sha256 else { throw UpdateError("La descarga llegó dañada. Vuelve a intentarlo.") }

        guard let work = try? fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: target, create: true) else {
            throw UpdateError("El Mac no deja escribir donde está la app. Muévela a Aplicaciones y vuelve a intentarlo.")
        }
        defer { try? fm.removeItem(at: work) }
        let out = work.appendingPathComponent("nueva")
        guard run("/usr/bin/ditto", ["-x", "-k", zip.path, out.path]) else { throw UpdateError("No se pudo abrir la descarga.") }

        let fresh = out.appendingPathComponent("Pausa Activa.app")
        let info = NSDictionary(contentsOf: fresh.appendingPathComponent("Contents/Info.plist"))
        guard info?["CFBundleIdentifier"] as? String == bundleID,
              info?["CFBundleShortVersionString"] as? String == release.version,
              run("/usr/bin/codesign", ["--verify", "--deep", "--strict", fresh.path]) else {
            throw UpdateError("La descarga no es una versión válida de Pausa Activa.")
        }

        let old = work.appendingPathComponent("anterior.app")
        do { try fm.moveItem(at: target, to: old) } catch {
            throw UpdateError("El Mac no dejó reemplazar la app. Permítelo en Ajustes del Sistema › Privacidad y seguridad › Gestión de apps.")
        }
        do { try fm.moveItem(at: fresh, to: target) } catch {
            try? fm.moveItem(at: old, to: target)
            throw UpdateError("No se pudo instalar la versión nueva. Sigues con la que tenías.")
        }
    }
}
