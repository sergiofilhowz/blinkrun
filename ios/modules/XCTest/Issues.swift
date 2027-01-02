import Foundation

// What is told of a test: what was wrong and where, how it went as a whole, and who wants to hear of it. In the words of
// Apple's, and in its order.

public final class XCTSourceCodeLocation: NSObject, @unchecked Sendable {
    public let fileURL: URL, lineNumber: Int
    public init(fileURL: URL, lineNumber: Int) { (self.fileURL, self.lineNumber) = (fileURL, lineNumber) }
    public convenience init(filePath: String, lineNumber: Int) { self.init(fileURL: URL(fileURLWithPath: filePath), lineNumber: lineNumber) }
    public convenience init(filePath: StaticString = #filePath, lineNumber: UInt = #line) { self.init(filePath: "\(filePath)", lineNumber: Int(lineNumber)) }
    var words: String { "\(fileURL.path):\(lineNumber)" }
    /// Nobody knows where, and it is said like that
    static let unknown = XCTSourceCodeLocation(filePath: "<unknown>", lineNumber: 0)
    public override var description: String { "XCTSourceCodeLocation \(fileURL):\(lineNumber)" }
}
public final class XCTSourceCodeSymbolInfo: NSObject, @unchecked Sendable {
    public let imageName: String, symbolName: String, location: XCTSourceCodeLocation?
    public init(imageName: String, symbolName: String, location: XCTSourceCodeLocation?) { (self.imageName, self.symbolName, self.location) = (imageName, symbolName, location) }
    public override var description: String { "XCTSourceCodeSymbolInfo \(imageName).\(symbolName) @ \(location.map { "\($0.fileURL.path):\($0.lineNumber)" } ?? "(null)")" }
}
public final class XCTSourceCodeFrame: NSObject, @unchecked Sendable {
    public let address: UInt64
    public let symbolInfo: XCTSourceCodeSymbolInfo?
    public var symbolicationError: (any Error)? { nil }
    public init(address: UInt64, symbolInfo: XCTSourceCodeSymbolInfo?) { (self.address, self.symbolInfo) = (address, symbolInfo) }
    public convenience init(address: UInt64) { self.init(address: address, symbolInfo: nil) }
    public override var description: String { "XCTSourceCodeFrame: 0x\(String(address, radix: 16))" }
    /// Apple's has both names, which Swift allows only where they differ.
    public func symbolInfo(_ none: Void = ()) throws -> XCTSourceCodeSymbolInfo { guard let known: XCTSourceCodeSymbolInfo = symbolInfo else { throw CocoaError(.featureUnsupported) }; return known }
}
public final class XCTSourceCodeContext: NSObject, @unchecked Sendable {
    public let callStack: [XCTSourceCodeFrame], location: XCTSourceCodeLocation?
    public init(callStack: [XCTSourceCodeFrame], location: XCTSourceCodeLocation?) { (self.callStack, self.location) = (callStack, location) }
    public convenience init(callStackAddresses a: [NSNumber], location: XCTSourceCodeLocation?) { self.init(callStack: a.map { XCTSourceCodeFrame(address: $0.uint64Value) }, location: location) }
    /// Of all that called it only the line in the tests is known.
    public convenience init(location: XCTSourceCodeLocation?) {
        let (f, l) = Going.caller(), here = f == "<unknown>" ? location : XCTSourceCodeLocation(filePath: f, lineNumber: Int(l))
        self.init(callStack: [XCTSourceCodeFrame(address: 0, symbolInfo: here.map { XCTSourceCodeSymbolInfo(imageName: Tests.module, symbolName: "", location: $0) })], location: location)
    }
    public convenience override init() { self.init(location: nil) }
}

open class XCTIssueReference: NSObject, NSCopying, @unchecked Sendable {
    /// `_automation` is what the tests of the interface say, which Apple's has no name for.
    @_foreign("XCTIssueType") public enum IssueType: Int, Sendable {
        case assertionFailure, thrownError, uncaughtException, performanceRegression, system, unmatchedExpectedFailure, _automation = 103
        var words: String {
            switch self {
            case .assertionFailure: "Assertion Failure"
            case .thrownError: "Thrown Error"
            case .uncaughtException: "Uncaught Exception"
            case .performanceRegression: "Performance Regression"
            case .system: "System Error"
            case .unmatchedExpectedFailure: "Unmatched Expected Failure"
            case ._automation: "UI Automation Failure"
            }
        }
    }
    @_foreign("XCTIssueSeverity") public enum Severity: Int, Comparable, Sendable { case warning = 4, error = 8; public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }
    fileprivate var issue: XCTIssue
    fileprivate init(_ i: XCTIssue) { issue = i }
    public init(type t: IssueType, compactDescription c: String, detailedDescription d: String?, sourceCodeContext s: XCTSourceCodeContext, associatedError e: (any Error)?, attachments a: [XCTAttachment], severity: Severity) {
        issue = XCTIssue(type: t, compactDescription: c, detailedDescription: d, sourceCodeContext: s, associatedError: e, attachments: a, severity: severity)
    }
    public convenience init(type t: IssueType, compactDescription c: String, detailedDescription d: String?, sourceCodeContext s: XCTSourceCodeContext, associatedError e: (any Error)?, attachments a: [XCTAttachment]) {
        self.init(type: t, compactDescription: c, detailedDescription: d, sourceCodeContext: s, associatedError: e, attachments: a, severity: .error)
    }
    public convenience init(type t: IssueType, compactDescription c: String) { self.init(type: t, compactDescription: c, severity: .error) }
    public convenience init(type t: IssueType, compactDescription c: String, severity: Severity) { self.init(type: t, compactDescription: c, detailedDescription: nil, sourceCodeContext: XCTSourceCodeContext(), associatedError: nil, attachments: [], severity: severity) }
    open var type: IssueType { issue.type }
    open var compactDescription: String { issue.compactDescription }
    open var detailedDescription: String? { issue.detailedDescription }
    open var sourceCodeContext: XCTSourceCodeContext { issue.sourceCodeContext }
    open var associatedError: (any Error)? { issue.associatedError }
    open var attachments: [XCTAttachment] { issue.attachments }
    open var severity: Severity { issue.severity }
    public var isFailure: Bool { issue.isFailure }
    public func copy(with zone: NSZone? = nil) -> Any { XCTIssueReference(issue) }
    public override var description: String { issue.description }
}
public final class XCTMutableIssue: XCTIssueReference, @unchecked Sendable {
    public override var type: IssueType { get { issue.type } set { issue.type = newValue } }
    public override var compactDescription: String { get { issue.compactDescription } set { issue.compactDescription = newValue } }
    public override var detailedDescription: String? { get { issue.detailedDescription } set { issue.detailedDescription = newValue } }
    public override var sourceCodeContext: XCTSourceCodeContext { get { issue.sourceCodeContext } set { issue.sourceCodeContext = newValue } }
    public override var associatedError: (any Error)? { get { issue.associatedError } set { issue.associatedError = newValue } }
    public override var attachments: [XCTAttachment] { get { issue.attachments } set { issue.attachments = newValue } }
    public override var severity: Severity { get { issue.severity } set { issue.severity = newValue } }
    public func add(_ a: XCTAttachment) { issue.add(a) }
}
/// Something wrong, or a warning.
public struct XCTIssue: Hashable, CustomStringConvertible, @unchecked Sendable {
    public typealias IssueType = XCTIssueReference.IssueType
    public typealias Severity = XCTIssueReference.Severity
    public var type: IssueType, compactDescription: String, detailedDescription: String?, sourceCodeContext: XCTSourceCodeContext, associatedError: (any Error)?, attachments: [XCTAttachment], severity: Severity
    public init(type: IssueType, compactDescription: String, detailedDescription: String? = nil, sourceCodeContext: XCTSourceCodeContext = .init(), associatedError: (any Error)? = nil, attachments: [XCTAttachment] = [], severity: Severity = .error) {
        (self.type, self.compactDescription, self.detailedDescription, self.sourceCodeContext) = (type, compactDescription, detailedDescription, sourceCodeContext)
        (self.associatedError, self.attachments, self.severity) = (associatedError, attachments, severity)
    }
    /// What said that it would go wrong
    var isMet: Expected?
    /// The test has had its say, and it was found off the main thread
    var isRecorded = false, isElsewhere = false
    public var isFailure: Bool { severity >= .error }
    public mutating func add(_ a: XCTAttachment) { attachments.append(a) }
    public var description: String { "\(type.words)\(sourceCodeContext.location.map { " at \($0.fileURL.lastPathComponent):\($0.lineNumber)" } ?? ""): \(compactDescription)" }
    public static func == (a: Self, b: Self) -> Bool {
        a.type == b.type && a.compactDescription == b.compactDescription && a.detailedDescription == b.detailedDescription && a.sourceCodeContext === b.sourceCodeContext && a.attachments == b.attachments && a.severity == b.severity
    }
    public func hash(into h: inout Hasher) { h.combine(type); h.combine(compactDescription); h.combine(severity) }
}
public final class XCTExpectedFailure: NSObject, @unchecked Sendable {
    public let failureReason: String?, issue: XCTIssue
    init(_ r: String?, _ i: XCTIssue) { (failureReason, issue) = (r, i) }
    public final class Options: NSObject, @unchecked Sendable {
        public var isEnabled = true, isStrict = true, issueMatcher: (XCTIssue) -> Bool = { _ in true }
        public class func nonStrict() -> Options { let o = Options(); o.isStrict = false; return o }
    }
}

// MARK: How it went

@preconcurrency open class XCTestRun: NSObject, @unchecked Sendable {
    public let test: XCTest
    public private(set) var startDate: Date?, stopDate: Date?
    fileprivate(set) var failed = 0, odd = 0, skipped = 0, done = 0
    public init(test: XCTest) { self.test = test }
    open func start() {
        if startDate != nil { Going.breaks("Invalid attempt to start a test run that has already been started: \(self)") }
        startDate = Date()
    }
    open override var description: String { "<\(type(of: self)): \(_address(self)), Started: \(startDate.map { "\($0)" } ?? "(null)"), Stopped: \(stopDate.map { "\($0)" } ?? "(null)"), Test: \(here { test.description })>" }
    open override var debugDescription: String { description }
    open func stop() { stopDate = Date(); done = 1 }
    open func record(_ i: XCTIssue) { guard i.isFailure else { return }; if i.type == .assertionFailure || i.type == .performanceRegression { failed += 1 } else { odd += 1 } }
    func skip() { skipped = 1 }
    /// Older than issues
    open func recordFailure(withDescription d: String, inFile f: String?, atLine l: Int, expected: Bool) {
        record(XCTIssue(type: expected ? .assertionFailure : .uncaughtException, compactDescription: d, sourceCodeContext: XCTSourceCodeContext(location: f.map { XCTSourceCodeLocation(filePath: $0, lineNumber: l) })))
    }
    open var testCaseCount: Int { here { test.testCaseCount } }
    open var executionCount: Int { done }
    open var skipCount: Int { skipped }
    open var failureCount: Int { failed }
    open var unexpectedExceptionCount: Int { odd }
    open var totalFailureCount: Int { failureCount + unexpectedExceptionCount }
    open var hasSucceeded: Bool { stopDate != nil && totalFailureCount == 0 }
    open var hasBeenSkipped: Bool { skipCount > 0 && skipCount == executionCount }
    open var totalDuration: TimeInterval { startDate.map { (stopDate ?? Date()).timeIntervalSince($0) } ?? 0 }
    open var testDuration: TimeInterval { totalDuration }
}
open class XCTestCaseRun: XCTestRun, @unchecked Sendable {
    open func recordFailure(inTest c: XCTestCase, withDescription d: String, inFile f: String, atLine l: Int, expected: Bool) { here { c.recordFailure(withDescription: d, inFile: f, atLine: l, expected: expected) } }
}
open class XCTestSuiteRun: XCTestRun, @unchecked Sendable {
    public private(set) var testRuns: [XCTestRun] = []
    open func addTestRun(_ r: XCTestRun) { testRuns.append(r) }
    open override var executionCount: Int { testRuns.reduce(0) { $0 + $1.executionCount } }
    open override var skipCount: Int { testRuns.reduce(0) { $0 + $1.skipCount } }
    open override var failureCount: Int { testRuns.reduce(failed) { $0 + $1.failureCount } }
    open override var unexpectedExceptionCount: Int { testRuns.reduce(odd) { $0 + $1.unexpectedExceptionCount } }
    open override var testDuration: TimeInterval { testRuns.reduce(0) { $0 + $1.testDuration } }
}
// MARK: Who wants to hear of it

@MainActor @preconcurrency public protocol XCTestObservation: NSObjectProtocol {
    func testBundleWillStart(_ b: Bundle)
    func testBundleDidFinish(_ b: Bundle)
    func testSuiteWillStart(_ s: XCTestSuite)
    func testSuiteDidFinish(_ s: XCTestSuite)
    func testSuite(_ s: XCTestSuite, didRecord i: XCTIssue)
    func testSuite(_ s: XCTestSuite, didRecord e: XCTExpectedFailure)
    func testSuite(_ s: XCTestSuite, didFailWithDescription d: String, inFile f: String?, atLine l: Int)
    func testCaseWillStart(_ c: XCTestCase)
    func testCaseDidFinish(_ c: XCTestCase)
    func testCase(_ c: XCTestCase, didRecord i: XCTIssue)
    func testCase(_ c: XCTestCase, didRecord e: XCTExpectedFailure)
    func testCase(_ c: XCTestCase, didFailWithDescription d: String, inFile f: String?, atLine l: Int)
}
extension XCTestObservation {
    public func testBundleWillStart(_ b: Bundle) {}
    public func testBundleDidFinish(_ b: Bundle) {}
    public func testSuiteWillStart(_ s: XCTestSuite) {}
    public func testSuiteDidFinish(_ s: XCTestSuite) {}
    public func testSuite(_ s: XCTestSuite, didRecord i: XCTIssue) { let p = i.sourceCodeContext.location; testSuite(s, didFailWithDescription: i.compactDescription, inFile: p?.fileURL.path, atLine: p?.lineNumber ?? 0) }
    public func testSuite(_ s: XCTestSuite, didRecord e: XCTExpectedFailure) {}
    public func testSuite(_ s: XCTestSuite, didFailWithDescription d: String, inFile f: String?, atLine l: Int) {}
    public func testCaseWillStart(_ c: XCTestCase) {}
    public func testCaseDidFinish(_ c: XCTestCase) {}
    public func testCase(_ c: XCTestCase, didRecord i: XCTIssue) { let p = i.sourceCodeContext.location; testCase(c, didFailWithDescription: i.compactDescription, inFile: p?.fileURL.path, atLine: p?.lineNumber ?? 0) }
    public func testCase(_ c: XCTestCase, didRecord e: XCTExpectedFailure) {}
    public func testCase(_ c: XCTestCase, didFailWithDescription d: String, inFile f: String?, atLine l: Int) {}
}
@preconcurrency public final class XCTestObservationCenter: NSObject, @unchecked Sendable {
    @objc(sharedTestObservationCenter) public static let shared = XCTestObservationCenter()
    private var all: [any XCTestObservation] = []
    /// By its name, one whose class became an observer while the tests run
    @objc(addTestObserver:) func add(named o: AnyObject) { addTestObserver(o as? any XCTestObservation ?? Later(o)) }
    @nonobjc public func addTestObserver(_ o: any XCTestObservation) { if !all.contains(where: { $0 === o }) { all.append(o) } }
    public func removeTestObserver(_ o: any XCTestObservation) { all.removeAll { $0 === o } }
    func tell(_ f: @MainActor (any XCTestObservation) -> Void) { for o in all { here { f(o) } } }
}
/// Tells an object what it has a method for.
private final class Later: NSObject, XCTestObservation {
    let to: AnyObject
    init(_ o: AnyObject) { to = o }
    private func tell(_ name: String, _ a: Any, _ b: Any? = nil) { let s = Selector(name); if s.fits(to) { s.send(to: to, a, b) } }
    func testBundleWillStart(_ b: Bundle) { tell("testBundleWillStart:", b) }
    func testBundleDidFinish(_ b: Bundle) { tell("testBundleDidFinish:", b) }
    func testSuiteWillStart(_ s: XCTestSuite) { tell("testSuiteWillStart:", s) }
    func testSuiteDidFinish(_ s: XCTestSuite) { tell("testSuiteDidFinish:", s) }
    func testCaseWillStart(_ c: XCTestCase) { tell("testCaseWillStart:", c) }
    func testCaseDidFinish(_ c: XCTestCase) { tell("testCaseDidFinish:", c) }
    func testCase(_ c: XCTestCase, didRecord i: XCTIssue) { tell("testCase:didRecordIssue:", c, i) }
}
public let XCTestErrorDomain = "com.apple.XCTestErrorDomain"
@_foreign("related decl 'e' for XCTestErrorCode") public struct XCTestError: _BridgedStoredNSError, @unchecked Sendable {
    @_foreign("XCTestErrorCode") public enum Code: Int, _ErrorCodeProtocol, Sendable { public typealias _ErrorType = XCTestError; case timeoutWhileWaiting, failureWhileWaiting }
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var timeoutWhileWaiting: Code { .timeoutWhileWaiting }
    public static var failureWhileWaiting: Code { .failureWhileWaiting }
    public static var errorDomain: String { XCTestErrorDomain }
}
public typealias XCWaitCompletionHandler = ((any Error)?) -> Void
/// Whether tests are run in this process
open class XCTestProbe: NSObject { open class func isTesting() -> Bool { true } }
public var XCT_UI_TESTING_AVAILABLE: Int32 { 1 }
