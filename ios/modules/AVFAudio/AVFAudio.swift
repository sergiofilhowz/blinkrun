@_exported import AudioToolbox
@_exported import CoreMedia

// Sound. The buffers, the formats and the session are real; nothing is played, recorded, converted or spoken yet.

public typealias AVAudioFrameCount = UInt32
public typealias AVAudioFramePosition = Int64
public typealias AVAudioChannelCount = UInt32
public typealias AVAudioNodeBus = Int
public typealias AVAudioPacketCount = UInt32
@_foreign public enum AVAudioCommonFormat: UInt, Sendable { case otherFormat, pcmFormatFloat32, pcmFormatFloat64, pcmFormatInt16, pcmFormatInt32; var bytes: Int { [0, 4, 8, 2, 4][Int(rawValue)] } }
public let AVFormatIDKey = "AVFormatIDKey", AVSampleRateKey = "AVSampleRateKey", AVNumberOfChannelsKey = "AVNumberOfChannelsKey", AVEncoderBitRateKey = "AVEncoderBitRateKey", AVEncoderAudioQualityKey = "AVEncoderAudioQualityKey", AVLinearPCMBitDepthKey = "AVLinearPCMBitDepthKey", AVLinearPCMIsFloatKey = "AVLinearPCMIsFloatKey", AVLinearPCMIsBigEndianKey = "AVLinearPCMIsBigEndianKey", AVLinearPCMIsNonInterleaved = "AVLinearPCMIsNonInterleaved"

public final class AVAudioFormat: NSObject, @unchecked Sendable {
    public let commonFormat: AVAudioCommonFormat, sampleRate: Double, channelCount: AVAudioChannelCount, isInterleaved: Bool
    public init?(commonFormat: AVAudioCommonFormat, sampleRate: Double, channels: AVAudioChannelCount, interleaved: Bool) { guard channels > 0, sampleRate > 0 else { return nil }; (self.commonFormat, self.sampleRate, channelCount, isInterleaved) = (commonFormat, sampleRate, channels, interleaved) }
    public convenience init?(standardFormatWithSampleRate r: Double, channels: AVAudioChannelCount) { self.init(commonFormat: .pcmFormatFloat32, sampleRate: r, channels: channels, interleaved: false) }
    public var isStandard: Bool { commonFormat == .pcmFormatFloat32 && !isInterleaved }
    public var settings: [String: Any] { [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: Int(channelCount)] }
    var description_: AudioStreamBasicDescription { let b = UInt32(commonFormat.bytes) * (isInterleaved ? channelCount : 1); return AudioStreamBasicDescription(mSampleRate: sampleRate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: (commonFormat == .pcmFormatInt16 || commonFormat == .pcmFormatInt32 ? 4 : 1) | 8 | (isInterleaved ? 0 : 32), mBytesPerPacket: b, mFramesPerPacket: 1, mBytesPerFrame: b, mChannelsPerFrame: channelCount, mBitsPerChannel: UInt32(commonFormat.bytes * 8), mReserved: 0) }
    public var streamDescription: UnsafePointer<AudioStreamBasicDescription> { let p = UnsafeMutablePointer<AudioStreamBasicDescription>.allocate(capacity: 1); p.initialize(to: description_); return UnsafePointer(p) }
    public override func isEqual(_ o: Any?) -> Bool { guard let o = o as? AVAudioFormat else { return false }; return description_ == o.description_ }
    public override var hash: Int { sampleRate.hashValue }
}
open class AVAudioBuffer: NSObject { public let format: AVAudioFormat; init(_ f: AVAudioFormat) { format = f } }
open class AVAudioPCMBuffer: AVAudioBuffer, @unchecked Sendable {
    public let frameCapacity: AVAudioFrameCount
    public var frameLength: AVAudioFrameCount = 0
    private let memory: UnsafeMutableRawPointer, channels: UnsafeMutablePointer<UnsafeMutableRawPointer>
    private let list: UnsafeMutableRawPointer
    public init?(pcmFormat f: AVAudioFormat, frameCapacity n: AVAudioFrameCount) {
        guard f.commonFormat != .otherFormat else { return nil }
        frameCapacity = n
        let each = Int(n) * f.commonFormat.bytes, count = Int(f.channelCount), all = max(16, each * count)
        memory = .allocate(byteCount: all, alignment: 16)
        memory.initializeMemory(as: UInt8.self, repeating: 0, count: all)
        channels = .allocate(capacity: count)
        for c in 0..<count { channels[c] = memory + (f.isInterleaved ? c * f.commonFormat.bytes : c * each) }
        list = .allocate(byteCount: MemoryLayout<AudioBufferList>.size + count * MemoryLayout<AudioBuffer>.stride, alignment: 16)
        super.init(f)
    }
    deinit { memory.deallocate(); channels.deallocate(); list.deallocate() }
    public var stride: Int { format.isInterleaved ? Int(format.channelCount) : 1 }
    private func data<T>(_ t: T.Type, _ f: AVAudioCommonFormat) -> UnsafePointer<UnsafeMutablePointer<T>>? { format.commonFormat == f ? UnsafeRawPointer(channels).assumingMemoryBound(to: UnsafeMutablePointer<T>.self) : nil }
    public var floatChannelData: UnsafePointer<UnsafeMutablePointer<Float>>? { data(Float.self, .pcmFormatFloat32) }
    public var int16ChannelData: UnsafePointer<UnsafeMutablePointer<Int16>>? { data(Int16.self, .pcmFormatInt16) }
    public var int32ChannelData: UnsafePointer<UnsafeMutablePointer<Int32>>? { data(Int32.self, .pcmFormatInt32) }
    public var mutableAudioBufferList: UnsafeMutablePointer<AudioBufferList> {
        let p = list.bindMemory(to: AudioBufferList.self, capacity: 1), n = format.isInterleaved ? 1 : Int(format.channelCount), size = UInt32(Int(frameLength) * format.commonFormat.bytes * stride)
        p.pointee.mNumberBuffers = UInt32(n)
        let buffers = (list + MemoryLayout<AudioBufferList>.offset(of: \.mBuffers)!).bindMemory(to: AudioBuffer.self, capacity: n)
        for i in 0..<n { buffers[i] = AudioBuffer(mNumberChannels: UInt32(stride), mDataByteSize: size, mData: channels[i]) }
        return p
    }
    public var audioBufferList: UnsafePointer<AudioBufferList> { UnsafePointer(mutableAudioBufferList) }
}
public final class AVAudioTime: NSObject, @unchecked Sendable {
    public let hostTime: UInt64, isHostTimeValid: Bool, sampleTime: AVAudioFramePosition, isSampleTimeValid: Bool, sampleRate: Double
    public init(hostTime: UInt64) { (self.hostTime, isHostTimeValid, sampleTime, isSampleTimeValid, sampleRate) = (hostTime, true, 0, false, 0) }
    public init(sampleTime: AVAudioFramePosition, atRate: Double) { (hostTime, isHostTimeValid, self.sampleTime, isSampleTimeValid, sampleRate) = (0, false, sampleTime, true, atRate) }
    public class func seconds(forHostTime t: UInt64) -> TimeInterval { Double(t) / 1e9 }
    public class func hostTime(forSeconds s: TimeInterval) -> UInt64 { UInt64(s * 1e9) }
}
@_foreign public enum AVAudioConverterInputStatus: Int, Sendable { case haveData, noDataNow, endOfStream }
@_foreign public enum AVAudioConverterOutputStatus: Int, Sendable { case haveData, inputRanDry, endOfStream, error }
public final class AVAudioConverter: NSObject, @unchecked Sendable {
    public typealias InputBlock = (AVAudioPacketCount, UnsafeMutablePointer<AVAudioConverterInputStatus>) -> AVAudioBuffer?
    public let inputFormat: AVAudioFormat, outputFormat: AVAudioFormat
    public var sampleRateConverterQuality = 0, downmix = false, channelMap: [NSNumber] = []
    public init?(from: AVAudioFormat, to: AVAudioFormat) { (inputFormat, outputFormat) = (from, to) }
    @discardableResult public func convert(to: AVAudioBuffer, error: NSErrorPointer, withInputFrom: InputBlock) -> AVAudioConverterOutputStatus { unready("changing the format of a sound") }
    public func convert(to: AVAudioPCMBuffer, from: AVAudioPCMBuffer) throws { unready("changing the format of a sound") as Void }
    public func reset() {}
}
public final class AVAudioFile: NSObject, @unchecked Sendable {
    public let url: URL
    public init(forReading u: URL) throws { url = u; super.init(); unready("reading a file of sound") as Void }
    public init(forWriting u: URL, settings: [String: Any]) throws { url = u; super.init(); unready("writing a file of sound") as Void }
    public init(forWriting u: URL, settings: [String: Any], commonFormat: AVAudioCommonFormat, interleaved: Bool) throws { url = u; super.init(); unready("writing a file of sound") as Void }
    public var length: AVAudioFramePosition { 0 }
    public var fileFormat: AVAudioFormat { unready() }
    public var processingFormat: AVAudioFormat { unready() }
    public func write(from: AVAudioPCMBuffer) throws { unready("writing a file of sound") as Void }
    public func read(into: AVAudioPCMBuffer) throws { unready("reading a file of sound") as Void }
}

// MARK: The engine

open class AVAudioNode: NSObject, @unchecked Sendable {
    public internal(set) weak var engine: AVAudioEngine?
    open func outputFormat(forBus: AVAudioNodeBus) -> AVAudioFormat { AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)! }
    open func inputFormat(forBus: AVAudioNodeBus) -> AVAudioFormat { outputFormat(forBus: forBus) }
    open func installTap(onBus: AVAudioNodeBus, bufferSize: AVAudioFrameCount, format: AVAudioFormat?, block: @escaping (AVAudioPCMBuffer, AVAudioTime) -> Void) {}
    open func removeTap(onBus: AVAudioNodeBus) {}
    open func reset() {}
}
open class AVAudioMixerNode: AVAudioNode, @unchecked Sendable { open var outputVolume: Float = 1, volume: Float = 1 }
open class AVAudioIONode: AVAudioNode, @unchecked Sendable { open private(set) var isVoiceProcessingEnabled = false; open func setVoiceProcessingEnabled(_ on: Bool) throws { isVoiceProcessingEnabled = on } }
open class AVAudioInputNode: AVAudioIONode, @unchecked Sendable { open var isVoiceProcessingInputMuted = false, isVoiceProcessingAGCEnabled = true }
open class AVAudioOutputNode: AVAudioIONode, @unchecked Sendable {}
@_foreign public struct AVAudioPlayerNodeBufferOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let loops = Self(rawValue: 1), interrupts = Self(rawValue: 2), interruptsAtLoop = Self(rawValue: 4) }
@_foreign public enum AVAudioPlayerNodeCompletionCallbackType: Int, Sendable { case dataConsumed, dataRendered, dataPlayedBack }
open class AVAudioPlayerNode: AVAudioNode, @unchecked Sendable {
    public private(set) var isPlaying = false
    open var volume: Float = 1
    open func play() { unready("playing a sound") as Void }
    open func play(at: AVAudioTime?) { unready("playing a sound") as Void }
    open func pause() { isPlaying = false }
    open func stop() { isPlaying = false }
    open var lastRenderTime: AVAudioTime? { nil }
    open func playerTime(forNodeTime: AVAudioTime) -> AVAudioTime? { nil }
    open func scheduleBuffer(_ b: AVAudioPCMBuffer, completionHandler: (() -> Void)? = nil) {}
    open func scheduleBuffer(_ b: AVAudioPCMBuffer, at: AVAudioTime?, options: AVAudioPlayerNodeBufferOptions = [], completionHandler: (() -> Void)? = nil) {}
    open func scheduleBuffer(_ b: AVAudioPCMBuffer, at: AVAudioTime?, options: AVAudioPlayerNodeBufferOptions = [], completionCallbackType: AVAudioPlayerNodeCompletionCallbackType, completionHandler: ((AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) {}
    open func scheduleBuffer(_ b: AVAudioPCMBuffer, completionCallbackType: AVAudioPlayerNodeCompletionCallbackType, completionHandler: ((AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) {}
}
@_foreign public enum AVAudioEngineManualRenderingMode: Int, Sendable { case offline, realtime }
@_foreign public enum AVAudioEngineManualRenderingStatus: Int, Sendable { case error = -1, success, insufficientDataFromInputNode, cannotDoInCurrentContext }
open class AVAudioEngine: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    public private(set) lazy var inputNode: AVAudioInputNode = { let n = AVAudioInputNode(); n.engine = self; return n }()
    public private(set) lazy var outputNode: AVAudioOutputNode = { let n = AVAudioOutputNode(); n.engine = self; return n }()
    public private(set) lazy var mainMixerNode: AVAudioMixerNode = { let n = AVAudioMixerNode(); n.engine = self; return n }()
    public var attachedNodes: Set<AVAudioNode> = []
    public var isRunning: Bool { false }
    open func attach(_ n: AVAudioNode) { attachedNodes.insert(n); n.engine = self }
    open func detach(_ n: AVAudioNode) { attachedNodes.remove(n); n.engine = nil }
    open func connect(_ a: AVAudioNode, to: AVAudioNode, format: AVAudioFormat?) {}
    open func disconnectNodeOutput(_ n: AVAudioNode) {}
    open func disconnectNodeInput(_ n: AVAudioNode) {}
    open func prepare() {}
    open func start() throws { unready("starting the engine of sound") as Void }
    open func pause() {}
    open func stop() {}
    open func reset() {}
    public private(set) var isInManualRenderingMode = false, manualRenderingFormat = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)!, manualRenderingMaximumFrameCount: AVAudioFrameCount = 0
    open func enableManualRenderingMode(_ m: AVAudioEngineManualRenderingMode, format: AVAudioFormat, maximumFrameCount: AVAudioFrameCount) throws { (isInManualRenderingMode, manualRenderingFormat, manualRenderingMaximumFrameCount) = (true, format, maximumFrameCount) }
    open func renderOffline(_ n: AVAudioFrameCount, to: AVAudioPCMBuffer) throws -> AVAudioEngineManualRenderingStatus { unready("the sound that an engine makes") }
}
extension NSNotification.Name { public static let AVAudioEngineConfigurationChange = NSNotification.Name("AVAudioEngineConfigurationChangeNotification") }

// MARK: The session

public let AVAudioSessionInterruptionTypeKey = "AVAudioSessionInterruptionTypeKey", AVAudioSessionInterruptionOptionKey = "AVAudioSessionInterruptionOptionKey", AVAudioSessionInterruptionReasonKey = "AVAudioSessionInterruptionReasonKey", AVAudioSessionRouteChangeReasonKey = "AVAudioSessionRouteChangeReasonKey", AVAudioSessionRouteChangePreviousRouteKey = "AVAudioSessionRouteChangePreviousRouteKey"
public final class AVAudioSessionPortDescription: NSObject, @unchecked Sendable { public let portType: AVAudioSession.Port, portName: String, uid: String; init(_ t: AVAudioSession.Port, _ n: String) { (portType, portName, uid) = (t, n, n) } }
public final class AVAudioSessionRouteDescription: NSObject, @unchecked Sendable { public let inputs: [AVAudioSessionPortDescription], outputs: [AVAudioSessionPortDescription]; init(_ i: [AVAudioSessionPortDescription], _ o: [AVAudioSessionPortDescription]) { (inputs, outputs) = (i, o) } }
public final class AVAudioSession: NSObject, @unchecked Sendable {
    @_foreign public struct Category: Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let ambient = Self(rawValue: "AVAudioSessionCategoryAmbient"), soloAmbient = Self(rawValue: "AVAudioSessionCategorySoloAmbient"), playback = Self(rawValue: "AVAudioSessionCategoryPlayback"), record = Self(rawValue: "AVAudioSessionCategoryRecord"), playAndRecord = Self(rawValue: "AVAudioSessionCategoryPlayAndRecord"), multiRoute = Self(rawValue: "AVAudioSessionCategoryMultiRoute") }
    @_foreign public struct Mode: Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let `default` = Self(rawValue: "AVAudioSessionModeDefault"), voiceChat = Self(rawValue: "AVAudioSessionModeVoiceChat"), videoChat = Self(rawValue: "AVAudioSessionModeVideoChat"), moviePlayback = Self(rawValue: "AVAudioSessionModeMoviePlayback"), measurement = Self(rawValue: "AVAudioSessionModeMeasurement"), spokenAudio = Self(rawValue: "AVAudioSessionModeSpokenAudio"), videoRecording = Self(rawValue: "AVAudioSessionModeVideoRecording") }
    @_foreign public struct CategoryOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let mixWithOthers = Self(rawValue: 1), duckOthers = Self(rawValue: 2), allowBluetoothHFP = Self(rawValue: 4), allowBluetooth = Self(rawValue: 4), defaultToSpeaker = Self(rawValue: 8), interruptSpokenAudioAndMixWithOthers = Self(rawValue: 17), allowBluetoothA2DP = Self(rawValue: 32), allowAirPlay = Self(rawValue: 64) }
    @_foreign public struct SetActiveOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let notifyOthersOnDeactivation = Self(rawValue: 1) }
    @_foreign public struct InterruptionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let shouldResume = Self(rawValue: 1) }
    @_foreign public enum InterruptionType: UInt, Sendable { case ended, began }
    @_foreign public enum RouteChangeReason: UInt, Sendable { case unknown, newDeviceAvailable, oldDeviceUnavailable, categoryChange, override, wakeFromSleep = 6, noSuitableRouteForCategory, routeConfigurationChange }
    @_foreign public enum PortOverride: UInt, Sendable { case none, speaker = 0x73706B72 }
    @_foreign public enum RecordPermission: UInt, Sendable { case undetermined = 0x756E6474, denied = 0x64656E79, granted = 0x67726E74 }
    @_foreign public struct Port: Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let builtInMic = Self(rawValue: "MicrophoneBuiltIn"), headsetMic = Self(rawValue: "MicrophoneWired"), builtInSpeaker = Self(rawValue: "Speaker"), builtInReceiver = Self(rawValue: "Receiver"), headphones = Self(rawValue: "Headphones"), bluetoothA2DP = Self(rawValue: "BluetoothA2DPOutput"), bluetoothHFP = Self(rawValue: "BluetoothHFP"), bluetoothLE = Self(rawValue: "BluetoothLE"), airPlay = Self(rawValue: "AirPlay"), carAudio = Self(rawValue: "CarAudio"), HDMI = Self(rawValue: "HDMIOutput"), lineOut = Self(rawValue: "LineOut"), usbAudio = Self(rawValue: "USBAudio") }
    private static let one = AVAudioSession()
    public class func sharedInstance() -> AVAudioSession { one }
    public private(set) var category = Category.soloAmbient, mode = Mode.default, categoryOptions: CategoryOptions = [], isActive = false
    public func setCategory(_ c: Category, mode m: Mode = .default, options o: CategoryOptions = []) throws { (category, mode, categoryOptions) = (c, m, o) }
    public func setMode(_ m: Mode) throws { mode = m }
    public func setActive(_ on: Bool, options: SetActiveOptions = []) throws { isActive = on }
    public func overrideOutputAudioPort(_ p: PortOverride) throws {}
    public private(set) var preferredInput: AVAudioSessionPortDescription?
    public func setPreferredInput(_ p: AVAudioSessionPortDescription?) throws { preferredInput = p }
    public func setPreferredSampleRate(_ r: Double) throws {}
    public func setPreferredIOBufferDuration(_ t: TimeInterval) throws {}
    public func setAllowHapticsAndSystemSoundsDuringRecording(_ on: Bool) throws {}
    public var availableInputs: [AVAudioSessionPortDescription]? { [AVAudioSessionPortDescription(.builtInMic, "iPhone Microphone")] }
    public var currentRoute: AVAudioSessionRouteDescription { AVAudioSessionRouteDescription(category == .record || category == .playAndRecord ? availableInputs! : [], [AVAudioSessionPortDescription(category == .playAndRecord && !categoryOptions.contains(.defaultToSpeaker) ? .builtInReceiver : .builtInSpeaker, "Speaker")]) }
    public var outputVolume: Float { 0.5 }
    public var isInputAvailable: Bool { true }
    public var isOtherAudioPlaying: Bool { false }
    public var secondaryAudioShouldBeSilencedHint: Bool { false }
    public var sampleRate: Double { 48_000 }
    public var outputLatency: TimeInterval { 0 }
    public var inputLatency: TimeInterval { 0 }
    public var ioBufferDuration: TimeInterval { 0.01 }
    public static let interruptionNotification = Notification.Name("AVAudioSessionInterruptionNotification"), routeChangeNotification = Notification.Name("AVAudioSessionRouteChangeNotification"), mediaServicesWereResetNotification = Notification.Name("AVAudioSessionMediaServicesWereResetNotification"), mediaServicesWereLostNotification = Notification.Name("AVAudioSessionMediaServicesWereLostNotification"), silenceSecondaryAudioHintNotification = Notification.Name("AVAudioSessionSilenceSecondaryAudioHintNotification")
}
public final class AVAudioApplication: NSObject, @unchecked Sendable {
    public enum recordPermission: Int, Sendable { case undetermined, denied, granted }
    public static let shared = AVAudioApplication()
    /// What the person says when asked. A test sets it.
    nonisolated(unsafe) public static var answer = recordPermission.granted
    public var recordPermission: recordPermission { switch _Permissions.status("microphone") { case .undetermined: .undetermined; case .denied: .denied; case .granted: .granted } }
    @discardableResult public class func requestRecordPermission() async -> Bool { await withCheckedContinuation { c in requestRecordPermission { c.resume(returning: $0) } } }
    public class func requestRecordPermission(completionHandler f: @escaping (Bool) -> Void) { _Permissions.ask("microphone", "Would Like to Access the Microphone", reason: "NSMicrophoneUsageDescription", otherwise: answer == .granted, f) }
    public private(set) var isInputMuted = false
    public func setInputMuted(_ m: Bool) throws { isInputMuted = m }
}

// MARK: Players and voices

public protocol AVAudioPlayerDelegate: NSObjectProtocol { func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully: Bool); func audioPlayerDecodeErrorDidOccur(_ p: AVAudioPlayer, error: (any Error)?) }
extension AVAudioPlayerDelegate { public func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully: Bool) {}; public func audioPlayerDecodeErrorDidOccur(_ p: AVAudioPlayer, error: (any Error)?) {} }
open class AVAudioPlayer: NSObject, @unchecked Sendable {
    public weak var delegate: (any AVAudioPlayerDelegate)?
    open var volume: Float = 1, rate: Float = 1, enableRate = false, numberOfLoops = 0, currentTime: TimeInterval = 0, isMeteringEnabled = false
    open func updateMeters() {}
    open func averagePower(forChannel: Int) -> Float { -160 }
    open func peakPower(forChannel: Int) -> Float { -160 }
    public init(data: Data) throws { super.init(); unready("reading a file of sound") as Void }
    public init(contentsOf: URL) throws { super.init(); unready("reading a file of sound") as Void }
    open var duration: TimeInterval { 0 }
    open var isPlaying: Bool { false }
    @discardableResult open func prepareToPlay() -> Bool { true }
    @discardableResult open func play() -> Bool { unready("playing a sound") }
    open func pause() {}
    open func stop() {}
}
@_foreign public enum AVSpeechBoundary: Int, Sendable { case immediate, word }
public final class AVSpeechSynthesisVoice: NSObject, @unchecked Sendable { public let language: String, identifier: String, name: String; public init?(language: String?) { (self.language, identifier, name) = (language ?? "en-US", language ?? "en-US", "Voice") }; public class func speechVoices() -> [AVSpeechSynthesisVoice] { [AVSpeechSynthesisVoice(language: "en-US")!] } }
public final class AVSpeechUtterance: NSObject, @unchecked Sendable { public let speechString: String; public var voice: AVSpeechSynthesisVoice?, rate: Float = 0.5, volume: Float = 1, pitchMultiplier: Float = 1, preUtteranceDelay: TimeInterval = 0, postUtteranceDelay: TimeInterval = 0; public init(string: String) { speechString = string } }
public protocol AVSpeechSynthesizerDelegate: NSObjectProtocol { func speechSynthesizer(_ s: AVSpeechSynthesizer, didStart: AVSpeechUtterance); func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish: AVSpeechUtterance); func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel: AVSpeechUtterance) }
extension AVSpeechSynthesizerDelegate { public func speechSynthesizer(_ s: AVSpeechSynthesizer, didStart: AVSpeechUtterance) {}; public func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish: AVSpeechUtterance) {}; public func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel: AVSpeechUtterance) {} }
open class AVSpeechSynthesizer: NSObject, @unchecked Sendable { public override init() { super.init() }; public weak var delegate: (any AVSpeechSynthesizerDelegate)?; open var isSpeaking: Bool { false }; open var isPaused: Bool { false }; open var usesApplicationAudioSession = true; open func speak(_ u: AVSpeechUtterance) { unready("speaking") as Void }; @discardableResult open func stopSpeaking(at: AVSpeechBoundary) -> Bool { false }; @discardableResult open func pauseSpeaking(at: AVSpeechBoundary) -> Bool { false }; @discardableResult open func continueSpeaking() -> Bool { false } }
