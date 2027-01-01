import Foundation
import Native

// How tests are put together and run. The compiler writes down which there are (swift/src/lang/tests.kova), as there is no
// Objective-C runtime to ask.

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
    public var group: _TestGroup { var g = _TestGroup(name); g.suite = self; g.suite!.tests.sort { $0.name < $1.name }; return g }
}
/// Tests that go together, a class of XCTest's or a suite of Swift Testing's. Each of the latter says by itself what became of it,
/// to `_TestReport`.
@MainActor public struct _TestGroup {
    public let name: String
    public var tests: [(name: String, run: () -> Void)] = []
    var suite: XCTSuite?
    /// What runs all those that were asked for, when each says only that it was
    public static var together: (() -> Void)?
    public init(_ n: String) { name = n }
}
/// The classes with tests that there are.
@MainActor enum Tests {
    static var all: [XCTSuite] = [], byKind: [ObjectIdentifier: Int] = [:]
    nonisolated(unsafe) static var module = ""
    /// There are other bundles, which may have classes that are called the same.
    nonisolated(unsafe) static var several = false
    static func add(_ s: XCTSuite) { byKind[ObjectIdentifier(s.kind)] = all.count; all.append(s) }
    static func of(_ k: XCTestCase.Type) -> XCTSuite? { byKind[ObjectIdentifier(k)].map { all[$0] } }
    /// The name of a method without what Objective-C adds for one that throws or is waited for
    nonisolated static func plain(_ s: String) -> String { for end in ["AndReturnError:", "WithCompletionHandler:"] where s.hasSuffix(end) { return String(s.dropLast(end.count)) }; return s }
    /// What a test does: as it was written down, or the method that has the name.
    static func way(_ c: XCTestCase) -> XCTSuite.Way? {
        let name = c.method
        if name.isEmpty { return nil }
        if let t = of(type(of: c))?.tests.first(where: { $0.name == name }) { return t.way }
        return _message(c, name, 0).map { call in .now { _ = call($0, nil, nil) } }
    }
    /// A class without the name of its module, as the program that runs the tests names it
    static func name(_ k: AnyClass) -> String { let n = String(reflecting: k); return n.firstIndex(of: ".").map { String(n[n.index(after: $0)...]) } ?? n }
    static func name(_ c: XCTestCase) -> String { "\(name(type(of: c)))/\(c.method)" }
}

/// Tests that go together, and suites of them.
@MainActor @preconcurrency open class XCTestSuite: XCTest {
    private let called: String
    /// The class that all are of: what it does before and after them goes around them.
    private let kind: XCTestCase.Type?
    open private(set) var tests: [XCTest] = []
    public init(name: String) { (called, kind) = (name, nil); super.init() }
    public init(forTestCaseClass k: AnyClass) {
        let k = k as? XCTestCase.Type
        (called, kind) = (k.map { "\($0)" } ?? "", k)
        super.init()
        for i in k?.testInvocations ?? [] {
            // Should the making of it end the process, it is this one that did
            _TestReport.tell("making", "\(Tests.name(k!))/\(Tests.plain(i.selector.name))")
            let ways = k!.runsForEachTargetApplicationUIConfiguration ? _Configuration.all : []
            if ways.isEmpty { addTest(k!.init(invocation: i)) }
            for w in ways { let one = k!.init(invocation: NSInvocation(i.selector)); one.configuration = w; addTest(one) }
        }
    }
    /// `Class` or `Class/test`, of any module or of the one that is named before it
    public convenience init(forTestCaseWithName n: String) {
        let parts = n.split(separator: "/", maxSplits: 1).map(String.init), of = parts.first ?? ""
        self.init(name: of)
        guard let s = Tests.all.first(where: { $0.name == of || "\(Tests.module).\($0.name)" == of }) else { return }
        for t in s.tests where parts.count < 2 || t.name == parts[1] { addTest(s.kind.init(selector: Selector(t.name))) }
    }
    public convenience init(forBundlePath p: String) { self.init(name: URL(fileURLWithPath: p).lastPathComponent); for s in Tests.all { addTest(s.kind.defaultTestSuite) } }
    open class var `default`: XCTestSuite { let s = XCTestSuite(name: "All tests"); s.addTest(XCTestSuite(forBundlePath: _testBundle.bundlePath)); return s }
    open func addTest(_ t: XCTest) { tests.append(t) }
    func keep(_ f: (XCTest) -> Bool) { tests = tests.filter(f) }
    open override var name: String { called }
    open override var testCaseCount: Int { tests.reduce(0) { $0 + $1.testCaseCount } }
    open override var testRunClass: AnyClass? { XCTestSuiteRun.self }
    open override func perform(_ run: XCTestRun) {
        testRun = run
        // All that it had others have taken.
        if Going.now == nil, kind != nil, !tests.isEmpty, tests.allSatisfy({ ($0 as? XCTestCase).map { Turns.isGone(Tests.name($0)) } ?? false }) { run.start(); return run.stop() }
        let center = XCTestObservationCenter.shared
        run.start()
        print("Test Suite '\(name)' started at \(moment(run.startDate)).")
        center.tell { $0.testSuiteWillStart(self) }
        Going.suites.append(self)
        setUp()
        kind?.setUp()
        for t in tests {
            if Going.now == nil, let one = t as? XCTestCase, !Turns.takes(Tests.name(one)) { continue }
            t.run()
            if let r = t.testRun { (run as? XCTestSuiteRun)?.addTestRun(r) }
        }
        kind?.tearDown()
        tearDown()
        Going.suites.removeLast()
        run.stop()
        center.tell { $0.testSuiteDidFinish(self) }
        func count(_ n: Int, _ s: String) -> String { "\(n) \(s)\(n == 1 ? "" : "s")" }
        print("Test Suite '\(name)' \(run.hasSucceeded ? "passed" : "failed") at \(moment(run.stopDate)).\n\t Executed \(count(run.executionCount, "test")), with \(run.skipCount > 0 ? count(run.skipCount, "test") + " skipped and " : "")\(count(run.totalFailureCount, "failure")) (\(run.unexpectedExceptionCount) unexpected) in \(String(format: "%.3f (%.3f)", run.testDuration, run.totalDuration)) seconds")
    }
}
private func moment(_ d: Date?) -> String { _logged(d ?? Date()) }
/// Lets the main thread's work go on until `f` has called what it is given.
@MainActor private func finish(_ f: (@escaping ((any Error)?) -> Void) -> Void) throws {
    final class Box: @unchecked Sendable { let lock = NSLock(); var ended: Result<Void, any Error>? }
    let box = Box()
    f { e in
        box.lock.withLock { if box.ended == nil { box.ended = e.map { .failure($0) } ?? .success(()) } }
        if !Thread.isMainThread { DispatchQueue.main.async {} }
    }
    while true {
        if let r = box.lock.withLock({ box.ended }) { return try r.get() }
        _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1))
    }
}
@MainActor private func finish(_ f: @escaping @MainActor () async throws -> Void) throws { try finish { done in Task { @MainActor in do { try await f(); done(nil) } catch { done(error) } } } }

/// What belongs to the main actor, from wherever something went wrong: a failure is heard on the thread that has it, which may be one that the main one waits for.
/// Threads take turns here, so nobody else is at it meanwhile.
func here<T>(_ f: @MainActor () throws -> T) rethrows -> T { try withoutActuallyEscaping(f) { try unsafeBitCast($0, to: (() throws -> T).self)() } }

/// What is to be seen where a test fails, from who drives an app: name, data and type of each
public nonisolated(unsafe) var _seesFailure: (@MainActor () -> [(String, Data, String)])?

/// A test that is on. One begun by hand inside of another has its own.
final class Going: @unchecked Sendable {
    let test: XCTestCase
    /// Where the class is, for what says of no line that it is there
    private let file: String
    let began = ProcessInfo.processInfo.systemUptime
    /// What is to go wrong, the last one asked for at the end
    private var expected: [Expected] = [], skipped: XCTSkip?
    /// What it has put by: a file goes again with a test that was good, unless it is to stay
    var kept: [(file: URL, always: Bool)] = []
    var warned: [String] = []
    /// Of how many failures there is a picture
    private var seen = 0
    nonisolated(unsafe) static var now: Going?, suites: [XCTestSuite] = []
    private static let lock = NSLock()
    @MainActor private init(_ c: XCTestCase) { (test, file) = (c, Tests.of(type(of: c))?.file ?? "<unknown>") }

    /// From its first event to its last
    @MainActor static func through(_ c: XCTestCase, _ run: XCTestRun) {
        let outer = now, me = Going(c), center = XCTestObservationCenter.shared, words = words(c)
        (now, c.going) = (me, me)
        let depth = XCTContext.depth
        XCTContext.depth = 0
        defer { XCTContext.depth = depth }
        defer { (now, c.going) = (outer, nil) }
        if outer == nil { _TestReport.mark(); _TestReport.tell("began", Tests.name(c)) }
        run.start()
        print("Test Case '\(words)' started.")
        _ = _thrownLine()
        center.tell { $0.testCaseWillStart(c) }
        c.invokeTest()
        if me.skipped != nil { run.skip() }
        run.stop()
        center.tell { $0.testCaseDidFinish(c) }
        if let it = me.skipped?.skippedTestContext { print("\(it.file):\(it.line): \(words) : Test skipped\(it.said)\(it.message.map { it.said == ": \($0)" ? "" : " - \($0)" } ?? "")") }
        if outer == nil { for one in me.warned { _TestReport.tell("wrong", one) } }
        let how = run.totalFailureCount > 0 ? "failed" : me.skipped != nil ? "skipped" : "passed"
        print("Test Case '\(words)' \(how) (\(String(format: "%.3f", run.totalDuration)) seconds).")
        for one in me.kept { if one.always || how == "failed" { _TestReport.tell("kept", one.file.path) } else { try? FileManager.default.removeItem(at: one.file) } }
        guard outer == nil else { return }
        if let why = me.skipped?.message, how == "skipped" { _TestReport.tell("why", why) }
        _TestReport.mark()
        _TestReport.tell(how)
    }
    @MainActor private func attempt(_ f: () throws -> Void) -> Bool {
        do { try f(); return true } catch let one as XCTSkip { skipped = skipped ?? one } catch is UnwrappingOptional {} catch where String(reflecting: type(of: error)) == "Testing.ExpectationFailedError" {} catch {
            test.place = { $0.0 == "<unknown>" ? nil : XCTSourceCodeLocation(filePath: $0.0, lineNumber: Int($0.1)) }(Going.place(_thrownLine()))
            Going.fail("failed: caught error: \"\(error)\"", "<unknown>", 0, .thrownError, error: error)
            test.place = nil
        }
        return false
    }
    /// What `invokeTest` does.
    @MainActor func all() {
        let test = test
        // Without `continueAfterFailure` what is wrong ends what is being done, and what comes after the test is done still.
        _runBody { [self] in
            if attempt({ try finish { test.setUp(completion: $0) }; try test.setUpWithError(); test.setUp() }) {
                _ = attempt { switch Tests.way(test) { case .now(let f): try f(test); case .later(let f): try finish { try await f(test) }; case nil: break } }
                for e in test.open where !e.isAwaited { let p = Going.place(e.made); Going.fail("Failed due to unwaited expectation '\(e.expectationDescription)'.", p.0, p.1, .uncaughtException) }
            }
        }
        ends = false
        XCTContext.depth = 0
        while let f = test.after.popLast() { _ = attempt { try finish(f) } }
        _ = attempt { test.tearDown(); try test.tearDownWithError() }
        _ = attempt { try finish { test.tearDown(completion: $0) } }
        let left = expected
        expected = []
        left.forEach(missed)
    }
    /// Whether what is wrong may end it still: what comes after the test is done in any case.
    private var ends = true

    /// As Apple's names a test in what it writes
    @MainActor static func words(_ c: XCTestCase) -> String { "-[\(NSStringFromClass(type(of: c))) \(c.method)]" }

    /// Something is wrong there; `ends`: whatever the test says, it goes on no longer.
    static func fail(_ said: String, _ file: String, _ line: UInt, _ type: XCTIssue.IssueType = .assertionFailure, error: (any Error)? = nil, detail: String? = nil, ends: Bool = false) {
        let place = file == "<unknown>" ? nil : XCTSourceCodeLocation(filePath: file, lineNumber: Int(line))
        let issue = XCTIssue(type: type, compactDescription: said, detailedDescription: detail, sourceCodeContext: XCTSourceCodeContext(location: place), associatedError: error)
        guard let me = now else { return _hearsBeside?(said, file, Int(line)) == true ? () : aside(issue) }
        let had = here { me.test.testRun }?.totalFailureCount ?? 0
        me.test.record(issue)
        let (more, stops) = here { ((me.test.testRun?.totalFailureCount ?? 0) > had, !me.test.continueAfterFailure) }
        if me.ends, ends || stops && more, Thread.isMainThread { _leaveBody() }
    }
    /// What nobody may do: Apple's throws an exception of Objective-C, which ends the test.
    static func breaks(_ said: String, _ name: String = "NSInternalInconsistencyException") { let (f, l) = caller(); fail("\(said) (\(name))", f, l, .uncaughtException, detail: "failed: caught \"\(name)\", \"\(said)\"", ends: true) }
    static func caller() -> (String, UInt) { place(_callerLine()) }
    static func place(_ s: String) -> (String, UInt) { let p = s.split(separator: ":"); return p.count > 1 ? (p.dropLast(2).joined(separator: ":"), UInt(p[p.count - 2]) ?? 0) : ("<unknown>", 0) }
    private static func tell(_ i: XCTIssue, _ whose: String) -> String {
        let at = i.sourceCodeContext.location?.words ?? "<unknown>:0"
        print("\(at): \(i.isFailure ? "error" : "warning"): \(whose) : \(i.compactDescription)")
        return "\(at): \(i.compactDescription)"
    }
    /// What goes wrong while no test is on belongs to the suite around it.
    private static func aside(_ i: XCTIssue) {
        guard let s = suites.last else { _ = tell(i, "(null)"); return }
        let name = here { s.testRun?.record(i); return s.name }
        XCTestObservationCenter.shared.tell { $0.testSuite(s, didRecord: i) }
        let said = tell(i, name)
        if i.isFailure { _TestReport.tell("aside", "\(name) \(said)") }
    }
    /// What becomes of it, once the test has let it through.
    static func take(_ issue: XCTIssue, _ c: XCTestCase) {
        var issue = issue
        let me = here { c.going }, words = here { Going.words(c) }
        if issue.sourceCodeContext.location == nil {
            let at = here { c.place } ?? XCTSourceCodeLocation(filePath: me?.file ?? "<unknown>", lineNumber: 0)
            issue.sourceCodeContext = XCTSourceCodeContext(callStack: issue.sourceCodeContext.callStack, location: at)
        }
        if issue.isFailure, issue.type != .unmatchedExpectedFailure, let e = lock.withLock({ me?.expected ?? [] }).last(where: { $0.takes(issue) }) {
            e.count += 1
            print("\(issue.sourceCodeContext.location?.words ?? "<unknown>:0"): Expected failure in \(words): \(issue.compactDescription)\(e.why.map { " Reason: (\($0))" } ?? "")")
            if now === me { _TestReport.tell("known") }
            let done = XCTExpectedFailure(e.why, issue)
            return XCTestObservationCenter.shared.tell { $0.testCase(c, didRecord: done) }
        }
        lock.withLock { here { c.testRun }?.record(issue) }
        for a in issue.attachments { a.keep() }
        if issue.isFailure, let me, now === me, me.seen < 10, Thread.isMainThread, let look = _seesFailure {
            me.seen += 1
            for (name, data, type) in here(look) { XCTAttachment(uniformTypeIdentifier: type, name: name, payload: data).keep() }
        }
        let told = issue
        XCTestObservationCenter.shared.tell { $0.testCase(c, didRecord: told) }
        let said = tell(issue, words)
        if now === me { if issue.isFailure { _TestReport.tell("wrong", said) } else { me?.warned.append(said) } }
    }

    // MARK: What is to go wrong

    static func expect(_ e: Expected) { lock.withLock { now?.expected.append(e) } }
    static func over(_ e: Expected) { lock.withLock { now?.expected.removeAll { $0 === e } }; now?.missed(e) }
    /// Something was to go wrong and didn't.
    private func missed(_ e: Expected) {
        guard e.strict, e.count == 0 else { return }
        let (f, l) = Going.place(e.made)
        here { test.place = f == "<unknown>" ? nil : XCTSourceCodeLocation(filePath: f, lineNumber: Int(l)) }
        Going.fail("Expected failure\(e.why.map { " '\($0)'" } ?? "") but none recorded", "<unknown>", 0, .unmatchedExpectedFailure)
        here { test.place = nil }
    }
}
final class Expected {
    let why: String?, strict: Bool, takes: (XCTIssue) -> Bool, made = _callerLine()
    var count = 0
    init(_ w: String?, _ s: Bool, _ t: @escaping (XCTIssue) -> Bool) { (why, strict, takes) = (w, s, t) }
}

// MARK: The whole

/// What `blinkrun ios test` is told while the tests run: a line for each thing, through the file that BLINKRUN_TELL has the number of.
public enum _TestReport {
    nonisolated(unsafe) private static let to = ProcessInfo.processInfo.environment["BLINKRUN_TELL"].flatMap { Int32($0) }
    nonisolated(unsafe) private static var marks = 0
    public static func tell(_ what: String, _ words: String = "") {
        guard let to else { return }
        let line = Array("\(what) \(words.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\n", with: "\\n"))\n".utf8)
        var at = 0
        while at < line.count { let n = line[at...].withUnsafeBytes { write(to, $0.baseAddress!, $0.count) }; if n <= 0 { return }; at += n }
    }
    /// Divides what is printed: what comes next belongs to somebody else. A line with a number, in both files.
    public static func mark() {
        guard to != nil else { return }
        marks += 1
        print("\u{1E}\(marks)")
        fflush(stdout)
        tell("mark", "\(marks)")
    }
}
extension _TestReport {
    /// Puts a file by for a test. Another one of that name gets a number.
    public static func keep(_ data: Data, _ name: String, of test: String) {
        guard let to = ProcessInfo.processInfo.environment["BLINKRUN_ATTACHMENTS"] else { return }
        let folder = URL(fileURLWithPath: to).appendingPathComponent(((Tests.several ? Tests.module + "." : "") + test).replacingOccurrences(of: "/", with: "."))
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = name.replacingOccurrences(of: "/", with: "-"), dot = name.firstIndex(of: ".") ?? name.endIndex
        var file = folder.appendingPathComponent(name), n = 1
        while FileManager.default.fileExists(atPath: file.path) { n += 1; file = folder.appendingPathComponent("\(name[..<dot])-\(n)\(name[dot...])") }
        if (try? data.write(to: file)) != nil { tell("kept", file.path) }
    }
}

// MARK: Beside Swift Testing's

/// Who hears of what is wrong while none of these tests is on: a test of Swift Testing's may use `XCTAssert`. Whether it was its.
nonisolated(unsafe) public var _hearsBeside: ((_ said: String, _ file: String, _ line: Int) -> Bool)?
/// Whether one of these tests is on, which may use `#expect`
public var _isBeside: Bool { Going.now != nil }
public func _recordBeside(_ said: String, _ file: String?, _ line: Int, error: (any Error)?, isFailure: Bool) {
    guard let me = Going.now else { return }
    let place = file.map { XCTSourceCodeLocation(filePath: $0, lineNumber: line) }
    if isFailure { return Going.fail(said, file ?? "<unknown>", UInt(line), error == nil ? .assertionFailure : .thrownError, error: error) }
    me.test.record(XCTIssue(type: .assertionFailure, compactDescription: said, sourceCodeContext: XCTSourceCodeContext(location: place), severity: .warning))
}
public func _knownBeside(_ said: String, _ place: String?) {
    guard let me = Going.now else { return }
    print("\(place ?? "<unknown>:0"): Expected failure in \(here { Going.words(me.test) }): \(said)")
    _TestReport.tell("known")
}
/// A test that Swift Testing's `Test.cancel` ends
public func _skipBeside(_ why: String?, _ file: String, _ line: Int) -> any Error { XCTSkip(XCTSkippedTestContext(why, why.map { ": \($0)" } ?? "", file, UInt(line))) }
/// What `#expect` and the others put by in one of these tests
public func _keepBeside(_ data: Data, _ name: String) { let a = XCTAttachment(uniformTypeIdentifier: nil, name: name, payload: data); a.lifetime = .keepAlways; a.keep() }

/// Whoever has nothing to do takes tests from another process that it hasn't come to yet: whose each one is stands in memory that both
/// have. Who is first has it: this one puts a 1 there.
@MainActor enum Turns {
    private static var all: [String: Int] = [:]
    static func open(_ names: some Sequence<String>, at: Int) {
        guard at != 0 else { return }
        // One that is asked for twice is nobody else's.
        for (i, n) in names.enumerated() { all[n] = all[n] == nil ? at + 4 * i : 0 }
    }
    static func takes(_ name: String) -> Bool {
        guard let at = all[name], at != 0 else { return true }
        guard _native_change(at, 0, 1) else { return false }
        all[name] = nil
        return true
    }
    static func isGone(_ name: String) -> Bool { all[name].map { $0 != 0 && UnsafePointer<UInt32>(bitPattern: $0)!.pointee == 2 } ?? false }
}
/// Whether a test of Swift Testing's is still this process's when its turn has come
public func _takesBeside(_ name: String) -> Bool { here { Turns.takes(name) } }
/// The bundle that the tests are in
@MainActor private(set) var _testBundle = Bundle.main

/// Runs the tests that the arguments name, in their order, inside of the app that `app` opens. Those of the interface open it
/// themselves, as another process: that one is `asked`, and the one that `asks` has no app in it.
@MainActor public func _runTests(_ modules: [(name: String, groups: @MainActor () -> [_TestGroup])], app: () -> Void) -> Never {
    let around = ProcessInfo.processInfo.environment, stage = around["BLINKRUN_STAGE"]
    setvbuf(stdout, nil, _IOLBF, 0)
    if stage == "asked" { app(); exit(0) }
    setenv("XCTestConfigurationFilePath", "", 0)
    signal(SIGPIPE, SIG_IGN)
    for (name, _) in modules { let at = Bundle.main.bundlePath + "/PlugIns/\(name).xctest"; if Bundle(path: at) != nil { Bundle.ofModule[name] = at } }
    if stage != "asks" { app() }
    _TestReport.tell("open")
    // Those of one bundle have a process for themselves.
    let module = modules.first { $0.name == around["BLINKRUN_TESTS"] } ?? modules[0], groups = module.groups(), center = XCTestObservationCenter.shared
    (Tests.module, Tests.several) = (module.name, modules.count > 1)
    _testBundle = Bundle.ofModule[module.name].flatMap { Bundle(path: $0) } ?? .main
    for g in groups { if let s = g.suite { Tests.add(s) } }
    // Made before all, and kept: it is where who wants to hear of the tests begins to.
    let principal = (_testBundle.principalClass as? NSObject.Type)?.init()
    defer { _ = principal }
    var wanted: [String: Int] = [:]
    for one in CommandLine.arguments.dropFirst() { wanted[one, default: 0] += 1 }
    Turns.open(CommandLine.arguments.dropFirst(), at: around["BLINKRUN_TURNS"].flatMap { Int($0) } ?? 0)
    // After a test that took the process along, those that are left
    let again = around["BLINKRUN_AGAIN"] != nil
    let all = XCTestSuite(name: around["BLINKRUN_SOME"] == nil ? "All tests" : "Selected tests"), bundle = XCTestSuite(name: _testBundle.bundleURL.lastPathComponent)
    all.addTest(bundle)
    for s in Tests.all where s.tests.contains(where: { wanted["\(s.name)/\($0.name)"] != nil }) {
        let suite = s.kind.defaultTestSuite, known = Set(s.tests.map { "\(s.name)/\($0.name)" }), whole = wanted["\(s.name)/\(s.tests[0].name)"] != nil && !again
        var count: [String: Int] = [:]
        func each(_ t: XCTest, _ f: (String) -> Bool) -> Bool {
            if let t = t as? XCTestSuite { t.keep { each($0, f) }; return !t.tests.isEmpty }
            return (t as? XCTestCase).map { f(Tests.name($0)) } ?? true
        }
        // A class may have some of its tests more than once, leave some out, and have some that nobody knew of.
        _ = each(suite) { n in
            guard wanted[n] != nil || whole && !known.contains(n) else { return false }
            count[n, default: 0] += 1
            return true
        }
        if again {
            _ = each(suite) { n in count[n]! -= 1; return count[n]! < wanted[n]! }
        } else {
            for (n, c) in count { for _ in (wanted[n] ?? 0)..<max(c, wanted[n] ?? 0) { _TestReport.tell("more", n) } }
            for n in known where wanted[n] != nil && count[n] == nil { _TestReport.tell("none", n) }
        }
        if !suite.tests.isEmpty { bundle.addTest(suite) }
    }
    if !bundle.tests.isEmpty {
        center.tell { $0.testBundleWillStart(_testBundle) }
        all.run()
        center.tell { $0.testBundleDidFinish(_testBundle) }
    }
    for g in groups where g.suite == nil { for t in g.tests where wanted[t.name] != nil { t.run() } }
    _TestGroup.together?()
    _TestReport.tell("done")
    exit(0)
}
