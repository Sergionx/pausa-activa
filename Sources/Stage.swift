import Foundation

// MARK: - Director de escena: junta figura, oficina, luz y transiciones

/// Recuerda la última postura para pasar de un ejercicio a otro sin saltos.
final class StageMemory {
    var key = ""
    var last: FPose? = nil
    var lastView: FView = .side
    var lastMirror = false
    var from: FPose? = nil
    var fromView: FView = .side
    var fromMirror = false
    var changedAt = -10.0
    var props: [FProp] = []
    var fromProps: [FProp] = []
    var exercise = ""
    var newScene = true      // cambian el ejercicio o el lado; si no, los muebles no se tocan
}

struct SceneInput {
    var exercise: Exercise
    var step: Step
    var rhythm: Rhythm
    var elapsed: Double      // segundos dentro del paso
    var stepKey: String      // cambia con cada paso
    var clock: Double        // segundos que siempre avanzan (vaivén, parpadeo)
    var hour: Double         // 0…24
    var lightHour: Double? = nil   // nil = la luz sigue a la hora
    var look: Look
    var reduceMotion = false
}

func composeScene(_ s: SceneInput, width: Double, height: Double, memory: StageMemory) -> [Op] {
    var ink = Ink()
    guard width > 4, height > 4 else { return [] }
    let unit = min(height / 1.17, width / 1.02)
    let x0 = 0.5 - width / unit / 2, x1 = 0.5 + width / unit / 2
    let light = Daylight.at(s.lightHour ?? s.hour)
    let anim = FIGURES[s.exercise.id]
    let props = anim?.props ?? []
    let t = s.reduceMotion ? 0 : s.clock

    var ownDesk = false
    for p in props { if case .desk = p { ownDesk = true } }

    ink.group(at: pt(width / 2 - 0.5 * unit, height - 1.055 * unit), scale: unit) { g in
        if height / unit > 1.18 { g.rect(x0, -height / unit, x1 - x0, height / unit, 0, light.wall.lighter(0.18)) }
        g.office(x0: x0, x1: x1, light: light, hour: s.hour, t: t, showDesk: !ownDesk)
        guard let anim, let st = stagedPose(for: s.exercise, step: s.step, rhythm: s.rhythm, at: s.elapsed, reduceMotion: s.reduceMotion) else { return }

        // Transición desde la postura anterior
        if memory.key != s.stepKey {
            memory.from = memory.last; memory.fromView = memory.lastView; memory.fromMirror = memory.lastMirror
            memory.changedAt = memory.key.isEmpty ? -10 : s.clock
            memory.key = s.stepKey
            memory.newScene = memory.exercise != s.exercise.id || memory.lastMirror != st.mirror
            memory.exercise = s.exercise.id
            memory.fromProps = memory.props; memory.props = props
        }
        let raw = angular(st.pose, st.view)
        var pose = st.pose, view = st.view, mirror = st.mirror, squash = 1.0
        let k = s.reduceMotion ? 1 : min(1, max(0, (s.clock - memory.changedAt) / 0.5))
        if k < 1, let from = memory.from {
            if memory.fromView == view && memory.fromMirror == mirror {
                pose = blend(from, raw, smooth(k))
            } else if k < 0.5 {       // se da la vuelta
                pose = from; view = memory.fromView; mirror = memory.fromMirror; squash = max(0.2, cos(k * .pi))
            } else { squash = max(0.2, -cos(k * .pi)) }
        }
        if k >= 1 || memory.from == nil { memory.last = raw; memory.lastView = st.view; memory.lastMirror = st.mirror }
        else { memory.last = angular(pose, view); memory.lastView = view; memory.lastMirror = mirror }

        // Muebles: se van los del ejercicio anterior y luego entran los nuevos.
        // Entre pasos del mismo ejercicio (inhalar, exhalar…) se quedan quietos.
        let samePlace = !memory.newScene || (memory.fromProps == props && memory.fromMirror == st.mirror)
        let leaving = !samePlace && k < 0.5
        let shown = leaving ? memory.fromProps : props
        let fade = samePlace ? 1 : smooth(abs(2 * k - 1))
        var life = Life()
        life.effort = st.effort * (memory.newScene ? smooth(k) : 1)
        if s.reduceMotion { life.breath = 0.5 } else {
            switch s.rhythm.kind {
            case .breathe, .hold, .rest: life.breath = s.rhythm.state(at: s.elapsed).value
            default: life.breath = 0.5 - 0.5 * cos(s.clock * 2 * .pi / 3.2)
            }
            let b = s.clock.truncatingRemainder(dividingBy: 4.3)
            life.blink = b < 0.16 ? sin(b / 0.16 * .pi) : 0
        }

        let center = pt(0.5, 0)
        g.group(at: center, scale: mirror ? -1 : 1, 1) { m in
            m.group(at: pt(-0.5, 0)) { f in
                f.opacity = fade; f.furniture(shown, light: light, x1: mirror ? 1 - x0 : x1); f.opacity = 1
                let hx = pose.hipX, sk = skeleton(pose, view)
                let lo: Double = min(sk.fN.x, sk.fF.x, sk.hip.x), hi: Double = max(sk.fN.x, sk.fF.x, sk.hip.x)
                f.ellipse(pt((lo + hi) / 2 + 0.02, FLOOR + 0.006), (hi - lo) / 2 + 0.085, 0.017, RGBA(0x1b2430, 0.20))
                f.group(at: pt(hx, 0), scale: squash, 1) { q in
                    q.group(at: pt(-hx, 0)) { c in
                        c.character(pose, view, look: s.look, life: life, zones: anim.zones, props: shown)
                    }
                }
            }
        }
        // Lupas de detalle
        g.opacity = memory.newScene ? smooth(k) : 1
        for p in props {
            switch p {
            case .handInset: g.handDetail(at: pt(0.88, 0.33), 0.155, label: s.step.label, v: s.reduceMotion ? 0.5 : (s.step.label.hasPrefix("Círculos") ? (s.elapsed / 1.6) : s.rhythm.state(at: s.elapsed).value), look: s.look)
            case .eyeInset: g.eyeDetail(at: pt(0.92, 0.33), 0.145, lid: st.pose.lid, look: s.look)
            default: break
            }
        }
        g.opacity = 1
    }
    return ink.ops
}

/// Figura quieta para listas, sobre fondo transparente.
func composeThumb(_ e: Exercise, width: Double, height: Double, look: Look) -> [Op] {
    guard let anim = FIGURES[e.id] else { return [] }
    var ink = Ink()
    let i = anim.poses.count == 2 ? 1 : 0
    let pose = e.id == "chairsq" || e.id == "knack" || e.id == "burst" || e.id == "lunge" || e.id == "deskpush" ? poseAt(anim.poses, 0.25) : anim.poses[i]
    let unit = min(width, height) / 1.06
    ink.group(at: pt(width / 2 - 0.5 * unit, height / 2 - 0.47 * unit), scale: unit) { g in
        g.group(at: pt(0.5, 0), scale: anim.flip ? -1 : 1, 1) { m in
            m.group(at: pt(-0.5, 0)) { f in
                f.furniture(anim.props.filter { if case .backwall = $0 { return false } else { return true } }, light: Daylight.at(12), x1: 1.02)
                f.character(pose, anim.view, look: look, life: Life(breath: 0.6, blink: 0, effort: 0.8), zones: anim.zones, props: anim.props)
            }
        }
    }
    return ink.ops
}
