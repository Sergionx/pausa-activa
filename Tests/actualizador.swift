// Prueba real del actualizador en macOS: cambia una app "vieja" por la recién compilada.
// Uso: actualizador <PausaActiva.zip> <app vieja> <versión nueva>
import CryptoKit
import Foundation

@main struct Prueba {
    static func check(_ name: String, _ ok: Bool) { print(ok ? "ok    \(name)" : "FALLA \(name)"); if !ok { exit(1) } }
    static func version(_ app: URL) -> String? {
        NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String
    }
    static func fails(_ f: () throws -> Void) -> Bool { do { try f(); return false } catch { print("      →", (error as? UpdateError)?.text ?? "\(error)"); return true } }

    static func main() throws {
        let a = CommandLine.arguments
        let zip = URL(fileURLWithPath: a[1]), app = URL(fileURLWithPath: a[2]), v = a[3]
        check("1.10 es más nueva que 1.9.3", UpdateCore.isNewer("1.10", than: "1.9.3"))
        check("1.6 no es más nueva que 1.6.0", !UpdateCore.isNewer("1.6", than: "1.6.0"))

        let sum = SHA256.hash(data: try Data(contentsOf: zip)).map { String(format: "%02x", $0) }.joined()
        func json(_ url: String, _ digest: String) -> Data {
            Data(#"{"tag_name":"v\#(v)","body":"x","assets":[{"name":"PausaActiva.zip","browser_download_url":"\#(url)","digest":"\#(digest)"}]}"#.utf8)
        }
        let good = "https://github.com/Sergionx/pausa-activa/releases/download/v\(v)/PausaActiva.zip"
        let r = try UpdateCore.parse(json(good, "sha256:" + sum))
        check("lee la versión publicada", r.version == v && r.sha256 == sum)
        check("rechaza otro servidor", fails { _ = try UpdateCore.parse(json("https://ejemplo.com/a.zip", "sha256:" + sum)) })
        check("rechaza sin huella", fails { _ = try UpdateCore.parse(json(good, "")) })

        let before = version(app)
        var bad = r; bad.sha256 = String(repeating: "0", count: 64)
        check("rechaza una descarga dañada", fails { try UpdateCore.install(zip: zip, release: bad, over: app) })
        bad = r; bad.version = "99.0"
        check("rechaza una versión que no coincide", fails { try UpdateCore.install(zip: zip, release: bad, over: app) })
        check("tras los fallos sigue la anterior", version(app) == before && before != v)
        try UpdateCore.install(zip: zip, release: r, over: app)
        check("instala la nueva", version(app) == v)
        check("la firma queda válida", UpdateCore.run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path]))
    }
}
