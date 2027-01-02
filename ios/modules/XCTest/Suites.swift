import Foundation
import Native

// How tests are put together and run. The compiler writes down which there are (swift/src/lang/tests.kova), as there is no
// Objective-C runtime to ask.

/// The tests of a class, as the compiler writes them down.
@MainActor @preconcurrency public struct XCTSuite {
    public enum Way { case now(@MainActor (XCTestCase) throws -> Void), later(@concurrent (XCTestCase) async throws -> Void) }
    public let name: String, kind: XCTestCase.Type
    var tests: [(name: String, way: Way)] = []
    public var isEmpty: Bool { tests.isEmpty }
    let file: String
    public init(_ n: String, _ k: XCTestCase.Type, _ f: String = #filePath) { (name, kind, file) = (n, k, f) }
    public mutating func add(_ n: String, _ f: @escaping @MainActor (XCTestCase) throws -> Void) { tests.append((n, .now(f))) }
    public mutating func add(later n: String, _ f: @escaping @concurrent (XCTestCase) async throws -> Void) { tests.append((n, .later(f))) }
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

/// The suite of a class
final class XCTestCaseSuite: XCTestSuite {}
/// Tests that go together, and suites of them.
open class XCTestSuite: XCTest {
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
        self.init(name: of.hasPrefix(Tests.module + ".") ? String(of.dropFirst(Tests.module.count + 1)) : of)
        guard let s = Tests.all.first(where: { $0.name == of || "\(Tests.module).\($0.name)" == of }) else { return }
        for t in s.tests where parts.count < 2 || t.name == parts[1] { addTest(s.kind.init(selector: Selector(t.name))) }
    }
    public convenience init(forBundlePath p: String) { self.init(name: URL(fileURLWithPath: p).lastPathComponent); for s in Tests.all.sorted(by: { $0.name < $1.name }) { addTest(s.kind.defaultTestSuite) } }
    open class var `default`: XCTestSuite { let s = XCTestSuite(name: "All tests"); s.addTest(XCTestSuite(forBundlePath: _testBundle.bundlePath)); return s }
    open func addTest(_ t: XCTest) { tests.append(t) }
    func keep(_ f: (XCTest) -> Bool) { tests = tests.filter(f) }
    open override var name: String { called }
    open override var testCaseCount: Int { tests.reduce(0) { $0 + $1.testCaseCount } }
    open override var testRunClass: AnyClass? { XCTestSuiteRun.self }
    open override var description: String { "<\(kind == nil ? "\(type(of: self))" : "XCTestCaseSuite"):\(_address(self)), \(testCaseCount), \(name)>" }
    open override var debugDescription: String { description }
    open override func perform(_ run: XCTestRun) {
        // Another process has taken this class: nothing of it is done here, not even its `setUp`.
        if Going.now == nil, kind != nil, let one = tests.first as? XCTestCase, !Turns.takes(Tests.name(one)) { run.start(); return run.stop() }
        let center = XCTestObservationCenter.shared
        run.start()
        print("Test Suite '\(name)' started at \(moment(run.startDate)).")
        if let other = Going.named { print("WARNING: Starting test suite \(self) while test case \(other.name) is still running") }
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
/// Where an object is, as Apple's writes it
func _address(_ o: AnyObject) -> String { "0x" + String(UInt(bitPattern: ObjectIdentifier(o).hashValue), radix: 16) }
private func moment(_ d: Date?) -> String { _logged(d ?? Date()) }
/// An error that somebody was given, not one that was thrown
private struct Given: Error { let error: any Error }
/// One that was thrown, and where
private struct Thrown: Error { let error: any Error, line: String }
/// Lets the main thread's work go on until `f` has called what it is given.
@MainActor private func finish(isGiven: Bool = true, _ f: (@escaping ((any Error)?) -> Void) -> Void) throws {
    final class Box: @unchecked Sendable { let lock = NSLock(); var ended: Result<Void, any Error>? }
    let box = Box()
    f { e in
        box.lock.withLock { if box.ended == nil { box.ended = e.map { .failure($0) } ?? .success(()) } }
        if !Thread.isMainThread { DispatchQueue.main.async {} }
    }
    while true {
        if let r = box.lock.withLock({ box.ended }) { do { return try r.get() } catch let e as Thrown { throw e } catch { throw isGiven ? Given(error: error) : error } }
        _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1))
    }
}
/// What is `async` and of no actor is begun off the main thread, also where it stays with who calls it: this one waits here.
@MainActor private func finish(_ f: @escaping @concurrent () async throws -> Void) throws { try finish(isGiven: false) { done in Task { @concurrent in do { try await f(); done(nil) } catch { done(error) } } } }

/// What belongs to the main actor, from wherever something went wrong: a failure is heard on the thread that has it, which may be one that the main one waits for.
/// Threads take turns here, so nobody else is at it meanwhile.
func here<T>(_ f: @MainActor () throws -> T) rethrows -> T { try withoutActuallyEscaping(f) { try unsafeBitCast($0, to: (() throws -> T).self)() } }

/// What is to be seen where a test fails, from who drives an app: name, data and type of each. Whether the failure has what is on the screen by itself
public nonisolated(unsafe) var _seesFailure: (@MainActor (Bool) -> [(String, Data, String)])?

/// What is still to be said of a test when all of it has been done
public nonisolated(unsafe) var _afterTest: (@MainActor () -> Void)?

/// A test that is on. One begun by hand inside of another has its own.
final class Going: @unchecked Sendable {
    let test: XCTestCase, run: XCTestRun
    /// The one that was begun last and isn't over, as the log has it: a test that began another one isn't on any longer for it.
    nonisolated(unsafe) static var named: XCTestCase?
    /// Where the class is, for what says of no line that it is there
    private let file: String
    let began = ProcessInfo.processInfo.systemUptime
    /// What is to go wrong, the last one asked for at the end
    private var expected: [Expected] = []
    /// It was skipped, or something before it threw
    private var isSkipped = false, why: String?
    /// What other threads found wrong, which nobody hears of until the main one has a hand free
    private var waiting: [XCTIssue] = []
    /// Something went wrong without `continueAfterFailure`: nothing else that does is recorded, and it ends what is being done then.
    private var isOver = false
    /// Whether what is being done is waited for, and whether anything was: a test that is over then takes its process along, as Apple's.
    private var isLater = false, wasLater = false
    /// Whether the main thread's loop was turning as this part of the test began, and whether the part is to end at the loop's next turn
    private var turned = false, mustLeave = false
    /// Whether a part of the test is being done, and whether what waited is being heard
    private var isOn = false, isHearing = false
    /// What a block threw that was to go wrong: it isn't told again.
    private var told: String?
    /// What `XCTUnwrap` handed on, and where
    var again: (error: String, line: String)?
    /// What it has put by: a file goes again with a test that was good, unless it is to stay
    var kept: [(file: URL, always: Bool)] = []
    var warned: [String] = []
    /// Of how many failures there is a picture
    private var seen = 0
    nonisolated(unsafe) static var now: Going?, suites: [XCTestSuite] = []
    private static let lock = NSLock()
    @MainActor private init(_ c: XCTestCase, _ r: XCTestRun) { (test, run, file) = (c, r, Tests.of(type(of: c))?.file ?? "<unknown>") }

    /// From its first event to its last
    @MainActor static func through(_ c: XCTestCase, _ run: XCTestRun) {
        let outer = now, me = Going(c, run), center = XCTestObservationCenter.shared, words = words(c)
        (now, c.going) = (me, me)
        me.isOutermost = outer == nil
        let depth = XCTContext.depth
        XCTContext.depth = 0
        defer { XCTContext.depth = depth }
        defer { (now, c.going) = (outer, nil) }
        if outer == nil { _TestReport.mark(); _TestReport.tell("began", Tests.name(c)) }
        c.configuration?.tell()
        run.start()
        print("Test Case '\(words)' started.")
        if let named { print("WARNING: Starting test case \(c.name) while test case \(named.name) is still running") }
        named = c
        if _hearsRaised == nil { _hearsRaised = raised }
        _ = _thrownLine()
        center.tell { $0.testCaseWillStart(c) }
        c.invokeTest()
        me.end()
    }
    /// What is said once it is over
    @MainActor private func end() {
        let words = Going.words(test)
        if isSkipped { run.skip() }
        run.stop()
        XCTestObservationCenter.shared.tell { $0.testCaseDidFinish(self.test) }
        if Going.named === test { Going.named = nil } else { print("WARNING: Test case \(test.name) finished which isn't running") }
        if isOutermost { for one in warned { _TestReport.tell("wrong", one) } }
        let how = run.totalFailureCount > 0 ? "failed" : isSkipped ? "skipped" : "passed"
        print("Test Case '\(words)' \(how) (\(String(format: "%.3f", run.totalDuration)) seconds).")
        for one in kept { if one.always || how == "failed" { _TestReport.tell("kept", one.file.path) } else { try? FileManager.default.removeItem(at: one.file) } }
        guard isOutermost else { return }
        _Looks.here.end(how, test.name, run.totalDuration)
        if let why = why, how == "skipped" { _TestReport.tell("why", why) }
        _TestReport.mark()
        _TestReport.tell(how)
    }
    /// Does a part of the test, which what is wrong may end half way; what it threw, if it did.
    @MainActor private func part(later: Bool = false, _ f: @escaping @MainActor () throws -> Void) -> (any Error)? {
        let loop = RunLoop.main, mode = loop.currentMode
        var thrown: (any Error)?, line = ""
        (isOn, isLater, isHearing, turned, mustLeave) = (true, later, false, mode != nil, false)
        _runBody { do { try here(f) } catch let e as Thrown { (thrown, line) = (e.error, e.line) } catch { (thrown, line) = (error, _thrownLine()) } }
        loop._leave(to: mode)
        let later = isLater
        (isOn, isLater, isHearing, mustLeave) = (false, false, false, false)
        if let e = thrown, !(e is XCTSkip), !(e is UnwrappingOptional), String(reflecting: type(of: e)) != "Testing.ExpectationFailedError" {
            let given = (e as? Given)?.error
            if let again, again.error == "\(e)" { line = again.line }
            let place = given == nil ? Going.place(line) : ("<unknown>", 0)
            if told != "\(e)" {
                test.place = place.0 == "<unknown>" ? given.map { _ in XCTSourceCodeLocation.unknown } : XCTSourceCodeLocation(filePath: place.0, lineNumber: Int(place.1))
                Going.fail("failed: caught error: \"\(given?.localizedDescription ?? "\(e)")\"", "<unknown>", 0, .thrownError, error: given ?? e)
                test.place = nil
            }
        }
        hear()
        return later && isOver ? nil : thrown
    }
    @MainActor private func skip(_ e: any Error) {
        isSkipped = true
        let it = (e as? XCTSkip)?.skippedTestContext, words = Going.words(test)
        guard let it else { return print("<unknown>:0: \(words) : Test skipped: threw error \"\(((e as? Given)?.error ?? e).localizedDescription)\"") }
        why = why ?? it.message
        print("\(it.file):\(it.line): \(words) : Test skipped\(it.said)\(it.message.map { it.said == ": \($0)" ? "" : " - \($0)" } ?? "")")
    }
    /// What `invokeTest` does. What comes before the test and after it is done in any case, and the test itself unless something before it threw.
    @MainActor func all() {
        let test = test
        if _isDriving { _step("Start Test at \(Self.date.string(from: Date()))"); _step("Set Up") }
        // What is done before the test and after it belongs to that.
        func aside<T>(_ f: () -> T) -> T { XCTContext.depth = _isDriving ? 1 : 0; defer { XCTContext.depth = 0 }; return f() }
        let before = aside { [part { try finish { test.setUp(completion: $0) } }, part { try test.setUpWithError() }, part { test.setUp() }].compactMap { $0 }.first }
        if let before { skip(before) } else if !isOver {
            switch Tests.way(test) {
            case .now(let f): if let e = part({ try f(test) }) as? XCTSkip { skip(e) }
            case .later(let f): wasLater = true; if let e = part(later: true, { try finish { @concurrent in try await f(test) } }) as? XCTSkip { skip(e) }
            case nil: break
            }
            let left = test.open.filter { !$0.isAwaited }
            if let first = left.first { let p = Going.place(first.made); Going.fail("Failed due to unwaited expectation\(left.count > 1 ? "s" : "") \(left.map { "'\($0.expectationDescription)'" }.joined(separator: ", ")).", p.0, p.1, .uncaughtException) }
        }
        XCTContext.depth = 0
        if _isDriving { _step("Tear Down") }
        while let one = test.after.popLast() {
            switch one {
            case .now(let f): if let e = aside({ part(f) }) as? XCTSkip { skip(e) }
            case .later(let f): wasLater = true; if let e = aside({ part(later: true, { try finish(f) }) }) as? XCTSkip { skip(e) }
            }
        }
        for f in [{ test.tearDown() }, { try test.tearDownWithError() }, { try finish { test.tearDown(completion: $0) } }] as [@MainActor () throws -> Void] { if let e = aside({ part(f) }) as? XCTSkip { skip(e) } }
        here { _afterTest?() }
        expected.forEach(missed)
        expected = []
        // Apple's can't leave half of what is waited for behind: the process ends with the test, and another goes on with the rest.
        if isOver, wasLater, isOutermost { end(); _TestReport.tell("leaves"); fflush(stdout); exit(0) }
    }
    private static let date = { let f = DateFormatter(); (f.locale, f.dateFormat) = (Locale(identifier: "en_US_POSIX"), "yyyy-MM-dd HH:mm:ss.SSS"); return f }()
    /// Whether the part of the test that is on waits for something. A class that says nothing of what comes before its tests doesn't.
    @MainActor static func waits(_ f: () async throws -> Void) async throws {
        guard let me = now else { return try await f() }
        let was = me.wasLater
        (me.isLater, me.wasLater, me.isPlain) = (true, true, false)
        do { try await f() } catch { throw Thrown(error: error, line: _thrownLine()) }
        if me.isPlain { (me.isLater, me.wasLater) = (false, was) }
    }
    /// Nobody wrote anything in place of a method that is waited for.
    static func plain(_ line: String) { if line.contains("modules/XCTest/") { now?.isPlain = true } }
    private var isPlain = false, isOutermost = true

    /// As Apple's names a test in what it writes
    @MainActor static func words(_ c: XCTestCase) -> String { "-[\(NSStringFromClass(type(of: c))) \(c.method)]" }

    /// Something is wrong there; `ends`: whatever the test says, it goes on no longer; `later`: as if another thread had found it.
    static func fail(_ said: String, _ file: String, _ line: UInt, _ type: XCTIssue.IssueType = .assertionFailure, error: (any Error)? = nil, detail: String? = nil, ends: Bool = false, later: Bool = false, shows: [XCTAttachment] = []) {
        let place = file == "<unknown>" ? nil : XCTSourceCodeLocation(filePath: file, lineNumber: Int(line))
        var issue = XCTIssue(type: type, compactDescription: said, detailedDescription: detail, sourceCodeContext: XCTSourceCodeContext(location: place), associatedError: error)
        issue.attachments = shows
        guard let me = now else { return _hearsBeside?(said, file, Int(line)) == true ? () : aside(issue) }
        if type != .thrownError { me.judge(&issue) }
        if later || !Thread.isMainThread { return me.wait(issue) }
        me.hear()
        if !me.isOver { me.test.record(issue) }
        if ends, me.isOn { _leaveBody() }
        if me.isOver { me.leave() }
    }
    /// Kept for the main thread. Who turns its loop hears of it, unless that is done for a test that is waited for.
    private func wait(_ i: XCTIssue) {
        var i = i
        i.isElsewhere = true
        Going.lock.withLock { waiting.append(i) }
        if !isLater { DispatchQueue.main.async { self.hear() } }
    }
    func hear() {
        if isHearing { return }
        isHearing = true
        while let i = Going.lock.withLock({ waiting.isEmpty ? nil : waiting.removeFirst() }) { if isOver { continue }; if i.isRecorded { Going.take(i, test) } else { test.record(i) } }
        isHearing = false
    }
    /// Ends what is being done: at once, or after what the main thread's loop was asked to do.
    private func leave() {
        let loop = RunLoop.main
        guard isOn else { return }
        if !isLater, turned || loop.currentMode == nil { return _leaveBody() }
        if !mustLeave, let mode = loop.currentMode {
            mustLeave = true
            loop.perform(inModes: [mode]) { if self.mustLeave { self.mustLeave = false; _leaveBody() } }
        }
        if isLater { _leaveTask() }
    }
    /// What nobody may do: Apple's throws an exception of Objective-C, which ends the test.
    static func breaks(_ said: String, _ name: String = "NSInternalInconsistencyException") { let (f, l) = caller(); fail("\(said) (\(name))", f, l, .uncaughtException, detail: "failed: caught \"\(name)\", \"\(said)\"", ends: true) }
    /// An exception of somebody else's: on the main thread it ends the test, elsewhere and where the test is waited for the program, after it was recorded.
    private static func raised(_ e: NSException) {
        guard let me = now, me.isOn else { return }
        let why = e.reason ?? "(null)", (f, l) = caller()
        fail("\(why) (\(e.name.rawValue))", f, l, .uncaughtException, detail: "failed: caught \"\(e.name.rawValue)\", \"\(why)\"", ends: !me.isLater && Thread.isMainThread)
    }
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
        let said = tell(i, name)
        XCTestObservationCenter.shared.tell { $0.testSuite(s, didRecord: i) }
        if i.isFailure { _TestReport.tell("aside", "\(name) \(said)") }
    }
    /// What becomes of it, once the test has let it through.
    static func take(_ issue: XCTIssue, _ c: XCTestCase) {
        var issue = issue
        let mine = here { c.going }, words = here { Going.words(c) }
        let me = now === mine ? mine : nil
        if let me, !Thread.isMainThread { issue.isRecorded = true; return me.wait(issue) }
        me?.hear()
        if let me, me.isOver { return me.leave() }
        if issue.sourceCodeContext.location == nil {
            let at = here { c.place } ?? XCTSourceCodeLocation(filePath: mine?.file ?? "<unknown>", lineNumber: 0)
            issue.sourceCodeContext = XCTSourceCodeContext(callStack: issue.sourceCodeContext.callStack, location: at === XCTSourceCodeLocation.unknown ? nil : at)
        }
        if issue.isMet == nil { mine?.judge(&issue); if issue.isMet == nil { mine?.judge(&issue) } }
        if let e = issue.isMet {
            e.count += 1
            print("\(issue.sourceCodeContext.location?.words ?? "<unknown>:0"): Expected failure in \(words): \(issue.compactDescription)\(e.why.map { $0.isEmpty ? "" : "Reason: (\($0))" } ?? "")")
            if me != nil { _TestReport.tell("known") }
            let done = XCTExpectedFailure(e.why, issue)
            XCTestObservationCenter.shared.tell { $0.testCase(c, didRecord: done) }
        } else {
            lock.withLock { mine?.run ?? here { c.testRun } }?.record(issue)
            for a in issue.attachments { a.keep() }
            if issue.isFailure, let me, me.seen < 10, Thread.isMainThread, let look = _seesFailure {
                me.seen += 1
                for (name, data, type) in here({ look(!issue.attachments.isEmpty) }) { XCTAttachment(uniformTypeIdentifier: type, name: name, payload: data).keep() }
            }
            let told = issue, said = tell(issue, words)
            if named !== c { print("WARNING: Reporting failure for test case \(c.name) which isn't running") }
            XCTestObservationCenter.shared.tell { $0.testCase(c, didRecord: told) }
            if let me { if issue.isFailure { _TestReport.tell("wrong", said) } else { me.warned.append(said) } }
        }
        if let me, issue.isFailure, here({ !c.continueAfterFailure }) { me.isOver = true; me.leave() }
    }

    // MARK: What is to go wrong

    static func expect(_ e: Expected) { lock.withLock { now?.expected.append(e) } }
    static func over(_ e: Expected) { now?.missed(e); lock.withLock { now?.expected.removeAll { $0 === e } } }
    /// A block in which something was to go wrong threw.
    static func threw(_ error: any Error) {
        guard let me = now, !(error is XCTSkip), !(error is UnwrappingOptional), String(reflecting: type(of: error)) != "Testing.ExpectationFailedError" else { return }
        var i = XCTIssue(type: .thrownError, compactDescription: "failed: caught error: \"\(error)\"", associatedError: error)
        me.judge(&i)
        guard i.isMet != nil else { return }
        let p = place(_thrownLine())
        if p.0 != "<unknown>" { i.sourceCodeContext = XCTSourceCodeContext(location: XCTSourceCodeLocation(filePath: p.0, lineNumber: Int(p.1))) }
        me.told = "\(error)"
        me.test.record(i)
    }
    /// Whether it was to go wrong. Where that is said of a block, only what the block's own thread does counts.
    private func judge(_ i: inout XCTIssue) {
        for e in Going.lock.withLock({ expected }).reversed() where !e.isOfBlock || !i.isElsewhere && Thread.isMainThread {
            if i.type == .unmatchedExpectedFailure { for _ in 0..<(e.isOfBlock ? 1 : 2) { print("XCTExpectFailure: ignoring unmatched expected failure issue") }; continue }
            if e.takes(i) { i.isMet = e }
            print("XCTExpectFailure: matcher \(i.isMet == nil ? "rejected" : "accepted") \(i)")
            if i.isMet != nil { return }
        }
    }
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
    let why: String?, strict: Bool, isOfBlock: Bool, takes: (XCTIssue) -> Bool, made = _callerLine()
    var count = 0
    init(_ w: String?, _ s: Bool, block: Bool, _ t: @escaping (XCTIssue) -> Bool) { (why, strict, isOfBlock, takes) = (w, s, block, t) }
}

// MARK: The whole

/// What `blinkrun ios test` is told while the tests run: a line for each thing, through the file that BLINKRUN_TELL has the number of.
public enum _TestReport {
    nonisolated(unsafe) private static let to = ProcessInfo.processInfo.environment["BLINKRUN_TELL"].flatMap { Int32($0) }
    nonisolated(unsafe) private static var marks = 0
    public static func tell(_ what: String, _ words: String = "") {
        guard let to else { return }
        // Each of them has the time of one: see `Running.lasts` in packages/ios/src/suite.kova.
        if ["began", "passed", "failed", "skipped"].contains(what) { _Hour.begins() }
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
/// How often a test looked at anything: one that passes without is no proof. BLINKRUN_IOS_CHECKS names a file that gets a line for each test,
/// with that number, its seconds and its name, which ios/tools/hollow.py reads.
public final class _Looks: @unchecked Sendable {
    nonisolated(unsafe) private static let to = ProcessInfo.processInfo.environment["BLINKRUN_IOS_CHECKS"].map { open($0, O_WRONLY | O_CREAT | O_APPEND, 0o644) }
    public static var areCounted: Bool { to != nil }
    /// Of the test of XCTest that is on
    public static let here = _Looks()
    /// Where what a test of Swift Testing's asks of XCTest goes
    nonisolated(unsafe) public static var beside: (() -> _Looks?)?
    private let lock = NSLock()
    private var n = 0
    public init() {}
    public func add() { lock.withLock { n += 1 } }
    static func add() { if to != nil { (beside?() ?? here).add() } }
    /// The test is over.
    public func end(_ how: String, _ name: String, _ seconds: Double) {
        guard let to = Self.to else { return }
        let n = lock.withLock { let was = self.n; self.n = 0; return was }, line = Array("\(n)\t\(String(format: "%.4f", seconds))\t\(how)\t\(Tests.module)\t\(name)\n".utf8)
        _ = line.withUnsafeBytes { write(to, $0.baseAddress!, $0.count) }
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
    /// Where the first test of each class stands: whose that one is, all of the class are. Those of one class never run beside each other, as in Xcode.
    private static var heads: [Substring: Int] = [:], mine: Set<Substring> = []
    private static func kind(_ name: String) -> Substring { name.prefix { $0 != "/" } }
    static func open(_ names: some Sequence<String>, at: Int) {
        guard at != 0 else { return }
        // One that is asked for twice is nobody else's.
        for (i, n) in names.enumerated() {
            all[n] = all[n] == nil ? at + 4 * i : 0
            if heads[kind(n)] == nil { heads[kind(n)] = at + 4 * i }
        }
    }
    /// A test of a class
    static func takes(_ name: String) -> Bool {
        let k = kind(name)
        guard let at = heads[k], !mine.contains(k) else { return true }
        guard _native_change(at, 0, 1) else { return false }
        mine.insert(k)
        return true
    }
    /// One that is whoever's who comes to it first
    static func takesAlone(_ name: String) -> Bool {
        guard let at = all[name], at != 0 else { return true }
        guard _native_change(at, 0, 1) else { return false }
        all[name] = nil
        return true
    }
}
/// Whether a test of Swift Testing's is still this process's when its turn has come
public func _takesBeside(_ name: String) -> Bool { here { Turns.takesAlone(name) } }
/// The bundle that the tests are in
@MainActor private(set) var _testBundle = Bundle.main

/// Runs the tests that `BLINKRUN_CASES` names, in their order, inside of the app that `app` opens. Those of the interface open it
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
    let names = (around["BLINKRUN_CASES"] ?? "").split(separator: "\n").map { String($0) }
    for one in names { wanted[one, default: 0] += 1 }
    Turns.open(names, at: around["BLINKRUN_TURNS"].flatMap { Int($0) } ?? 0)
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
