import BlinkrunFoundation

/// Where Swift hands over to Kova. In the end both are in one program and `ask` is a call; until then it is a program of its own
/// beside the app, `paint` of packages/ios, which stays open as long as the app runs.
public enum Painter {
    public enum Request: UInt32 { case paint = 1, png = 2, decode, encodePNG, encodeJPEG, header, frames, outlines }
    private static let lock = NSRecursiveLock()
    nonisolated(unsafe) private static var program: (process: Process, to: FileHandle, from: FileHandle)?

    /// The answer to a request, or nil and why in `problem`.
    static func ask(_ request: Request, _ body: [UInt8], problem: inout String) -> [UInt8]? {
        lock.withLock {
            if program == nil { program = start() }
            let (_, to, from) = program!
            to.write(Data(four(request.rawValue) + four(UInt32(body.count))))
            to.write(Data(body))
            func read(_ count: Int) -> [UInt8] {
                var out = [UInt8]()
                out.reserveCapacity(count)
                while out.count < count { let part = from.readData(ofLength: count - out.count); if part.isEmpty { fatalError("the painter ended") }; out += part }
                return out
            }
            let head = read(8), answer = read(Int(number(head, 4)))
            if number(head, 0) == 0 { return answer }
            problem = String(decoding: answer, as: UTF8.self)
            return nil
        }
    }
    private static func start() -> (Process, FileHandle, FileHandle) {
        let beside = (CommandLine.arguments.first.map { URL(fileURLWithPath: $0) } ?? Bundle.main.bundleURL).deletingLastPathComponent().appendingPathComponent("paint").path
        let place = ProcessInfo.processInfo.environment["BLINKRUN_IOS_PAINT"] ?? beside
        guard FileManager.default.isExecutableFile(atPath: place) else { unready("pixels without the painter: `kova build --release` in packages/ios makes it, and it belongs beside the app or in BLINKRUN_IOS_PAINT") }
        let p = Process(), to = Pipe(), from = Pipe()
        (p.executableURL, p.arguments, p.standardInput, p.standardOutput) = (URL(fileURLWithPath: place), ["--serve"], to, from)
        do { try p.run() } catch { unready("pixels: \(place) doesn't start: \(error)") }
        return (p, to.fileHandleForWriting, from.fileHandleForReading)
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
