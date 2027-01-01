import Foundation
import UIKit

// The app under test: a process of its own, which whoever runs the tests opens when this one asks for it. The two talk through a
// socket: a line for each request, and an answer for each one. What the app does with them is in UIKit/AskedApp.swift.

@MainActor func _fail(_ why: String) { _XCTAutomationFail(why) }
/// Lets the test's own work go on for a while.
@MainActor func rest(_ seconds: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

@MainActor @preconcurrency public final class XCUIApplication: XCUIElement {
    public enum State: UInt, Sendable { case unknown, notRunning, runningBackgroundSuspended, runningBackground, runningForeground }
    public var launchArguments: [String] = [], launchEnvironment: [String: String] = [:]
    let bundle: String
    private let isOwn: Bool
    /// What the app calls itself
    var name: String { isOwn ? Bundle(path: ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"] ?? "")?.bundleIdentifier ?? bundle : bundle }
    /// What is open of each app: another object for the same app finds it here.
    private static var open: [String: Talk] = [:]
    private static let own = "the app under test"
    private var talk: Talk? { get { Self.open[bundle].flatMap { $0.isOver ? nil : $0 } } set { Self.open[bundle] = newValue } }

    public override init() { (bundle, isOwn) = (Self.own, true); super.init() }
    public init(bundleIdentifier b: String) {
        let own = Bundle(path: ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"] ?? "")?.bundleIdentifier == b
        (bundle, isOwn) = (own ? Self.own : b, own)
        super.init()
    }

    // MARK: Its life

    public func launch() {
        guard isOwn else { unready("another app than the one under test: \(bundle)") }
        terminate()
        do { talk = try Talk(launchArguments, launchEnvironment) } catch { _fail("Failed to launch the app: \(error)") }
        if XCUIDevice.shared.isSet { XCUIDevice.shared.tell() }
        settle()
    }
    public func terminate() { talk?.end(); talk = nil }
    public func activate() { if talk == nil { launch() } else { _ = talk?.ask("back"); settle() } }
    public var state: State {
        guard isOwn else { return .notRunning }
        guard let talk else { return .notRunning }
        switch talk.ask("state").map({ String(decoding: $0, as: UTF8.self) }) {
        case "0", "1": return .runningForeground
        case "2": return .runningBackground
        default: return .notRunning
        }
    }
    @discardableResult public func wait(for s: State, timeout: TimeInterval) -> Bool {
        let end = ProcessInfo.processInfo.systemUptime + timeout
        while state != s { if ProcessInfo.processInfo.systemUptime >= end { return false }; rest(0.05) }
        return true
    }
    public func open(_ url: URL) { if talk == nil { launch() }; _ = talk?.ask("open \(url.absoluteString)"); settle() }
    public func performAccessibilityAudit(for: Any? = nil, _ handler: ((Any) throws -> Bool)? = nil) throws { unready("an accessibility audit") }
    public static func _askAll(_ s: String) { for t in open.values where !t.isOver { _ = t.ask(s) } }

    // MARK: What is asked of it

    private static var looks = 0
    /// All that it says of itself now.
    func look() -> Seen? {
        guard isOwn else { return nil }
        guard let told = talk?.ask("see") else { return nil }
        Self.looks += 1
        var root: Seen?, above: [Seen] = [], at = 0
        for line in told.split(separator: 0x1E) {
            let w = line.split(separator: 0x1F, omittingEmptySubsequences: false).map { String(decoding: $0, as: UTF8.self) }
            guard w.count == 12, let depth = Int(w[0]), let type = UInt(w[1]), let marks = Int(w[2]) else { continue }
            let s = Seen(Self.looks, at)
            at += 1
            s.elementType = ElementType(rawValue: type) ?? .other
            (s.isEnabled, s.isSelected, s.hasFocus) = (marks & 1 != 0, marks & 2 != 0, marks & 4 != 0)
            func n(_ i: Int) -> CGFloat { CGFloat(Double(w[i]) ?? 0) }
            s.frame = CGRect(x: n(3), y: n(4), width: n(5), height: n(6))
            (s.identifier, s.label, s.title) = (w[7], w[8], w[9])
            switch w[10].first { case "s": s.value = String(w[10].dropFirst()); case "n": s.value = Int(w[10].dropFirst()) ?? 0; default: break }
            s.placeholderValue = w[11].isEmpty ? nil : String(w[11].dropFirst())
            if s.value == nil, let hint = s.placeholderValue { (s.value, s.isHollow) = (hint, true) }
            above.removeLast(max(0, above.count - depth))
            if let up = above.last { up.kids.append(s); s.up = up } else if root == nil { root = s; s.pid = talk!.pid }
            s.isMain = s.elementType == .window && root?.kids.count == 1
            above.append(s)
        }
        return root
    }
    /// Waits until nothing moves in it any more.
    func settle() { _ = talk?.ask("rest") }
    private func words(_ s: String) -> [Double]? { talk?.ask(s).map { String(decoding: $0, as: UTF8.self).split(separator: " ").compactMap { Double($0) } } }
    /// Where a finger gets hold of it, or nil where something else is over it.
    func hit(_ s: Seen) -> CGPoint? { words("hit \(s.at)").flatMap { $0.count == 2 ? CGPoint(x: $0[0], y: $0[1]) : nil } }
    func reveal(_ s: Seen) -> Bool { words("show \(s.at)") == [1] }
    func part(of s: Seen) -> CGFloat? { words("part \(s.at)")?.first.map { CGFloat($0) } }
    func slide(_ s: Seen, to: CGFloat) {
        guard let from = part(of: s) else { return }
        // The thumb's middle goes from one end to the other less its own width.
        let r = s.frame, thumb: CGFloat = 28
        func x(_ k: CGFloat) -> CGFloat { r.minX + thumb / 2 + (r.width - thumb) * min(1, max(0, k)) }
        drag(CGPoint(x: x(from), y: r.midY), to: CGPoint(x: x(to), y: r.midY), after: 0.1, speed: .slow, then: 0.1)
    }
    func turnWheel(_ s: Seen, to v: String) -> Bool { words("wheel \(s.at) \(v)") == [1] }
    func picture() -> XCUIScreenshot { XCUIScreenshot(talk?.ask("picture").map { Data($0) } ?? Data()) }

    // MARK: Fingers and keys

    private static var fingers = 0
    private func finger(_ what: String, _ id: Int, _ p: CGPoint) { _ = talk?.ask("\(what) \(id) \(Double(p.x)) \(Double(p.y)) \(ProcessInfo.processInfo.systemUptime)") }
    private func number() -> Int { Self.fingers += 1; return Self.fingers }
    func tap(_ p: CGPoint, times: Int = 1, fingers: Int = 1, for seconds: TimeInterval = 0.05) {
        for turn in 0..<times {
            if turn > 0 { pause(0.05) }
            let all = (0..<fingers).map { (number(), CGPoint(x: p.x + CGFloat($0) * 30 - CGFloat(fingers - 1) * 15, y: p.y)) }
            for (id, at) in all { finger("down", id, at) }
            pause(max(0.03, seconds))
            for (id, at) in all { finger("up", id, at) }
        }
    }
    /// The test's own work has to wait, as it does when Xcode's makes an event.
    private func pause(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }
    private func follow(_ seconds: TimeInterval, _ f: (CGFloat) -> Void) {
        let from = ProcessInfo.processInfo.systemUptime
        while true {
            pause(1 / 60)
            let k = min(1, (ProcessInfo.processInfo.systemUptime - from) / max(0.001, seconds))
            f(CGFloat(k))
            if k >= 1 { return }
        }
    }
    func drag(_ a: CGPoint, to b: CGPoint, after: TimeInterval, speed: XCUIGestureVelocity, then hold: TimeInterval) {
        let id = number(), far = hypot(b.x - a.x, b.y - a.y)
        finger("down", id, a)
        if after > 0 { pause(after) }
        follow(Double(far / max(1, speed.rawValue))) { k in finger("move", id, CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k)) }
        if hold > 0 { pause(hold) }
        finger("up", id, b)
    }
    func two(from a: (CGPoint, CGPoint), to b: (CGPoint, CGPoint), in seconds: TimeInterval) {
        func at(_ p: CGPoint, _ q: CGPoint, _ k: CGFloat) -> CGPoint { CGPoint(x: p.x + (q.x - p.x) * k, y: p.y + (q.y - p.y) * k) }
        turn({ (at(a.0, b.0, $0), at(a.1, b.1, $0)) }, in: seconds)
    }
    func turn(_ place: (CGFloat) -> (CGPoint, CGPoint), in seconds: TimeInterval) {
        let ids = (number(), number()), from = place(0), to = place(1)
        finger("down", ids.0, from.0); finger("down", ids.1, from.1)
        follow(seconds) { k in let p = place(k); finger("move", ids.0, p.0); finger("move", ids.1, p.1) }
        finger("up", ids.0, to.0); finger("up", ids.1, to.1)
    }
    func type(_ text: String) -> Bool { words("type \(text)") == [1] }
    func key(_ k: XCUIKeyboardKey, _ held: KeyModifierFlags) { _ = talk?.ask("key \(held.rawValue) \(k.rawValue)") }
}

/// The line to an app that is open.
@MainActor private final class Talk {
    private let file: Int32, path: String
    let pid: pid_t
    private(set) var isOver = false
    private static var count = 0
    init(_ arguments: [String], _ environment: [String: String]) throws {
        Self.count += 1
        path = NSTemporaryDirectory() + "asks-\(Self.count)"
        let path = path, door = socket(AF_UNIX, SOCK_STREAM, 0)
        unlink(path)
        guard door >= 0, _socketAddress(path, { bind(door, $0, $1) }) == 0, listen(door, 1) == 0 else { throw XCUIError(why: "no socket at \(path): \(String(cString: strerror(errno)))") }
        defer { close(door); unlink(path) }
        let asked: [String: Any] = ["socket": path, "arguments": arguments, "environment": environment.map { "\($0.key)=\($0.value)" }]
        _TestReport.tell("launch", String(decoding: try JSONSerialization.data(withJSONObject: asked), as: UTF8.self))
        let end = ProcessInfo.processInfo.systemUptime + 60
        while true {
            var one = pollfd(fd: door, events: Int16(POLLIN), revents: 0)
            if poll(&one, 1, 50) > 0 { break }
            if let why = Self.why(path) { throw XCUIError(why: "it ended before it was open, \(why)") }
            if ProcessInfo.processInfo.systemUptime > end { throw XCUIError(why: "it isn't open after 60 s") }
        }
        file = accept(door, nil, nil)
        var hello = [UInt8]()
        while let b = Self.read(file, 1)?.first, b != 10 { hello.append(b) }
        pid = pid_t(String(decoding: hello, as: UTF8.self)) ?? 0
    }
    private static func read(_ file: Int32, _ count: Int) -> [UInt8]? {
        var out = [UInt8](repeating: 0, count: count), at = 0
        while at < count {
            let n = out.withUnsafeMutableBytes { Foundation.read(file, $0.baseAddress! + at, count - at) }
            if n < 0, errno == EINTR { continue }
            if n <= 0 { return nil }
            at += n
        }
        return out
    }
    /// The answer, or nil from one that is over.
    func ask(_ s: String) -> [UInt8]? {
        if isOver { return nil }
        let line = Array((s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\n", with: "\\n") + "\n").utf8)
        var at = 0
        while at < line.count {
            let n = line.withUnsafeBytes { write(file, $0.baseAddress! + at, line.count - at) }
            if n <= 0 { over(); return nil }
            at += n
        }
        guard let size = Self.read(file, 4) else { over(); return nil }
        let count = size.reversed().reduce(0) { $0 << 8 | Int($1) }
        if count == 0 { return [] }
        guard let all = Self.read(file, count) else { over(); return nil }
        return all
    }
    /// It closed the line by itself: if it didn't mean to, the test says why.
    private func over() {
        guard !isOver else { return }
        isOver = true
        close(file)
        let end = ProcessInfo.processInfo.systemUptime + 2
        while Self.why(path) == nil, ProcessInfo.processInfo.systemUptime < end { usleep(5000) }
        if let why = Self.why(path), !why.isEmpty { _XCTSystemFail("The app crashed, \(why)") }
    }
    /// How the app of a socket ended, in words; "" where it meant to.
    private static func why(_ path: String) -> String? {
        guard let all = try? String(contentsOfFile: path + ".over", encoding: .utf8), let code = all.split(separator: "\n").first.flatMap({ Int($0) }) else { return nil }
        guard code != 0, code != 265 else { return "" }
        let lines = all.split(separator: "\n").dropFirst(), told = lines.filter { $0.hasPrefix("not ready: ") || $0.hasPrefix("not understood: ") || $0.hasPrefix("Fatal error") || $0.contains("Fatal error: ") }
        return (code > 256 ? "by signal \(code - 256)" : "with \(code)") + ((told.isEmpty ? lines.suffix(6) : told.prefix(6)).map { "\n" + $0 }.joined())
    }
    func end() { if !isOver { if pid > 0 { kill(pid, SIGKILL) }; var b: UInt8 = 0; while Foundation.read(file, &b, 1) > 0 {}; isOver = true; close(file) } }
}

// MARK: The phone

@MainActor @preconcurrency public final class XCUIDevice: NSObject {
    public enum Button: Int, Sendable { case home = 1, volumeUp, volumeDown, action, camera }
    public enum Appearance: Int, Sendable { case unspecified, light, dark }
    public static let shared = XCUIDevice()
    /// Something isn't as it was: an app that opens is told of it.
    var isSet = false
    public var orientation = UIDeviceOrientation.portrait { didSet { if orientation != oldValue { isSet = true; XCUIApplication._askAll("turn \(orientation.rawValue)"); XCUIApplication._askAll("rest") } } }
    public var appearance = Appearance.light { didSet { if appearance != oldValue { isSet = true; XCUIApplication._askAll(look); XCUIApplication._askAll("rest") } } }
    private var look: String { "look \(appearance == .dark ? "dark" : "light")" }
    func tell() { if appearance != .unspecified { XCUIApplication._askAll(look) }; if orientation != .portrait { XCUIApplication._askAll("turn \(orientation.rawValue)") } }
    public func press(_ b: Button) { if b == .home { XCUIApplication._askAll("home"); XCUIApplication._askAll("rest") } }
    public func hasHardwareButton(_ b: Button) -> Bool { b != .camera }
    public var supportsPointerInteraction: Bool { false }
}
@MainActor @preconcurrency public final class XCUIScreen: NSObject, XCUIScreenshotProviding {
    public static let main = XCUIScreen()
    public static var screens: [XCUIScreen] { [main] }
    public func screenshot() -> XCUIScreenshot { XCUIApplication().picture() }
}
@MainActor @preconcurrency public final class XCUIScreenshot: NSObject {
    public let pngRepresentation: Data
    init(_ d: Data) { pngRepresentation = d }
    public var image: UIImage { UIImage(data: pngRepresentation, scale: UIScreen.main.scale) ?? UIImage() }
    func part(_ r: CGRect) -> XCUIScreenshot {
        let k = UIScreen.main.scale
        guard let all = image.cgImage, let cut = all.cropping(to: CGRect(x: r.minX * k, y: r.minY * k, width: r.width * k, height: r.height * k).integral) else { return self }
        return XCUIScreenshot(UIImage(cgImage: cut, scale: k, orientation: .up).pngData() ?? Data())
    }
}
extension XCTAttachment {
    @MainActor public convenience init(screenshot s: XCUIScreenshot) { self.init(data: s.pngRepresentation, uniformTypeIdentifier: "public.png") }
    @MainActor public convenience init(screenshot s: XCUIScreenshot, quality: ImageQuality) { self.init(screenshot: s) }
}
extension XCTestCase {
    /// Of a question that the system asks over an app. Nothing here asks any yet, so none is ever called.
    public func addUIInterruptionMonitor(withDescription d: String, handler: @escaping (XCUIElement) -> Bool) -> any NSObjectProtocol { NSObject() }
    public func removeUIInterruptionMonitor(_ m: any NSObjectProtocol) {}
}
