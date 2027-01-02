// `#Predicate` and `#Expression` as values. The compiler makes two things of what is between the braces: a closure, which
// answers for values, and what it says (`_Asked`), which a store asks its rows.

/// What a predicate says: names of properties, operators, and what it was given
public indirect enum _Asked: @unchecked Sendable {
    /// What the closure is given, by its number
    case input(Int)
    case path(_Asked, String)
    case value(Any?)
    /// An operator or a function, and what it has
    case call(String, [_Asked])
    /// `a?`: nothing if `a` is nothing
    case chain(_Asked)
    /// A function with a closure for what is in a collection: the number of what that is given
    case each(String, _Asked, Int, _Asked)
    /// `if let`, the number of the new name, and both ways on
    case bind(_Asked, Int, _Asked, _Asked)
    case cast(_Asked, Any.Type, Int)
    /// What a store can't be told
    case unsaid(String)
}
extension _Asked: CustomStringConvertible {
    private static let infix: Set<String> = ["==", "!=", "<", "<=", ">", ">=", "&&", "||", "+", "-", "*", "/", "%", "??", "...", "..<"]
    public var description: String {
        switch self {
        case .input(let i): "variable\(i + 1)"
        case .path(let a, let n): "\(a).\(n)"
        case .value(let v): v.map { ($0 as? String).map { "\"\($0)\"" } ?? "\(_bareValue($0) ?? "nil")" } ?? "nil"
        case .call("?:", let all): "(\(all[0]) ? \(all[1]) : \(all[2]))"
        case .call("[]", let all): "\(all[0])[\(all.dropFirst().map(\.description).joined(separator: ", "))]"
        case .call("unwrap", let all): "\(all[0])!"
        case .call("!", let all): { if case .path = all[0] { return "!\(all[0])" }; return "!(\(all[0]))" }()
        case .call(let f, let all) where all.count == 2 && Self.infix.contains(f): "(\(all[0]) \(f) \(all[1]))"
        case .call(let f, let all) where f == "-" || f == "+": "\(f)\(all[0])"
        case .call(let f, let all): "\(all[0]).\(f)(\(all.dropFirst().map(\.description).joined(separator: ", ")))"
        case .chain(let a): "\(a)?"
        case .each(let f, let a, let i, let b): "\(a).\(f)({ variable\(i + 1) in \(b) })"
        case .bind(let a, let i, let b, let c): "if let variable\(i + 1) = \(a) { \(b) } else { \(c) }"
        case .cast(let a, let t, let how): "(\(a) \(["as", "as?", "as!", "is"][how]) \(t))"
        case .unsaid(let s): s
        }
    }
}
extension _Asked: Equatable {
    /// Whether they say the same of the same values. Of values that can't be told, never.
    public static func == (a: _Asked, b: _Asked) -> Bool {
        switch (a, b) {
        case (.input(let x), .input(let y)): x == y
        case (.path(let x, let n), .path(let y, let m)): n == m && x == y
        case (.call(let f, let x), .call(let g, let y)): f == g && x == y
        case (.chain(let x), .chain(let y)): x == y
        case (.each(let f, let x, let i, let p), .each(let g, let y, let j, let q)): f == g && i == j && x == y && p == q
        case (.bind(let x, let i, let p, let r), .bind(let y, let j, let q, let s)): i == j && x == y && p == q && r == s
        case (.cast(let x, let t, let i), .cast(let y, let u, let j)): i == j && t == u && x == y
        case (.value(let x), .value(let y)): same(x.flatMap(_bareValue), y.flatMap(_bareValue))
        default: false
        }
    }
    private static func same(_ x: Any?, _ y: Any?) -> Bool {
        guard let x, let y else { return x == nil && y == nil }
        if let p = x as? any _Saying, let q = y as? any _Saying { return p._says == q._says }
        if let p = x as? AnyHashable, let q = y as? AnyHashable { return p == q }
        return false
    }
}
/// What is in an optional that is in an `Any`
public func _bareValue(_ v: Any) -> Any? { if case Optional<Any>.some(let x) = v as Any? { return _plainOptional(x) }; return nil }

/// A `Predicate` or an `Expression`, whatever it is about
public protocol _Saying { var _says: _Asked { get } }
extension Predicate: _Saying {}
extension Expression: _Saying {}
/// A range, whatever it is of
public protocol _Ranging { var _ends: (from: Any?, to: Any?, closed: Bool) { get } }
extension Range: _Ranging { public var _ends: (from: Any?, to: Any?, closed: Bool) { (lowerBound, upperBound, false) } }
extension ClosedRange: _Ranging { public var _ends: (from: Any?, to: Any?, closed: Bool) { (lowerBound, upperBound, true) } }
extension PartialRangeFrom: _Ranging { public var _ends: (from: Any?, to: Any?, closed: Bool) { (lowerBound, nil, true) } }
extension PartialRangeThrough: _Ranging { public var _ends: (from: Any?, to: Any?, closed: Bool) { (nil, upperBound, true) } }
extension PartialRangeUpTo: _Ranging { public var _ends: (from: Any?, to: Any?, closed: Bool) { (nil, upperBound, false) } }

public struct PredicateError: Error, Hashable, CustomDebugStringConvertible, Sendable {
    private let what: String
    public static let undefinedVariable = Self(what: "undefinedVariable"), forceUnwrapFailure = Self(what: "forceUnwrapFailure"), forceCastFailure = Self(what: "forceCastFailure"), invalidInput = Self(what: "invalidInput")
    private init(what: String) { self.what = what }
    public var debugDescription: String { what }
}

public struct Predicate<each Input>: @unchecked Sendable {
    public let _says: _Asked
    let fits: ([Any]) throws -> Bool
    /// What it was made of, where that was given in parts
    var made: (whole: any StandardPredicateExpression<Bool>, variable: Any)?
    public var expression: any StandardPredicateExpression<Bool> { made?.whole ?? unready("the parts of a #Predicate (expression)") }
    public var variable: (repeat PredicateExpressions.Variable<each Input>) { made?.variable as? (repeat PredicateExpressions.Variable<each Input>) ?? unready("the variables of a #Predicate") }
    public init(_says: _Asked, _ f: @escaping ([Any]) throws -> Bool) { (self._says, fits) = (_says, f) }
    public func evaluate(_ input: repeat each Input) throws -> Bool { var all: [Any] = []; repeat all.append(each input); return try fits(all) }
    public static var `true`: Self { Self(_says: .value(true)) { _ in true } }
    public static var `false`: Self { Self(_says: .value(false)) { _ in false } }
}
extension Predicate {
    /// That all of them are so, and that one of them is
    public init(all: some BidirectionalCollection<Predicate<repeat each Input>>) { let all = Array(all); self.init(_says: Self.joined("&&", all, true)) { given in try all.allSatisfy { try $0.fits(given) } } }
    public init(any: some BidirectionalCollection<Predicate<repeat each Input>>) { let all = Array(any); self.init(_says: Self.joined("||", all, false)) { given in try all.contains { try $0.fits(given) } } }
    private static func joined(_ sign: String, _ all: [Self], _ none: Bool) -> _Asked { all.isEmpty ? .value(none) : all.dropFirst().reduce(all[0]._says) { .call(sign, [$0, $1._says]) } }
}
extension Sequence { public func filter(_ predicate: Predicate<Element>) throws -> [Element] { try filter { try predicate.evaluate($0) } } }
public struct Expression<each Input, Output>: @unchecked Sendable {
    public let _says: _Asked
    let give: ([Any]) throws -> Output
    /// What it was made of, where that was given in parts
    var made: (whole: any StandardPredicateExpression<Output>, variable: Any)?
    public var expression: any StandardPredicateExpression<Output> { made?.whole ?? unready("the parts of a #Expression (expression)") }
    public var variable: (repeat PredicateExpressions.Variable<each Input>) { made?.variable as? (repeat PredicateExpressions.Variable<each Input>) ?? unready("the variables of a #Expression") }
    public init(_says: _Asked, _ f: @escaping ([Any]) throws -> Output) { (self._says, give) = (_says, f) }
    public func evaluate(_ input: repeat each Input) throws -> Output { var all: [Any] = []; repeat all.append(each input); return try give(all) }
}
/// A predicate as text, in the form of Swift's own Foundation: first what was given to it, each under a name, then what it says.
struct _Telling {
    private var names: [Int: String], given: [String] = [], count = 0
    private init(_ inputs: Int) { names = Dictionary(uniqueKeysWithValues: (0..<inputs).map { ($0, "input\($0 + 1)") }) }
    static func whole(_ kind: String, _ inputs: [Any.Type], _ output: Any.Type?, _ says: _Asked) -> String {
        var t = Self(inputs.count)
        let body = inner(t.tell(says))
        return (t.given + ["\(kind)<\((inputs + (output.map { [$0] } ?? [])).map { _typeName($0, true) }.joined(separator: ", "))> { \(inputs.indices.map { "input\($0 + 1)" }.joined(separator: ", ")) in\n    \(body)\n}"]).joined(separator: "\n")
    }
    /// Within braces a pair of brackets around it all goes, and so does a bracket at one end.
    private static func inner(_ s: String) -> String { String(s.dropFirst(s.hasPrefix("(") ? 1 : 0).dropLast(s.hasSuffix(")") ? 1 : 0)).replacingOccurrences(of: "\n", with: "\n    ") }
    private mutating func give(_ v: Any) -> String {
        let text = switch v {
        case let b as Bool: "\(b)"
        case let s as String: "\"\(s.replacingOccurrences(of: "\"", with: "\\\""))\""
        case let n as any Numeric: "\(n)"
        case let d as Date: "<Date \(d.timeIntervalSince1970)>"
        case let d as Data: "<Data \(d.base64EncodedString())>"
        case let u as UUID: "<UUID \(u.uuidString)>"
        default: "<\(_typeName(type(of: v), true)): \("\(v)".replacingOccurrences(of: "\n", with: ", "))>"
        }
        given.append("capture\(given.count + 1) (\(_typeName(type(of: v), true))): \(text)")
        return "capture\(given.count)"
    }
    private mutating func name(_ i: Int) -> String { count += 1; names[i] = "variable\(count)"; return "variable\(count)" }
    private mutating func closure(_ of: _Asked, _ f: String, _ i: Int, _ body: _Asked) -> String { let n = name(i); return "\(tell(of)).\(f)({ \(n) in\n    \(Self.inner(tell(body)))\n})" }
    /// The first `?` of a row of members, with what comes after it said of what there is
    static func chained(_ a: _Asked, _ i: Int) -> (_Asked, _Asked)? {
        switch a {
        case .chain(let of): chained(of, i).map { ($0.0, .chain($0.1)) } ?? (of, .input(i))
        case .path(let of, let n): chained(of, i).map { ($0.0, .path($0.1, n)) }
        case .call(let f, let all) where f == "[]" || f.first?.isLetter ?? false: all.first.flatMap { chained($0, i) }.map { ($0.0, .call(f, [$0.1] + all.dropFirst())) }
        default: nil
        }
    }
    private mutating func tell(_ a: _Asked) -> String {
        if let (of, rest) = Self.chained(a, -1 - count) { return closure(of, "flatMap", -1 - count, rest) }
        switch a {
        case .input(let i): return names[i] ?? "unknownVariable\(i)"
        case .path(let of, let n): return "\(tell(of)).\(n)"
        case .value(let v): return v.flatMap(_bareValue).map { give($0) } ?? "nil"
        case .call("?:", let all): let c = tell(all[0]), y = Self.inner(tell(all[1])), n = Self.inner(tell(all[2])); return "if \(c) {\n    \(y)\n} else {\n    \(n)\n}"
        case .call("[]", let all): let of = tell(all[0]); return "\(of)[\(tell(all[1]))\(all.count > 2 ? ", default: \(tell(all[2]))" : "")]"
        case .call("unwrap", let all): return "\(tell(all[0]))!"
        case .call(let f, let all) where !(f.first?.isLetter ?? false): let l = tell(all[0]); return all.count == 1 ? "\(f)\(l)" : "(\(l) \(f) \(tell(all[1])))"
        case .call(let f, let all): let of = tell(all[0]); var with: [String] = []; for x in all.dropFirst() { with.append(tell(x)) }; return "\(of).\(f)(\(f == "starts" ? "with: " : "")\(with.joined(separator: ", ")))"
        case .chain(let of): return tell(of)
        case .each(let f, let of, let i, let body): return closure(of, f, i, body).replacingOccurrences(of: ".contains({ \(names[i] ?? "")", with: ".contains(where: { \(names[i] ?? "")")
        case .bind(let of, let i, let yes, let no): let y = closure(of, "flatMap", i, yes); return "(\(y) ?? \(tell(no)))"
        case .cast(let of, let t, let how): return "(\(tell(of)) \(["as", "as?", "as!", "is"][how]) \(_typeName(t, true)))"
        case .unsaid(let s): return s
        }
    }
}
extension Predicate: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String { var all: [Any.Type] = []; repeat all.append((each Input).self); return _Telling.whole("Predicate", all, nil, _says) }
    public var debugDescription: String { "\(_says)" }
}
extension Expression: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String { var all: [Any.Type] = []; repeat all.append((each Input).self); return _Telling.whole("Expression", all, Output.self, _says) }
    public var debugDescription: String { "\(_says)" }
}

// What the macros become
public func _predicate<A>(_ f: @escaping (A) throws -> Bool, _ says: _Asked) -> Predicate<A> { Predicate<A>(_says: says) { try f($0[0] as! A) } }
public func _predicate<A>(of: A.Type, _ f: @escaping (A) throws -> Bool, _ says: _Asked) -> Predicate<A> { _predicate(f, says) }
public func _predicate<A, B>(_ f: @escaping (A, B) throws -> Bool, _ says: _Asked) -> Predicate<A, B> { Predicate<A, B>(_says: says) { try f($0[0] as! A, $0[1] as! B) } }
public func _predicate<A, B>(of: A.Type, _: B.Type, _ f: @escaping (A, B) throws -> Bool, _ says: _Asked) -> Predicate<A, B> { _predicate(f, says) }
public func _predicate<A, B, C>(_ f: @escaping (A, B, C) throws -> Bool, _ says: _Asked) -> Predicate<A, B, C> { Predicate<A, B, C>(_says: says) { try f($0[0] as! A, $0[1] as! B, $0[2] as! C) } }
public func _predicate<A, B, C>(of: A.Type, _: B.Type, _: C.Type, _ f: @escaping (A, B, C) throws -> Bool, _ says: _Asked) -> Predicate<A, B, C> { _predicate(f, says) }
public func _expression<A, O>(_ f: @escaping (A) throws -> O, _ says: _Asked) -> Expression<A, O> { Expression<A, O>(_says: says) { try f($0[0] as! A) } }
public func _expression<A, O>(of: A.Type, _: O.Type, _ f: @escaping (A) throws -> O, _ says: _Asked) -> Expression<A, O> { _expression(f, says) }
public func _expression<A, B, O>(_ f: @escaping (A, B) throws -> O, _ says: _Asked) -> Expression<A, B, O> { Expression<A, B, O>(_says: says) { try f($0[0] as! A, $0[1] as! B) } }
public func _expression<A, B, O>(of: A.Type, _: B.Type, _: O.Type, _ f: @escaping (A, B) throws -> O, _ says: _Asked) -> Expression<A, B, O> { _expression(f, says) }
