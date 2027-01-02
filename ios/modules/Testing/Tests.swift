import Foundation
import XCTest

public struct Test: Sendable, Identifiable, Hashable {
    public struct ID: Sendable, Hashable, Codable, CustomStringConvertible {
        public var moduleName: String, nameComponents: [String], sourceLocation: SourceLocation?
        public var description: String { "\(moduleName).\(nameComponents.joined(separator: "/"))\(sourceLocation.map { "/\($0)" } ?? "")" }
        public var parent: ID? { sourceLocation != nil ? ID(moduleName: moduleName, nameComponents: nameComponents) : nameComponents.isEmpty ? nil : ID(moduleName: moduleName, nameComponents: nameComponents.dropLast()) }
    }
    public var name: String, displayName: String?, traits: [any Trait], sourceLocation: SourceLocation
    public let isSuite: Bool
    /// The type that it is, or that it is in, and the names of its parameters
    let path: [String], names: [String]
    public var id: ID { ID(moduleName: sourceLocation.moduleName, nameComponents: isSuite ? path : path + [name], sourceLocation: isSuite ? nil : sourceLocation) }
    public var isParameterized: Bool { !names.isEmpty }
    public var tags: Set<Tag> { Set(traits.compactMap { ($0 as? Tag.List)?.tags }.joined()) }
    public var comments: [Comment] { traits.flatMap { $0.comments } }
    public var associatedBugs: [Bug] { traits.compactMap { $0 as? Bug } }
    public var timeLimit: Duration? { traits.compactMap { ($0 as? TimeLimitTrait)?.timeLimit }.min() }
    public static func == (a: Test, b: Test) -> Bool { a.id == b.id }
    public func hash(into h: inout Hasher) { h.combine(id) }
    var shown: String { displayName.map { "\"\($0)\"" } ?? name }

    public struct Case: Sendable {
        struct Argument: @unchecked Sendable { let name: String, value: Any; var words: String { let v = String(describingForTest: value); return name == "_" ? v : "\(name) → \(v)" } }
        let arguments: [Argument]?, body: @Sendable () async throws -> Void
        public var isParameterized: Bool { arguments != nil }
        var words: String { (arguments ?? []).map(\.words).joined(separator: ", ") }
        public static var current: Case? { Around.now.testCase }
    }
    public static var current: Test? { Around.now.test }

    /// Ends the test that is on, or the one of its cases, which is no failure.
    public static func cancel(_ comment: Comment? = nil, sourceLocation: SourceLocation = #_sourceLocation) throws -> Never {
        let why = Skipped(why: comment, at: sourceLocation), on = Around.now
        withUnsafeCurrentTask { $0?.cancel() }
        if on.test == nil {
            if _isBeside { throw _skipBeside(comment?.rawValue, sourceLocation.filePath, sourceLocation.line) }
            Issue(kind: .apiMisused, comments: ["Attempted to cancel the current test or test case, but one is not associated with the current task.", comment].compactMap { $0 }, sourceLocation: sourceLocation).record()
        } else if on.test?.isParameterized == false { Running.on?.cancelled = why }
        throw why
    }
}
/// What is on, for whoever asks from within it
struct Around: Sendable {
    @TaskLocal static var now = Around()
    var test: Test?, testCase: Test.Case?, hears: [IssueHandlingTrait] = [], known: Known?, looks: _Looks?
    static func with<R>(_ change: (inout Around) -> Void, _ f: () throws -> R) rethrows -> R { var next = now; change(&next); return try $now.withValue(next, operation: f) }
    static func with<R>(_ change: (inout Around) -> Void, _ f: () async throws -> R) async rethrows -> R { var next = now; change(&next); return try await $now.withValue(next, operation: f) }
}

// MARK: As the compiler writes them down

public struct _TestSuite: Sendable {
    let path: [String], at: SourceLocation?, name: String?, traits: [any SuiteTrait]
    /// A type with tests in it that says nothing of itself
    public init(_ type: String) { (path, at, name, traits) = (type.components(separatedBy: "."), nil, nil, []) }
    public init(_ type: String, _ at: SourceLocation, _ notes: String, _ name: String? = nil, _ traits: any SuiteTrait...) { (path, self.at, self.name, self.traits) = (type.components(separatedBy: "."), at, name, traits + _notes(notes)) }
    public init(_ type: String, _ at: SourceLocation, _ notes: String, _ first: any SuiteTrait, _ others: any SuiteTrait...) { (path, self.at, name, traits) = (type.components(separatedBy: "."), at, nil, [first] + others + _notes(notes)) }
}
public struct _WrittenTest {
    public typealias Body = @Sendable () async throws -> Void
    let name: String, names: [String], at: SourceLocation, said: String?, traits: [any TestTrait]
    /// The cases, or nothing for a test without arguments, which are asked for when it is about to run.
    let body: Body?, cases: @Sendable () async throws -> [Test.Case]
    private init(_ n: String, _ p: [String], _ l: SourceLocation, _ notes: String, _ s: String?, _ t: [any TestTrait], _ b: Body? = nil, _ c: @escaping @Sendable () async throws -> [Test.Case]) {
        (name, names, at, traits, body, cases) = (n, p, l, t + _notes(notes), b, c)
        said = s ?? (n.hasPrefix("`") ? n.split(separator: "`").first.map(String.init) : nil)
    }
    public init(_ n: String, _ p: [String], _ l: SourceLocation, _ notes: String, _ s: String? = nil, _ t: any TestTrait..., body: @escaping Body) { self.init(n, p, l, notes, s, t, body) { [Test.Case(arguments: nil, body: body)] } }
    public init(_ n: String, _ p: [String], _ l: SourceLocation, _ notes: String, _ first: any TestTrait, _ t: any TestTrait..., body: @escaping Body) { self.init(n, p, l, notes, nil, [first] + t, body) { [Test.Case(arguments: nil, body: body)] } }
    public init<C: Sequence>(_ n: String, _ p: [String], _ l: SourceLocation, _ notes: String, _ s: String? = nil, _ t: any TestTrait..., arguments c: @autoclosure @escaping @Sendable () async throws -> C, body: @escaping @Sendable (C.Element) async throws -> Void) { self.init(n, p, l, notes, s, t) { Self.each(try await c(), p, body) } }
    public init<C: Sequence>(_ n: String, _ p: [String], _ l: SourceLocation, _ notes: String, _ first: any TestTrait, _ t: any TestTrait..., arguments c: @autoclosure @escaping @Sendable () async throws -> C, body: @escaping @Sendable (C.Element) async throws -> Void) { self.init(n, p, l, notes, nil, [first] + t) { Self.each(try await c(), p, body) } }
    public init<A: Collection, B: Collection>(_ n: String, _ p: [String], _ l: SourceLocation, _ notes: String, _ s: String? = nil, _ t: any TestTrait..., arguments a: @autoclosure @escaping @Sendable () async throws -> A, _ b: @autoclosure @escaping @Sendable () async throws -> B, body: @escaping @Sendable (A.Element, B.Element) async throws -> Void) { self.init(n, p, l, notes, s, t) { Self.both(try await a(), try await b(), p, body) } }
    public init<A: Collection, B: Collection>(_ n: String, _ p: [String], _ l: SourceLocation, _ notes: String, _ first: any TestTrait, _ t: any TestTrait..., arguments a: @autoclosure @escaping @Sendable () async throws -> A, _ b: @autoclosure @escaping @Sendable () async throws -> B, body: @escaping @Sendable (A.Element, B.Element) async throws -> Void) { self.init(n, p, l, notes, nil, [first] + t) { Self.both(try await a(), try await b(), p, body) } }
    /// An element that is several values is one for each parameter.
    private static func each<C: Sequence>(_ c: C, _ names: [String], _ body: @escaping @Sendable (C.Element) async throws -> Void) -> [Test.Case] {
        c.map { one in
            nonisolated(unsafe) let one = one
            let m = names.count > 1 ? Mirror(reflecting: one) : nil, all = m?.displayStyle == .tuple ? m!.children.map(\.value) : [one]
            return Test.Case(arguments: zip(names, all).map { .init(name: $0, value: $1) }) { try await body(one) }
        }
    }
    private static func both<A: Collection, B: Collection>(_ a: A, _ b: B, _ names: [String], _ body: @escaping @Sendable (A.Element, B.Element) async throws -> Void) -> [Test.Case] {
        a.flatMap { x in b.map { y in nonisolated(unsafe) let both = (x, y); return Test.Case(arguments: zip(names, [x, y] as [Any]).map { .init(name: $0, value: $1) }) { try await body(both.0, both.1) } } }
    }
}
/// Adds a test to those of its suite. Those that are wanted are run together, once it is known which they are.
@MainActor public func _add(_ all: inout [_TestGroup], _ id: String, _ group: String, _ suites: [_TestSuite], _ t: _WrittenTest) {
    if all.last?.name != group { all.append(_TestGroup(group)) }
    _TestGroup.together = Running.all
    all[all.count - 1].tests.append((id, { Running.wanted.append((id, suites, t)) }))
}
