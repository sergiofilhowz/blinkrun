import Foundation
import Native

/// Where Swift hands over to Kova. Under `blinkrun ios` both are in one program and `ask` is a call. For a program that runs by itself
/// it is another one beside it, `paint` of packages/ios, which stays open as long as the app runs. The px of a picture stay with the painter,
/// under a number; what the requests are is in packages/ios/src/paint/answer.kova and screen.kova.
public enum Painter {
    enum Request: UInt32 { case paint = 1, decode = 3, encodePNG, encodeJPEG, header, frames, outlines, pixels, keep, forget, give, take, paintThere, shape, decodeSmaller, levels, symbol, zlib, show = 20, tell, clusters, rest, photo, encodePhoto, colours }
    /// Whether the painter sees this program's memory, so that an address is enough.
    static let isHere = _native_host(0, []) != nil
    /// The colours of a frame, for who has its memory: what is asked is in packages/ios/colours.c. False where the painter can't see it.
    @_spi(Modules) public static func colours(_ asked: [UInt64]) -> Bool {
        guard isHere else { return false }
        var problem = ""
        return ask(.colours, asked.withUnsafeBytes { Array($0) }, problem: &problem) != nil
    }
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

    nonisolated(unsafe) private static var numbers: [String: UInt32] = [:], hasFonts: Set<UInt32> = [], last: UInt32 = 0
    static func number(_ font: String) -> UInt32 { lock.withLock { if let n = numbers[font] { return n }; let n = UInt32(numbers.count + 1); numbers[font] = n; return n } }
    static func knows(_ font: UInt32) -> Bool { lock.withLock { hasFonts.contains(font) } }
    /// The first of so many numbers for pictures.
    static func nextImage(_ count: Int = 1) -> UInt32 { lock.withLock { last += UInt32(count); return last - UInt32(count) + 1 } }
    static func forget(_ image: UInt32) { _ = must(.forget, four(image)) }
    private static func must(_ request: Request, _ body: [UInt8]) -> [UInt8] {
        var problem = ""
        guard let out = ask(request, body, problem: &problem) else { unready("the painter: \(problem)") }
        return out
    }

    /// What the program has in itself about a symbol of the system's: how large it is (0), or how we draw it (1). Nothing when it has nothing.
    @_spi(Modules) public static func symbol(_ what: UInt8, _ name: String) -> [UInt8] { must(.symbol, [what] + Array(name.utf8)) }
    /// Paints it, and says under which number the picture is.
    static func paint(_ list: DisplayList, _ width: Int, _ height: Int, _ scale: CGFloat, _ opaque: Bool, as own: UInt32? = nil) -> UInt32 {
        let id = own ?? nextImage()
        send(list, width, height, scale, opaque, .paint, four(id))
        return id
    }
    /// Says something, as JSON, to whoever looks at the screen of `blinkrun ios run`.
    public static func tell(_ json: [UInt8]) { var problem = ""; _ = ask(.tell, json, problem: &problem) }
    static func show(_ list: DisplayList, _ width: Int, _ height: Int) { send(list, width, height, 1, true, .show, []) }
    /// Nothing changes on the screen for now: what the painter only kept for the next picture goes.
    @_spi(Modules) public static func rest() { _ = must(.rest, []) }
    private static func send(_ list: DisplayList, _ width: Int, _ height: Int, _ scale: CGFloat, _ opaque: Bool, _ request: Request, _ head: [UInt8]) {
        // A picture may itself have to be painted first.
        for i in list.images.values { i.bring() }
        lock.withLock {
            let fonts = list.fonts.filter { !hasFonts.contains($0.key) }
            hasFonts.formUnion(fonts.keys)
            _ = must(request, head + list.bytes(width, height, scale: scale, opaque: opaque, bringing: fonts))
        }
    }
    /// Where red, green, blue and the opacity are in the four bytes of a px, and what the opacity is to them.
    struct Packed { var order: (Int, Int, Int, Int), alpha: Alpha; enum Alpha: UInt32 { case multiplied, none, apart } }
    private static func address(_ p: UnsafeRawPointer) -> [UInt8] { let a = UInt(bitPattern: p); return four(UInt32(truncatingIfNeeded: a)) + four(UInt32(truncatingIfNeeded: a >> 32)) }
    private static func head(_ row: Int, _ k: Packed, _ p: UnsafeRawPointer) -> [UInt8] {
        four(UInt32(row)) + [UInt8(k.order.0), UInt8(k.order.1), UInt8(k.order.2), UInt8(k.order.3)] + four(k.alpha.rawValue) + address(p)
    }
    /// Paints it over the px that are at an address. Only where the painter is here.
    static func paint(_ list: DisplayList, over p: UnsafeMutableRawPointer, _ width: Int, _ height: Int, row: Int, _ k: Packed) {
        send(list, width, height, 1, false, .paintThere, head(row, k, p))
    }
    /// Has the painter keep px that lie in this program's memory.
    static func keep(_ id: UInt32, _ width: Int, _ height: Int, _ p: UnsafeRawPointer, row: Int, _ k: Packed) { _ = must(.take, four(id) + four(UInt32(width)) + four(UInt32(height)) + head(row, k, p)) }
    /// The same for those that have no gaps and are R G B A, multiplied by the opacity.
    static func keep(_ id: UInt32, _ width: Int, _ height: Int, _ px: [UInt8]) {
        if isHere { px.withUnsafeBytes { keep(id, width, height, $0.baseAddress!, row: width * 4, Packed(order: (0, 1, 2, 3), alpha: .multiplied)) } }
        else { _ = must(.keep, four(id) + four(UInt32(width)) + four(UInt32(height)) + px) }
    }
    /// A picture's px: R G B A, multiplied by the opacity, without gaps between the rows.
    static func pixels(_ id: UInt32, _ width: Int, _ height: Int) -> [UInt8] {
        guard isHere else { return must(.pixels, four(id)) }
        return [UInt8](unsafeUninitializedCapacity: width * height * 4) { to, made in
            _ = must(.give, four(id) + address(UnsafeRawPointer(to.baseAddress!)))
            made = width * height * 4
        }
    }

    // MARK: Files of pictures

    /// Its size as it lies there, how it is to be turned (1 for not at all), and how many pictures follow each other.
    public static func header(_ file: Data) -> (width: Int, height: Int, orientation: Int, frames: Int)? {
        var problem = ""
        guard let a = ask(.header, [UInt8](file), problem: &problem) else { return nil }
        return (Int(number(a, 0)), Int(number(a, 4)), Int(number(a, 8)), Int(number(a, 12)))
    }
    /// Has the painter keep the picture in a file; false when there is none.
    static func keep(_ id: UInt32, file: Data, times: Int = 1) -> Bool { var problem = ""; return ask(times == 1 ? .decode : .decodeSmaller, four(id) + (times == 1 ? [] : four(UInt32(times))) + [UInt8](file), problem: &problem) != nil }
    /// The same for one that is packed as H.265.
    static func keep(_ id: UInt32, photo: [UInt8]) -> Bool { var problem = ""; return ask(.photo, four(id) + photo, problem: &problem) != nil }
    /// Every picture of a file that moves, with how long it stands in seconds.
    public static func frames(_ file: Data) -> [(image: CGImage, seconds: Double)] {
        guard let count = header(file)?.frames else { return [] }
        let first = nextImage(max(count, 1))
        var problem = ""
        guard let a = ask(.frames, four(first) + [UInt8](file), problem: &problem) else { return [] }
        return (0..<Int(number(a, 0))).map { i in
            let at = 4 + 12 * i
            return (CGImage(painted: first + UInt32(i), width: Int(number(a, at + 4)), height: Int(number(a, at + 8))), Double(number(a, at)) / 1000)
        }
    }
    /// With an opacity for each px if the picture has one, even where all of it is whole.
    public static func png(_ i: CGImage, interlaced: Bool = false) -> Data { i.bring(); return Data(must(.encodePNG, four(i.listNumber) + four((interlaced ? 1 : 0) | (i.isClear ? 2 : 0)))) }
    /// How coarse light and colour are, row by row, each from 1 to 255.
    public static func jpeg(_ i: CGImage, light: [UInt8], color: [UInt8], halved: Bool, gray: Bool = false, steps: Bool = false) -> Data { i.bring(); return Data(must(.encodeJPEG, four(i.listNumber) + light + color + [gray ? 2 : halved ? 1 : 0, steps ? 1 : 0])) }
    /// A picture, or the tiles of one, as H.265: what holds for all of them, and each.
    public struct Tiles { public var config: [UInt8], pictures: [[UInt8]] }
    /// `step` is how coarse its colours are, from 0 to 51, and `alpha` the same of its opacity.
    public static func photo(_ i: CGImage, tile: Int, step: Int, alpha: Int?, gray: Bool) -> (colors: Tiles, alpha: Tiles?) {
        i.bring()
        let b = must(.encodePhoto, four(i.listNumber) + four(UInt32(tile)) + four(UInt32(step)) + four(alpha.map { UInt32($0) } ?? .max) + four(gray ? 1 : 0))
        var at = 0
        func word() -> Int { defer { at += 4 }; return Int(b[at]) | Int(b[at + 1]) << 8 | Int(b[at + 2]) << 16 | Int(b[at + 3]) << 24 }
        func part() -> [UInt8] { let n = word(); defer { at += n }; return Array(b[at..<at + n]) }
        func pack() -> Tiles? { let n = word(); return n == 0 ? nil : Tiles(config: part(), pictures: (0..<n).map { _ in part() }) }
        return (pack()!, pack())
    }
}
