import Foundation

// Files of sound that aren't packed are read and written by the sample: WAV, AIFF and CAF.

/// Where the samples of a file lie, and how each is written down
@_spi(Modules) public struct Plain {
    public var look: AudioStreamBasicDescription, at: Int, frames: Int
    public init(look: AudioStreamBasicDescription, at: Int, frames: Int) { (self.look, self.at, self.frames) = (look, at, frames) }
    private var bits: Int { Int(look.mBitsPerChannel) }
    private var isBig: Bool { look.mFormatFlags & kAudioFormatFlagIsBigEndian != 0 }
    private var isFloat: Bool { look.mFormatFlags & kAudioFormatFlagIsFloat != 0 }

    public static func find(_ d: Data) -> Plain? {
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
    public func read(_ d: Data, _ c: Int, _ from: Int, _ n: Int) -> [Float] {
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
    public func write(_ all: [[Float]]) -> Data {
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
    public func head(_ kind: String, _ frames: Int) -> Data {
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

/// Another number of samples a second: each new one is what the old ones around it say together, and where there are fewer, nothing that is too high for them stays.
@_spi(Modules) public final class Pace {
    public let step: Double
    private var kept: [[Float]], place: Double, isOver = false
    private let reach: Int, narrow: Double
    public init(_ step: Double, _ channels: Int) {
        (self.step, narrow) = (step, min(1, 1 / step))
        reach = step == 1 ? 0 : Int((16 / narrow).rounded(.up))
        (kept, place) = (Array(repeating: Array(repeating: 0, count: reach), count: channels), Double(reach))
    }
    /// How many of the old ones are needed for so many new ones
    public func need(_ n: Int) -> Int { max(0, Int((place + Double(n - 1) * step).rounded(.down)) + reach + 1 - kept[0].count) }
    /// How many new ones there are, now that no more come
    private var left: Int { max(0, Int(((Double(kept[0].count - reach) - place) / step).rounded(.up))) }
    public func add(_ w: [[Float]]) { for c in 0..<kept.count { kept[c] += w[c] } }
    public func end() { guard !isOver else { return }; isOver = true; if reach > 0 { for c in 0..<kept.count { kept[c] += Array(repeating: 0, count: reach) } } }
    public var has: Int { left }
    public func take(_ n: Int) -> [[Float]] {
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
    public func skip(_ n: Int) -> Int {
        let need = need(n)
        place += Double(n) * step
        let gone = max(0, Int(place) - reach), count = kept[0].count + need - gone
        for c in 0..<kept.count { kept[c] = Array(repeating: 0, count: max(0, count)) }
        place -= Double(gone)
        return need
    }
}
/// The same sound in another number of channels: one is heard in all, more are heard together in one, and otherwise each stays in its place.
@_spi(Modules) public func fitted(_ w: [[Float]], _ n: Int) -> [[Float]] {
    if w.count == n { return w }
    if w.count == 1 { return Array(repeating: w[0], count: n) }
    if n == 1 { let f = 1 / Float(w.count); return [w[0].indices.map { i in w.reduce(0) { $0 + $1[i] } * f }] }
    return (0..<n).map { $0 < w.count ? w[$0] : [Float](repeating: 0, count: w[0].count) }
}

// MARK: A file that somebody else reads the bytes of

public let kAudioFileUnspecifiedError: OSStatus = 0x7768743F, kAudioFileUnsupportedFileTypeError: OSStatus = 0x7479703F, kAudioFileUnsupportedDataFormatError: OSStatus = 0x666D743F, kAudioFileUnsupportedPropertyError: OSStatus = 0x7074793F
public let kAudioFileFileNotFoundError: OSStatus = -43
public let kExtAudioFileError_InvalidProperty: OSStatus = -66561, kExtAudioFileError_NonPCMClientFormat: OSStatus = -66563
private final class Opened {
    let data: Data, plain: Plain
    var client: AudioStreamBasicDescription, pace: Pace, at = 0
    init(_ d: Data, _ p: Plain) { (data, plain, client, pace) = (d, p, p.look, Pace(1, Int(p.look.mChannelsPerFrame))) }
    func asks(_ f: AudioStreamBasicDescription) { (client, pace) = (f, Pace(plain.look.mSampleRate / f.mSampleRate, Int(f.mChannelsPerFrame))) }
    /// What comes next, as it is asked for: one list for each channel
    func next(_ n: Int) -> [[Float]] {
        while pace.has < n, at < plain.frames {
            let some = min(max(1, pace.need(n)), plain.frames - at)
            pace.add(fitted((0..<Int(plain.look.mChannelsPerFrame)).map { plain.read(data, $0, at, some) }, Int(client.mChannelsPerFrame)))
            at += some
        }
        if at == plain.frames { pace.end() }
        return pace.take(n)
    }
    static func of(_ p: OpaquePointer) -> Opened { Unmanaged<Opened>.fromOpaque(UnsafeRawPointer(p)).takeUnretainedValue() }
    var held: OpaquePointer { OpaquePointer(Unmanaged.passRetained(self).toOpaque()) }
    static func drop(_ p: OpaquePointer) { Unmanaged<Opened>.fromOpaque(UnsafeRawPointer(p)).release() }
}
/// Whether it begins as one that is packed: MP3, AAC, MPEG-4, FLAC or Ogg
private func isPacked(_ d: Data) -> Bool {
    let b = [UInt8](d.prefix(8))
    return ["ID3", "fLaC", "OggS", "caff"].contains { b.starts(with: $0.utf8) } || b.count == 8 && Array(b[4...]) == Array("ftyp".utf8) || b.count > 2 && b[0] == 0xFF && b[1] & 0xE0 == 0xE0 && (b[1] & 0xF6 == 0xF0 || b[1] & 6 != 0 && b[1] & 0x18 != 8 && b[2] >> 4 != 15 && b[2] & 12 != 12)
}
/// The file at a place, when it is one of sound that can be read
private func opened(_ at: CFURL) -> (of: Opened?, wrong: OSStatus) {
    guard let all = try? Data(contentsOf: at as URL) else { return (nil, kAudioFileFileNotFoundError) }
    guard let p = Plain.find(all) else { return (nil, isPacked(all) ? unready("reading a packed file of sound") : kAudioFileUnsupportedFileTypeError) }
    return (Opened(all, p), 0)
}
public func ExtAudioFileOpenURL(_ at: CFURL, _ out: UnsafeMutablePointer<ExtAudioFileRef?>) -> OSStatus { let o = opened(at); out.pointee = o.of?.held; return o.wrong }
public func AudioFileOpenWithCallbacks(_ on: UnsafeMutableRawPointer, _ read: AudioFile_ReadProc, _ write: AudioFile_WriteProc?, _ size: AudioFile_GetSizeProc, _ resize: AudioFile_SetSizeProc?, _ hint: AudioFileTypeID, _ out: UnsafeMutablePointer<AudioFileID?>) -> OSStatus {
    var all = Data(count: max(0, Int(size(on)))), at = 0
    while at < all.count {
        var got: UInt32 = 0
        let left = all.count - at, wrong = all.withUnsafeMutableBytes { read(on, Int64(at), UInt32(min(left, 1 << 20)), $0.baseAddress! + at, &got) }
        guard wrong == 0 else { return wrong }
        guard got > 0 else { break }
        at += Int(got)
    }
    all = all.prefix(at)
    guard let p = Plain.find(all) else { return isPacked(all) ? unready("reading a packed file of sound") : kAudioFileUnsupportedFileTypeError }
    out.pointee = Opened(all, p).held
    return 0
}
@discardableResult public func AudioFileClose(_ f: AudioFileID) -> OSStatus { Opened.drop(f); return 0 }
public func ExtAudioFileWrapAudioFileID(_ f: AudioFileID, _ writes: Bool, _ out: UnsafeMutablePointer<ExtAudioFileRef?>) -> OSStatus {
    if writes { return unready("writing a file of sound by its bytes") }
    let o = Opened.of(f)
    out.pointee = Opened(o.data, o.plain).held
    return 0
}
@discardableResult public func ExtAudioFileDispose(_ f: ExtAudioFileRef) -> OSStatus { Opened.drop(f); return 0 }
public func ExtAudioFileSetProperty(_ f: ExtAudioFileRef, _ p: UInt32, _ size: UInt32, _ v: UnsafeRawPointer) -> OSStatus {
    guard p == kExtAudioFileProperty_ClientDataFormat else { return unready("property \(p) of a file of sound") }
    let asked = v.load(as: AudioStreamBasicDescription.self)
    guard asked.mFormatID == kAudioFormatLinearPCM, asked.mChannelsPerFrame > 0, asked.mSampleRate > 0 else { return kExtAudioFileError_NonPCMClientFormat }
    Opened.of(f).asks(asked)
    return 0
}
public func ExtAudioFileGetProperty(_ f: ExtAudioFileRef, _ p: UInt32, _ size: UnsafeMutablePointer<UInt32>, _ v: UnsafeMutableRawPointer) -> OSStatus {
    let o = Opened.of(f)
    switch p {
    case kExtAudioFileProperty_ClientDataFormat: v.storeBytes(of: o.client, as: AudioStreamBasicDescription.self); size.pointee = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
    case kExtAudioFileProperty_FileDataFormat: v.storeBytes(of: o.plain.look, as: AudioStreamBasicDescription.self); size.pointee = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
    case kExtAudioFileProperty_FileLengthFrames: v.storeBytes(of: Int64(o.plain.frames), as: Int64.self); size.pointee = 8
    default: return unready("property \(p) of a file of sound")
    }
    return 0
}
public func ExtAudioFileRead(_ f: ExtAudioFileRef, _ frames: UnsafeMutablePointer<UInt32>, _ into: UnsafeMutablePointer<AudioBufferList>) -> OSStatus {
    let o = Opened.of(f), to = UnsafeMutableAudioBufferListPointer(into), isApart = o.client.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0
    let room = to.map { Int($0.mDataByteSize) / max(1, Int(o.client.mBytesPerFrame)) }.min() ?? 0
    let all = o.next(min(Int(frames.pointee), room)), how = Plain(look: o.client, at: 0, frames: 0)
    for i in 0..<to.count {
        let bytes = how.write(isApart ? [all[min(i, all.count - 1)]] : all)
        if let p = to[i].mData { bytes.withUnsafeBytes { if let b = $0.baseAddress { p.copyMemory(from: b, byteCount: bytes.count) } } }
        to[i].mDataByteSize = UInt32(bytes.count)
    }
    frames.pointee = UInt32(all.first?.count ?? 0)
    return 0
}
