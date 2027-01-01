import Foundation

// What the files of films and sounds say of themselves: how long they are, and what is in them. Their headers tell; no picture and no sound
// is unpacked here.

/// The bytes of a film, wherever it is: a part is fetched when it is asked for.
final class FilmBytes: @unchecked Sendable {
    private let url: URL, loader: AVAssetResourceLoader
    private let lock = NSLock()
    private var size: Int?, first = Data()
    /// What a header usually fits in.
    private static let piece = 1 << 16
    init(_ u: URL, _ l: AVAssetResourceLoader) { (url, loader) = (u, l) }

    /// How many there are. Known once some were read.
    var count: Int { lock.withLock { size ?? 0 } }
    func part(_ at: Int, _ count: Int) async throws -> Data {
        if let d = lock.withLock({ size != nil && at + count <= first.count ? first.subdata(in: at..<at + count) : nil }) { return d }
        if lock.withLock({ size == nil }) {
            let d = try await fetch(0, Self.piece)
            lock.withLock { first = d }
            return try await part(at, count)
        }
        guard at < self.count else { return Data() }
        let d = at + count <= first.count ? first : Data()
        return d.isEmpty ? try await fetch(at, min(count, self.count - at)) : d.subdata(in: at..<at + count)
    }
    private func fetch(_ at: Int, _ count: Int) async throws -> Data {
        if url.isFileURL {
            guard let f = FileHandle(forReadingAtPath: url.path) else { throw NSError(domain: NSURLErrorDomain, code: NSURLErrorFileDoesNotExist, userInfo: [NSURLErrorKey: url]) }
            defer { try? f.close() }
            let all = try f.seekToEnd()
            lock.withLock { size = Int(all) }
            try f.seek(toOffset: UInt64(at))
            return try f.read(upToCount: count) ?? Data()
        }
        if ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
            var r = URLRequest(url: url)
            r.setValue("bytes=\(at)-\(at + count - 1)", forHTTPHeaderField: "Range")
            let (d, answer) = try await URLSession.shared.data(for: r), h = answer as! HTTPURLResponse
            switch h.statusCode {
            case 206:
                let all = (h.value(forHTTPHeaderField: "Content-Range") ?? "").split(separator: "/").last.flatMap { Int($0) }
                lock.withLock { size = all ?? at + d.count }
                return d
            case 200..<300:
                lock.withLock { size = d.count; first = d }
                return at < d.count ? d.subdata(in: at..<min(d.count, at + count)) : Data()
            case 404: throw NSError(domain: NSURLErrorDomain, code: NSURLErrorFileDoesNotExist, userInfo: [NSURLErrorKey: url])
            case 401, 403: throw NSError(domain: NSURLErrorDomain, code: NSURLErrorNoPermissionsToReadFile, userInfo: [NSURLErrorKey: url])
            default: throw NSError(domain: NSURLErrorDomain, code: NSURLErrorResourceUnavailable, userInfo: [NSURLErrorKey: url])
            }
        }
        // Any other address is the app's own: it is asked for the bytes.
        guard let d = loader.delegate else { throw URLError(.unsupportedURL) }
        let known = lock.withLock { size != nil }
        let ask = AVAssetResourceLoadingRequest(URLRequest(url: url), known ? nil : AVAssetResourceLoadingContentInformationRequest(), AVAssetResourceLoadingDataRequest(Int64(at), count, false))
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in
                ask.whenDone { e in if let e { c.resume(throwing: e) } else { c.resume() } }
                let queue = loader.delegateQueue ?? .main, loader = loader
                queue.async { if !d.resourceLoader(loader, shouldWaitForLoadingOfRequestedResource: ask) { ask.finishLoading(with: URLError(.unsupportedURL)) } }
            }
        } onCancel: {
            (loader.delegateQueue ?? .main).async { [loader] in d.resourceLoader(loader, didCancel: ask) }
            ask.cancel()
        }
        if let i = ask.contentInformationRequest { lock.withLock { size = Int(i.contentLength) } }
        return ask.dataRequest!.given
    }
}

/// What is known of a film without unpacking it.
struct Film: @unchecked Sendable {
    struct Track: @unchecked Sendable {
        var type = AVMediaType.audio, id: Int32 = 1, duration = CMTime.zero, size = CGSize.zero, turn = CGAffineTransform.identity
        var format: CMFormatDescription?, rate: Float = 0, bits: Float = 0
        /// Whether an iPhone has what unpacks it.
        var isKnown = true
    }
    var duration = CMTime.zero, tracks: [Track] = []
    var isPlayable: Bool { !tracks.isEmpty && tracks.allSatisfy(\.isKnown) }
    /// How large its picture is as it is shown.
    var size: CGSize {
        guard let t = tracks.first(where: { $0.type == .video }) else { return .zero }
        let r = CGRect(origin: .zero, size: t.size).applying(t.turn)
        return CGSize(width: abs(r.width), height: abs(r.height))
    }

    static func read(_ f: FilmBytes) async throws -> Film {
        let d = [UInt8](try await f.part(0, 64))
        func says(_ s: String, _ at: Int) -> Bool { d.count >= at + s.utf8.count && Array(d[at..<at + s.utf8.count]) == Array(s.utf8) }
        if says("RIFF", 0), says("WAVE", 8) { return try await wave(f) }
        if ["ftyp", "moov", "mdat", "wide", "free", "skip"].contains(where: { says($0, 4) }) { return try await movie(f) }
        if says("fLaC", 0) { return flac([UInt8](try await f.part(0, 64)), f.count) }
        if says("ID3", 0) || d.count > 2 && d[0] == 0xFF && d[1] & 0xE6 == 0xE2 { return try await layer3(f) }
        for (word, at, name) in [("FORM", 0, "AIFF"), ("caff", 0, "CAF"), ("#EXTM3U", 0, "HLS"), ("#!AMR", 0, "AMR")] where says(word, at) { unready("reading a film: \(name)") as Void }
        if d.count > 2, d[0] == 0xFF, d[1] & 0xF6 == 0xF0 { unready("reading a film: ADTS") as Void }
        throw AVError(.fileFormatNotRecognized)
    }
    static func sound(_ id: AudioFormatID, rate: Double, channels: Int, flags: UInt32 = 0, bits: Int = 0, frames: Int = 0) -> CMFormatDescription? {
        let one = id == kAudioFormatLinearPCM ? UInt32(channels * bits / 8) : 0
        var a = AudioStreamBasicDescription(mSampleRate: rate, mFormatID: id, mFormatFlags: flags, mBytesPerPacket: one, mFramesPerPacket: one > 0 ? 1 : UInt32(frames), mBytesPerFrame: one, mChannelsPerFrame: UInt32(channels), mBitsPerChannel: UInt32(bits), mReserved: 0)
        var out: CMFormatDescription?
        _ = CMAudioFormatDescriptionCreate(allocator: nil, asbd: &a, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &out)
        return out
    }

    // MARK: Sounds

    private static func wave(_ f: FilmBytes) async throws -> Film {
        func small(_ b: [UInt8], _ at: Int, _ n: Int) -> Int { (0..<n).reduce(0) { at + $1 < b.count ? $0 | Int(b[at + $1]) << (8 * $1) : $0 } }
        var at = 12, look: [UInt8] = []
        while at + 8 <= f.count {
            let h = [UInt8](try await f.part(at, 8)), size = small(h, 4, 4), name = String(decoding: h[0..<4], as: UTF8.self)
            if name == "fmt " { look = [UInt8](try await f.part(at + 8, min(size, 40))) }
            if name == "data", look.count >= 16 {
                var kind = small(look, 0, 2)
                if kind == 0xFFFE { kind = small(look, 24, 2) }
                let channels = small(look, 2, 2), rate = small(look, 4, 4), bytes = small(look, 8, 4), block = max(1, small(look, 12, 2)), bits = small(look, 14, 2)
                let there = min(size, f.count - at - 8), known = kind == 1 || kind == 3
                let t = known ? CMTime(value: Int64(there / block), timescale: Int32(rate)) : CMTime(value: Int64(there) * 1000 / Int64(max(1, bytes)), timescale: 1000)
                let flags = kind == 3 ? kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked : bits > 8 ? kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked : kAudioFormatFlagIsPacked
                var one = Track(duration: t, format: sound(kAudioFormatLinearPCM, rate: Double(rate), channels: channels, flags: flags, bits: bits), bits: Float(bytes * 8))
                // A-law and µ-law too; nothing else is usual in one.
                one.isKnown = known || kind == 6 || kind == 7
                return Film(duration: t, tracks: [one])
            }
            at += 8 + size + size % 2
        }
        throw AVError(.fileFailedToParse)
    }
    private static func flac(_ d: [UInt8], _ count: Int) -> Film {
        func bits(_ from: Int, _ n: Int) -> Int { (from..<from + n).reduce(0) { $0 << 1 | ($1 / 8 < d.count ? Int(d[$1 / 8] >> UInt8(7 - $1 % 8) & 1) : 0) } }
        // The first block comes after the mark and a head of four bytes; the rate is ten bytes into it.
        let at = (8 + 10) * 8, rate = bits(at, 20), all = bits(at + 28, 36), t = CMTime(value: Int64(all), timescale: Int32(max(1, rate)))
        return Film(duration: t, tracks: [Track(duration: t, format: sound(kAudioFormatFLAC, rate: Double(rate), channels: bits(at + 20, 3) + 1, frames: bits(8 * 8 + 16, 16)), bits: t.seconds > 0 ? Float(Double(count * 8) / t.seconds) : 0)])
    }
    private static func layer3(_ f: FilmBytes) async throws -> Film {
        var at = 0
        let head = [UInt8](try await f.part(0, 10))
        if head.count == 10, head[0] == 0x49 { at = 10 + (Int(head[6]) << 21 | Int(head[7]) << 14 | Int(head[8]) << 7 | Int(head[9])) }
        let d = [UInt8](try await f.part(at, 4096))
        var i = 0
        while i + 4 < d.count, !(d[i] == 0xFF && d[i + 1] & 0xE0 == 0xE0) { i += 1 }
        guard i + 4 < d.count else { throw AVError(.fileFormatNotRecognized) }
        let version = Int(d[i + 1] >> 3 & 3), layer = Int(d[i + 1] >> 1 & 3), rates = [44100, 48000, 32000], r = Int(d[i + 2] >> 2 & 3), b = Int(d[i + 2] >> 4)
        guard layer == 1, version != 1, r < 3, b > 0, b < 15 else { throw AVError(.fileFormatNotRecognized) }
        let whole = version == 3, rate = rates[r] / (whole ? 1 : version == 2 ? 2 : 4), one = d[i + 3] >> 6 == 3
        let speed = (whole ? [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320] : [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160])[b] * 1000, frames = whole ? 1152 : 576
        // Where the speed changes, a first frame without sound says how many there are.
        let mark = i + 4 + (whole ? one ? 17 : 32 : one ? 9 : 17)
        var t = CMTime(value: Int64(f.count - at - i) * 8 * 1000 / Int64(speed), timescale: 1000)
        if mark + 12 <= d.count, ["Xing", "Info"].contains(String(decoding: d[mark..<mark + 4], as: UTF8.self)), d[mark + 7] & 1 == 1 {
            t = CMTime(value: Int64(d[mark + 8]) << 24 | Int64(d[mark + 9]) << 16 | Int64(d[mark + 10]) << 8 | Int64(d[mark + 11]), timescale: Int32(rate))
            t.value *= Int64(frames)
        }
        return Film(duration: t, tracks: [Track(duration: t, format: sound(kAudioFormatMPEGLayer3, rate: Double(rate), channels: one ? 1 : 2, frames: frames), bits: Float(speed))])
    }

    // MARK: Films

    /// The boxes of a film: a size, a name of four letters, and what is in it.
    private struct Box {
        let all: [UInt8], range: Range<Int>
        func number(_ at: Int, _ n: Int) -> Int { (0..<n).reduce(0) { let i = range.lowerBound + at + $1; return $0 << 8 | (i < range.upperBound ? Int(all[i]) : 0) } }
        func name(_ at: Int) -> String { String(decoding: (0..<4).map { UInt8(number(at + $0, 1)) }, as: UTF8.self) }
        /// The inner ones, from so many bytes on.
        func inner(_ from: Int = 0) -> [(name: String, box: Box)] {
            var out: [(String, Box)] = [], at = from
            while at + 8 <= range.count {
                var size = number(at, 4), head = 8
                if size == 1 { (size, head) = (number(at + 8, 8), 16) }
                if size == 0 { size = range.count - at }
                guard size >= head, at + size <= range.count else { break }
                out.append((name(at + 4), Box(all: all, range: range.lowerBound + at + head..<range.lowerBound + at + size)))
                at += size
            }
            return out
        }
        func first(_ path: String...) -> Box? { path.reduce(self) { b, n in b?.inner().first { $0.name == n }?.box } }
    }
    private static func movie(_ f: FilmBytes) async throws -> Film {
        var at = 0
        while at + 8 <= f.count {
            let h = [UInt8](try await f.part(at, 16)), b = Box(all: h, range: 0..<h.count)
            var size = b.number(0, 4), head = 8
            if size == 1 { (size, head) = (b.number(8, 8), 16) }
            if size == 0 { size = f.count - at }
            guard size >= head else { break }
            if b.name(4) == "moov" {
                let d = [UInt8](try await f.part(at + head, size - head))
                return film(Box(all: d, range: 0..<d.count))
            }
            at += size
        }
        throw AVError(.fileFailedToParse)
    }
    private static func film(_ moov: Box) -> Film {
        /// How many a second, and how long, in a head that is longer from its first version on.
        func time(_ b: Box?) -> CMTime { guard let b else { return .zero }; let long = b.number(0, 1) == 1; return CMTime(value: Int64(b.number(long ? 24 : 16, long ? 8 : 4)), timescale: Int32(max(1, b.number(long ? 20 : 12, 4)))) }
        var out = Film(duration: time(moov.first("mvhd")))
        for (name, trak) in moov.inner() where name == "trak" {
            guard let media = trak.first("mdia"), let kind = media.first("hdlr")?.name(8), kind == "vide" || kind == "soun", let table = media.first("minf", "stbl") else { continue }
            var t = Track(type: kind == "vide" ? .video : .audio, duration: time(media.first("mdhd")))
            if let h = trak.first("tkhd") {
                let long = h.number(0, 1) == 1, m = long ? 52 : 40
                func fixed(_ at: Int) -> CGFloat { CGFloat(Int32(truncatingIfNeeded: h.number(at, 4))) / 65536 }
                t.id = Int32(h.number(long ? 20 : 12, 4))
                t.size = CGSize(width: fixed(m + 36), height: fixed(m + 40))
                t.turn = CGAffineTransform(a: fixed(m), b: fixed(m + 4), c: fixed(m + 12), d: fixed(m + 16), tx: fixed(m + 24), ty: fixed(m + 28))
            }
            let count = table.first("stts").map { s in (0..<min(s.number(4, 4), s.range.count / 8)).reduce(0) { $0 + s.number(8 + 8 * $1, 4) } } ?? 0
            let bytes = table.first("stsz").map { s in s.number(4, 4) > 0 ? s.number(4, 4) * s.number(8, 4) : (0..<min(s.number(8, 4), s.range.count / 4)).reduce(0) { $0 + s.number(12 + 4 * $1, 4) } } ?? 0
            if t.duration.seconds > 0 { t.bits = Float(Double(bytes * 8) / t.duration.seconds); if kind == "vide" { t.rate = Float(Double(count) / t.duration.seconds) } }
            if let (code, b) = table.first("stsd")?.inner(8).first {
                let four = code.utf8.reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
                if kind == "vide" {
                    t.format = CMFormatDescription(mediaType: kCMMediaType_Video, subtype: four, dimensions: CMVideoDimensions(width: Int32(b.number(24, 2)), height: Int32(b.number(26, 2))))
                    t.isKnown = ["avc1", "avc3", "hvc1", "hev1", "dvh1", "dvhe", "mp4v", "jpeg", "apcn", "apch", "apcs", "apco", "ap4h", "ap4x", "vp09", "av01"].contains(code)
                } else {
                    let ids: [String: AudioFormatID] = ["mp4a": kAudioFormatMPEG4AAC, ".mp3": kAudioFormatMPEGLayer3, "alac": kAudioFormatAppleLossless, "ac-3": kAudioFormatAC3, "fLaC": kAudioFormatFLAC, "Opus": kAudioFormatOpus, "lpcm": kAudioFormatLinearPCM, "sowt": kAudioFormatLinearPCM, "twos": kAudioFormatLinearPCM]
                    let rate = b.number(24, 4) >> 16, id = ids[code] ?? four
                    t.format = sound(id, rate: Double(rate > 0 ? rate : Int(t.duration.timescale)), channels: b.number(16, 2), bits: id == kAudioFormatLinearPCM ? b.number(18, 2) : 0, frames: code == "mp4a" ? 1024 : 0)
                    t.isKnown = ids[code] != nil || code == "ec-3"
                }
            }
            out.tracks.append(t)
        }
        return out
    }
}
