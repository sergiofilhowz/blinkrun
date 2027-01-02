import Foundation
import XCTest

// Swift Testing, as Swift 6.4 has it. The compiler writes each `@Test` and `@Suite` down as a `_WrittenTest` and a `_TestSuite`, and
// calls `_macro_expect` for `#expect`. How they are run is in Running.swift, what is said of them in Tests.swift and Traits.swift.

public struct Comment: RawRepresentable, Hashable, Sendable, Codable, ExpressibleByStringInterpolation, CustomStringConvertible, TestTrait, SuiteTrait {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(stringLiteral s: String) { rawValue = s }
    public init(stringInterpolation s: StringInterpolation) { rawValue = s.text }
    public var description: String { rawValue }
    public var comments: [Comment] { [self] }
    /// Values are described as the rest of a test's words describe them, and text stays as it is.
    public struct StringInterpolation: StringInterpolationProtocol, Sendable {
        var text = ""
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ s: String) { text += s }
        public mutating func appendInterpolation(_ v: (some Any)?) { text += String(describingForTest: v) }
        public mutating func appendInterpolation(_ v: (some StringProtocol)?) { text += v.map { String($0) } ?? "nil" }
    }
}
/// `#_sourceLocation` is one that is made of nothing.
public struct SourceLocation: Hashable, Comparable, Sendable, Codable, CustomStringConvertible, CustomDebugStringConvertible {
    public var fileID: String, filePath: String, line: Int, column: Int
    public init(fileID: String = #fileID, filePath: String = #filePath, line: Int = #line, column: Int = #column) {
        precondition(!fileID.isEmpty, "SourceLocation.fileID must not be empty (was \(fileID))")
        precondition(fileID.contains("/"), "SourceLocation.fileID must be a well-formed file ID (was \(fileID))")
        precondition(line > 0, "SourceLocation.line must be greater than 0 (was \(line))")
        precondition(column > 0, "SourceLocation.column must be greater than 0 (was \(column))")
        (self.fileID, self.filePath, self.line, self.column) = (fileID, filePath, line, column)
    }
    public var fileName: String { String(fileID.split(separator: "/").last ?? "") }
    public var moduleName: String { String(fileID.split(separator: "/").first ?? "") }
    public var description: String { "\(fileName):\(line):\(column)" }
    public var debugDescription: String { "\(fileID):\(line):\(column)" }
    public static func == (a: SourceLocation, b: SourceLocation) -> Bool { (a.line, a.column, a.fileID) == (b.line, b.column, b.fileID) }
    public func hash(into h: inout Hasher) { h.combine(fileID); h.combine(line); h.combine(column) }
    public static func < (a: SourceLocation, b: SourceLocation) -> Bool { (a.fileID, a.line, a.column) < (b.fileID, b.line, b.column) }
}

// MARK: How values are described

public protocol CustomTestStringConvertible { var testDescription: String { get } }
public protocol CustomTestArgumentEncodable: Sendable { func encodeTestArgument(to encoder: some Encoder) throws }
public protocol CustomTestReflectable { var customTestMirror: Mirror { get } }
extension Mirror {
    public init(reflectingForTest v: some CustomTestReflectable) { self = v.customTestMirror }
    public init(reflectingForTest v: Any) { self = (v as? any CustomTestReflectable)?.customTestMirror ?? Mirror(reflecting: v) }
}
extension String {
    public init(describingForTest v: some Any) {
        if let v = v as? any CustomTestStringConvertible { self = v.testDescription; return }
        let said = String(describing: v)
        // A case of an enumeration, where it doesn't describe itself and isn't C's
        let plain = !(v is any CustomStringConvertible) && !(v is any CustomDebugStringConvertible) && !(v is any Any.Type)
        self = plain && Mirror(reflecting: v).displayStyle == .enum && !String(reflecting: type(of: v)).hasPrefix("__C.") ? ".\(said)" : said
    }
}
extension Optional: CustomTestStringConvertible { public var testDescription: String { map { String(describingForTest: $0) } ?? "nil" } }
extension CustomTestStringConvertible where Self: StringProtocol { public var testDescription: String { "\"\(self)\"" } }
extension String: CustomTestStringConvertible {}
extension Substring: CustomTestStringConvertible {}
extension ClosedRange: CustomTestStringConvertible { public var testDescription: String { "\(String(describingForTest: lowerBound)) ... \(String(describingForTest: upperBound))" } }
extension Range: CustomTestStringConvertible { public var testDescription: String { "\(String(describingForTest: lowerBound)) ..< \(String(describingForTest: upperBound))" } }
extension PartialRangeFrom: CustomTestStringConvertible { public var testDescription: String { "\(String(describingForTest: lowerBound))..." } }
extension PartialRangeThrough: CustomTestStringConvertible { public var testDescription: String { "...\(String(describingForTest: upperBound))" } }
extension PartialRangeUpTo: CustomTestStringConvertible { public var testDescription: String { "..<\(String(describingForTest: upperBound))" } }

/// A value as it was when an expectation failed, with what it is made of
struct Shown: Sendable {
    var text: String, label: String?, inside: [Shown] = []
    init(known: String) { text = known }
    init(_ v: some Any, label: String? = nil) { var seen: Set<ObjectIdentifier> = []; self.init(v, label, &seen, 0) }
    private init(_ v: some Any, _ label: String?, _ seen: inout Set<ObjectIdentifier>, _ depth: Int) {
        (text, self.label) = (String(describingForTest: v), label)
        guard depth < 10, !Self.isOurs(v) else { return }
        let m = Mirror(reflectingForTest: v)
        var me: ObjectIdentifier?
        if m.displayStyle == .class {
            me = ObjectIdentifier(v as AnyObject)
            guard seen.insert(me!).inserted else { return }
        }
        // Only what has a name is told, which the elements of a collection don't.
        let all = [.collection, .set, .dictionary].contains(m.displayStyle) ? [] : Array(m.children)
        inside = all.map { Shown($0.value, $0.label, &seen, depth + 1) }
        if let me { seen.remove(me) }
    }
    /// What the system's types are made of here is nothing that Apple's are made of.
    private static func isOurs(_ v: Any) -> Bool {
        if v is any CustomReflectable || v is any CustomTestReflectable { return false }
        let name = String(reflecting: type(of: v)), module = name.prefix { $0 != "." }
        return module != name && ["Foundation", "UIKit", "SwiftUI", "Combine", "CoreImage", "QuartzCore", "AVFoundation", "Dispatch", "os"].contains(String(module)) && !["CGRect", "CGPoint", "CGSize"].contains { name.hasSuffix(".\($0)") }
    }
}
/// What was expected, as it is written, and what came of it and of its parts
struct Expression: Sendable {
    var source: String, value: Shown?, parts: [Expression] = []
    var words: String {
        guard let value else { return "\(source) → <not evaluated>" }
        return value.text == "(Function)" || value.text == source ? source : "\(source) → \(value.text)"
    }
    /// The lines that say more than what is written does, the parts of something further in
    func lines(_ depth: Int = 0) -> [(Int, String)] {
        let of = parts.isEmpty ? (value?.inside ?? []).compactMap { v in v.label.map { Expression(source: $0, value: v) } } : parts
        return (words == source ? [] : [(depth, words)]) + of.flatMap { $0.lines(depth + 1) }
    }
}

// MARK: What goes wrong

public struct ExpectationFailedError: Error { public var expectation: Expectation }
public struct Expectation: Sendable {
    public var isPassing: Bool, isRequired: Bool, sourceLocation: SourceLocation
    var expression: Expression, mismatch: String?
}
public struct Issue: Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    public enum Kind: Sendable, CustomStringConvertible {
        case unconditional
        indirect case expectationFailed(_ expectation: Expectation)
        indirect case confirmationMiscounted(actual: Int, expected: any RangeExpression & Sendable)
        indirect case errorCaught(_ error: any Error)
        indirect case timeLimitExceeded(timeLimitComponents: (seconds: Int64, attoseconds: Int64))
        case knownIssueNotRecorded
        case valueAttachmentFailed(_ error: any Error)
        case apiMisused
        case system
        public var description: String {
            switch self {
            case .unconditional: "Issue recorded"
            case .expectationFailed(let e): "Expectation failed: \(e.mismatch ?? e.expression.source)"
            case .confirmationMiscounted(let n, let wanted): "Confirmation was confirmed \(counting(n, "time")), but expected to be confirmed \((wanted as? ClosedRange<Int>).flatMap { $0.count == 1 ? counting($0.lowerBound, "time") : nil } ?? "\(String(describingForTest: wanted)) time(s)")"
            case .errorCaught(let e): "Caught error: \(String(describingForTest: e))"
            case .timeLimitExceeded(let d): "Time limit was exceeded: \(seconds(Double(d.seconds) + Double(d.attoseconds) / 1e18))"
            case .knownIssueNotRecorded: "Known issue was not recorded"
            case .valueAttachmentFailed(let e): "Caught error while saving attachment: \(String(describingForTest: e))"
            case .apiMisused: "An API was misused"
            case .system: "A system failure occurred"
            }
        }
    }
    public enum Severity: Int, Sendable, Comparable, Codable, CustomStringConvertible {
        case warning, error
        public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
        public var description: String { self == .warning ? "warning" : "error" }
    }
    public var kind: Kind, severity = Severity.error, comments: [Comment], sourceLocation: SourceLocation?
    /// Why it was known, where it was
    var known: Known.Why?
    /// The attachment that it is about
    var attached: String?
    public var isFailure: Bool { known == nil && severity >= .error }
    public var error: (any Error)? { if case .errorCaught(let e) = kind { e } else { nil } }
    private var said: String { comments.isEmpty ? "" : ": " + comments.map(\.rawValue).joined(separator: "\n") }
    public var description: String { "\(kind) (\(severity))\(said)" }
    public var debugDescription: String { "\(kind)\(sourceLocation.map { " at \($0)" } ?? "") (\(severity))\(said)" }

    @discardableResult public static func record(_ comment: Comment? = nil, severity: Severity = .error, sourceLocation l: SourceLocation = #_sourceLocation) -> Issue { Issue(kind: .unconditional, severity: severity, comments: [comment].compactMap { $0 }, sourceLocation: l).record() }
    @discardableResult public static func record(_ error: any Error, _ comment: Comment? = nil, severity: Severity = .error, sourceLocation l: SourceLocation = #_sourceLocation) -> Issue { Issue(kind: .errorCaught(error), severity: severity, comments: [comment].compactMap { $0 }, sourceLocation: l).record() }
    /// It happened: who asked to hear of it does, and the test that is on has one more.
    @discardableResult func record() -> Issue {
        var me = self
        if let e = error as? ExpectationFailedError {
            me.kind = .apiMisused
            me.comments.append(Comment(rawValue: "Recorded an error of type ExpectationFailedError representing an expectation that failed and was already recorded: \(e.expectation)"))
        }
        let on = Around.now
        if me.known == nil { me.known = on.known?.takes(me) }
        Running.hear(me, on)
        return me
    }
}
func counting(_ n: Int, _ what: String) -> String { "\(n) \(what)\(n == 1 ? "" : "s")" }
func seconds(_ d: Double) -> String { String(format: "%.3f seconds", d > 0 && d < 0.001 ? 0.001 : (d * 1000).rounded(.down) / 1000) }

// MARK: #expect and #require

/// What the compiler tells of a condition that doesn't hold, before the expectation does: how it is written, with what is negated around it first, and the values of its parts.
nonisolated(unsafe) private var told: (sources: [String], parts: [Expression]) = ([], [])
public func _expectedTold(_ sources: String) { told = (sources.components(separatedBy: "\u{1}"), []) }
public func _expectedPart<T>(_ source: String, _ v: T) { told.parts.append(Expression(source: source, value: v is _OptionalNilComparisonType ? Shown(nil as Any? as Any) : Shown(v))) }
public func _expectedType<T>(_ source: String, _ v: T) { told.parts.append(Expression(source: source, value: Shown(type(of: v as Any)))) }
/// A part without a value: nobody asked for it, or it is a function, and then `(Function)` follows.
public func _expectedGap(_ source: String) { let s = source.components(separatedBy: "\u{1}"); told.parts.append(Expression(source: s[0], value: s.count > 1 ? Shown(known: s[1]) : nil)) }

@discardableResult func failed(_ source: String, _ value: Any?, mismatch: String? = nil, _ notes: String, _ comment: Comment?, _ l: SourceLocation, required: Bool = false) -> ExpectationFailedError {
    // What was told, or what is written, and then the parts that nobody looked at
    let written = source.components(separatedBy: "\u{1}"), sources = told.sources.isEmpty ? [written[0]] : told.sources
    var e = Expression(source: sources.last!, value: value.map { Shown(sources.count % 2 == 0 ? true : $0) }, parts: told.sources.isEmpty ? written.dropFirst().map { Expression(source: $0, value: nil) } : told.parts)
    for (i, s) in sources.dropLast().enumerated().reversed() { e = Expression(source: s, value: Shown(i % 2 == 1), parts: [e]) }
    told = ([], [])
    let x = Expectation(isPassing: false, isRequired: required, sourceLocation: l, expression: e, mismatch: mismatch)
    Issue(kind: .expectationFailed(x), comments: _notes(notes) + [comment].compactMap { $0 }, sourceLocation: l).record()
    return ExpectationFailedError(expectation: x)
}
/// The comments that were written before something
func _notes(_ s: String) -> [Comment] { s.isEmpty ? [] : s.components(separatedBy: "\u{1}").map { Comment(rawValue: $0) } }

public func _macro_expect(_ c: Bool, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column) {
    looked()
    if !c { failed(text, false, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
}
public func _macro_require(_ c: Bool, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column) throws {
    looked()
    if !c { throw failed(text, false, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true) }
}
public func _macro_require<T>(_ v: T?, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column) throws -> T {
    looked()
    if let v { return v }
    throw failed(text, v as Any, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true)
}

/// A condition was looked at.
private func looked() { if _Looks.areCounted { (Around.now.looks ?? _Looks.here).add() } }
private func words(_ e: any Error) -> String { let s = "\"\(String(describingForTest: e))\"", t = "\(type(of: e))"; return s.contains(t) ? s : "\(s) of type \(t)" }
private func none<R>(_ r: R) -> String { "an error was expected but none was thrown" + (R.self == Void.self ? "" : " and \"\(r)\" was returned") }
/// Why what came of it isn't what was wanted, where it isn't
private func judge<E: Error, R>(_ type: E.Type, _ r: Result<R, any Error>) -> String? {
    looked()
    return switch r {
    case .success(let v): E.self == Never.self ? nil : none(v)
    case .failure(let e): E.self == Never.self ? "an error was thrown when none was expected: \(words(e))" : e is E ? nil : "expected error of type \(E.self), but \(words(e)) was thrown instead"
    }
}
private func judge<E: Error & Equatable, R>(_ wanted: E, _ r: Result<R, any Error>) -> String? {
    looked()
    return switch r {
    case .success(let v): none(v)
    case .failure(let e): e as? E == wanted ? nil : "expected error \(words(wanted)), but \(words(e)) was thrown instead"
    }
}
private func judge<R>(_ f: (any Error) throws -> Bool, _ r: Result<R, any Error>) -> String? {
    looked()
    switch r {
    case .success(let v): return none(v)
    case .failure(let e): do { return try f(e) ? nil : "unexpected error \(words(e)) was thrown" } catch { Issue(kind: .errorCaught(error), comments: []).record(); return "a second error \(words(error)) was thrown when checking error \(words(e))" }
    }
}
private func caught<R>(_ r: Result<R, any Error>) -> (any Error)? { if case .failure(let e) = r { e } else { nil } }
private func result<R>(_ f: () throws -> R) -> Result<R, any Error> { do { return .success(try f()) } catch { return .failure(error) } }
nonisolated(nonsending) private func result<R>(_ f: () async throws -> R) async -> Result<R, any Error> { do { return .success(try await f()) } catch { return .failure(error) } }

@discardableResult public func _macro_expect<E: Error, R>(throws type: E.Type, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R) -> E? {
    let r = result(f)
    if let wrong = judge(type, r) { failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return caught(r) as? E
}
@discardableResult nonisolated(nonsending) public func _macro_expect<E: Error, R>(throws type: E.Type, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R) async -> E? {
    let r = await result(f)
    if let wrong = judge(type, r) { failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return caught(r) as? E
}
@discardableResult public func _macro_expect<E: Error & Equatable, R>(throws wanted: E, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R) -> E? {
    let r = result(f)
    if let wrong = judge(wanted, r) { failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return caught(r) as? E
}
@discardableResult nonisolated(nonsending) public func _macro_expect<E: Error & Equatable, R>(throws wanted: E, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R) async -> E? {
    let r = await result(f)
    if let wrong = judge(wanted, r) { failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return caught(r) as? E
}
@discardableResult public func _macro_expect<R>(_ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R, throws matches: (any Error) throws -> Bool) -> (any Error)? {
    let r = result(f)
    if let wrong = judge(matches, r) { failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return caught(r)
}
@discardableResult nonisolated(nonsending) public func _macro_expect<R>(_ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R, throws matches: (any Error) throws -> Bool) async -> (any Error)? {
    let r = await result(f)
    if let wrong = judge(matches, r) { failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column)) }
    return caught(r)
}
@discardableResult public func _macro_require<E: Error, R>(throws type: E.Type, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R) throws -> E {
    let r = result(f)
    if let wrong = judge(type, r) { throw failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true) }
    return caught(r) as! E
}
@discardableResult nonisolated(nonsending) public func _macro_require<E: Error, R>(throws type: E.Type, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R) async throws -> E {
    let r = await result(f)
    if let wrong = judge(type, r) { throw failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true) }
    return caught(r) as! E
}
@discardableResult public func _macro_require<E: Error & Equatable, R>(throws wanted: E, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R) throws -> E {
    let r = result(f)
    if let wrong = judge(wanted, r) { throw failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true) }
    return caught(r) as! E
}
@discardableResult nonisolated(nonsending) public func _macro_require<E: Error & Equatable, R>(throws wanted: E, _ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R) async throws -> E {
    let r = await result(f)
    if let wrong = judge(wanted, r) { throw failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true) }
    return caught(r) as! E
}
@discardableResult public func _macro_require<R>(_ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () throws -> R, throws matches: (any Error) throws -> Bool) throws -> any Error {
    let r = result(f)
    if let wrong = judge(matches, r) { throw failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true) }
    return caught(r)!
}
@discardableResult nonisolated(nonsending) public func _macro_require<R>(_ comment: @autoclosure () -> Comment? = nil, sourceLocation: SourceLocation? = nil, text: String = #_sourceText, notes: String = #_sourceNotes, file: String = #filePath, id: String = #fileID, line: Int = #line, column: Int = #column, performing f: () async throws -> R, throws matches: (any Error) throws -> Bool) async throws -> any Error {
    let r = await result(f)
    if let wrong = judge(matches, r) { throw failed(text, caught(r) ?? false, mismatch: wrong, notes, comment(), sourceLocation ?? SourceLocation(fileID: id, filePath: file, line: line, column: column), required: true) }
    return caught(r)!
}

// MARK: Confirmations and known issues

public struct Confirmation: Sendable {
    private final class Count: @unchecked Sendable { var n = 0 }
    private let count = Count()
    var times: Int { count.n }
    public func confirm(count n: Int = 1) { precondition(n > 0); count.n += n }
    public func callAsFunction(count n: Int = 1) { confirm(count: n) }
}
public func confirmation<R>(_ comment: Comment? = nil, expectedCount: Int = 1, isolation: isolated (any Actor)? = #isolation, sourceLocation l: SourceLocation = #_sourceLocation, _ body: (Confirmation) async throws -> sending R) async rethrows -> R {
    try await confirmation(comment, expectedCount: expectedCount...expectedCount, isolation: isolation, sourceLocation: l, body)
}
public func confirmation<R>(_ comment: Comment? = nil, expectedCount: some RangeExpression<Int> & Sequence<Int> & Sendable, isolation: isolated (any Actor)? = #isolation, sourceLocation l: SourceLocation = #_sourceLocation, _ body: (Confirmation) async throws -> sending R) async rethrows -> R {
    let c = Confirmation()
    looked()
    defer { if !expectedCount.contains(c.times) { Issue(kind: .confirmationMiscounted(actual: c.times, expected: expectedCount), comments: [comment].compactMap { $0 }, sourceLocation: l).record() } }
    return try await body(c)
}

public typealias KnownIssueMatcher = @Sendable (Issue) -> Bool
/// What is known to go wrong, within what is known around it
final class Known: @unchecked Sendable {
    struct Why: Sendable { let comment: Comment? }
    private let why: Why, matches: KnownIssueMatcher, outer = Around.now.known
    private var count = 0
    init(_ c: Comment?, _ m: @escaping KnownIssueMatcher) { (why, matches) = (Why(comment: c), m) }
    func takes(_ i: Issue) -> Why? {
        let found = matches(i) ? why : outer?.takes(i)
        if found != nil { count += 1 }
        return found
    }
    /// What was thrown, where it isn't known to be
    func takes(thrown e: any Error, _ l: SourceLocation) -> Bool {
        if e is ExpectationFailedError { return true }
        var i = Issue(kind: .errorCaught(e), comments: [], sourceLocation: l)
        guard let why = takes(i) else { return false }
        i.known = why
        i.record()
        return true
    }
    func over(_ intermittent: Bool, _ l: SourceLocation) { if count == 0 && !intermittent { Issue(kind: .knownIssueNotRecorded, comments: [why.comment].compactMap { $0 }, sourceLocation: l).record() } }
}
public func withKnownIssue(_ comment: Comment? = nil, isIntermittent: Bool = false, sourceLocation: SourceLocation = #_sourceLocation, _ body: () throws -> Void) {
    try? withKnownIssue(comment, isIntermittent: isIntermittent, sourceLocation: sourceLocation, body, matching: { _ in true })
}
public func withKnownIssue(_ comment: Comment? = nil, isIntermittent: Bool = false, sourceLocation l: SourceLocation = #_sourceLocation, _ body: () throws -> Void, when: () -> Bool = { true }, matching: @escaping KnownIssueMatcher = { _ in true }) rethrows {
    guard when() else { return try body() }
    let known = Known(comment, matching)
    defer { known.over(isIntermittent, l) }
    try Around.with({ $0.known = known }) { do { try body() } catch where known.takes(thrown: error, l) {} }
}
public func withKnownIssue(_ comment: Comment? = nil, isIntermittent: Bool = false, isolation: isolated (any Actor)? = #isolation, sourceLocation: SourceLocation = #_sourceLocation, _ body: () async throws -> Void) async {
    try? await withKnownIssue(comment, isIntermittent: isIntermittent, isolation: isolation, sourceLocation: sourceLocation, body, matching: { _ in true })
}
public func withKnownIssue(_ comment: Comment? = nil, isIntermittent: Bool = false, isolation: isolated (any Actor)? = #isolation, sourceLocation l: SourceLocation = #_sourceLocation, _ body: () async throws -> Void, when: () async -> Bool = { true }, matching: @escaping KnownIssueMatcher = { _ in true }) async rethrows {
    guard await when() else { return try await body() }
    let known = Known(comment, matching)
    defer { known.over(isIntermittent, l) }
    try await Around.with({ $0.known = known }) { do { try await body() } catch where known.takes(thrown: error, l) {} }
}
