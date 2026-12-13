import AVFoundation

enum SoundName: CaseIterable {
    case tap, select, open, lock, success, fail, place, warn, seal
}

/// Erzeugt alle Sounds selbst (Obertöne, Rauschen, Hall) und spielt sie ab. Kein Audio-Asset nötig.
final class Sound {
    static let shared = Sound()
    private var players: [SoundName: AVAudioPlayer] = [:]

    private struct Voice {
        var noise = false
        var f0 = 440.0
        var f1 = 440.0
        var dur = 0.2
        var vol = 0.3
        var delay = 0.0
        var harm: [(Double, Double)] = [(1, 1)]
        var attack = 0.004
        var decay = 2.0
        var lp0 = 8000.0
        var lp1 = 8000.0
    }

    private static let bell: [(Double, Double)] = [(1, 1), (2, 0.5), (3, 0.25), (4.2, 0.14)]
    private static let wood: [(Double, Double)] = [(1, 1), (4, 0.35), (10, 0.08)]
    private static let soft: [(Double, Double)] = [(1, 1), (2, 0.5), (3, 0.3)]

    private static func tone(_ f0: Double, _ f1: Double? = nil, dur: Double, vol: Double, delay: Double = 0,
                             harm: [(Double, Double)] = [(1, 1)], attack: Double = 0.004, decay: Double = 2.0) -> Voice {
        Voice(noise: false, f0: f0, f1: f1 ?? f0, dur: dur, vol: vol, delay: delay, harm: harm, attack: attack, decay: decay)
    }

    private static func noise(dur: Double, vol: Double, delay: Double = 0, lp0: Double, lp1: Double, attack: Double = 0.002, decay: Double = 2.0) -> Voice {
        Voice(noise: true, dur: dur, vol: vol, delay: delay, attack: attack, decay: decay, lp0: lp0, lp1: lp1)
    }

    private static func design(_ name: SoundName) -> (voices: [Voice], reverb: Double, tail: Double) {
        switch name {
        case .tap:
            return ([tone(1900, 1500, dur: 0.035, vol: 0.20, harm: [(1, 1), (2, 0.3)], decay: 3),
                     noise(dur: 0.012, vol: 0.16, lp0: 9000, lp1: 4000, decay: 2.5)], 0, 0)
        case .select:
            return ([tone(784, dur: 0.24, vol: 0.30, harm: wood, decay: 3.2),
                     tone(1174.7, dur: 0.28, vol: 0.26, delay: 0.06, harm: wood, decay: 3.2)], 0.25, 0.12)
        case .open:
            return ([noise(dur: 0.55, vol: 0.30, lp0: 400, lp1: 6000, attack: 0.15, decay: 1.4),
                     tone(440, 1320, dur: 0.50, vol: 0.12, harm: [(1, 1), (2, 0.4)], attack: 0.05),
                     tone(2093, dur: 0.35, vol: 0.10, delay: 0.35, harm: bell, decay: 2.4)], 0.40, 0.25)
        case .lock:
            return ([tone(120, 42, dur: 0.30, vol: 0.95, harm: [(1, 1), (2, 0.25)], attack: 0.002, decay: 2.2),
                     noise(dur: 0.06, vol: 0.50, lp0: 3000, lp1: 800, decay: 3),
                     tone(2300, dur: 0.35, vol: 0.12, delay: 0.02, harm: [(1, 1), (2.76, 0.6), (5.4, 0.3)], decay: 3),
                     noise(dur: 0.02, vol: 0.30, delay: 0.09, lp0: 6000, lp1: 3000, decay: 3),
                     tone(1800, 1200, dur: 0.05, vol: 0.14, delay: 0.09, decay: 3)], 0.35, 0.25)
        case .seal:
            return ([noise(dur: 0.30, vol: 0.22, lp0: 5000, lp1: 500, attack: 0.02, decay: 1.2),
                     tone(180, 70, dur: 0.22, vol: 0.55, delay: 0.28, harm: [(1, 1), (2, 0.3)], decay: 2.4),
                     noise(dur: 0.04, vol: 0.30, delay: 0.28, lp0: 4000, lp1: 1200, decay: 3),
                     tone(3100, dur: 0.30, vol: 0.07, delay: 0.29, harm: [(1, 1), (2.76, 0.5)], decay: 3)], 0.30, 0.20)
        case .success:
            let n = [523.25, 659.25, 783.99, 1046.5]
            var v: [Voice] = []
            for (i, f) in n.enumerated() { v.append(tone(f, dur: 0.70, vol: 0.20, delay: Double(i) * 0.09, harm: bell, decay: 2.4)) }
            v.append(tone(2093, dur: 0.40, vol: 0.08, delay: 0.42, harm: bell, decay: 2.8))
            v.append(tone(2637, dur: 0.40, vol: 0.07, delay: 0.50, harm: bell, decay: 2.8))
            return (v, 0.50, 0.40)
        case .fail:
            return ([tone(330, 250, dur: 0.25, vol: 0.30, harm: soft, decay: 1.6),
                     tone(247, 165, dur: 0.45, vol: 0.35, delay: 0.18, harm: soft, decay: 1.6)], 0.20, 0.15)
        case .place:
            return ([tone(300, 140, dur: 0.12, vol: 0.60, decay: 2.5),
                     noise(dur: 0.03, vol: 0.20, lp0: 2500, lp1: 900, decay: 2.5),
                     tone(880, 1320, dur: 0.12, vol: 0.12, delay: 0.08, harm: wood, decay: 2.5)], 0.20, 0.10)
        case .warn:
            return ([tone(880, dur: 0.10, vol: 0.26, harm: [(1, 1), (1.5, 0.4)], decay: 1.8),
                     tone(988, dur: 0.10, vol: 0.26, delay: 0.15, harm: [(1, 1), (1.5, 0.4)], decay: 1.8)], 0.15, 0.10)
        }
    }

    private init() {
        applyCategory()
        for name in SoundName.allCases {
            let d = Sound.design(name)
            if let p = try? AVAudioPlayer(data: Sound.render(d.voices, reverb: d.reverb, tail: d.tail)) {
                p.volume = 0.95
                p.prepareToPlay()
                players[name] = p
            }
        }
    }

    /// Standard: respektiert den Stumm-Schalter. Mit "sound_force" spielen Sounds auch im Stumm-Modus.
    func applyCategory() {
        let force = UserDefaults.standard.bool(forKey: "sound_force")
        try? AVAudioSession.sharedInstance().setCategory(force ? .playback : .ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    var enabled: Bool { (UserDefaults.standard.object(forKey: "sound") as? Bool) ?? true }

    func play(_ name: SoundName) {
        guard enabled, let p = players[name] else { return }
        p.currentTime = 0
        p.play()
    }

    private static func render(_ voices: [Voice], reverb: Double, tail: Double) -> Data {
        let rate = 44100.0
        let total = (voices.map { $0.delay + $0.dur }.max() ?? 0.1) + tail
        let n = Int(total * rate) + 1
        var buf = [Double](repeating: 0, count: n)
        var seed: UInt64 = 88172645463325252
        func rnd() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) & 0xFFFF) / 32768.0 - 1.0
        }
        for v in voices {
            let start = Int(v.delay * rate)
            let len = max(1, Int(v.dur * rate))
            var phase = 0.0
            var lp = 0.0
            for i in 0..<len {
                let p = Double(i) / Double(len)
                let env = min(1.0, Double(i) / (rate * v.attack)) * pow(1.0 - p, v.decay)
                var s = 0.0
                if v.noise {
                    let cutoff = v.lp0 + (v.lp1 - v.lp0) * p
                    let a = min(1.0, 2.0 * Double.pi * cutoff / rate)
                    lp += a * (rnd() - lp)
                    s = lp * 2.5
                } else {
                    let f = v.f0 + (v.f1 - v.f0) * p
                    phase += 2.0 * Double.pi * f / rate
                    for (m, amp) in v.harm { s += sin(phase * m) * amp }
                    s /= max(1.0, v.harm.reduce(0.0) { $0 + $1.1 } * 0.6)
                }
                let idx = start + i
                if idx < n { buf[idx] += s * env * v.vol }
            }
        }
        if reverb > 0 {
            let taps: [(Int, Double)] = [(Int(0.037 * rate), 0.42), (Int(0.071 * rate), 0.30), (Int(0.113 * rate), 0.20)]
            let dry = buf
            for (d, g) in taps where d < n {
                for i in d..<n { buf[i] += dry[i - d] * g * reverb }
            }
        }
        var samples = [Int16](repeating: 0, count: n)
        for i in 0..<n { samples[i] = Int16(tanh(buf[i] * 1.1) * 30000.0) }
        let pcm = samples.withUnsafeBufferPointer { Data(buffer: $0) }

        var h = Data()
        func u32(_ x: UInt32) { var y = x.littleEndian; withUnsafeBytes(of: &y) { h.append(contentsOf: $0) } }
        func u16(_ x: UInt16) { var y = x.littleEndian; withUnsafeBytes(of: &y) { h.append(contentsOf: $0) } }
        h.append(contentsOf: Array("RIFF".utf8)); u32(UInt32(36 + pcm.count))
        h.append(contentsOf: Array("WAVE".utf8))
        h.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1); u32(44100); u32(44100 * 2); u16(2); u16(16)
        h.append(contentsOf: Array("data".utf8)); u32(UInt32(pcm.count))
        h.append(pcm)
        return h
    }
}
