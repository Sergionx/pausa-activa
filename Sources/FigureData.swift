import Foundation

// MARK: - Posturas de los 40 ejercicios

private func fp(_ x: Double, _ y: Double, _ torso: Double, arms: FLimb, far aF: FLimb? = nil,
                legs: FLimb, farLeg lF: FLimb? = nil, _ f: (inout FPose) -> Void = { _ in }) -> FPose {
    var p = FPose(hipX: x, hipY: y, torso: torso, aN: arms, aF: aF ?? arms, lN: legs, lF: lF ?? legs)
    f(&p)
    return p
}
private func mod(_ p: FPose, _ f: (inout FPose) -> Void) -> FPose { var q = p; f(&q); return q }

private let F = FLOOR
let STAND = fp(0.5, 0.527, 180, arms: fl(-4, 10), far: fl(6, 16), legs: fk(0.51, F, 1, 0), farLeg: fk(0.48, F, 1, 0))
private let SEAT = fp(0.40, 0.745, 181, arms: fl(12, 58), far: fl(16, 62), legs: fl(90, 2), farLeg: fl(88, -4))
/// De pie, de frente.
private let FRONT = fp(0.5, 0.5262, 180, arms: fl(10, 5), far: fl(-10, -5), legs: fk(0.56, F, 1, 0), farLeg: fk(0.44, F, -1, 0))
/// Sentado, de frente.
private let FSEAT = fp(0.5, 0.735, 180, arms: fl(14, -20), far: fl(-14, 20), legs: fl(32, 2), farLeg: fl(-32, -2)) { $0.sit = 1 }

/// Cadera de un cuerpo recto apoyado en `foot` con inclinación `t`.
private func plank(_ fx: Double, _ fy: Double, _ t: Double) -> P2 { add(pt(fx, fy), dir(t), THIGH + SHIN - 0.002) }
private func slope(_ fx: Double, _ fy: Double, _ t: Double, arms: FLimb, far: FLimb? = nil, _ f: (inout FPose) -> Void = { _ in }) -> FPose {
    let h = plank(fx, fy, t)
    return fp(h.x, h.y, t, arms: arms, far: far, legs: fk(fx, fy, 0.3, -1), farLeg: fk(fx - 0.02, fy, 0.3, -1), f)
}

let FIGURES: [String: FigureAnim] = {
    var d: [String: FigureAnim] = [:]

    // --- Cardiovascular y calorías
    d["wallsit"] = FigureAnim(.side, [fp(0.37, 0.735, 180, arms: fl(12, 55), legs: fk(0.59, F, 0.3, -1), farLeg: fk(0.575, F, 0.3, -1))],
        props: [.wall(0.312)], rest: fp(0.39, 0.527, 180, arms: fl(0, 12), legs: fk(0.42, F, 1, 0), farLeg: fk(0.40, F, 1, 0)), zones: [.quads, .glutes])

    d["grip"] = FigureAnim(.side, [mod(SEAT) { $0.aN = fl(8, 98); $0.sq = 0.6 }, mod(SEAT) { $0.aN = fl(6, 102); $0.sq = 1 }],
        props: [.chair(0.50), .ball], rest: mod(SEAT) { $0.aN = fl(10, 88) }, zones: [.forearm], mirror: true)

    let marchA = fp(0.5, 0.525, 180, arms: fl(-32, 40), far: fl(38, 118), legs: fl(86, -4), farLeg: fl(0, 0))
    let marchB = fp(0.5, 0.525, 180, arms: fl(38, 118), far: fl(-32, 40), legs: fl(0, 0), farLeg: fl(86, -4))
    let marchM = fp(0.5, 0.525, 180, arms: fl(3, 75), legs: fl(5, -3), farLeg: fl(5, -3))
    d["march"] = FigureAnim(.side, [marchA, marchM, marchB], rest: STAND, zones: [.hipflexor, .quads], ground: true)

    d["stepjack"] = FigureAnim(.front, [
        mod(FRONT) { $0.lN = fk(0.545, F, 1, 0); $0.lF = fk(0.455, F, -1, 0) },
        fp(0.545, 0.545, 180, arms: fl(152, 170), far: fl(-152, -170), legs: fk(0.72, F, 1, 0), farLeg: fk(0.455, F, -1, 0))],
        zones: [.shoulders, .calves], altMirror: true)

    let guardArm = fl(32, 158), punch = fl(88, 91)
    d["shadow"] = FigureAnim(.side, [
        fp(0.505, 0.548, 172, arms: punch, far: guardArm, legs: fk(0.61, F, 1, 0), farLeg: fk(0.39, F, 1, 0)) { $0.sq = 1 },
        fp(0.515, 0.548, 169, arms: guardArm, far: punch, legs: fk(0.61, F, 1, 0), farLeg: fk(0.39, F, 1, 0)) { $0.sq = 1 }],
        zones: [.shoulders, .core])

    d["burst"] = FigureAnim(.side, [
        fp(0.415, 0.70, 150, arms: fl(82, 92), legs: fk(0.57, F, 1, -0.3), farLeg: fk(0.55, F, 1, -0.3)),
        fp(0.555, 0.487, 180, arms: fl(-12, 2), legs: fk(0.56, 0.918, 1, 0), farLeg: fk(0.54, 0.918, 1, 0))],
        rest: fp(0.55, 0.527, 176, arms: fl(0, 14), legs: fk(0.57, F, 1, 0), farLeg: fk(0.54, F, 1, 0)), zones: [.quads, .glutes, .calves])

    let sitDown = fp(0.385, 0.745, 164, arms: fl(78, 92), legs: fk(0.60, F, 0.3, -1), farLeg: fk(0.585, F, 0.3, -1))
    let standUp = fp(0.575, 0.527, 179, arms: fl(70, 88), legs: fk(0.59, F, 1, 0), farLeg: fk(0.57, F, 1, 0))
    d["chairsq"] = FigureAnim(.side, [sitDown, standUp], props: [.chair(0.49)],
        rest: mod(SEAT) { $0.hipX = 0.385 }, zones: [.quads, .glutes])

    d["soleus"] = FigureAnim(.side, [
        mod(SEAT) { $0.lN = fk(0.62, F, 0.3, -1); $0.lF = fk(0.605, F, 0.3, -1) },
        mod(SEAT) { $0.lN = fk(0.62, 0.905, 0.3, -1); $0.lF = fk(0.605, 0.905, 0.3, -1) }], props: [.chair(0.50)], zones: [.calves])

    let calvesDown = fp(0.5, 0.527, 180, arms: fk(0.72, 0.525, 0, 1), far: fl(2, 12), legs: fk(0.51, F, 1, 0), farLeg: fk(0.49, F, 1, 0))
    d["calves"] = FigureAnim(.side, [calvesDown,
        mod(calvesDown) { $0.hipX = 0.512; $0.hipY = 0.478; $0.lN = fk(0.515, 0.910, 1, 0); $0.lF = fk(0.495, 0.910, 1, 0) }],
        props: [.desk(0.68, 0.55)], rest: calvesDown, zones: [.calves])

    // Caminar: contacto, paso, contacto, paso
    let walk: [FPose] = [
        fp(0.5, 0.53, 177, arms: fl(-26, -8), far: fl(24, 48), legs: fl(26, 12), farLeg: fl(-16, -34)),
        fp(0.5, 0.52, 178, arms: fl(-2, 16), far: fl(2, 20), legs: fl(2, 0), farLeg: fl(22, -48)),
        fp(0.5, 0.53, 177, arms: fl(24, 48), far: fl(-26, -8), legs: fl(-16, -34), farLeg: fl(26, 12)),
        fp(0.5, 0.52, 178, arms: fl(2, 20), far: fl(-2, 16), legs: fl(22, -48), farLeg: fl(2, 0))]
    d["walk"] = FigureAnim(.side, walk, zones: [.calves, .quads], loop: true, ground: true)
    d["walkthink"] = FigureAnim(.side, walk, loop: true, ground: true)

    // --- Abdominales y core
    d["deskplank"] = FigureAnim(.side, [slope(0.19, 0.915, 133, arms: fl(4, 92), far: fl(8, 94))],
        props: [.desk(0.60, 0.625)], rest: fp(0.45, 0.527, 180, arms: fl(0, 12), legs: fk(0.46, F, 1, 0), farLeg: fk(0.44, F, 1, 0)), zones: [.core])
    d["sideplank"] = FigureAnim(.front, [slope(0.20, 0.925, 131, arms: fl(8, 80), far: fk(0.505, 0.590, -0.66, -0.75))],
        props: [.desk(0.62, 0.72)], rest: mod(FRONT) { $0.hipX = 0.42; $0.lN = fk(0.48, F, 1, 0); $0.lF = fk(0.36, F, -1, 0) }, zones: [.core], mirror: true)

    let bug = fp(0.40, 0.745, 192, arms: fl(76, 84), legs: fl(92, 6), farLeg: fl(90, 0))
    d["deadbug"] = FigureAnim(.side, [
        mod(bug) { $0.aN = fl(158, 168); $0.lF = fl(99, 90) }, bug, mod(bug) { $0.aF = fl(158, 168); $0.lN = fl(99, 90) }],
        props: [.chair(0.50)], rest: SEAT, zones: [.core])
    d["kneeraise"] = FigureAnim(.side, [
        fp(0.40, 0.745, 187, arms: fk(0.425, 0.775, -1, 0), legs: fl(90, 4), farLeg: fl(88, 0)),
        fp(0.40, 0.745, 197, arms: fk(0.425, 0.775, -1, 0), legs: fl(132, 18), farLeg: fl(129, 14)) { $0.bend = -0.012; $0.head = -8 }],
        props: [.chair(0.50)], rest: SEAT, zones: [.core, .hipflexor])

    let behindHead = fl(128, 232)
    let crunch = fp(0.5, 0.527, 180, arms: behindHead, legs: fl(3, -1), farLeg: fl(-1, 1))
    d["standcrunch"] = FigureAnim(.side, [
        mod(crunch) { $0.torso = 158; $0.bend = -0.03; $0.head = -8; $0.aN = fl(82, 190); $0.lN = fl(112, 8) }, crunch,
        mod(crunch) { $0.torso = 158; $0.bend = -0.03; $0.head = -8; $0.aF = fl(82, 190); $0.lF = fl(112, 8) }], rest: STAND, zones: [.core])

    // --- Pecho y brazos
    d["deskpush"] = FigureAnim(.side, [
        slope(0.17, 0.915, 128, arms: fk(0.755, 0.545, -1, 0.1), far: fk(0.77, 0.545, -1, 0.1)),
        slope(0.17, 0.915, 142, arms: fk(0.755, 0.545, -1, 0.1), far: fk(0.77, 0.545, -1, 0.1))],
        props: [.desk(0.70, 0.57)], rest: fp(0.45, 0.527, 180, arms: fl(0, 12), legs: fk(0.46, F, 1, 0), farLeg: fk(0.44, F, 1, 0)), zones: [.chest, .triceps])
    d["wallpush"] = FigureAnim(.side, [
        slope(0.38, 0.95, 159, arms: fk(0.79, 0.33, -0.3, 1), far: fk(0.79, 0.31, -0.3, 1)),
        slope(0.38, 0.95, 169, arms: fk(0.79, 0.33, -0.3, 1), far: fk(0.79, 0.31, -0.3, 1))],
        props: [.wall(0.812)], rest: fp(0.50, 0.527, 180, arms: fl(0, 12), legs: fk(0.51, F, 1, 0), farLeg: fk(0.49, F, 1, 0)), zones: [.chest, .triceps])
    d["palm"] = FigureAnim(.front, [
        mod(FSEAT) { $0.aN = fk(0.522, 0.585, 1, 0.5); $0.aF = fk(0.478, 0.585, -1, 0.5) },
        mod(FSEAT) { $0.aN = fk(0.512, 0.575, 1, 0.1); $0.aF = fk(0.488, 0.575, -1, 0.1); $0.glow = 1 }],
        props: [.chairFront], rest: FSEAT, zones: [.chest])
    let dipArm = fk(0.395, 0.765, -1, -0.3)
    d["dips"] = FigureAnim(.side, [
        fp(0.455, 0.885, 178, arms: dipArm, legs: fk(0.80, F, 0.3, -1), farLeg: fk(0.785, F, 0.3, -1)),
        fp(0.445, 0.775, 180, arms: dipArm, legs: fk(0.80, F, 0.3, -1), farLeg: fk(0.785, F, 0.3, -1))],
        props: [.fixedChair(0.42)], rest: mod(SEAT) { $0.hipX = 0.32 }, zones: [.triceps, .chest])

    // --- Cuello y hombros
    d["chintuck"] = FigureAnim(.side, [mod(SEAT) { $0.hshift = 0.026; $0.head = -3 }, mod(SEAT) { $0.hshift = -0.024; $0.head = -2; $0.glow = 1 }],
        props: [.chair(0.50)], rest: SEAT, zones: [.neck])
    d["scap"] = FigureAnim(.side, [
        mod(SEAT) { $0.aN = fl(10, 62); $0.aF = fl(14, 66); $0.bend = -0.012 },
        mod(SEAT) { $0.aN = fl(-30, 62); $0.aF = fl(-26, 66); $0.bend = 0.026; $0.glow = 1 }],
        props: [.chair(0.50)], rest: SEAT, zones: [.upperback])
    d["angels"] = FigureAnim(.front, [
        mod(FRONT) { $0.aN = fl(82, 176); $0.aF = fl(-82, -176) },
        mod(FRONT) { $0.aN = fl(148, 166); $0.aF = fl(-148, -166) }], props: [.backwall], rest: FRONT, zones: [.upperback, .shoulders])
    d["shrug"] = FigureAnim(.front, [
        mod(FRONT) { $0.aN = fl(8, 4); $0.aF = fl(-8, -4); $0.sq = 1 },
        mod(FRONT) { $0.aN = fl(8, 4); $0.aF = fl(-8, -4); $0.shr = 0.042; $0.sq = 1 }], props: [.bottles], zones: [.neck, .shoulders])
    d["latraise"] = FigureAnim(.front, [
        mod(FRONT) { $0.aN = fl(12, 8); $0.aF = fl(-12, -8); $0.sq = 1 },
        mod(FRONT) { $0.aN = fl(86, 80); $0.aF = fl(-86, -80); $0.sq = 1 }], props: [.bottles], zones: [.shoulders])

    let crossed = mod(FSEAT) { $0.aN = fk(0.455, 0.565, 1, 0.8); $0.aF = fk(0.545, 0.585, -1, 0.8) }
    d["thoracic"] = FigureAnim(.front, [
        mod(crossed) { $0.turn = -1; $0.aN = fk(0.435, 0.57, 1, 0.8); $0.aF = fk(0.51, 0.59, -1, 0.8) }, crossed,
        mod(crossed) { $0.turn = 1; $0.aN = fk(0.49, 0.57, 1, 0.8); $0.aF = fk(0.565, 0.59, -1, 0.8) }], props: [.chairFront], rest: FSEAT, zones: [.spine])

    // --- Piernas y glúteos
    d["lunge"] = FigureAnim(.side, [
        fp(0.50, 0.722, 179, arms: fk(0.545, 0.70, -1, 0), legs: fk(0.66, F, 1, -0.2), farLeg: fk(0.285, 0.895, 0.2, 1)),
        fp(0.50, 0.565, 180, arms: fk(0.545, 0.545, -1, 0), legs: fk(0.66, F, 1, 0), farLeg: fk(0.285, 0.895, 0.2, 1))],
        rest: STAND, zones: [.quads, .glutes], mirror: true)
    let kick = fp(0.47, 0.535, 160, arms: fk(0.74, 0.525, 0, 1), far: fk(0.755, 0.525, 0, 1), legs: fk(0.47, F, 1, 0), farLeg: fk(0.49, F, 1, 0))
    d["kickback"] = FigureAnim(.side, [kick, mod(kick) { $0.torso = 157; $0.lN = fk(0.115, 0.79, 0, 1) }],
        props: [.desk(0.69, 0.55)], rest: kick, zones: [.glutes], mirror: true)
    d["balance"] = FigureAnim(.side, [
        fp(0.5, 0.527, 180, arms: fl(62, 80), far: fl(-58, -74), legs: fl(72, -6), farLeg: fk(0.5, F, 1, 0)),
        fp(0.503, 0.527, 179, arms: fl(66, 84), far: fl(-62, -78), legs: fl(75, -4), farLeg: fk(0.5, F, 1, 0))],
        rest: STAND, zones: [.standingCalf, .core], mirror: true, eyesOnLabel: true)
    let four = mod(FSEAT) { $0.open = 1; $0.lN = fl(86, -78); $0.aN = fk(0.690, 0.700, 1, 0); $0.aF = fk(0.500, 0.740, -1, 0) }
    d["fig4"] = FigureAnim(.front, [mod(four) { $0.lean = 0.75 }, mod(four) { $0.lean = 1 }],
        props: [.chairFront], rest: four, zones: [.glutes], mirror: true)
    d["hipflex"] = FigureAnim(.side, [
        fp(0.515, 0.60, 183, arms: fk(0.52, 0.585, -1, 0), legs: fk(0.68, F, 1, 0), farLeg: fk(0.255, 0.90, 0, 1)),
        fp(0.53, 0.607, 184, arms: fk(0.535, 0.592, -1, 0), legs: fk(0.68, F, 1, 0), farLeg: fk(0.255, 0.90, 0, 1))],
        rest: STAND, zones: [.hipflexor], mirror: true)

    // --- Suelo pélvico
    let pelvic = [SEAT, mod(SEAT) { $0.glow = 1; $0.torso = 180; $0.bend = 0.008 }]
    d["kslow"] = FigureAnim(.side, pelvic, props: [.chair(0.50)], rest: SEAT, zones: [.pelvis])
    d["kfast"] = FigureAnim(.side, pelvic, props: [.chair(0.50)], rest: SEAT, zones: [.pelvis])
    d["knack"] = FigureAnim(.side, [sitDown, mod(standUp) { $0.glow = 1 }], props: [.chair(0.49)],
        rest: mod(SEAT) { $0.hipX = 0.385 }, zones: [.pelvis])
    let belly = fp(0.40, 0.745, 181, arms: fk(0.440, 0.675, -1, 0.2), far: fk(0.448, 0.60, -1, 0.2), legs: fl(90, 2), farLeg: fl(88, -4))
    d["pbreath"] = FigureAnim(.side, [belly, mod(belly) { $0.torso = 183; $0.bend = 0.012; $0.aN = fk(0.452, 0.675, -1, 0.2); $0.aF = fk(0.458, 0.60, -1, 0.2) }],
        props: [.chair(0.50)], rest: SEAT, zones: [.pelvis, .lungs])

    // --- Movilidad
    d["catcow"] = FigureAnim(.side, [
        fp(0.40, 0.745, 172, arms: fk(0.60, 0.715, 0, 1), legs: fl(90, 2), farLeg: fl(88, -4)) { $0.bend = -0.062; $0.head = -34 },
        fp(0.40, 0.745, 178, arms: fk(0.60, 0.715, 0, 1), legs: fl(90, 2), farLeg: fl(88, -4)) { $0.bend = 0.045; $0.head = 24 }],
        props: [.chair(0.50)], rest: SEAT, zones: [.spine])
    d["wrists"] = FigureAnim(.side, [mod(SEAT) { $0.aN = fl(14, 96); $0.aF = fl(22, 100) }, mod(SEAT) { $0.aN = fl(14, 96); $0.aF = fl(22, 100); $0.sq = 1 }],
        props: [.chair(0.50), .handInset], rest: SEAT, zones: [.forearm])
    let up = fl(172, 178), upF = fl(-172, -178)
    d["shake"] = FigureAnim(.front, [
        mod(FRONT) { $0.aN = fl(30, 62); $0.aF = fl(-14, -8); $0.lN = fk(0.575, 0.945, 1, 0); $0.torso = 178 },
        mod(FRONT) { $0.aN = fl(14, 8); $0.aF = fl(-30, -62); $0.lF = fk(0.425, 0.945, -1, 0); $0.torso = 182 }],
        steps: ["Estírate alto": [mod(FRONT) { $0.aN = up; $0.aF = upF }, mod(FRONT) { $0.aN = up; $0.aF = upF; $0.shr = 0.02; $0.hipY = 0.522 }],
                "Inclínate a un lado": [mod(FRONT) { $0.torso = 164; $0.aN = fl(150, 158); $0.aF = fl(-190, -200); $0.hipX = 0.49 }],
                "Al otro lado": [mod(FRONT) { $0.torso = 196; $0.aN = fl(190, 200); $0.aF = fl(-150, -158); $0.hipX = 0.51 }]])

    // --- Mente y ojos
    d["breathe"] = FigureAnim(.side, [mod(SEAT) { $0.bend = -0.006; $0.lid = 1 }, mod(SEAT) { $0.torso = 183; $0.bend = 0.016; $0.shr = 0.008; $0.lid = 1 }],
        props: [.chair(0.50)], rest: SEAT, zones: [.lungs])
    d["eyes"] = FigureAnim(.side, [mod(SEAT) { $0.head = 4 }, mod(SEAT) { $0.head = 4; $0.lid = 1 }],
        props: [.chair(0.50), .eyeInset], rest: mod(SEAT) { $0.lid = 1 }, flip: true)
    return d
}()
