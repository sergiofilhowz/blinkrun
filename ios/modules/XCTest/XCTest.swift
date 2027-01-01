import Foundation

// Tests as an iPhone runs them: on the main thread, one at a time, a new object for each. The compiler writes down which there
// are (swift/src/lang/tests.kova), as there is no Objective-C runtime to ask.

// MARK: What is to go wrong

private func expect(_ why: String?, _ o: XCTExpectedFailure.Options) -> Expected? {
    guard o.isEnabled else { return nil }
    let e = Expected(why, o.isStrict, o.issueMatcher)
    Going.expected.append(e)
    return e
}
private func options(_ enabled: Bool?, _ strict: Bool?, _ f: ((XCTIssue) -> Bool)?) -> XCTExpectedFailure.Options {
    let o = XCTExpectedFailure.Options()
    (o.isEnabled, o.isStrict) = (enabled ?? true, strict ?? true)
    if let f { o.issueMatcher = f }
    return o
}
public func XCTExpectFailure(_ why: String? = nil, options o: XCTExpectedFailure.Options = .init()) { _ = expect(why, o) }
public func XCTExpectFailure(_ why: String? = nil, enabled: Bool? = nil, strict: Bool? = nil, issueMatcher: ((XCTIssue) -> Bool)? = nil) { _ = expect(why, options(enabled, strict, issueMatcher)) }
public func XCTExpectFailure<R>(_ why: String? = nil, options o: XCTExpectedFailure.Options = .init(), failingBlock f: () throws -> R) rethrows -> R { try within(why, o, f) }
public func XCTExpectFailure<R>(_ why: String? = nil, enabled: Bool? = nil, strict: Bool? = nil, failingBlock f: () throws -> R, issueMatcher: ((XCTIssue) -> Bool)? = nil) rethrows -> R { try within(why, options(enabled, strict, issueMatcher), f) }
private func within<R>(_ why: String?, _ o: XCTExpectedFailure.Options, _ f: () throws -> R) rethrows -> R {
    guard let e = expect(why, o) else { return try f() }
    defer { Going.expected.removeAll { $0 === e }; Going.missed(e) }
    return try f()
}
public final class XCTAttachment: NSObject, @unchecked Sendable {
    @_foreign("XCTAttachmentLifetime") public enum Lifetime: Int, Sendable { case deleteOnSuccess = 1, keepAlways = 0 }
    @_foreign("XCTImageQuality") public enum ImageQuality: Int, Sendable { case original, medium, low }
    public var name: String?, lifetime = Lifetime.deleteOnSuccess, userInfo: [AnyHashable: Any]?
    public let uniformTypeIdentifier: String
    let payload: Data?
    public init(uniformTypeIdentifier t: String?, name: String?, payload: Data?, userInfo: [AnyHashable: Any]? = nil) { (uniformTypeIdentifier, self.name, self.payload, self.userInfo) = (t ?? "public.data", name, payload, userInfo) }
    public convenience init(string: String) { self.init(uniformTypeIdentifier: "public.plain-text", name: nil, payload: Data(string.utf8)) }
    public convenience init(data: Data) { self.init(uniformTypeIdentifier: "public.data", name: nil, payload: data) }
    public convenience init(data: Data, uniformTypeIdentifier t: String) { self.init(uniformTypeIdentifier: t, name: nil, payload: data) }
    public convenience init(contentsOfFile u: URL) { self.init(contentsOfFile: u, uniformTypeIdentifier: "public.data") }
    public convenience init(contentsOfFile u: URL, uniformTypeIdentifier t: String) { self.init(uniformTypeIdentifier: t, name: u.lastPathComponent, payload: try? Data(contentsOf: u)) }
    public convenience init(image: UIImage, quality: ImageQuality = .original) { self.init(uniformTypeIdentifier: quality == .original ? "public.png" : "public.jpeg", name: nil, payload: quality == .original ? image.pngData() : image.jpegData(compressionQuality: quality == .medium ? 0.7 : 0.3)) }
    public convenience init(plistObject o: Any) { self.init(uniformTypeIdentifier: "com.apple.property-list", name: nil, payload: try? PropertyListSerialization.data(fromPropertyList: o, format: .binary, options: 0)) }
    public convenience init(archivableObject o: any NSSecureCoding, uniformTypeIdentifier t: String = "public.data") { self.init(uniformTypeIdentifier: t, name: nil, payload: try? NSKeyedArchiver.archivedData(withRootObject: o, requiringSecureCoding: true)) }
}
@MainActor public protocol XCTActivity: NSObjectProtocol { var name: String { get }; func add(_ a: XCTAttachment) }
@MainActor private final class Doing: NSObject, XCTActivity { let name: String; init(_ n: String) { name = n }; func add(_ a: XCTAttachment) { a.keep() } }
public final class XCTContext: NSObject {
    @MainActor private static var depth = 0
    @MainActor public class func runActivity<T>(named n: String, block: (any XCTActivity) throws -> T) rethrows -> T {
        print(String(repeating: "    ", count: depth + 1) + n)
        depth += 1
        defer { depth -= 1 }
        return try block(Doing(n))
    }
}
extension XCTAttachment {
    /// Written where BLINKRUN_ATTACHMENTS says, if it says so.
    func keep() {
        guard let to = ProcessInfo.processInfo.environment["BLINKRUN_ATTACHMENTS"], let payload else { return }
        let end = ["public.png": "png", "public.jpeg": "jpg", "public.plain-text": "txt", "com.apple.property-list": "plist"][uniformTypeIdentifier] ?? "data"
        let folder = URL(fileURLWithPath: to).appendingPathComponent(Going.name.replacingOccurrences(of: "/", with: "."))
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        Going.kept += 1
        try? payload.write(to: folder.appendingPathComponent("\(Going.kept) \((name ?? "attachment").replacingOccurrences(of: "/", with: "-")).\(end)"))
    }
}
public final class NSInvocation: NSObject, @unchecked Sendable { public let selector: Selector; init(_ n: String) { selector = Selector(n) } }

// MARK: A test

@MainActor @preconcurrency open class XCTest: NSObject {
    open func setUp() async throws {}
    open func setUpWithError() throws {}
    open func setUp() {}
    open func tearDown() async throws {}
    open func tearDownWithError() throws {}
    open func tearDown() {}
    open var name: String { "" }
    open var testCaseCount: Int { 1 }
    open var testRunClass: AnyClass? { XCTestCaseRun.self }
    public internal(set) var testRun: XCTestRun?
}
@MainActor @preconcurrency open class XCTestCase: XCTest {
    public required override init() { super.init() }
    public fileprivate(set) var invocation: NSInvocation?
    open override var name: String { "-[\(type(of: self)) \(invocation?.selector.name ?? "")]" }
    open var continueAfterFailure = true { didSet { Going.stops = !continueAfterFailure } }
    open var executionTimeAllowance: TimeInterval = 600
    open class func setUp() {}
    open class func tearDown() {}
    open class var defaultMetrics: [any XCTMetric] { [XCTClockMetric()] }
    open class var defaultMeasureOptions: XCTMeasureOptions { .default }
    open class var defaultPerformanceMetrics: [XCTPerformanceMetric] { [.wallClockTime] }
    fileprivate var goes: () -> Void = {}
    /// The whole of a test: what comes before it, itself, and what comes after.
    nonisolated open func invokeTest() { MainActor.assumeIsolated { goes() } }
    /// Something is wrong with it. Who overrides this may change what is said, or keep it to itself.
    nonisolated open func record(_ issue: XCTIssue) { Going.take(issue, self) }
    /// Where something went wrong that doesn't say so itself
    var place: XCTSourceCodeLocation?
    fileprivate var after: [() async throws -> Void] = [], open: [XCTestExpectation] = []
    public func addTeardownBlock(_ f: @escaping () async throws -> Void) { after.append(f) }
    public func addTeardownBlock(_ f: @escaping () throws -> Void) { after.append { try f() } }
    public func add(_ a: XCTAttachment) { a.keep() }

    // MARK: Waiting

    private func opened<E: XCTestExpectation>(_ e: E) -> E { open.append(e); return e }
    public func expectation(description d: String) -> XCTestExpectation { let e = XCTestExpectation(description: d); e.assertForOverFulfill = true; return opened(e) }
    public func expectation(forNotification n: Notification.Name, object: Any?, notificationCenter c: NotificationCenter = .default, handler: ((Notification) -> Bool)? = nil) -> XCTestExpectation {
        let e = XCTNSNotificationExpectation(name: n, object: object, notificationCenter: c)
        e.handler = handler
        return opened(e)
    }
    public func expectation(for p: NSPredicate, evaluatedWith o: Any?, handler: (() -> Bool)? = nil) -> XCTestExpectation { let e = XCTNSPredicateExpectation(predicate: p, object: o); e.handler = handler; return opened(e) }
    public func keyValueObservingExpectation(for o: Any, keyPath: String, expectedValue: Any?) -> XCTestExpectation { opened(XCTKVOExpectation(keyPath: keyPath, object: o, expectedValue: expectedValue)) }
    public func keyValueObservingExpectation(for o: Any, keyPath: String, handler: ((Any, [AnyHashable: Any]) -> Bool)? = nil) -> XCTestExpectation { let e = XCTKVOExpectation(keyPath: keyPath, object: o); e.handler = handler; return opened(e) }
    public func expectation<T: NSObject, V: Equatable>(that k: KeyPath<T, V>, on o: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], willEqual v: V) -> XCTKeyPathExpectation<T, V> { opened(XCTKeyPathExpectation(keyPath: k, observedObject: o, options: options, expectedValue: v)) }
    public func expectation<T: NSObject, V>(that k: KeyPath<T, V>, on o: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], willSatisfy f: XCTKeyPathExpectation<T, V>.SynchronousFilter? = nil) -> XCTKeyPathExpectation<T, V> { opened(XCTKeyPathExpectation(keyPath: k, observedObject: o, options: options, filter: f)) }
    @_disfavoredOverload public func expectation<T: NSObject, V>(that k: KeyPath<T, V>, on o: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], willSatisfy f: XCTKeyPathExpectation<T, V>.AsynchronousFilter?) -> XCTKeyPathExpectation<T, V> { opened(XCTKeyPathExpectation(keyPath: k, observedObject: o, options: options, filter: f)) }
    private func say(_ s: XCTWaiter.State, _ timeout: TimeInterval, _ file: StaticString, _ line: UInt) { if let wrong = XCTWaiter.wrong(s, timeout) { Going.fail(wrong, "\(file)", line) } }
    public func wait(for all: [XCTestExpectation], timeout: TimeInterval = .infinity, enforceOrder: Bool = false, file: StaticString = #filePath, line: UInt = #line) { say(XCTWaiter.watch(all, timeout, enforceOrder), timeout, file, line) }
    public func waitForExpectations(timeout: TimeInterval, file: StaticString = #filePath, line: UInt = #line, handler: (((any Error)?) -> Void)? = nil) {
        let all = open.filter { !$0.isAwaited }, s = XCTWaiter.watch(all, timeout, false)
        switch s { case .met: handler?(nil); case .missing: handler?(XCTestError(.timeoutWhileWaiting)); default: handler?(XCTestError(.failureWhileWaiting)) }
        say(s, timeout, file, line)
    }
    public func fulfillment(of all: [XCTestExpectation], timeout: TimeInterval = .infinity, enforceOrder: Bool = false, file: StaticString = #filePath, line: UInt = #line) async { say(await XCTWaiter.watch(all, timeout, enforceOrder), timeout, file, line) }

    // MARK: Measuring

    private var measuring: Measuring?
    public func startMeasuring() { measuring?.start() }
    public func stopMeasuring() { measuring?.stop() }
    public func measure(_ block: () -> Void) { measureMetrics([.wallClockTime], automaticallyStartMeasuring: true, for: block) }
    public func measureMetrics(_ metrics: [XCTPerformanceMetric], automaticallyStartMeasuring auto: Bool, for block: () -> Void) {
        let m = Measuring([], auto ? [] : .manuallyStart), place = _callerLine().split(separator: ":").dropLast().joined(separator: ":")
        measuring = m
        defer { measuring = nil }
        let all = (0..<10).map { _ in let t = m.turn(block); return Double(t.1.absoluteTime - t.0.absoluteTime) / 1e9 }
        for n in metrics { Measuring.tell("Time", "seconds", n.rawValue, .prefersSmaller, all, place, Going.words(self)) }
    }
    public func measure(options: XCTMeasureOptions, block: () -> Void) { measure(metrics: Self.defaultMetrics, options: options, block: block) }
    public func measure(metrics: [any XCTMetric], block: () -> Void) { measure(metrics: metrics, options: Self.defaultMeasureOptions, block: block) }
    /// The first time doesn't count.
    public func measure(metrics: [any XCTMetric], options: XCTMeasureOptions, block: () -> Void) {
        let place = _callerLine().split(separator: ":").dropLast().joined(separator: ":")
        defer { measuring = nil }
        var turns: [[XCTPerformanceMeasurement]] = [], told: [(Measuring, [any XCTMetric], (XCTPerformanceMeasurementTimestamp, XCTPerformanceMeasurementTimestamp))] = []
        for _ in 0...max(0, options.iterationCount) {
            let all = metrics.map { $0.copy(with: nil) as! any XCTMetric }, m = Measuring(all, options.invocationOptions)
            measuring = m
            told.append((m, all, m.turn(block)))
        }
        for t in told { turns.append(t.1.flatMap { (try? $0.reportMeasurements(from: t.2.0, to: t.2.1)) ?? [] }) }
        turns.removeFirst()
        for (i, one) in (turns.first ?? []).enumerated() {
            Measuring.tell(one.displayName, one.unitSymbol, one.identifier, one.polarity, turns.compactMap { i < $0.count ? $0[i].doubleValue : nil }, place, Going.words(self))
        }
    }
}

/// The tests of a class, as the compiler writes them down.
@MainActor @preconcurrency public struct XCTSuite {
    public enum Way { case now(@MainActor (XCTestCase) throws -> Void), later(@MainActor (XCTestCase) async throws -> Void) }
    public let name: String, kind: XCTestCase.Type
    var tests: [(name: String, way: Way)] = []
    public var isEmpty: Bool { tests.isEmpty }
    let file: String
    public init(_ n: String, _ k: XCTestCase.Type, _ f: String = #filePath) { (name, kind, file) = (n, k, f) }
    public mutating func add(_ n: String, _ f: @escaping @MainActor (XCTestCase) throws -> Void) { tests.append((n, .now(f))) }
    public mutating func add(later n: String, _ f: @escaping @MainActor (XCTestCase) async throws -> Void) { tests.append((n, .later(f))) }
    public var group: _TestGroup {
        let suite = XCTestSuite(name: name), run = XCTestSuiteRun(test: suite), center = XCTestObservationCenter.shared
        suite.testRun = run
        var all = _TestGroup(name, begin: { run.start(); center.tell { $0.testSuiteWillStart(suite) }; kind.setUp() }, end: { kind.tearDown(); run.stop(); center.tell { $0.testSuiteDidFinish(suite) } })
        for t in tests {
            all.tests.append(("\(name)/\(t.name)", { let c = _run(self, t.name, t.way); suite.addTest(c); if let r = c.testRun { run.addTestRun(r) } }))
        }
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
/// Runs the tests that the arguments name, in the order of the groups, inside of the app that `app` opens. Those of the interface
/// open it themselves, as another process: that one is `asked`, and the one that `asks` has no app in it.
@MainActor public func _runTests(_ groups: [_TestGroup], app: () -> Void) -> Never {
    let stage = ProcessInfo.processInfo.environment["BLINKRUN_STAGE"]
    setvbuf(stdout, nil, _IOLBF, 0)
    if stage == "asked" { app(); exit(0) }
    setenv("XCTestConfigurationFilePath", "", 0)
    signal(SIGPIPE, SIG_IGN)
    if stage != "asks" { app() }
    _TestReport.tell("open")
    let bundle = ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"].flatMap { Bundle(path: $0) } ?? .main
    XCTestObservationCenter.shared.tell { $0.testBundleWillStart(bundle) }
    let wanted = Set(CommandLine.arguments.dropFirst())
    for g in groups {
        let tests = g.tests.filter { wanted.contains($0.name) }
        if tests.isEmpty { continue }
        g.begin()
        for t in tests { t.run() }
        g.end()
    }
    XCTestObservationCenter.shared.tell { $0.testBundleDidFinish(bundle) }
    _TestReport.tell("done")
    exit(0)
}

/// The test that is on.
enum Going {
    private static let lock = NSLock()
    /// `kept`: how many things it had put by
    nonisolated(unsafe) static var name = "", file = "", kept = 0, test: XCTestCase?
    /// What is to go wrong, the last one asked for at the end.
    nonisolated(unsafe) static var expected: [Expected] = []
    /// The test ends with the first thing that is wrong.
    nonisolated(unsafe) static var stops = false
    /// As Apple's names a test in what it writes
    static func words(_ c: XCTestCase) -> String { let n = name.split(separator: ".", maxSplits: 1); return n.count == 2 ? "-[\(n[0]) \(n[1])]" : name }

    /// Something is wrong there; `ends`: whatever the test says, it goes on no longer.
    static func fail(_ said: String, _ file: String, _ line: UInt, _ type: XCTIssue.IssueType = .assertionFailure, error: (any Error)? = nil, detail: String? = nil, ends: Bool = false) {
        let place = file == "<unknown>" ? nil : XCTSourceCodeLocation(filePath: file, lineNumber: Int(line))
        let issue = XCTIssue(type: type, compactDescription: said, detailedDescription: detail, sourceCodeContext: XCTSourceCodeContext(location: place), associatedError: error), had = test?.testRun?.totalFailureCount ?? 0
        if let test { test.record(issue) } else { tell(issue) }
        if ends || stops && (test?.testRun?.totalFailureCount ?? 0) > had, Thread.isMainThread { _leaveBody() }
    }
    /// What nobody may do: Apple's throws an exception of Objective-C, which ends the test.
    static func breaks(_ said: String, _ name: String = "NSInternalInconsistencyException") { let (f, l) = caller(); fail("\(said) (\(name))", f, l, .uncaughtException, detail: "failed: caught \"\(name)\", \"\(said)\"", ends: true) }
    static func caller() -> (String, UInt) { place(_callerLine()) }
    static func place(_ s: String) -> (String, UInt) { let p = s.split(separator: ":"); return p.count > 1 ? (p.dropLast(2).joined(separator: ":"), UInt(p[p.count - 2]) ?? 0) : ("<unknown>", 0) }
    private static func tell(_ i: XCTIssue) {
        let at = i.sourceCodeContext.location?.words ?? "<unknown>:0"
        print("\(at): \(i.isFailure ? "error" : "warning"): \(name) : \(i.compactDescription)")
        if i.isFailure { _TestReport.tell("wrong", "\(at): \(i.compactDescription)") }
    }
    /// What becomes of it, once the test has let it through.
    static func take(_ issue: XCTIssue, _ c: XCTestCase) {
        var issue = issue
        if issue.sourceCodeContext.location == nil {
            let at = MainActor.assumeIsolated { c.place } ?? XCTSourceCodeLocation(filePath: file, lineNumber: 0)
            issue.sourceCodeContext = XCTSourceCodeContext(callStack: issue.sourceCodeContext.callStack, location: at)
        }
        if issue.isFailure, issue.type != .unmatchedExpectedFailure, let e = lock.withLock({ expected }).last(where: { $0.takes(issue) }) {
            e.count += 1
            print("\(issue.sourceCodeContext.location?.words ?? "<unknown>:0"): Expected failure in \(words(c)): \(issue.compactDescription)\(e.why.map { " Reason: (\($0))" } ?? "")")
            let done = XCTExpectedFailure(e.why, issue)
            return XCTestObservationCenter.shared.tell { $0.testCase(c, didRecord: done) }
        }
        lock.withLock { MainActor.assumeIsolated { c.testRun }?.record(issue) }
        let told = issue
        XCTestObservationCenter.shared.tell { $0.testCase(c, didRecord: told) }
        tell(issue)
    }
    /// Something was to go wrong and didn't.
    static func missed(_ e: Expected) {
        guard e.strict, e.count == 0 else { return }
        test?.place = place(e.made).0 == "<unknown>" ? nil : XCTSourceCodeLocation(filePath: place(e.made).0, lineNumber: Int(place(e.made).1))
        fail("Expected failure\(e.why.map { " '\($0)'" } ?? "") but none recorded", "<unknown>", 0, .unmatchedExpectedFailure)
        test?.place = nil
    }
}
final class Expected {
    let why: String?, strict: Bool, takes: (XCTIssue) -> Bool, made = _callerLine()
    var count = 0
    init(_ w: String?, _ s: Bool, _ t: @escaping (XCTIssue) -> Bool) { (why, strict, takes) = (w, s, t) }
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
@MainActor func _run(_ s: XCTSuite, _ name: String, _ way: XCTSuite.Way) -> XCTestCase {
    print("Test Case '\(s.name).\(name)' started")
    _TestReport.tell("began", "\(s.name)/\(name)")
    let test = s.kind.init(), run = XCTestCaseRun(test: test), center = XCTestObservationCenter.shared
    (Going.name, Going.file, Going.kept, Going.stops, Going.expected, Going.test) = ("\(s.name).\(name)", s.file, 0, false, [], test)
    kept.append(test)
    (test.invocation, test.testRun) = (NSInvocation(name), run)
    run.start()
    _ = _thrownLine()
    center.tell { $0.testCaseWillStart(test) }
    var skipped: XCTSkip?
    func attempt(_ f: () throws -> Void) -> Bool {
        do { try f(); return true } catch let one as XCTSkip { skipped = skipped ?? one } catch is Unwrapped {} catch {
            test.place = { $0.0 == "<unknown>" ? nil : XCTSourceCodeLocation(filePath: $0.0, lineNumber: Int($0.1)) }(Going.place(_thrownLine()))
            Going.fail("failed: caught error: \"\(error)\"", "<unknown>", 0, .thrownError, error: error)
            test.place = nil
        }
        return false
    }
    test.goes = {
        // Without `continueAfterFailure` what is wrong ends what is being done, and what comes after the test is done still.
        _runBody {
            if attempt({ try finish { try await test.setUp() }; try test.setUpWithError(); test.setUp() }) {
                _ = attempt { switch way { case .now(let f): try f(test); case .later(let f): try finish { try await f(test) } } }
                for e in test.open where !e.isAwaited { let p = Going.place(e.made); Going.fail("Failed due to unwaited expectation '\(e.expectationDescription)'.", p.0, p.1, .uncaughtException) }
            }
        }
        Going.stops = false
        while let f = test.after.popLast() { _ = attempt { try finish(f) } }
        _ = attempt { test.tearDown(); try test.tearDownWithError() }
        _ = attempt { try finish { try await test.tearDown() } }
        let left = Going.expected
        Going.expected = []
        left.forEach(Going.missed)
    }
    test.invokeTest()
    test.goes = {}
    if skipped != nil { run.skip() }
    run.stop()
    center.tell { $0.testCaseDidFinish(test) }
    if let it = skipped?.skippedTestContext { print("\(it.file):\(it.line): \(Going.words(test)) : Test skipped\(it.said)\(it.message.map { " - \($0)" } ?? "")") }
    let how = run.totalFailureCount > 0 ? "failed" : skipped != nil ? "skipped" : "passed"
    if let why = skipped?.message, how == "skipped" { _TestReport.tell("why", why) }
    _TestReport.tell(how)
    print("Test Case '\(Going.name)' \(how) (\(String(format: "%.3f", run.totalDuration)) seconds)")
    Going.test = nil
    return test
}
