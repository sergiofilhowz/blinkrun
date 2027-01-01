import Foundation
import Native

/// Where Swift hands over to Kova. Under `blinkrun ios` both are in one program and `ask` is a call. For a program that runs by itself
/// it is another one beside it, `paint` of packages/ios, which stays open as long as the app runs.
public enum Painter {
    public enum Request: UInt32 { case paint = 1, png = 2, decode, encodePNG, encodeJPEG, header, frames, outlines }
    private static let lock = NSRecursiveLock()
    nonisolated(unsafe) private static var program: (to: Int32, from: Int32)?

    /// The answer to a request, or nil and why in `problem`.
    static func ask(_ request: Request, _ body: [UInt8], problem: inout String) -> [UInt8]? {
        lock.withLock {
            if let (good, answer) = _native_host(Int(request.rawValue), body) {
                if good { return answer }
                problem = String(decoding: answer, as: UTF8.self)
                return nil
            }
            let ends = program ?? start()
            program = ends
            send(ends.to, four(request.rawValue) + four(UInt32(body.count)))
            send(ends.to, body)
            let head = read(ends.from, 8), answer = read(ends.from, Int(number(head, 4)))
            if number(head, 0) == 0 { return answer }
            problem = String(decoding: answer, as: UTF8.self)
            return nil
        }
    }
    private static func send(_ file: Int32, _ bytes: [UInt8]) {
        var sent = 0
        while sent < bytes.count {
            let n = bytes.withUnsafeBytes { _native_write(file, $0.baseAddress! + sent, bytes.count - sent) }
            if n <= 0 { fatalError("the painter ended") }
            sent += n
        }
    }
    private static func read(_ file: Int32, _ count: Int) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: count), got = 0
        while got < count {
            let n = out.withUnsafeMutableBytes { _native_read(file, $0.baseAddress! + got, count - got) }
            if n <= 0 { fatalError("the painter ended") }
            got += n
        }
        return out
    }
    /// Two pipes and a process of its own, by the kernel's calls: pipe2, fork, dup2 and execve.
    private static func start() -> (to: Int32, from: Int32) {
        let beside = (CommandLine.arguments.first.map { URL(fileURLWithPath: $0) } ?? Bundle.main.bundleURL).deletingLastPathComponent().appendingPathComponent("paint").path
        let place = ProcessInfo.processInfo.environment["BLINKRUN_IOS_PAINT"] ?? beside
        guard FileManager.default.isExecutableFile(atPath: place) else { unready("pixels without the painter: `kova build --release` in packages/ios makes it, and it belongs beside the app or in BLINKRUN_IOS_PAINT") }
        var to: [Int32] = [0, 0], from: [Int32] = [0, 0]
        let made = to.withUnsafeMutableBytes { _native_call(293, Int(bitPattern: $0.baseAddress!), 0o2000000) } | from.withUnsafeMutableBytes { _native_call(293, Int(bitPattern: $0.baseAddress!), 0o2000000) }
        guard made >= 0 else { unready("pixels: no pipe to the painter") }
        let path = [UInt8](place.utf8) + [0], word = [UInt8]("--serve".utf8) + [0]
        path.withUnsafeBytes { path in
            word.withUnsafeBytes { word in
                let words = [Int(bitPattern: path.baseAddress!), Int(bitPattern: word.baseAddress!), 0], none = [0]
                words.withUnsafeBytes { words in
                    none.withUnsafeBytes { none in
                        guard _native_call(57) == 0 else { return }
                        _ = _native_call(33, Int(to[0]), 0)
                        _ = _native_call(33, Int(from[1]), 1)
                        _ = _native_call(59, words.loadUnaligned(fromByteOffset: 0, as: Int.self), Int(bitPattern: words.baseAddress!), Int(bitPattern: none.baseAddress!))
                        _native_exit(127)
                    }
                }
            }
        }
        _ = _native_call(3, Int(to[0]))
        _ = _native_call(3, Int(from[1]))
        return (to[1], from[0])
    }
    static func four(_ x: UInt32) -> [UInt8] { [UInt8(truncatingIfNeeded: x), UInt8(truncatingIfNeeded: x >> 8), UInt8(truncatingIfNeeded: x >> 16), UInt8(truncatingIfNeeded: x >> 24)] }
    static func number(_ b: [UInt8], _ at: Int) -> UInt32 { UInt32(b[at]) | UInt32(b[at + 1]) << 8 | UInt32(b[at + 2]) << 16 | UInt32(b[at + 3]) << 24 }

    // MARK: Fonts and pictures that the painter has

    nonisolated(unsafe) private static var numbers: [String: UInt32] = [:], hasFonts: Set<UInt32> = [], hasImages: Set<UInt32> = [], gone: [UInt32] = [], last: UInt32 = 0
    static func number(_ font: String) -> UInt32 { lock.withLock { if let n = numbers[font] { return n }; let n = UInt32(numbers.count + 1); numbers[font] = n; return n } }
    static func nextImage() -> UInt32 { lock.withLock { last += 1; return last } }
    static func forget(_ image: UInt32) { lock.withLock { if hasImages.remove(image) != nil { gone.append(image) } } }

    static func paint(_ list: DisplayList, _ width: Int, _ height: Int, _ scale: CGFloat, _ opaque: Bool, _ request: Request = .paint) -> [UInt8] {
        // The pixels of a picture may themselves have to be painted first.
        for i in list.images.values where i.encoded == nil { _ = i.pixels }
        return lock.withLock {
            let fonts = list.fonts.filter { !hasFonts.contains($0.key) }, images = list.images.filter { !hasImages.contains($0.key) }
            let bytes = list.bytes(width, height, scale: scale, opaque: opaque, bringing: (fonts, images), forgetting: gone)
            gone = []
            hasFonts.formUnion(fonts.keys)
            hasImages.formUnion(images.keys)
            var problem = ""
            guard let out = ask(request, bytes, problem: &problem) else { unready("the painter: \(problem)") }
            return request == .paint ? Array(out.dropFirst(8)) : out
        }
    }

    // MARK: Files of pictures

    /// Its size as it lies there, how it is to be turned (1 for not at all), and how many pictures follow each other.
    public static func header(_ file: Data) -> (width: Int, height: Int, orientation: Int, frames: Int)? {
        var problem = ""
        guard let a = ask(.header, [UInt8](file), problem: &problem) else { return nil }
        return (Int(number(a, 0)), Int(number(a, 4)), Int(number(a, 8)), Int(number(a, 12)))
    }
    static func decode(_ file: Data) -> (width: Int, height: Int, pixels: [UInt8])? {
        var problem = ""
        guard let a = ask(.decode, [UInt8](file), problem: &problem) else { return nil }
        return (Int(number(a, 0)), Int(number(a, 4)), Array(a[8...]))
    }
    /// Every picture of a file that moves, with how long it stands in seconds.
    public static func frames(_ file: Data) -> [(image: CGImage, seconds: Double)] {
        var problem = ""
        guard let a = ask(.frames, [UInt8](file), problem: &problem) else { return [] }
        var out: [(CGImage, Double)] = [], at = 4
        for _ in 0..<number(a, 0) {
            let (ms, w, h) = (number(a, at), Int(number(a, at + 4)), Int(number(a, at + 8)))
            out.append((CGImage(rgba: Array(a[(at + 12)..<(at + 12 + 4 * w * h)]), width: w, height: h), Double(ms) / 1000))
            at += 12 + 4 * w * h
        }
        return out
    }
    public static func png(_ i: CGImage) -> Data { var problem = ""; return Data(ask(.encodePNG, four(UInt32(i.width)) + four(UInt32(i.height)) + i.pixels, problem: &problem) ?? unready("a PNG: \(problem)")) }
    /// `quality` from 0 to 1.
    public static func jpeg(_ i: CGImage, _ quality: CGFloat) -> Data { var problem = ""; return Data(ask(.encodeJPEG, four(UInt32((max(0, min(1, quality)) * 100).rounded())) + four(UInt32(i.width)) + four(UInt32(i.height)) + i.pixels, problem: &problem) ?? unready("a JPEG: \(problem)")) }
}
