import Foundation

// MARK: - Postura del cuerpo
// Coordenadas en una caja de 1×1 (y hacia abajo, suelo en 0,96).
// Ángulos absolutos: 0 = abajo, 90 = hacia delante (o derecha, de frente), 180 = arriba.

enum FView { case side, front }

/// Dónde se siente el ejercicio.
enum Zone { case shoulders, chest, core, upperback, neck, triceps, forearm, quads, glutes, calves, standingCalf, hipflexor, pelvis, lungs, spine }

enum FProp: Equatable { case chair(Double), fixedChair(Double), chairFront, desk(Double, Double), wall(Double), backwall, ball, bottles, handInset, eyeInset }

struct FLimb {
    var ik: Bool
    var a: Double, b: Double, hx: Double, hy: Double
}

struct FPose {
    var hipX: Double, hipY: Double, torso: Double
    var aN: FLimb, aF: FLimb, lN: FLimb, lF: FLimb
    var head = 0.0      // inclinación extra de la cabeza
    var hshift = 0.0    // cabeza adelante/atrás
    var glow = 0.0      // 0…1 contracción
    var lid = 0.0       // párpado
    var sq = 0.0        // mano cerrada
    var shr = 0.0       // hombros hacia las orejas
    var turn = 0.0      // giro del tronco (de frente)
    var bend = 0.0      // curva de la espalda: + pecho afuera, − espalda redonda
    var sit = 0.0       // 1 = sentado visto de frente (muslos en escorzo)
    var open = 0.0      // 1 = pierna cercana cruzada sobre la otra (de frente)
    var lean = 0.0      // 1 = tronco inclinado hacia quien mira (de frente)
}

struct FigureAnim {
    let view: FView
    let poses: [FPose]
    var props: [FProp] = []
    var rest: FPose? = nil
    var zones: [Zone] = []
    var mirror = false          // la etiqueta «derecha» voltea la figura
    var flip = false            // siempre mirando a la ventana
    var altMirror = false       // cambia de lado en cada repetición
    var loop = false            // las posturas son un ciclo (caminar)
    var ground = false          // el pie más bajo siempre toca el suelo
    var eyesOnLabel = false
    var steps: [String: [FPose]] = [:]

    init(_ view: FView, _ poses: [FPose], props: [FProp] = [], rest: FPose? = nil, zones: [Zone] = [],
         mirror: Bool = false, flip: Bool = false, altMirror: Bool = false, loop: Bool = false, ground: Bool = false,
         eyesOnLabel: Bool = false, steps: [String: [FPose]] = [:]) {
        self.view = view; self.poses = poses; self.props = props; self.rest = rest; self.zones = zones
        self.mirror = mirror; self.flip = flip; self.altMirror = altMirror; self.loop = loop; self.ground = ground
        self.eyesOnLabel = eyesOnLabel; self.steps = steps
    }
}

/// Extremidad por ángulos (tramo superior, tramo inferior).
func fl(_ u: Double, _ f: Double) -> FLimb { FLimb(ik: false, a: u, b: f, hx: 0, hy: 0) }
/// Extremidad con la mano o el pie fijos en un punto; (hx, hy) dice hacia dónde se dobla.
func fk(_ x: Double, _ y: Double, _ hx: Double, _ hy: Double) -> FLimb { FLimb(ik: true, a: x, b: y, hx: hx, hy: hy) }

let FLOOR = 0.96
let TORSO = 0.28, UPARM = 0.14, FOREARM = 0.13, THIGH = 0.22, SHIN = 0.215
let SHOULDERW = 0.082, HIPW = 0.046, FOOTLEN = 0.075

typealias P2 = CGPoint
func pt(_ x: Double, _ y: Double) -> P2 { P2(x: x, y: y) }
func dir(_ a: Double) -> P2 { let r = a * .pi / 180; return P2(x: sin(r), y: cos(r)) }
func add(_ p: P2, _ q: P2, _ k: Double = 1) -> P2 { P2(x: p.x + q.x * k, y: p.y + q.y * k) }
func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
func mix(_ a: P2, _ b: P2, _ t: Double) -> P2 { P2(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
func smooth(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }

private func solve(_ root: P2, _ l: FLimb, _ a: Double, _ b: Double) -> (P2, P2) {
    if !l.ik {
        let j = add(root, dir(l.a), a)
        return (j, add(j, dir(l.b), b))
    }
    let vx = l.a - root.x, vy = l.b - root.y
    let dist = max(1e-4, hypot(vx, vy))
    let ux = vx / dist, uy = vy / dist
    let dd = min(max(dist, abs(a - b) + 1e-4), a + b - 1e-4)
    let end = P2(x: root.x + ux * dd, y: root.y + uy * dd)
    let base = atan2(uy, ux)
    let ang = acos(max(-1, min(1, (a * a + dd * dd - b * b) / (2 * a * dd))))
    let mid = P2(x: (root.x + end.x) / 2, y: (root.y + end.y) / 2)
    var best = end, bestScore = -Double.infinity
    for s in [1.0, -1.0] {
        let th = base + s * ang
        let j = P2(x: root.x + a * cos(th), y: root.y + a * sin(th))
        let score = (j.x - mid.x) * l.hx + (j.y - mid.y) * l.hy
        if score > bestScore { bestScore = score; best = j }
    }
    return (best, end)
}

struct Skeleton {
    var hip, neck, head, shN, shF, hN, hF, eN, wN, eF, wF, kN, fN, kF, fF, td, fwd: P2
    var len: Double         // largo visible del tronco
    var headAngle: Double   // orientación de la cara, en radianes
}

func skeleton(_ p: FPose, _ view: FView) -> Skeleton {
    let hip = pt(p.hipX, p.hipY)
    let td = dir(p.torso)
    let len = TORSO * (1 - 0.20 * p.lean)
    let neck = add(hip, td, len)
    let fwd = P2(x: -td.y, y: td.x)
    // La cabeza compensa la inclinación del tronco para seguir mirando al frente.
    let headDir = 180 + (p.torso - 180) * 0.5 + p.head
    let hd = dir(headDir)
    var head = add(add(neck, hd, 0.088 - 0.03 * p.lean), fwd, p.hshift)
    let sh = add(neck, td, -0.03 + p.shr)
    var shN = add(sh, fwd, p.bend * 0.3), shF = shN, hN = hip, hF = hip
    if view == .front {
        let w = SHOULDERW * (1 - 0.45 * abs(p.turn))
        let off = 0.03 * p.turn
        shN = add(sh, fwd, w + off)
        shF = add(sh, fwd, -w + off)
        hN = add(hip, fwd, HIPW)
        hF = add(hip, fwd, -HIPW)
        head = add(head, fwd, 0.02 * p.turn)
    }
    let th = THIGH * (1 - 0.72 * p.sit), sn = SHIN * (1 - 0.22 * p.sit)
    let (eN, wN) = solve(shN, p.aN, UPARM, FOREARM)
    let (eF, wF) = solve(shF, p.aF, UPARM, FOREARM)
    let (kN, fN) = solve(hN, p.lN, mix(th, 0.185, p.open), mix(sn, 0.215, p.open))
    let (kF, fF) = solve(hF, p.lF, th, sn)
    return Skeleton(hip: hip, neck: neck, head: head, shN: shN, shF: shF, hN: hN, hF: hF,
                    eN: eN, wN: wN, eF: eF, wF: wF, kN: kN, fN: fN, kF: kF, fF: fF, td: td, fwd: fwd, len: len,
                    headAngle: atan2(hd.x, -hd.y))
}

// MARK: - Interpolación

private func mix(_ a: FLimb, _ b: FLimb, _ t: Double) -> FLimb {
    FLimb(ik: a.ik, a: mix(a.a, b.a, t), b: mix(a.b, b.b, t), hx: mix(a.hx, b.hx, t), hy: mix(a.hy, b.hy, t))
}

/// Combina dos posturas; brazos y cabeza pueden ir con un poco de retraso respecto al cuerpo.
func mix(_ p: FPose, _ q: FPose, _ t: Double, arms ta: Double? = nil, head th: Double? = nil) -> FPose {
    let a = ta ?? t, h = th ?? t
    return FPose(hipX: mix(p.hipX, q.hipX, t), hipY: mix(p.hipY, q.hipY, t), torso: mix(p.torso, q.torso, t),
                 aN: mix(p.aN, q.aN, a), aF: mix(p.aF, q.aF, a), lN: mix(p.lN, q.lN, t), lF: mix(p.lF, q.lF, t),
                 head: mix(p.head, q.head, h), hshift: mix(p.hshift, q.hshift, t), glow: mix(p.glow, q.glow, t),
                 lid: mix(p.lid, q.lid, t), sq: mix(p.sq, q.sq, t), shr: mix(p.shr, q.shr, t),
                 turn: mix(p.turn, q.turn, t), bend: mix(p.bend, q.bend, t), sit: mix(p.sit, q.sit, t),
                 open: mix(p.open, q.open, t), lean: mix(p.lean, q.lean, t))
}

func poseAt(_ poses: [FPose], _ v: Double, arms: Double? = nil, head: Double? = nil) -> FPose {
    guard let first = poses.first else { return STAND }
    if poses.count == 1 { return first }
    if poses.count == 2 { return mix(poses[0], poses[1], v, arms: arms, head: head) }
    func at(_ x: Double) -> FPose { x < 0.5 ? mix(poses[0], poses[1], x * 2) : mix(poses[1], poses[2], x * 2 - 1) }
    var p = at(v)
    if let arms { let a = at(arms); p.aN = a.aN; p.aF = a.aF }
    if let head { p.head = at(head).head }
    return p
}

/// Ciclo continuo (caminar): curva suave que pasa por todas las posturas.
func loopPose(_ poses: [FPose], _ u: Double) -> FPose {
    let n = poses.count
    guard n > 2 else { return poseAt(poses, u) }
    let x = (u - floor(u)) * Double(n)
    let i = Int(x) % n, t = x - floor(x)
    let p = [poses[(i + n - 1) % n], poses[i], poses[(i + 1) % n], poses[(i + 2) % n]]
    func c(_ f: (FPose) -> Double) -> Double {
        let a = f(p[0]), b = f(p[1]), d = f(p[2]), e = f(p[3])
        return b + 0.5 * t * (d - a + t * (2 * a - 5 * b + 4 * d - e + t * (3 * (b - d) + e - a)))
    }
    var r = p[1]
    r.hipX = c { $0.hipX }; r.hipY = c { $0.hipY }; r.torso = c { $0.torso }
    r.aN = fl(c { $0.aN.a }, c { $0.aN.b }); r.aF = fl(c { $0.aF.a }, c { $0.aF.b })
    r.lN = fl(c { $0.lN.a }, c { $0.lN.b }); r.lF = fl(c { $0.lF.a }, c { $0.lF.b })
    return r
}

/// La misma postura expresada solo con ángulos: permite pasar de cualquier postura a cualquier otra.
func angular(_ p: FPose, _ view: FView) -> FPose {
    let s = skeleton(p, view)
    func ang(_ a: P2, _ b: P2) -> Double { atan2(b.x - a.x, b.y - a.y) * 180 / Double.pi }
    var q = p
    q.aN = fl(ang(s.shN, s.eN), ang(s.eN, s.wN)); q.aF = fl(ang(s.shF, s.eF), ang(s.eF, s.wF))
    q.lN = fl(ang(s.hN, s.kN), ang(s.kN, s.fN)); q.lF = fl(ang(s.hF, s.kF), ang(s.kF, s.fF))
    return q
}

/// Transición entre dos posturas ya convertidas con `angular`, por el camino más corto.
func blend(_ p: FPose, _ q: FPose, _ t: Double) -> FPose {
    func near(_ a: Double, _ b: Double) -> Double { var d = b - a; while d > 180 { d -= 360 }; while d < -180 { d += 360 }; return a + d }
    func limb(_ a: FLimb, _ b: FLimb) -> FLimb { fl(near(a.a, b.a), near(a.b, b.b)) }
    var r = q
    r.aN = limb(p.aN, q.aN); r.aF = limb(p.aF, q.aF); r.lN = limb(p.lN, q.lN); r.lF = limb(p.lF, q.lF)
    return mix(p, r, t)
}

// MARK: - Postura de cada instante

struct Staged {
    var pose: FPose
    var mirror: Bool
    var view: FView
    var effort: Double     // 0…1, cuánto trabaja el músculo ahora
}

/// `value` da la posición 0…1 del ritmo en el segundo indicado del paso.
func stagedPose(for e: Exercise, step: Step, rhythm r: Rhythm, at t: Double, reduceMotion: Bool = false) -> Staged? {
    guard let anim = FIGURES[e.id] else { return nil }
    let label = step.label.lowercased()
    let st = r.state(at: t)
    var mirror = anim.flip || (anim.mirror && label.contains("derech"))
    let still = reduceMotion
    let v = still ? (r.kind == .tempo ? 1 : 0.5) : st.value
    // Inercia: los brazos y la cabeza llegan un instante después que el cuerpo.
    let va = still ? v : r.state(at: max(0, t - 0.07)).value
    let vh = still ? v : r.state(at: max(0, t - 0.11)).value

    var p: FPose
    if let key = anim.steps.keys.first(where: { step.label.hasPrefix($0) }), let ps = anim.steps[key] {
        p = poseAt(ps, v, arms: va, head: vh)
    } else if r.kind == .rest {
        p = anim.rest ?? anim.poses[0]
    } else if anim.loop {
        let n = Double(max(1, r.cycle.count))
        p = loopPose(anim.poses, still ? 0 : (Double(st.phaseIndex) + st.progress) / n)
    } else {
        p = poseAt(anim.poses, v, arms: va, head: vh)
        if anim.altMirror && !still && st.rep % 2 == 1 { mirror.toggle() }
    }
    if anim.ground {
        let s = skeleton(p, anim.view)
        p.hipY += FLOOR - max(s.fN.y, s.fF.y)
    }
    if anim.eyesOnLabel && label.contains("cerrados") { p.lid = 1 }

    let effort: Double
    switch r.kind {
    case .rest: effort = 0
    case .hold: effort = 0.75 + 0.15 * v
    case .squeeze, .breathe: effort = still ? 0.8 : st.value
    case .cadence, .walk: effort = 0.6
    default: effort = still ? 0.8 : 0.5 + 0.4 * sin(.pi * st.progress)
    }
    return Staged(pose: p, mirror: mirror, view: anim.view, effort: effort)
}
