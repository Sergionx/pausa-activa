import Foundation

// MARK: - Lienzo independiente de la plataforma
// La escena se describe como una lista de formas; SceneView la pinta con Canvas.

struct RGBA: Equatable {
    var r: Double, g: Double, b: Double, a: Double
    init(_ hex: UInt32, _ a: Double = 1) {
        r = Double((hex >> 16) & 0xff) / 255; g = Double((hex >> 8) & 0xff) / 255; b = Double(hex & 0xff) / 255; self.a = a
    }
    init(r: Double, g: Double, b: Double, a: Double) { self.r = r; self.g = g; self.b = b; self.a = a }
    func alpha(_ x: Double) -> RGBA { RGBA(r: r, g: g, b: b, a: x) }
    func to(_ o: RGBA, _ t: Double) -> RGBA { RGBA(r: mix(r, o.r, t), g: mix(g, o.g, t), b: mix(b, o.b, t), a: mix(a, o.a, t)) }
    func darker(_ t: Double) -> RGBA { to(RGBA(0x1b2430, a), t) }
    func lighter(_ t: Double) -> RGBA { to(RGBA(0xffffff, a), t) }
}

enum Seg { case move(P2), line(P2), curve(P2, P2, P2), close }
enum Paint { case solid(RGBA), linear(RGBA, RGBA, P2, P2), radial(RGBA, RGBA, P2, Double) }

struct Op {
    var segs: [Seg]
    var paint: Paint
    var stroke: Double? = nil
}

struct Ink {
    var ops: [Op] = []
    var opacity = 1.0
    // Transformación actual: x' = a·x + c·y + tx, y' = b·x + d·y + ty
    private var m = (a: 1.0, b: 0.0, c: 0.0, d: 1.0, x: 0.0, y: 0.0)

    private func T(_ p: P2) -> P2 { P2(x: m.a * p.x + m.c * p.y + m.x, y: m.b * p.x + m.d * p.y + m.y) }
    private var unit: Double { sqrt(abs(m.a * m.d - m.b * m.c)) }

    mutating func group(at p: P2 = .zero, scale sx: Double = 1, _ sy: Double? = nil, rotate r: Double = 0, _ body: (inout Ink) -> Void) {
        let old = m, o = T(p), c = cos(r), s = sin(r), ky = sy ?? sx
        m = (a: (old.a * c + old.c * s) * sx, b: (old.b * c + old.d * s) * sx,
             c: (-old.a * s + old.c * c) * ky, d: (-old.b * s + old.d * c) * ky, x: o.x, y: o.y)
        body(&self)
        m = old
    }

    mutating func path(_ segs: [Seg], _ paint: Paint, stroke: Double? = nil) {
        if opacity <= 0.003 { return }
        let out = segs.map { s -> Seg in
            switch s {
            case .move(let p): return .move(T(p))
            case .line(let p): return .line(T(p))
            case .curve(let a, let b, let c): return .curve(T(a), T(b), T(c))
            case .close: return .close
            }
        }
        func k(_ c: RGBA) -> RGBA { c.alpha(c.a * opacity) }
        let p: Paint
        switch paint {
        case .solid(let c): p = .solid(k(c))
        case .linear(let a, let b, let s, let e): p = .linear(k(a), k(b), T(s), T(e))
        case .radial(let a, let b, let c, let r): p = .radial(k(a), k(b), T(c), r * unit)
        }
        ops.append(Op(segs: out, paint: p, stroke: stroke.map { $0 * unit }))
    }
    mutating func fill(_ segs: [Seg], _ c: RGBA) { path(segs, .solid(c)) }
    mutating func line(_ a: P2, _ b: P2, _ w: Double, _ c: RGBA) { path([.move(a), .line(b)], .solid(c), stroke: w) }

    mutating func ellipse(_ c: P2, _ rx: Double, _ ry: Double, _ col: RGBA) { path(Ink.oval(c, rx, ry), .solid(col)) }
    mutating func circle(_ c: P2, _ r: Double, _ col: RGBA) { ellipse(c, r, r, col) }
    mutating func glow(_ c: P2, _ r: Double, _ col: RGBA) { path(Ink.oval(c, r, r), .radial(col, col.alpha(0), c, r)) }
    mutating func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double = 0, _ col: RGBA) { path(Ink.box(x, y, w, h, r), .solid(col)) }

    static func oval(_ c: P2, _ rx: Double, _ ry: Double) -> [Seg] {
        let k = 0.5522847
        return [.move(pt(c.x + rx, c.y)),
                .curve(pt(c.x + rx, c.y + ry * k), pt(c.x + rx * k, c.y + ry), pt(c.x, c.y + ry)),
                .curve(pt(c.x - rx * k, c.y + ry), pt(c.x - rx, c.y + ry * k), pt(c.x - rx, c.y)),
                .curve(pt(c.x - rx, c.y - ry * k), pt(c.x - rx * k, c.y - ry), pt(c.x, c.y - ry)),
                .curve(pt(c.x + rx * k, c.y - ry), pt(c.x + rx, c.y - ry * k), pt(c.x + rx, c.y)), .close]
    }

    static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> [Seg] {
        let r = min(r, w / 2, h / 2), q = r * 0.4477153
        if r <= 0 { return [.move(pt(x, y)), .line(pt(x + w, y)), .line(pt(x + w, y + h)), .line(pt(x, y + h)), .close] }
        return [.move(pt(x + r, y)), .line(pt(x + w - r, y)), .curve(pt(x + w - q, y), pt(x + w, y + q), pt(x + w, y + r)),
                .line(pt(x + w, y + h - r)), .curve(pt(x + w, y + h - q), pt(x + w - q, y + h), pt(x + w - r, y + h)),
                .line(pt(x + r, y + h)), .curve(pt(x + q, y + h), pt(x, y + h - q), pt(x, y + h - r)),
                .line(pt(x, y + r)), .curve(pt(x, y + q), pt(x + q, y), pt(x + r, y)), .close]
    }

    private static func arc(_ c: P2, _ r: Double, _ a0: Double, _ a1: Double) -> [Seg] {
        let n = max(1, Int(ceil(abs(a1 - a0) / 1.2))), s = (a1 - a0) / Double(n), k = 4 / 3 * tan(s / 4) * r
        return (0..<n).map { i in
            let u = a0 + Double(i) * s, v = u + s
            return .curve(pt(c.x + r * cos(u) - k * sin(u), c.y + r * sin(u) + k * cos(u)),
                          pt(c.x + r * cos(v) + k * sin(v), c.y + r * sin(v) - k * cos(v)), pt(c.x + r * cos(v), c.y + r * sin(v)))
        }
    }

    /// Cápsula que se afina de r1 a r2: la base de brazos y piernas.
    static func limb(_ a: P2, _ b: P2, _ r1: Double, _ r2: Double) -> [Seg] {
        let d = hypot(b.x - a.x, b.y - a.y)
        if d <= abs(r1 - r2) + 1e-6 { return r1 > r2 ? oval(a, r1, r1) : oval(b, r2, r2) }
        let t = atan2(b.y - a.y, b.x - a.x), o = acos((r1 - r2) / d)
        return [.move(pt(a.x + r1 * cos(t + o), a.y + r1 * sin(t + o)))] + arc(a, r1, t + o, t - o + 2 * .pi)
            + [.line(pt(b.x + r2 * cos(t - o), b.y + r2 * sin(t - o)))] + arc(b, r2, t - o, t + o) + [.close]
    }
    mutating func limb(_ a: P2, _ b: P2, _ r1: Double, _ r2: Double, _ c: RGBA) { fill(Ink.limb(a, b, r1, r2), c) }

    /// Extremidad completa de tres puntos con la articulación redondeada.
    mutating func limb3(_ a: P2, _ j: P2, _ b: P2, _ r1: Double, _ r2: Double, _ r3: Double, _ c: RGBA) {
        limb(a, j, r1, r2, c); limb(j, b, r2, r3, c)
    }

    /// Contorno cerrado y suave que pasa por los puntos.
    static func blob(_ p: [P2], _ tension: Double = 1) -> [Seg] {
        let n = p.count
        guard n > 2 else { return [] }
        var s: [Seg] = [.move(p[0])]
        for i in 0..<n {
            let a = p[(i + n - 1) % n], b = p[i], c = p[(i + 1) % n], d = p[(i + 2) % n], k = tension / 6
            s.append(.curve(pt(b.x + (c.x - a.x) * k, b.y + (c.y - a.y) * k), pt(c.x - (d.x - b.x) * k, c.y - (d.y - b.y) * k), c))
        }
        return s + [.close]
    }
}
