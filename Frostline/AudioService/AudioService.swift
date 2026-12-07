import AVFoundation

enum Sound: String { case wind, snow, steps, fire, craft, interface }

final class AudioService {
    private let queue = DispatchQueue(label: "com.Frostline.audio", qos: .userInitiated)
    private var sessionReady = false
    private var ambient: AVAudioPlayer?, effect: AVAudioPlayer?
    private var active: Sound?
    private var cache: [Sound: Data] = [:]
    func play(_ sound: Sound, volume: Double, loop: Bool = false) {
        queue.async { [weak self] in self?.render(sound, volume: volume, loop: loop) }
    }
    private func render(_ sound: Sound, volume: Double, loop: Bool) {
        if loop, active == sound, ambient?.isPlaying == true {
            ambient?.volume = Float(volume) * 0.45
            return
        }
        do {
            if !sessionReady {
                try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
                try AVAudioSession.sharedInstance().setActive(true)
                sessionReady = true
            }
            let data = cache[sound] ?? Self.wave(sound)
            cache[sound] = data
            let p = try AVAudioPlayer(data: data)
            p.volume = Float(volume) * (loop ? 0.45 : 0.65)
            p.numberOfLoops = loop ? -1 : 0
            if loop {
                ambient = p
                active = sound
            } else {
                effect = p
            }
            p.play()
        } catch { silence() }
    }
    func stopAmbience() {
        queue.async { [weak self] in
            self?.ambient?.stop()
            self?.active = nil
        }
    }
    func stop() { queue.async { [weak self] in self?.silence() } }
    private func silence() {
        ambient?.stop()
        effect?.stop()
        active = nil
    }
    private static func wave(_ sound: Sound) -> Data {
        let rate = 22050
        let length: Double = [.wind, .snow, .fire].contains(sound) ? 3.2 : sound == .steps ? 0.5 : 0.19
        let count = Int(length * Double(rate))
        var bytes = Data()
        var noise = 0.0
        var rng = SeededRandom(state: UInt64(sound.rawValue.utf8.reduce(0) { $0 + Int($1) }))
        func word<T: FixedWidthInteger>(_ x: T) {
            var n = x.littleEndian
            withUnsafeBytes(of: &n) { bytes.append(contentsOf: $0) }
        }
        func tag(_ s: String) { bytes.append(contentsOf: s.utf8) }
        tag("RIFF")
        word(UInt32(36 + count * 2))
        tag("WAVEfmt ")
        word(UInt32(16))
        word(UInt16(1))
        word(UInt16(1))
        word(UInt32(rate))
        word(UInt32(rate * 2))
        word(UInt16(2))
        word(UInt16(16))
        tag("data")
        word(UInt32(count * 2))
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let raw = Double(rng.index(2001)) / 1000 - 1
            noise = 0.965 * noise + 0.035 * raw
            let edge = min(1, min(t, length - t) * 24)
            let sample: Double
            switch sound {
            case .wind: sample = noise * (0.6 + 0.3 * sin(t * 2))
            case .snow: sample = noise * 0.8 + raw * 0.022
            case .fire: sample = noise * 0.7 + (raw > 0.97 ? raw * 0.22 : 0)
            case .steps: sample = (noise + 0.10 * raw) * exp(-14 * t.truncatingRemainder(dividingBy: 0.25))
            case .craft: sample = (sin(t * 3100) + sin(t * 5100)) * 0.13 * exp(-20 * t)
            case .interface: sample = sin(t * 2200) * 0.14 * exp(-38 * t)
            }
            word(Int16((sample * edge).limited(-1, 1) * 30000))
        }
        return bytes
    }
}
