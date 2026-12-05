import AVFoundation

enum SoundName: CaseIterable {
    case tap, select, open, lock, success, fail, place, warn
}

/// Erzeugt alle Sounds selbst (kein Audio-Asset nötig) und spielt sie ab.
final class Sound {
    static let shared = Sound()
    private var players: [SoundName: AVAudioPlayer] = [:]

    private struct Tone {
        var f0: Double
        var f1: Double
        var dur: Double
        var vol: Double
        var delay: Double = 0
    }

    private init() {
        // .ambient: respektiert den Stumm-Schalter und stoppt keine Musik
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for name in SoundName.allCases {
            let data = Sound.wav(Sound.tones(for: name))
            if let p = try? AVAudioPlayer(data: data) {
                p.prepareToPlay()
                players[name] = p
            }
        }
    }

    var enabled: Bool {
        (UserDefaults.standard.object(forKey: "sound") as? Bool) ?? true
    }

    func play(_ name: SoundName) {
        guard enabled, let p = players[name] else { return }
        p.currentTime = 0
        p.play()
    }

    private static func tones(for name: SoundName) -> [Tone] {
        switch name {
        case .tap:
            return [Tone(f0: 1300, f1: 950, dur: 0.05, vol: 0.30)]
        case .select:
            return [Tone(f0: 700, f1: 700, dur: 0.05, vol: 0.28),
                    Tone(f0: 1050, f1: 1050, dur: 0.07, vol: 0.28, delay: 0.045)]
        case .open:
            return [Tone(f0: 280, f1: 900, dur: 0.30, vol: 0.30),
                    Tone(f0: 560, f1: 1800, dur: 0.30, vol: 0.12)]
        case .lock:
            return [Tone(f0: 190, f1: 60, dur: 0.22, vol: 0.85),
                    Tone(f0: 2200, f1: 1500, dur: 0.03, vol: 0.30)]
        case .success:
            return [Tone(f0: 523.25, f1: 523.25, dur: 0.18, vol: 0.30),
                    Tone(f0: 659.25, f1: 659.25, dur: 0.18, vol: 0.30, delay: 0.12),
                    Tone(f0: 783.99, f1: 783.99, dur: 0.18, vol: 0.30, delay: 0.24),
                    Tone(f0: 1046.5, f1: 1046.5, dur: 0.45, vol: 0.32, delay: 0.36)]
        case .fail:
            return [Tone(f0: 420, f1: 300, dur: 0.22, vol: 0.40),
                    Tone(f0: 300, f1: 110, dur: 0.40, vol: 0.45, delay: 0.18)]
        case .place:
            return [Tone(f0: 520, f1: 240, dur: 0.14, vol: 0.55),
                    Tone(f0: 1040, f1: 700, dur: 0.08, vol: 0.18)]
        case .warn:
            return [Tone(f0: 880, f1: 880, dur: 0.08, vol: 0.30),
                    Tone(f0: 880, f1: 880, dur: 0.08, vol: 0.30, delay: 0.12)]
        }
    }

    private static func wav(_ tones: [Tone]) -> Data {
        let rate = 44100.0
        let total = tones.map { $0.delay + $0.dur }.max() ?? 0.1
        let count = Int(total * rate) + 1
        var buf = [Double](repeating: 0, count: count)
        for t in tones {
            let start = Int(t.delay * rate)
            let n = max(1, Int(t.dur * rate))
            var phase = 0.0
            for i in 0..<n {
                let p = Double(i) / Double(n)
                let f = t.f0 + (t.f1 - t.f0) * p
                phase += 2.0 * Double.pi * f / rate
                let attack = min(1.0, Double(i) / (rate * 0.004))
                let env = attack * pow(1.0 - p, 2.0)
                let idx = start + i
                if idx < count { buf[idx] += sin(phase) * env * t.vol }
            }
        }
        var samples = [Int16](repeating: 0, count: count)
        for i in 0..<count {
            let v = max(-1.0, min(1.0, buf[i]))
            samples[i] = Int16(v * 32000.0)
        }
        let pcm = samples.withUnsafeBufferPointer { Data(buffer: $0) }

        var h = Data()
        func u32(_ v: UInt32) { var x = v.littleEndian; withUnsafeBytes(of: &x) { h.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { var x = v.littleEndian; withUnsafeBytes(of: &x) { h.append(contentsOf: $0) } }
        h.append(contentsOf: Array("RIFF".utf8)); u32(UInt32(36 + pcm.count))
        h.append(contentsOf: Array("WAVE".utf8))
        h.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1); u32(44100); u32(44100 * 2); u16(2); u16(16)
        h.append(contentsOf: Array("data".utf8)); u32(UInt32(pcm.count))
        h.append(pcm)
        return h
    }
}
