// What is in a predicate, as values that an app may put together itself: `PredicateExpressions.build_Equal(lhs:rhs:)` and its
// like, which is what Apple's `#Predicate` becomes. Here that makes a closure; each of these answers by itself, and says the same
// (`_says`) for a store.

public protocol PredicateExpression<Output> {
    associatedtype Output
    func evaluate(_ b: PredicateBindings) throws -> Output
}
public protocol StandardPredicateExpression<Output>: PredicateExpression, Codable, Sendable { var _says: _Asked { get } }
extension StandardPredicateExpression {
    public init(from d: any Decoder) throws { unready("reading a predicate (Predicate as Decodable)") }
    public func encode(to e: any Encoder) throws { unready("writing a predicate (Predicate as Encodable)") as Void }
    public var description: String { "\(_says)" }
}

/// What the variables of a predicate stand for while it is answered
public struct PredicateBindings {
    private var all: [PredicateExpressions.VariableID: Any] = [:]
    public init() {}
    public init<each T>(_ v: repeat (PredicateExpressions.Variable<each T>, each T)) { repeat put(each v) }
    private mutating func put<T>(_ v: (PredicateExpressions.Variable<T>, T)) { all[v.0.key] = v.1 }
    public subscript<T>(_ v: PredicateExpressions.Variable<T>) -> T? { get { all[v.key] as? T } set { all[v.key] = newValue } }
    public func binding<T>(_ v: PredicateExpressions.Variable<T>, to x: T) -> PredicateBindings { var b = self; b[v] = x; return b }
}

extension _Asked {
    /// With its variables numbered from nothing: those that it is given first, then those of closures as they come.
    func numbered(_ given: [Int]) -> _Asked {
        var names = Dictionary(uniqueKeysWithValues: given.enumerated().map { ($1, $0) })
        func name(_ i: Int) -> Int { if let n = names[i] { return n }; names[i] = names.count; return names.count - 1 }
        func go(_ a: _Asked) -> _Asked {
            switch a {
            case .input(let i): return .input(name(i))
            case .path(let x, let n): return .path(go(x), n)
            case .value, .unsaid: return a
            case .call(let f, let all): return .call(f, all.map(go))
            case .chain(let x): return .chain(go(x))
            case .each(let f, let x, let i, let t): let x = go(x), i = name(i); return .each(f, x, i, go(t))
            case .bind(let x, let i, let p, let q): let x = go(x), i = name(i); return .bind(x, i, go(p), go(q))
            case .cast(let x, let t, let how): return .cast(go(x), t, how)
            }
        }
        return go(self)
    }
    /// With something else where a variable is
    func putting(_ i: Int, _ new: _Asked) -> _Asked {
        switch self {
        case .input(let k): k == i ? new : self
        case .path(let x, let n): .path(x.putting(i, new), n)
        case .value, .unsaid: self
        case .call(let f, let all): .call(f, all.map { $0.putting(i, new) })
        case .chain(let x): .chain(x.putting(i, new))
        case .each(let f, let x, let k, let t): .each(f, x.putting(i, new), k, t.putting(i, new))
        case .bind(let x, let k, let p, let q): .bind(x.putting(i, new), k, p.putting(i, new), q.putting(i, new))
        case .cast(let x, let t, let how): .cast(x.putting(i, new), t, how)
        }
    }
}

extension Predicate {
    public init(_ f: (repeat PredicateExpressions.Variable<each Input>) -> any StandardPredicateExpression<Bool>) {
        let variable = (repeat PredicateExpressions.Variable<each Input>()), whole = f(repeat each variable)
        var keys: [PredicateExpressions.VariableID] = []
        repeat keys.append((each variable).key)
        self.init(_says: whole._says.numbered(keys.map(\.number))) { given in
            var b = PredicateBindings()
            for (k, v) in zip(keys, given) { b.put(k, v) }
            return try whole.evaluate(b)
        }
        made = (whole, variable)
    }
}
extension Expression {
    public init(_ f: (repeat PredicateExpressions.Variable<each Input>) -> any StandardPredicateExpression<Output>) {
        let variable = (repeat PredicateExpressions.Variable<each Input>()), whole = f(repeat each variable)
        var keys: [PredicateExpressions.VariableID] = []
        repeat keys.append((each variable).key)
        self.init(_says: whole._says.numbered(keys.map(\.number))) { given in
            var b = PredicateBindings()
            for (k, v) in zip(keys, given) { b.put(k, v) }
            return try whole.evaluate(b)
        }
        made = (whole, variable)
    }
}
extension PredicateBindings { mutating func put(_ k: PredicateExpressions.VariableID, _ v: Any) { all[k] = v } }

@frozen public enum PredicateExpressions {
    public struct VariableID: Hashable, Codable, Sendable {
        nonisolated(unsafe) private static var last = 0
        private static let lock = NSLock()
        let number: Int
        init() { number = Self.lock.withLock { Self.last += 1; return Self.last } }
    }
    public struct Variable<Output>: StandardPredicateExpression, CustomStringConvertible {
        public let key = VariableID()
        public init() {}
        public func evaluate(_ b: PredicateBindings) throws -> Output { guard let v = b[self] else { throw PredicateError.undefinedVariable }; return v }
        public var _says: _Asked { .input(key.number) }
    }
    public struct Value<Output>: StandardPredicateExpression, CustomStringConvertible, @unchecked Sendable {
        public let value: Output
        public init(_ v: Output) { value = v }
        public func evaluate(_ b: PredicateBindings) throws -> Output { value }
        public var _says: _Asked { .value(value) }
    }
    public struct NilLiteral<Wrapped>: StandardPredicateExpression, CustomStringConvertible {
        public init() {}
        public func evaluate(_ b: PredicateBindings) throws -> Wrapped? { nil }
        public var _says: _Asked { .value(nil) }
    }
    public struct KeyPath<Root: StandardPredicateExpression, Output>: StandardPredicateExpression, CustomStringConvertible, @unchecked Sendable {
        public enum CommonKeyPathKind: Hashable, Sendable { case collectionCount, collectionIsEmpty, collectionFirst, bidirectionalCollectionLast }
        public let root: Root, keyPath: Swift.KeyPath<Root.Output, Output>
        public init(root: Root, keyPath: Swift.KeyPath<Root.Output, Output>) { (self.root, self.keyPath) = (root, keyPath) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try root.evaluate(b)[keyPath: keyPath] }
        private var names: [Substring] { keyPath._path.split(separator: ".") }
        public var kind: CommonKeyPathKind? { Root.Output.self is any Collection.Type ? ["count": .collectionCount, "isEmpty": .collectionIsEmpty, "first": .collectionFirst, "last": .bidirectionalCollectionLast][names.last ?? ""] : nil }
        public var _says: _Asked { names.reduce(root._says) { .path($0, String($1)) } }
    }
    public enum ComparisonOperator: String, Codable, Sendable {
        case lessThan, lessThanOrEqual, greaterThan, greaterThanOrEqual
        var sign: String { switch self { case .lessThan: "<"; case .lessThanOrEqual: "<="; case .greaterThan: ">"; case .greaterThanOrEqual: ">=" } }
    }
    public enum ArithmeticOperator: String, Codable, Sendable {
        case add, subtract, multiply
        var sign: String { switch self { case .add: "+"; case .subtract: "-"; case .multiply: "*" } }
    }
    public struct Equal<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Equatable, LHS.Output == RHS.Output {
        public typealias Output = Bool
        public let lhs: LHS, rhs: RHS
        public init(lhs: LHS, rhs: RHS) { (self.lhs, self.rhs) = (lhs, rhs) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try lhs.evaluate(b) == rhs.evaluate(b) }
        public var _says: _Asked { .call("==", [lhs._says, rhs._says]) }
    }
    public struct NotEqual<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Equatable, LHS.Output == RHS.Output {
        public typealias Output = Bool
        public let lhs: LHS, rhs: RHS
        public init(lhs: LHS, rhs: RHS) { (self.lhs, self.rhs) = (lhs, rhs) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try lhs.evaluate(b) != rhs.evaluate(b) }
        public var _says: _Asked { .call("!=", [lhs._says, rhs._says]) }
    }
    public struct Conjunction<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output == Bool, RHS.Output == Bool {
        public typealias Output = Bool
        public let lhs: LHS, rhs: RHS
        public init(lhs: LHS, rhs: RHS) { (self.lhs, self.rhs) = (lhs, rhs) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try lhs.evaluate(b) && rhs.evaluate(b) }
        public var _says: _Asked { .call("&&", [lhs._says, rhs._says]) }
    }
    public struct Disjunction<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output == Bool, RHS.Output == Bool {
        public typealias Output = Bool
        public let lhs: LHS, rhs: RHS
        public init(lhs: LHS, rhs: RHS) { (self.lhs, self.rhs) = (lhs, rhs) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try lhs.evaluate(b) || rhs.evaluate(b) }
        public var _says: _Asked { .call("||", [lhs._says, rhs._says]) }
    }
    public struct FloatDivision<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: FloatingPoint, LHS.Output == RHS.Output {
        public typealias Output = LHS.Output
        public let lhs: LHS, rhs: RHS
        public init(lhs: LHS, rhs: RHS) { (self.lhs, self.rhs) = (lhs, rhs) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try lhs.evaluate(b) / rhs.evaluate(b) }
        public var _says: _Asked { .call("/", [lhs._says, rhs._says]) }
    }
    public struct IntDivision<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: BinaryInteger, LHS.Output == RHS.Output {
        public typealias Output = LHS.Output
        public let lhs: LHS, rhs: RHS
        public init(lhs: LHS, rhs: RHS) { (self.lhs, self.rhs) = (lhs, rhs) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (x, y) = (try lhs.evaluate(b), try rhs.evaluate(b)); if y == 0 { throw PredicateError.invalidInput }; return x / y }
        public var _says: _Asked { .call("/", [lhs._says, rhs._says]) }
    }
    public struct IntRemainder<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: BinaryInteger, LHS.Output == RHS.Output {
        public typealias Output = LHS.Output
        public let lhs: LHS, rhs: RHS
        public init(lhs: LHS, rhs: RHS) { (self.lhs, self.rhs) = (lhs, rhs) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (x, y) = (try lhs.evaluate(b), try rhs.evaluate(b)); if y == 0 { throw PredicateError.invalidInput }; return x % y }
        public var _says: _Asked { .call("%", [lhs._says, rhs._says]) }
    }
    public struct NilCoalesce<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output == RHS.Output? {
        public typealias Output = RHS.Output
        public let lhs: LHS, rhs: RHS
        public init(lhs: LHS, rhs: RHS) { (self.lhs, self.rhs) = (lhs, rhs) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try lhs.evaluate(b) ?? rhs.evaluate(b) }
        public var _says: _Asked { .call("??", [lhs._says, rhs._says]) }
    }
    public struct Comparison<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Comparable, LHS.Output == RHS.Output {
        public typealias Output = Bool
        public let lhs: LHS, rhs: RHS, op: ComparisonOperator
        public init(lhs: LHS, rhs: RHS, op: ComparisonOperator) { (self.lhs, self.rhs, self.op) = (lhs, rhs, op) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (x, y) = (try lhs.evaluate(b), try rhs.evaluate(b)); switch op { case .lessThan: return x < y; case .lessThanOrEqual: return x <= y; case .greaterThan: return x > y; case .greaterThanOrEqual: return x >= y } }
        public var _says: _Asked { .call(op.sign, [lhs._says, rhs._says]) }
    }
    public struct Arithmetic<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Numeric, LHS.Output == RHS.Output {
        public typealias Output = LHS.Output
        public let lhs: LHS, rhs: RHS, op: ArithmeticOperator
        public init(lhs: LHS, rhs: RHS, op: ArithmeticOperator) { (self.lhs, self.rhs, self.op) = (lhs, rhs, op) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (x, y) = (try lhs.evaluate(b), try rhs.evaluate(b)); switch op { case .add: return x + y; case .subtract: return x - y; case .multiply: return x * y } }
        public var _says: _Asked { .call(op.sign, [lhs._says, rhs._says]) }
    }
    public struct Range<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Comparable, LHS.Output == RHS.Output {
        public typealias Output = Swift.Range<LHS.Output>
        public let lower: LHS, upper: RHS
        public init(lower: LHS, upper: RHS) { (self.lower, self.upper) = (lower, upper) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (x, y) = (try lower.evaluate(b), try upper.evaluate(b)); if x > y { throw PredicateError.invalidInput }; return x..<y }
        public var _says: _Asked { .call("..<", [lower._says, upper._says]) }
    }
    public struct ClosedRange<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Comparable, LHS.Output == RHS.Output {
        public typealias Output = Swift.ClosedRange<LHS.Output>
        public let lower: LHS, upper: RHS
        public init(lower: LHS, upper: RHS) { (self.lower, self.upper) = (lower, upper) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (x, y) = (try lower.evaluate(b), try upper.evaluate(b)); if x > y { throw PredicateError.invalidInput }; return x...y }
        public var _says: _Asked { .call("...", [lower._says, upper._says]) }
    }
    public struct Negation<Wrapped: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Wrapped.Output == Bool {
        public typealias Output = Bool
        public let wrapped: Wrapped
        public init(_ wrapped: Wrapped) { self.wrapped = wrapped }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try !wrapped.evaluate(b) }
        public var _says: _Asked { .call("!", [wrapped._says]) }
    }
    public struct UnaryMinus<Wrapped: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Wrapped.Output: SignedNumeric {
        public typealias Output = Wrapped.Output
        public let wrapped: Wrapped
        public init(_ wrapped: Wrapped) { self.wrapped = wrapped }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try -wrapped.evaluate(b) }
        public var _says: _Asked { .call("-", [wrapped._says]) }
    }
    public struct ForcedUnwrap<Inner: StandardPredicateExpression, Wrapped>: StandardPredicateExpression, CustomStringConvertible where Inner.Output == Wrapped? {
        public typealias Output = Wrapped
        public let inner: Inner
        public init(_ inner: Inner) { self.inner = inner }
        public func evaluate(_ b: PredicateBindings) throws -> Output { guard let v = try inner.evaluate(b) else { throw PredicateError.forceUnwrapFailure }; return v }
        public var _says: _Asked { .call("unwrap", [inner._says]) }
    }
    public struct Conditional<Test: StandardPredicateExpression, If: StandardPredicateExpression, Else: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Test.Output == Bool, If.Output == Else.Output {
        public typealias Output = If.Output
        public let test: Test, trueBranch: If, falseBranch: Else
        public init(test: Test, trueBranch: If, falseBranch: Else) { (self.test, self.trueBranch, self.falseBranch) = (test, trueBranch, falseBranch) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try test.evaluate(b) ? trueBranch.evaluate(b) : falseBranch.evaluate(b) }
        public var _says: _Asked { .call("?:", [test._says, trueBranch._says, falseBranch._says]) }
    }
    public struct StringCaseInsensitiveCompare<Root: StandardPredicateExpression, Other: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Root.Output: StringProtocol, Other.Output: StringProtocol {
        public typealias Output = ComparisonResult
        public let root: Root, other: Other
        public init(root: Root, other: Other) { (self.root, self.other) = (root, other) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try root.evaluate(b).caseInsensitiveCompare(other.evaluate(b)) }
        public var _says: _Asked { .call("caseInsensitiveCompare", [root._says, other._says]) }
    }
    public struct StringLocalizedCompare<Root: StandardPredicateExpression, Other: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Root.Output: StringProtocol, Other.Output: StringProtocol {
        public typealias Output = ComparisonResult
        public let root: Root, other: Other
        public init(root: Root, other: Other) { (self.root, self.other) = (root, other) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try root.evaluate(b).localizedCompare(other.evaluate(b)) }
        public var _says: _Asked { .call("localizedCompare", [root._says, other._says]) }
    }
    public struct StringLocalizedStandardContains<Root: StandardPredicateExpression, Other: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Root.Output: StringProtocol, Other.Output: StringProtocol {
        public typealias Output = Bool
        public let root: Root, other: Other
        public init(root: Root, other: Other) { (self.root, self.other) = (root, other) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try root.evaluate(b).localizedStandardContains(other.evaluate(b)) }
        public var _says: _Asked { .call("localizedStandardContains", [root._says, other._says]) }
    }
    public struct SequenceStartsWith<Base: StandardPredicateExpression, Prefix: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Base.Output: Sequence, Prefix.Output: Sequence, Base.Output.Element: Equatable, Base.Output.Element == Prefix.Output.Element {
        public typealias Output = Bool
        public let base: Base, prefix: Prefix
        public init(base: Base, prefix: Prefix) { (self.base, self.prefix) = (base, prefix) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try base.evaluate(b).starts(with: prefix.evaluate(b)) }
        public var _says: _Asked { .call("starts", [base._says, prefix._says]) }
    }
    public struct CollectionContainsCollection<Base: StandardPredicateExpression, Other: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Base.Output: Collection, Other.Output: Collection, Base.Output.Element: Equatable, Base.Output.Element == Other.Output.Element {
        public typealias Output = Bool
        public let base: Base, other: Other
        public init(base: Base, other: Other) { (self.base, self.other) = (base, other) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (all, some) = (Array(try base.evaluate(b)), Array(try other.evaluate(b))); return some.isEmpty || all.count >= some.count && (0...all.count - some.count).contains { all[$0..<$0 + some.count].elementsEqual(some) } }
        public var _says: _Asked { .call("contains", [base._says, other._says]) }
    }
    public struct SequenceContains<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Sequence, RHS.Output: Equatable, RHS.Output == LHS.Output.Element {
        public typealias Output = Bool
        public let sequence: LHS, element: RHS
        public init(sequence: LHS, element: RHS) { (self.sequence, self.element) = (sequence, element) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try sequence.evaluate(b).contains(element.evaluate(b)) }
        public var _says: _Asked { .call("contains", [sequence._says, element._says]) }
    }
    public struct RangeExpressionContains<RangeExpression: StandardPredicateExpression, Element: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where RangeExpression.Output: Swift.RangeExpression, Element.Output == RangeExpression.Output.Bound {
        public typealias Output = Bool
        public let range: RangeExpression, element: Element
        public init(range: RangeExpression, element: Element) { (self.range, self.element) = (range, element) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try range.evaluate(b).contains(element.evaluate(b)) }
        public var _says: _Asked { .call("contains", [range._says, element._says]) }
    }
    public struct CollectionIndexSubscript<Wrapped: StandardPredicateExpression, Index: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Wrapped.Output: Collection, Index.Output == Wrapped.Output.Index {
        public typealias Output = Wrapped.Output.Element
        public let wrapped: Wrapped, index: Index
        public init(wrapped: Wrapped, index: Index) { (self.wrapped, self.index) = (wrapped, index) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (all, i) = (try wrapped.evaluate(b), try index.evaluate(b)); guard i >= all.startIndex, i < all.endIndex else { throw PredicateError.invalidInput }; return all[i] }
        public var _says: _Asked { .call("[]", [wrapped._says, index._says]) }
    }
    public struct CollectionRangeSubscript<Wrapped: StandardPredicateExpression, Range: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Wrapped.Output: Collection, Range.Output == Swift.Range<Wrapped.Output.Index> {
        public typealias Output = Wrapped.Output.SubSequence
        public let wrapped: Wrapped, range: Range
        public init(wrapped: Wrapped, range: Range) { (self.wrapped, self.range) = (wrapped, range) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { let (all, r) = (try wrapped.evaluate(b), try range.evaluate(b)); guard r.lowerBound >= all.startIndex, r.upperBound <= all.endIndex else { throw PredicateError.invalidInput }; return all[r] }
        public var _says: _Asked { .call("[]", [wrapped._says, range._says]) }
    }
    public struct DictionaryKeySubscript<Wrapped: StandardPredicateExpression, Key: StandardPredicateExpression, Value>: StandardPredicateExpression, CustomStringConvertible where Wrapped.Output == [Key.Output: Value], Key.Output: Hashable {
        public typealias Output = Value?
        public let wrapped: Wrapped, key: Key
        public init(wrapped: Wrapped, key: Key) { (self.wrapped, self.key) = (wrapped, key) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try wrapped.evaluate(b)[key.evaluate(b)] }
        public var _says: _Asked { .call("[]", [wrapped._says, key._says]) }
    }
    public struct DictionaryKeyDefaultValueSubscript<Wrapped: StandardPredicateExpression, Key: StandardPredicateExpression, Default: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Wrapped.Output == [Key.Output: Default.Output], Key.Output: Hashable {
        public typealias Output = Default.Output
        public let wrapped: Wrapped, key: Key, `default`: Default
        public init(wrapped: Wrapped, key: Key, default: Default) { (self.wrapped, self.key, self.`default`) = (wrapped, key, `default`) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try wrapped.evaluate(b)[key.evaluate(b)] ?? `default`.evaluate(b) }
        public var _says: _Asked { .call("??", [.call("[]", [wrapped._says, key._says]), `default`._says]) }
    }
    public struct SequenceMinimum<Elements: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Elements.Output: Sequence, Elements.Output.Element: Comparable {
        public typealias Output = Elements.Output.Element?
        public let elements: Elements
        public init(elements: Elements) { self.elements = elements }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try elements.evaluate(b).min() }
        public var _says: _Asked { .call("min", [elements._says]) }
    }
    public struct SequenceMaximum<Elements: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Elements.Output: Sequence, Elements.Output.Element: Comparable {
        public typealias Output = Elements.Output.Element?
        public let elements: Elements
        public init(elements: Elements) { self.elements = elements }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try elements.evaluate(b).max() }
        public var _says: _Asked { .call("max", [elements._says]) }
    }
    public struct SequenceAllSatisfy<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Sequence, RHS.Output == Bool {
        public typealias Element = LHS.Output.Element
        public typealias Output = Bool
        public let sequence: LHS, test: RHS, variable: Variable<Element>
        public init(_ s: LHS, builder f: (Variable<Element>) -> RHS) { (sequence, variable) = (s, Variable()); test = f(variable) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { var b = b; return try sequence.evaluate(b).allSatisfy { b[variable] = $0; return try test.evaluate(b) } }
        public var _says: _Asked { .each("allSatisfy", sequence._says, variable.key.number, test._says) }
    }
    public struct SequenceContainsWhere<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Sequence, RHS.Output == Bool {
        public typealias Element = LHS.Output.Element
        public typealias Output = Bool
        public let sequence: LHS, test: RHS, variable: Variable<Element>
        public init(_ s: LHS, builder f: (Variable<Element>) -> RHS) { (sequence, variable) = (s, Variable()); test = f(variable) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { var b = b; return try sequence.evaluate(b).contains { b[variable] = $0; return try test.evaluate(b) } }
        public var _says: _Asked { .each("contains", sequence._says, variable.key.number, test._says) }
    }
    public struct Filter<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where LHS.Output: Sequence, RHS.Output == Bool {
        public typealias Element = LHS.Output.Element
        public typealias Output = [Element]
        public let sequence: LHS, test: RHS, variable: Variable<Element>
        public init(_ s: LHS, _ f: (Variable<Element>) -> RHS) { (sequence, variable) = (s, Variable()); test = f(variable) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { var b = b; return try sequence.evaluate(b).filter { b[variable] = $0; return try test.evaluate(b) } }
        public var _says: _Asked { .each("filter", sequence._says, variable.key.number, test._says) }
    }
    public struct ConditionalCast<Input: StandardPredicateExpression, Desired>: StandardPredicateExpression, CustomStringConvertible {
        public typealias Output = Desired?
        public let input: Input
        public init(_ i: Input) { input = i }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try input.evaluate(b) as? Desired }
        public var _says: _Asked { .cast(input._says, Desired.self, 1) }
    }
    public struct ForceCast<Input: StandardPredicateExpression, Desired>: StandardPredicateExpression, CustomStringConvertible {
        public typealias Output = Desired
        public let input: Input
        public init(_ i: Input) { input = i }
        public func evaluate(_ b: PredicateBindings) throws -> Output { guard let v = try input.evaluate(b) as? Desired else { throw PredicateError.forceCastFailure }; return v }
        public var _says: _Asked { .cast(input._says, Desired.self, 2) }
    }
    public struct TypeCheck<Input: StandardPredicateExpression, Desired>: StandardPredicateExpression, CustomStringConvertible {
        public typealias Output = Bool
        public let input: Input
        public init(_ i: Input) { input = i }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try input.evaluate(b) is Desired }
        public var _says: _Asked { .cast(input._says, Desired.self, 3) }
    }
    /// What `a?.b` is, and `if let`
    public struct OptionalFlatMap<LHS: StandardPredicateExpression, Wrapped, RHS: StandardPredicateExpression, Result>: StandardPredicateExpression, CustomStringConvertible, @unchecked Sendable where LHS.Output == Wrapped? {
        public typealias Output = Result?
        public let wrapped: LHS, transform: RHS, variable: Variable<Wrapped>
        private let plain: (RHS.Output) -> Result?
        public init(_ w: LHS, _ f: (Variable<Wrapped>) -> RHS) where RHS.Output == Result { (wrapped, variable, plain) = (w, Variable(), { $0 }); transform = f(variable) }
        public init(_ w: LHS, _ f: (Variable<Wrapped>) -> RHS) where RHS.Output == Result? { (wrapped, variable, plain) = (w, Variable(), { $0 }); transform = f(variable) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { guard let v = try wrapped.evaluate(b) else { return nil }; return plain(try transform.evaluate(b.binding(variable, to: v))) }
        public var _says: _Asked { transform._says.putting(variable.key.number, .chain(wrapped._says)) }
    }
    public struct PredicateEvaluate<Condition: StandardPredicateExpression, each Input: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Condition.Output == Predicate<repeat (each Input).Output> {
        public let predicate: Condition, input: (repeat each Input)
        public init(predicate: Condition, input: repeat each Input) { self.predicate = predicate; self.input = (repeat each input) }
        public func evaluate(_ b: PredicateBindings) throws -> Bool { try predicate.evaluate(b).evaluate(repeat (each input).evaluate(b)) }
        public var _says: _Asked { var all = [predicate._says]; repeat all.append((each input)._says); return .call("evaluate", all) }
    }
    public struct ExpressionEvaluate<Transformation: StandardPredicateExpression, each Input: StandardPredicateExpression, Output>: StandardPredicateExpression, CustomStringConvertible where Transformation.Output == Expression<repeat (each Input).Output, Output> {
        public let expression: Transformation, input: (repeat each Input)
        public init(expression: Transformation, input: repeat each Input) { self.expression = expression; self.input = (repeat each input) }
        public func evaluate(_ b: PredicateBindings) throws -> Output { try expression.evaluate(b).evaluate(repeat (each input).evaluate(b)) }
        public var _says: _Asked { var all = [expression._says]; repeat all.append((each input)._says); return .call("evaluate", all) }
    }
    /// A regular expression that can be written down
    public struct PredicateRegex: RegexComponent, CustomStringConvertible, Codable, @unchecked Sendable {
        public init(from d: any Decoder) throws {
            let c = try d.singleValueContainer(), s = try c.decode(String.self)
            do { (regex, stringRepresentation) = (try Regex(s), s) } catch { throw DecodingError.dataCorruptedError(in: c, debugDescription: "\(error)") }
        }
        public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(stringRepresentation) }
        public let regex: Regex<AnyRegexOutput>
        public let stringRepresentation: String
        /// Only one that is a text, and not what a builder or a modifier made
        public init?(_ c: some RegexComponent) { guard case .pattern(let s) = c.regex._tree else { return nil }; (regex, stringRepresentation) = (Regex(c.regex), s) }
        fileprivate init(any c: some RegexComponent) { (regex, stringRepresentation) = (Regex(c.regex), "\(c.regex)") }
        public var description: String { stringRepresentation }
    }
    public struct StringContainsRegex<Subject: StandardPredicateExpression, Regex: StandardPredicateExpression>: StandardPredicateExpression, CustomStringConvertible where Subject.Output: BidirectionalCollection, Regex.Output: RegexComponent, Subject.Output.SubSequence == Substring {
        public let subject: Subject, regex: Regex
        public init(subject: Subject, regex: Regex) { (self.subject, self.regex) = (subject, regex) }
        public func evaluate(_ b: PredicateBindings) throws -> Bool { let s = try subject.evaluate(b); return try s[s.startIndex..<s.endIndex].contains(regex.evaluate(b)) }
        public var _says: _Asked { .call("contains", [subject._says, regex._says]) }
    }

    public static func build_Arg<T>(_ v: T) -> Value<T> { Value(v) }
    public static func build_Arg<T: StandardPredicateExpression>(_ v: T) -> T { v }
    public static func build_Arg(_ c: some RegexComponent) -> Value<PredicateRegex> { Value(PredicateRegex(any: c)) }
    public static func build_KeyPath<Root: StandardPredicateExpression, Value>(root: Root, keyPath: Swift.KeyPath<Root.Output, Value>) -> KeyPath<Root, Value> { KeyPath(root: root, keyPath: keyPath) }
    public static func build_NilLiteral<Wrapped>() -> NilLiteral<Wrapped> { NilLiteral() }
    public static func build_flatMap<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression, Wrapped, Result>(_ w: LHS, _ f: (Variable<Wrapped>) -> RHS) -> OptionalFlatMap<LHS, Wrapped, RHS, Result> where LHS.Output == Wrapped?, RHS.Output == Result { OptionalFlatMap(w, f) }
    public static func build_flatMap<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression, Wrapped, Result>(_ w: LHS, _ f: (Variable<Wrapped>) -> RHS) -> OptionalFlatMap<LHS, Wrapped, RHS, Result> where LHS.Output == Wrapped?, RHS.Output == Result? { OptionalFlatMap(w, f) }
    public static func build_evaluate<Condition: StandardPredicateExpression, each Input: StandardPredicateExpression>(_ p: Condition, _ input: repeat each Input) -> PredicateEvaluate<Condition, repeat each Input> where Condition.Output == Predicate<repeat (each Input).Output> { PredicateEvaluate(predicate: p, input: repeat each input) }
    public static func build_evaluate<Transformation: StandardPredicateExpression, each Input: StandardPredicateExpression, Output>(_ e: Transformation, _ input: repeat each Input) -> ExpressionEvaluate<Transformation, repeat each Input, Output> where Transformation.Output == Expression<repeat (each Input).Output, Output> { ExpressionEvaluate(expression: e, input: repeat each input) }
    public static func build_contains<Subject: StandardPredicateExpression, Regex: StandardPredicateExpression>(_ s: Subject, _ r: Regex) -> StringContainsRegex<Subject, Regex> where Subject.Output: BidirectionalCollection, Regex.Output: RegexComponent, Subject.Output.SubSequence == Substring { StringContainsRegex(subject: s, regex: r) }
    public static func build_Equal<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS) -> Equal<LHS, RHS> where LHS.Output: Equatable, LHS.Output == RHS.Output { Equal(lhs: lhs, rhs: rhs) }
    public static func build_NotEqual<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS) -> NotEqual<LHS, RHS> where LHS.Output: Equatable, LHS.Output == RHS.Output { NotEqual(lhs: lhs, rhs: rhs) }
    public static func build_Conjunction<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS) -> Conjunction<LHS, RHS> where LHS.Output == Bool, RHS.Output == Bool { Conjunction(lhs: lhs, rhs: rhs) }
    public static func build_Disjunction<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS) -> Disjunction<LHS, RHS> where LHS.Output == Bool, RHS.Output == Bool { Disjunction(lhs: lhs, rhs: rhs) }
    public static func build_Division<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS) -> FloatDivision<LHS, RHS> where LHS.Output: FloatingPoint, LHS.Output == RHS.Output { FloatDivision(lhs: lhs, rhs: rhs) }
    public static func build_Division<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS) -> IntDivision<LHS, RHS> where LHS.Output: BinaryInteger, LHS.Output == RHS.Output { IntDivision(lhs: lhs, rhs: rhs) }
    public static func build_Remainder<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS) -> IntRemainder<LHS, RHS> where LHS.Output: BinaryInteger, LHS.Output == RHS.Output { IntRemainder(lhs: lhs, rhs: rhs) }
    public static func build_NilCoalesce<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS) -> NilCoalesce<LHS, RHS> where LHS.Output == RHS.Output? { NilCoalesce(lhs: lhs, rhs: rhs) }
    public static func build_Comparison<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS, op: ComparisonOperator) -> Comparison<LHS, RHS> where LHS.Output: Comparable, LHS.Output == RHS.Output { Comparison(lhs: lhs, rhs: rhs, op: op) }
    public static func build_Arithmetic<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lhs: LHS, rhs: RHS, op: ArithmeticOperator) -> Arithmetic<LHS, RHS> where LHS.Output: Numeric, LHS.Output == RHS.Output { Arithmetic(lhs: lhs, rhs: rhs, op: op) }
    public static func build_Range<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lower: LHS, upper: RHS) -> Range<LHS, RHS> where LHS.Output: Comparable, LHS.Output == RHS.Output { Range(lower: lower, upper: upper) }
    public static func build_ClosedRange<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(lower: LHS, upper: RHS) -> ClosedRange<LHS, RHS> where LHS.Output: Comparable, LHS.Output == RHS.Output { ClosedRange(lower: lower, upper: upper) }
    public static func build_Negation<T: StandardPredicateExpression>(_ w: T) -> Negation<T> where T.Output == Bool { Negation(w) }
    public static func build_UnaryMinus<T: StandardPredicateExpression>(_ w: T) -> UnaryMinus<T> where T.Output: SignedNumeric { UnaryMinus(w) }
    public static func build_ForcedUnwrap<Inner: StandardPredicateExpression, Wrapped>(_ i: Inner) -> ForcedUnwrap<Inner, Wrapped> where Inner.Output == Wrapped? { ForcedUnwrap(i) }
    public static func build_Conditional<Test: StandardPredicateExpression, If: StandardPredicateExpression, Else: StandardPredicateExpression>(_ t: Test, _ a: If, _ o: Else) -> Conditional<Test, If, Else> where Test.Output == Bool, If.Output == Else.Output { Conditional(test: t, trueBranch: a, falseBranch: o) }
    public static func build_caseInsensitiveCompare<Root: StandardPredicateExpression, Other: StandardPredicateExpression>(_ x: Root, _ y: Other) -> StringCaseInsensitiveCompare<Root, Other> where Root.Output: StringProtocol, Other.Output: StringProtocol { StringCaseInsensitiveCompare(root: x, other: y) }
    public static func build_localizedCompare<Root: StandardPredicateExpression, Other: StandardPredicateExpression>(_ x: Root, _ y: Other) -> StringLocalizedCompare<Root, Other> where Root.Output: StringProtocol, Other.Output: StringProtocol { StringLocalizedCompare(root: x, other: y) }
    public static func build_localizedStandardContains<Root: StandardPredicateExpression, Other: StandardPredicateExpression>(_ x: Root, _ y: Other) -> StringLocalizedStandardContains<Root, Other> where Root.Output: StringProtocol, Other.Output: StringProtocol { StringLocalizedStandardContains(root: x, other: y) }
    public static func build_starts<Base: StandardPredicateExpression, Prefix: StandardPredicateExpression>(_ x: Base, with y: Prefix) -> SequenceStartsWith<Base, Prefix> where Base.Output: Sequence, Prefix.Output: Sequence, Base.Output.Element: Equatable, Base.Output.Element == Prefix.Output.Element { SequenceStartsWith(base: x, prefix: y) }
    public static func build_contains<Base: StandardPredicateExpression, Other: StandardPredicateExpression>(_ x: Base, _ y: Other) -> CollectionContainsCollection<Base, Other> where Base.Output: Collection, Other.Output: Collection, Base.Output.Element: Equatable, Base.Output.Element == Other.Output.Element { CollectionContainsCollection(base: x, other: y) }
    public static func build_contains<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(_ x: LHS, _ y: RHS) -> SequenceContains<LHS, RHS> where LHS.Output: Sequence, RHS.Output: Equatable, RHS.Output == LHS.Output.Element { SequenceContains(sequence: x, element: y) }
    public static func build_contains<RangeExpression: StandardPredicateExpression, Element: StandardPredicateExpression>(_ x: RangeExpression, _ y: Element) -> RangeExpressionContains<RangeExpression, Element> where RangeExpression.Output: Swift.RangeExpression, Element.Output == RangeExpression.Output.Bound { RangeExpressionContains(range: x, element: y) }
    public static func build_subscript<Wrapped: StandardPredicateExpression, Index: StandardPredicateExpression>(_ x: Wrapped, _ y: Index) -> CollectionIndexSubscript<Wrapped, Index> where Wrapped.Output: Collection, Index.Output == Wrapped.Output.Index { CollectionIndexSubscript(wrapped: x, index: y) }
    public static func build_subscript<Wrapped: StandardPredicateExpression, Range: StandardPredicateExpression>(_ x: Wrapped, _ y: Range) -> CollectionRangeSubscript<Wrapped, Range> where Wrapped.Output: Collection, Range.Output == Swift.Range<Wrapped.Output.Index> { CollectionRangeSubscript(wrapped: x, range: y) }
    public static func build_subscript<Wrapped: StandardPredicateExpression, Key: StandardPredicateExpression, Value>(_ w: Wrapped, _ k: Key) -> DictionaryKeySubscript<Wrapped, Key, Value> where Wrapped.Output == [Key.Output: Value], Key.Output: Hashable { DictionaryKeySubscript(wrapped: w, key: k) }
    public static func build_subscript<Wrapped: StandardPredicateExpression, Key: StandardPredicateExpression, Default: StandardPredicateExpression>(_ w: Wrapped, _ k: Key, default d: Default) -> DictionaryKeyDefaultValueSubscript<Wrapped, Key, Default> where Wrapped.Output == [Key.Output: Default.Output], Key.Output: Hashable { DictionaryKeyDefaultValueSubscript(wrapped: w, key: k, default: d) }
    public static func build_min<Elements: StandardPredicateExpression>(_ e: Elements) -> SequenceMinimum<Elements> where Elements.Output: Sequence, Elements.Output.Element: Comparable { SequenceMinimum(elements: e) }
    public static func build_max<Elements: StandardPredicateExpression>(_ e: Elements) -> SequenceMaximum<Elements> where Elements.Output: Sequence, Elements.Output.Element: Comparable { SequenceMaximum(elements: e) }
    public static func build_allSatisfy<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(_ s: LHS, _ f: (Variable<LHS.Output.Element>) -> RHS) -> SequenceAllSatisfy<LHS, RHS> where LHS.Output: Sequence, RHS.Output == Bool { SequenceAllSatisfy(s, builder: f) }
    public static func build_contains<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(_ s: LHS, where f: (Variable<LHS.Output.Element>) -> RHS) -> SequenceContainsWhere<LHS, RHS> where LHS.Output: Sequence, RHS.Output == Bool { SequenceContainsWhere(s, builder: f) }
    public static func build_filter<LHS: StandardPredicateExpression, RHS: StandardPredicateExpression>(_ s: LHS, _ f: (Variable<LHS.Output.Element>) -> RHS) -> Filter<LHS, RHS> where LHS.Output: Sequence, RHS.Output == Bool { Filter(s, f) }
}
