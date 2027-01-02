@_spi(Modules) import AudioToolbox
import Foundation

// The engine of sound. Nobody hears it, so it goes by the clock: players come to the end of what they were given when Apple's would, and
// samples are only reckoned where somebody asks for them, by a tap, in a sink or when they are made by hand. What it makes is what each
// node asks of those before it.

/// What goes from node to node in one go: the samples of each channel, or only how many there are where nobody listens
struct Wave {
    var all: [[Float]], frames: Int
    init(_ all: [[Float]]) { (self.all, frames) = (all, all.first?.count ?? 0) }
    init(silent n: Int) { (all, frames) = ([], n) }
    var isSilent: Bool { all.isEmpty }
    func channels(_ n: Int) -> [[Float]] { isSilent ? Array(repeating: [Float](repeating: 0, count: frames), count: n) : fitted(all, n) }
}

/// From which node, and out of which of its buses, one of the next is given what it gets
final class Wire {
    unowned let from: AVAudioNode
    let bus: Int, format: AVAudioFormat, pace: Pace?
    init(_ n: AVAudioNode, _ b: Int, _ f: AVAudioFormat, to rate: Double) { (from, bus, format) = (n, b, f); pace = f.sampleRate == rate ? nil : Pace(f.sampleRate / rate, Int(f.channelCount)) }
    func pull(_ n: Int, _ listens: Bool) -> Wave {
        guard let pace else { return from.out(bus, n, listens) }
        guard listens else { _ = from.out(bus, pace.skip(n), false); return Wave(silent: n) }
        let need = pace.need(n)
        if need > 0 { pace.add(from.out(bus, need, true).channels(Int(format.channelCount))) }
        return Wave(pace.take(n))
    }
}

open class AVAudioNode: NSObject, @unchecked Sendable {
    public internal(set) weak var engine: AVAudioEngine?
    var into: [Int: Wire] = [:], outs: [Int: AVAudioFormat] = [:], ins: [Int: AVAudioFormat] = [:]
    override init() { super.init() }
    static let usual = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
    /// What it has before anybody connects it
    var own: AVAudioFormat { Self.usual }
    open var numberOfInputs: Int { 1 }
    open var numberOfOutputs: Int { 1 }
    open func outputFormat(forBus b: AVAudioNodeBus) -> AVAudioFormat { outs[b] ?? own }
    open func inputFormat(forBus b: AVAudioNodeBus) -> AVAudioFormat { ins[b] ?? own }
    open func name(forInputBus: AVAudioNodeBus) -> String? { nil }
    open func name(forOutputBus: AVAudioNodeBus) -> String? { nil }
    open var latency: TimeInterval { 0 }
    open var outputPresentationLatency: TimeInterval { 0 }
    open func reset() {}
    /// When the last of its samples were made, by its own count of them
    open var lastRenderTime: AVAudioTime? {
        guard let e = engine, e.isRunning else { return nil }
        let rate = outputFormat(forBus: 0).sampleRate, (at, host) = e.now()
        return e.isInManualRenderingMode ? AVAudioTime(sampleTime: AVAudioFramePosition(at * rate), atRate: rate) : AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: host), sampleTime: AVAudioFramePosition(at * rate), atRate: rate)
    }

    // MARK: Making

    /// What it makes of what comes in. `listens` is false where nobody takes the samples.
    func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave { into[0].map { $0.pull(n, listens) } ?? Wave(silent: n) }
    private var last: [Int: (turn: Int, wave: Wave)] = [:]
    /// The same for all who ask in one turn, and for who taps it.
    final func out(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave {
        let turn = engine?.turn ?? 0
        if let l = last[bus], l.turn == turn, l.wave.frames == n { return l.wave }
        let tap = taps[bus], w = make(bus, n, listens || tap != nil)
        last[bus] = (turn, w)
        tap?.add(w)
        return w
    }
    /// How long until something in front of it comes to its end, if anything does
    func ends() -> Double? { into.values.compactMap { $0.from.ends() }.min() }
    final func isMade(_ turn: Int) -> Bool { last.values.contains { $0.turn == turn } }
    /// Whether somebody waits for each piece that it makes
    var asksOften: Bool { false }

    // MARK: Taps

    final class Tap {
        let size: Int, format: AVAudioFormat, give: (AVAudioPCMBuffer, AVAudioTime) -> Void, pace: Pace?
        private unowned let node: AVAudioNode
        private var kept: [[Float]] = [], at = 0, made: Int
        init(_ n: AVAudioNode, _ b: Int, _ asked: Int, _ f: AVAudioFormat?, _ g: @escaping (AVAudioPCMBuffer, AVAudioTime) -> Void) {
            let own = n.outputFormat(forBus: b)
            (node, format, give) = (n, f ?? own, g)
            pace = format.sampleRate == own.sampleRate ? nil : Pace(own.sampleRate / format.sampleRate, Int(own.channelCount))
            // From a tenth of a second to four, whatever was asked for.
            size = max(Int(format.sampleRate / 10), min(Int(format.sampleRate * 0.4), asked))
            made = Int((n.engine?.now().0 ?? 0) * format.sampleRate)
        }
        func add(_ w: Wave) {
            var all = w.channels(Int(node.outputFormat(forBus: 0).channelCount))
            if let pace { pace.add(all); all = pace.take(Int((Double(w.frames) / pace.step).rounded(.up))) }
            all = fitted(all, Int(format.channelCount))
            kept = kept.isEmpty ? all : zip(kept, all).map { $0 + $1 }
            while let c = kept.first?.count, c - at >= size {
                let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(size))!
                b.frameLength = AVAudioFrameCount(size)
                for i in 0..<kept.count { b.put(Array(kept[i][at..<at + size]), i, 0) }
                let e = node.engine, t = e?.isInManualRenderingMode == true ? AVAudioTime(sampleTime: AVAudioFramePosition(made), atRate: format.sampleRate) : AVAudioTime(hostTime: mach_absolute_time(), sampleTime: AVAudioFramePosition(made), atRate: format.sampleRate)
                let give = give
                e?.say { give(b, t) }
                (at, made) = (at + size, made + size)
            }
            if at > 0 { for i in 0..<kept.count { kept[i].removeFirst(at) }; at = 0 }
        }
    }
    var taps: [Int: Tap] = [:]
    open func installTap(onBus b: AVAudioNodeBus, bufferSize n: AVAudioFrameCount, format f: AVAudioFormat?, block: @escaping (AVAudioPCMBuffer, AVAudioTime) -> Void) {
        guard taps[b] == nil else { _raise(sounds, "required condition is false: nullptr == Tap()") }
        if let f, f.sampleRate != outputFormat(forBus: b).sampleRate { _raise(sounds, self is AVAudioInputNode ? "required condition is false: format.sampleRate == inputHWFormat.sampleRate" : "Failed to create tap due to format mismatch, \(f)") }
        change { taps[b] = Tap(self, b, Int(n), f, block) }
    }
    open func removeTap(onBus b: AVAudioNodeBus) { change { taps[b] = nil } }
    /// Something about it changes: what went before is made first, and how long there is to sleep is told anew.
    final func change(_ f: () -> Void) { if let engine { engine.change(f) } else { f() } }
}

// MARK: Mixing

public protocol AVAudioStereoMixing: NSObjectProtocol { var pan: Float { get set } }
@_foreign public enum AVAudio3DMixingRenderingAlgorithm: Int, Sendable { case equalPowerPanning, sphericalHead, HRTF, soundField, stereoPassThrough = 5, HRTFHQ, auto }
@_foreign public enum AVAudio3DMixingSourceMode: Int, Sendable { case spatializeIfMono, bypass, pointSource, ambienceBed }
@_foreign public struct AVAudio3DPoint: Sendable, Equatable { public var x: Float = 0, y: Float = 0, z: Float = 0; public init() {}; public init(x: Float, y: Float, z: Float) { (self.x, self.y, self.z) = (x, y, z) } }
public typealias AVAudio3DVector = AVAudio3DPoint
@_foreign public struct AVAudio3DVectorOrientation: Sendable, Equatable { public var forward = AVAudio3DPoint(x: 0, y: 0, z: -1), up = AVAudio3DPoint(x: 0, y: 1, z: 0); public init() {}; public init(forward: AVAudio3DVector, up: AVAudio3DVector) { (self.forward, self.up) = (forward, up) } }
@_foreign public struct AVAudio3DAngularOrientation: Sendable, Equatable { public var yaw: Float = 0, pitch: Float = 0, roll: Float = 0; public init() {}; public init(yaw: Float, pitch: Float, roll: Float) { (self.yaw, self.pitch, self.roll) = (yaw, pitch, roll) } }
public func AVAudioMake3DPoint(_ x: Float, _ y: Float, _ z: Float) -> AVAudio3DPoint { AVAudio3DPoint(x: x, y: y, z: z) }
public func AVAudioMake3DVector(_ x: Float, _ y: Float, _ z: Float) -> AVAudio3DVector { AVAudio3DVector(x: x, y: y, z: z) }
public protocol AVAudio3DMixing: NSObjectProtocol {
    var renderingAlgorithm: AVAudio3DMixingRenderingAlgorithm { get set }
    var sourceMode: AVAudio3DMixingSourceMode { get set }
    var rate: Float { get set }
    var reverbBlend: Float { get set }
    var obstruction: Float { get set }
    var occlusion: Float { get set }
    var position: AVAudio3DPoint { get set }
}
public protocol AVAudioMixing: AVAudioStereoMixing, AVAudio3DMixing { var volume: Float { get set }; func destination(forMixer m: AVAudioNode, bus: AVAudioNodeBus) -> AVAudioMixingDestination? }
/// How a node is mixed by one of the mixers that it goes to
open class AVAudioMixingDestination: NSObject, @unchecked Sendable {
    public let connectionPoint: AVAudioConnectionPoint
    private var of: any AVAudioMixing
    init(_ p: AVAudioConnectionPoint, _ s: any AVAudioMixing) { (connectionPoint, of) = (p, s) }
    open var volume: Float { get { of.volume } set { of.volume = newValue } }
    open var pan: Float { get { of.pan } set { of.pan = newValue } }
    open var rate: Float { get { of.rate } set { of.rate = newValue } }
    open var position: AVAudio3DPoint { get { of.position } set { of.position = newValue } }
}
/// A node that says itself how loud it is where it is mixed
open class _AVAudioMixed: AVAudioNode, AVAudioMixing, @unchecked Sendable {
    open var volume: Float = 1, pan: Float = 0, rate: Float = 1, reverbBlend: Float = 0, obstruction: Float = 0, occlusion: Float = 0
    open var renderingAlgorithm = AVAudio3DMixingRenderingAlgorithm.equalPowerPanning, sourceMode = AVAudio3DMixingSourceMode.spatializeIfMono, position = AVAudio3DPoint()
    open func destination(forMixer m: AVAudioNode, bus: AVAudioNodeBus) -> AVAudioMixingDestination? { m.into[bus]?.from === self ? AVAudioMixingDestination(AVAudioConnectionPoint(node: m, bus: bus), self) : nil }
}
open class AVAudioConnectionPoint: NSObject, @unchecked Sendable { public private(set) weak var node: AVAudioNode?; public let bus: AVAudioNodeBus; public init(node: AVAudioNode, bus: AVAudioNodeBus) { (self.node, self.bus) = (node, bus) } }

open class AVAudioMixerNode: _AVAudioMixed, @unchecked Sendable {
    public override init() { super.init() }
    open var outputVolume: Float = 1
    open var nextAvailableInputBus: AVAudioNodeBus { (0...).first { into[$0] == nil }! }
    open override var numberOfInputs: Int { max(8, (into.keys.max() ?? 0) + 1) }
    override func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave {
        let count = Int(outputFormat(forBus: 0).channelCount)
        var sum: [[Float]] = []
        for (_, w) in into.sorted(by: { $0.key < $1.key }) {
            let got = w.pull(n, listens)
            guard listens, !got.isSilent else { continue }
            let m = loud(w.from, got.channels(Int(w.format.channelCount)), count)
            if sum.isEmpty { sum = m } else { for c in 0..<count { for i in 0..<n { sum[c][i] += m[c][i] } } }
        }
        if sum.isEmpty { return Wave(silent: n) }
        if outputVolume != 1 { let v = outputVolume; for c in 0..<count { for i in 0..<n { sum[c][i] *= v } } }
        return Wave(sum)
    }
    /// One that is mixed, as loud as it says, and to the side that it says
    func loud(_ node: AVAudioNode, _ w: [[Float]], _ count: Int) -> [[Float]] {
        var out = fitted(w, count)
        guard let s = node as? any AVAudioMixing, s.volume != 1 || s.pan != 0 && count == 2 else { return out }
        let p = max(-1, min(1, s.pan)), each = count == 2 ? [s.volume * min(1, 1 - p), s.volume * min(1, 1 + p)] : Array(repeating: s.volume, count: count)
        for c in 0..<count where each[c] != 1 { let v = each[c]; for i in 0..<out[c].count { out[c][i] *= v } }
        return out
    }
}
@_foreign public enum AVAudioEnvironmentDistanceAttenuationModel: Int, Sendable { case exponential = 1, inverse, linear }
open class AVAudioEnvironmentDistanceAttenuationParameters: NSObject, @unchecked Sendable {
    open var distanceAttenuationModel = AVAudioEnvironmentDistanceAttenuationModel.inverse, referenceDistance: Float = 1, maximumDistance: Float = 100_000, rolloffFactor: Float = 1
    func loud(_ d: Float) -> Float {
        let d = max(referenceDistance, min(maximumDistance, d))
        return switch distanceAttenuationModel {
        case .exponential: powf(d / referenceDistance, -rolloffFactor)
        case .inverse: referenceDistance / (referenceDistance + rolloffFactor * (d - referenceDistance))
        case .linear: max(0, 1 - rolloffFactor * (d - referenceDistance) / (maximumDistance - referenceDistance))
        }
    }
}
open class AVAudioEnvironmentReverbParameters: NSObject, @unchecked Sendable { open var enable = false, level: Float = 0; public let filterParameters = AVAudioUnitEQFilterParameters(); open func loadFactoryReverbPreset(_ p: AVAudioUnitReverbPreset) {} }
@_foreign public enum AVAudioEnvironmentOutputType: Int, Sendable { case auto, headphones, builtInSpeakers, externalSpeakers }
/// Sounds around somebody who listens: as loud as they are near, and to the side where they are.
open class AVAudioEnvironmentNode: AVAudioMixerNode, @unchecked Sendable {
    open var listenerPosition = AVAudio3DPoint(), listenerVectorOrientation = AVAudio3DVectorOrientation(), outputType = AVAudioEnvironmentOutputType.auto
    open var listenerAngularOrientation = AVAudio3DAngularOrientation() { didSet {
        let (y, p) = (listenerAngularOrientation.yaw * .pi / 180, listenerAngularOrientation.pitch * .pi / 180)
        listenerVectorOrientation = AVAudio3DVectorOrientation(forward: AVAudio3DPoint(x: sinf(y) * cosf(p), y: sinf(p), z: -cosf(y) * cosf(p)), up: AVAudio3DPoint(x: -sinf(y) * sinf(p), y: cosf(p), z: cosf(y) * sinf(p)))
    } }
    public let distanceAttenuationParameters = AVAudioEnvironmentDistanceAttenuationParameters(), reverbParameters = AVAudioEnvironmentReverbParameters()
    open var applicableRenderingAlgorithms: [NSNumber] { [0, 1, 2, 3, 5, 6, 7] }
    override func loud(_ node: AVAudioNode, _ w: [[Float]], _ count: Int) -> [[Float]] {
        guard let s = node as? any AVAudioMixing, w.count == 1, s.sourceMode != .bypass, count == 2 else { return super.loud(node, w, count) }
        if s.renderingAlgorithm != .equalPowerPanning { _noted("a sound in a room is only louder on the side where it is: nothing here knows how a head hears") }
        let (l, f, u) = (listenerPosition, listenerVectorOrientation.forward, listenerVectorOrientation.up), d = AVAudio3DPoint(x: s.position.x - l.x, y: s.position.y - l.y, z: s.position.z - l.z), far = sqrtf(d.x * d.x + d.y * d.y + d.z * d.z)
        let right = AVAudio3DPoint(x: f.y * u.z - f.z * u.y, y: f.z * u.x - f.x * u.z, z: f.x * u.y - f.y * u.x)
        let side = far < 1e-6 ? 0 : max(-1, min(1, (d.x * right.x + d.y * right.y + d.z * right.z) / far)), turn = (side + 1) * .pi / 4, v = s.volume * distanceAttenuationParameters.loud(far)
        return [w[0].map { $0 * v * cosf(turn) }, w[0].map { $0 * v * sinf(turn) }]
    }
}

// MARK: In and out

open class AVAudioIONode: AVAudioNode, @unchecked Sendable {
    /// What the phone's own speaker and microphone have
    static let speaker = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!, microphone = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1)!
    open private(set) var isVoiceProcessingEnabled = false
    open func setVoiceProcessingEnabled(_ on: Bool) throws { isVoiceProcessingEnabled = on }
    open var presentationLatency: TimeInterval { 0 }
}
@_foreign public enum AVAudioVoiceProcessingSpeechActivityEvent: Int, Sendable { case started, ended }
open class AVAudioInputNode: AVAudioIONode, @unchecked Sendable {
    open var isVoiceProcessingInputMuted = false, isVoiceProcessingAGCEnabled = true, isVoiceProcessingBypassed = false
    open var volume: Float = 1, pan: Float = 0
    override var own: AVAudioFormat { Self.microphone }
    private var given: (AVAudioFormat, (AVAudioFrameCount) -> UnsafePointer<AudioBufferList>?)?
    open func setManualRenderingInputPCMFormat(_ f: AVAudioFormat, inputBlock: @escaping (AVAudioFrameCount) -> UnsafePointer<AudioBufferList>?) -> Bool { given = (f, inputBlock); ins[0] = f; outs[0] = f; return true }
    @discardableResult open func setMutedSpeechActivityEventListener(_ f: ((AVAudioVoiceProcessingSpeechActivityEvent) -> Void)?) -> Bool { true }
    override func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave {
        guard engine?.isInManualRenderingMode == true, let given, let l = given.1(AVAudioFrameCount(n)), let b = AVAudioPCMBuffer(pcmFormat: given.0, bufferListNoCopy: l) else { return Wave(silent: n) }
        let has = min(n, Int(b.frameLength))
        return Wave((0..<Int(given.0.channelCount)).map { b.samples($0, 0, has) + [Float](repeating: 0, count: n - has) })
    }
}
open class AVAudioOutputNode: AVAudioIONode, @unchecked Sendable {
    override var own: AVAudioFormat { engine?.isInManualRenderingMode == true ? engine!.manualRenderingFormat : Self.speaker }
}

/// What an app makes itself, sample by sample
public typealias AVAudioSourceNodeRenderBlock = (UnsafeMutablePointer<ObjCBool>, UnsafePointer<AudioTimeStamp>, AVAudioFrameCount, UnsafeMutablePointer<AudioBufferList>) -> OSStatus
open class AVAudioSourceNode: _AVAudioMixed, @unchecked Sendable {
    private let block: AVAudioSourceNodeRenderBlock, given: AVAudioFormat?
    private var made = 0
    public init(renderBlock b: @escaping AVAudioSourceNodeRenderBlock) { (block, given) = (b, nil); super.init() }
    public init(format f: AVAudioFormat, renderBlock b: @escaping AVAudioSourceNodeRenderBlock) { (block, given) = (b, f); super.init() }
    open override var numberOfInputs: Int { 0 }
    override var own: AVAudioFormat { given ?? Self.usual }
    override var asksOften: Bool { true }
    override func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave {
        let f = given ?? outputFormat(forBus: 0)
        var all: [[Float]] = [], left = n
        // A phone asks for this much at once; by hand it is what was asked for.
        while left > 0 {
            let one = engine?.isInManualRenderingMode == true ? left : min(left, 512), b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: AVAudioFrameCount(one))!
            b.frameLength = AVAudioFrameCount(one)
            var t = AudioTimeStamp(), isSilent = ObjCBool(false)
            (t.mSampleTime, t.mHostTime, t.mFlags) = (Double(made), mach_absolute_time(), .sampleHostTimeValid)
            let status = block(&isSilent, &t, AVAudioFrameCount(one), b.mutableAudioBufferList)
            (made, left) = (made + one, left - one)
            guard listens else { continue }
            let w = status != 0 ? Array(repeating: [Float](repeating: 0, count: one), count: Int(f.channelCount)) : (0..<Int(f.channelCount)).map { b.samples($0, 0, one) }
            all = all.isEmpty ? w : zip(all, w).map { $0 + $1 }
        }
        return listens ? Wave(all) : Wave(silent: n)
    }
}
/// Where an app takes what comes out of a microphone, piece by piece
public typealias AVAudioSinkNodeReceiverBlock = (UnsafePointer<AudioTimeStamp>, AVAudioFrameCount, UnsafePointer<AudioBufferList>) -> OSStatus
open class AVAudioSinkNode: AVAudioNode, @unchecked Sendable {
    private let block: AVAudioSinkNodeReceiverBlock
    private var made = 0
    public init(receiverBlock b: @escaping AVAudioSinkNodeReceiverBlock) { block = b; super.init() }
    open override var numberOfOutputs: Int { 0 }
    override var asksOften: Bool { true }
    func take(_ n: Int) {
        guard let w = into[0] else { return }
        var left = n
        while left > 0 {
            let one = min(left, 512), b = AVAudioPCMBuffer(pcmFormat: w.format, frameCapacity: AVAudioFrameCount(one))!
            b.frameLength = AVAudioFrameCount(one)
            for (c, v) in w.from.out(w.bus, one, true).channels(Int(w.format.channelCount)).enumerated() { b.put(v, c, 0) }
            var t = AudioTimeStamp()
            (t.mSampleTime, t.mHostTime, t.mFlags) = (Double(made), mach_absolute_time(), .sampleHostTimeValid)
            _ = block(&t, AVAudioFrameCount(one), b.audioBufferList)
            (made, left) = (made + one, left - one)
        }
    }
}

// MARK: The engine

@_foreign public enum AVAudioEngineManualRenderingMode: Int, Sendable { case offline, realtime }
@_foreign public enum AVAudioEngineManualRenderingStatus: Int, Sendable { case error = -1, success, insufficientDataFromInputNode, cannotDoInCurrentContext }
@_foreign public struct AVAudioEngineManualRenderingError: RawRepresentable, Equatable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let invalidMode = Self(rawValue: -80800), initialized = Self(rawValue: -80801), notRunning = Self(rawValue: -80802) }
public typealias AVAudioEngineManualRenderingBlock = (AVAudioFrameCount, UnsafeMutablePointer<AudioBufferList>, UnsafeMutablePointer<OSStatus>?) -> AVAudioEngineManualRenderingStatus
open class AVAudioEngine: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    private let lock = NSRecursiveLock(), line = DispatchQueue(label: "AVAudioEngine"), calls = DispatchQueue(label: "AVAudioEngine.calls")
    private var ins: AVAudioInputNode?, outs: AVAudioOutputNode?, mixer: AVAudioMixerNode?
    public private(set) var attachedNodes: Set<AVAudioNode> = []
    private func has<T: AVAudioNode>(_ n: T) -> T { n.engine = self; attachedNodes.insert(n); return n }
    open var inputNode: AVAudioInputNode { if let ins { return ins }; let n = has(AVAudioInputNode()); ins = n; return n }
    open var outputNode: AVAudioOutputNode { if let outs { return outs }; let n = has(AVAudioOutputNode()); outs = n; return n }
    /// It is there, and goes to the speaker, once somebody asks for it.
    open var mainMixerNode: AVAudioMixerNode {
        if let mixer { return mixer }
        let n = has(AVAudioMixerNode()), o = outputNode
        mixer = n
        if o.into[0] == nil { connect(n, to: o, format: o.inputFormat(forBus: 0)) }
        return n
    }
    open var isAutoShutdownEnabled = false

    // MARK: Which goes to which

    open func attach(_ n: AVAudioNode) {
        guard n.engine == nil || n.engine === self else { _raise(sounds, "required condition is false: !nodeimpl->HasEngineImpl()") }
        change { attachedNodes.insert(n); n.engine = self }
    }
    open func detach(_ n: AVAudioNode) { disconnectNodeInput(n); disconnectNodeOutput(n); change { attachedNodes.remove(n); n.engine = nil } }
    open func connect(_ a: AVAudioNode, to b: AVAudioNode, format f: AVAudioFormat?) { connect(a, to: b, fromBus: 0, toBus: (b as? AVAudioMixerNode)?.nextAvailableInputBus ?? 0, format: f) }
    open func connect(_ a: AVAudioNode, to b: AVAudioNode, fromBus: AVAudioNodeBus, toBus: AVAudioNodeBus, format f: AVAudioFormat?) {
        // From one bus it only goes to one, so what was there is cut.
        disconnectNodeOutput(a, bus: fromBus)
        join(a, b, fromBus, toBus, f)
    }
    open func connect(_ a: AVAudioNode, to all: [AVAudioConnectionPoint], fromBus: AVAudioNodeBus, format f: AVAudioFormat?) { disconnectNodeOutput(a, bus: fromBus); for p in all { if let n = p.node { join(a, n, fromBus, p.bus, f) } } }
    private func join(_ a: AVAudioNode, _ b: AVAudioNode, _ from: Int, _ to: Int, _ f: AVAudioFormat?) {
        for n in [a, b] where n.engine !== self { _raise(sounds, "required condition is false: nil != \(n === a ? "node1" : "node2")Impl->GetAttachedEngine") }
        if let f { guard f.look.mFormatID == kAudioFormatLinearPCM else { _raise(sounds, "[[busArray objectAtIndexedSubscript:(NSUInteger)element] setFormat:format error:&nsErr]: returned false, error Error Domain=NSOSStatusErrorDomain Code=-10868") } }
        change {
            let f = f ?? a.outputFormat(forBus: from)
            if !(a is AVAudioInputNode) { a.outs[from] = f }
            b.ins[to] = f
            // What an effect gives is what it gets, until it is connected itself.
            if !(b is AVAudioMixerNode), !(b is AVAudioIONode), b.outs[0] == nil { b.outs[0] = f }
            b.into[to] = Wire(a, from, a.outputFormat(forBus: from), to: b is AVAudioMixerNode ? b.outputFormat(forBus: 0).sampleRate : b is AVAudioOutputNode ? b.own.sampleRate : f.sampleRate)
            // One that mixes takes each at the rate at which it gives.
            if b is AVAudioMixerNode { paces(b) }
            if a is AVAudioMixerNode { paces(a) }
        }
    }
    private func paces(_ m: AVAudioNode) { let r = m.outputFormat(forBus: 0).sampleRate; for (k, w) in m.into where (w.pace == nil ? w.format.sampleRate : w.format.sampleRate / w.pace!.step) != r { m.into[k] = Wire(w.from, w.bus, w.format, to: r) } }
    open func disconnectNodeInput(_ n: AVAudioNode) { change { n.into = [:] } }
    open func disconnectNodeInput(_ n: AVAudioNode, bus: AVAudioNodeBus) { change { n.into[bus] = nil } }
    open func disconnectNodeOutput(_ n: AVAudioNode) { change { for o in attachedNodes { o.into = o.into.filter { $0.value.from !== n } } } }
    open func disconnectNodeOutput(_ n: AVAudioNode, bus: AVAudioNodeBus) { change { for o in attachedNodes { o.into = o.into.filter { $0.value.from !== n || $0.value.bus != bus } } } }
    open func inputConnectionPoint(for n: AVAudioNode, inputBus b: AVAudioNodeBus) -> AVAudioConnectionPoint? { n.into[b].map { AVAudioConnectionPoint(node: $0.from, bus: $0.bus) } }
    open func outputConnectionPoints(for n: AVAudioNode, outputBus b: AVAudioNodeBus) -> [AVAudioConnectionPoint] { attachedNodes.flatMap { o in o.into.filter { $0.value.from === n && $0.value.bus == b }.map { AVAudioConnectionPoint(node: o, bus: $0.key) } } }

    // MARK: The clock

    /// Counted up with each piece that is made, so that a node that goes to two makes it once
    private(set) var turn = 0
    private var made = 0.0, since: Double?, sleep = 0
    public var isRunning: Bool { lock.withLock { goes } }
    private var goes = false
    private static var clock: Double { ProcessInfo.processInfo.systemUptime }
    /// How many seconds of sound there were, and when that was
    func now() -> (Double, Double) { lock.withLock { let c = Self.clock; return (isInManualRenderingMode ? made : since.map { made + c - $0 } ?? made, c) } }
    func change(_ f: () -> Void) { lock.withLock { go(); f(); wait() } }
    func say(_ f: @escaping () -> Void) { calls.async(execute: f) }
    /// An end that is heard, a little after it is made
    func say(after s: Double, _ f: @escaping () -> Void) { calls.asyncAfter(deadline: .now() + s, execute: f) }
    /// Everything up to now
    private func go() {
        guard goes, !isInManualRenderingMode, let s = since else { return }
        let c = Self.clock, n = Int((c - s) * 48000)
        guard n > 0 else { return }
        (made, since) = (made + Double(n) / 48000, s + Double(n) / 48000)
        turns(n)
    }
    private func turns(_ n: Int) {
        turn += 1
        if let outs { _ = outs.out(0, n, false) }
        for s in attachedNodes { (s as? AVAudioSinkNode)?.take(n) }
        // A microphone that somebody taps goes nowhere else, and nobody else asks it.
        for a in attachedNodes where !a.taps.isEmpty && !a.isMade(turn) { _ = a.out(0, Int(Double(n) * a.outputFormat(forBus: 0).sampleRate / 48000), true) }
    }
    /// Until the next that comes to its end, or for a tenth of a second where somebody waits for pieces
    private func wait() {
        sleep += 1
        guard goes, !isInManualRenderingMode else { return }
        let often = attachedNodes.contains { !$0.taps.isEmpty || $0.asksOften }
        guard let s = [often ? 0.1 : nil, outs?.ends()].compactMap({ $0 }).min() else { return }
        let mine = sleep
        line.asyncAfter(deadline: .now() + max(0.002, s + 0.0005)) { [weak self] in
            guard let self else { return }
            lock.withLock { if self.sleep == mine { self.go(); self.wait() } }
        }
    }
    open func prepare() {}
    open func start() throws {
        guard ins != nil || outs != nil else { _raise(sounds, "required condition is false: inputNode != nullptr || outputNode != nullptr") }
        lock.withLock {
            guard !goes else { return }
            if !isInManualRenderingMode {
                _noted("sound isn't heard: an engine goes by the clock")
                if ins != nil {
                    _noted("there is no microphone: what it hears is silence")
                    if AVAudioApplication.shared.recordPermission == .undetermined { AVAudioApplication.requestRecordPermission { _ in } }
                }
            }
            (goes, since) = (true, Self.clock)
            wait()
        }
    }
    open func pause() { lock.withLock { go(); goes = false; since = nil; sleep += 1 } }
    open func stop() {
        lock.withLock {
            go()
            (goes, since, made) = (false, nil, 0)
            sleep += 1
            for n in attachedNodes { (n as? AVAudioPlayerNode)?.halt() }
        }
    }
    open func reset() { change { for n in attachedNodes { n.reset() } } }

    // MARK: By hand

    public private(set) var isInManualRenderingMode = false, manualRenderingMode = AVAudioEngineManualRenderingMode.offline, manualRenderingFormat = AVAudioNode.usual, manualRenderingMaximumFrameCount: AVAudioFrameCount = 0
    private var count = 0
    open var manualRenderingSampleTime: AVAudioFramePosition { AVAudioFramePosition(count) }
    open func enableManualRenderingMode(_ m: AVAudioEngineManualRenderingMode, format f: AVAudioFormat, maximumFrameCount n: AVAudioFrameCount) throws {
        guard !isRunning else { throw Self.wrong(.initialized) }
        (isInManualRenderingMode, manualRenderingMode, manualRenderingFormat, manualRenderingMaximumFrameCount, count, made) = (true, m, f, n, 0, 0)
        speaks()
    }
    open func disableManualRenderingMode() { stop(); (isInManualRenderingMode, count, made) = (false, 0, 0); speaks() }
    /// The one that all comes together in goes out as the speaker has it, or as it is made by hand.
    private func speaks() { if let m = mixer, let o = outs, o.into[0]?.from === m { (m.outs[0], o.ins[0]) = (nil, nil); join(m, o, 0, 0, o.own) } }
    private static func wrong(_ e: AVAudioEngineManualRenderingError) -> NSError { NSError(domain: "com.apple.coreaudio.avfaudio", code: e.rawValue) }
    open func renderOffline(_ n: AVAudioFrameCount, to b: AVAudioPCMBuffer) throws -> AVAudioEngineManualRenderingStatus {
        guard isInManualRenderingMode, manualRenderingMode == .offline else { throw Self.wrong(.invalidMode) }
        guard isRunning else { throw Self.wrong(.notRunning) }
        guard n <= manualRenderingMaximumFrameCount, n <= b.frameCapacity else { throw AVAudioFile.wrong(-50, "renderOffline") }
        b.frameLength = n
        for (c, v) in hand(Int(n)).enumerated() { b.put(v, c, 0) }
        return .success
    }
    private func hand(_ n: Int) -> [[Float]] {
        lock.withLock {
            turn += 1
            let w = outputNode.out(0, n, true).channels(Int(manualRenderingFormat.channelCount))
            for s in attachedNodes { (s as? AVAudioSinkNode)?.take(n) }
            count += n
            made = Double(count) / manualRenderingFormat.sampleRate
            return w
        }
    }
    open var manualRenderingBlock: AVAudioEngineManualRenderingBlock {
        { [weak self] n, list, status in
            guard let self, isRunning, let b = AVAudioPCMBuffer(pcmFormat: manualRenderingFormat, bufferListNoCopy: list) else { status?.pointee = OSStatus(AVAudioEngineManualRenderingError.notRunning.rawValue); return .error }
            for (c, v) in hand(Int(n)).enumerated() { b.put(v, c, 0) }
            return .success
        }
    }
}
extension NSNotification.Name { public static let AVAudioEngineConfigurationChange = NSNotification.Name("AVAudioEngineConfigurationChangeNotification") }

// MARK: A player

@_foreign public struct AVAudioPlayerNodeBufferOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let loops = Self(rawValue: 1), interrupts = Self(rawValue: 2), interruptsAtLoop = Self(rawValue: 4) }
@_foreign public enum AVAudioPlayerNodeCompletionCallbackType: Int, Sendable { case dataConsumed, dataRendered, dataPlayedBack }
open class AVAudioPlayerNode: _AVAudioMixed, @unchecked Sendable {
    public override init() { super.init() }
    /// One that it was given to play: a buffer, or a part of a file
    private final class Piece {
        let long: Int, at: Int?, how: AVAudioPlayerNodeBufferOptions, sound: (Int, Int) -> [[Float]], over: (Double) -> Void
        var begun: Int?
        init(_ l: Int, _ a: Int?, _ h: AVAudioPlayerNodeBufferOptions, _ s: @escaping (Int, Int) -> [[Float]], _ o: @escaping (Double) -> Void) { (long, at, how, sound, over) = (l, a, h, s, o) }
    }
    private var queue: [Piece] = [], clock = 0, begins: Int?
    public private(set) var isPlaying = false
    open override var numberOfInputs: Int { 0 }
    private var pace: Double { outputFormat(forBus: 0).sampleRate }

    override func make(_ bus: Int, _ n: Int, _ listens: Bool) -> Wave {
        guard isPlaying else { return Wave(silent: n) }
        var n = n, before = 0
        // It waits for its time.
        if let b = begins, let e = engine { before = max(0, min(n, b - Int(e.upTo() * pace) + (e.isInManualRenderingMode ? 0 : n))); if before < n { begins = nil }; n -= before }
        let end = clock + n, count = Int(outputFormat(forBus: 0).channelCount)
        var out: [[Float]] = [], at = clock
        while at < end, let first = queue.first {
            if let k = queue.lastIndex(where: { $0.how.contains(.interrupts) && ($0.at ?? at) <= at }), k > 0 { drop(k); continue }
            let begun = first.begun ?? max(at, first.at ?? at)
            first.begun = begun
            guard begun < end else { break }
            let stop = min(end, begun + first.long), from = max(at, begun)
            if listens, stop > from {
                if out.isEmpty { out = Array(repeating: [Float](repeating: 0, count: n), count: count) }
                let w = fitted(first.sound(from - begun, stop - from), count)
                for c in 0..<count { out[c].replaceSubrange((from - clock)..<(stop - clock), with: w[c]) }
            }
            at = stop
            guard begun + first.long <= end else { break }
            if let k = queue.lastIndex(where: { $0.how.contains(.interruptsAtLoop) }), k > 0 { drop(k) }
            else if first.how.contains(.loops), first.long > 0 { first.begun = at }
            else { queue.removeFirst(); first.over(0) }
        }
        clock = end
        if before > 0, !out.isEmpty { out = out.map { [Float](repeating: 0, count: before) + $0 } }
        return out.isEmpty ? Wave(silent: n + before) : Wave(out)
    }
    private func drop(_ n: Int) { let gone = queue[..<n]; queue.removeFirst(n); for p in gone { p.over(0) } }
    override func ends() -> Double? {
        guard isPlaying, let p = queue.first else { return nil }
        let wait = begins.map { max(0, Double($0) / pace - (engine?.now().0 ?? 0)) } ?? 0
        // One that goes round has no end, unless another waits for it.
        if p.how.contains(.loops), !queue.contains(where: { $0.how.contains(.interruptsAtLoop) }) { return queue.dropFirst().filter { $0.how.contains(.interrupts) }.map { Double(($0.at ?? clock) - clock) / pace }.min().map { max(0, $0) + wait } }
        return wait + Double((p.begun ?? max(clock, p.at ?? clock)) + p.long - clock) / pace
    }

    open func play() { play(at: nil) }
    open func play(at t: AVAudioTime?) {
        guard let engine else { _raise(sounds, "required condition is false: _engine != nil") }
        guard engine.isRunning else { _raise(sounds, "required condition is false: _engine->IsRunning()") }
        guard engine.attachedNodes.contains(where: { $0.into.values.contains { $0.from === self } }) else { _raise(sounds, "player started when in a disconnected state") }
        guard !isPlaying else { return }
        change {
            isPlaying = true
            guard let t else { return }
            if t.isSampleTimeValid { begins = Int(Double(t.sampleTime) * pace / t.sampleRate) }
            else if t.isHostTimeValid { let (at, host) = engine.now(); begins = Int((at + AVAudioTime.seconds(forHostTime: t.hostTime) - host) * pace) }
        }
    }
    open func pause() { change { isPlaying = false; begins = nil } }
    open func stop() { change { halt() } }
    /// What it was given is gone, and who waits for it is told so.
    func halt() { (isPlaying, clock, begins) = (false, 0, nil); drop(queue.count) }
    open override func reset() { change { drop(queue.count) } }
    open func prepare(withFrameCount: AVAudioFrameCount) {}
    /// Its own time begins with its first `play`, and stands while it pauses.
    open func playerTime(forNodeTime t: AVAudioTime) -> AVAudioTime? {
        guard isPlaying, begins == nil, let e = engine, t.isSampleTimeValid else { return nil }
        return AVAudioTime(hostTime: t.hostTime, sampleTime: AVAudioFramePosition(clock) + t.sampleTime - AVAudioFramePosition(e.upTo() * pace), atRate: pace)
    }
    open func nodeTime(forPlayerTime t: AVAudioTime) -> AVAudioTime? {
        guard isPlaying, let e = engine, t.isSampleTimeValid else { return nil }
        return AVAudioTime(sampleTime: t.sampleTime - AVAudioFramePosition(clock) + AVAudioFramePosition(e.upTo() * pace), atRate: pace)
    }

    private func add(_ long: Int, _ at: AVAudioTime?, _ how: AVAudioPlayerNodeBufferOptions, _ type: AVAudioPlayerNodeCompletionCallbackType, _ sound: @escaping (Int, Int) -> [[Float]], _ done: ((AVAudioPlayerNodeCompletionCallbackType) -> Void)?) {
        var when: Int?
        if let at {
            if at.isSampleTimeValid { when = Int(Double(at.sampleTime) * pace / at.sampleRate) }
            else if at.isHostTimeValid { when = clock + Int((AVAudioTime.seconds(forHostTime: at.hostTime) - ProcessInfo.processInfo.systemUptime) * pace) }
        }
        change { queue.append(Piece(long, when, how, sound) { [weak self] late in
            guard let done else { return }
            if let e = self?.engine { type == .dataPlayedBack && !e.isInManualRenderingMode ? e.say(after: 0.02) { done(type) } : e.say { done(type) } } else { DispatchQueue.global().async { done(type) } }
        }) }
    }
    private func fits(_ f: AVAudioFormat) { if engine != nil, f.channelCount != outputFormat(forBus: 0).channelCount { _raise(sounds, "required condition is false: _outputFormat.channelCount == buffer.format.channelCount") } }
    open func scheduleBuffer(_ b: AVAudioPCMBuffer, completionHandler: (() -> Void)? = nil) { scheduleBuffer(b, at: nil, options: [], completionHandler: completionHandler) }
    open func scheduleBuffer(_ b: AVAudioPCMBuffer, at: AVAudioTime?, options: AVAudioPlayerNodeBufferOptions = [], completionHandler: (() -> Void)? = nil) { scheduleBuffer(b, at: at, options: options, completionCallbackType: .dataConsumed, completionHandler: completionHandler.map { f in { _ in f() } }) }
    open func scheduleBuffer(_ b: AVAudioPCMBuffer, completionCallbackType t: AVAudioPlayerNodeCompletionCallbackType, completionHandler: ((AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) { scheduleBuffer(b, at: nil, options: [], completionCallbackType: t, completionHandler: completionHandler) }
    open func scheduleBuffer(_ b: AVAudioPCMBuffer, at: AVAudioTime?, options: AVAudioPlayerNodeBufferOptions = [], completionCallbackType t: AVAudioPlayerNodeCompletionCallbackType, completionHandler: ((AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) {
        fits(b.format)
        let n = Int(b.format.channelCount)
        add(Int(b.frameLength), at, options, t, { from, count in (0..<n).map { b.samples($0, from, count) } }, completionHandler)
    }
    open func scheduleFile(_ f: AVAudioFile, at: AVAudioTime?, completionHandler: (() -> Void)? = nil) { scheduleSegment(f, startingFrame: 0, frameCount: AVAudioFrameCount(f.length), at: at, completionHandler: completionHandler) }
    open func scheduleFile(_ f: AVAudioFile, at: AVAudioTime?, completionCallbackType t: AVAudioPlayerNodeCompletionCallbackType, completionHandler: ((AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) { scheduleSegment(f, startingFrame: 0, frameCount: AVAudioFrameCount(f.length), at: at, completionCallbackType: t, completionHandler: completionHandler) }
    open func scheduleSegment(_ f: AVAudioFile, startingFrame: AVAudioFramePosition, frameCount: AVAudioFrameCount, at: AVAudioTime?, completionHandler: (() -> Void)? = nil) { scheduleSegment(f, startingFrame: startingFrame, frameCount: frameCount, at: at, completionCallbackType: .dataConsumed, completionHandler: completionHandler.map { f in { _ in f() } }) }
    open func scheduleSegment(_ f: AVAudioFile, startingFrame s: AVAudioFramePosition, frameCount n: AVAudioFrameCount, at: AVAudioTime?, completionCallbackType t: AVAudioPlayerNodeCompletionCallbackType, completionHandler: ((AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) {
        guard n > 0 else { _raise(sounds, "required condition is false: _frameCount > 0") }
        fits(f.processingFormat)
        add(max(0, min(Int(n), Int(f.length - s))), at, [], t, { from, count in f.samples(Int(s) + from, count) }, completionHandler)
    }
}
/// In a function that waits, each of them waits until the sound was taken or heard.
extension AVAudioPlayerNode {
    public func scheduleBuffer(_ b: AVAudioPCMBuffer) async { await scheduleBuffer(b, at: nil) }
    public func scheduleBuffer(_ b: AVAudioPCMBuffer, at: AVAudioTime?, options: AVAudioPlayerNodeBufferOptions = []) async { await withCheckedContinuation { c in scheduleBuffer(b, at: at, options: options) { c.resume() } } }
    public func scheduleBuffer(_ b: AVAudioPCMBuffer, completionCallbackType t: AVAudioPlayerNodeCompletionCallbackType) async -> AVAudioPlayerNodeCompletionCallbackType { await scheduleBuffer(b, at: nil, completionCallbackType: t) }
    public func scheduleBuffer(_ b: AVAudioPCMBuffer, at: AVAudioTime?, options: AVAudioPlayerNodeBufferOptions = [], completionCallbackType t: AVAudioPlayerNodeCompletionCallbackType) async -> AVAudioPlayerNodeCompletionCallbackType { await withCheckedContinuation { c in scheduleBuffer(b, at: at, options: options, completionCallbackType: t) { c.resume(returning: $0) } } }
    public func scheduleFile(_ f: AVAudioFile, at: AVAudioTime?) async { await withCheckedContinuation { c in scheduleFile(f, at: at) { c.resume() } } }
    public func scheduleFile(_ f: AVAudioFile, at: AVAudioTime?, completionCallbackType t: AVAudioPlayerNodeCompletionCallbackType) async -> AVAudioPlayerNodeCompletionCallbackType { await withCheckedContinuation { c in scheduleFile(f, at: at, completionCallbackType: t) { c.resume(returning: $0) } } }
    public func scheduleSegment(_ f: AVAudioFile, startingFrame s: AVAudioFramePosition, frameCount n: AVAudioFrameCount, at: AVAudioTime?) async { await withCheckedContinuation { c in scheduleSegment(f, startingFrame: s, frameCount: n, at: at) { c.resume() } } }
    public func scheduleSegment(_ f: AVAudioFile, startingFrame s: AVAudioFramePosition, frameCount n: AVAudioFrameCount, at: AVAudioTime?, completionCallbackType t: AVAudioPlayerNodeCompletionCallbackType) async -> AVAudioPlayerNodeCompletionCallbackType { await withCheckedContinuation { c in scheduleSegment(f, startingFrame: s, frameCount: n, at: at, completionCallbackType: t) { c.resume(returning: $0) } } }
}
extension AVAudioEngine {
    /// Up to where the nodes have made what they make
    func upTo() -> Double { lock.withLock { made } }
}
