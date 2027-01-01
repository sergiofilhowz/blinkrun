import Foundation
import UIKit

// The app under test: a process of its own, which whoever runs the tests opens when this one asks for it. The two talk through a
// socket: a line for each request, and an answer for each one. What the app does with them is in UIKit/AskedApp.swift.

@MainActor func _fail(_ why: String) { _XCTAutomationFail(why) }
/// Lets the test's own work go on for a while.
@MainActor func rest(_ seconds: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

@MainActor @preconcurrency public final class XCUIApplication: XCUIElement {
    @_foreign("XCUIApplicationState") public enum State: UInt, Sendable { case unknown, notRunning, runningBackgroundSuspended, runningBackground, runningForeground }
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
        do { talk = try Talk(launchArguments, launchEnvironment.merging(XCUIDevice.shared.told) { own, _ in own }) } catch { _fail("Failed to launch the app: \(error)") }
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
        // Its finger goes from 7.33 points off one end to as far off the other, and doesn't wait there.
        let r = s.frame, off: CGFloat = 7.33
        func x(_ k: CGFloat) -> CGFloat { r.minX + off + (r.width - 2 * off) * min(1, max(0, k)) }
        drag(CGPoint(x: x(from), y: r.midY), to: CGPoint(x: x(to), y: r.midY), after: 0.25, speed: 500, then: 0)
    }
    func turnWheel(_ s: Seen, to v: String) -> Bool { words("wheel \(s.at) \(v)") == [1] }
    func picture() -> XCUIScreenshot { XCUIScreenshot(talk?.ask("picture").map { Data($0) } ?? Data()) }

    // MARK: Fingers and keys

    private static var fingers = 0
    private func finger(_ what: String, _ id: Int, _ p: CGPoint, at t: TimeInterval) { fingers(what, [(id, p)], at: t) }
    /// Several that do the same at the same moment are told of together. A finger is on a dot of the screen, and one that is
    /// still on the same dot hasn't moved.
    private func fingers(_ what: String, _ all: [(Int, CGPoint)], at t: TimeInterval) {
        let k = UIScreen.main.scale
        var all = all.map { ($0.0, CGPoint(x: ($0.1.x * k).rounded() / k, y: ($0.1.y * k).rounded() / k)) }
        if what == "move" { all.removeAll { Self.places[$0.0] == $0.1 } }
        for (id, p) in all { Self.places[id] = what == "up" ? nil : p }
        if !all.isEmpty { _ = talk?.ask("\(what) \(t)" + all.map { " \($0.0) \(Double($0.1.x)) \(Double($0.1.y))" }.joined()) }
    }
    private static var places: [Int: CGPoint] = [:]
    private func number() -> Int { Self.fingers += 1; return Self.fingers }
    /// A tap ends at the picture that is nearest to 60 ms after it began, and the next begins right there. Several fingers
    /// are spread over the longer side of `r`, all but five points at each end.
    func tap(_ p: CGPoint, times: Int = 1, fingers: Int = 1, in r: CGRect = .zero) {
        let began = ProcessInfo.processInfo.systemUptime, far = max(0, max(r.width, r.height) / 2 - 5)
        func at(_ turn: Int) -> TimeInterval { began + (Double(turn) * 3.6).rounded() * Self.frame }
        for turn in 0..<times {
            let all = (0..<fingers).map { i in
                let k = fingers > 1 ? far * (2 * CGFloat(i) / CGFloat(fingers - 1) - 1) : 0
                return (number(), r.width > r.height ? CGPoint(x: p.x + k, y: p.y) : CGPoint(x: p.x, y: p.y + k))
            }
            self.fingers("down", all, at: at(turn))
            wait(until: at(turn + 1))
            self.fingers("up", all, at: at(turn + 1))
        }
    }
    func press(_ p: CGPoint, for seconds: TimeInterval) {
        let id = number(), began = ProcessInfo.processInfo.systemUptime
        finger("down", id, p, at: began)
        wait(until: began + seconds)
        finger("up", id, p, at: began + seconds)
    }
    /// The test's own work has to wait, as it does when Xcode's makes an event.
    private func pause(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }
    private static let frame = 1.0 / 60
    private func wait(until t: TimeInterval) { let left = t - ProcessInfo.processInfo.systemUptime; if left > 0 { pause(left) } }
    /// How far a finger is at a part of its time: it starts a little slower than it goes, and stops so.
    private static func way(_ u: Double) -> Double {
        guard u < 1 else { return 1 }
        var low = 0.0, high = 1.0, t = 0.5
        for _ in 0..<24 { t = (low + high) / 2; if 3 * (1 - t) * (1 - t) * t * 0.22 + 3 * (1 - t) * t * t * 0.79 + t * t * t < u { low = t } else { high = t } }
        return 3 * (1 - t) * (1 - t) * t * 0.14 + 3 * (1 - t) * t * t * 0.92 + t * t * t
    }
    /// Sixty steps a second from a moment on. Each has its own time, and none is left out: what the app makes of them is the same
    /// on a computer that is busy.
    private func follow(from: TimeInterval, _ seconds: TimeInterval, _ f: (CGFloat, TimeInterval) -> Void) {
        let steps = max(1, Int((seconds / Self.frame - 0.001).rounded(.up)))
        for i in 1...steps {
            let at = from + Double(i) * Self.frame
            wait(until: at)
            f(CGFloat(Self.way(Double(i) * Self.frame / max(Self.frame / 2, seconds))), at)
        }
    }
    /// The pictures that a part of a gesture takes. A tenth of a second has seven there.
    private static func pictures(_ seconds: TimeInterval) -> TimeInterval { (abs(seconds - 0.1) < 1e-6 ? 7 : max(0, seconds * 60 - 0.001).rounded(.up)) * frame }
    /// `speed`: in points a second.
    func drag(_ a: CGPoint, to b: CGPoint, after: TimeInterval, speed: CGFloat, then hold: TimeInterval) {
        let id = number(), far = hypot(b.x - a.x, b.y - a.y), began = ProcessInfo.processInfo.systemUptime
        finger("down", id, a, at: began)
        let first = Self.pictures(after), seconds = Double(far / max(1, speed))
        follow(from: began + first, seconds) { k, t in finger("move", id, CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k), at: t) }
        // It counts pictures by adding them up, and so may come out at one more than there is room for.
        var sum = 0.0, count = 0.0
        for _ in 1..<max(1, Int((first / Self.frame).rounded())) { sum += Self.frame }
        let end = sum + seconds
        while sum < end { sum += Self.frame; count += 1 }
        let over = began + first + (after == 0 ? Self.pictures(seconds) : count * Self.frame)
        wait(until: over + hold)
        finger("up", id, b, at: over + hold)
    }
    /// Two fingers on the line from five points off the middle, both ways, to the corner of an element: for a tenth of a second
    /// they go the last four points to where the scale begins, and then as far as it asks for, which takes as long as the scale
    /// has the speed in it. Gives what is wrong with the scale.
    func pinch(_ whole: CGRect, _ scale: CGFloat, _ speed: CGFloat) -> String? {
        // It keeps off the edges of the screen, where a finger leads back.
        let r = whole.intersection(frame.insetBy(dx: 50, dy: 50)), c = CGPoint(x: r.midX, y: r.midY)
        let near = CGPoint(x: 5, y: 5), far = CGPoint(x: max(5.01, r.width / 2 - 5), y: max(5.01, r.height / 2 - 5))
        let way = hypot(far.x - near.x, far.y - near.y), u = CGPoint(x: (far.x - near.x) / way, y: (far.y - near.y) / way)
        let from = scale > 1 ? near : far, size = hypot(from.x, from.y), goes = (scale - 1) * size, most = 1 + way / size, least = 1 - way / size
        if scale > 1, goes > way + 0.5 { return String(format: "Invalid scale %.2f greater than maximum possible scale %.2f", Double(scale), Double(most)) }
        if scale < 1, -goes > way + 0.5 { return String(format: "Invalid scale %.2f less than minimum possible scale %.2f", Double(scale), Double(least)) }
        let ids = (number(), number()), began = ProcessInfo.processInfo.systemUptime
        func at(_ k: CGFloat) -> (CGPoint, CGPoint) { let d = CGPoint(x: from.x + u.x * k, y: from.y + u.y * k); return (CGPoint(x: c.x - d.x, y: c.y - d.y), CGPoint(x: c.x + d.x, y: c.y + d.y)) }
        func both(_ what: String, _ k: CGFloat, _ t: TimeInterval) { let p = at(k); fingers(what, [(ids.0, p.0), (ids.1, p.1)], at: t) }
        both("down", -4, began)
        let first = began + Self.pictures(0.1), seconds = Double(scale / max(0.001, abs(speed)))
        follow(from: began, 0.1) { k, t in both("move", -4 + 4 * k, t) }
        follow(from: first, seconds) { k, t in both("move", goes * k, t) }
        let over = first + max(Self.frame, Self.pictures(seconds))
        wait(until: over)
        both("up", goes, over)
        return nil
    }
    /// Two fingers, one on each side of a middle, around it: twelve degrees at a time and each in whole pictures. The last of
    /// these is waited for and not gone, as there.
    func turn(_ r: CGRect, _ angle: CGFloat, _ speed: CGFloat) {
        let far = max(5, min(r.width, r.height, 100) / 2 - 5), ids = (number(), number()), began = ProcessInfo.processInfo.systemUptime
        func both(_ what: String, _ p: CGPoint, _ t: TimeInterval) { fingers(what, [(ids.0, CGPoint(x: r.midX - p.x, y: r.midY - p.y)), (ids.1, CGPoint(x: r.midX + p.x, y: r.midY + p.y))], at: t) }
        func at(_ a: CGFloat) -> CGPoint { CGPoint(x: far * cos(a), y: far * sin(a)) }
        both("down", CGPoint(x: far, y: angle < 0 ? 15 : -15), began)
        both("move", at(0), began)
        let parts = max(1, Int((abs(angle) * 180 / .pi / 12).rounded(.up))), each = angle / CGFloat(parts), seconds = Double(abs(each) / max(0.001, abs(speed)))
        let long = max(Self.frame, Self.pictures(seconds))
        for i in 0..<parts - 1 {
            let a = at(each * CGFloat(i)), b = at(each * CGFloat(i + 1))
            follow(from: began + Double(i) * long, seconds) { k, t in both("move", CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k), t) }
        }
        wait(until: began + Double(parts) * long)
        both("up", at(each * CGFloat(parts - 1)), began + Double(parts) * long)
    }
    /// Fingers that go as they are told: each from where it lands to where it leaves, with the seconds since the first.
    @_spi(Fingers) public func _play(_ all: [[(TimeInterval, CGPoint)]]) {
        let ids = all.map { _ in number() }, began = ProcessInfo.processInfo.systemUptime
        for t in Set(all.flatMap { $0.map(\.0) }).sorted() {
            wait(until: began + t)
            func tell(_ what: String, new: Bool? = nil, _ those: (Int, Int) -> Bool) {
                let now = all.indices.compactMap { i in new == nil || new == (all[i][0].0 == t) ? all[i].indices.first { all[i][$0].0 == t && those($0, all[i].count) }.map { (ids[i], all[i][$0].1) } : nil }
                if !now.isEmpty { fingers(what, now, at: began + t) }
            }
            // What lifts makes room for what lands.
            tell("move", new: false) { k, n in k > 0 && k < n - 1 }
            tell("up", new: false) { k, n in k == n - 1 }
            tell("down") { k, _ in k == 0 }
            tell("move", new: true) { k, n in k > 0 && k < n - 1 }
            tell("up", new: true) { k, n in k == n - 1 }
        }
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
    public var orientation = UIDeviceOrientation.portrait { didSet { if orientation != oldValue { XCUIApplication._askAll("turn \(orientation.rawValue)"); XCUIApplication._askAll("rest") } } }
    public var appearance = Appearance.light { didSet { if appearance != oldValue { XCUIApplication._askAll(look); XCUIApplication._askAll("rest") } } }
    private var look: String { "look \(appearance == .dark ? "dark" : "light")" }
    /// What an app finds as it opens.
    var told: [String: String] {
        var all: [String: String] = [:]
        if appearance == .dark { all["BLINKRUN_LOOK"] = "dark" }
        if orientation != .portrait { all["BLINKRUN_HELD"] = String(orientation.rawValue) }
        return all
    }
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
