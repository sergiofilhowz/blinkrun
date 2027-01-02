import Foundation

// Files of sound that aren't packed are read and written by the sample: WAV, AIFF and CAF. Of a packed one only its length is known.

/// Where the samples of a file lie, and how each is written down
struct Plain {
    var look: AudioStreamBasicDescription, at: Int, frames: Int
    private var bits: Int { Int(look.mBitsPerChannel) }
    private var isBig: Bool { look.mFormatFlags & kAudioFormatFlagIsBigEndian != 0 }
    private var isFloat: Bool { look.mFormatFlags & kAudioFormatFlagIsFloat != 0 }

    static func find(_ d: Data) -> Plain? {
        let b = [UInt8](d.prefix(12))
        func says(_ s: String, _ at: Int) -> Bool { b.count >= at + 4 && Array(b[at..<at + 4]) == Array(s.utf8) }
        func number(_ at: Int, _ n: Int, big: Bool) -> Int { guard at + n <= d.count else { return 0 }; let s = d.startIndex + at; return (0..<n).reduce(0) { $0 << 8 | Int(d[s + (big ? $1 : n - 1 - $1)]) } }
        func name(_ at: Int) -> String { String(decoding: d[(d.startIndex + at)..<(d.startIndex + min(d.count, at + 4))], as: UTF8.self) }
        func plain(_ rate: Double, _ n: Int, _ bits: Int, _ flags: AudioFormatFlags) -> AudioStreamBasicDescription {
            let one = UInt32((bits + 7) / 8 * n)
            return AudioStreamBasicDescription(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: flags | kAudioFormatFlagIsPacked, mBytesPerPacket: one, mFramesPerPacket: 1, mBytesPerFrame: one, mChannelsPerFrame: UInt32(n), mBitsPerChannel: UInt32(bits), mReserved: 0)
        }
        var look: AudioStreamBasicDescription?, at = 12
        if says("RIFF", 0), says("WAVE", 8) {
            while at + 8 <= d.count {
                let size = number(at + 4, 4, big: false)
                if name(at) == "fmt " {
                    let kind = number(at + 8, 2, big: false), bits = number(at + 22, 2, big: false), what = kind == 0xFFFE ? number(at + 32, 2, big: false) : kind
                    guard what == 1 || what == 3 else { return nil }
                    look = plain(Double(number(at + 12, 4, big: false)), number(at + 10, 2, big: false), bits, what == 3 ? kAudioFormatFlagIsFloat : bits > 8 ? kAudioFormatFlagIsSignedInteger : 0)
                }
                if name(at) == "data", let look { return Plain(look: look, at: at + 8, frames: min(size, d.count - at - 8) / max(1, Int(look.mBytesPerFrame))) }
                at += 8 + size + size % 2
            }
        } else if says("FORM", 0), says("AIFF", 8) || says("AIFC", 8) {
            while at + 8 <= d.count {
                let size = number(at + 4, 4, big: true)
                if name(at) == "COMM" {
                    let word = size >= 22 ? name(at + 26) : "NONE", bits = number(at + 14, 2, big: true)
                    guard ["NONE", "sowt", "twos", "fl32", "FL32"].contains(word) else { return nil }
                    let rate = Double(UInt64(truncatingIfNeeded: number(at + 18, 8, big: true))) * pow(2, Double((number(at + 16, 2, big: true) & 0x7FFF) - 16383 - 63))
                    look = plain(rate, number(at + 8, 2, big: true), bits, (word.lowercased() == "fl32" ? kAudioFormatFlagIsFloat : kAudioFormatFlagIsSignedInteger) | (word == "sowt" ? 0 : kAudioFormatFlagIsBigEndian))
                }
                if name(at) == "SSND", let look { return Plain(look: look, at: at + 16 + number(at + 8, 4, big: true), frames: max(0, min(size - 8, d.count - at - 16)) / max(1, Int(look.mBytesPerFrame))) }
                at += 8 + size + size % 2
            }
        } else if says("caff", 0) {
            at = 8
            while at + 12 <= d.count {
                let size = number(at + 4, 8, big: true), long = size < 0 ? d.count - at - 12 : size
                if name(at) == "desc" {
                    guard name(at + 20) == "lpcm" else { return nil }
                    let flags = number(at + 24, 4, big: true)
                    look = plain(Double(bitPattern: UInt64(bitPattern: Int64(number(at + 12, 8, big: true)))), number(at + 36, 4, big: true), number(at + 40, 4, big: true), (flags & 1 != 0 ? kAudioFormatFlagIsFloat : kAudioFormatFlagIsSignedInteger) | (flags & 2 != 0 ? 0 : kAudioFormatFlagIsBigEndian))
                }
                if name(at) == "data", let look { return Plain(look: look, at: at + 16, frames: (min(long, d.count - at - 12) - 4) / max(1, Int(look.mBytesPerFrame))) }
                at += 12 + long
            }
        }
        return nil
    }

    /// One channel's samples, as numbers from -1 to 1
    func read(_ d: Data, _ c: Int, _ from: Int, _ n: Int) -> [Float] {
        let wide = (bits + 7) / 8, step = Int(look.mBytesPerFrame), (isBig, isFloat, bits) = (isBig, isFloat, bits)
        return d.withUnsafeBytes { b in
            var out = [Float](repeating: 0, count: n), p = at + from * step + c * wide
            for i in 0..<n {
                var v: UInt64 = 0
                for k in 0..<wide { v = v << 8 | UInt64(b[p + (isBig ? k : wide - 1 - k)]) }
                if isFloat { out[i] = bits == 64 ? Float(Double(bitPattern: v)) : Float(bitPattern: UInt32(v)) }
                // Of eight bits WAV's have no sign.
                else if bits == 8 { out[i] = look.mFormatFlags & kAudioFormatFlagIsSignedInteger == 0 ? (Float(v) - 128) / 128 : Float(Int8(truncatingIfNeeded: v)) / 128 }
                else { out[i] = Float(Double(Int64(bitPattern: v << UInt64(64 - wide * 8))) / 9223372036854775808) }
                p += step
            }
            return out
        }
    }
    func write(_ all: [[Float]]) -> Data {
        let wide = (bits + 7) / 8, n = all.first?.count ?? 0, (isBig, isFloat, bits) = (isBig, isFloat, bits), signed = look.mFormatFlags & kAudioFormatFlagIsSignedInteger != 0
        var out = [UInt8](repeating: 0, count: n * wide * all.count), p = 0
        let most = pow(2, Double(wide * 8 - 1))
        for i in 0..<n {
            for c in 0..<all.count {
                let x = all[c][i]
                let v: UInt64 = isFloat ? (bits == 64 ? Double(x).bitPattern : UInt64(x.bitPattern)) : bits == 8 && !signed ? UInt64(max(0, min(255, (x * 128).rounded() + 128))) : UInt64(bitPattern: Int64(max(-most, min(most - 1, (Double(x) * most).rounded()))))
                for k in 0..<wide { out[p + (isBig ? wide - 1 - k : k)] = UInt8(truncatingIfNeeded: v >> UInt64(8 * k)) }
                p += wide
            }
        }
        return Data(out)
    }
    /// What stands before the samples of so many frames
    func head(_ kind: String, _ frames: Int) -> Data {
        func big(_ v: Int, _ n: Int = 4) -> Data { Data((0..<n).map { UInt8(truncatingIfNeeded: v >> (8 * (n - 1 - $0))) }) }
        func little(_ v: Int, _ n: Int = 4) -> Data { Data((0..<n).map { UInt8(truncatingIfNeeded: v >> (8 * $0)) }) }
        func word(_ s: String) -> Data { Data(s.utf8) }
        let size = frames * Int(look.mBytesPerFrame), n = Int(look.mChannelsPerFrame), rate = look.mSampleRate
        switch kind {
        case "caf":
            return word("caff") + big(1, 2) + big(0, 2) + word("desc") + big(32, 8) + big(Int(rate.bitPattern), 8) + word("lpcm") + big((isFloat ? 1 : 0) | (isBig ? 0 : 2)) + big(Int(look.mBytesPerFrame)) + big(1) + big(n) + big(bits) + word("free") + big(4016, 8) + Data(count: 4016) + word("data") + big(size + 4, 8) + big(0)
        case "aiff":
            let up = Int(rate.exponent), whole = UInt64(rate) << UInt64(63 - up)
            let look = big(n, 2) + big(frames) + big(bits, 2) + big(up + 16383, 2) + big(Int(bitPattern: UInt(whole)), 8)
            return word("FORM") + big(4 + 26 + 16 + size) + word("AIFFCOMM") + big(18) + look + word("SSND") + big(8 + size) + big(0) + big(0)
        default:
            // What is heard begins at 4096, as in a file that Apple's wrote.
            return word("RIFF") + little(4088 + size) + word("WAVEJUNK") + little(28) + Data(count: 28) + word("fmt ") + little(16) + little(isFloat ? 3 : 1, 2) + little(n, 2) + little(Int(rate)) + little(Int(rate) * Int(look.mBytesPerFrame)) + little(Int(look.mBytesPerFrame), 2) + little(bits, 2) + word("FLLR") + little(4008) + Data(count: 4008) + word("data") + little(size)
        }
    }
}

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

/// Another number of samples a second: each new one is what the old ones around it say together, and where there are fewer, nothing that is too high for them stays.
final class Pace {
    let step: Double
    private var kept: [[Float]], place: Double, isOver = false
    private let reach: Int, narrow: Double
    init(_ step: Double, _ channels: Int) {
        (self.step, narrow) = (step, min(1, 1 / step))
        reach = step == 1 ? 0 : Int((16 / narrow).rounded(.up))
        (kept, place) = (Array(repeating: Array(repeating: 0, count: reach), count: channels), Double(reach))
    }
    /// How many of the old ones are needed for so many new ones
    func need(_ n: Int) -> Int { max(0, Int((place + Double(n - 1) * step).rounded(.down)) + reach + 1 - kept[0].count) }
    /// How many new ones there are, now that no more come
    private var left: Int { max(0, Int(((Double(kept[0].count - reach) - place) / step).rounded(.up))) }
    func add(_ w: [[Float]]) { for c in 0..<kept.count { kept[c] += w[c] } }
    func end() { guard !isOver else { return }; isOver = true; if reach > 0 { for c in 0..<kept.count { kept[c] += Array(repeating: 0, count: reach) } } }
    var has: Int { left }
    func take(_ n: Int) -> [[Float]] {
        let n = min(n, left)
        var out = [[Float]](repeating: [Float](repeating: 0, count: n), count: kept.count)
        for c in 0..<kept.count {
            kept[c].withUnsafeBufferPointer { k in
                for i in 0..<n {
                    let at = place + Double(i) * step, mid = Int(at.rounded(.down)), part = at - Double(mid)
                    if reach == 0 { out[c][i] = k[mid]; continue }
                    if part == 0, narrow == 1 { out[c][i] = k[mid]; continue }
                    var sum = 0.0, all = 0.0
                    for j in (1 - reach)...reach {
                        let x = Double(j) - part, far = x / Double(reach)
                        guard abs(far) < 1, mid + j < k.count else { continue }
                        let y = x * narrow * .pi, w = (abs(y) < 1e-9 ? 1 : sin(y) / y) * (0.5 + 0.5 * cos(.pi * far))
                        sum += Double(k[mid + j]) * w
                        all += w
                    }
                    out[c][i] = Float(sum / all)
                }
            }
        }
        place += Double(n) * step
        let gone = max(0, min(Int(place) - reach, kept[0].count))
        if gone > 0 { for c in 0..<kept.count { kept[c].removeFirst(gone) }; place -= Double(gone) }
        return out
    }
    /// The same without any sound: how many of the old ones are gone when so many new ones are made
    func skip(_ n: Int) -> Int {
        let need = need(n)
        place += Double(n) * step
        let gone = max(0, Int(place) - reach), count = kept[0].count + need - gone
        for c in 0..<kept.count { kept[c] = Array(repeating: 0, count: max(0, count)) }
        place -= Double(gone)
        return need
    }
}
/// The same sound in another number of channels: one is heard in all, more are heard together in one, and otherwise each stays in its place.
func fitted(_ w: [[Float]], _ n: Int) -> [[Float]] {
    if w.count == n { return w }
    if w.count == 1 { return Array(repeating: w[0], count: n) }
    if n == 1 { let f = 1 / Float(w.count); return [w[0].indices.map { i in w.reduce(0) { $0 + $1[i] } * f }] }
    return (0..<n).map { $0 < w.count ? w[$0] : [Float](repeating: 0, count: w[0].count) }
}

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
