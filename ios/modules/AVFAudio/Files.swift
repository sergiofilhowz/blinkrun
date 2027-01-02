@_spi(Modules) import AudioToolbox
import Foundation

// Files of sound that aren't packed are read and written by the sample. Of a packed one only its length is known.

open class AVAudioFile: NSObject, @unchecked Sendable {
    public let url: URL, fileFormat: AVAudioFormat, processingFormat: AVAudioFormat
    private enum Way { case reads(Data, Plain?), writes(FileHandle, Plain, String), silent(AVAudioRecorder.Blank) }
    private let way: Way
    open private(set) var length: AVAudioFramePosition
    open var framePosition: AVAudioFramePosition = 0
    open private(set) var isOpen = true

    public convenience init(forReading u: URL) throws { try self.init(forReading: u, commonFormat: .pcmFormatFloat32, interleaved: false) }
    public init(forReading u: URL, commonFormat f: AVAudioCommonFormat, interleaved woven: Bool) throws {
        guard let d = try? Data(contentsOf: u, options: .mappedIfSafe) else { throw Self.wrong(2003334207, "ExtAudioFileOpenURL") }
        url = u
        if let p = Plain.find(d) {
            var l = p.look
            fileFormat = withUnsafePointer(to: &l) { AVAudioFormat(streamDescription: $0)! }
            (way, length) = (.reads(d, p), AVAudioFramePosition(p.frames))
        } else {
            guard let t = (try? Film.read(FilmPieces(d)))?.tracks.first(where: { !$0.isPicture }), t.isKnown, let l = t.format.flatMap({ CMAudioFormatDescriptionGetStreamBasicDescription($0) }), let f = AVAudioFormat(streamDescription: l) else { throw Self.wrong(1954115647, "ExtAudioFileOpenURL") }
            fileFormat = f
            (way, length) = (.reads(d, nil), AVAudioFramePosition((t.duration.seconds * l.pointee.mSampleRate).rounded()))
        }
        processingFormat = AVAudioFormat(commonFormat: f, sampleRate: fileFormat.sampleRate, channels: fileFormat.channelCount, interleaved: woven)!
    }
    public convenience init(forWriting u: URL, settings s: [String: Any]) throws { try self.init(forWriting: u, settings: s, commonFormat: .pcmFormatFloat32, interleaved: false) }
    public init(forWriting u: URL, settings s: [String: Any], commonFormat f: AVAudioCommonFormat, interleaved woven: Bool) throws {
        guard let asked = AVAudioFormat(settings: s.merging([AVFormatIDKey: s[AVFormatIDKey] ?? kAudioFormatLinearPCM]) { $1 }) else { throw Self.wrong(1718449215, "ExtAudioFileCreateWithURL") }
        let end = u.pathExtension.lowercased(), kind = end == "aif" || end == "aiff" ? "aiff" : end == "caf" ? "caf" : "wav"
        (url, length) = (u, 0)
        var l = asked.look
        if l.mFormatID == kAudioFormatLinearPCM {
            // A file's samples are interleaved, and each kind of file has its order of bytes.
            l.mFormatFlags &= ~(kAudioFormatFlagIsNonInterleaved | (kind == "wav" ? kAudioFormatFlagIsBigEndian : 0))
            if kind == "aiff" { l.mFormatFlags |= kAudioFormatFlagIsBigEndian }
            l.mBytesPerFrame = l.mBitsPerChannel / 8 * l.mChannelsPerFrame
            l.mBytesPerPacket = l.mBytesPerFrame
            let p = Plain(look: l, at: 0, frames: 0)
            guard FileManager.default.createFile(atPath: u.path, contents: p.head(kind, 0)), let h = try? FileHandle(forWritingTo: u) else { throw Self.wrong(-54, "ExtAudioFileCreateWithURL") }
            h.seekToEndOfFile()
            way = .writes(h, p, kind)
        } else {
            guard let b = AVAudioRecorder.Blank(u, asked), b.write(0) else { throw Self.wrong(1718449215, "ExtAudioFileCreateWithURL") }
            way = .silent(b)
        }
        fileFormat = withUnsafePointer(to: &l) { AVAudioFormat(streamDescription: $0)! }
        processingFormat = AVAudioFormat(commonFormat: f, sampleRate: l.mSampleRate, channels: l.mChannelsPerFrame, interleaved: woven)!
    }
    deinit { close() }
    static func wrong(_ code: Int, _ call: String) -> NSError { NSError(domain: "com.apple.coreaudio.avfaudio", code: code, userInfo: ["failed call": "\(call)"]) }

    /// How long it is stands in its head, and is put right at its end.
    open func close() {
        guard isOpen else { return }
        isOpen = false
        switch way {
        case .writes(let h, let p, let kind): h.seek(toFileOffset: 0); h.write(p.head(kind, Int(length))); h.closeFile()
        case .silent(let b): _ = b.write(Int(length))
        case .reads: break
        }
    }
    open func read(into b: AVAudioPCMBuffer) throws { try read(into: b, frameCount: b.frameCapacity) }
    open func read(into b: AVAudioPCMBuffer, frameCount n: AVAudioFrameCount) throws {
        guard b.format == processingFormat else { _raise(sounds, "required condition is false: buffer.format == _processingFormat") }
        guard case .reads(let d, let p) = way else { throw Self.wrong(-38, "ExtAudioFileRead") }
        let n = min(Int(n), Int(b.frameCapacity), Int(length - framePosition))
        b.frameLength = 0
        guard n > 0 else { throw Self.wrong(-39, "ExtAudioFileRead") }
        b.frameLength = AVAudioFrameCount(n)
        for (c, v) in samples(d, p, Int(framePosition), n).enumerated() { b.put(v, c, 0) }
        framePosition += AVAudioFramePosition(n)
    }
    private func samples(_ d: Data, _ p: Plain?, _ from: Int, _ n: Int) -> [[Float]] {
        guard let p else { unready("the samples of a file of sound that is packed: \(url.pathExtension)") }
        return (0..<Int(fileFormat.channelCount)).map { p.read(d, $0, from, n) }
    }
    /// For a player, which doesn't go along the file's own place
    func samples(_ from: Int, _ n: Int) -> [[Float]] { guard case .reads(let d, let p) = way else { return [] }; return samples(d, p, from, n) }
    open func write(from b: AVAudioPCMBuffer) throws {
        guard b.format == processingFormat else { _raise(sounds, "required condition is false: buffer.format == _processingFormat") }
        guard isOpen else { throw Self.wrong(-38, "ExtAudioFileWrite") }
        let n = Int(b.frameLength), all = (0..<Int(b.format.channelCount)).map { b.samples($0, 0, n) }
        switch way {
        case .reads: throw Self.wrong(-61, "ExtAudioFileWrite")
        case .writes(let h, let p, _): h.write(p.write(all))
        case .silent: if all.contains(where: { $0.contains { $0 != 0 } }) { _noted("nothing here packs sound: \(url.lastPathComponent) is as long as it should be, and silent") }
        }
        length += AVAudioFramePosition(n)
        framePosition = length
    }
}

// MARK: From one format into another

@_foreign public enum AVAudioConverterInputStatus: Int, Sendable { case haveData, noDataNow, endOfStream }
@_foreign public enum AVAudioConverterOutputStatus: Int, Sendable { case haveData, inputRanDry, endOfStream, error }
@_foreign public enum AVAudioConverterPrimeMethod: Int, Sendable { case pre, normal, none }
@_foreign public struct AVAudioConverterPrimeInfo: Sendable { public var leadingFrames: AVAudioFrameCount = 0, trailingFrames: AVAudioFrameCount = 0; public init() {}; public init(leadingFrames: AVAudioFrameCount, trailingFrames: AVAudioFrameCount) { (self.leadingFrames, self.trailingFrames) = (leadingFrames, trailingFrames) } }
public let AVSampleRateConverterAlgorithm_Normal = "AVSampleRateConverterAlgorithm_Normal", AVSampleRateConverterAlgorithm_Mastering = "AVSampleRateConverterAlgorithm_Mastering", AVSampleRateConverterAlgorithm_MinimumPhase = "AVSampleRateConverterAlgorithm_MinimumPhase"

open class AVAudioConverter: NSObject, @unchecked Sendable {
    public typealias InputBlock = (AVAudioPacketCount, UnsafeMutablePointer<AVAudioConverterInputStatus>) -> AVAudioBuffer?
    public let inputFormat: AVAudioFormat, outputFormat: AVAudioFormat
    open var sampleRateConverterQuality = 64, sampleRateConverterAlgorithm: String? = AVSampleRateConverterAlgorithm_Normal, downmix = false, dither = false, primeMethod = AVAudioConverterPrimeMethod.normal, primeInfo = AVAudioConverterPrimeInfo(), magicCookie: Data?
    open var bitRate = 0, bitRateStrategy: String?, maximumOutputPacketSize = 0, contentSource = -1
    open var channelMap: [NSNumber]
    private var pace: Pace, isOver = false
    public init?(from: AVAudioFormat, to: AVAudioFormat) {
        guard from.look.mFormatID == kAudioFormatLinearPCM || to.look.mFormatID == kAudioFormatLinearPCM else { return nil }
        (inputFormat, outputFormat, pace) = (from, to, Pace(from.sampleRate / to.sampleRate, Int(from.channelCount)))
        channelMap = (0..<Int(to.channelCount)).map { NSNumber(value: $0 < Int(from.channelCount) ? $0 : from.channelCount == 1 ? 0 : -1) }
    }
    open func reset() { (pace, isOver) = (Pace(inputFormat.sampleRate / outputFormat.sampleRate, Int(inputFormat.channelCount)), false) }
    /// Two channels into one leave the second away, unless they are to be mixed.
    private func mapped(_ w: [[Float]]) -> [[Float]] { downmix ? fitted(w, Int(outputFormat.channelCount)) : channelMap.map { let c = $0.intValue; return w.indices.contains(c) ? w[c] : [Float](repeating: 0, count: w[0].count) } }
    private func plain() { if inputFormat.look.mFormatID != kAudioFormatLinearPCM || outputFormat.look.mFormatID != kAudioFormatLinearPCM { unready("a sound that is packed or unpacked: AVAudioConverter") as Void } }

    /// All at once, where the samples a second stay the same
    open func convert(to b: AVAudioPCMBuffer, from a: AVAudioPCMBuffer) throws {
        plain()
        guard inputFormat.sampleRate == outputFormat.sampleRate else { throw AVAudioFile.wrong(-50, "AudioConverterConvertComplexBuffer") }
        guard b.frameCapacity >= a.frameLength else { throw AVAudioFile.wrong(-50, "AudioConverterConvertComplexBuffer") }
        b.frameLength = a.frameLength
        for (c, v) in mapped((0..<Int(a.format.channelCount)).map { a.samples($0, 0, Int(a.frameLength)) }).enumerated() { b.put(v, c, 0) }
    }
    @discardableResult open func convert(to out: AVAudioBuffer, error: NSErrorPointer = nil, withInputFrom give: InputBlock) -> AVAudioConverterOutputStatus {
        plain()
        guard let out = out as? AVAudioPCMBuffer else { unready("a sound that is packed: AVAudioConverter") }
        out.frameLength = 0
        var made = 0
        let most = Int(out.frameCapacity)
        while true {
            let need = isOver ? 0 : pace.need(most - made)
            if need == 0 {
                let w = mapped(pace.take(most - made)), n = w.first?.count ?? 0
                for (c, v) in w.enumerated() { out.put(v, c, made) }
                made += n
                out.frameLength = AVAudioFrameCount(made)
                return made > 0 ? .haveData : .endOfStream
            }
            var status = AVAudioConverterInputStatus.haveData
            let more = give(AVAudioPacketCount(need), &status) as? AVAudioPCMBuffer
            if let more, more.frameLength > 0, status == .haveData { pace.add((0..<Int(more.format.channelCount)).map { more.samples($0, 0, Int(more.frameLength)) }); continue }
            if status == .endOfStream { pace.end(); isOver = true; continue }
            let w = mapped(pace.take(min(most - made, pace.ready)))
            for (c, v) in w.enumerated() { out.put(v, c, made) }
            made += w.first?.count ?? 0
            out.frameLength = AVAudioFrameCount(made)
            return .inputRanDry
        }
    }
}
extension Pace { var ready: Int { has } }
