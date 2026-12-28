import Foundation

// MARK: - Aspecto del personaje (se elige en Ajustes)

enum Hair: Int, CaseIterable, Codable { case bun, short, curly, long
    var title: String { ["Moño", "Corto", "Rizado", "Largo"][rawValue] } }

struct Look: Codable, Equatable {
    var skin = 2
    var hair = 0
    var hairColor = 0
    var shirt = 0
    var beard = false

    static let skins: [UInt32] = [0xf3cfb3, 0xe0a983, 0xc68a63, 0x9a6242, 0x6b4330]
    static let hairColors: [UInt32] = [0x2b1d1a, 0x5c3a26, 0xb0702f, 0xd9b36a, 0x9a9ea3]
    static let shirts: [UInt32] = [0xf2b544, 0x3fa79b, 0x8f83d8, 0xf4f1ea, 0x4f8fd0]
    static let skinNames = ["Muy claro", "Claro", "Medio", "Oscuro", "Muy oscuro"]
    static let hairNames = ["Negro", "Castaño", "Cobrizo", "Rubio", "Canoso"]
    static let shirtNames = ["Mostaza", "Turquesa", "Lavanda", "Blanco", "Azul"]

    private func pick(_ l: [UInt32], _ i: Int) -> RGBA { RGBA(l[min(max(0, i), l.count - 1)]) }
    var skinC: RGBA { pick(Look.skins, skin) }
    var hairC: RGBA { pick(Look.hairColors, hairColor) }
    var shirtC: RGBA { pick(Look.shirts, shirt) }
    var hairKind: Hair { Hair(rawValue: hair) ?? .bun }
}

/// Lo que da vida al personaje además de la postura.
struct Life {
    var breath = 0.5     // 0…1 pecho
    var blink = 0.0      // 0…1 párpados
    var effort = 0.0     // 0…1 brillo del músculo
}

private let PANT = RGBA(0x32506a), SHOE = RGBA(0xfaf6ef), SOLE = RGBA(0xe0674c), HEAT = RGBA(0xff5533)

extension Ink {
    mutating func character(_ p: FPose, _ view: FView, look: Look, life: Life, zones: [Zone], props: [FProp]) {
        let s = skeleton(p, view), side = view == .side
        let skin = look.skinC, shirt = look.shirtC
        let skinFar = skin.darker(0.16), shirtFar = shirt.darker(0.18), pantFar = PANT.darker(0.28)
        let heat = max(0, min(1, zones.contains(.pelvis) || zones.contains(.neck) || zones.contains(.upperback) || zones.contains(.lungs)
                              ? max(p.glow, life.effort) : life.effort))

        // --- Piernas
        func leg(_ ink: inout Ink, _ h: P2, _ k: P2, _ f: P2, _ far: Bool, _ sign: Double, _ planted: Bool) {
            let ankle = add(f, pt(0, -0.026))
            // Dirección del pie: apoyado, de puntillas o en el aire.
            var a = 0.0
            if side {
                let shin = atan2(f.y - k.y, f.x - k.x)
                let lift = FLOOR - f.y
                if lift < 0.004 { a = 0 }
                else if planted && lift < FOOTLEN * 0.98 && f.y > k.y { a = asin(min(1, lift / FOOTLEN)) }
                else { a = shin - .pi / 2 + 0.30 }
            }
            let c = far ? pantFar : PANT
            // zapato
            let up = pt(sin(a), -cos(a)), fw = pt(cos(a), sin(a))
            let sole = far ? SOLE.darker(0.2) : SOLE, shoe = far ? SHOE.darker(0.12) : SHOE
            if side {
                let heel = add(add(f, up, 0.021), fw, -0.006), toe = add(add(f, up, 0.015), fw, FOOTLEN - 0.016)
                let skinC = far ? skinFar : skin
                ink.limb(mix(k, ankle, 0.72), add(heel, up, 0.012), 0.021, 0.019, skinC)
                ink.limb(add(heel, up, -0.013), add(toe, up, -0.007), 0.008, 0.008, sole)
                ink.limb(heel, toe, 0.021, 0.0145, shoe)
                ink.limb(add(heel, up, 0.014), add(heel, up, 0.012), 0.0195, 0.0195, shoe)
            } else {
                let c0 = add(f, pt(0, -0.02)), t = add(f, pt(sign * 0.012, -0.008))
                ink.limb(mix(k, f, 0.72), c0, 0.021, 0.019, skin)
                ink.limb(add(c0, pt(0, 0.012)), add(t, pt(0, 0.004)), 0.021, 0.021, sole)
                ink.limb(c0, t, 0.0215, 0.0215, shoe)
                ink.line(add(c0, pt(-0.010, 0.0)), add(c0, pt(0.010, 0.0)), 0.003, SOLE)
                ink.line(add(c0, pt(-0.009, 0.009)), add(c0, pt(0.009, 0.009)), 0.003, SOLE)
            }
            let cuff = mix(k, side ? add(f, up, 0.04) : add(f, pt(0, -0.03)), 0.86)
            ink.limb3(h, k, cuff, side ? 0.054 : 0.049, 0.037, 0.028, c)
            // pliegue de luz sobre el muslo
            if !far { ink.limb(mix(h, k, 0.25), mix(h, k, 0.8), 0.018, 0.011, PANT.lighter(0.09)) }
        }

        // --- Brazos
        func hand(_ ink: inout Ink, _ w: P2, _ e: P2, _ c: RGBA) {
            let a = atan2(w.y - e.y, w.x - e.x)
            ink.group(at: w, rotate: a) { g in
                if p.sq > 0.5 {
                    g.ellipse(pt(0.010, 0), 0.0215, 0.021, c)
                    g.limb(pt(0.004, -0.012), pt(0.020, -0.013), 0.0075, 0.007, c.darker(0.07))
                } else {
                    g.limb(pt(0.004, 0), pt(0.030, 0.001), 0.0185, 0.0115, c)
                    g.limb(pt(0.006, -0.008), pt(0.022, -0.019), 0.0085, 0.006, c)
                }
            }
        }
        func arm(_ ink: inout Ink, _ a: P2, _ e: P2, _ w: P2, _ far: Bool) {
            let c = far ? skinFar : skin, sl = far ? shirtFar : shirt
            if !far && side { ink.limb(a, mix(a, e, 0.66), 0.040, 0.038, shirt.darker(0.22)) }   // sombra que separa el brazo del torso
            ink.limb3(a, e, w, 0.029, 0.0235, 0.0175, c)
            hand(&ink, w, e, c)
            ink.limb(a, mix(a, e, 0.64), 0.036, 0.0335, sl)
        }

        // --- Objetos en las manos
        func bottles(_ ink: inout Ink) {
            for w in [s.wN, s.wF] {
                let c = add(w, pt(0, 0.012))
                ink.rect(c.x - 0.024, c.y - 0.050, 0.048, 0.135, 0.016, RGBA(0x55b2d8))
                ink.rect(c.x - 0.024, c.y + 0.020, 0.048, 0.036, 0, RGBA(0xd9f0f8))
                ink.rect(c.x - 0.013, c.y - 0.072, 0.026, 0.026, 0.005, SHOE)
            }
        }
        let hasBottles = props.contains { if case .bottles = $0 { return true } else { return false } }
        let hasBall = props.contains { if case .ball = $0 { return true } else { return false } }

        // --- Torso
        let b = life.breath
        func along(_ t: Double) -> P2 { add(add(s.hip, s.td, s.len * t), s.fwd, p.bend * sin(.pi * min(1, max(0, t)))) }
        func torso(_ ink: inout Ink) {
            if side {
                func q(_ t: Double, _ o: Double) -> P2 { add(along(t), s.fwd, o) }
                ink.limb(q(0.0, -0.004), q(0.14, 0), 0.056, 0.050, PANT)
                let shrug = p.shr * 0.6
                let pts = [q(0.10, 0.052), q(0.34, 0.046 + 0.006 * b), q(0.62, 0.058 + 0.012 * b), q(0.84, 0.050 + 0.008 * b),
                           add(q(0.98, 0.022), s.td, shrug), add(q(1.0, -0.018), s.td, shrug), q(0.88, -0.046), q(0.62, -0.053), q(0.34, -0.047), q(0.10, -0.056)]
                ink.fill(Ink.blob(pts), shirt)
                ink.fill(Ink.blob([q(0.12, -0.054), q(0.34, -0.047), q(0.62, -0.053), q(0.86, -0.045), q(0.80, -0.022), q(0.5, -0.024), q(0.2, -0.026)]), shirt.darker(0.10))
            } else {
                func q(_ t: Double, _ o: Double) -> P2 { add(along(t), s.fwd, o) }
                let tw = 0.02 * p.turn, w = 1 - 0.22 * abs(p.turn), chest = (0.090 + 0.006 * b) * w
                ink.limb(add(s.hF, s.td, 0.012), add(s.hN, s.td, 0.012), 0.050, 0.050, PANT)
                let topN = add(s.shN, s.td, 0.022), topF = add(s.shF, s.td, 0.022)
                let pts = [q(0.08, 0.088), q(0.36, 0.078 + tw * 0.4), q(0.66, chest + tw), add(s.shN, s.fwd, 0.020), topN, q(1.0, 0.030 + tw),
                           q(1.0, -0.030 + tw), topF, add(s.shF, s.fwd, -0.020), q(0.66, -chest + tw), q(0.36, -0.078 + tw * 0.4), q(0.08, -0.088)]
                ink.fill(Ink.blob(pts), shirt)
                if abs(p.turn) > 0.05 {
                    let k = p.turn > 0 ? -1.0 : 1.0
                    ink.fill(Ink.blob([q(0.12, 0.080 * k), q(0.5, 0.074 * k + tw), q(0.86, 0.074 * k * w + tw), q(0.6, 0.036 * k + tw), q(0.3, 0.05 * k)]),
                             shirt.darker(0.12 * abs(p.turn)))
                }
                ink.path([.move(q(0.985, 0.028 + tw)), .curve(q(0.92, 0.014 + tw), q(0.92, -0.014 + tw), q(0.985, -0.028 + tw))], .solid(shirt.darker(0.14)), stroke: 0.005)
            }
        }
        func neckPiece(_ ink: inout Ink) {
            ink.limb(add(along(0.93), s.td, 0), mix(s.neck, s.head, 0.62), 0.027, 0.025, skin.darker(0.12))
        }

        // --- Músculo que trabaja
        func heatSpots(_ ink: inout Ink, _ want: Set<Zone>) {
            guard heat > 0.02 else { return }
            for z in zones where want.contains(z) {
                var spots: [(P2, Double)] = []
                switch z {
                case .shoulders: spots = side ? [(s.shN, 0.062)] : [(s.shN, 0.066), (s.shF, 0.066)]
                case .chest: spots = side ? [(add(along(0.70), s.fwd, 0.018), 0.056)] : [(add(along(0.72), s.fwd, 0.042), 0.062), (add(along(0.72), s.fwd, -0.042), 0.062)]
                case .core: spots = [(add(along(0.34), s.fwd, side ? 0.022 : 0), side ? 0.070 : 0.085)]
                case .upperback: spots = side ? [(add(along(0.78), s.fwd, -0.022), 0.056)] : [(add(along(0.80), s.fwd, 0.045), 0.06), (add(along(0.80), s.fwd, -0.045), 0.06)]
                case .neck: spots = side ? [(add(along(1.06), s.fwd, 0.002), 0.046)] : [(add(along(0.97), s.fwd, 0.045), 0.058), (add(along(0.97), s.fwd, -0.045), 0.058)]
                case .triceps: spots = [(mix(s.shN, s.eN, 0.6), 0.046)]
                case .forearm: spots = [(mix(s.eN, s.wN, 0.42), 0.044)]
                case .quads: spots = [(add(mix(s.hN, s.kN, 0.55), pt(0, side ? -0.002 : 0)), 0.052)]
                case .glutes: spots = side ? [(add(add(s.hip, s.fwd, -0.016), s.td, 0.004), 0.052)] : [(add(s.hN, pt(0.012, 0.006)), 0.056)]
                case .calves: spots = side ? [(add(mix(s.kN, s.fN, 0.36), pt(-0.012, 0)), 0.050)] : [(mix(s.kN, s.fN, 0.4), 0.046), (mix(s.kF, s.fF, 0.4), 0.046)]
                case .standingCalf: spots = [(add(mix(s.kF, s.fF, 0.36), pt(-0.006, 0)), 0.046)]
                case .hipflexor: spots = [(add(add(s.hip, s.fwd, 0.030), s.td, 0.012), 0.056)]
                case .pelvis: spots = [(add(s.hip, s.fwd, 0.008), 0.068)]
                case .lungs: spots = [(add(along(0.70), s.fwd, side ? 0.012 : 0), 0.078)]
                case .spine: spots = side ? [(add(along(0.38), s.fwd, -0.024), 0.052), (add(along(0.68), s.fwd, -0.026), 0.052)] : [(along(0.45), 0.075)]
                }
                for (c, r) in spots {
                    ink.path(Ink.oval(c, r, r), .radial(HEAT.alpha(0.80 * heat), HEAT.alpha(0), c, r))
                }
            }
        }
        let armZones: Set<Zone> = [.shoulders, .triceps, .forearm, .upperback, .neck]
        let allZones: Set<Zone> = [.chest, .core, .quads, .glutes, .calves, .standingCalf, .hipflexor, .pelvis, .lungs, .spine]

        // --- Orden de capas
        if side {
            arm(&self, s.shF, s.eF, s.wF, true)
            leg(&self, s.hF, s.kF, s.fF, true, 1, p.lF.ik)
            neckPiece(&self)
            leg(&self, s.hN, s.kN, s.fN, false, 1, p.lN.ik)
            torso(&self)
            heatSpots(&self, allZones)
            headSide(s, look: look, lid: max(p.lid, life.blink), effort: life.effort)
            arm(&self, s.shN, s.eN, s.wN, false)
            if hasBall {
                let c = add(s.wN, pt(0.016, -0.018))
                ellipse(c, 0.026 + 0.004 * p.sq, 0.026 * (1 - 0.35 * p.sq), RGBA(0xe0674c))
                limb(add(s.wN, pt(0.004, -0.004)), add(s.wN, pt(0.030, -0.002)), 0.010, 0.009, skin)
            }
            heatSpots(&self, armZones)
        } else {
            if look.hairKind == .long { headBack(s, look: look) }
            leg(&self, s.hF, s.kF, s.fF, false, -1, p.lF.ik)
            leg(&self, s.hN, s.kN, s.fN, false, 1, p.lN.ik)
            neckPiece(&self)
            torso(&self)
            heatSpots(&self, allZones)
            headFront(s, look: look, lid: max(p.lid, life.blink), effort: life.effort, turn: p.turn)
            if hasBottles { bottles(&self) }
            arm(&self, s.shF, s.eF, s.wF, false)
            arm(&self, s.shN, s.eN, s.wN, false)
            heatSpots(&self, armZones)
        }
    }

    // MARK: Cabeza

    private mutating func headSide(_ s: Skeleton, look: Look, lid: Double, effort: Double) {
        let hair = look.hairC, skin = look.skinC, r = 0.066
        group(at: s.head, scale: r, rotate: s.headAngle) { g in
            // pelo de atrás
            switch look.hairKind {
            case .bun: g.circle(pt(-0.98, -0.62), 0.42, hair)
            case .long: g.fill(Ink.blob([pt(-0.2, -1.0), pt(-1.05, -0.5), pt(-1.22, 0.5), pt(-1.15, 1.55), pt(-0.62, 1.75), pt(-0.25, 1.1), pt(-0.1, 0.2)]), hair)
            case .curly: for a in stride(from: 2.0, through: 5.6, by: 0.45) { g.circle(pt(-0.12 + 0.98 * cos(a), -0.12 + 0.95 * sin(a)), 0.40, hair) }
            case .short: break
            }
            // cráneo y cara
            g.fill(Ink.blob([pt(0.0, -1.02), pt(-0.72, -0.78), pt(-0.98, -0.1), pt(-0.72, 0.58), pt(-0.2, 0.86), pt(0.28, 1.02), pt(0.70, 0.92), pt(0.86, 0.5), pt(0.90, 0.0), pt(0.74, -0.68)]), skin)
            g.fill(Ink.blob([pt(0.84, -0.02), pt(1.08, 0.26), pt(1.02, 0.36), pt(0.80, 0.38)]), skin)       // nariz
            if look.beard {
                g.fill(Ink.blob([pt(-0.34, 0.18), pt(-0.40, 0.72), pt(0.05, 1.10), pt(0.62, 1.12), pt(0.90, 0.78), pt(0.74, 0.62), pt(0.46, 0.56), pt(0.05, 0.42)]), hair)
            }
            // pelo
            let front: [P2]
            switch look.hairKind {
            case .short: front = [pt(-0.96, 0.30), pt(-1.08, -0.35), pt(-0.62, -1.08), pt(0.15, -1.28), pt(0.88, -0.98), pt(0.92, -0.52), pt(0.40, -0.58), pt(0.02, -0.42), pt(-0.16, 0.05), pt(-0.42, 0.10), pt(-0.62, 0.55)]
            case .curly: front = [pt(-0.92, 0.35), pt(-1.02, -0.4), pt(-0.55, -1.05), pt(0.2, -1.15), pt(0.80, -0.80), pt(0.60, -0.55), pt(0.12, -0.42), pt(-0.12, 0.02), pt(-0.44, 0.12), pt(-0.62, 0.60)]
            default: front = [pt(-0.90, 0.40), pt(-1.08, -0.30), pt(-0.68, -1.02), pt(0.10, -1.20), pt(0.78, -0.86), pt(0.88, -0.42), pt(0.48, -0.62), pt(0.06, -0.36), pt(-0.14, 0.06), pt(-0.44, 0.16), pt(-0.60, 0.58)]
            }
            g.fill(Ink.blob(front), hair)
            if look.hairKind == .curly { for q in [pt(0.55, -0.92), pt(0.05, -1.08), pt(-0.5, -0.98)] { g.circle(q, 0.36, hair) } }
            // oreja
            g.ellipse(pt(-0.20, 0.20), 0.17, 0.22, skin); g.ellipse(pt(-0.18, 0.21), 0.08, 0.12, skin.darker(0.18))
            // cara
            g.eye(pt(0.56, 0.06), lid, hair)
            g.line(pt(0.40, -0.25), pt(0.72, -0.27 - 0.03 * effort), 0.085, hair.darker(0.1))
            g.glow(pt(0.40, 0.42), 0.26, RGBA(0xe8604a, 0.38))
            g.path([.move(pt(0.52, 0.60)), .curve(pt(0.60, 0.72), pt(0.74, 0.70), pt(0.82, 0.60))], .solid(skin.darker(0.55)), stroke: 0.07)
        }
    }

    private mutating func eye(_ c: P2, _ lid: Double, _ hair: RGBA) {
        if lid > 0.6 {
            path([.move(pt(c.x - 0.13, c.y)), .curve(pt(c.x - 0.06, c.y + 0.09), pt(c.x + 0.06, c.y + 0.09), pt(c.x + 0.13, c.y))], .solid(RGBA(0x2b1d1a)), stroke: 0.06)
        } else {
            ellipse(c, 0.095, 0.125 * (1 - lid), RGBA(0x241a18))
            circle(pt(c.x + 0.03, c.y - 0.045), 0.03, RGBA(0xffffff, 0.9))
        }
    }

    private mutating func headBack(_ s: Skeleton, look: Look) {
        group(at: s.head, scale: 0.066, rotate: s.headAngle) { g in
            g.fill(Ink.blob([pt(0, -1.1), pt(-0.98, -0.5), pt(-1.12, 0.6), pt(-1.02, 1.7), pt(-0.5, 1.9), pt(0.5, 1.9), pt(1.02, 1.7), pt(1.12, 0.6), pt(0.98, -0.5)]), look.hairC)
        }
    }

    private mutating func headFront(_ s: Skeleton, look: Look, lid: Double, effort: Double, turn: Double) {
        let hair = look.hairC, skin = look.skinC, k = turn * 0.34
        group(at: s.head, scale: 0.066, rotate: s.headAngle) { g in
            switch look.hairKind {
            case .bun: g.circle(pt(-k * 0.6, -1.22), 0.42, hair)
            case .curly: for a in stride(from: 2.6, through: 6.9, by: 0.42) { g.circle(pt(0.98 * cos(a), -0.18 + 0.98 * sin(a)), 0.40, hair) }
            default: break
            }
            g.circle(pt(0, -0.14), 1.04, hair)
            for q in [-1.0, 1.0] { g.ellipse(pt(q * 0.92 - k * 0.3, 0.16), 0.15, 0.21, skin.darker(0.08)) }
            g.fill(Ink.blob([pt(0, -0.94), pt(-0.68, -0.68), pt(-0.90, 0.0), pt(-0.72, 0.62), pt(-0.28, 0.99), pt(0, 1.04), pt(0.28, 0.99), pt(0.72, 0.62), pt(0.90, 0.0), pt(0.68, -0.68)]), skin)
            if look.beard {
                g.fill(Ink.blob([pt(-0.88, 0.10), pt(-0.76, 0.72), pt(-0.30, 1.12), pt(0.30, 1.12), pt(0.76, 0.72), pt(0.88, 0.10), pt(0.60, 0.42), pt(0.26 + k, 0.40), pt(-0.26 + k, 0.40), pt(-0.60, 0.42)]), hair)
            }
            let fr: [P2] = look.hairKind == .short
                ? [pt(-0.96, 0.05), pt(-1.0, -0.62), pt(-0.45, -1.22), pt(0.45, -1.22), pt(1.0, -0.62), pt(0.96, 0.05), pt(0.80, -0.42), pt(0.30 + k, -0.62), pt(-0.35 + k, -0.52), pt(-0.80, -0.36)]
                : [pt(-0.95, 0.18), pt(-1.0, -0.55), pt(-0.5, -1.12), pt(0.5, -1.12), pt(1.0, -0.55), pt(0.95, 0.18), pt(0.78, -0.30), pt(0.20 + k, -0.68), pt(-0.26 + k, -0.64), pt(-0.78, -0.24)]
            g.fill(Ink.blob(fr), hair)
            for q in [-1.0, 1.0] {
                g.eye(pt(q * 0.36 + k, 0.10), lid, hair)
                g.line(pt(q * 0.36 + k - 0.16, -0.22 - (q < 0 ? 0 : 0.04) * effort), pt(q * 0.36 + k + 0.16, -0.22 - (q < 0 ? 0.04 : 0) * effort), 0.085, hair.darker(0.1))
                g.glow(pt(q * 0.52 + k, 0.44), 0.24, RGBA(0xe8604a, 0.36))
            }
            g.path([.move(pt(k * 1.2 - 0.05, 0.30)), .curve(pt(k * 1.2, 0.38), pt(k * 1.2 + 0.04, 0.38), pt(k * 1.2 + 0.07, 0.31))], .solid(skin.darker(0.28)), stroke: 0.06)
            g.path([.move(pt(k - 0.20, 0.58)), .curve(pt(k - 0.10, 0.74), pt(k + 0.10, 0.74), pt(k + 0.20, 0.58))], .solid(skin.darker(0.55)), stroke: 0.07)
        }
    }

    // MARK: Lupa con el detalle (muñecas y ojos)

    mutating func handDetail(at c: P2, _ r: Double, label: String, v: Double, look: Look) {
        circle(c, r + 0.010, RGBA(0xffffff)); circle(c, r, RGBA(0xcfe6e4))
        let l = label.lowercased(), skin = look.skinC, dark = skin.darker(0.13)
        let up = l.contains("palma arriba"), down = l.contains("palma abajo"), circ = l.contains("círculos")
        let curl = l.contains("abre") ? v : 0
        let a = up ? -1.15 - 0.10 * v : down ? 1.05 + 0.10 * v : circ ? 0.42 * sin(2 * .pi * v) : 0
        let lift = circ ? 0.16 * cos(2 * .pi * v) : 0
        group(at: c, scale: r) { g in
            g.limb(pt(-0.62, 0.08), pt(-0.22, 0.04), 0.22, 0.185, skin)
            g.limb(pt(-0.66, 0.08), pt(-0.62, 0.08), 0.26, 0.26, look.shirtC)
            g.group(at: pt(-0.18, 0.04), scale: 1, 1 - abs(lift), rotate: a) { h in
                h.limb(pt(0.0, 0), pt(0.24, 0), 0.19, 0.235, skin)
                for i in 0..<4 {
                    let y = -0.165 + 0.112 * Double(i), len = [0.36, 0.42, 0.40, 0.31][i]
                    let k = pt(0.36 + (i == 0 || i == 3 ? -0.02 : 0), y)
                    let bend = curl * 2.5
                    let j = add(k, pt(cos(bend * 0.55) * len * 0.5, sin(bend * 0.15) * len * 0.2))
                    let e = add(j, pt(cos(bend) * len * 0.5, sin(bend) * len * 0.16))
                    h.limb3(k, j, e, 0.064, 0.060, 0.050, i % 2 == 0 ? skin : skin.darker(0.05))
                }
                h.limb3(pt(0.08, -0.14), pt(0.24, -0.34 + 0.12 * curl), pt(0.40 - 0.02 * curl, -0.42 + 0.30 * curl), 0.082, 0.068, 0.054, dark)
            }
        }
        path(Ink.oval(c, r + 0.005, r + 0.005), .solid(RGBA(0xffffff)), stroke: 0.012)
    }

    mutating func eyeDetail(at c: P2, _ r: Double, lid: Double, look: Look) {
        let skin = look.skinC
        circle(c, r + 0.010, RGBA(0xffffff)); circle(c, r, skin)
        group(at: c, scale: r) { g in
            let open = max(0.0, 1 - lid)
            if open > 0.08 {
                let h = 0.36 * open
                g.path([.move(pt(-0.62, 0.05)), .curve(pt(-0.3, 0.05 - h * 1.35), pt(0.3, 0.05 - h * 1.35), pt(0.62, 0.05)), .curve(pt(0.3, 0.05 + h), pt(-0.3, 0.05 + h), pt(-0.62, 0.05)), .close], .solid(RGBA(0xffffff)))
                let ry = min(0.27, h * 0.96)
                g.ellipse(pt(-0.06, 0.03), 0.27, ry, RGBA(0x4f7f5a)); g.ellipse(pt(-0.06, 0.03), 0.13, min(0.13, ry), RGBA(0x201816)); g.circle(pt(0.02, -0.05), 0.05 * open, RGBA(0xffffff))
            }
            let y = 0.05 - 0.36 * open
            g.path([.move(pt(-0.66, 0.06)), .curve(pt(-0.3, y - 0.12 * open + 0.16 * lid), pt(0.3, y - 0.12 * open + 0.16 * lid), pt(0.66, 0.06))], .solid(RGBA(0x2b1d1a)), stroke: 0.08)
            g.path([.move(pt(-0.62, -0.50)), .curve(pt(-0.2, -0.72), pt(0.3, -0.70), pt(0.62, -0.46))], .solid(look.hairC), stroke: 0.13)
        }
        path(Ink.oval(c, r + 0.005, r + 0.005), .solid(RGBA(0xffffff)), stroke: 0.012)
    }
}
