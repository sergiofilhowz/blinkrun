import Foundation

// A player of files of sound goes along them by the clock, and nobody hears it; a recorder writes files that are as long as it ran, and
// hears nothing, as a simulator on a machine without a microphone.

@_foreign public enum AVAudioQuality: Int, Sendable { case min = 0, low = 0x20, medium = 0x40, high = 0x60, max = 0x7F }

private func wrong(_ code: Int) -> NSError { NSError(domain: NSOSStatusErrorDomain, code: code) }

/// A clock that stands, goes at some speed, and is set.
struct Going {
    private(set) var place = 0.0, since: Double?, speed = 1.0
    static var now: Double { ProcessInfo.processInfo.systemUptime }
    var at: Double { place + (since.map { (Self.now - $0) * speed } ?? 0) }
    var goes: Bool { since != nil }
    /// What was heard goes up in pieces of 1024 samples.
    var heard: Double { place + (since.map { ((Self.now - $0) / 0.0232).rounded(.down) * 0.0232 * speed } ?? 0) }
    mutating func set(_ p: Double) { place = p; if goes { since = Self.now } }
    mutating func go(_ s: Double = 1) { place = at; (since, speed) = (Self.now, s) }
    mutating func stop() { place = heard; since = nil }
}
func later(_ s: Double, _ f: @escaping () -> Void) -> Timer { let t = Timer(timeInterval: Swift.max(0.001, s), repeats: false) { _ in f() }; RunLoop.main.add(t, forMode: .common); return t }

// MARK: Player

@objc public protocol AVAudioPlayerDelegate: NSObjectProtocol {
    @objc optional func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool)
    @objc optional func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?)
}
open class AVAudioPlayer: NSObject, @unchecked Sendable {
    public weak var delegate: (any AVAudioPlayerDelegate)?
    public let url: URL?, data: Data?
    private let film: Film
    private var clock = Going(), ending: Timer?, left = 0
    open var volume: Float = 1, pan: Float = 0, enableRate = false, isMeteringEnabled = false, numberOfLoops = 0
    open var rate: Float = 1 { didSet { if clock.goes { clock.go(speed); wait() } } }
    private var speed: Double { enableRate ? Double(Swift.max(0.5, Swift.min(2, rate))) : 1 }

    public convenience init(contentsOf u: URL) throws { try self.init(contentsOf: u, fileTypeHint: nil) }
    public init(contentsOf u: URL, fileTypeHint: String?) throws {
        guard let d = try? Data(contentsOf: u, options: .mappedIfSafe) else { throw wrong(2003334207) }
        (url, data, film) = (u, nil, try Self.film(d))
        super.init()
    }
    public convenience init(data d: Data) throws { try self.init(data: d, fileTypeHint: nil) }
    public init(data d: Data, fileTypeHint: String?) throws { (url, data, film) = (nil, d, try Self.film(d)); super.init() }
    private static func film(_ d: Data) throws -> Film {
        guard !d.isEmpty else { throw wrong(-39) }
        guard let f = try? Film.read(FilmPieces(d)), f.tracks.contains(where: { !$0.isPicture }), f.isPlayable else { throw wrong(1954115647) }
        return f
    }
    private var look: AudioStreamBasicDescription? { film.tracks.first { !$0.isPicture }?.format.flatMap { CMAudioFormatDescriptionGetStreamBasicDescription($0)?.pointee } }
    open var duration: TimeInterval { film.duration.seconds }
    open var numberOfChannels: Int { Int(look?.mChannelsPerFrame ?? 0) }
    /// What it unpacks into, or what it has if it isn't packed
    open var format: AVAudioFormat {
        let l = look, isPlain = l?.mFormatID == kAudioFormatLinearPCM, isFloat = (l?.mFormatFlags ?? 0) & kAudioFormatFlagIsFloat != 0
        let kind: AVAudioCommonFormat = !isPlain ? .pcmFormatFloat32 : switch l!.mBitsPerChannel { case 16: .pcmFormatInt16; case 64: .pcmFormatFloat64; case 32 where !isFloat: .pcmFormatInt32; default: .pcmFormatFloat32 }
        return AVAudioFormat(commonFormat: kind, sampleRate: l?.mSampleRate ?? 44100, channels: l?.mChannelsPerFrame ?? 1, interleaved: isPlain)!
    }
    open var settings: [String: Any] {
        guard let l = look else { return [:] }
        var s: [String: Any] = [AVFormatIDKey: Int(l.mFormatID), AVSampleRateKey: Int(l.mSampleRate), AVNumberOfChannelsKey: numberOfChannels, AVAudioFileTypeKey: 0x57415645, AVEncoderBitRateKey: Int(film.tracks.first { !$0.isPicture }?.bits ?? 0)]
        if l.mFormatID == kAudioFormatLinearPCM { s.merge([AVLinearPCMBitDepthKey: Int(l.mBitsPerChannel), AVLinearPCMIsFloatKey: l.mFormatFlags & kAudioFormatFlagIsFloat != 0 ? 1 : 0, AVLinearPCMIsBigEndianKey: l.mFormatFlags & kAudioFormatFlagIsBigEndian != 0 ? 1 : 0, AVLinearPCMIsNonInterleaved: 0] as [String: Any]) { $1 } }
        return s
    }
    open var deviceCurrentTime: TimeInterval { Going.now }
    open var isPlaying: Bool { clock.goes }
    open var currentTime: TimeInterval { get { Swift.min(clock.heard, duration) } set { clock.set(Swift.max(0, newValue < duration ? newValue : 0)); if clock.goes { wait() } } }
    @discardableResult open func prepareToPlay() -> Bool { true }
    @discardableResult open func play() -> Bool {
        guard !clock.goes else { return true }
        _noted("sound isn't heard: a player goes along its file by the clock")
        left = numberOfLoops
        clock.go(speed)
        wait()
        return true
    }
    @discardableResult open func play(atTime t: TimeInterval) -> Bool { ending = later(t - Going.now) { [weak self] in _ = self?.play() }; return true }
    /// To the end of the file, or of the last time that it goes along it.
    private func wait() {
        ending?.invalidate()
        ending = later((duration - clock.at) / speed) { [weak self] in
            guard let self else { return }
            if left != 0 { left -= 1; clock.set(0); return wait() }
            clock.stop()
            clock.set(0)
            delegate?.audioPlayerDidFinishPlaying?(self, successfully: true)
        }
    }
    open func pause() { clock.stop(); ending?.invalidate() }
    /// It stays where it is, as when it pauses.
    open func stop() { pause() }
    open func setVolume(_ v: Float, fadeDuration: TimeInterval) { volume = v }
    /// As loud as silence, once somebody measured it
    private var level: Float = -160
    open func updateMeters() { if isMeteringEnabled, isPlaying { level = -120 } }
    open func averagePower(forChannel: Int) -> Float { level }
    open func peakPower(forChannel: Int) -> Float { level }
}

// MARK: Recorder

@objc public protocol AVAudioRecorderDelegate: NSObjectProtocol {
    @objc optional func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool)
    @objc optional func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: (any Error)?)
}
open class AVAudioRecorder: NSObject, @unchecked Sendable {
    public weak var delegate: (any AVAudioRecorderDelegate)?
    public let url: URL
    public private(set) var settings: [String: Any]
    private let kind: AudioFormatID, rate: Double, channels: Int
    private var clock = Going(), ending: Timer?, isOpen = false
    open var isMeteringEnabled = false

    public init(url u: URL, settings s: [String: Any]) throws {
        func number(_ k: String) -> Double? { (s[k] as? NSNumber)?.doubleValue }
        (url, kind, rate, channels) = (u, AudioFormatID(number(AVFormatIDKey) ?? Double(kAudioFormatLinearPCM)), number(AVSampleRateKey) ?? 48000, Int(number(AVNumberOfChannelsKey) ?? 1))
        isReal = u.path == "/dev/null" || FileManager.default.isWritableFile(atPath: u.deletingLastPathComponent().path)
        var all: [String: Any] = [AVFormatIDKey: Int(kind), AVSampleRateKey: Int(rate), AVNumberOfChannelsKey: channels, AVAudioFileTypeKey: switch u.pathExtension.lowercased() { case "caf": 0x63616666; case "wav": 0x42573634; case "m4a": 0x6D346166; case "aif", "aiff": 0x41494646; case let e: e.utf8.prefix(4).reduce(0) { $0 << 8 | Int($1) } }]
        if kind == kAudioFormatLinearPCM { for (k, v) in [AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: 0, AVLinearPCMIsBigEndianKey: 0, AVLinearPCMIsNonInterleaved: 0] { all[k] = number(k).map(Int.init) ?? v } }
        for k in s.keys where all[k] == nil && !k.hasPrefix("AVLinearPCM") { all[k] = s[k] }
        // Where there can't be a file, it has nothing to say, and can't begin.
        settings = isReal ? all : [:]
        super.init()
        guard rate > 0, (1...8).contains(channels), Self.known.contains(kind) else { throw wrong(1718449215) }
    }
    private let isReal: Bool
    private static let known: Set<AudioFormatID> = Set(["lpcm", "aac ", "aacl", "aace", "aach", "aacp", "aacf", "aacg", "alac", "ulaw", "alaw", "ima4", "ilbc", "opus", "flac"].map { $0.utf8.reduce(0) { $0 << 8 | UInt32($1) } })
    public convenience init(url u: URL, format f: AVAudioFormat) throws { try self.init(url: u, settings: f.settings) }
    open var format: AVAudioFormat { AVAudioFormat(standardFormatWithSampleRate: rate, channels: AVAudioChannelCount(channels))! }
    open var isRecording: Bool { clock.goes }
    open var currentTime: TimeInterval { clock.at }
    open var deviceCurrentTime: TimeInterval { Going.now }
    @discardableResult open func prepareToRecord() -> Bool { guard isReal else { return false }; if !isOpen { isOpen = true; clock = Going(); write(0) }; return true }
    @discardableResult open func record() -> Bool {
        guard !clock.goes else { return true }
        guard isReal else { return false }
        _noted("there is no microphone: what is recorded is silence")
        // Somebody is asked, and it goes on meanwhile.
        if AVAudioApplication.shared.recordPermission == .undetermined { AVAudioApplication.requestRecordPermission { _ in } }
        _ = prepareToRecord()
        clock.go()
        return true
    }
    @discardableResult open func record(forDuration s: TimeInterval) -> Bool { let on = record(); ending = later(s) { [weak self] in self?.stop() }; return on }
    @discardableResult open func record(atTime t: TimeInterval) -> Bool { ending = later(t - Going.now) { [weak self] in _ = self?.record() }; return true }
    @discardableResult open func record(atTime t: TimeInterval, forDuration s: TimeInterval) -> Bool { ending = later(t - Going.now) { [weak self] in _ = self?.record(forDuration: s) }; return true }
    open func pause() { clock.stop(); ending?.invalidate() }
    open func stop() {
        let wasOpen = isOpen
        if wasOpen { pause(); write(clock.at); (isOpen, clock) = (false, Going()) }
        RunLoop.main.perform(inModes: [.common]) { [self] in delegate?.audioRecorderDidFinishRecording?(self, successfully: wasOpen) }
    }
    @discardableResult open func deleteRecording() -> Bool { guard !clock.goes else { return false }; return (try? FileManager.default.removeItem(at: url)) != nil }
    open func updateMeters() {}
    open func averagePower(forChannel: Int) -> Float { -120 }
    open func peakPower(forChannel: Int) -> Float { -120 }

    private func write(_ seconds: Double) {
        guard url.path != "/dev/null" else { return }
        let frames = Int((seconds * rate).rounded())
        try? Silence(rate: rate, channels: channels, frames: frames, bits: (settings[AVLinearPCMBitDepthKey] as? NSNumber)?.intValue ?? 16, float: settings[AVLinearPCMIsFloatKey] as? Bool ?? false).file(kind, url.pathExtension.lowercased()).write(to: url)
    }
}

extension AVAudioRecorder {
    /// A file whose sound is packed, of which only the length is right
    struct Blank {
        let url: URL, format: AVAudioFormat
        init?(_ u: URL, _ f: AVAudioFormat) { guard known.contains(f.look.mFormatID), (1...8).contains(f.channelCount) else { return nil }; (url, format) = (u, f) }
        func write(_ frames: Int) -> Bool { (try? Silence(rate: format.sampleRate, channels: Int(format.channelCount), frames: frames, bits: 16, float: false).file(format.look.mFormatID, url.pathExtension.lowercased()).write(to: url)) != nil }
    }
}

/// A file that is so long, with nothing to hear in it.
private struct Silence {
    let rate: Double, channels: Int, frames: Int, bits: Int, float: Bool
    private func big(_ v: Int, _ n: Int = 4) -> Data { Data((0..<n).map { UInt8(truncatingIfNeeded: v >> (8 * (n - 1 - $0))) }) }
    private func little(_ v: Int, _ n: Int) -> Data { Data((0..<n).map { UInt8(truncatingIfNeeded: v >> (8 * $0)) }) }
    private func word(_ s: String) -> Data { Data(s.utf8) }
    func file(_ kind: AudioFormatID, _ end: String) -> Data {
        switch (kind, end) {
        case (kAudioFormatLinearPCM, "caf"): caf
        case (kAudioFormatLinearPCM, _): wave
        case (kAudioFormatMPEG4AAC, "caf"), (kAudioFormatMPEG4AAC, "aac"): unready("recording AAC into a file that isn't .m4a")
        case (kAudioFormatMPEG4AAC, _): mpeg4
        default: unready("recording in a format that is neither PCM nor AAC")
        }
    }
    private var sound: Data { Data(count: frames * channels * bits / 8) }
    private var wave: Data {
        let block = channels * bits / 8, d = sound
        // What is heard begins at 4096, as in a file that Apple's wrote.
        return word("RIFF") + little(4088 + d.count, 4) + word("WAVEJUNK") + little(28, 4) + Data(count: 28) + word("fmt ") + little(16, 4) + little(float ? 3 : 1, 2) + little(channels, 2) + little(Int(rate), 4) + little(Int(rate) * block, 4) + little(block, 2) + little(bits, 2) + word("FLLR") + little(4008, 4) + Data(count: 4008) + word("data") + little(d.count, 4) + d
    }
    private var caf: Data {
        let block = channels * bits / 8, d = sound
        return word("caff") + big(1, 2) + big(0, 2) + word("desc") + big(32, 8) + big(Int(rate.bitPattern), 8) + word("lpcm") + big(float ? 3 : 2) + big(block) + big(1) + big(channels) + big(bits) + word("free") + big(4016, 8) + Data(count: 4016) + word("data") + big(d.count + 4, 8) + big(0) + d
    }
    private func box(_ name: String, _ inner: Data...) -> Data { let all = inner.reduce(Data(), +); return big(8 + all.count) + word(name) + all }
    /// AAC in a film's file. A frame is 1024 samples; one that is silent is an empty one for each channel, or for two.
    private var mpeg4: Data {
        let one: [UInt8] = channels == 1 ? [0, 0, 0, 7] : [0x20, 0, 0, 0, 0, 0, 0x0E], count = (frames + 1023) / 1024
        let rates = [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350], index = rates.enumerated().min { abs($0.element - Int(rate)) < abs($1.element - Int(rate)) }!.offset
        let about = 2 << 11 | index << 7 | channels << 3, scale = Int(rate), same = big(0x10000) + big(0) + big(0) + big(0) + big(0x10000) + big(0) + big(0) + big(0) + big(0x40000000)
        let start = box("ftyp", word("M4A "), big(0), word("M4A mp42isom")), body = box("mdat", Data(repeatElement(one, count: count).joined()))
        let say = Data([3, 25, 0, 0, 0, 4, 17, 0x40, 0x15, 0, 0, 0]) + big(64000) + big(64000) + Data([5, 2]) + big(about, 2) + Data([6, 1, 2])
        let entry = box("mp4a", Data(count: 6), big(1, 2), Data(count: 8), big(channels, 2), big(16, 2), big(0), big(scale << 16), box("esds", big(0), say))
        let table = box("stbl", box("stsd", big(0), big(1), entry), box("stts", big(0), big(1), big(count), big(1024)), box("stsc", big(0), big(1), big(1), big(max(1, count)), big(1)), box("stsz", big(0), big(one.count), big(count)), box("stco", big(0), big(1), big(start.count + 8)))
        // Before anything is recorded it only says what it is.
        if frames == 0 { return start }
        let media = box("mdia", box("mdhd", big(0), big(0), big(0), big(scale), big(frames), big(0x55C40000)), box("hdlr", big(0), big(0), word("soun"), Data(count: 13)), box("minf", box("smhd", big(0), big(0)), box("dinf", box("dref", big(0), big(1), box("url ", big(1)))), table))
        let track = box("trak", box("tkhd", big(7), big(0), big(0), big(1), big(0), big(frames), Data(count: 8), big(0, 2), big(0, 2), big(0x0100, 2), big(0, 2), same, big(0), big(0)), media)
        return start + body + box("moov", box("mvhd", big(0), big(0), big(0), big(scale), big(frames), big(0x10000), big(0x0100, 2), Data(count: 10), same, Data(count: 24), big(2)), track)
    }
}
