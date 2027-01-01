import Foundation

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
extension SuiteTrait where Self: TestScoping { public func scopeProvider(for test: Test, testCase: Test.Case?) -> Self? { test.isSuite ? (isRecursive ? nil : self) : testCase == nil ? nil : self } }
extension SuiteTrait { public var isRecursive: Bool { false } }
extension Never: TestScoping { public func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {} }

public struct ConditionTrait: TestTrait, SuiteTrait {
    public var comments: [Comment], sourceLocation: SourceLocation
    let holds: @Sendable () async throws -> Bool
    public var isRecursive: Bool { true }
    public func evaluate() async throws -> Bool { try await holds() }
    public func prepare(for test: Test) async throws { if !(try await holds()) { throw Skipped(why: comments.first, at: sourceLocation) } }
}
/// A test that isn't run, or not to its end
struct Skipped: Error { let why: Comment?, at: SourceLocation? }
extension Skipped { init?(_ e: any Error) { if let e = e as? Skipped { self = e } else if e is CancellationError, Task.isCancelled { self.init(why: nil, at: nil) } else { return nil } } }
extension Trait where Self == ConditionTrait {
    public static func enabled(if c: @autoclosure @escaping @Sendable () throws -> Bool, _ comment: Comment? = nil, sourceLocation l: SourceLocation = #_sourceLocation) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l) { try c() } }
    public static func enabled(_ comment: Comment? = nil, sourceLocation l: SourceLocation = #_sourceLocation, _ c: @escaping @Sendable () async throws -> Bool) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l, holds: c) }
    public static func disabled(_ comment: Comment? = nil, sourceLocation l: SourceLocation = #_sourceLocation) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l) { false } }
    public static func disabled(if c: @autoclosure @escaping @Sendable () throws -> Bool, _ comment: Comment? = nil, sourceLocation l: SourceLocation = #_sourceLocation) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l) { !(try c()) } }
    public static func disabled(_ comment: Comment? = nil, sourceLocation l: SourceLocation = #_sourceLocation, _ c: @escaping @Sendable () async throws -> Bool) -> Self { Self(comments: comment.map { [$0] } ?? [], sourceLocation: l) { !(try await c()) } }
}
/// Tests are run one after the other in any case, as it may be with Apple's: there is nothing that it changes.
public struct ParallelizationTrait: TestTrait, SuiteTrait, TestScoping, CustomStringConvertible {
    public var isRecursive: Bool { true }
    public var description: String { ".serialized" }
    public func scopeProvider(for test: Test, testCase: Test.Case?) -> Self? { nil }
    public func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws { try await function() }
}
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
    public static func == (a: Bug, b: Bug) -> Bool { a.url == b.url && a.id == b.id }
    public func hash(into h: inout Hasher) { h.combine(url); h.combine(id) }
}
extension Trait where Self == Bug {
    public static func bug(_ url: String, _ title: Comment? = nil) -> Self { Self(url: url, title: title) }
    public static func bug(_ url: String? = nil, id: String, _ title: Comment? = nil) -> Self { Self(url: url, id: id, title: title) }
    public static func bug(_ url: String? = nil, id: some Numeric, _ title: Comment? = nil) -> Self { Self(url: url, id: "\(id)", title: title) }
}
/// Hears of each issue before anybody else does, and says what becomes of it.
public struct IssueHandlingTrait: TestTrait, SuiteTrait, TestScoping {
    let change: @Sendable (Issue) -> Issue?
    public func handleIssue(_ issue: Issue) -> Issue? { change(issue) }
    public var isRecursive: Bool { true }
    public func scopeProvider(for test: Test, testCase: Test.Case?) -> Self? { test.isSuite || testCase != nil ? self : nil }
    public func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws { try await Around.with({ $0.hears.append(self) }, function) }
}
extension Trait where Self == IssueHandlingTrait {
    public static func compactMapIssues(_ f: @escaping @Sendable (Issue) -> Issue?) -> Self { Self(change: f) }
    public static func filterIssues(_ f: @escaping @Sendable (Issue) -> Bool) -> Self { Self { f($0) ? $0 : nil } }
}
/// `@Tag static var slow: Self`: the variable is a tag by itself, called as it is.
@propertyWrapper public struct Tag: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    private let name: String
    public init(_ path: String = #_sourceText) { name = path.hasPrefix("Tag.") ? String(path.dropFirst(4)) : path }
    public var wrappedValue: Tag { self }
    private struct Key: CodingKey { let stringValue: String; var intValue: Int? { nil }; init(stringValue s: String) { stringValue = s }; init?(intValue: Int) { nil } }
    /// What it is as the key of a dictionary in what is coded
    public var codingKey: any CodingKey { Key(stringValue: description) }
    public init?<T: CodingKey>(codingKey k: T) { guard !k.stringValue.isEmpty else { return nil }; self.init(k.stringValue.hasPrefix(".") ? String(k.stringValue.dropFirst()) : k.stringValue) }
    public var description: String { ".\(name)" }
    public static func < (a: Tag, b: Tag) -> Bool { a.name < b.name }
    public init(from d: any Decoder) throws { let s = try String(from: d); name = s.hasPrefix(".") ? String(s.dropFirst()) : s }
    public func encode(to e: any Encoder) throws { try description.encode(to: e) }
    public struct List: TestTrait, SuiteTrait, Hashable, CustomStringConvertible { public var tags: [Tag]; public var isRecursive: Bool { true }; public var description: String { tags.map(\.description).joined(separator: ", ") } }
}
extension Trait where Self == Tag.List { public static func tags(_ all: Tag...) -> Self { Self(tags: all) } }
