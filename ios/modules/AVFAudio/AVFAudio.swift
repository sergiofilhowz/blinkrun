@_exported import AudioToolbox
@_exported import CoreMedia

// Sound: its formats and buffers, and the session. Nobody hears what is played.

public typealias AVAudioFrameCount = UInt32
public typealias AVAudioFramePosition = Int64
public typealias AVAudioChannelCount = UInt32
public typealias AVAudioNodeBus = Int
public typealias AVAudioPacketCount = UInt32
@_foreign public enum AVAudioCommonFormat: UInt, Sendable { case otherFormat, pcmFormatFloat32, pcmFormatFloat64, pcmFormatInt16, pcmFormatInt32; var bytes: Int { [0, 4, 8, 2, 4][Int(rawValue)] }; var word: String { ["Other", "Float32", "Float64", "Int16", "Int32"][Int(rawValue)] } }
public let AVAudioFileTypeKey = "AVAudioFileTypeKey", AVFormatIDKey = "AVFormatIDKey", AVSampleRateKey = "AVSampleRateKey", AVNumberOfChannelsKey = "AVNumberOfChannelsKey", AVEncoderBitRateKey = "AVEncoderBitRateKey", AVEncoderAudioQualityKey = "AVEncoderAudioQualityKey", AVLinearPCMBitDepthKey = "AVLinearPCMBitDepthKey", AVLinearPCMIsFloatKey = "AVLinearPCMIsFloatKey", AVLinearPCMIsBigEndianKey = "AVLinearPCMIsBigEndianKey", AVLinearPCMIsNonInterleaved = "AVLinearPCMIsNonInterleaved"

open class AVAudioFormat: NSObject, NSSecureCoding, @unchecked Sendable {
    public let commonFormat: AVAudioCommonFormat, sampleRate: Double, channelCount: AVAudioChannelCount, isInterleaved: Bool, channelLayout: AVAudioChannelLayout?
    let look: AudioStreamBasicDescription
    open var magicCookie: Data?
    private init(_ a: AudioStreamBasicDescription, _ l: AVAudioChannelLayout?) {
        var a = a
        let isFloat = a.mFormatFlags & kAudioFormatFlagIsFloat != 0, isApart = a.mFormatID == kAudioFormatLinearPCM && a.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0
        let isPlain = a.mFormatID == kAudioFormatLinearPCM && a.mFormatFlags & kAudioFormatFlagIsBigEndian == 0 && a.mBytesPerFrame == a.mBitsPerChannel / 8 * (isApart ? 1 : a.mChannelsPerFrame)
        commonFormat = !isPlain ? .otherFormat : switch (a.mBitsPerChannel, isFloat) { case (32, true): .pcmFormatFloat32; case (64, true): .pcmFormatFloat64; case (16, false): .pcmFormatInt16; case (32, false): .pcmFormatInt32; default: .otherFormat }
        // Of one channel nothing can be interleaved or not, and Apple's keeps what was said.
        (sampleRate, channelCount, isInterleaved, channelLayout) = (a.mSampleRate, a.mChannelsPerFrame, !isApart, l)
        a.mReserved = 0
        look = a
    }
    private static func plain(_ f: AVAudioCommonFormat, _ rate: Double, _ n: AVAudioChannelCount, _ woven: Bool) -> AudioStreamBasicDescription {
        let b = UInt32(f.bytes) * (woven ? n : 1)
        return AudioStreamBasicDescription(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: (f == .pcmFormatInt16 || f == .pcmFormatInt32 ? kAudioFormatFlagIsSignedInteger : kAudioFormatFlagIsFloat) | kAudioFormatFlagIsPacked | (woven ? 0 : kAudioFormatFlagIsNonInterleaved), mBytesPerPacket: b, mFramesPerPacket: 1, mBytesPerFrame: b, mChannelsPerFrame: n, mBitsPerChannel: UInt32(f.bytes * 8), mReserved: 0)
    }
    public convenience init?(commonFormat f: AVAudioCommonFormat, sampleRate r: Double, channels n: AVAudioChannelCount, interleaved woven: Bool) { guard n > 0, r > 0, f != .otherFormat else { return nil }; self.init(Self.plain(f, r, n, woven), nil) }
    public convenience init(commonFormat f: AVAudioCommonFormat, sampleRate r: Double, interleaved woven: Bool, channelLayout l: AVAudioChannelLayout) { self.init(Self.plain(f, r, l.channelCount, woven), l) }
    public convenience init?(standardFormatWithSampleRate r: Double, channels n: AVAudioChannelCount) { guard n > 0, r > 0 else { return nil }; self.init(Self.plain(.pcmFormatFloat32, r, n, false), nil) }
    public convenience init(standardFormatWithSampleRate r: Double, channelLayout l: AVAudioChannelLayout) { self.init(Self.plain(.pcmFormatFloat32, r, l.channelCount, false), l) }
    public convenience init?(streamDescription p: UnsafePointer<AudioStreamBasicDescription>) { guard p.pointee.mSampleRate > 0, p.pointee.mChannelsPerFrame > 0 else { return nil }; self.init(p.pointee, nil) }
    public convenience init?(streamDescription p: UnsafePointer<AudioStreamBasicDescription>, channelLayout l: AVAudioChannelLayout?) { guard p.pointee.mSampleRate > 0, p.pointee.mChannelsPerFrame > 0 else { return nil }; self.init(p.pointee, l) }
    public convenience init(cmAudioFormatDescription d: CMAudioFormatDescription) { self.init(CMAudioFormatDescriptionGetStreamBasicDescription(d)!.pointee, nil) }
    public convenience init?(settings s: [String: Any]) {
        func number(_ k: String) -> Int? { (s[k] as? NSNumber)?.intValue }
        guard let id = number(AVFormatIDKey), let rate = (s[AVSampleRateKey] as? NSNumber)?.doubleValue, let n = number(AVNumberOfChannelsKey), rate > 0, n > 0 else { return nil }
        var a = AudioStreamBasicDescription(mSampleRate: rate, mFormatID: AudioFormatID(id), mFormatFlags: 0, mBytesPerPacket: 0, mFramesPerPacket: 0, mBytesPerFrame: 0, mChannelsPerFrame: UInt32(n), mBitsPerChannel: 0, mReserved: 0)
        if a.mFormatID == kAudioFormatLinearPCM {
            let bits = number(AVLinearPCMBitDepthKey) ?? 16, apart = number(AVLinearPCMIsNonInterleaved) == 1
            a.mFormatFlags = (number(AVLinearPCMIsFloatKey) == 1 ? kAudioFormatFlagIsFloat : kAudioFormatFlagIsSignedInteger) | kAudioFormatFlagIsPacked | (number(AVLinearPCMIsBigEndianKey) == 1 ? kAudioFormatFlagIsBigEndian : 0) | (apart ? kAudioFormatFlagIsNonInterleaved : 0)
            (a.mBitsPerChannel, a.mBytesPerFrame, a.mFramesPerPacket) = (UInt32(bits), UInt32(bits / 8 * (apart ? 1 : n)), 1)
            a.mBytesPerPacket = a.mBytesPerFrame
        } else if a.mFormatID == kAudioFormatMPEG4AAC { a.mFramesPerPacket = 1024 }
        self.init(a, nil)
    }
    open var isStandard: Bool { commonFormat == .pcmFormatFloat32 && !isInterleaved }
    open var settings: [String: Any] {
        var s: [String: Any] = [AVFormatIDKey: Int(look.mFormatID), AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: Int(channelCount)]
        if look.mFormatID == kAudioFormatLinearPCM { s.merge([AVLinearPCMBitDepthKey: Int(look.mBitsPerChannel), AVLinearPCMIsFloatKey: look.mFormatFlags & kAudioFormatFlagIsFloat != 0, AVLinearPCMIsBigEndianKey: look.mFormatFlags & kAudioFormatFlagIsBigEndian != 0, AVLinearPCMIsNonInterleaved: !isInterleaved] as [String: Any]) { $1 } }
        return s
    }
    // It lies where a pointer to it stays good as long as the format does.
    private lazy var lies: UnsafeMutablePointer<AudioStreamBasicDescription> = { let p = UnsafeMutablePointer<AudioStreamBasicDescription>.allocate(capacity: 1); p.initialize(to: look); return p }()
    private var isLying = false
    open var streamDescription: UnsafePointer<AudioStreamBasicDescription> { isLying = true; return UnsafePointer(lies) }
    deinit { if isLying { lies.deallocate() } }
    open var formatDescription: CMAudioFormatDescription {
        var a = look, out: CMFormatDescription?
        _ = CMAudioFormatDescriptionCreate(allocator: nil, asbd: &a, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &out)
        return out!
    }
    open override var description: String { "<AVAudioFormat 0x\(String(UInt(bitPattern: ObjectIdentifier(self).hashValue), radix: 16)): \(channelCount < 10 ? " " : "")\(channelCount) ch, \(String(repeating: " ", count: max(0, 6 - String(Int(sampleRate)).count)))\(Int(sampleRate)) Hz, \(commonFormat.word)\(channelCount < 2 ? "" : isInterleaved ? ", interleaved" : ", deinterleaved")>" }
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? AVAudioFormat else { return false }; return look == o.look && channelLayout == o.channelLayout }
    open override var hash: Int { sampleRate.hashValue }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(sampleRate, forKey: "rate"); c.encode(Int(channelCount), forKey: "channels"); c.encode(Int(commonFormat.rawValue), forKey: "common"); c.encode(isInterleaved, forKey: "interleaved") }
    public required convenience init?(coder c: NSCoder) { self.init(commonFormat: AVAudioCommonFormat(rawValue: UInt(c.decodeInteger(forKey: "common"))) ?? .pcmFormatFloat32, sampleRate: c.decodeDouble(forKey: "rate"), channels: AVAudioChannelCount(c.decodeInteger(forKey: "channels")), interleaved: c.decodeBool(forKey: "interleaved")) }
}
/// Which channel stands where
open class AVAudioChannelLayout: NSObject, @unchecked Sendable {
    public let layoutTag: AudioChannelLayoutTag
    public init?(layoutTag t: AudioChannelLayoutTag) { guard t & 0xFFFF > 0 else { return nil }; layoutTag = t }
    public init(layout p: UnsafePointer<AudioChannelLayout>) { layoutTag = p.pointee.mChannelLayoutTag }
    open var channelCount: AVAudioChannelCount { layoutTag & 0xFFFF }
    open override func isEqual(_ o: Any?) -> Bool { (o as? AVAudioChannelLayout)?.layoutTag == layoutTag }
    open override var hash: Int { Int(layoutTag) }
}
open class AVAudioBuffer: NSObject, @unchecked Sendable {
    public let format: AVAudioFormat
    init(_ f: AVAudioFormat) { format = f }
    open var mutableAudioBufferList: UnsafeMutablePointer<AudioBufferList> { unready("the list of this buffer of sound") }
    public var audioBufferList: UnsafePointer<AudioBufferList> { UnsafePointer(mutableAudioBufferList) }
}
open class AVAudioPCMBuffer: AVAudioBuffer, NSCopying, @unchecked Sendable {
    public let frameCapacity: AVAudioFrameCount
    public var frameLength: AVAudioFrameCount = 0 { didSet { if frameLength > frameCapacity { _raise(sounds, "required condition is false: frameLength <= _imp->_frameCapacity") }; size() } }
    private let memory: UnsafeMutableRawPointer?, channels: UnsafeMutablePointer<UnsafeMutableRawPointer>, list: UnsafeMutableAudioBufferListPointer
    private var away: ((UnsafePointer<AudioBufferList>) -> Void)?
    public init?(pcmFormat f: AVAudioFormat, frameCapacity n: AVAudioFrameCount) {
        guard f.look.mFormatID == kAudioFormatLinearPCM else { _raise(sounds, "required condition is false: isPCMFormat") }
        frameCapacity = n
        let each = Int(n) * Int(f.look.mBytesPerFrame), count = f.isInterleaved ? 1 : Int(f.channelCount), wide = Int(f.look.mBitsPerChannel / 8)
        let m = UnsafeMutableRawPointer.allocate(byteCount: max(16, each * count), alignment: 16)
        m.initializeMemory(as: UInt8.self, repeating: 0, count: max(16, each * count))
        memory = m
        channels = .allocate(capacity: Int(f.channelCount))
        for c in 0..<Int(f.channelCount) { channels[c] = m + (f.isInterleaved ? c * wide : c * each) }
        list = AudioBufferList.allocate(maximumBuffers: count)
        for c in 0..<count { list[c] = AudioBuffer(mNumberChannels: f.isInterleaved ? f.channelCount : 1, mDataByteSize: 0, mData: m + c * each) }
        super.init(f)
    }
    /// Over somebody else's samples, which are given back at its end
    public init?(pcmFormat f: AVAudioFormat, bufferListNoCopy l: UnsafePointer<AudioBufferList>, deallocator: ((UnsafePointer<AudioBufferList>) -> Void)? = nil) {
        let from = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: l)), wide = Int(f.look.mBitsPerChannel / 8)
        guard from.count == (f.isInterleaved ? 1 : Int(f.channelCount)), let first = from.first?.mData else { return nil }
        (memory, away, frameCapacity) = (nil, deallocator, from[0].mDataByteSize / max(1, f.look.mBytesPerFrame))
        channels = .allocate(capacity: Int(f.channelCount))
        for c in 0..<Int(f.channelCount) { channels[c] = f.isInterleaved ? first + c * wide : from[c].mData ?? first }
        list = AudioBufferList.allocate(maximumBuffers: from.count)
        for c in 0..<from.count { list[c] = from[c] }
        super.init(f)
        frameLength = frameCapacity
    }
    deinit { away?(UnsafePointer(list.unsafeMutablePointer)); memory?.deallocate(); channels.deallocate(); UnsafeMutableRawPointer(list.unsafeMutablePointer).deallocate() }
    private func size() { for c in 0..<list.count { list[c].mDataByteSize = frameLength * format.look.mBytesPerFrame } }
    public var stride: Int { format.isInterleaved ? Int(format.channelCount) : 1 }
    private func data<T>(_ t: T.Type, _ f: AVAudioCommonFormat) -> UnsafePointer<UnsafeMutablePointer<T>>? { format.commonFormat == f ? UnsafeRawPointer(channels).assumingMemoryBound(to: UnsafeMutablePointer<T>.self) : nil }
    public var floatChannelData: UnsafePointer<UnsafeMutablePointer<Float>>? { data(Float.self, .pcmFormatFloat32) }
    public var int16ChannelData: UnsafePointer<UnsafeMutablePointer<Int16>>? { data(Int16.self, .pcmFormatInt16) }
    public var int32ChannelData: UnsafePointer<UnsafeMutablePointer<Int32>>? { data(Int32.self, .pcmFormatInt32) }
    open override var mutableAudioBufferList: UnsafeMutablePointer<AudioBufferList> { list.unsafeMutablePointer }
    public func copy(with z: NSZone? = nil) -> Any {
        let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCapacity)!
        b.frameLength = frameLength
        for c in 0..<list.count { if let from = list[c].mData, let to = b.list[c].mData { to.copyMemory(from: from, byteCount: Int(list[c].mDataByteSize)) } }
        return b
    }

    // MARK: As numbers from -1 to 1

    func samples(_ c: Int, _ from: Int, _ n: Int) -> [Float] {
        let p = channels[c], s = stride
        return switch format.commonFormat {
        case .pcmFormatFloat32: { let p = p.assumingMemoryBound(to: Float.self); return s == 1 ? Array(UnsafeBufferPointer(start: p + from, count: n)) : (0..<n).map { p[(from + $0) * s] } }()
        case .pcmFormatFloat64: { let p = p.assumingMemoryBound(to: Double.self); return (0..<n).map { Float(p[(from + $0) * s]) } }()
        case .pcmFormatInt16: { let p = p.assumingMemoryBound(to: Int16.self); return (0..<n).map { Float(p[(from + $0) * s]) / 32768 } }()
        case .pcmFormatInt32: { let p = p.assumingMemoryBound(to: Int32.self); return (0..<n).map { Float(Double(p[(from + $0) * s]) / 2147483648) } }()
        case .otherFormat: unready("samples of a format that is none of the common ones")
        }
    }
    func put(_ v: [Float], _ c: Int, _ at: Int) {
        let p = channels[c], s = stride
        switch format.commonFormat {
        case .pcmFormatFloat32: let p = p.assumingMemoryBound(to: Float.self); for i in 0..<v.count { p[(at + i) * s] = v[i] }
        case .pcmFormatFloat64: let p = p.assumingMemoryBound(to: Double.self); for i in 0..<v.count { p[(at + i) * s] = Double(v[i]) }
        case .pcmFormatInt16: let p = p.assumingMemoryBound(to: Int16.self); for i in 0..<v.count { p[(at + i) * s] = Int16(max(-32768, min(32767, (v[i] * 32768).rounded()))) }
        case .pcmFormatInt32: let p = p.assumingMemoryBound(to: Int32.self); for i in 0..<v.count { p[(at + i) * s] = Int32(max(-2147483648, min(2147483647, (Double(v[i]) * 2147483648).rounded()))) }
        case .otherFormat: unready("samples of a format that is none of the common ones")
        }
    }
}
/// Packets of a sound that is packed. Nothing here packs or unpacks one.
open class AVAudioCompressedBuffer: AVAudioBuffer, @unchecked Sendable {
    public let packetCapacity: AVAudioPacketCount, maximumPacketSize: Int, data: UnsafeMutableRawPointer
    open var packetCount: AVAudioPacketCount = 0, byteLength: UInt32 = 0
    public let packetDescriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?
    public init(format f: AVAudioFormat, packetCapacity n: AVAudioPacketCount, maximumPacketSize size: Int) {
        (packetCapacity, maximumPacketSize) = (n, size)
        data = .allocate(byteCount: max(16, Int(n) * size), alignment: 16)
        data.initializeMemory(as: UInt8.self, repeating: 0, count: max(16, Int(n) * size))
        let d = UnsafeMutablePointer<AudioStreamPacketDescription>.allocate(capacity: max(1, Int(n)))
        d.initialize(repeating: AudioStreamPacketDescription(), count: max(1, Int(n)))
        packetDescriptions = d
        super.init(f)
    }
    deinit { data.deallocate(); packetDescriptions?.deallocate() }
    open var byteCapacity: UInt32 { UInt32(Int(packetCapacity) * maximumPacketSize) }
}
/// By what name Apple's raises where sound is asked for what can't be
let sounds = NSExceptionName("com.apple.coreaudio.avfaudio")
open class AVAudioTime: NSObject, @unchecked Sendable {
    public let hostTime: UInt64, isHostTimeValid: Bool, sampleTime: AVAudioFramePosition, isSampleTimeValid: Bool, sampleRate: Double
    public init(hostTime: UInt64) { (self.hostTime, isHostTimeValid, sampleTime, isSampleTimeValid, sampleRate) = (hostTime, true, 0, false, 0) }
    public init(sampleTime: AVAudioFramePosition, atRate: Double) { (hostTime, isHostTimeValid, self.sampleTime, isSampleTimeValid, sampleRate) = (0, false, sampleTime, true, atRate) }
    public init(hostTime: UInt64, sampleTime: AVAudioFramePosition, atRate: Double) { (self.hostTime, isHostTimeValid, self.sampleTime, isSampleTimeValid, sampleRate) = (hostTime, true, sampleTime, true, atRate) }
    public convenience init(audioTimeStamp p: UnsafePointer<AudioTimeStamp>, sampleRate r: Double) { self.init(hostTime: p.pointee.mHostTime, sampleTime: AVAudioFramePosition(p.pointee.mSampleTime), atRate: r) }
    open var audioTimeStamp: AudioTimeStamp { var t = AudioTimeStamp(); (t.mSampleTime, t.mHostTime) = (Double(sampleTime), hostTime); t.mFlags = (isSampleTimeValid ? .sampleTimeValid : AudioTimeStampFlags()).union(isHostTimeValid ? .hostTimeValid : []); return t }
    /// What it lacks of the two, by another time that has both
    open func extrapolateTime(fromAnchor a: AVAudioTime) -> AVAudioTime? {
        guard a.isHostTimeValid, a.isSampleTimeValid else { return nil }
        if isHostTimeValid { return AVAudioTime(hostTime: hostTime, sampleTime: a.sampleTime + AVAudioFramePosition(((Self.seconds(forHostTime: hostTime) - Self.seconds(forHostTime: a.hostTime)) * a.sampleRate).rounded()), atRate: a.sampleRate) }
        guard isSampleTimeValid, sampleRate == a.sampleRate else { return nil }
        return AVAudioTime(hostTime: Self.hostTime(forSeconds: Self.seconds(forHostTime: a.hostTime) + Double(sampleTime - a.sampleTime) / sampleRate), sampleTime: sampleTime, atRate: sampleRate)
    }
    public class func seconds(forHostTime t: UInt64) -> TimeInterval { Double(t) / 1e9 }
    public class func hostTime(forSeconds s: TimeInterval) -> UInt64 { UInt64(max(0, s) * 1e9) }
}

// MARK: The session

public let AVAudioSessionInterruptionTypeKey = "AVAudioSessionInterruptionTypeKey", AVAudioSessionInterruptionOptionKey = "AVAudioSessionInterruptionOptionKey", AVAudioSessionInterruptionReasonKey = "AVAudioSessionInterruptionReasonKey", AVAudioSessionRouteChangeReasonKey = "AVAudioSessionRouteChangeReasonKey", AVAudioSessionRouteChangePreviousRouteKey = "AVAudioSessionRouteChangePreviousRouteKey"
public final class AVAudioSessionPortDescription: NSObject, @unchecked Sendable { public let portType: AVAudioSession.Port, portName: String, uid: String; init(_ t: AVAudioSession.Port, _ n: String) { (portType, portName, uid) = (t, n, n) } }
public final class AVAudioSessionRouteDescription: NSObject, @unchecked Sendable { public let inputs: [AVAudioSessionPortDescription], outputs: [AVAudioSessionPortDescription]; init(_ i: [AVAudioSessionPortDescription], _ o: [AVAudioSessionPortDescription]) { (inputs, outputs) = (i, o) } }
public final class AVAudioSession: NSObject, @unchecked Sendable {
    @_foreign public struct Category: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let ambient = Self(rawValue: "AVAudioSessionCategoryAmbient"), soloAmbient = Self(rawValue: "AVAudioSessionCategorySoloAmbient"), playback = Self(rawValue: "AVAudioSessionCategoryPlayback"), record = Self(rawValue: "AVAudioSessionCategoryRecord"), playAndRecord = Self(rawValue: "AVAudioSessionCategoryPlayAndRecord"), multiRoute = Self(rawValue: "AVAudioSessionCategoryMultiRoute") }
    @_foreign public struct Mode: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let `default` = Self(rawValue: "AVAudioSessionModeDefault"), voiceChat = Self(rawValue: "AVAudioSessionModeVoiceChat"), videoChat = Self(rawValue: "AVAudioSessionModeVideoChat"), moviePlayback = Self(rawValue: "AVAudioSessionModeMoviePlayback"), measurement = Self(rawValue: "AVAudioSessionModeMeasurement"), spokenAudio = Self(rawValue: "AVAudioSessionModeSpokenAudio"), videoRecording = Self(rawValue: "AVAudioSessionModeVideoRecording") }
    @_foreign public struct CategoryOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let mixWithOthers = Self(rawValue: 1), duckOthers = Self(rawValue: 2), allowBluetoothHFP = Self(rawValue: 4), allowBluetooth = Self(rawValue: 4), defaultToSpeaker = Self(rawValue: 8), interruptSpokenAudioAndMixWithOthers = Self(rawValue: 17), allowBluetoothA2DP = Self(rawValue: 32), allowAirPlay = Self(rawValue: 64) }
    @_foreign public struct SetActiveOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let notifyOthersOnDeactivation = Self(rawValue: 1) }
    @_foreign public struct InterruptionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let shouldResume = Self(rawValue: 1) }
    @_foreign public enum InterruptionType: UInt, Sendable { case ended, began }
    @_foreign public enum RouteChangeReason: UInt, Sendable { case unknown, newDeviceAvailable, oldDeviceUnavailable, categoryChange, override, wakeFromSleep = 6, noSuitableRouteForCategory, routeConfigurationChange }
    @_foreign public enum PortOverride: UInt, Sendable { case none, speaker = 0x73706B72 }
    @_foreign public enum RecordPermission: UInt, Sendable { case undetermined = 0x756E6474, denied = 0x64656E79, granted = 0x67726E74 }
    @_foreign public struct Port: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let builtInMic = Self(rawValue: "MicrophoneBuiltIn"), headsetMic = Self(rawValue: "MicrophoneWired"), builtInSpeaker = Self(rawValue: "Speaker"), builtInReceiver = Self(rawValue: "Receiver"), headphones = Self(rawValue: "Headphones"), bluetoothA2DP = Self(rawValue: "BluetoothA2DPOutput"), bluetoothHFP = Self(rawValue: "BluetoothHFP"), bluetoothLE = Self(rawValue: "BluetoothLE"), airPlay = Self(rawValue: "AirPlay"), carAudio = Self(rawValue: "CarAudio"), HDMI = Self(rawValue: "HDMIOutput"), lineOut = Self(rawValue: "LineOut"), usbAudio = Self(rawValue: "USBAudio") }
    public var recordPermission: RecordPermission { switch AVAudioApplication.shared.recordPermission { case .undetermined: .undetermined; case .denied: .denied; case .granted: .granted } }
    public func requestRecordPermission(_ f: @escaping (Bool) -> Void) { AVAudioApplication.requestRecordPermission(completionHandler: f) }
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
    public enum recordPermission: Int, Sendable { case undetermined = 0x756E6474, denied = 0x64656E79, granted = 0x67726E74 }
    public static let shared = AVAudioApplication()
    /// What the person says when asked. A test sets it.
    nonisolated(unsafe) public static var answer = recordPermission.granted
    public var recordPermission: recordPermission { switch _Permissions.status("microphone") { case .undetermined: .undetermined; case .denied: .denied; case .granted: .granted } }
    @discardableResult public class func requestRecordPermission() async -> Bool { await withCheckedContinuation { c in requestRecordPermission { c.resume(returning: $0) } } }
    public class func requestRecordPermission(completionHandler f: @escaping (Bool) -> Void) { _Permissions.ask("microphone", "Allow “%@” to access your microphone?", reason: "NSMicrophoneUsageDescription", otherwise: answer == .granted, f) }
    public private(set) var isInputMuted = false
    public func setInputMuted(_ m: Bool) throws { isInputMuted = m }
}
