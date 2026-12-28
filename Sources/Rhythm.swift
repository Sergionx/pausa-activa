import SwiftUI
import AVFoundation

// MARK: - Patrones de ritmo

enum PatternKind { case breathe, tempo, alternate, hold, squeeze, cadence, walk, rest }

/// Qué sonido marca el inicio de una fase.
enum Cue { case none, up, down, inhale, exhale, squeeze, release, holdIn, holdOut, beatL, beatR, blink, swing }

struct RPhase {
    let name: String
    let dur: Double
    let from: Double   // posición 0…1 al empezar la fase
    let to: Double     // posición 0…1 al terminarla
    let cue: Cue
}

struct RState {
    let rep: Int
    let phaseIndex: Int
    let phase: RPhase
    let progress: Double     // 0…1 dentro de la fase
    let value: Double        // posición actual 0…1
    let phaseLeft: Double    // segundos que quedan de la fase
}

struct Rhythm {
    let kind: PatternKind
    let cycle: [RPhase]
    var sound = true
    var bpm: Int? = nil

    var cycleDur: Double { max(0.05, cycle.reduce(0) { $0 + $1.dur }) }

    func state(at t: Double) -> RState {
        let tt = max(0, t)
        let rep = Int(tt / cycleDur)
        var within = tt - Double(rep) * cycleDur
        for (i, p) in cycle.enumerated() {
            if within < p.dur || i == cycle.count - 1 {
                let pr = p.dur > 0 ? min(1, max(0, within / p.dur)) : 1
                let e: Double
                switch kind {
                case .squeeze: e = 1 - pow(1 - pr, 3)          // apretar es rápido al principio
                default: e = 0.5 - 0.5 * cos(.pi * pr)          // movimiento corporal: suave en los extremos
                }
                return RState(rep: rep, phaseIndex: i, phase: p, progress: pr,
                              value: p.from + (p.to - p.from) * e, phaseLeft: max(0, p.dur - within))
            }
            within -= p.dur
        }
        let p = cycle[0]
        return RState(rep: rep, phaseIndex: 0, phase: p, progress: 0, value: p.from, phaseLeft: p.dur)
    }
}

private func P(_ n: String, _ d: Double, _ f: Double, _ t: Double, _ c: Cue = .none) -> RPhase {
    RPhase(name: n, dur: max(0.05, d), from: f, to: t, cue: c)
}

/// Fases definidas como fracciones de un ciclo; el ciclo sale de las repeticiones del paso.
private func makeTempo(_ sec: Int, reps: Int?, cycle: Double, _ parts: [(String, Double, Double, Double, Cue)],
                   kind: PatternKind = .tempo) -> Rhythm {
    let cyc = reps.map { Double(sec) / Double($0) } ?? cycle
    return Rhythm(kind: kind, cycle: parts.map { P($0.0, $0.1 * cyc, $0.2, $0.3, $0.4) })
}

private func rest() -> Rhythm {
    Rhythm(kind: .rest, cycle: [P("Inhala", 4, 0, 1), P("Exhala", 4, 1, 0)], sound: false)
}

private func hold() -> Rhythm {
    // En los isométricos el riesgo es aguantar el aire: recordar respirar unas 12 veces/min.
    Rhythm(kind: .hold, cycle: [P("Inhala", 2.5, 0, 1, .holdIn), P("Exhala", 2.5, 1, 0, .holdOut)])
}

private func cadence(_ bpm: Int, sound: Bool = true, kind: PatternKind = .cadence) -> Rhythm {
    let beat = 60.0 / Double(bpm)
    return Rhythm(kind: kind, cycle: [P("Izquierda", beat, 0, 1, .beatL), P("Derecha", beat, 1, 0, .beatR)],
                  sound: sound, bpm: bpm)
}

private func swing(_ cycle: Double, _ a: String, _ b: String) -> Rhythm {
    Rhythm(kind: .alternate, cycle: [
        P(a, cycle * 0.25, 0.5, 0, .swing), P("Vuelve al centro", cycle * 0.25, 0, 0.5),
        P(b, cycle * 0.25, 0.5, 1, .swing), P("Vuelve al centro", cycle * 0.25, 1, 0.5),
    ])
}

private func isRest(_ l: String) -> Bool {
    ["Descansa", "Cambia", "Recupera", "Relaja"].contains { l.hasPrefix($0) }
}

/// El ritmo de cada paso de cada ejercicio. Todos los ejercicios tienen uno.
func rhythm(for e: Exercise, step: Step) -> Rhythm {
    let l = step.label, sec = step.sec
    func tempo(_ sec: Int, reps: Int?, cycle: Double, _ parts: [(String, Double, Double, Double, Cue)], kind: PatternKind = .tempo) -> Rhythm {
        makeTempo(sec, reps: reps.map { Tuning.reps($0, step.scale) }, cycle: cycle, parts, kind: kind)
    }
    switch e.id {
    // Respiración guiada: cada paso ya es una fase
    case "breathe", "pbreath", "catcow":
        return l.hasPrefix("Inhal")
            ? Rhythm(kind: .breathe, cycle: [P("Inhala", Double(sec), 0, 1, .inhale)])
            : Rhythm(kind: .breathe, cycle: [P("Exhala", Double(sec), 1, 0, .exhale)])

    // Contracciones
    case "kslow":
        return l.hasPrefix("Aprieta")
            ? Rhythm(kind: .squeeze, cycle: [P("Aprieta", 1.2, 0, 1, .squeeze), P("Mantén", Double(sec) - 1.2, 1, 1)])
            : Rhythm(kind: .squeeze, cycle: [P("Suelta", 1.5, 1, 0, .release), P("Descansa", Double(sec) - 1.5, 0, 0)])
    case "kfast":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 10, cycle: 1.5, [("Aprieta", 0.45, 0, 1, .squeeze), ("Suelta", 0.55, 1, 0, .release)], kind: .squeeze)
    case "palm":
        return l.hasPrefix("Empuja")
            ? Rhythm(kind: .squeeze, cycle: [P("Empuja", 1, 0, 1, .squeeze), P("Mantén", Double(sec) - 1, 1, 1)])
            : Rhythm(kind: .squeeze, cycle: [P("Suelta", 1.2, 1, 0, .release), P("Descansa", Double(sec) - 1.2, 0, 0)])
    case "chintuck":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 10, cycle: 4.5, [("Barbilla atrás", 0.22, 0, 1, .squeeze), ("Mantén", 0.45, 1, 1, .none),
                                                ("Suelta", 0.33, 1, 0, .release)], kind: .squeeze)
    case "scap":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 7, cycle: 6, [("Aprieta", 0.17, 0, 1, .squeeze), ("Mantén", 0.5, 1, 1, .none),
                                             ("Suelta", 0.33, 1, 0, .release)], kind: .squeeze)
    case "grip":
        if l.hasPrefix("Suelta") { return rest() }
        return hold()
    case "wrists":
        if l.hasPrefix("Círculos") { return swing(1.6, "Gira", "Gira") }
        if l.hasPrefix("Abre") {
            return tempo(sec, reps: nil, cycle: 1.0, [("Cierra", 0.5, 0, 1, .squeeze), ("Abre", 0.5, 1, 0, .release)], kind: .squeeze)
        }
        return hold()

    // Tempo de repetición (1 = arriba)
    case "chairsq":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 10, cycle: 3, [("Baja", 0.5, 1, 0, .down), ("Sube", 0.5, 0, 1, .up)])
    case "calves":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 20, cycle: 2.25, [("Sube", 0.4, 0, 1, .up), ("Baja", 0.6, 1, 0, .down)])
    case "deskpush":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 12, cycle: 3.3, [("Baja", 0.6, 1, 0, .down), ("Empuja", 0.4, 0, 1, .up)])
    case "wallpush":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 15, cycle: 2.7, [("Baja", 0.6, 1, 0, .down), ("Empuja", 0.4, 0, 1, .up)])
    case "shrug":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 15, cycle: 2.7, [("Sube", 0.3, 0, 1, .up), ("Pausa", 0.3, 1, 1, .none), ("Baja", 0.4, 1, 0, .down)])
    case "latraise":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 12, cycle: 3.3, [("Sube", 0.35, 0, 1, .up), ("Baja", 0.65, 1, 0, .down)])
    case "kneeraise":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 11, cycle: 3.6, [("Sube", 0.45, 0, 1, .up), ("Baja", 0.55, 1, 0, .down)])
    case "lunge":
        if isRest(l) { return rest() }
        return tempo(sec, reps: nil, cycle: 3, [("Baja", 0.5, 1, 0, .down), ("Sube", 0.5, 0, 1, .up)])
    case "dips":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 10, cycle: 4, [("Baja", 0.65, 1, 0, .down), ("Sube", 0.35, 0, 1, .up)])
    case "knack":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 8, cycle: 5, [("Activa el suelo pélvico", 0.2, 0, 0.15, .squeeze),
                                             ("Levántate", 0.4, 0.15, 1, .up), ("Siéntate y suelta", 0.4, 1, 0, .down)])
    case "angels":
        if isRest(l) { return rest() }
        return tempo(sec, reps: 10, cycle: 5, [("Arriba", 0.5, 0, 1, .up), ("Abajo", 0.5, 1, 0, .down)])
    case "kickback":
        return tempo(sec, reps: nil, cycle: 2.5, [("Atrás", 0.4, 0, 1, .up), ("Vuelve", 0.6, 1, 0, .down)])
    case "soleus":
        return tempo(sec, reps: nil, cycle: 2, [("Sube el talón", 0.5, 0, 1, .up), ("Baja", 0.5, 1, 0, .down)])
    case "burst":
        if l.hasPrefix("Recupera") { return rest() }
        return tempo(sec, reps: nil, cycle: 1.6, [("Baja", 0.5, 1, 0, .down), ("Sube a puntillas", 0.5, 0, 1, .up)])

    // Alternancia lenta
    case "deadbug":
        if isRest(l) { return rest() }
        return swing(8, "Brazo derecho y pierna izquierda", "Brazo izquierdo y pierna derecha")
    case "standcrunch":
        if isRest(l) { return rest() }
        return swing(4, "Codo derecho a rodilla izquierda", "Codo izquierdo a rodilla derecha")
    case "thoracic":
        return swing(6, "Gira a la izquierda", "Gira a la derecha")

    // Cadencia
    case "march":
        return cadence(l.hasPrefix("Rápido") ? 140 : 110)
    case "stepjack":
        if l.hasPrefix("Suave") { return cadence(50) }
        return cadence(l.contains("rápido") ? 80 : 60)
    case "shadow":
        return cadence(l.hasPrefix("Suave") ? 90 : 150)
    case "shake":
        if l.hasPrefix("Sacude") { return cadence(160, sound: false) }
        return hold()

    // Caminar: estarás lejos del Mac, solo visual
    case "walk", "walkthink":
        return cadence(110, sound: false, kind: .walk)

    // Vista: recordar parpadear
    case "eyes":
        if l.hasPrefix("Ojos cerrados") { return rest() }
        if l.hasPrefix("Parpadea") {
            return Rhythm(kind: .hold, cycle: [P("Cierra los ojos", 1, 0, 1, .blink), P("Ábrelos", 1, 1, 0)])
        }
        return Rhythm(kind: .hold, cycle: [P("Mira lejos", 3.5, 0, 0.3), P("Parpadea", 0.5, 0.3, 1, .blink)])

    // Sostener respirando (sentadilla en pared, planchas, estiramientos, equilibrio…)
    default:
        return isRest(l) ? rest() : hold()
    }
}

/// Lado indicado en la etiqueta, para panear el sonido.
func sidePan(_ label: String) -> Double {
    let l = label.lowercased()
    if l.contains("izquierd") { return -0.6 }
    if l.contains("derech") { return 0.6 }
    return 0
}

// MARK: - Sintetizador suave (sin archivos de audio)

final class Synth {
    static let shared = Synth()

    enum Shape { case bell, swell, tick }

    struct Voice {
        var f0: Double, f1: Double, dur: Double, amp: Double, pan: Double
        var shape: Shape, noise: Double, delay: Double
        var t: Double = 0, ph: Double = 0, ph2: Double = 0, lp: Double = 0
    }

    private let engine = AVAudioEngine()
    private var node: AVAudioSourceNode?
    private let lock = NSLock()
    private var voices: [Voice] = []
    private var sampleRate: Double = 44100
    private var started = false

    var volume: Double = 0.3 {
        didSet { engine.mainMixerNode.outputVolume = Float(max(0, min(1, volume))) }
    }

    func start() {
        guard !started else { return }
        let out = engine.outputNode.inputFormat(forBus: 0)
        sampleRate = out.sampleRate > 0 ? out.sampleRate : 44100
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return }
        let n = AVAudioSourceNode(format: fmt) { [unowned self] _, _, frames, abl -> OSStatus in
            self.render(Int(frames), abl)
            return noErr
        }
        node = n
        engine.attach(n)
        engine.connect(n, to: engine.mainMixerNode, format: fmt)
        engine.mainMixerNode.outputVolume = Float(volume)
        do { try engine.start(); started = true } catch { started = false }
    }

    func play(_ f0: Double, _ f1: Double? = nil, dur: Double, amp: Double, pan: Double = 0,
              shape: Shape = .bell, noise: Double = 0, delay: Double = 0) {
        start()
        lock.lock()
        if voices.count < 24 {
            voices.append(Voice(f0: f0, f1: f1 ?? f0, dur: dur, amp: amp, pan: max(-1, min(1, pan)),
                                shape: shape, noise: noise, delay: delay))
        }
        lock.unlock()
    }

    private func render(_ frames: Int, _ abl: UnsafeMutablePointer<AudioBufferList>) {
        let bufs = UnsafeMutableAudioBufferListPointer(abl)
        guard bufs.count >= 2,
              let L = bufs[0].mData?.assumingMemoryBound(to: Float.self),
              let R = bufs[1].mData?.assumingMemoryBound(to: Float.self) else { return }
        for i in 0..<frames { L[i] = 0; R[i] = 0 }
        let dt = 1.0 / sampleRate
        lock.lock()
        for v in voices.indices {
            var vo = voices[v]
            let gl = cos((vo.pan + 1) * .pi / 4), gr = sin((vo.pan + 1) * .pi / 4)
            for i in 0..<frames {
                vo.t += dt
                let local = vo.t - vo.delay
                if local < 0 || local > vo.dur { continue }
                let p = local / vo.dur
                let f = vo.f0 + (vo.f1 - vo.f0) * p
                vo.ph += 2 * .pi * f * dt
                vo.ph2 += 2 * .pi * f * 2.76 * dt
                var env: Double
                var s: Double
                switch vo.shape {
                case .bell:   // campana suave: ataque corto y caída exponencial
                    env = min(1, local / 0.006) * exp(-local * 5.5 / vo.dur)
                    s = sin(vo.ph) + 0.22 * sin(vo.ph2) * exp(-local * 12)
                case .tick:   // toque de madera muy corto
                    env = min(1, local / 0.002) * exp(-local * 9 / vo.dur)
                    s = sin(vo.ph) * 0.8 + 0.2 * sin(vo.ph * 2.01)
                case .swell:  // respiración: entra y sale sin bordes
                    env = pow(sin(.pi * p), 1.6)
                    s = sin(vo.ph)
                }
                if vo.noise > 0 {
                    vo.lp += 0.08 * (Double.random(in: -1...1) - vo.lp)   // ruido filtrado: "shhh"
                    s += vo.lp * vo.noise * 6
                }
                let x = Float(s * env * vo.amp)
                L[i] += x * Float(gl)
                R[i] += x * Float(gr)
            }
            voices[v] = vo
        }
        voices.removeAll { $0.t - $0.delay > $0.dur }
        lock.unlock()
        for i in 0..<frames { L[i] = max(-0.9, min(0.9, L[i])); R[i] = max(-0.9, min(0.9, R[i])) }
    }
}

// MARK: - Paleta de sonidos ligeros

enum Sounds {
    static func cue(_ c: Cue, phase: RPhase, pan: Double) {
        let s = Synth.shared
        switch c {
        case .none: break
        case .up: s.play(1046.5, dur: 0.35, amp: 0.20, pan: pan)                       // Do6: sube
        case .down: s.play(698.5, dur: 0.40, amp: 0.18, pan: pan)                      // Fa5: baja
        case .inhale: s.play(196, 293.7, dur: phase.dur, amp: 0.16, pan: pan, shape: .swell, noise: 0.025)
        case .exhale: s.play(293.7, 174.6, dur: phase.dur, amp: 0.14, pan: pan, shape: .swell, noise: 0.05)
        case .squeeze: s.play(523.3, 784, dur: 0.22, amp: 0.16, pan: pan, shape: .tick)
        case .release: s.play(784, 523.3, dur: 0.30, amp: 0.13, pan: pan, shape: .tick)
        case .holdIn: s.play(220, 246.9, dur: min(1.6, phase.dur), amp: 0.07, pan: pan, shape: .swell)
        case .holdOut: s.play(246.9, 196, dur: min(1.6, phase.dur), amp: 0.06, pan: pan, shape: .swell)
        case .beatL: s.play(587.3, dur: 0.12, amp: 0.20, pan: -0.5, shape: .tick)
        case .beatR: s.play(587.3, dur: 0.12, amp: 0.16, pan: 0.5, shape: .tick)
        case .blink: s.play(1318.5, dur: 0.25, amp: 0.08, pan: pan)
        case .swing: s.play(880, dur: 0.3, amp: 0.12, pan: phase.to < 0.5 ? -0.5 : (phase.to > 0.5 ? 0.5 : 0))
        }
    }

    static func countdown(_ n: Int) { Synth.shared.play(n == 1 ? 1568 : 1318.5, dur: 0.12, amp: 0.07, shape: .tick) }

    static func stepChange(pan: Double) {
        Synth.shared.play(784, dur: 0.5, amp: 0.15, pan: pan)
        Synth.shared.play(1046.5, dur: 0.6, amp: 0.13, pan: pan, delay: 0.11)
    }

    static func exerciseChange() {
        for (i, f) in [659.3, 784, 987.8].enumerated() {
            Synth.shared.play(f, dur: 0.7, amp: 0.13, delay: Double(i) * 0.1)
        }
    }

    static func preview() {
        exerciseChange()
        Synth.shared.play(196, 293.7, dur: 2.2, amp: 0.16, shape: .swell, noise: 0.025, delay: 0.6)
    }
}

// MARK: - Motor: escucha la sesión y toca en el instante justo

@MainActor
final class RhythmEngine {
    static let shared = RhythmEngine()
    private var timer: Timer?
    private var lastPhaseKey = ""
    private var lastStepKey = ""
    private var lastExercise = ""
    private var lastCount = -1

    func start() {
        guard timer == nil else { return }
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { _ in
            Task { @MainActor in RhythmEngine.shared.frame() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func frame() {
        let m = AppModel.shared
        Synth.shared.volume = m.settings.soundVolume
        guard let s = m.session else {
            lastPhaseKey = ""; lastStepKey = ""; lastExercise = ""; lastCount = -1
            return
        }
        let e = ex(s.ids[s.i])
        let step = e.steps[min(s.st, e.steps.count - 1)]
        let mode = m.settings.soundMode
        let el = m.elapsed(s)
        let r = rhythm(for: e, step: step)
        let pan = sidePan(step.label)

        let exKey = "\(s.i)-\(e.id)"
        let stepKey = "\(exKey)-\(s.st)"
        if stepKey != lastStepKey {
            if !lastStepKey.isEmpty && mode != .silent {
                if exKey != lastExercise { Sounds.exerciseChange() } else { Sounds.stepChange(pan: pan) }
            }
            lastStepKey = stepKey
            lastExercise = exKey
            lastPhaseKey = ""
            lastCount = Int(ceil(Double(step.sec) - el))
        }
        guard s.running else { return }

        // Cuenta atrás suave en los últimos 3 s de pasos largos
        let left = Int(ceil(Double(step.sec) - el))
        if left != lastCount {
            if (1...3).contains(left) && step.sec >= 8 && mode != .silent { Sounds.countdown(left) }
            lastCount = left
        }

        // Pulso de la fase
        guard mode == .full, r.sound else { return }
        let st = r.state(at: el)
        let key = "\(stepKey)-\(st.rep)-\(st.phaseIndex)"
        if key != lastPhaseKey {
            lastPhaseKey = key
            if st.progress < 0.5 { Sounds.cue(st.phase.cue, phase: st.phase, pan: pan) }
        }
    }
}
