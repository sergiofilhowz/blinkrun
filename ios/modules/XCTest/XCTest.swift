import Foundation

// Tests as an iPhone runs them: on the main thread, one at a time, a new object for each. How they are put together and begun is
// in Suites.swift.

// MARK: What is to go wrong

private func expect(_ why: String?, _ o: XCTExpectedFailure.Options, block: Bool = false) -> Expected? {
    guard o.isEnabled else { return nil }
    let e = Expected(why, o.isStrict, block: block, o.issueMatcher)
    Going.expect(e)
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
    guard let e = expect(why, o, block: true) else { return try f() }
    defer { Going.over(e) }
    do { return try f() } catch { Going.threw(error); throw error }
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
    public convenience init(contentsOfFile u: URL) { self.init(contentsOfFile: u, uniformTypeIdentifier: u.pathExtension.isEmpty ? "public.data" : UTType(tag: u.pathExtension, tagClass: .filenameExtension, conformingTo: nil)?.identifier ?? "public.data") }
    public convenience init(contentsOfFile u: URL, uniformTypeIdentifier t: String) { self.init(uniformTypeIdentifier: t, name: u.lastPathComponent, payload: try? Data(contentsOf: u)) }
    public convenience init(contentsOfFileAtURL u: URL) { self.init(contentsOfFile: u) }
    public convenience init(contentsOfFileAtURL u: URL, uniformTypeIdentifier t: String) { self.init(contentsOfFile: u, uniformTypeIdentifier: t) }
    public convenience init(compressedContentsOfDirectoryAtURL u: URL) { self.init(compressedContentsOfDirectory: u) }
    /// As one file, a zip, in which nothing is made smaller
    public convenience init(compressedContentsOfDirectory u: URL) { self.init(uniformTypeIdentifier: "public.zip-archive", name: u.lastPathComponent + ".zip", payload: Zip.of(u)) }
    public convenience init(image: UIImage) { self.init(image: image, quality: .original) }
    /// Apple's makes an HEIC of one that may lose something, and says so. Here it is a JPEG, which its file says.
    public convenience init(image: UIImage, quality: ImageQuality) { self.init(uniformTypeIdentifier: quality == .original ? "public.png" : "public.jpeg", name: nil, payload: quality == .original ? image.pngData() : image.jpegData(compressionQuality: quality == .medium ? 0.7 : 0.3)) }
    public convenience init(plistObject o: Any) { self.init(uniformTypeIdentifier: "com.apple.xml-property-list", name: nil, payload: try? PropertyListSerialization.data(fromPropertyList: o, format: .xml, options: 0)) }
    public convenience init(archivableObject o: any NSSecureCoding) { self.init(archivableObject: o, uniformTypeIdentifier: "public.data") }
    public convenience init(archivableObject o: any NSSecureCoding, uniformTypeIdentifier t: String) { self.init(uniformTypeIdentifier: t, name: nil, payload: try? NSKeyedArchiver.archivedData(withRootObject: o, requiringSecureCoding: true)) }
}
/// A folder in one file
public func _zipped(_ folder: URL) -> Data? { Zip.of(folder) }
private enum Zip {
    private static let table: [UInt32] = (0..<256).map { var c = UInt32($0); for _ in 0..<8 { c = c & 1 == 1 ? 0xEDB8_8320 ^ c >> 1 : c >> 1 }; return c }
    private static func sum(_ d: Data) -> UInt32 { var c = UInt32.max; for b in d { c = table[Int((c ^ UInt32(b)) & 0xFF)] ^ c >> 8 }; return ~c }
    static func of(_ folder: URL) -> Data? {
        guard let names = FileManager.default.enumerator(atPath: folder.path) else { return nil }
        var out = Data(), list = Data(), count = 0
        func put(_ d: inout Data, _ n: Int, _ size: Int) { for i in 0..<size { d.append(UInt8(truncatingIfNeeded: n >> (8 * i))) } }
        for case let n as String in names {
            let u = folder.appendingPathComponent(n), isFolder = (try? u.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            guard let d = isFolder ? Data() : try? Data(contentsOf: u) else { continue }
            let name = Data((folder.lastPathComponent + "/" + n + (isFolder ? "/" : "")).utf8), at = out.count
            // Names are in UTF-8, nothing is packed, and all is from the first day that there is
            var head = Data()
            for (v, size) in [(20, 2), (0x800, 2), (0, 2), (0, 2), (0x21, 2), (Int(sum(d)), 4), (d.count, 4), (d.count, 4), (name.count, 2), (0, 2)] { put(&head, v, size) }
            put(&out, 0x0403_4B50, 4); out += head + name + d
            put(&list, 0x0201_4B50, 4); put(&list, 20, 2); list += head
            put(&list, 0, 2); put(&list, 0, 2); put(&list, 0, 2); put(&list, isFolder ? 0x10 : 0, 4); put(&list, at, 4)
            list += name
            count += 1
        }
        let at = out.count
        out += list
        put(&out, 0x0605_4B50, 4); put(&out, 0, 4); put(&out, count, 2); put(&out, count, 2); put(&out, list.count, 4); put(&out, at, 4); put(&out, 0, 2)
        return out
    }
}
public protocol XCTActivity: NSObjectProtocol { var name: String { get }; func add(_ a: XCTAttachment) }
private final class XCActivityRecord: NSObject, XCTActivity {
    let name: String, begun = Date()
    init(_ n: String) { name = n }
    func add(_ a: XCTAttachment) { a.tell(); a.keep() }
    override var description: String { "<XCActivityRecord: \(_address(self))> \(begun): \(name)" }
}
public final class XCTContext: NSObject {
    /// How deep in others the activity is that goes on
    @MainActor static var depth = 0
    /// How deep it is then
    @discardableResult @MainActor public static func _deeper(_ by: Int) -> Int { depth += by; return depth }
    @MainActor public class func runActivity<T>(named n: String, block: (any XCTActivity) throws -> T) rethrows -> T { let r = try _step(n) { try block(XCActivityRecord(n)) }; Going.now?.hear(); return r }
}
/// Something that a test does, in a line with the seconds since the test began, as in Xcode's log; what belongs to it is indented. Of a test that drives
/// no app, Apple's prints nothing of it: there it is only in the report.
@MainActor public func _step<T>(_ words: String, _ f: () throws -> T) rethrows -> T {
    _step(words)
    XCTContext.depth += 1
    defer { XCTContext.depth -= 1 }
    return try f()
}
/// `flat`: it stands out, however deep in something else it is said.
@MainActor public func _step(_ words: String, flat: Bool = false) {
    if !_isDriving { return _TestReport.tell("step", String(repeating: "    ", count: XCTContext.depth) + words) }
    print(String(format: "    t = %8.2fs ", Going.now.map { ProcessInfo.processInfo.systemUptime - $0.began } ?? 0) + String(repeating: "    ", count: flat ? 0 : XCTContext.depth) + words)
}
/// The app is another process, which the test drives: what it does is told step by step.
let _isDriving = ProcessInfo.processInfo.environment["BLINKRUN_STAGE"] == "asks"
/// The test that is on
@MainActor public var _testNow: XCTestCase? { Going.now?.test }
/// How the phone is lit and held for a test that is run once for each way that its app can be shown: the numbers of
/// `XCUIDevice.Appearance` and of `UIDeviceOrientation`.
public struct _Configuration: Sendable {
    public let look: Int, held: Int
    /// Those that there are for the app that is driven; none for a test inside of an app
    @MainActor public static let all: [_Configuration] = {
        let around = ProcessInfo.processInfo.environment
        guard around["BLINKRUN_STAGE"] == "asks", let app = Bundle(path: around["BLINKRUN_BUNDLE"] ?? "") else { return [] }
        let ways = app.object(forInfoDictionaryKey: "UISupportedInterfaceOrientations") as? [String] ?? [], lies = ways.contains { $0.contains("Landscape") }
        let held = (ways.isEmpty || ways.contains("UIInterfaceOrientationPortrait") ? [1] : []) + (lies ? [4] : [])
        return [1, 2].flatMap { l in held.map { _Configuration(look: l, held: $0) } }
    }()
    @MainActor public static var now: _Configuration? { Going.now?.test.configuration }
    public static let ways = [1: "Portrait", 2: "Portrait Upside Down", 3: "Landscape Left", 4: "Landscape Right", 5: "Face Up", 6: "Face Down"]
    /// The phone is held and lit so before the test begins.
    @MainActor func tell() {
        let app = ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"].flatMap { Bundle(path: $0)?.bundleIdentifier } ?? ""
        for s in ["Setting device orientation to \(Self.ways[held] ?? "")", "Setting appearance mode to \(look == 2 ? "Dark" : "Light")"] { _step(s) { _step("Wait for \(app) to idle") } }
    }
}
extension XCTAttachment {
    func tell() { if _isDriving { _step("Added attachment named '\(name ?? "")'", flat: true) } }
    /// Written at once, into the folder of the test in the one that BLINKRUN_ATTACHMENTS names.
    func keep() {
        guard let to = ProcessInfo.processInfo.environment["BLINKRUN_ATTACHMENTS"], let me = Going.now, let payload else { return }
        let end = UTType(uniformTypeIdentifier)?.preferredFilenameExtension ?? "data"
        let folder = URL(fileURLWithPath: to).appendingPathComponent(here { (Tests.several ? Tests.module + "." : "") + Tests.name(me.test) }.replacingOccurrences(of: "/", with: "."))
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var called = (name ?? "Attachment").replacingOccurrences(of: "/", with: "-")
        if called.hasSuffix(".\(end)") { called.removeLast(end.count + 1) }
        // A test may be run again, and the files of both stay.
        var n = me.kept.count + 1
        func place() -> URL { folder.appendingPathComponent("\(n) \(called).\(end)") }
        while FileManager.default.fileExists(atPath: place().path) { n += 1 }
        let file = place()
        if (try? payload.write(to: file)) != nil { me.kept.append((file, lifetime == .keepAlways)) }
    }
}
/// Which method a test is. It has no target and no arguments to ask for.
public final class NSInvocation: NSObject, @unchecked Sendable { public var selector: Selector; init(_ s: Selector) { selector = s } }

// MARK: A test

open class XCTest: NSObject {
    open func setUp() async throws { Going.plain(_callerLine()) }
    /// Who overrides neither this one nor the one above waits for nothing.
    open func setUp(completion: @escaping ((any Error)?) -> Void) { after(completion) { try await self.setUp() } }
    open func setUpWithError() throws {}
    open func setUp() {}
    open func tearDown() async throws { Going.plain(_callerLine()) }
    open func tearDown(completion: @escaping ((any Error)?) -> Void) { after(completion) { try await self.tearDown() } }
    open func tearDownWithError() throws {}
    open func tearDown() {}
    private func after(_ completion: @escaping ((any Error)?) -> Void, _ f: @escaping @MainActor () async throws -> Void) {
        Task { @MainActor in do { try await Going.waits(f); completion(nil) } catch { completion(error) } }
    }
    open var name: String { "" }
    open var testCaseCount: Int { 0 }
    open var testRunClass: AnyClass? { XCTestRun.self }
    /// Made when it is first asked for
    open var testRun: XCTestRun? {
        if ownRun == nil { ownRun = ((testRunClass as? XCTestRun.Type) ?? XCTestRun.self).init(test: self) }
        return ownRun
    }
    private var ownRun: XCTestRun?
    /// Does what the test is, and keeps how it went in `run`.
    open func perform(_ run: XCTestRun) {}
    open func run() { perform(testRun!) }
}
open class XCTestCase: XCTest, XCTActivity, XCTWaiterDelegate {
    public required override init() { super.init() }
    public init(invocation i: NSInvocation?) { invocation = i; super.init() }
    public init(selector s: Selector) { invocation = NSInvocation(s); super.init() }
    open var invocation: NSInvocation?
    /// The name of its method, without what Objective-C adds for one that throws or is waited for
    var method: String { invocation.map { Tests.plain($0.selector.name) } ?? "" }
    open override var name: String { "-[\(type(of: self)) \(invocation == nil ? "(null)" : method)]" }
    open override var description: String { name }
    open override var debugDescription: String { name }
    open override var testCaseCount: Int { 1 }
    open override var testRunClass: AnyClass? { XCTestCaseRun.self }
    open var continueAfterFailure = true
    open var executionTimeAllowance: TimeInterval = 600 { didSet { if executionTimeAllowance <= 0 { Going.breaks("Invalid parameter not satisfying: executionTimeAllowance > 0") } } }
    open class func setUp() {}
    open class func tearDown() {}
    open class var testInvocations: [NSInvocation] { Tests.of(self)?.tests.map { NSInvocation(Selector($0.name)) } ?? [] }
    /// The tests of the class as they are run: who overrides it says which, and may give them more than a name.
    open class var defaultTestSuite: XCTestSuite { XCTestCaseSuite(forTestCaseClass: self) }
    /// Once upright, once turned, in light and in dark, as far as the app goes along
    open class var runsForEachTargetApplicationUIConfiguration: Bool { false }
    var configuration: _Configuration?
    open class var defaultMetrics: [any XCTMetric] { [XCTClockMetric()] }
    open class var defaultMeasureOptions: XCTMeasureOptions { .default }
    open class var defaultPerformanceMetrics: [XCTPerformanceMetric] { [.wallClockTime] }
    /// How it goes, for as long as it does
    var going: Going?
    open override func perform(_ run: XCTestRun) { Going.through(self, run) }
    /// The whole of a test: what comes before it, itself, and what comes after.
    nonisolated open func invokeTest() { here { going?.all() } }
    /// Something is wrong with it. Who overrides this may change what is said, or keep it to itself.
    nonisolated open func record(_ issue: XCTIssue) { Going.take(issue, self) }
    open func recordFailure(withDescription d: String, inFile f: String, atLine l: Int, expected: Bool) {
        Going.take(XCTIssue(type: expected ? .assertionFailure : .uncaughtException, compactDescription: d, sourceCodeContext: XCTSourceCodeContext(location: XCTSourceCodeLocation(filePath: f, lineNumber: l))), self)
    }
    /// Where something went wrong that doesn't say so itself
    var place: XCTSourceCodeLocation?
    enum After { case now(() throws -> Void), later(() async throws -> Void) }
    var after: [After] = [], open: [XCTestExpectation] = []
    open func addTeardownBlock(_ f: @escaping () async throws -> Void) { after.append(.later(f)) }
    open func addTeardownBlock(_ f: @escaping () throws -> Void) { after.append(.now(f)) }
    open func add(_ a: XCTAttachment) { a.tell(); a.keep() }

    // MARK: Waiting

    private func opened<E: XCTestExpectation>(_ e: E) -> E { open.append(e); return e }
    open func expectation(description d: String) -> XCTestExpectation { let e = XCTestExpectation(description: d); e.assertForOverFulfill = true; return opened(e) }
    open func expectation(forNotification n: Notification.Name, object: Any?, handler: ((Notification) -> Bool)? = nil) -> XCTestExpectation { expectation(forNotification: n, object: object, notificationCenter: .default, handler: handler) }
    open func expectation(forNotification n: Notification.Name, object: Any?, notificationCenter c: NotificationCenter, handler: ((Notification) -> Bool)? = nil) -> XCTestExpectation {
        let e = XCTNSNotificationExpectation(name: n, object: object, notificationCenter: c)
        e.handler = handler
        return opened(e)
    }
    open func expectation(for p: NSPredicate, evaluatedWith o: Any?, handler: (() -> Bool)? = nil) -> XCTestExpectation { let e = XCTNSPredicateExpectation(predicate: p, object: o); e.handler = handler; return opened(e) }
    open func keyValueObservingExpectation(for o: Any, keyPath: String, expectedValue: Any?) -> XCTestExpectation { opened(XCTKVOExpectation(keyPath: keyPath, object: o, expectedValue: expectedValue)) }
    open func keyValueObservingExpectation(for o: Any, keyPath: String, handler: ((Any, [AnyHashable: Any]) -> Bool)? = nil) -> XCTestExpectation { let e = XCTKVOExpectation(keyPath: keyPath, object: o); e.handler = handler; return opened(e) }
    public func expectation<T: NSObject, V: Equatable>(that k: KeyPath<T, V>, on o: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], willEqual v: V) -> XCTKeyPathExpectation<T, V> { opened(XCTKeyPathExpectation(keyPath: k, observedObject: o, options: options, expectedValue: v)) }
    public func expectation<T: NSObject, V>(that k: KeyPath<T, V>, on o: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], willSatisfy f: XCTKeyPathExpectation<T, V>.SynchronousFilter? = nil) -> XCTKeyPathExpectation<T, V> { opened(XCTKeyPathExpectation(keyPath: k, observedObject: o, options: options, filter: f)) }
    @_disfavoredOverload public func expectation<T: NSObject, V>(that k: KeyPath<T, V>, on o: T, options: NSKeyValueObservingOptions = [.initial, .new, .old], willSatisfy f: XCTKeyPathExpectation<T, V>.AsynchronousFilter?) -> XCTKeyPathExpectation<T, V> { opened(XCTKeyPathExpectation(keyPath: k, observedObject: o, options: options, filter: f)) }
    /// It says that something went wrong where the test called for it.
    private func waiter() -> XCTWaiter { let w = XCTWaiter(delegate: self); w.place = Going.caller(); return w }
    @available(*, noasync, message: "Use await fulfillment(of:timeout:enforceOrder:) instead") open func wait(for all: [XCTestExpectation]) { wait(for: all, timeout: .infinity, enforceOrder: false) }
    @available(*, noasync, message: "Use await fulfillment(of:timeout:enforceOrder:) instead") open func wait(for all: [XCTestExpectation], timeout: TimeInterval) { wait(for: all, timeout: timeout, enforceOrder: false) }
    @available(*, noasync, message: "Use await fulfillment(of:timeout:enforceOrder:) instead") open func wait(for all: [XCTestExpectation], enforceOrder: Bool) { wait(for: all, timeout: .infinity, enforceOrder: enforceOrder) }
    @available(*, noasync, message: "Use await fulfillment(of:timeout:enforceOrder:) instead") open func wait(for all: [XCTestExpectation], timeout: TimeInterval, enforceOrder: Bool) { going?.hear(); _ = waiter().wait(for: all, timeout: timeout, enforceOrder: enforceOrder) }
    open func waitForExpectations(timeout: TimeInterval, handler: (((any Error)?) -> Void)? = nil) {
        going?.hear()
        let w = waiter(), wanted = open.filter { !$0.isAwaited }
        if wanted.isEmpty { Going.breaks("API violation - call made to wait without any expectations having been set.") }
        let r = w.look(wanted, timeout, false)
        // The handler is told first.
        w.isLater = true
        if w.over(r) == .completed { handler?(nil) } else { handler?(XCTestError(.timeoutWhileWaiting)) }
        going?.hear()
    }
    public func fulfillment(of all: [XCTestExpectation], timeout: TimeInterval = .infinity, enforceOrder: Bool = false) async { _ = await waiter().fulfillment(of: all, timeout: timeout, enforceOrder: enforceOrder) }
    private nonisolated func say(_ w: XCTWaiter, _ said: String) { let (f, l) = w.place ?? Going.caller(); Going.fail(said, f, l, later: w.isLater) }
    nonisolated open func waiter(_ w: XCTWaiter, didTimeoutWithUnfulfilledExpectations all: [XCTestExpectation]) {
        say(w, "Asynchronous wait failed: Exceeded timeout of \(String(format: "%g", w.timeout)) seconds, with unfulfilled expectations: \(all.map { "\"\($0.expectationDescription)\"" }.joined(separator: ", ")).")
    }
    nonisolated open func waiter(_ w: XCTWaiter, fulfillmentDidViolateOrderingConstraintsFor e: XCTestExpectation, requiredExpectation r: XCTestExpectation) { say(w, "Failed due to expectation fulfilled in incorrect order: requires '\(r.expectationDescription)', actually fulfilled '\(e.expectationDescription)'.") }
    nonisolated open func waiter(_ w: XCTWaiter, didFulfillInvertedExpectation e: XCTestExpectation) { say(w, "Fulfilled inverted expectation \"\(e.expectationDescription)\".") }
    nonisolated open func nestedWaiter(_ w: XCTWaiter, wasInterruptedByTimedOutWaiter outer: XCTWaiter) { say(w, "Asynchronous waiter \(w) failed: interrupted by timeout of containing waiter \(outer)") }

    // MARK: Measuring

    /// What is being measured, by metrics or the older way, and whether something was: a test has one measurement.
    private var measuring: Measuring?, older: Timing?, hasMeasured = false
    private func mayMeasure() {
        going?.hear()
        if hasMeasured { Going.breaks("Can only record one set of metrics per test method.") }
    }
    open func startMeasuring() {
        if let measuring { return measuring.start() }
        guard let older else { return Going.breaks("Cannot start measuring. -startMeasuring is only supported from a block passed to -measure...Block:") }
        older.start()
    }
    open func stopMeasuring() {
        if let measuring { return measuring.stop() }
        guard let older else { return Going.breaks("Cannot stop measuring. -stopMeasuring is only supported from a block passed to -measure...Block:") }
        older.stop()
    }
    open func measure(_ block: () -> Void) { measureMetrics([.wallClockTime], automaticallyStartMeasuring: true, for: block) }
    open func measureMetrics(_ metrics: [XCTPerformanceMetric], automaticallyStartMeasuring auto: Bool, for block: () -> Void) {
        if older != nil { Going.breaks("Cannot measure metrics while already measuring metrics.") }
        // Within a newer one it goes well only once: it stops what isn't its own, and the next turn hears of that.
        if let wrong = measuring?.before { Going.breaks(wrong.rawValue) }
        mayMeasure()
        if metrics.isEmpty { Going.breaks("Invalid parameter not satisfying: [metrics count] > 0") }
        if let odd = metrics.first(where: { $0 != .wallClockTime }) { Going.breaks("Unknown metric: \(odd.rawValue)") }
        let place = Going.caller(), all = (0..<10).map { _ in
            let one = Timing()
            older = one
            if auto { startMeasuring() }
            block()
            if measuring != nil { stopMeasuring() } else { one.end() }
            return one.seconds
        }
        older = nil
        if measuring != nil { return }
        hasMeasured = true
        Measuring.tell("Time", "seconds", metrics[0].rawValue, .prefersSmaller, all, place, Going.words(self), slack: "0.100")
    }
    open func measure(options: XCTMeasureOptions, block: () -> Void) { measure(metrics: Self.defaultMetrics, options: options, block: block) }
    open func measure(metrics: [any XCTMetric], block: () -> Void) { measure(metrics: metrics, options: Self.defaultMeasureOptions, block: block) }
    /// The first time doesn't count.
    open func measure(metrics: [any XCTMetric], options: XCTMeasureOptions, block: () -> Void) {
        if measuring != nil { Going.breaks("Cannot measure, already measuring.") }
        mayMeasure()
        if metrics.isEmpty { Going.breaks("Invalid parameter not satisfying: metrics.count != 0") }
        if options.iterationCount < 0 { Going.breaks("Invalid parameter not satisfying: iterationCount > 0") }
        var before: Measuring.Wrong?
        let place = Going.caller(), turns = (0...options.iterationCount).map { _ in
            let one = Measuring(metrics.map { $0.copy(with: nil) as! any XCTMetric }, options.invocationOptions, before)
            measuring = one
            defer { before = one.wrong }
            one.turn(block)
            return one
        }
        measuring = nil
        if let i = turns.firstIndex(where: { $0.wrong != nil }), let wrong = turns[i].wrong {
            if i > 0, wrong == .unbegun { Going.breaks("Non-zero exit code from iteration [\(i)] code=5", "Failed to run Block") }
            Going.breaks(wrong.rawValue)
        }
        var all: [[XCTPerformanceMeasurement]] = []
        for one in turns { do { all.append(try one.measured()) } catch { Going.breaks("\(error as NSError)") } }
        hasMeasured = true
        all.removeFirst()
        var told: Set<String> = []
        for one in all.first ?? [] where told.insert(one.identifier).inserted {
            // What wasn't there each time is left out.
            let values = all.compactMap { $0.last { $0.identifier == one.identifier } }
            if values.count == all.count { Measuring.tell(one.displayName, one.unitSymbol, one.identifier, one.polarity, values.map(\.doubleValue), place, Going.words(self)) }
        }
    }
}
