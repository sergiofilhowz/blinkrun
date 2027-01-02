@_spi(Modules) import AudioToolbox
import Foundation

// Nodes that change what goes through them.

open class AVAudioUnit: AVAudioNode, @unchecked Sendable {
    override init() { super.init() }
    open var name: String { "" }
    open var manufacturerName: String { "Apple" }
    open var version: Int { 0 }
    open var audioComponentDescription: AudioComponentDescription { AudioComponentDescription(componentType: kAudioUnitType_Effect, componentSubType: 0, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0) }
    open func loadPreset(at u: URL) throws { unready("the settings of an effect out of a file") as Void }
    open class func instantiate(with d: AudioComponentDescription, options: UInt32 = 0, completionHandler f: @escaping (AVAudioUnit?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, NSError(domain: NSOSStatusErrorDomain, code: -3000)) } }
}
open class AVAudioUnitEffect: AVAudioUnit, @unchecked Sendable {
    open var bypass = false
    final override func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave {
        let w = super.make(bus, n, listens)
        guard listens, !bypass else { return w }
        let f = outputFormat(forBus: 0)
        return work(w.channels(Int(f.channelCount)), f.sampleRate).map { Wave($0) } ?? w
    }
    /// What it makes of these samples, or nothing where it leaves them as they are
    func work(_ w: [[Float]], _ rate: Double) -> [[Float]]? { nil }
}

// MARK: Louder and softer by how high it is

@_foreign public enum AVAudioUnitEQFilterType: Int, Sendable { case parametric, lowPass, highPass, resonantLowPass, resonantHighPass, bandPass, bandStop, lowShelf, highShelf, resonantLowShelf, resonantHighShelf }
open class AVAudioUnitEQFilterParameters: NSObject, @unchecked Sendable {
    open var filterType = AVAudioUnitEQFilterType.parametric, frequency: Float = 1000, bandwidth: Float = 0.5, gain: Float = 0, bypass = true
    private var past: [[Double]] = []
    /// The usual filters of second order, as Robert Bristow-Johnson wrote them down
    private func law(_ rate: Double) -> [Double] {
        let w = 2 * Double.pi * min(0.499, Double(frequency) / rate), s = sin(w), c = cos(w), a = pow(10, Double(gain) / 40)
        let wide = s * sinh(log(2) / 2 * Double(bandwidth) * w / max(1e-9, s)), flat = s / 2 * sqrt(2), sharp = s / 2 * pow(10, -Double(gain) / 20), shelf = 2 * sqrt(a) * flat
        let (b0, b1, b2, a0, a1, a2): (Double, Double, Double, Double, Double, Double) = switch filterType {
        case .parametric: (1 + wide * a, -2 * c, 1 - wide * a, 1 + wide / a, -2 * c, 1 - wide / a)
        case .lowPass: ((1 - c) / 2, 1 - c, (1 - c) / 2, 1 + flat, -2 * c, 1 - flat)
        case .highPass: ((1 + c) / 2, -1 - c, (1 + c) / 2, 1 + flat, -2 * c, 1 - flat)
        case .resonantLowPass: ((1 - c) / 2, 1 - c, (1 - c) / 2, 1 + sharp, -2 * c, 1 - sharp)
        case .resonantHighPass: ((1 + c) / 2, -1 - c, (1 + c) / 2, 1 + sharp, -2 * c, 1 - sharp)
        case .bandPass: (wide, 0, -wide, 1 + wide, -2 * c, 1 - wide)
        case .bandStop: (1, -2 * c, 1, 1 + wide, -2 * c, 1 - wide)
        case .lowShelf, .resonantLowShelf: (a * (a + 1 - (a - 1) * c + shelf), 2 * a * (a - 1 - (a + 1) * c), a * (a + 1 - (a - 1) * c - shelf), a + 1 + (a - 1) * c + shelf, -2 * (a - 1 + (a + 1) * c), a + 1 + (a - 1) * c - shelf)
        case .highShelf, .resonantHighShelf: (a * (a + 1 + (a - 1) * c + shelf), -2 * a * (a - 1 + (a + 1) * c), a * (a + 1 + (a - 1) * c - shelf), a + 1 - (a - 1) * c + shelf, 2 * (a - 1 - (a + 1) * c), a + 1 - (a - 1) * c - shelf)
        }
        return [b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0]
    }
    func work(_ w: inout [[Float]], _ rate: Double) {
        let k = law(rate)
        if past.count != w.count { past = Array(repeating: [0, 0], count: w.count) }
        for c in 0..<w.count {
            var (x, y) = (past[c][0], past[c][1])
            for i in 0..<w[c].count { let v = Double(w[c][i]), o = k[0] * v + x; x = k[1] * v - k[3] * o + y; y = k[2] * v - k[4] * o; w[c][i] = Float(o) }
            past[c] = [x, y]
        }
    }
}
open class AVAudioUnitEQ: AVAudioUnitEffect, @unchecked Sendable {
    public let bands: [AVAudioUnitEQFilterParameters]
    open var globalGain: Float = 0
    public init(numberOfBands n: Int) { bands = (0..<n).map { _ in AVAudioUnitEQFilterParameters() }; super.init() }
    override func work(_ w: [[Float]], _ rate: Double) -> [[Float]]? {
        var w = w
        for b in bands where !b.bypass { b.work(&w, rate) }
        if globalGain != 0 { let g = powf(10, globalGain / 20); for c in 0..<w.count { for i in 0..<w[c].count { w[c][i] *= g } } }
        return w
    }
}

// MARK: Echoes, rooms and noise

open class AVAudioUnitDelay: AVAudioUnitEffect, @unchecked Sendable {
    public override init() { super.init() }
    open var delayTime: TimeInterval = 1, feedback: Float = 50, lowPassCutoff: Float = 15000, wetDryMix: Float = 100
    private var line: [[Float]] = [], at = 0, soft: [Float] = []
    override func work(_ w: [[Float]], _ rate: Double) -> [[Float]]? {
        let n = max(1, Int((max(0, min(2, delayTime)) * rate).rounded())), wet = wetDryMix / 100, back = feedback / 100, k = 1 - expf(-2 * .pi * lowPassCutoff / Float(rate))
        if line.count != w.count || line[0].count != n { (line, at, soft) = (Array(repeating: [Float](repeating: 0, count: n), count: w.count), 0, [Float](repeating: 0, count: w.count)) }
        var out = w
        for c in 0..<w.count {
            var p = at
            for i in 0..<w[c].count {
                let old = line[c][p]
                soft[c] += k * (old - soft[c])
                line[c][p] = w[c][i] + soft[c] * back
                out[c][i] = w[c][i] * (1 - wet) + old * wet
                p = (p + 1) % n
            }
        }
        at = (at + w[0].count) % n
        return out
    }
}
@_foreign public enum AVAudioUnitReverbPreset: Int, Sendable { case smallRoom, mediumRoom, largeRoom, mediumHall, largeHall, plate, mediumChamber, largeChamber, cathedral, largeRoom2, mediumHall2, mediumHall3, largeHall2 }
/// A room as combs and all-passes behind each other make it. It is none of Apple's rooms, only about as large.
open class AVAudioUnitReverb: AVAudioUnitEffect, @unchecked Sendable {
    public override init() { super.init() }
    open var wetDryMix: Float = 0
    private var large: Float = 0.8, lines: [[[Float]]] = [], places: [Int] = [], soft: [[Float]] = []
    open func loadFactoryPreset(_ p: AVAudioUnitReverbPreset) { large = [0.6, 0.7, 0.8, 0.84, 0.9, 0.85, 0.75, 0.82, 0.95, 0.8, 0.84, 0.86, 0.92][p.rawValue] }
    override func work(_ w: [[Float]], _ rate: Double) -> [[Float]]? {
        let wet = wetDryMix / 100
        guard wet > 0 else { return nil }
        _noted("a room that is heard by AVAudioUnitReverb is one of our own, not Apple's")
        let combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617], passes = [556, 441, 341, 225], all = (combs + passes).map { Int(Double($0) * rate / 44100) }
        if lines.count != w.count { (lines, places, soft) = (w.indices.map { c in all.map { [Float](repeating: 0, count: $0 + c * 23) } }, Array(repeating: 0, count: all.count * w.count), Array(repeating: [Float](repeating: 0, count: 8), count: w.count)) }
        var out = w
        for c in 0..<w.count {
            for i in 0..<w[c].count {
                let x = w[c][i] * 0.03
                var sum: Float = 0
                for k in 0..<all.count {
                    let p = places[c * all.count + k], old = lines[c][k][p]
                    if k < 8 { soft[c][k] = old * 0.8 + soft[c][k] * 0.2; lines[c][k][p] = x + soft[c][k] * large; sum += old }
                    else { lines[c][k][p] = sum + old * 0.5; sum = old - sum }
                    places[c * all.count + k] = (p + 1) % lines[c][k].count
                }
                out[c][i] = w[c][i] * (1 - wet) + sum * wet
            }
        }
        return out
    }
}
@_foreign public enum AVAudioUnitDistortionPreset: Int, Sendable { case drumsBitBrush, drumsBufferBeats, drumsLoFi, multiBrokenSpeaker, multiCellphoneConcert, multiDecimated1, multiDecimated2, multiDecimated3, multiDecimated4, multiDistortedFunk, multiDistortedCubed, multiDistortedSquared, multiEcho1, multiEcho2, multiEchoTight1, multiEchoTight2, multiEverythingIsBroken, speechAlienChatter, speechCosmicInterference, speechGoldenPi, speechRadioTower, speechWaves }
open class AVAudioUnitDistortion: AVAudioUnitEffect, @unchecked Sendable {
    public override init() { super.init() }
    open var preGain: Float = -6, wetDryMix: Float = 50
    open func loadFactoryPreset(_ p: AVAudioUnitDistortionPreset) {}
    override func work(_ w: [[Float]], _ rate: Double) -> [[Float]]? {
        let wet = wetDryMix / 100, g = powf(10, preGain / 20) * 4
        guard wet > 0 else { return nil }
        _noted("what AVAudioUnitDistortion makes of a sound is one distortion of our own for all of Apple's")
        return w.map { $0.map { $0 * (1 - wet) + tanhf($0 * g) * wet } }
    }
}

// MARK: Faster and higher

open class AVAudioUnitTimeEffect: AVAudioUnit, @unchecked Sendable { open var bypass = false }
/// As a tape that runs faster: what is shorter is higher too.
open class AVAudioUnitVarispeed: AVAudioUnitTimeEffect, @unchecked Sendable {
    public override init() { super.init() }
    open var rate: Float = 1 { didSet { rate = max(0.25, min(4, rate)); if rate != oldValue { change { pace = nil } } } }
    private var pace: Pace?
    override func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave {
        guard rate != 1, !bypass, let w = into[0] else { return super.make(bus, n, listens) }
        let count = Int(w.format.channelCount), p = pace ?? Pace(Double(rate), count)
        pace = p
        guard listens else { _ = w.pull(p.skip(n), false); return Wave(silent: n) }
        let need = p.need(n)
        if need > 0 { p.add(w.pull(need, true).channels(count)) }
        return Wave(p.take(n))
    }
    override func ends() -> Double? { super.ends().map { bypass ? $0 : $0 / Double(rate) } }
}
/// As long and as high as is asked, each by itself: pieces of the sound are laid over each other closer or farther, where they fit best, and then run faster or slower.
open class AVAudioUnitTimePitch: AVAudioUnitTimeEffect, @unchecked Sendable {
    public override init() { super.init() }
    open var rate: Float = 1 { didSet { rate = max(1 / 32, min(32, rate)) } }
    open var pitch: Float = 0 { didSet { pitch = max(-2400, min(2400, pitch)); if pitch != oldValue { change { pace = nil } } } }
    open var overlap: Float = 8
    private var pace: Pace?, kept: [[Float]] = [], place = 0.0, tail: [[Float]] = [], ready: [[Float]] = []
    private static let hop = 512, seek = 256
    private var high: Double { pow(2, Double(pitch) / 1200) }
    override func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave {
        guard rate != 1 || pitch != 0, !bypass, let w = into[0] else { return super.make(bus, n, listens) }
        let count = Int(w.format.channelCount), p = pace ?? Pace(high, count)
        pace = p
        guard listens else {
            place += Double(p.skip(n)) * Double(rate) / high
            let gone = Int(place)
            place -= Double(gone)
            _ = w.pull(gone, false)
            return Wave(silent: n)
        }
        let need = p.need(n)
        if need > 0 { p.add(stretch(need, w, count)) }
        return Wave(p.take(n))
    }
    private func stretch(_ n: Int, _ w: Wire, _ count: Int) -> [[Float]] {
        let (hop, seek) = (Self.hop, Self.seek), step = Double(hop) * Double(rate) / high
        if kept.count != count { kept = Array(repeating: [Float](repeating: 0, count: seek), count: count); ready = Array(repeating: [], count: count); tail = []; place = Double(seek) }
        while ready[0].count < n {
            let at = Int(place), need = at + seek + 2 * hop - kept[0].count
            if need > 0 { let more = w.pull(need, true).channels(count); for c in 0..<count { kept[c] += more[c] } }
            var best = 0
            if !tail.isEmpty {
                // Where the next piece goes on most like the last one would have
                var most = -Float.infinity
                for s in stride(from: -seek, to: seek, by: 4) {
                    var (sum, all): (Float, Float) = (0, 1e-9)
                    for i in stride(from: 0, to: hop, by: 4) { let x = kept[0][at + s + i]; sum += x * tail[0][i]; all += x * x }
                    let like = sum / sqrtf(all)
                    if like > most + 1e-6 { (most, best) = (like, s) }
                }
            }
            for c in 0..<count {
                let piece = kept[c][(at + best)..<(at + best + 2 * hop)], from = at + best
                if tail.isEmpty { ready[c] += piece[from..<from + hop] }
                else { for i in 0..<hop { let t = Float(i) / Float(hop); ready[c].append(tail[c][i] * (1 - t) + piece[from + i] * t) } }
            }
            tail = (0..<count).map { Array(kept[$0][(at + best + hop)..<(at + best + 2 * hop)]) }
            place += step
            let gone = max(0, Int(place) - seek)
            if gone > 0 { for c in 0..<count { kept[c].removeFirst(min(gone, kept[c].count)) }; place -= Double(gone) }
        }
        let out = ready.map { Array($0[0..<n]) }
        for c in 0..<count { ready[c].removeFirst(n) }
        return out
    }
    override func ends() -> Double? { super.ends().map { bypass ? $0 : $0 / Double(rate) } }
}

// MARK: Instruments

open class AVAudioUnitGenerator: AVAudioUnit, @unchecked Sendable { open var bypass = false }
open class AVAudioUnitMIDIInstrument: AVAudioUnit, AVAudioMixing, @unchecked Sendable {
    public override init() { super.init() }
    public init(audioComponentDescription: AudioComponentDescription) { super.init() }
    open var volume: Float = 1, pan: Float = 0, rate: Float = 1, reverbBlend: Float = 0, obstruction: Float = 0, occlusion: Float = 0
    open var renderingAlgorithm = AVAudio3DMixingRenderingAlgorithm.equalPowerPanning, sourceMode = AVAudio3DMixingSourceMode.spatializeIfMono, position = AVAudio3DPoint()
    open func destination(forMixer m: AVAudioNode, bus: AVAudioNodeBus) -> AVAudioMixingDestination? { m.into[bus]?.from === self ? AVAudioMixingDestination(AVAudioConnectionPoint(node: m, bus: bus), self) : nil }
    open override var numberOfInputs: Int { 0 }
    private var isPlayed = false
    override func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave { if listens, isPlayed { _noted("an instrument is silent: nothing here makes its notes") }; return Wave(silent: n) }
    open func startNote(_ n: UInt8, withVelocity: UInt8, onChannel: UInt8) { isPlayed = true }
    open func stopNote(_ n: UInt8, onChannel: UInt8) {}
    open func sendController(_ c: UInt8, withValue: UInt8, onChannel: UInt8) {}
    open func sendPitchBend(_ b: UInt16, onChannel: UInt8) {}
    open func sendPressure(_ p: UInt8, onChannel: UInt8) {}
    open func sendPressure(forKey: UInt8, withValue: UInt8, onChannel: UInt8) {}
    open func sendProgramChange(_ p: UInt8, onChannel: UInt8) {}
    open func sendProgramChange(_ p: UInt8, bankMSB: UInt8, bankLSB: UInt8, onChannel: UInt8) {}
    open func sendMIDIEvent(_ a: UInt8, data1: UInt8) {}
    open func sendMIDIEvent(_ a: UInt8, data1: UInt8, data2: UInt8) { if a & 0xF0 == 0x90, data2 > 0 { isPlayed = true } }
    open func sendMIDISysExEvent(_ d: Data) {}
}
open class AVAudioUnitSampler: AVAudioUnitMIDIInstrument, @unchecked Sendable {
    open var stereoPan: Float = 0, overallGain: Float = 0, masterGain: Float = 0, globalTuning: Float = 0
    private func there(_ u: URL) throws { guard FileManager.default.fileExists(atPath: u.path) else { throw NSError(domain: NSOSStatusErrorDomain, code: -43) } }
    open func loadSoundBankInstrument(at u: URL, program: UInt8, bankMSB: UInt8, bankLSB: UInt8) throws { try there(u) }
    open func loadInstrument(at u: URL) throws { try there(u) }
    open func loadAudioFiles(at all: [URL]) throws { for u in all { try there(u) } }
}
public let kAUSampler_DefaultPercussionBankMSB: UInt8 = 0x78, kAUSampler_DefaultMelodicBankMSB: UInt8 = 0x79, kAUSampler_DefaultBankLSB: UInt8 = 0
