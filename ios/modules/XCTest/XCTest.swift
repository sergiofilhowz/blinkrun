import Foundation

// Tests as an iPhone runs them: on the main thread, one at a time, a new object for each. adapt.py writes down which there are,
// as there is no Objective-C runtime to ask.

public final class XCTestExpectation: NSObject, @unchecked Sendable {
    public let expectationDescription: String
    private let lock = NSLock()
    private var said = 0
    private var place = 0
    public var expectedFulfillmentCount = 1, isInverted = false, assertForOverFulfill = false
    nonisolated(unsafe) private static var order = 0
    public init(description d: String = "") { expectationDescription = d }
    public func fulfill(file: StaticString = #filePath, line: UInt = #line) {
        let over = lock.withLock { said += 1; if said == expectedFulfillmentCount { Self.order += 1; place = Self.order }; return said > expectedFulfillmentCount && assertForOverFulfill }
        if over { Going.fail("API violation - multiple calls made to -[XCTestExpectation fulfill] for \(expectationDescription).", "\(file)", line) }
    }
    var met: Bool { lock.withLock { said >= expectedFulfillmentCount } }
    var turn: Int { lock.withLock { place } }
}
public final class XCTAttachment: NSObject, @unchecked Sendable {
    public enum Lifetime: Int, Sendable { case deleteOnSuccess, keepAlways }
    public var name: String?, lifetime = Lifetime.deleteOnSuccess
    let what: Any?
    public init(string: String) { what = string }
    public init(data: Data) { what = data }
    public init(data: Data, uniformTypeIdentifier: String) { what = data }
    public init(image: AnyObject) { what = image }
    public init(contentsOfFile: URL) { what = contentsOfFile }
}
@MainActor public protocol XCTActivity { var name: String { get }; func add(_ a: XCTAttachment) }
@MainActor private struct Doing: XCTActivity { let name: String; func add(_ a: XCTAttachment) {} }
public enum XCTContext { @MainActor public static func runActivity<T>(named n: String, block: (any XCTActivity) throws -> T) rethrows -> T { print("    \(n)"); return try block(Doing(name: n)) } }

@MainActor public protocol XCTMetric {}
public final class XCTClockMetric: XCTMetric { public init() {} }
public final class XCTCPUMetric: XCTMetric { public init() {} }
public final class XCTMemoryMetric: XCTMetric { public init() {} }
public final class XCTMeasureOptions { public var iterationCount = 5; public init() {}; public static var `default`: XCTMeasureOptions { XCTMeasureOptions() } }
public final class NSInvocation: NSObject, @unchecked Sendable { public let selector: Selector; init(_ n: String) { selector = Selector(n) } }

@MainActor @preconcurrency open class XCTest: NSObject {
    open func setUp() async throws {}
    open func setUpWithError() throws {}
    open func setUp() {}
    open func tearDown() async throws {}
    open func tearDownWithError() throws {}
    open func tearDown() {}
}
@MainActor @preconcurrency open class XCTestCase: XCTest {
    public required override init() { super.init() }
    public fileprivate(set) var invocation: NSInvocation?
    open var name: String { "-[\(type(of: self)) \(invocation?.selector.name ?? "")]" }
    open var continueAfterFailure = true, executionTimeAllowance: TimeInterval = 600
    open class func setUp() {}
    open class func tearDown() {}
    fileprivate var goes: () -> Void = {}
    /// The whole of a test: what comes before it, itself, and what comes after.
    nonisolated open func invokeTest() { MainActor.assumeIsolated { goes() } }
    fileprivate var after: [() async throws -> Void] = [], open: [XCTestExpectation] = []
    public func addTeardownBlock(_ f: @escaping () async throws -> Void) { after.append(f) }
    public func addTeardownBlock(_ f: @escaping () -> Void) { after.append { f() } }
    public func add(_ a: XCTAttachment) {}

    public func expectation(description d: String) -> XCTestExpectation { let e = XCTestExpectation(description: d); e.assertForOverFulfill = true; open.append(e); return e }
    public func expectation(forNotification n: Notification.Name, object: Any?, notificationCenter c: NotificationCenter = .default, handler: ((Notification) -> Bool)? = nil) -> XCTestExpectation {
        let e = expectation(description: "Expect notification '\(n.rawValue)'")
        e.assertForOverFulfill = false
        nonisolated(unsafe) let handler = handler
        let token = c.addObserver(forName: n, object: object, queue: nil) { if handler?($0) ?? true { e.fulfill() } }
        after.append { c.removeObserver(token) }
        return e
    }
    /// How the wait went: nil, or what is wrong.
    private func judge(_ all: [XCTestExpectation], _ order: Bool) -> String? {
        let missing = all.filter { !$0.met && !$0.isInverted }.map { "\"\($0.expectationDescription)\"" }
        if !missing.isEmpty { return "Asynchronous wait failed: Exceeded timeout, with unfulfilled expectations: \(missing.joined(separator: ", "))." }
        if let wrong = all.first(where: { $0.isInverted && $0.met }) { return "Asynchronous wait failed: Fulfilled inverted expectation \"\(wrong.expectationDescription)\"." }
        let turns = all.filter { !$0.isInverted }.map(\.turn)
        return order && turns != turns.sorted() ? "Asynchronous wait failed: Fulfilled expectations out of order." : nil
    }
    private func done(_ all: [XCTestExpectation]) -> Bool { all.contains { $0.isInverted && $0.met } || all.allSatisfy { $0.met && !$0.isInverted } }
    public func wait(for all: [XCTestExpectation], timeout: TimeInterval = 60, enforceOrder: Bool = false, file: StaticString = #filePath, line: UInt = #line) {
        let end = Date(timeIntervalSinceNow: timeout)
        while !done(all), end.timeIntervalSinceNow > 0 { RunLoop.main.run(mode: .default, before: min(end, Date(timeIntervalSinceNow: 0.01))) }
        if let wrong = judge(all, enforceOrder) { Going.fail(wrong, "\(file)", line) }
    }
    public func waitForExpectations(timeout: TimeInterval, file: StaticString = #filePath, line: UInt = #line) { let all = open; open = []; wait(for: all, timeout: timeout, file: file, line: line) }
    public func fulfillment(of all: [XCTestExpectation], timeout: TimeInterval = 60, enforceOrder: Bool = false, file: StaticString = #filePath, line: UInt = #line) async {
        let end = Date(timeIntervalSinceNow: timeout)
        while !done(all), end.timeIntervalSinceNow > 0 { try? await Task.sleep(for: .milliseconds(2)) }
        if let wrong = judge(all, enforceOrder) { Going.fail(wrong, "\(file)", line) }
    }

    /// Once, not ten times: no time is kept here to compare with.
    public func measure(_ block: () -> Void) { measure(metrics: [], options: .default, block: block) }
    public func measure(options: XCTMeasureOptions, block: () -> Void) { measure(metrics: [], options: options, block: block) }
    public func measure(metrics: [any XCTMetric], block: () -> Void) { measure(metrics: metrics, options: .default, block: block) }
    public func measure(metrics: [any XCTMetric], options: XCTMeasureOptions, block: () -> Void) { let took = ContinuousClock().measure(block); print("    measured: \(took)") }
}

/// The tests of a class, as adapt.py writes them down.
@MainActor @preconcurrency public struct XCTSuite {
    public enum Way { case now(@MainActor (XCTestCase) throws -> Void), later(@MainActor (XCTestCase) async throws -> Void) }
    public let name: String, kind: XCTestCase.Type
    var tests: [(name: String, way: Way)] = []
    public var isEmpty: Bool { tests.isEmpty }
    public init(_ n: String, _ k: XCTestCase.Type) { (name, kind) = (n, k) }
    public mutating func add(_ n: String, _ f: @escaping @MainActor (XCTestCase) throws -> Void) { tests.append((n, .now(f))) }
    public mutating func add(later n: String, _ f: @escaping @MainActor (XCTestCase) async throws -> Void) { tests.append((n, .later(f))) }
    public var group: _TestGroup {
        var all = _TestGroup(name, begin: { kind.setUp() }, end: { kind.tearDown() })
        for t in tests { all.tests.append(("\(name)/\(t.name)", { _ = run(self, t.name, t.way) })) }
        return all
    }
}

/// Tests that go together, a class or a suite, whoever's they are: each says by itself what became of it, to `_TestReport`.
@MainActor public struct _TestGroup {
    public let name: String
    let begin: () -> Void, end: () -> Void
    public var tests: [(name: String, run: () -> Void)] = []
    public init(_ n: String, begin: @escaping () -> Void = {}, end: @escaping () -> Void = {}) { (name, self.begin, self.end) = (n, begin, end) }
}
/// What `blinkrun ios test` is told while the tests run: a line for each thing, through the file that BLINKRUN_TELL has the number of.
public enum _TestReport {
    nonisolated(unsafe) private static let to = ProcessInfo.processInfo.environment["BLINKRUN_TELL"].flatMap { Int32($0) }
    public static func tell(_ what: String, _ words: String = "") {
        guard let to else { return }
        let line = Array("\(what) \(words.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\n", with: "\\n"))\n".utf8)
        var at = 0
        while at < line.count { let n = line[at...].withUnsafeBytes { write(to, $0.baseAddress!, $0.count) }; if n <= 0 { return }; at += n }
    }
}
/// Runs the tests that the arguments name, in the order of the groups, inside of the app that `app` opens.
@MainActor public func _runTests(_ groups: [_TestGroup], app: () -> Void) -> Never {
    setenv("XCTestConfigurationFilePath", "blinkrun", 0)
    setvbuf(stdout, nil, _IOLBF, 0)
    signal(SIGPIPE, SIG_IGN)
    app()
    _TestReport.tell("open")
    let wanted = Set(CommandLine.arguments.dropFirst())
    for g in groups {
        let tests = g.tests.filter { wanted.contains($0.name) }
        if tests.isEmpty { continue }
        g.begin()
        for t in tests { t.run() }
        g.end()
    }
    _TestReport.tell("done")
    exit(0)
}

/// The test that is on.
enum Going {
    private static let lock = NSLock()
    nonisolated(unsafe) static var name = "", failures = 0
    static func fail(_ said: String, _ file: String, _ line: UInt) { lock.withLock { failures += 1 }; print("\(file):\(line): error: \(name) : \(said)"); _TestReport.tell("wrong", "\(file):\(line): \(said)") }
}

/// `--list` says which tests there are; `Class/test,Class/test…` or a file of them after `@` runs those, and nothing runs them all.
/// It is called on the main thread, outside of any task: so a test may wait for one, as on an iPhone. `app` opens the app that
/// they are inside of, before the first of them.
public func XCTMain(_ suites: [XCTSuite], app: () -> Void = {}) -> Never {
    setvbuf(stdout, nil, _IOLBF, 0)
    signal(SIGPIPE, SIG_IGN)
    let asked = CommandLine.arguments.dropFirst().first
    let failed = MainActor.assumeIsolated {
        if asked == "--list" { for s in suites { for t in s.tests { print("\(s.name)/\(t.name)") } }; return 0 }
        let words = asked.map { $0.hasPrefix("@") ? (try? String(contentsOfFile: String($0.dropFirst()), encoding: .utf8)) ?? "" : $0 }
        let wanted = words.map { Set($0.split(whereSeparator: { $0 == "," || $0.isNewline }).map(String.init)) }
        app()
        var failed = 0
        for s in suites {
            let tests = s.tests.filter { wanted == nil || wanted!.contains(s.name) || wanted!.contains("\(s.name)/\($0.name)") }
            guard !tests.isEmpty else { continue }
            s.kind.setUp()
            for t in tests { if !run(s, t.name, t.way) { failed += 1 } }
            s.kind.tearDown()
        }
        return failed
    }
    exit(failed == 0 ? 0 : 1)
}
/// Lets the main thread's work go on until the task is done.
@MainActor private func finish(_ f: @escaping @MainActor () async throws -> Void) throws {
    var ended: Result<Void, any Error>?
    Task { @MainActor in
        do { try await f(); ended = .success(()) } catch { ended = .failure(error) }
    }
    while ended == nil { _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1)) }
    try ended!.get()
}
/// Each test's own object lives until the last test is over, as in Apple's: what it made may still be asked for by work that goes on.
@MainActor private var kept: [XCTestCase] = []
@MainActor private func run(_ s: XCTSuite, _ name: String, _ way: XCTSuite.Way) -> Bool {
    (Going.name, Going.failures) = ("\(s.name).\(name)", 0)
    print("Test Case '\(s.name).\(name)' started")
    _TestReport.tell("began", "\(s.name)/\(name)")
    let began = ProcessInfo.processInfo.systemUptime, test = s.kind.init()
    kept.append(test)
    test.invocation = NSInvocation(name)
    var skipped: XCTSkip?
    func attempt(_ f: () throws -> Void) -> Bool {
        do { try f(); return true } catch let one as XCTSkip { skipped = skipped ?? one } catch is Unwrapped {} catch { Going.fail("failed: caught error: \"\(error)\"", "<unknown>", 0) }
        return false
    }
    test.goes = {
        if attempt({ try finish { try await test.setUp() }; try test.setUpWithError(); test.setUp() }) {
            _ = attempt { switch way { case .now(let f): try f(test); case .later(let f): try finish { try await f(test) } } }
        }
        while let f = test.after.popLast() { _ = attempt { try finish(f) } }
        _ = attempt { test.tearDown(); try test.tearDownWithError() }
        _ = attempt { try finish { try await test.tearDown() } }
    }
    test.invokeTest()
    test.goes = {}
    if let it = skipped?.skippedTestContext { print("\(it.file):\(it.line): \(Going.name) : Test skipped\(it.said)\(it.message.map { " - \($0)" } ?? "")") }
    let how = Going.failures > 0 ? "failed" : skipped != nil ? "skipped" : "passed"
    if let why = skipped?.message, how == "skipped" { _TestReport.tell("why", why) }
    _TestReport.tell(how)
    print("Test Case '\(Going.name)' \(how) (\(String(format: "%.3f", ProcessInfo.processInfo.systemUptime - began)) seconds)")
    return how != "failed"
}
