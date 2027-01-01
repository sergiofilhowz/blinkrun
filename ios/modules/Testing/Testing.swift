import Foundation
import XCTest

// Swift Testing. The compiler writes each `@Test` and `@Suite` down as a `_WrittenTest` and a `_TestSuite`, and calls `_macro_expect` for
// `#expect`; XCTest has the loop that runs them, one after the other, each in a task of its own.

public struct Comment: RawRepresentable, Hashable, Sendable, Codable, ExpressibleByStringInterpolation, CustomStringConvertible {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(stringLiteral s: String) { rawValue = s }
    public var description: String { rawValue }
}
public struct SourceLocation: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    public var fileID: String, filePath: String, line: Int, column: Int
    public init(fileID: String = #fileID, filePath: String = #filePath, line: Int = #line, column: Int = #column) { (self.fileID, self.filePath, self.line, self.column) = (fileID, filePath, line, column) }
    public var fileName: String { String(fileID.split(separator: "/").last ?? "") }
    public var moduleName: String { String(fileID.split(separator: "/").first ?? "") }
    public var description: String { "\(fileName):\(line):\(column)" }
    public static func < (a: SourceLocation, b: SourceLocation) -> Bool { (a.fileID, a.line, a.column) < (b.fileID, b.line, b.column) }
}
/// `#_sourceLocation`, which most often is what a parameter has if nothing is given: where that call is.
public func _macro__sourceLocation(fileID: String = #fileID, filePath: String = #filePath, line: Int = #line, column: Int = #column) -> SourceLocation { SourceLocation(fileID: fileID, filePath: filePath, line: line, column: column) }
public protocol CustomTestStringConvertible { var testDescription: String { get } }
public protocol CustomTestArgumentEncodable: Sendable { associatedtype ID: Encodable; var id: ID { get } }
extension String {
    public init(describingForTest v: Any) {
        if let one = v as? any CustomTestStringConvertible { self = one.testDescription } else if let s = v as? String { self = "\"\(s)\"" } else { self = String(describing: v) }
    }
}

// MARK: Traits

public protocol TestScoping: Sendable { func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws }
public protocol Trait: Sendable {
    func prepare(for test: Test) async throws
    var comments: [Comment] { get }
    associatedtype TestScopeProvider: TestScoping = Never
    func scopeProvider(for test: Test, testCase: Test.Case?) -> TestScopeProvider?
}
public protocol TestTrait: Trait {}
public protocol SuiteTrait: Trait { var isRecursive: Bool { get } }
extension Trait { public func prepare(for test: Test) async throws {}; public var comments: [Comment] { [] } }
extension Trait where TestScopeProvider == Never { public func scopeProvider(for test: Test, testCase: Test.Case?) -> Never? { nil } }
extension Trait where Self: TestScoping { public func scopeProvider(for test: Test, testCase: Test.Case?) -> Self? { testCase == nil ? nil : self } }
extension SuiteTrait { public var isRecursive: Bool { false } }
extension Never: TestScoping { public func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {} }

public struct ConditionTrait: TestTrait, SuiteTrait {
    public var comments: [Comment], sourceLocation: SourceLocation
    let holds: @Sendable () async throws -> Bool
    public var isRecursive: Bool { true }
    public func evaluate() async throws -> Bool { try await holds() }
    public func prepare(for test: Test) async throws { if !(try await holds()) { throw Skipped(why: comments.first?.rawValue) } }
}
struct Skipped: Error { let why: String? }
extension Trait where Self == ConditionTrait {
    public static func enabled(if c: @autoclosure @escaping @Sendable () throws -> Bool, _ comment: Comment? = nil, sourceLocation l: SourceLocation = SourceLocation()) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l) { try c() } }
    public static func enabled(_ comment: Comment? = nil, sourceLocation l: SourceLocation = SourceLocation(), _ c: @escaping @Sendable () async throws -> Bool) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l, holds: c) }
    public static func disabled(_ comment: Comment? = nil, sourceLocation l: SourceLocation = SourceLocation()) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l) { false } }
    public static func disabled(if c: @autoclosure @escaping @Sendable () throws -> Bool, _ comment: Comment? = nil, sourceLocation l: SourceLocation = SourceLocation()) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l) { !(try c()) } }
    public static func disabled(_ comment: Comment? = nil, sourceLocation l: SourceLocation = SourceLocation(), _ c: @escaping @Sendable () async throws -> Bool) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l) { !(try await c()) } }
}
public struct ParallelizationTrait: TestTrait, SuiteTrait { public var isRecursive: Bool { true } }
extension Trait where Self == ParallelizationTrait { public static var serialized: Self { Self() } }
public struct TimeLimitTrait: TestTrait, SuiteTrait {
    public struct Duration: Sendable { let time: Swift.Duration; public static func minutes(_ n: some BinaryInteger) -> Self { Self(time: .seconds(Int(n) * 60)) } }
    public var timeLimit: Swift.Duration
    public var isRecursive: Bool { true }
}
extension Trait where Self == TimeLimitTrait { public static func timeLimit(_ d: Self.Duration) -> Self { Self(timeLimit: d.time) } }
public struct Bug: TestTrait, SuiteTrait, Hashable, Codable {
    public var url: String?, id: String?, title: Comment?
    public var comments: [Comment] { title.map { [$0] } ?? [] }
}
extension Trait where Self == Bug {
    public static func bug(_ url: String, _ title: Comment? = nil) -> Self { Self(url: url, title: title) }
    public static func bug(_ url: String? = nil, id: String, _ title: Comment? = nil) -> Self { Self(url: url, id: id, title: title) }
    public static func bug(_ url: String? = nil, id: some Numeric, _ title: Comment? = nil) -> Self { Self(url: url, id: "\(id)", title: title) }
}
/// `@Tag static var slow: Self`: the variable is a tag by itself.
@propertyWrapper public struct Tag: Hashable, Sendable {
    nonisolated(unsafe) private static var count = 0
    let number: Int
    public init() { Self.count += 1; number = Self.count }
    public var wrappedValue: Tag { self }
    public struct List: TestTrait, SuiteTrait, Hashable { public var tags: [Tag]; public var isRecursive: Bool { true } }
}
extension Trait where Self == Tag.List { public static func tags(_ all: Tag...) -> Self { Self(tags: all) } }

// MARK: Tests

public struct Test: Sendable, Identifiable {
    public var id: String, name: String, displayName: String?
    public var traits: [any Trait]
    public var sourceLocation = SourceLocation(fileID: "", filePath: "", line: 0, column: 0)
    public var isSuite: Bool { false }
    public var tags: Set<Tag> { Set(traits.compactMap { ($0 as? Tag.List)?.tags }.joined()) }
    public var comments: [Comment] { traits.flatMap { $0.comments } }
    public struct Case: Sendable { let words: String?; @TaskLocal public static var current: Case?; public var isParameterized: Bool { words != nil } }
    @TaskLocal public static var current: Test?
}
public struct _TestSuite {
    let name: String?, traits: [any SuiteTrait]
    public init(_ name: String? = nil, _ traits: any SuiteTrait...) { (self.name, self.traits) = (name, traits) }
    // `@Suite(.serialized)`: a name that isn't there is no `nil`.
    public init(_ first: any SuiteTrait, _ others: any SuiteTrait...) { (name, traits) = (nil, [first] + others) }
}
public struct _WrittenTest {
    public typealias Body = @Sendable () async throws -> Void
    let name: String, said: String?, traits: [any TestTrait], cases: [(words: String?, run: Body)]
    private init(_ n: String, _ s: String?, _ t: [any TestTrait], _ c: [(String?, Body)]) { (name, said, traits, cases) = (n, s, t, c) }
    public init(_ n: String, _ s: String? = nil, _ t: any TestTrait..., body: @escaping Body) { self.init(n, s, t, [(nil, body)]) }
    public init(_ n: String, _ first: any TestTrait, _ t: any TestTrait..., body: @escaping Body) { self.init(n, nil, [first] + t, [(nil, body)]) }
    public init<C: Collection>(_ n: String, _ s: String? = nil, _ t: any TestTrait..., arguments c: C, body: @escaping @Sendable (C.Element) async throws -> Void) { self.init(n, s, t, Self.each(c, body)) }
    public init<C: Collection>(_ n: String, _ first: any TestTrait, _ t: any TestTrait..., arguments c: C, body: @escaping @Sendable (C.Element) async throws -> Void) { self.init(n, nil, [first] + t, Self.each(c, body)) }
    public init<A: Collection, B: Collection>(_ n: String, _ s: String? = nil, _ t: any TestTrait..., arguments a: A, _ b: B, body: @escaping @Sendable (A.Element, B.Element) async throws -> Void) { self.init(n, s, t, Self.both(a, b, body)) }
    public init<A: Collection, B: Collection>(_ n: String, _ first: any TestTrait, _ t: any TestTrait..., arguments a: A, _ b: B, body: @escaping @Sendable (A.Element, B.Element) async throws -> Void) { self.init(n, nil, [first] + t, Self.both(a, b, body)) }
    private static func each<C: Collection>(_ c: C, _ body: @escaping @Sendable (C.Element) async throws -> Void) -> [(String?, Body)] {
        c.map { one in nonisolated(unsafe) let one = one; return (String(describingForTest: one), { try await body(one) }) }
    }
    private static func both<A: Collection, B: Collection>(_ a: A, _ b: B, _ body: @escaping @Sendable (A.Element, B.Element) async throws -> Void) -> [(String?, Body)] {
        a.flatMap { x in b.map { y in nonisolated(unsafe) let both = (x, y); return ("\(String(describingForTest: x)), \(String(describingForTest: y))", { try await body(both.0, both.1) }) } }
    }
}
/// Adds a test to those of its suite.
@MainActor public func _add(_ all: inout [_TestGroup], _ id: String, _ group: String, _ suites: [_TestSuite], _ t: _WrittenTest) {
    if all.last?.name != group { all.append(_TestGroup(group)) }
    all[all.count - 1].tests.append((id, { Running.run(id, suites, t) }))
}
@MainActor enum Running {
    nonisolated(unsafe) static var failures = 0, known: [(Issue) -> Bool] = [], sides: String?
    static func run(_ id: String, _ suites: [_TestSuite], _ t: _WrittenTest) {
        _isInTesting = { Test.current != nil }
        let traits: [any Trait] = suites.flatMap { $0.traits.map { $0 as any Trait } } + t.traits.map { $0 as any Trait }
        let test = Test(id: id, name: t.name, displayName: t.said, traits: traits)
        let shown = t.said.map { "\"\($0)\"" } ?? t.name, began = ProcessInfo.processInfo.systemUptime
        failures = 0
        print("◇ Test \(shown) started.")
        _TestReport.tell("began", id)
        var over = false, skipped: Skipped?
        Task { @MainActor in
            do {
                for one in traits { try await one.prepare(for: test) }
                for c in t.cases {
                    if let words = c.words { print("◇ Test case passing 1 argument \(words) to \(shown) started.") }
                    await Test.$current.withValue(test) { await Test.Case.$current.withValue(Test.Case(words: c.words)) { await one(test, Test.Case(words: c.words), traits[...], c.run) } }
                }
            } catch let why as Skipped { skipped = why } catch { Issue.record(error) }
            over = true
        }
        while !over { _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 1)) }
        let took = String(format: "%.3f", ProcessInfo.processInfo.systemUptime - began)
        if let skipped, failures == 0 {
            print("➜ Test \(shown) skipped\(skipped.why.map { ": \"\($0)\"" } ?? ".")")
            if let why = skipped.why { _TestReport.tell("why", why) }
            return _TestReport.tell("skipped")
        }
        print(failures == 0 ? "✔ Test \(shown) passed after \(took) seconds." : "✘ Test \(shown) failed after \(took) seconds with \(failures) issue\(failures == 1 ? "" : "s").")
        _TestReport.tell(failures == 0 ? "passed" : "failed")
    }
    static func one(_ test: Test, _ c: Test.Case, _ traits: ArraySlice<any Trait>, _ body: @escaping _WrittenTest.Body) async {
        do { try await scoped(test, c, traits, body) } catch is ExpectationFailedError {} catch let why as Skipped { print("  \(why.why ?? "cancelled")") } catch { Issue.record(error) }
    }
    static func scoped(_ test: Test, _ c: Test.Case, _ traits: ArraySlice<any Trait>, _ body: @escaping _WrittenTest.Body) async throws {
        guard let first = traits.first else { return try await body() }
        try await open(first, test, c) { try await scoped(test, c, traits.dropFirst(), body) }
    }
    static func open<T: Trait>(_ t: T, _ test: Test, _ c: Test.Case, _ body: @escaping _WrittenTest.Body) async throws {
        if let scope = t.scopeProvider(for: test, testCase: c) { try await scope.provideScope(for: test, testCase: c, performing: body) } else { try await body() }
    }
}

// MARK: What goes wrong

public struct ExpectationFailedError: Error { public var expectation: Expectation }
public struct Expectation: Sendable { public var isPassing: Bool, isRequired: Bool, sourceLocation: SourceLocation }
public struct Issue: Sendable, CustomStringConvertible {
    public enum Kind: Sendable { case unconditional, expectationFailed(Expectation), confirmationMiscounted(actual: Int, expected: any RangeExpression & Sendable), errorCaught(any Error), timeLimitExceeded(timeLimitComponents: (seconds: Int64, attoseconds: Int64)), knownIssueNotRecorded, apiMisused, system }
    public enum Severity: Int, Sendable, Comparable, Codable { case warning, error; public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }
    public var kind: Kind, severity = Severity.error, comments: [Comment], sourceLocation: SourceLocation?
    var text: String
    public var error: (any Error)? { if case .errorCaught(let e) = kind { e } else { nil } }
    public var isKnown: Bool { false }
    public var description: String { ([text] + comments.map(\.rawValue)).joined(separator: "\n") }
    @discardableResult public static func record(_ comment: Comment? = nil, severity: Severity = .error, sourceLocation l: SourceLocation = SourceLocation()) -> Issue { said(.unconditional, "Issue recorded", comment, l, severity) }
    @discardableResult public static func record(_ error: any Error, _ comment: Comment? = nil, severity: Severity = .error, sourceLocation l: SourceLocation = SourceLocation()) -> Issue { said(.errorCaught(error), "Caught error: \(error)", comment, l, severity) }
    @discardableResult static func said(_ kind: Kind, _ text: String, _ comment: Comment?, _ l: SourceLocation?, _ severity: Severity = .error) -> Issue {
        let one = Issue(kind: kind, severity: severity, comments: comment.map { [$0] } ?? [], sourceLocation: l, text: text)
        for known in Running.known.reversed() where known(one) { print("✘ Test recorded a known issue\(l.map { " at \($0)" } ?? ""): \(one)"); return one }
        if severity == .warning { print("⚠ Test recorded a warning\(l.map { " at \($0)" } ?? ""): \(one)"); return one }
        Running.failures += 1
        print("✘ Test \(Test.current.map { $0.displayName ?? $0.name } ?? "«unknown»") recorded an issue\(l.map { " at \($0)" } ?? ""): \(one)")
        _TestReport.tell("wrong", "\(l.map { "\($0.filePath):\($0.line): " } ?? "")\(one)")
        return one
    }
}
/// What both sides of a comparison were, where one failed: the compiler calls it before the expectation is told.
public func _sides<A, B>(_ a: A, _ b: B, _ left: String, _ op: String, _ right: String) {
    func one(_ v: Any, _ said: String) -> String { let is_ = String(describingForTest: v); return is_ == said ? said : "(\(said) → \(is_))" }
    Running.sides = "\(one(a, left)) \(op) \(one(b, right))"
}
func failed(_ text: String, _ comment: Comment?, _ l: SourceLocation, required: Bool = false) -> ExpectationFailedError {
    let e = Expectation(isPassing: false, isRequired: required, sourceLocation: l)
    Issue.said(.expectationFailed(e), "Expectation failed: \(Running.sides ?? text)", comment, l)
    Running.sides = nil
    return ExpectationFailedError(expectation: e)
}

// MARK: #expect and #require

public func _macro_expect(_ c: Bool, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column) {
    if !c { _ = failed(text, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
}
public func _macro_require(_ c: Bool, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column) throws {
    if !c { throw failed(text, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true) }
}
public func _macro_require<T>(_ v: T?, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column) throws -> T {
    if let v { return v }
    throw failed("(\(text) → nil) != nil", comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true)
}
/// What was thrown, if it is what was wanted; otherwise why it isn't.
private func judge<E: Error>(_ type: E.Type, _ error: (any Error)?) -> (E?, String?) {
    guard let error else { return (nil, E.self == Never.self ? nil : "an error was expected but none was thrown") }
    if E.self == Never.self { return (nil, "no error was expected but \"\(error)\" of type \(Swift.type(of: error)) was thrown") }
    if let one = error as? E { return (one, nil) }
    return (nil, "expected error of type \(E.self), but \"\(error)\" of type \(Swift.type(of: error)) was thrown instead")
}
private func judge<E: Error & Equatable>(_ wanted: E, _ error: (any Error)?) -> (E?, String?) {
    guard let error else { return (nil, "expected error \"\(wanted)\", but none was thrown") }
    if let one = error as? E, one == wanted { return (one, nil) }
    return (nil, "expected error \"\(wanted)\", but \"\(error)\" was thrown instead")
}
@discardableResult public func _macro_expect<E: Error, R>(throws type: E.Type, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R) -> E? {
    var thrown: (any Error)?
    do { _ = try f() } catch { thrown = error }
    let (one, wrong) = judge(type, thrown)
    if let wrong { _ = failed(wrong, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return one
}
@discardableResult nonisolated(nonsending) public func _macro_expect<E: Error, R>(throws type: E.Type, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R) async -> E? {
    var thrown: (any Error)?
    do { _ = try await f() } catch { thrown = error }
    let (one, wrong) = judge(type, thrown)
    if let wrong { _ = failed(wrong, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return one
}
@discardableResult public func _macro_expect<E: Error & Equatable, R>(throws wanted: E, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R) -> E? {
    var thrown: (any Error)?
    do { _ = try f() } catch { thrown = error }
    let (one, wrong) = judge(wanted, thrown)
    if let wrong { _ = failed(wrong, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return one
}
@discardableResult nonisolated(nonsending) public func _macro_expect<E: Error & Equatable, R>(throws wanted: E, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R) async -> E? {
    var thrown: (any Error)?
    do { _ = try await f() } catch { thrown = error }
    let (one, wrong) = judge(wanted, thrown)
    if let wrong { _ = failed(wrong, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return one
}
@discardableResult public func _macro_require<E: Error, R>(throws type: E.Type, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R) throws -> E {
    var thrown: (any Error)?
    do { _ = try f() } catch { thrown = error }
    let (one, wrong) = judge(type, thrown)
    if let one { return one }
    throw failed(wrong ?? "", comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true)
}
@discardableResult nonisolated(nonsending) public func _macro_require<E: Error, R>(throws type: E.Type, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R) async throws -> E {
    var thrown: (any Error)?
    do { _ = try await f() } catch { thrown = error }
    let (one, wrong) = judge(type, thrown)
    if let one { return one }
    throw failed(wrong ?? "", comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true)
}

// MARK: Confirmations and known issues

public struct Confirmation: Sendable {
    final class Count: @unchecked Sendable { var n = 0 }
    let count = Count()
    public func confirm(count n: Int = 1) { count.n += n }
    public func callAsFunction(count n: Int = 1) { confirm(count: n) }
}
nonisolated(nonsending) public func confirmation<R>(_ comment: Comment? = nil, expectedCount: Int = 1, sourceLocation l: SourceLocation = SourceLocation(), _ body: (Confirmation) async throws -> sending R) async rethrows -> R {
    try await confirmation(comment, expectedCount: expectedCount...expectedCount, sourceLocation: l, body)
}
nonisolated(nonsending) public func confirmation<R>(_ comment: Comment? = nil, expectedCount: some RangeExpression<Int> & Sendable, sourceLocation l: SourceLocation = SourceLocation(), _ body: (Confirmation) async throws -> sending R) async rethrows -> R {
    let c = Confirmation()
    defer { if !expectedCount.contains(c.count.n) { Issue.said(.confirmationMiscounted(actual: c.count.n, expected: expectedCount), "Confirmation was confirmed \(c.count.n) time\(c.count.n == 1 ? "" : "s"), but expected to be confirmed \((expectedCount as? ClosedRange<Int>).map { $0.lowerBound == $0.upperBound ? "\($0.lowerBound) time\($0.lowerBound == 1 ? "" : "s")" : "\($0) times" } ?? "\(expectedCount) times")", comment, l) } }
    return try await body(c)
}
public func withKnownIssue(_ comment: Comment? = nil, isIntermittent: Bool = false, sourceLocation l: SourceLocation = SourceLocation(), _ body: () throws -> Void, when: () -> Bool = { true }, matching: @escaping (Issue) -> Bool = { _ in true }) rethrows {
    guard when() else { return try body() }
    var some = false
    Running.known.append { if matching($0) { some = true; return true }; return false }
    defer { Running.known.removeLast(); if !some && !isIntermittent { Issue.said(.knownIssueNotRecorded, "Known issue was not recorded", comment, l) } }
    do { try body() } catch { Issue.record(error, sourceLocation: l) }
}
nonisolated(nonsending) public func withKnownIssue(_ comment: Comment? = nil, isIntermittent: Bool = false, isolation: (any Actor)? = nil, sourceLocation l: SourceLocation = SourceLocation(), _ body: () async throws -> Void, when: () async -> Bool = { true }, matching: @escaping (Issue) -> Bool = { _ in true }) async rethrows {
    guard await when() else { return try await body() }
    var some = false
    Running.known.append { if matching($0) { some = true; return true }; return false }
    defer { Running.known.removeLast(); if !some && !isIntermittent { Issue.said(.knownIssueNotRecorded, "Known issue was not recorded", comment, l) } }
    do { try await body() } catch { Issue.record(error, sourceLocation: l) }
}

// MARK: Attachments

public protocol Attachable {
    func withUnsafeBytes<R>(for a: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R
    func preferredName(for a: borrowing Attachment<Self>, basedOn name: String) -> String
}
extension Attachable { public func preferredName(for a: borrowing Attachment<Self>, basedOn name: String) -> String { name } }
public struct Attachment<T> {
    public let attachableValue: T
    public var preferredName: String
    public init(_ v: T, named n: String? = nil, sourceLocation: SourceLocation = SourceLocation()) { attachableValue = v; preferredName = n ?? "untitled" }
    public static func record(_ a: Attachment<T>, sourceLocation: SourceLocation = SourceLocation()) {}
    public static func record(_ v: T, named: String? = nil, sourceLocation: SourceLocation = SourceLocation()) {}
}
