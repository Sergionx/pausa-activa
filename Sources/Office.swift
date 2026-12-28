import Foundation

// MARK: - Luz según la hora

struct Daylight {
    var skyTop, skyLow, wall, floor, beam, shade: RGBA
    var lamp: Double     // 0…1 lámpara encendida y ventanas de la ciudad

    private static let keys: [(Double, Daylight)] = [
        (0,    Daylight(skyTop: RGBA(0x14213d), skyLow: RGBA(0x2b3a63), wall: RGBA(0xb9c3c4), floor: RGBA(0xa98a6b), beam: RGBA(0xbfd0ff, 0.06), shade: RGBA(0x1a2344, 0.34), lamp: 1)),
        (5.4,  Daylight(skyTop: RGBA(0x14213d), skyLow: RGBA(0x2b3a63), wall: RGBA(0xb9c3c4), floor: RGBA(0xa98a6b), beam: RGBA(0xbfd0ff, 0.06), shade: RGBA(0x1a2344, 0.34), lamp: 1)),
        (6.6,  Daylight(skyTop: RGBA(0x7fa6cf), skyLow: RGBA(0xf7c9a0), wall: RGBA(0xe4e2d6), floor: RGBA(0xd3ab80), beam: RGBA(0xffd9a0, 0.38), shade: RGBA(0x3a3a60, 0.10), lamp: 0.35)),
        (9,    Daylight(skyTop: RGBA(0x9fd0ea), skyLow: RGBA(0xdff1f4), wall: RGBA(0xdfe9e2), floor: RGBA(0xd8b48a), beam: RGBA(0xfff3cf, 0.42), shade: RGBA(0x3a3a60, 0), lamp: 0)),
        (15,   Daylight(skyTop: RGBA(0x9ccbe8), skyLow: RGBA(0xdceff3), wall: RGBA(0xdfe9e2), floor: RGBA(0xd8b48a), beam: RGBA(0xfff0c4, 0.40), shade: RGBA(0x3a3a60, 0), lamp: 0)),
        (17.4, Daylight(skyTop: RGBA(0x8fa9d6), skyLow: RGBA(0xffc48a), wall: RGBA(0xeae0cf), floor: RGBA(0xd6a878), beam: RGBA(0xffc27a, 0.48), shade: RGBA(0x4a3550, 0.05), lamp: 0.15)),
        (18.6, Daylight(skyTop: RGBA(0x4f5a94), skyLow: RGBA(0xf08f6e), wall: RGBA(0xd8cbc6), floor: RGBA(0xbf9470), beam: RGBA(0xff9a6a, 0.22), shade: RGBA(0x2c2850, 0.18), lamp: 0.8)),
        (19.8, Daylight(skyTop: RGBA(0x14213d), skyLow: RGBA(0x33406b), wall: RGBA(0xb9c3c4), floor: RGBA(0xa98a6b), beam: RGBA(0xbfd0ff, 0.06), shade: RGBA(0x1a2344, 0.34), lamp: 1)),
        (24,   Daylight(skyTop: RGBA(0x14213d), skyLow: RGBA(0x2b3a63), wall: RGBA(0xb9c3c4), floor: RGBA(0xa98a6b), beam: RGBA(0xbfd0ff, 0.06), shade: RGBA(0x1a2344, 0.34), lamp: 1)),
    ]

    static func at(_ hour: Double) -> Daylight {
        let h = min(24, max(0, hour))
        for i in 1..<keys.count where h <= keys[i].0 {
            let (h0, a) = keys[i - 1], (h1, b) = keys[i]
            let t = smooth((h - h0) / max(0.01, h1 - h0))
            return Daylight(skyTop: a.skyTop.to(b.skyTop, t), skyLow: a.skyLow.to(b.skyLow, t), wall: a.wall.to(b.wall, t),
                            floor: a.floor.to(b.floor, t), beam: a.beam.to(b.beam, t), shade: a.shade.to(b.shade, t), lamp: mix(a.lamp, b.lamp, t))
        }
        return keys[0].1
    }
}

// MARK: - Oficina con plantas

private let G1 = RGBA(0x3f8a5c), G2 = RGBA(0x57a673), G3 = RGBA(0x2f6e4a), TERRA = RGBA(0xd9694f), TEAL = RGBA(0x2f8087)
private let WOOD = RGBA(0xbd8f60), WOOD2 = RGBA(0x946b42), METAL = RGBA(0x5b666e), CREAM = RGBA(0xf8f4ec)

extension Ink {
    /// Dibuja de x0 a x1 (unidades de la figura). `t` son segundos, para el vaivén de las plantas.
    mutating func office(x0: Double, x1: Double, light L: Daylight, hour: Double, t: Double, showDesk: Bool) {
        let W = x1 - x0, wallY = 0.885, top = -0.14, bottom = 1.10
        path(Ink.box(x0, top, W, wallY - top, 0), .linear(L.wall.lighter(0.18), L.wall, pt(0, top), pt(0, wallY)))
        path(Ink.box(x0, wallY, W, bottom - wallY, 0), .linear(L.floor.darker(0.07), L.floor.lighter(0.06), pt(0, wallY), pt(0, bottom)))
        // tablones en perspectiva
        for i in -9...9 {
            let k = Double(i) * 0.26
            line(pt(0.5 + k, wallY), pt(0.5 + k * 1.75, bottom), 0.0022, L.floor.darker(0.16).alpha(0.55))
        }
        rect(x0, wallY - 0.030, W, 0.030, 0, CREAM); rect(x0, wallY - 0.003, W, 0.004, 0, L.floor.darker(0.25))

        // --- Ventana
        let ww = min(0.66, W * 0.32), wx = max(x0 + 0.20, -0.62 + (W < 2.2 ? (2.2 - W) * 0.5 : 0)), wy = 0.02, wh = 0.53
        rect(wx - 0.022, wy - 0.022, ww + 0.044, wh + 0.044, 0.014, CREAM)
        path(Ink.box(wx, wy, ww, wh, 0.004), .linear(L.skyTop, L.skyLow, pt(0, wy), pt(0, wy + wh)))
        if L.lamp > 0.5 {
            for (sx, sy) in [(0.12, 0.10), (0.30, 0.22), (0.44, 0.08), (0.62, 0.18), (0.80, 0.09), (0.91, 0.27)] {
                circle(pt(wx + sx * ww, wy + sy * wh), 0.0028, RGBA(0xffffff, (L.lamp - 0.5) * 1.6))
            }
            circle(pt(wx + 0.76 * ww, wy + 0.17 * wh), 0.030, RGBA(0xf6edcf, (L.lamp - 0.5) * 2))
        }
        // nubes, siempre dentro del marco
        let cloudA = (1 - L.lamp) * 0.85
        for (i, c) in [(0.30, 0.20, 1.0), (0.70, 0.33, 0.72)].enumerated() {
            let cx = wx + ww * (c.0 + 0.10 * sin(t * 0.045 + Double(i) * 2)), cy = wy + wh * c.1, k = c.2 * min(1, ww / 0.6)
            for (dx, dy, r) in [(-0.045, 0.006, 0.026), (0, -0.008, 0.036), (0.045, 0.006, 0.028)] { ellipse(pt(cx + dx * k, cy + dy * k), r * k * 1.25, r * k, RGBA(0xffffff, cloudA)) }
        }
        // ciudad
        let far = L.skyLow.to(RGBA(0x6f95a8), 0.42).darker(L.lamp * 0.35), near = L.skyLow.to(RGBA(0x4f7c92), 0.62).darker(L.lamp * 0.45)
        let n = [(0.02, 0.34), (0.17, 0.48), (0.36, 0.30), (0.52, 0.54), (0.70, 0.38), (0.84, 0.46)]
        for (bx, bh) in n { rect(wx + bx * ww, wy + wh * (1 - bh), ww * 0.135, wh * bh, 0, far) }
        for (bx, bh) in [(0.10, 0.22), (0.29, 0.34), (0.45, 0.20), (0.62, 0.28), (0.78, 0.18)] { rect(wx + bx * ww, wy + wh * (1 - bh), ww * 0.125, wh * bh, 0, near) }
        if L.lamp > 0.1 {
            for i in 0..<22 {
                let b = n[i % n.count], row = Double((i * 7) % 5), col = Double((i * 3) % 3)
                let y = wy + wh * (1 - b.1) + 0.022 + row * 0.028
                if y < wy + wh - 0.02 { rect(wx + (b.0 + 0.022 + col * 0.036) * ww, y, 0.009, 0.012, 0, RGBA(0xffd98a, 0.9 * L.lamp)) }
            }
        }
        rect(wx + ww / 2 - 0.007, wy, 0.014, wh, 0, CREAM); rect(wx, wy + wh * 0.40, ww, 0.013, 0, CREAM)
        rect(wx - 0.045, wy + wh + 0.012, ww + 0.09, 0.026, 0.006, CREAM.darker(0.05))
        // macetitas del alféizar
        let sill = wy + wh + 0.012
        pot(pt(wx + ww * 0.14, sill), 0.052, 0.042, TERRA)
        for k in [-0.7, -0.25, 0.25, 0.7] { leaf(pt(wx + ww * 0.14, sill - 0.040), -.pi / 2 + k + 0.03 * sin(t * 0.9 + k), 0.062, 0.013, k > 0 ? G2 : G1) }
        pot(pt(wx + ww * 0.32, sill), 0.040, 0.034, CREAM.darker(0.10))
        ellipse(pt(wx + ww * 0.32, sill - 0.055), 0.018, 0.028, G2); ellipse(pt(wx + ww * 0.32 + 0.018, sill - 0.052), 0.009, 0.014, G1)

        // --- Derecha: reloj, estante y potos
        let sx = min(1.0, x1 - 0.60), roomy = x1 > 1.28
        if roomy {
            let sw = min(0.52, x1 - sx - 0.12)
            rect(sx, 0.235, sw, 0.020, 0.004, WOOD); rect(sx, 0.252, sw, 0.007, 0, WOOD2.alpha(0.5))
            let books: [(Double, Double, UInt32)] = [(0.030, 0.115, 0xd9694f), (0.024, 0.135, 0x2f8087), (0.034, 0.100, 0xf2b544), (0.026, 0.125, 0x5f7291), (0.022, 0.108, 0xe9ddc8)]
            var bx = sx + 0.03
            for b in books { rect(bx, 0.235 - b.1, b.0, b.1, 0.003, RGBA(b.2)); rect(bx + 0.005, 0.235 - b.1 + 0.018, b.0 - 0.010, 0.006, 0, RGBA(0xffffff, 0.45)); bx += b.0 + 0.004 }
            let px = sx + sw - 0.095
            for (side, cnt, ph) in [(-1.0, 6, 0.0), (1.0, 8, 1.3), (0.25, 5, 2.1)] {
                var a = pt(px + side * 0.022, 0.158)
                for i in 0..<cnt {
                    let sway = 0.010 * sin(t * 0.7 + ph + Double(i) * 0.35) * Double(i) / 6
                    let b = pt(px + side * (0.034 + 0.018 * min(3, Double(i))) + sway, 0.172 + Double(i) * 0.040)
                    line(a, b, 0.0035, G3)
                    leaf(b, side * 0.5 + (i % 2 == 0 ? 0.7 : 2.3) + sway * 8, 0.044, 0.017, i % 2 == 0 ? G2 : G1)
                    a = b
                }
            }
            pot(pt(px, 0.236), 0.086, 0.074, CREAM)
            for k in [-1.0, -0.4, 0.3, 0.9] { leaf(pt(px, 0.166), -.pi / 2 + k, 0.056, 0.020, k < 0 ? G1 : G2) }
        }
        if W > 2.0 {   // reloj con la hora de verdad
            let c = pt(min(0.86, sx - 0.13), 0.065)
            circle(c, 0.058, METAL); circle(c, 0.050, CREAM)
            for i in 0..<12 { let a = Double(i) * .pi / 6; line(add(c, pt(sin(a), -cos(a)), 0.041), add(c, pt(sin(a), -cos(a)), 0.045), 0.003, METAL) }
            let hA = hour / 12 * 2 * .pi, mA = (hour - floor(hour)) * 2 * .pi
            line(c, add(c, pt(sin(hA), -cos(hA)), 0.025), 0.0065, RGBA(0x3a4248)); line(c, add(c, pt(sin(mA), -cos(mA)), 0.037), 0.0045, RGBA(0x3a4248)); circle(c, 0.005, TERRA)
        }
        if showDesk && x1 > 1.42 {   // escritorio de trabajo al fondo
            let dx = max(1.02, sx + 0.02), dw = min(0.62, x1 - dx - 0.26), dy = 0.585
            if dw > 0.24 {
                rect(dx + 0.03, dy, 0.018, wallY + 0.03 - dy, 0, WOOD2); rect(dx + dw - 0.05, dy, 0.018, wallY + 0.03 - dy, 0, WOOD2)
                rect(dx, dy, dw, 0.024, 0.006, WOOD)
                monitor(pt(dx + dw * 0.42, dy), L)
                rect(dx + dw * 0.78, dy - 0.045, 0.034, 0.045, 0.006, TERRA)
            }
        }
        // --- Alfombra
        ellipse(pt(0.5, 0.985), 0.62, 0.062, RGBA(0x7fb0a2, 0.75)); ellipse(pt(0.5, 0.985), 0.55, 0.052, RGBA(0x9cc4b6, 0.75))

        // --- Plantas de suelo
        let lx = x0 + min(0.16, W * 0.075), rx = x1 - min(0.17, W * 0.08), k = min(1, W / 2.0)
        group(at: pt(lx, 0.965), scale: k) { g in   // lengua de suegra
            for (i, b) in [(-0.42, 0.26), (0.40, 0.25), (-0.20, 0.36), (0.20, 0.33), (0.0, 0.42)].enumerated() {
                let a = -.pi / 2 + b.0 + 0.014 * sin(t * 0.6 + Double(i))
                g.leaf(pt(b.0 * 0.10, -0.135), a, b.1, 0.026, i % 2 == 0 ? G1 : G2)
            }
            g.pot(.zero, 0.17, 0.145, TERRA)
        }
        group(at: pt(rx, 0.975), scale: k) { g in   // monstera
            for (i, b) in [(-1.05, 0.30, 0.15), (0.95, 0.27, 0.15), (-0.55, 0.43, 0.18), (0.50, 0.40, 0.17), (-0.05, 0.53, 0.19)].enumerated() {
                let a = b.0 + 0.020 * sin(t * 0.5 + Double(i) * 1.3), o = pt(0, -0.145)
                let e = add(o, pt(sin(a), -cos(a)), b.1)
                g.path([.move(o), .curve(add(o, pt(sin(a * 0.3), -cos(a * 0.3)), b.1 * 0.5), add(o, pt(sin(a * 0.8), -cos(a * 0.8)), b.1 * 0.85), e)], .solid(G3), stroke: 0.008)
                g.monstera(e, -.pi / 2 + a * 1.25, b.2, i % 2 == 0 ? G1 : G2)
            }
            g.pot(.zero, 0.19, 0.155, TEAL)
        }

        // --- Lámpara colgante
        if W > 1.9 {
            let l = pt(min(0.93, sx - 0.06) + 0.33, -0.14)
            if roomy && x1 > 1.4 {
                line(l, add(l, pt(0, 0.075)), 0.004, METAL)
                fill([.move(add(l, pt(-0.02, 0.07))), .line(add(l, pt(0.02, 0.07))), .curve(add(l, pt(0.05, 0.09)), add(l, pt(0.075, 0.115)), add(l, pt(0.08, 0.14))), .line(add(l, pt(-0.08, 0.14))), .curve(add(l, pt(-0.075, 0.115)), add(l, pt(-0.05, 0.09)), add(l, pt(-0.02, 0.07))), .close], TEAL)
                ellipse(add(l, pt(0, 0.14)), 0.03, 0.012, RGBA(0xfff1c2).to(CREAM, 1 - L.lamp))
            }
        }

        // --- Ambiente: penumbra, rayo de sol y lámpara
        if L.shade.a > 0.002 { path(Ink.box(x0, top, W, bottom - top, 0), .solid(L.shade)) }
        let beamEnd = pt(wx + ww + 0.62, bottom)
        path([.move(pt(wx + 0.10, wallY)), .line(pt(wx + ww + 0.10, wallY)), .line(beamEnd), .line(pt(wx + 0.40, bottom)), .close], .solid(L.beam))
        if L.lamp > 0.02 {
            let c = pt(1.10, 0.10)
            path(Ink.oval(c, 1.15, 1.15), .radial(RGBA(0xffd58a, 0.34 * L.lamp), RGBA(0xffd58a, 0), c, 1.15))
        }
    }

    mutating func monitor(_ base: P2, _ L: Daylight) {
        rect(base.x - 0.035, base.y - 0.008, 0.07, 0.008, 0.002, METAL); rect(base.x - 0.009, base.y - 0.06, 0.018, 0.055, 0, METAL)
        rect(base.x - 0.115, base.y - 0.205, 0.23, 0.15, 0.010, RGBA(0x39434b)); rect(base.x - 0.105, base.y - 0.195, 0.21, 0.130, 0.004, RGBA(0xa9dbe0).to(RGBA(0xd9f4f6), L.lamp))
        for (i, w) in [0.09, 0.14, 0.06].enumerated() { rect(base.x - 0.088, base.y - 0.172 + Double(i) * 0.028, w, 0.009, 0.004, RGBA(0xffffff, 0.75)) }
    }

    mutating func leaf(_ p: P2, _ a: Double, _ l: Double, _ w: Double, _ c: RGBA) {
        group(at: p, rotate: a) { g in
            g.fill([.move(.zero), .curve(pt(l * 0.22, -w * 1.25), pt(l * 0.70, -w * 1.15), pt(l, 0)), .curve(pt(l * 0.70, w * 1.15), pt(l * 0.22, w * 1.25), .zero), .close], c)
            g.fill([.move(.zero), .curve(pt(l * 0.22, w * 1.25), pt(l * 0.70, w * 1.15), pt(l, 0)), .close], c.darker(0.10))
        }
    }

    /// Hoja de monstera: corazón con cortes en los bordes.
    mutating func monstera(_ p: P2, _ a: Double, _ l: Double, _ c: RGBA) {
        group(at: p, scale: l, rotate: a) { g in
            var half: [Seg] = []
            func side(_ s: Double) -> [Seg] {
                [.move(.zero), .curve(pt(-0.16, s * 0.18), pt(-0.10, s * 0.42), pt(0.14, s * 0.46)),
                 .line(pt(0.22, s * 0.24)), .line(pt(0.27, s * 0.47)), .curve(pt(0.40, s * 0.47), pt(0.48, s * 0.43), pt(0.52, s * 0.38)),
                 .line(pt(0.50, s * 0.18)), .line(pt(0.62, s * 0.33)), .curve(pt(0.74, s * 0.25), pt(0.78, s * 0.20), pt(0.80, s * 0.16)),
                 .line(pt(0.74, s * 0.08)), .line(pt(0.86, s * 0.10)), .curve(pt(0.93, s * 0.05), pt(0.97, s * 0.02), pt(1.0, 0)), .close]
            }
            half = side(-1); g.fill(half, c); g.fill(side(1), c.darker(0.11))
            g.line(.zero, pt(0.94, 0), 0.018, c.lighter(0.22))
        }
    }

    mutating func pot(_ b: P2, _ w: Double, _ h: Double, _ c: RGBA) {
        fill([.move(pt(b.x - w * 0.46, b.y - h)), .line(pt(b.x + w * 0.46, b.y - h)), .line(pt(b.x + w * 0.35, b.y - h * 0.06)),
              .curve(pt(b.x + w * 0.34, b.y), pt(b.x + w * 0.32, b.y), pt(b.x + w * 0.28, b.y)), .line(pt(b.x - w * 0.28, b.y)),
              .curve(pt(b.x - w * 0.32, b.y), pt(b.x - w * 0.34, b.y), pt(b.x - w * 0.35, b.y - h * 0.06)), .close], c)
        rect(b.x + w * 0.10, b.y - h * 0.80, w * 0.16, h * 0.62, w * 0.05, c.lighter(0.14))
        rect(b.x - w * 0.52, b.y - h * 1.08, w * 1.04, h * 0.26, h * 0.06, c.darker(0.06))
    }

    // MARK: Muebles del ejercicio

    mutating func furniture(_ props: [FProp], light L: Daylight, x1: Double) {
        for p in props {
            switch p {
            case .chair(let x):
                let sy = 0.80, cx = x - 0.10
                limb(pt(x - 0.185, sy - 0.02), pt(x - 0.222, 0.50), 0.013, 0.013, METAL)
                limb(pt(x - 0.206, 0.72), pt(x - 0.226, 0.50), 0.021, 0.026, TEAL)
                rect(cx - 0.009, sy, 0.018, 0.115, 0.004, METAL)
                for d in [-0.095, 0.095] { limb(pt(cx, 0.915), pt(cx + d, 0.938), 0.009, 0.007, METAL); circle(pt(cx + d, 0.948), 0.0125, RGBA(0x39434b)) }
                circle(pt(cx + 0.012, 0.950), 0.0125, RGBA(0x39434b))
                limb(pt(x - 0.195, sy + 0.012), pt(x + 0.005, sy + 0.012), 0.021, 0.021, TEAL.lighter(0.10))
                limb(pt(x - 0.195, sy + 0.022), pt(x + 0.003, sy + 0.022), 0.012, 0.012, TEAL.darker(0.18))
            case .fixedChair(let x):   // sin ruedas, contra la pared
                let sy = 0.785
                for q in [x - 0.195, x - 0.018] { limb(pt(q, sy), pt(q + (q < x - 0.1 ? -0.012 : 0.010), FLOOR - 0.006), 0.010, 0.008, WOOD2) }
                limb(pt(x - 0.200, sy), pt(x - 0.225, 0.47), 0.011, 0.010, WOOD2)
                for k in [0.0, 0.10] { limb(pt(x - 0.219, 0.52 + k), pt(x - 0.211, 0.57 + k), 0.016, 0.016, WOOD) }
                rect(x - 0.215, sy - 0.016, 0.215, 0.030, 0.012, WOOD)
            case .chairFront:
                rect(0.5 - 0.115, 0.46, 0.23, 0.27, 0.045, TEAL); rect(0.5 - 0.010, 0.80, 0.020, 0.12, 0.004, METAL)
                for d in [-0.12, -0.04, 0.05, 0.12] { limb(pt(0.5, 0.905), pt(0.5 + d, 0.935), 0.008, 0.007, METAL); circle(pt(0.5 + d, 0.947), 0.012, RGBA(0x39434b)) }
                rect(0.5 - 0.135, 0.765, 0.27, 0.052, 0.024, TEAL.lighter(0.10))
            case .desk(let x, let y):
                let w = min(0.74, max(0.34, x1 - x - 0.05))
                rect(x + 0.05, y + 0.02, 0.022, FLOOR - y - 0.02, 0, WOOD2); rect(x + w - 0.07, y + 0.02, 0.022, FLOOR - y - 0.02, 0, WOOD2)
                rect(x, y, w, 0.027, 0.007, WOOD); rect(x + 0.006, y + 0.021, w - 0.012, 0.007, 0.003, WOOD2)
                if w > 0.45 { monitor(pt(x + w - 0.17, y), L) }
            case .wall(let x):
                let right = x > 0.5   // pilar contra el que se apoya
                rect(right ? x : x - 0.13, -0.14, 0.13, FLOOR + 0.14, 0, CREAM.darker(0.04))
                rect(right ? x : x - 0.012, -0.14, 0.012, FLOOR + 0.14, 0, CREAM.darker(0.16))
                rect(right ? x - 0.004 : x - 0.13, FLOOR - 0.035, 0.134, 0.035, 0, CREAM.darker(0.10))
            case .backwall:
                rect(0.16, -0.05, 0.68, FLOOR - 0.03, 0.02, RGBA(0xffffff, 0.28))
            default: break
            }
        }
    }
}
