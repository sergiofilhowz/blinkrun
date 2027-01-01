// Regular expressions put together of parts. Each part is a tree for `Regex`, and its type says what it captures: the text of the whole first, which a part loses where it goes into a longer one. What a literal says by names, `(Substring, x: Substring)`, isn't of that form: the overloads that nobody prefers take it as one thing, and what it captures is lost.

@resultBuilder public enum RegexComponentBuilder {
    public static func buildBlock() -> Regex<Substring> { Regex(_tree: .sequence([])) }
    public static func buildPartialBlock<R: RegexComponent>(first component: R) -> Regex<R.RegexOutput> { component.regex }
    public static func buildExpression<R: RegexComponent>(_ regex: R) -> R { regex }
    public static func buildLimitedAvailability(_ component: some RegexComponent) -> Regex<Substring> { Regex(_tree: component.regex._tree) }
    public static func buildPartialBlock<W0, W1, each C0, each C1, R0: RegexComponent, R1: RegexComponent>(accumulated: R0, next: R1) -> Regex<(Substring, repeat each C0, repeat each C1)> where R0.RegexOutput == (W0, repeat each C0), R1.RegexOutput == (W1, repeat each C1) { Regex(_tree: .sequence([accumulated.regex._tree, next.regex._tree])) }
    @_disfavoredOverload public static func buildPartialBlock<W0, each C0, R0: RegexComponent, R1: RegexComponent>(accumulated: R0, next: R1) -> Regex<(Substring, repeat each C0)> where R0.RegexOutput == (W0, repeat each C0) { Regex(_tree: .sequence([accumulated.regex._tree, next.regex._tree])) }
    @_disfavoredOverload public static func buildPartialBlock<W1, each C1, R0: RegexComponent, R1: RegexComponent>(accumulated: R0, next: R1) -> Regex<(Substring, repeat each C1)> where R1.RegexOutput == (W1, repeat each C1) { Regex(_tree: .sequence([accumulated.regex._tree, next.regex._tree])) }
    @_disfavoredOverload public static func buildPartialBlock<R0: RegexComponent, R1: RegexComponent>(accumulated: R0, next: R1) -> Regex<Substring> { Regex(_tree: .sequence([accumulated.regex._tree, next.regex._tree])) }
}
@resultBuilder public enum AlternationBuilder {
    public static func buildExpression<R: RegexComponent>(_ regex: R) -> R { regex }
    public static func buildPartialBlock<W, each C, R: RegexComponent>(first component: R) -> ChoiceOf<(Substring, repeat (each C)?)> where R.RegexOutput == (W, repeat each C) { ChoiceOf(Regex(_tree: .choice([component.regex._tree]))) }
    public static func buildPartialBlock<W0, W1, each C0, each C1, R0: RegexComponent, R1: RegexComponent>(accumulated: R0, next: R1) -> ChoiceOf<(Substring, repeat each C0, repeat (each C1)?)> where R0.RegexOutput == (W0, repeat each C0), R1.RegexOutput == (W1, repeat each C1) { ChoiceOf(Regex(_tree: either(accumulated, next))) }
    @_disfavoredOverload public static func buildPartialBlock<R: RegexComponent>(first component: R) -> ChoiceOf<R.RegexOutput> { ChoiceOf(Regex(_tree: .choice([component.regex._tree]))) }
    @_disfavoredOverload public static func buildPartialBlock<W0, each C0, R0: RegexComponent, R1: RegexComponent>(accumulated: R0, next: R1) -> ChoiceOf<(Substring, repeat each C0)> where R0.RegexOutput == (W0, repeat each C0) { ChoiceOf(Regex(_tree: either(accumulated, next))) }
    @_disfavoredOverload public static func buildPartialBlock<W1, each C1, R0: RegexComponent, R1: RegexComponent>(accumulated: R0, next: R1) -> ChoiceOf<(Substring, repeat (each C1)?)> where R1.RegexOutput == (W1, repeat each C1) { ChoiceOf(Regex(_tree: either(accumulated, next))) }
    @_disfavoredOverload public static func buildPartialBlock<R0: RegexComponent, R1: RegexComponent>(accumulated: R0, next: R1) -> ChoiceOf<Substring> { ChoiceOf(Regex(_tree: either(accumulated, next))) }
    private static func either(_ a: some RegexComponent, _ b: some RegexComponent) -> RegexTree {
        guard case let .choice(all) = a.regex._tree else { return .choice([a.regex._tree, b.regex._tree]) }
        return .choice(all + [b.regex._tree])
    }
}

extension Regex { public init<Content: RegexComponent>(@RegexComponentBuilder _ content: () -> Content) where Content.RegexOutput == Output { self = content().regex } }

// MARK: What is a component by itself

extension String: RegexComponent { public typealias RegexOutput = Substring; public var regex: Regex<Substring> { Regex(_tree: .text(self)) } }
extension Substring: RegexComponent { public typealias RegexOutput = Substring; public var regex: Regex<Substring> { Regex(_tree: .text(String(self))) } }
extension Character: RegexComponent { public typealias RegexOutput = Substring; public var regex: Regex<Substring> { Regex(_tree: .text(String(self))) } }
extension UnicodeScalar: RegexComponent { public typealias RegexOutput = Substring; public var regex: Regex<Substring> { Regex(_tree: .text(String(Character(self)))) } }

// MARK: Counts and choices

public struct One<Output>: RegexComponent {
    public let regex: Regex<Output>
    public init<Component: RegexComponent>(_ component: Component) where Component.RegexOutput == Output { regex = component.regex }
}
public struct OneOrMore<Output>: RegexComponent {
    public let regex: Regex<Output>
    public init<W, each C, Component: RegexComponent>(_ component: Component, _ behavior: RegexRepetitionBehavior? = nil) where Output == (Substring, repeat each C), Component.RegexOutput == (W, repeat each C) { regex = Regex(_tree: .times(component.regex._tree, 1, -1, behavior)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(_ component: Component, _ behavior: RegexRepetitionBehavior? = nil) where Output == Substring, Component.RegexOutput == W { regex = Regex(_tree: .times(component.regex._tree, 1, -1, behavior)) }
    public init<W, each C, Component: RegexComponent>(_ behavior: RegexRepetitionBehavior? = nil, @RegexComponentBuilder _ component: () -> Component) where Output == (Substring, repeat each C), Component.RegexOutput == (W, repeat each C) { regex = Regex(_tree: .times(component().regex._tree, 1, -1, behavior)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(_ behavior: RegexRepetitionBehavior? = nil, @RegexComponentBuilder _ component: () -> Component) where Output == Substring, Component.RegexOutput == W { regex = Regex(_tree: .times(component().regex._tree, 1, -1, behavior)) }
}
public struct ZeroOrMore<Output>: RegexComponent {
    public let regex: Regex<Output>
    public init<W, each C, Component: RegexComponent>(_ component: Component, _ behavior: RegexRepetitionBehavior? = nil) where Output == (Substring, repeat (each C)?), Component.RegexOutput == (W, repeat each C) { regex = Regex(_tree: .times(component.regex._tree, 0, -1, behavior)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(_ component: Component, _ behavior: RegexRepetitionBehavior? = nil) where Output == Substring, Component.RegexOutput == W { regex = Regex(_tree: .times(component.regex._tree, 0, -1, behavior)) }
    public init<W, each C, Component: RegexComponent>(_ behavior: RegexRepetitionBehavior? = nil, @RegexComponentBuilder _ component: () -> Component) where Output == (Substring, repeat (each C)?), Component.RegexOutput == (W, repeat each C) { regex = Regex(_tree: .times(component().regex._tree, 0, -1, behavior)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(_ behavior: RegexRepetitionBehavior? = nil, @RegexComponentBuilder _ component: () -> Component) where Output == Substring, Component.RegexOutput == W { regex = Regex(_tree: .times(component().regex._tree, 0, -1, behavior)) }
}
public struct Optionally<Output>: RegexComponent {
    public let regex: Regex<Output>
    public init<W, each C, Component: RegexComponent>(_ component: Component, _ behavior: RegexRepetitionBehavior? = nil) where Output == (Substring, repeat (each C)?), Component.RegexOutput == (W, repeat each C) { regex = Regex(_tree: .times(component.regex._tree, 0, 1, behavior)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(_ component: Component, _ behavior: RegexRepetitionBehavior? = nil) where Output == Substring, Component.RegexOutput == W { regex = Regex(_tree: .times(component.regex._tree, 0, 1, behavior)) }
    public init<W, each C, Component: RegexComponent>(_ behavior: RegexRepetitionBehavior? = nil, @RegexComponentBuilder _ component: () -> Component) where Output == (Substring, repeat (each C)?), Component.RegexOutput == (W, repeat each C) { regex = Regex(_tree: .times(component().regex._tree, 0, 1, behavior)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(_ behavior: RegexRepetitionBehavior? = nil, @RegexComponentBuilder _ component: () -> Component) where Output == Substring, Component.RegexOutput == W { regex = Regex(_tree: .times(component().regex._tree, 0, 1, behavior)) }
}
public struct Repeat<Output>: RegexComponent {
    public let regex: Regex<Output>
    public init<W, each C, Component: RegexComponent>(_ component: Component, count: Int) where Output == (Substring, repeat (each C)?), Component.RegexOutput == (W, repeat each C) { precondition(count >= 0, "Must specify a positive count"); regex = Regex(_tree: .times(component.regex._tree, count, count, nil)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(_ component: Component, count: Int) where Output == Substring, Component.RegexOutput == W { precondition(count >= 0, "Must specify a positive count"); regex = Regex(_tree: .times(component.regex._tree, count, count, nil)) }
    public init<W, each C, Component: RegexComponent>(count: Int, @RegexComponentBuilder _ component: () -> Component) where Output == (Substring, repeat (each C)?), Component.RegexOutput == (W, repeat each C) { precondition(count >= 0, "Must specify a positive count"); regex = Regex(_tree: .times(component().regex._tree, count, count, nil)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(count: Int, @RegexComponentBuilder _ component: () -> Component) where Output == Substring, Component.RegexOutput == W { precondition(count >= 0, "Must specify a positive count"); regex = Regex(_tree: .times(component().regex._tree, count, count, nil)) }
    public init<W, each C, Component: RegexComponent, R: RangeExpression>(_ component: Component, _ expression: R, _ behavior: RegexRepetitionBehavior? = nil) where Output == (Substring, repeat (each C)?), Component.RegexOutput == (W, repeat each C), R.Bound == Int { let (low, high) = ends(expression); regex = Regex(_tree: .times(component.regex._tree, low, high, behavior)) }
    @_disfavoredOverload public init<W, Component: RegexComponent, R: RangeExpression>(_ component: Component, _ expression: R, _ behavior: RegexRepetitionBehavior? = nil) where Output == Substring, Component.RegexOutput == W, R.Bound == Int { let (low, high) = ends(expression); regex = Regex(_tree: .times(component.regex._tree, low, high, behavior)) }
    public init<W, each C, Component: RegexComponent, R: RangeExpression>(_ expression: R, _ behavior: RegexRepetitionBehavior? = nil, @RegexComponentBuilder _ component: () -> Component) where Output == (Substring, repeat (each C)?), Component.RegexOutput == (W, repeat each C), R.Bound == Int { let (low, high) = ends(expression); regex = Regex(_tree: .times(component().regex._tree, low, high, behavior)) }
    @_disfavoredOverload public init<W, Component: RegexComponent, R: RangeExpression>(_ expression: R, _ behavior: RegexRepetitionBehavior? = nil, @RegexComponentBuilder _ component: () -> Component) where Output == Substring, Component.RegexOutput == W, R.Bound == Int { let (low, high) = ends(expression); regex = Regex(_tree: .times(component().regex._tree, low, high, behavior)) }
}
private func ends<R: RangeExpression>(_ r: R) -> (Int, Int) where R.Bound == Int {
    let all = r.relative(to: 0..<Int.max)
    return (all.lowerBound, all.upperBound == .max ? -1 : all.upperBound - 1)
}
public struct ChoiceOf<Output>: RegexComponent {
    public let regex: Regex<Output>
    init(_ regex: Regex<Output>) { self.regex = regex }
    public init(@AlternationBuilder _ create: () -> Self) { self = create() }
}
/// Once it has matched, nothing in it is tried another way.
public struct Local<Output>: RegexComponent {
    public let regex: Regex<Output>
    public init<W, each C, Component: RegexComponent>(_ component: Component) where Output == (Substring, repeat each C), Component.RegexOutput == (W, repeat each C) { regex = Regex(_tree: .alone(component.regex._tree)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(_ component: Component) where Output == Substring, Component.RegexOutput == W { regex = Regex(_tree: .alone(component.regex._tree)) }
    public init<W, each C, Component: RegexComponent>(@RegexComponentBuilder _ component: () -> Component) where Output == (Substring, repeat each C), Component.RegexOutput == (W, repeat each C) { regex = Regex(_tree: .alone(component().regex._tree)) }
    @_disfavoredOverload public init<W, Component: RegexComponent>(@RegexComponentBuilder _ component: () -> Component) where Output == Substring, Component.RegexOutput == W { regex = Regex(_tree: .alone(component().regex._tree)) }
}

// MARK: Places

public struct Lookahead<Output>: RegexComponent {
    public let regex: Regex<Output>
    public init<R: RegexComponent>(_ component: R) where R.RegexOutput == Output { regex = Regex(_tree: .look(component.regex._tree, ahead: true, not: false)) }
    public init<R: RegexComponent>(@RegexComponentBuilder _ component: () -> R) where R.RegexOutput == Output { regex = Regex(_tree: .look(component().regex._tree, ahead: true, not: false)) }
}
public struct NegativeLookahead<Output>: RegexComponent {
    public let regex: Regex<Output>
    public init<R: RegexComponent>(_ component: R) where R.RegexOutput == Output { regex = Regex(_tree: .look(component.regex._tree, ahead: true, not: true)) }
    public init<R: RegexComponent>(@RegexComponentBuilder _ component: () -> R) where R.RegexOutput == Output { regex = Regex(_tree: .look(component().regex._tree, ahead: true, not: true)) }
}
public struct Anchor: RegexComponent {
    private let yes: String, no: String
    private var inside = true
    private init(_ yes: String, _ no: String) { (self.yes, self.no) = (yes, no) }
    public typealias RegexOutput = Substring
    public var regex: Regex<Substring> { Regex(_tree: .pattern(inside ? yes : no)) }
    public var inverted: Anchor { var a = self; a.inside.toggle(); return a }
    private static func place(_ s: String) -> Anchor { Anchor(s, "(?!\(s))") }
    public static var startOfSubject: Anchor { place("\\A") }
    public static var endOfSubjectBeforeNewline: Anchor { place("\\Z") }
    public static var endOfSubject: Anchor { place("\\z") }
    public static var firstMatchingPositionInSubject: Anchor { place("\\G") }
    public static var textSegmentBoundary: Anchor { Anchor("\\y", "\\Y") }
    public static var startOfLine: Anchor { place("(?m:^)") }
    public static var endOfLine: Anchor { place("(?m:$)") }
    public static var wordBoundary: Anchor { Anchor("\\b", "\\B") }
}

// MARK: Captures

/// What a capture is known by, to ask a match for it or to match the same once more.
public struct Reference<Capture>: RegexComponent {
    final class Mark: Sendable {}
    let mark = Mark()
    public init(_ captureType: Capture.Type = Capture.self) {}
    public typealias RegexOutput = Capture
    public var regex: Regex<Capture> { Regex(_tree: .same(mark)) }
}
extension Regex.Match {
    public subscript<Capture>(_ reference: Reference<Capture>) -> Capture {
        guard let one = _value(of: reference.mark) else { fatalError("Reference did not capture any part of the regex") }
        return one as! Capture
    }
}
public struct Capture<Output>: RegexComponent {
    public let regex: Regex<Output>
    private init(_ r: RegexTree, _ reference: AnyObject? = nil, _ make: ((Any) throws -> Any?)? = nil) { regex = Regex(_tree: .capture(r, make, reference)) }
    public init<R: RegexComponent, W, each C>(_ component: R) where Output == (Substring, W, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component.regex._tree) }
    @_disfavoredOverload public init<R: RegexComponent, W>(_ component: R) where Output == (Substring, W), R.RegexOutput == W { self.init(component.regex._tree) }
    public init<R: RegexComponent, W, each C>(_ component: R, as reference: Reference<W>) where Output == (Substring, W, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component.regex._tree, reference.mark) }
    @_disfavoredOverload public init<R: RegexComponent, W>(_ component: R, as reference: Reference<W>) where Output == (Substring, W), R.RegexOutput == W { self.init(component.regex._tree, reference.mark) }
    public init<R: RegexComponent, W, each C, NewCapture>(_ component: R, transform: @escaping (W) throws -> NewCapture) where Output == (Substring, NewCapture, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component.regex._tree, nil) { try transform($0 as! W) } }
    @_disfavoredOverload public init<R: RegexComponent, W, NewCapture>(_ component: R, transform: @escaping (W) throws -> NewCapture) where Output == (Substring, NewCapture), R.RegexOutput == W { self.init(component.regex._tree, nil) { try transform($0 as! W) } }
    public init<R: RegexComponent, W, each C, NewCapture>(_ component: R, as reference: Reference<NewCapture>, transform: @escaping (W) throws -> NewCapture) where Output == (Substring, NewCapture, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component.regex._tree, reference.mark) { try transform($0 as! W) } }
    @_disfavoredOverload public init<R: RegexComponent, W, NewCapture>(_ component: R, as reference: Reference<NewCapture>, transform: @escaping (W) throws -> NewCapture) where Output == (Substring, NewCapture), R.RegexOutput == W { self.init(component.regex._tree, reference.mark) { try transform($0 as! W) } }
    public init<R: RegexComponent, W, each C>(@RegexComponentBuilder _ component: () -> R) where Output == (Substring, W, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component().regex._tree) }
    @_disfavoredOverload public init<R: RegexComponent, W>(@RegexComponentBuilder _ component: () -> R) where Output == (Substring, W), R.RegexOutput == W { self.init(component().regex._tree) }
    public init<R: RegexComponent, W, each C>(as reference: Reference<W>, @RegexComponentBuilder _ component: () -> R) where Output == (Substring, W, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component().regex._tree, reference.mark) }
    @_disfavoredOverload public init<R: RegexComponent, W>(as reference: Reference<W>, @RegexComponentBuilder _ component: () -> R) where Output == (Substring, W), R.RegexOutput == W { self.init(component().regex._tree, reference.mark) }
    public init<R: RegexComponent, W, each C, NewCapture>(@RegexComponentBuilder _ component: () -> R, transform: @escaping (W) throws -> NewCapture) where Output == (Substring, NewCapture, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component().regex._tree, nil) { try transform($0 as! W) } }
    @_disfavoredOverload public init<R: RegexComponent, W, NewCapture>(@RegexComponentBuilder _ component: () -> R, transform: @escaping (W) throws -> NewCapture) where Output == (Substring, NewCapture), R.RegexOutput == W { self.init(component().regex._tree, nil) { try transform($0 as! W) } }
    public init<R: RegexComponent, W, each C, NewCapture>(as reference: Reference<NewCapture>, @RegexComponentBuilder _ component: () -> R, transform: @escaping (W) throws -> NewCapture) where Output == (Substring, NewCapture, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component().regex._tree, reference.mark) { try transform($0 as! W) } }
    @_disfavoredOverload public init<R: RegexComponent, W, NewCapture>(as reference: Reference<NewCapture>, @RegexComponentBuilder _ component: () -> R, transform: @escaping (W) throws -> NewCapture) where Output == (Substring, NewCapture), R.RegexOutput == W { self.init(component().regex._tree, reference.mark) { try transform($0 as! W) } }
}
/// Where nothing comes of a capture, that way doesn't match.
public struct TryCapture<Output>: RegexComponent {
    public let regex: Regex<Output>
    private init(_ r: RegexTree, _ reference: AnyObject?, _ make: @escaping (Any) throws -> Any?) { regex = Regex(_tree: .capture(r, make, reference)) }
    public init<R: RegexComponent, W, each C, NewCapture>(_ component: R, transform: @escaping (W) throws -> NewCapture?) where Output == (Substring, NewCapture, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component.regex._tree, nil) { try transform($0 as! W) } }
    @_disfavoredOverload public init<R: RegexComponent, W, NewCapture>(_ component: R, transform: @escaping (W) throws -> NewCapture?) where Output == (Substring, NewCapture), R.RegexOutput == W { self.init(component.regex._tree, nil) { try transform($0 as! W) } }
    public init<R: RegexComponent, W, each C, NewCapture>(_ component: R, as reference: Reference<NewCapture>, transform: @escaping (W) throws -> NewCapture?) where Output == (Substring, NewCapture, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component.regex._tree, reference.mark) { try transform($0 as! W) } }
    @_disfavoredOverload public init<R: RegexComponent, W, NewCapture>(_ component: R, as reference: Reference<NewCapture>, transform: @escaping (W) throws -> NewCapture?) where Output == (Substring, NewCapture), R.RegexOutput == W { self.init(component.regex._tree, reference.mark) { try transform($0 as! W) } }
    public init<R: RegexComponent, W, each C, NewCapture>(@RegexComponentBuilder _ component: () -> R, transform: @escaping (W) throws -> NewCapture?) where Output == (Substring, NewCapture, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component().regex._tree, nil) { try transform($0 as! W) } }
    @_disfavoredOverload public init<R: RegexComponent, W, NewCapture>(@RegexComponentBuilder _ component: () -> R, transform: @escaping (W) throws -> NewCapture?) where Output == (Substring, NewCapture), R.RegexOutput == W { self.init(component().regex._tree, nil) { try transform($0 as! W) } }
    public init<R: RegexComponent, W, each C, NewCapture>(as reference: Reference<NewCapture>, @RegexComponentBuilder _ component: () -> R, transform: @escaping (W) throws -> NewCapture?) where Output == (Substring, NewCapture, repeat each C), R.RegexOutput == (W, repeat each C) { self.init(component().regex._tree, reference.mark) { try transform($0 as! W) } }
    @_disfavoredOverload public init<R: RegexComponent, W, NewCapture>(as reference: Reference<NewCapture>, @RegexComponentBuilder _ component: () -> R, transform: @escaping (W) throws -> NewCapture?) where Output == (Substring, NewCapture), R.RegexOutput == W { self.init(component().regex._tree, reference.mark) { try transform($0 as! W) } }
}

// MARK: Kinds of characters

/// One character of a kind, as it is written alone and among the members of a set.
public struct CharacterClass: RegexComponent, Sendable {
    private let alone: String, member: String
    private init(_ alone: String, _ member: String) { (self.alone, self.member) = (alone, member) }
    private init(set: String) { self.init(set, set) }
    public typealias RegexOutput = Substring
    public var regex: Regex<Substring> { Regex(_tree: .pattern(alone)) }

    public init(_ first: CharacterClass, _ rest: CharacterClass...) { self = rest.isEmpty ? first : CharacterClass(set: "[" + ([first] + rest).map { $0.member }.joined() + "]") }
    public var inverted: CharacterClass { CharacterClass(set: "[^\(member)]") }
    public func union(_ other: CharacterClass) -> CharacterClass { CharacterClass(set: "[\(member)\(other.member)]") }
    public func intersection(_ other: CharacterClass) -> CharacterClass { CharacterClass(set: "[\(member)&&\(other.member)]") }
    public func subtracting(_ other: CharacterClass) -> CharacterClass { CharacterClass(set: "[\(member)--\(other.member)]") }
    public func symmetricDifference(_ other: CharacterClass) -> CharacterClass { CharacterClass(set: "[\(member)~~\(other.member)]") }

    fileprivate static func any(_ alone: String, _ member: String) -> Self { Self(alone, member) }
    fileprivate static func set(_ s: String) -> Self { Self(set: s) }
}
@_disfavoredOverload public func ... (lhs: Character, rhs: Character) -> CharacterClass { .set("[\(RegexTree.quoted(String(lhs)))-\(RegexTree.quoted(String(rhs)))]") }
@_disfavoredOverload public func ... (lhs: UnicodeScalar, rhs: UnicodeScalar) -> CharacterClass { .set("[\\u{\(String(lhs.value, radix: 16))}-\\u{\(String(rhs.value, radix: 16))}]") }

extension RegexComponent where Self == CharacterClass {
    public static var any: CharacterClass { .any("(?s:.)", "\\p{Any}") }
    public static var anyGraphemeCluster: CharacterClass { .any("\\X", "\\p{Any}") }
    public static var anyNonNewline: CharacterClass { .any("(?-s:.)", "\\V") }
    public static var digit: CharacterClass { .set("\\d") }
    public static var hexDigit: CharacterClass { .set("[[:xdigit:]]") }
    public static var horizontalWhitespace: CharacterClass { .set("\\h") }
    public static var newlineSequence: CharacterClass { .any("\\R", "\\v") }
    public static var verticalWhitespace: CharacterClass { .set("\\v") }
    public static var whitespace: CharacterClass { .set("\\s") }
    public static var word: CharacterClass { .set("\\w") }
    public static func anyOf<S: Sequence>(_ members: S) -> CharacterClass where S.Element == Character { .set("[" + members.map { RegexTree.quoted(String($0)) }.joined() + "]") }
    @_disfavoredOverload public static func anyOf<S: Sequence>(_ members: S) -> CharacterClass where S.Element == UnicodeScalar { .set("[" + members.map { "\\u{\(String($0.value, radix: 16))}" }.joined() + "]") }
    public static func generalCategory(_ category: Unicode.GeneralCategory) -> CharacterClass { .set("\\p{\(short(category))}") }
}
private func short(_ c: Unicode.GeneralCategory) -> String {
    switch c {
    case .uppercaseLetter: return "Lu"
    case .lowercaseLetter: return "Ll"
    case .titlecaseLetter: return "Lt"
    case .modifierLetter: return "Lm"
    case .otherLetter: return "Lo"
    case .nonspacingMark: return "Mn"
    case .spacingMark: return "Mc"
    case .enclosingMark: return "Me"
    case .decimalNumber: return "Nd"
    case .letterNumber: return "Nl"
    case .otherNumber: return "No"
    case .connectorPunctuation: return "Pc"
    case .dashPunctuation: return "Pd"
    case .openPunctuation: return "Ps"
    case .closePunctuation: return "Pe"
    case .initialPunctuation: return "Pi"
    case .finalPunctuation: return "Pf"
    case .otherPunctuation: return "Po"
    case .mathSymbol: return "Sm"
    case .currencySymbol: return "Sc"
    case .modifierSymbol: return "Sk"
    case .otherSymbol: return "So"
    case .spaceSeparator: return "Zs"
    case .lineSeparator: return "Zl"
    case .paragraphSeparator: return "Zp"
    case .control: return "Cc"
    case .format: return "Cf"
    case .surrogate: return "Cs"
    case .privateUse: return "Co"
    default: return "Cn"
    }
}

// MARK: What texts have, with the expression written where it is used

extension BidirectionalCollection where SubSequence == Substring {
    public func firstMatch<Content: RegexComponent>(@RegexComponentBuilder of content: () -> Content) -> Regex<Content.RegexOutput>.Match? { firstMatch(of: content()) }
    public func wholeMatch<Content: RegexComponent>(@RegexComponentBuilder of content: () -> Content) -> Regex<Content.RegexOutput>.Match? { wholeMatch(of: content()) }
    public func prefixMatch<Content: RegexComponent>(@RegexComponentBuilder of content: () -> Content) -> Regex<Content.RegexOutput>.Match? { prefixMatch(of: content()) }
    public func matches<Content: RegexComponent>(@RegexComponentBuilder of content: () -> Content) -> [Regex<Content.RegexOutput>.Match] { matches(of: content()) }
    public func contains<Content: RegexComponent>(@RegexComponentBuilder _ content: () -> Content) -> Bool { contains(content()) }
    public func starts<Content: RegexComponent>(@RegexComponentBuilder with content: () -> Content) -> Bool { starts(with: content()) }
    public func firstRange<Content: RegexComponent>(@RegexComponentBuilder of content: () -> Content) -> Range<String.Index>? { firstRange(of: content()) }
    public func ranges<Content: RegexComponent>(@RegexComponentBuilder of content: () -> Content) -> [Range<String.Index>] { ranges(of: content()) }
    public func trimmingPrefix<Content: RegexComponent>(@RegexComponentBuilder _ content: () -> Content) -> Substring { trimmingPrefix(content()) }
    public func split<Content: RegexComponent>(maxSplits: Int = .max, omittingEmptySubsequences: Bool = true, @RegexComponentBuilder separator: () -> Content) -> [Substring] { split(separator: separator(), maxSplits: maxSplits, omittingEmptySubsequences: omittingEmptySubsequences) }
}
extension RangeReplaceableCollection where Self: BidirectionalCollection, SubSequence == Substring {
    public func replacing<Content: RegexComponent, C: Collection>(with new: C, maxReplacements: Int = .max, @RegexComponentBuilder content: () -> Content) -> Self where C.Element == Element { replacing(content(), with: new, maxReplacements: maxReplacements) }
    public func replacing<Content: RegexComponent, C: Collection>(with new: C, subrange: Range<Index>, maxReplacements: Int = .max, @RegexComponentBuilder content: () -> Content) -> Self where C.Element == Element { replacing(content(), with: new, subrange: subrange, maxReplacements: maxReplacements) }
    public func replacing<Content: RegexComponent, C: Collection>(maxReplacements: Int = .max, @RegexComponentBuilder content: () -> Content, with f: (Regex<Content.RegexOutput>.Match) throws -> C) rethrows -> Self where C.Element == Element { try replacing(content(), maxReplacements: maxReplacements, with: f) }
    public mutating func replace<Content: RegexComponent, C: Collection>(with new: C, maxReplacements: Int = .max, @RegexComponentBuilder content: () -> Content) where C.Element == Element { replace(content(), with: new, maxReplacements: maxReplacements) }
    public mutating func replace<Content: RegexComponent, C: Collection>(maxReplacements: Int = .max, @RegexComponentBuilder content: () -> Content, with f: (Regex<Content.RegexOutput>.Match) throws -> C) rethrows where C.Element == Element { try replace(content(), maxReplacements: maxReplacements, with: f) }
    public mutating func trimPrefix<Content: RegexComponent>(@RegexComponentBuilder _ content: () -> Content) { trimPrefix(content()) }
}
