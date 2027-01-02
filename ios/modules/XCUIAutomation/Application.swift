import Foundation
import Native
import UIKit
import XCTest

// The app under test: a process of its own, which whoever runs the tests opens when this one asks for it. The two talk through a
// socket: a line for each request, and an answer for each one. What the app does with them is in UIKit/AskedApp.swift.

@MainActor func _fail(_ why: String, _ shows: [(String, Data, String)] = []) { _XCTAutomationFail(why, shows) }
/// Lets the test's own work go on for a while.
@MainActor func rest(_ seconds: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

@MainActor @preconcurrency public final class XCUIApplication: XCUIElement {
    @_foreign("XCUIApplicationState") public enum State: UInt, Sendable { case unknown, notRunning, runningBackgroundSuspended, runningBackground, runningForeground }
    public var launchArguments: [String] = [], launchEnvironment: [String: String] = [:]
    let bundle: String
    let isOwn: Bool
    /// The phone's own, which has what it asks over an app
    var isBoard: Bool { bundle == "com.apple.springboard" }
    /// What the app calls itself
    var name: String { isOwn ? Bundle(path: ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"] ?? "")?.bundleIdentifier ?? bundle : bundle }
    override var words: String { "\(isOwn ? "Target Application" : "Application") '\(name)'" }
    /// What is open of each app: another object for the same app finds it here.
    private static var open: [String: Talk] = [:]
    private static let own = "the app under test"
    private var talk: Talk? { get { Self.open[bundle].flatMap { $0.isOver ? nil : $0 } } set { Self.open[bundle] = newValue } }
    /// Who is asked about it, and has the fingers: for the phone's own that is the app that it lies over.
    private var line: Talk? { isBoard ? Self.open[Self.own].flatMap { $0.isOver ? nil : $0 } : talk }

    public override init() { (bundle, isOwn) = (Self.own, true); super.init() }
    public init(bundleIdentifier b: String) {
        let own = Bundle(path: ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"] ?? "")?.bundleIdentifier == b
        (bundle, isOwn) = (own ? Self.own : b, own)
        super.init()
    }
    public convenience init(url: URL) { self.init(bundleIdentifier: Bundle(url: url)?.bundleIdentifier ?? url.lastPathComponent) }

    // MARK: Its life

    public func launch() { _step("Open \(name)") { _step("Launch \(name)") { start() } } }
    /// The home button was pressed while it was in front, or the phone's own was asked for. What it says of itself is a little behind.
    fileprivate static var isLeft = false
    static func leaves() { isLeft = true; _askAll("home") }
    /// Its icon on the home screen was touched.
    func comes() { Self.isLeft = false; if talk == nil { start(byIcon: true) } else { _ = talk?.ask("back"); settle(aloud: false) } }
    /// It isn't in front, and so the home screen is.
    fileprivate static var isHome: Bool { open[own].map { $0.isOver || isLeft } ?? true }
    private func start(opens url: URL? = nil, byIcon: Bool = false) {
        guard isOwn else {
            // Apple's own are on every phone. Another one is only there where somebody has put it, and here nobody has.
            if bundle.hasPrefix("com.apple.") { unready("another app than the one under test: \(bundle)") }
            return _fail("Failed to launch \(bundle): The request to open \"\(bundle)\" failed. (Underlying Error: The operation couldn’t be completed. Application info provider (FBSApplicationLibrary) returned nil for \"\(bundle)\")")
        }
        if url == nil { terminate() } else { end() }
        Self.listen()
        if isOwn { Self.isLeft = false }
        let from = DispatchTime.now().uptimeNanoseconds
        do { talk = try Talk(launchArguments, launchEnvironment.merging(XCUIDevice.shared.told) { own, _ in own }) } catch { _fail("Failed to launch \(name): \(error)") }
        let seen = DispatchTime.now().uptimeNanoseconds
        if byIcon { return settle(aloud: false) }
        _step("Setting up automation session")
        settle()
        if let url { _ = talk?.ask("open \(url.absoluteString)"); settle(aloud: false) }
        XCTApplicationLaunchMetric._launches.append((from, seen, DispatchTime.now().uptimeNanoseconds))
    }
    func end() { talk?.end(); talk = nil }
    public func terminate() { if let talk { _step("Terminate \(name):\(talk.pid)") { end() } } }
    public func activate() {
        // The phone's own is always there, and in front once the app isn't.
        if isBoard { return _step("Open \(name)") { _step("Activate \(name)") { Self.leaves(); settle() } } }
        _step("Open \(name)") {
            if talk == nil { _step("Launch \(name)") { start() } } else { _step("Activate \(name)") { if isOwn { Self.isLeft = false }; _ = talk?.ask("back"); settle() } }
        }
    }
    /// It is open.
    var isOpen: Bool { line != nil }
    public var state: State {
        if isBoard { return .runningForeground }
        guard let talk else { return .notRunning }
        switch talk.ask("state").map({ String(decoding: $0, as: UTF8.self) }) {
        case "0", "1": return .runningForeground
        case "2": return .runningBackground
        default: return .notRunning
        }
    }
    @discardableResult public func wait(for s: State, timeout: TimeInterval) -> Bool {
        _step("Wait for \(name) to become \(["Unknown", "Not Running", "Running Background Suspended", "Running Background", "Running Foreground"][Int(s.rawValue)])")
        let end = ProcessInfo.processInfo.systemUptime + timeout
        while state != s { if ProcessInfo.processInfo.systemUptime >= end { return false }; rest(0.05) }
        return true
    }
    /// The app is opened with it, anew where it is open already.
    public func open(_ url: URL) { _step("Open \(name) with URL \(url.absoluteString)") { _step("Launch \(name)") { start(opens: url) } } }
    fileprivate func take(_ url: URL) { if talk == nil { start(opens: url) } else { if isOwn { Self.isLeft = false }; _ = talk?.ask("open \(url.absoluteString)"); settle() } }
    /// What this process has used, for a metric
    var process: pid_t { talk?.pid ?? 0 }
    fileprivate var used: _Used { talk.map { _Used.now(of: $0.pid) } ?? _Used() }
    /// Notifications for all of the phone go from a test to the apps that are open and back, and what they say of how long things took.
    private static func listen() {
        guard _DarwinNotes.also == nil else { return }
        // Where a test fails, the screen and what is on it are kept with the report.
        _seesFailure = { has in
            Self.open.sorted { $0.key < $1.key }.filter { !$0.value.isOver }.flatMap { bundle, _ in
                let app = bundle == own ? XCUIApplication() : XCUIApplication(bundleIdentifier: bundle)
                return [("Screenshot", app.picture("").pngRepresentation, "public.png")] + (has ? [] : [("App UI hierarchy for \(app.name)", Data(app.debugDescription.utf8), "public.plain-text")])
            }
        }
        // An app that crashed is told of when the test is over.
        _afterTest = {
            let all = Self.crashed
            Self.crashed = []
            if !all.isEmpty { _step("Checking for reports corresponding to termination of \(all.count) app(s).") }
            all.forEach(_XCTCrashFail)
        }
        _DarwinNotes.also = { name in DispatchQueue.main.async { MainActor.assumeIsolated { _askAll("note \(name)") } } }
        _DarwinNotes.pull = { MainActor.assumeIsolated { for t in open.values { t.bring() } } }
        XCTOSSignpostMetric._elsewhere = { a, b, c in MainActor.assumeIsolated { open.values.flatMap { $0.intervals(a, b, c) } } }
    }
    /// What became of those that crashed in this test
    fileprivate static var crashed: [String] = []
    public static func _askAll(_ s: String) { for t in open.values where !t.isOver { _ = t.ask(s) } }

    // MARK: What is asked of it

    private static var looks = 0
    /// The room that it has, as it was last seen
    private(set) var room = UIScreen.main.bounds
    /// All that it says of itself now.
    /// `front`: without what lies under a menu or a sheet
    func look(front: Bool = false) -> Seen? {
        if isBoard, Self.isHome { let h = Home.look(); (room, h.pid) = (h.frame, ProcessInfo.processInfo.processIdentifier); return h }
        guard let told = line?.ask(isBoard ? "see board" : front ? "see front" : "see") else {
            guard isBoard else { return nil }
            let alone = Seen(0, 0)
            (alone.elementType, alone.label, alone.frame) = (.application, " ", UIScreen.main.bounds)
            return alone
        }
        return read(told[...]).first
    }
    /// What an audit finds on its screen: what it is about, its kind, and in words
    func audited(_ types: UInt64) -> [(of: Seen, type: UInt64, compact: String, detail: String)]? {
        line?.ask("audit \(types)").map { told in
            let cut = told.firstIndex(of: 0x1D) ?? told.endIndex, all = read(told[..<cut])
            return told[cut...].dropFirst().split(separator: 0x1E).compactMap { one in
                let w = one.split(separator: 0x1F).map { String(decoding: $0, as: UTF8.self) }
                guard w.count == 4, let at = Int(w[0]), at < all.count, let type = UInt64(w[1]) else { return nil }
                return (all[at], type, w[2], w[3])
            }
        }
    }
    /// The app and all that is in it, each before what is in that
    private func read(_ told: ArraySlice<UInt8>) -> [Seen] {
        Self.looks += 1
        var all: [Seen] = [], above: [Seen] = []
        for line in told.split(separator: 0x1E) {
            let w = line.split(separator: 0x1F, omittingEmptySubsequences: false).map { String(decoding: $0, as: UTF8.self) }
            guard w.count == 13, let depth = Int(w[0]), let type = UInt(w[1]), let marks = Int(w[2]) else { continue }
            let s = Seen(Self.looks, all.count)
            s.elementType = ElementType(rawValue: type) ?? .other
            (s.isEnabled, s.isSelected, s.hasKeys, s.hasFocus, s.isTwin) = (marks & 1 != 0, marks & 2 != 0, marks & 4 != 0, marks & 8 != 0, marks & 16 != 0)
            do { let sizes = Int(w[12]) ?? 0; (s.horizontalSizeClass, s.verticalSizeClass) = (XCUIElement.SizeClass(rawValue: sizes / 10) ?? .unspecified, XCUIElement.SizeClass(rawValue: sizes % 10) ?? .unspecified) }
            func n(_ i: Int) -> CGFloat { CGFloat(Double(w[i]) ?? 0) }
            s.frame = CGRect(x: n(3), y: n(4), width: n(5), height: n(6))
            (s.identifier, s.label, s.title) = (w[7], w[8], w[9])
            switch w[10].first { case "s": s.value = String(w[10].dropFirst()); case "n": s.value = Int(w[10].dropFirst()) ?? 0; default: break }
            s.placeholderValue = w[11].isEmpty ? nil : String(w[11].dropFirst())
            if s.value == nil, let hint = s.placeholderValue { (s.value, s.isHollow) = (hint, true) }
            above.removeLast(max(0, above.count - depth))
            if let up = above.last { up.kids.append(s); s.up = up } else if all.isEmpty { s.pid = self.line?.pid ?? 0 }
            all.append(s)
            s.isMain = s.elementType == .window && all[0].kids.count == 1
            above.append(s)
        }
        if let app = all.first { room = app.frame }
        return all
    }
    /// Waits until nothing moves in it any more.
    func settle(aloud: Bool = true) {
        if aloud { _step("Wait for \(name) to idle") }
        // In short pieces, so that another thread of the test gets its pictures of what is on its way.
        while let a = line?.ask("rest 0.03"), a == [48] { usleep(500) }
    }
    /// Waits for so long, or until its screen has come to rest as another one.
    func stir(_ most: TimeInterval) { rest(line?.ask("stir \(most)") == nil ? most : 0) }
    /// What lies over one of its elements and waits for an answer: whose it is, what it is called, whether that is its identifier, and the answer that
    /// only makes it go, which is a no or what is suggested.
    struct Over { let whose: XCUIApplication, name: String, isNamed: Bool, answer: String, isNo: Bool }
    func over(_ s: Seen) -> Over? {
        guard !isBoard, let w = talk?.ask("over \(s.at)").map({ String(decoding: $0, as: UTF8.self).components(separatedBy: "\u{1F}") }), w.count == 5 else { return nil }
        return Over(whose: w[0] == "board" ? XCUIApplication(bundleIdentifier: "com.apple.springboard") : self, name: w[1].isEmpty ? w[2] : w[1], isNamed: !w[1].isEmpty, answer: w[3], isNo: w[4] == "no")
    }
    private func words(_ s: String) -> [Double]? { line?.ask(s).map { String(decoding: $0, as: UTF8.self).split(separator: " ").compactMap { Double($0) } } }
    /// Where a finger gets hold of it, or nil where something else is over it.
    func hit(_ s: Seen) -> CGPoint? { isBoard && Self.isHome ? Home.hit(s) : words("hit \(s.at)").flatMap { $0.count == 2 ? CGPoint(x: $0[0], y: $0[1]) : nil } }
    func reveal(_ s: Seen) -> Bool { !(isBoard && Self.isHome) && words("show \(s.at)") == [1] }
    func part(of s: Seen) -> CGFloat? { words("part \(s.at)")?.first.map { CGFloat(Float($0)) } }
    func slide(_ s: Seen, to: CGFloat) {
        guard let from = part(of: s) else { return }
        // Its finger goes from 7.33 points off one end to as far off the other, and doesn't wait there.
        let r = s.frame, off: CGFloat = 7.33
        func x(_ k: CGFloat) -> CGFloat { r.minX + off + (r.width - 2 * off) * min(1, max(0, k)) }
        drag(CGPoint(x: x(from), y: r.midY), to: CGPoint(x: x(to), y: r.midY), after: 0.25, speed: 500, then: 0)
    }
    func turnWheel(_ s: Seen, to v: String) -> Bool { words("wheel \(s.at) \(v)") == [1] }
    func picture(_ name: String) -> XCUIScreenshot { XCUIScreenshot(line?.ask("picture").map { Data($0) } ?? Data(), name) }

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
        if isBoard, Self.isHome { return all.forEach { Home.touched(what, $0.0, $0.1, at: t) } }
        if !all.isEmpty { _ = line?.ask("\(what) \(t)" + all.map { " \($0.0) \(Double($0.1.x)) \(Double($0.1.y))" }.joined()) }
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
        for _ in 0..<24 { t = (low + high) / 2; if 3 * (1 - t) * (1 - t) * t * 0.26166 + 3 * (1 - t) * t * t * 0.75861 + t * t * t < u { low = t } else { high = t } }
        return 3 * (1 - t) * (1 - t) * t * 0.17905 + 3 * (1 - t) * t * t * 0.89058 + t * t * t
    }
    /// Sixty steps a second from a moment on. Each has its own time, and none is left out: what the app makes of them is the same
    /// on a computer that is busy.
    private func follow(from: TimeInterval, _ seconds: TimeInterval, last: Bool = true, _ f: (CGFloat, TimeInterval) -> Void) {
        let steps = max(1, Int((seconds / Self.frame - 0.001).rounded(.up)))
        for i in 1...steps where last || i < steps {
            let at = from + Double(i) * Self.frame
            wait(until: at)
            f(CGFloat(Self.way(Double(i) * Self.frame / max(Self.frame / 2, seconds))), at)
        }
    }
    /// The pictures that a part of a gesture takes. A tenth of a second has seven there.
    private static func pictures(_ seconds: TimeInterval) -> TimeInterval { (abs(seconds - 0.1) < 1e-6 ? 7 : max(0, seconds * 60 - 0.001).rounded(.up)) * frame }
    /// `speed`: in points a second. A swipe's last step is that the finger leaves.
    func drag(_ a: CGPoint, to b: CGPoint, after: TimeInterval, speed: CGFloat, then hold: TimeInterval, swipes: Bool = false) {
        let id = number(), far = hypot(b.x - a.x, b.y - a.y), began = ProcessInfo.processInfo.systemUptime
        finger("down", id, a, at: began)
        let first = Self.pictures(after), seconds = Double(far / max(1, speed))
        follow(from: began + first, seconds, last: !swipes) { k, t in finger("move", id, CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k), at: t) }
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
        let r = whole.intersection(room.insetBy(dx: 50, dy: 50)), c = CGPoint(x: r.midX, y: r.midY)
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
    func key(_ k: XCUIKeyboardKey, _ held: KeyModifierFlags) { _ = line?.ask("key \(held.union(Self.held).rawValue) \(k.rawValue)") }
    /// The keys that are held down for as long as `perform(withKeyModifiers:)` takes
    static var held: KeyModifierFlags = []
}

/// The line to an app that is open.
@MainActor private final class Talk {
    private let file: Int32, path: String
    let pid: pid_t
    /// Which one it is for `_Hour`
    private let place: Int
    private(set) var isOver = false
    private static var count = 0
    /// How long an app may take to open, and to answer, which it does between two turns of its main thread
    private static let patience = 60.0
    /// Has an app stopped that nobody can wait for any more. Where it was then, if it says so.
    private static func stop(_ path: String) -> String {
        _TestReport.tell("stop", path)
        let end = ProcessInfo.processInfo.systemUptime + 5
        while ProcessInfo.processInfo.systemUptime < end {
            if let all = try? String(contentsOfFile: path + ".over", encoding: .utf8) {
                let lines = all.split(separator: "\n").dropFirst(), last = lines.lastIndex { $0.hasPrefix("The app was here") }
                return last.map { ". " + lines[$0...].joined(separator: "\n") } ?? ""
            }
            _Hour.outside { _ = usleep(5000) }
        }
        return ""
    }
    init(_ arguments: [String], _ environment: [String: String]) throws {
        Self.count += 1
        path = NSTemporaryDirectory() + "asks-\(Self.count)"
        let path = path, door = socket(AF_UNIX, SOCK_STREAM, 0)
        unlink(path)
        guard door >= 0, _socketAddress(path, { bind(door, $0, $1) }) == 0, listen(door, 1) == 0 else { throw XCUIError(why: "no socket at \(path): \(String(cString: strerror(errno)))") }
        defer { close(door); unlink(path) }
        let asked: [String: Any] = ["socket": path, "arguments": arguments, "environment": environment.map { "\($0.key)=\($0.value)" }]
        _TestReport.tell("launch", String(decoding: try JSONSerialization.data(withJSONObject: asked), as: UTF8.self))
        let end = ProcessInfo.processInfo.systemUptime + Self.patience
        while true {
            var one = pollfd(fd: door, events: Int16(POLLIN), revents: 0)
            if poll(&one, 1, 50) > 0 { break }
            if let why = Self.why(path) { throw XCUIError(why: "it ended before it was open\(why)") }
            if ProcessInfo.processInfo.systemUptime > end { throw XCUIError(why: "it isn't open after \(Int(Self.patience)) s" + Self.stop(path)) }
        }
        file = accept(door, nil, nil)
        var hello = [UInt8]()
        while let b = Self.read(file, 1)?.first, b != 10 { hello.append(b) }
        let words = String(decoding: hello, as: UTF8.self).split(separator: " ").map { Int($0) ?? 0 }
        (pid, place) = words.count == 2 ? (pid_t(words[0]), words[1]) : (0, 0)
        _Hour.talks(by: file)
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
    private let turn = NSRecursiveLock()
    /// The answer, or nil from one that is over. One thread at a time: a test may take pictures beside what it does.
    func ask(_ s: String) -> [UInt8]? {
        turn.lock()
        defer { turn.unlock() }
        if isOver { return nil }
        let line = Array((s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\n", with: "\\n") + "\n").utf8)
        var at = 0
        _Hour.sends(to: place)
        while at < line.count {
            let n = line.withUnsafeBytes { write(file, $0.baseAddress! + at, line.count - at) }
            if n <= 0 { over(); return nil }
            at += n
        }
        let end = ProcessInfo.processInfo.systemUptime + Self.patience
        var one = pollfd(fd: file, events: Int16(POLLIN), revents: 0)
        while poll(&one, 1, 1000) <= 0 {
            if ProcessInfo.processInfo.systemUptime < end { continue }
            leave()
            _XCTSystemFail("The app hasn't answered for \(Int(Self.patience)) s: its main thread is busy" + Self.stop(path))
            return nil
        }
        guard let size = Self.read(file, 4) else { over(); return nil }
        let count = size.reversed().reduce(0) { $0 << 8 | Int($1) }
        guard let all = count == 0 ? [] : Self.read(file, count) else { over(); return nil }
        _Hour.took()
        return all
    }
    private func leave() { isOver = true; _Hour.isDone(with: file); close(file) }
    /// It closed the line by itself: if it didn't mean to, the test says why.
    private func over() {
        guard !isOver else { return }
        leave()
        let end = ProcessInfo.processInfo.systemUptime + 2
        while Self.why(path) == nil, ProcessInfo.processInfo.systemUptime < end { _Hour.outside { _ = usleep(5000) } }
        guard let why = Self.why(path), !why.isEmpty else { return }
        // What isn't ready here is nothing that Apple's would do: that is said at once.
        if why.hasPrefix(Self.lacks) { return _XCTSystemFail("The app stopped\(why)") }
        XCUIApplication.crashed.append("\(XCUIApplication().name) crashed\(why)")
    }
    /// How it begins where something isn't ready here (exit code 86)
    private static let lacks = ", for something isn't ready here:"
    /// How the app of a socket ended, in words; "" where it meant to.
    private static func why(_ path: String) -> String? {
        guard let all = try? String(contentsOfFile: path + ".over", encoding: .utf8), let code = all.split(separator: "\n").first.flatMap({ Int($0) }) else { return nil }
        guard code != 0, code != 265 else { return "" }
        let lines = all.split(separator: "\n").dropFirst(), told = lines.filter { $0.contains("not ready yet: ") || $0.hasPrefix("not understood: ") || $0.hasPrefix("Fatal error") || $0.contains("Fatal error: ") }
        return (code == 86 ? lacks : told.isEmpty ? code > 256 ? ", by signal \(code - 256)" : ", with \(code)" : "") + ((told.isEmpty ? lines.suffix(6) : told.prefix(6)).map { "\n" + $0 }.joined())
    }
    private var brought: [String: Int] = [:], last = 0.0
    /// Notifications that it posted since the last time are posted here.
    func bring() {
        let now = ProcessInfo.processInfo.systemUptime
        guard !isOver, now - last >= 0.05, let all = ask("noted") else { return }
        last = now
        for line in String(decoding: all, as: UTF8.self).split(separator: "\n") {
            let w = line.split(separator: " ", maxSplits: 1).map(String.init)
            guard w.count == 2, let n = Int(w[0]) else { continue }
            for _ in (brought[w[1]] ?? 0)..<max(n, brought[w[1]] ?? 0) { _DarwinNotes.post(w[1], here: true) }
            brought[w[1]] = n
        }
    }
    func intervals(_ a: String, _ b: String, _ c: String) -> [(UInt64, UInt64)] {
        String(decoding: ask("signposts " + [a, b, c].joined(separator: "\u{1F}")) ?? [], as: UTF8.self).split(separator: "\n").compactMap { let w = $0.split(separator: " ").compactMap { UInt64($0) }; return w.count == 2 ? (w[0], w[1]) : nil }
    }
    /// Whoever started it ends it: a number may be another process's by now.
    func end() { if !isOver { _TestReport.tell("ends", path); var b: UInt8 = 0; _Hour.outside { while Foundation.read(file, &b, 1) > 0 {} }; leave() } }
}

// MARK: The phone

@MainActor @preconcurrency public final class XCUIDevice: NSObject {
    @_foreign("XCUIDeviceButton") public enum Button: Int, Sendable { case home = 1, volumeUp, volumeDown, action, camera }
    @_foreign("XCUIDeviceAppearance") public enum Appearance: Int, Sendable { case unspecified, light, dark }
    public static let shared = XCUIDevice()
    /// Nobody knows how it is held until somebody has said so.
    private var held = UIDeviceOrientation.unknown, look = Appearance.light
    /// A test that is run once for each way that its app can be shown finds the phone so; the next one finds it as it was.
    private var borrowed: (by: XCTestCase, held: UIDeviceOrientation, look: Appearance)?
    private func take() {
        if let b = borrowed, b.by !== _testNow { borrowed = nil; turn(b.held); light(b.look) }
        guard borrowed == nil, let test = _testNow, let way = _Configuration.now else { return }
        borrowed = (test, held, look)
        turn(UIDeviceOrientation(rawValue: way.held) ?? .portrait)
        light(Appearance(rawValue: way.look) ?? .light)
    }
    /// Something isn't as it was: an app that is open is told of it.
    private func turn(_ o: UIDeviceOrientation) {
        let was = held == .unknown ? .portrait : held, new = o == .unknown ? .portrait : o
        held = o
        if new != was { XCUIApplication._askAll("turn \(new.rawValue)"); XCUIApplication._askAll("rest") }
    }
    private func light(_ a: Appearance) { if a != look { look = a; XCUIApplication._askAll("look \(a == .dark ? "dark" : "light")"); XCUIApplication._askAll("rest") } }
    private func rested() { let app = XCUIApplication(); if app.isOpen { _step("Wait for \(app.name) to idle") } }
    public var orientation: UIDeviceOrientation {
        get { take(); _step("Getting device orientation"); return held }
        set {
            take()
            let words = _Configuration.ways[newValue.rawValue] ?? "Unknown"
            _step("Setting device orientation to \(words)") { if held != newValue { _step("Device orientation changed to \(words)") }; turn(newValue); rested() }
        }
    }
    public var appearance: Appearance { get { take(); return look } set { take(); _step("Setting appearance mode to \(newValue == .dark ? "Dark" : "Light")") { light(newValue); rested() } } }
    public override var description: String { "Local device" }
    /// What an app finds as it opens.
    var told: [String: String] {
        take()
        var all: [String: String] = [:]
        if look == .dark { all["BLINKRUN_LOOK"] = "dark" }
        if held != .portrait, held != .unknown { all["BLINKRUN_HELD"] = String(held.rawValue) }
        if location != nil { all["BLINKRUN_PLACE"] = Self.words }
        return all
    }
    public func press(_ b: Button) {
        guard b == .home else { unready("the \(b) button of the phone") }
        _step("Pressing Home button") { XCUIApplication.leaves(); XCUIApplication._askAll("rest") }
    }
    public func hasHardwareButton(_ b: Button) -> Bool { b != .camera }
    public var supportsPointerInteraction: Bool { false }
    public let system = XCUISystem(), siriService = XCUISiriService(), voiceOverService = XCUIVoiceOverService()
    /// Of a phone that folds
    public var hinge: XCUIHinge? { nil }
}
/// The names of a window's buttons, where there are some
public let XCUIIdentifierCloseWindow = "_XCUI:CloseWindow", XCUIIdentifierMinimizeWindow = "_XCUI:MinimizeWindow", XCUIIdentifierZoomWindow = "_XCUI:ZoomWindow", XCUIIdentifierFullScreenWindow = "_XCUI:FullScreenWindow"
public var XCUI_UI_TESTING_AVAILABLE: Int32 { 1 }
/// Of the remote of a television: nothing on a phone takes them.
@_foreign public enum XCUIRemoteButton: UInt, Sendable { case up, down, left, right, select, menu, playPause, home, pageUp = 9, pageDown, guide, fourColors, oneTwoThree, tvProvider }
/// What is done by the phone and not by an app
@MainActor @preconcurrency public final class XCUISystem: NSObject {
    /// The app under test gets the links that are its own. There is no other app here to open one.
    public func open(_ url: URL) {
        let app = XCUIApplication(), types = Bundle(path: ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"] ?? "")?.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        guard let scheme = url.scheme, types.contains(where: { ($0["CFBundleURLSchemes"] as? [String] ?? []).contains { $0.lowercased() == scheme.lowercased() } }) else { unready("opening \(url) in another app than the one under test") }
        _step("Opening default application for URL \(url.absoluteString)") { app.take(url) }
    }
}
@MainActor @preconcurrency public final class XCUISiriService: NSObject { public override var debugDescription: String { "Query chain:\n →Find: Application 'com.apple.siri'\n" }; public func activate(voiceRecognitionText: String) { unready("Siri, which a test wants to ask “\(voiceRecognitionText)”") } }
@MainActor @preconcurrency public final class XCUIHinge: NSObject { public var angle: CGFloat = 180 }
public let XCUIVoiceOverServiceErrorDomain = "com.apple.xctest.voiceoverservice"
@MainActor @preconcurrency public final class XCUIVoiceOverService: NSObject {
    @MainActor @preconcurrency public final class Output: NSObject { public let utterance: String; init(_ u: String) { utterance = u } }
    @_foreign("related decl 'e' for XCUIVoiceOverServiceError") public struct Error: _BridgedStoredNSError, @unchecked Sendable {
        @_foreign("XCUIVoiceOverServiceError") public enum Code: Int, _ErrorCodeProtocol, Sendable { public typealias _ErrorType = XCUIVoiceOverService.Error; case failedToStart = 1, notRunning, noSpeech, failedToStop }
        public let _nsError: NSError
        public init(_nsError e: NSError) { _nsError = e }
        public static var failedToStart: Code { .failedToStart }
        public static var notRunning: Code { .notRunning }
        public static var noSpeech: Code { .noSpeech }
        public static var failedToStop: Code { .failedToStop }
        public static var errorDomain: String { XCUIVoiceOverServiceErrorDomain }
    }
    public var isEnabled: Bool { false }
    public func enable() throws { unready("VoiceOver in a test of the interface") }
    public func disable() throws {}
    private func speaks() throws -> Output { throw Error(.notRunning) }
    public func currentSpeech() throws -> Output { try speaks() }
    @discardableResult public func moveForward() throws -> Output { try speaks() }
    @discardableResult public func moveBackward() throws -> Output { try speaks() }
    @discardableResult public func moveIn() throws -> Output { try speaks() }
    @discardableResult public func moveOut() throws -> Output { try speaks() }
}
@MainActor @preconcurrency public final class XCUIScreen: NSObject, XCUIScreenshotProviding {
    public static let main = XCUIScreen()
    public static var screens: [XCUIScreen] { [main] }
    public func screenshot() -> XCUIScreenshot {
        if XCUIApplication.isHome { unready("a picture of the home screen, which the phone shows while the app isn't in front") }
        return XCUIApplication().picture("Screenshot of main screen (ID 1)")
    }
    public override var description: String { "XCUIScreen (displayID: 1, main: YES, integrated)" }
}
@MainActor @preconcurrency public final class XCUIScreenshot: NSObject {
    public let pngRepresentation: Data
    /// As what it is put by
    let name: String
    init(_ d: Data, _ n: String) { (pngRepresentation, name) = (d, n) }
    public var image: UIImage { UIImage(data: pngRepresentation, scale: UIScreen.main.scale) ?? UIImage() }
    /// What of it is there, for somebody in an app that stands as it does: its px lie as those of the whole phone
    func part(_ r: CGRect) -> XCUIScreenshot {
        let i = image, whole = i.size
        return cut(i, switch i.imageOrientation {
        case .left: CGRect(x: whole.height - r.maxY, y: r.minX, width: r.height, height: r.width)
        case .right: CGRect(x: r.minY, y: whole.width - r.maxX, width: r.height, height: r.width)
        case .down: CGRect(x: whole.width - r.maxX, y: whole.height - r.maxY, width: r.width, height: r.height)
        default: r
        })
    }
    /// That of an app. Of one that lies, Apple's takes its frame for a place of the phone that stands: what is beside that is black, and something is missing.
    func app() -> XCUIScreenshot { let i = image; return i.imageOrientation == .left || i.imageOrientation == .right ? cut(i, CGRect(origin: .zero, size: i.size)) : self }
    private func cut(_ i: UIImage, _ r: CGRect) -> XCUIScreenshot {
        let k = UIScreen.main.scale, r = CGRect(x: r.minX * k, y: r.minY * k, width: r.width * k, height: r.height * k).integral
        guard let all = i.cgImage, r.width >= 1, r.height >= 1 else { return self }
        var part = all.cropping(to: r)
        if part?.width != Int(r.width) || part?.height != Int(r.height), let c = CGContext(data: nil, width: Int(r.width), height: Int(r.height), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) {
            c.setFillColor(CGColor(gray: 0, alpha: 1))
            c.fill(CGRect(origin: .zero, size: r.size))
            c.draw(all, in: CGRect(x: -r.minX, y: r.height + r.minY - CGFloat(all.height), width: CGFloat(all.width), height: CGFloat(all.height)))
            part = c.makeImage()
        }
        return part.map { XCUIScreenshot(UIImage(cgImage: $0, scale: k, orientation: i.imageOrientation).pngData() ?? Data(), name) } ?? self
    }
}
extension XCTCPUMetric { @MainActor public convenience init(application a: XCUIApplication) { self.init(_of: a.name) { a.used } } }
extension XCTHitchMetric { @MainActor public convenience init(application a: XCUIApplication) { self.init() } }
extension XCTMemoryMetric { @MainActor public convenience init(application a: XCUIApplication) { self.init(_of: a.name) { a.used } } }
extension XCTStorageMetric { @MainActor public convenience init(application a: XCUIApplication) { self.init(_of: a.name) { a.used } } }
extension XCTAttachment {
    @MainActor public convenience init(screenshot s: XCUIScreenshot) { self.init(data: s.pngRepresentation, uniformTypeIdentifier: "public.png"); name = s.name.isEmpty ? nil : s.name + ".png" }
    @MainActor public convenience init(screenshot s: XCUIScreenshot, quality: ImageQuality) { if quality == .original { self.init(screenshot: s) } else { self.init(data: s.image.jpegData(compressionQuality: quality == .low ? 0.3 : 0.7) ?? Data(), uniformTypeIdentifier: "public.jpeg"); name = s.name.isEmpty ? nil : s.name + ".jpeg" } }
}

