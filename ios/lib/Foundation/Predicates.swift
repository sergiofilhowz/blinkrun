// Conditions in words, `label BEGINSWITH 'a' AND width > %d`: read, asked of objects by the names of their properties, and written
// down again as Apple's are.

open class NSExpression: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open func copy(with zone: NSZone? = nil) -> Any { NSExpression(_own) }
    @_foreign("NSExpressionType") public enum ExpressionType: UInt, Sendable { case constantValue = 0, evaluatedObject, variable, keyPath, function, unionSet, intersectSet, minusSet, _word = 11, subquery = 13, aggregate = 14, anyKey, block = 19, conditional, _fetch = 50 }
    public indirect enum _Own {
        case constant(Any?), object, variable(String), path(NSExpression?, String), list([NSExpression]), sum(String, NSExpression, NSExpression), item(NSExpression, NSExpression), called(String, [NSExpression])
        case block((Any?, [Any], NSMutableDictionary?) -> Any, [NSExpression]?), sub(NSExpression, String, NSPredicate), either(NSPredicate, NSExpression, NSExpression), sets(String, NSExpression, NSExpression), any
        /// `FIRST`, `LAST` or `SIZE`, which mean something in brackets and alone are nothing, and the same after a dot
        case word(String), dot(NSExpression, String)
    }
    public let _own: _Own
    public init(_ o: _Own) { _own = o; super.init() }
    public convenience init(forConstantValue v: Any?) { self.init(.constant(v)) }
    public convenience init(forKeyPath p: String) { self.init(.path(nil, p)) }
    public convenience init<Root, Value>(forKeyPath p: KeyPath<Root, Value>) {
        guard let text = p._kvcKeyPathString else { fatalError("Could not extract a String from KeyPath \(p)") }
        self.init(forKeyPath: text)
    }
    public convenience init(forVariable v: String) { self.init(.variable(v)) }
    public convenience init(forAggregate all: [Any]) { self.init(.list(all.map { $0 as? NSExpression ?? NSExpression(forConstantValue: $0) })) }
    public convenience init(block: @escaping (Any?, [Any], NSMutableDictionary?) -> Any, arguments: [NSExpression]?) { self.init(.block(block, arguments)) }
    public convenience init(format: String, _ with: CVarArg...) { self.init(format: format, argumentArray: with) }
    public convenience init(format: String, argumentArray: [Any]) {
        var r = _Reader(format, argumentArray)
        let e = r.sums()
        r.end()
        self.init(e._own)
        // A fetch is one of Core Data's own class. An object begins with its class.
        if case .called("FETCH", _) = e._own, let c = _classNamed("NSFetchRequestExpression") { UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()).storeBytes(of: unsafeBitCast(c, to: Int.self), as: Int.self) }
    }
    public convenience init(format: String, arguments: CVaListPointer) { self.init(format: format, argumentArray: _Reader.given(format, arguments)) }
    /// What has nothing in it but its kind
    public convenience init(expressionType t: ExpressionType) { switch t { case .evaluatedObject: self.init(.object); case .anyKey: self.init(.any); default: unready("NSExpression(expressionType: \(t))") } }
    public required convenience init?(coder: NSCoder) { unready("an NSExpression from an archive") }
    public func encode(with c: NSCoder) { unready("an NSExpression in an archive") as Void }
    public static var supportsSecureCoding: Bool { true }
    public class func expressionForEvaluatedObject() -> NSExpression { NSExpression(.object) }
    public class func expressionForAnyKey() -> NSExpression { NSExpression(.any) }
    public convenience init(forFunction n: String, arguments: [Any]) { self.init(.called(n.hasSuffix(":") && n.filter { $0 == ":" }.count == 1 ? String(n.dropLast()) : n, arguments.map { $0 as? NSExpression ?? NSExpression(forConstantValue: $0) })) }
    public convenience init(forFunction of: NSExpression, selectorName: String, arguments: [Any]?) { self.init(.called("FUNCTION", [of, NSExpression(forConstantValue: selectorName)] + (arguments ?? []).map { $0 as? NSExpression ?? NSExpression(forConstantValue: $0) })) }
    public convenience init(forSubquery e: NSExpression, usingIteratorVariable v: String, predicate: Any) { self.init(.sub(e, v, predicate as! NSPredicate)) }
    public convenience init(forConditional p: NSPredicate, trueExpression a: NSExpression, falseExpression b: NSExpression) { self.init(.either(p, a, b)) }
    public convenience init(forUnionSet a: NSExpression, with b: NSExpression) { self.init(.sets("UNION", a, b)) }
    public convenience init(forIntersectSet a: NSExpression, with b: NSExpression) { self.init(.sets("INTERSECT", a, b)) }
    public convenience init(forMinusSet a: NSExpression, with b: NSExpression) { self.init(.sets("MINUS", a, b)) }

    open var expressionType: ExpressionType {
        switch _own { case .constant: .constantValue; case .object: .evaluatedObject; case .variable: .variable; case .path(let of, _): of.map { $0.expressionType == ._word || $0.expressionType == .variable } ?? false ? .function : .keyPath; case .list: .aggregate; case .block: .block; case .sub: .subquery; case .either: .conditional; case .any: .anyKey; case .word: ._word; case .sets(let n, _, _): n == "UNION" ? .unionSet : n == "MINUS" ? .minusSet : .intersectSet; default: .function }
    }
    open var constantValue: Any? { if case .constant(let v) = _own { return v }; return nil }
    /// Words of the language itself: a key that is one of them is written with a `#`.
    fileprivate static let places: Set<String> = ["FIRST", "LAST", "SIZE"]
    fileprivate static let taken: Set<String> = ["AND", "OR", "IN", "NOT", "ALL", "ANY", "SOME", "NONE", "LIKE", "CASEINSENSITIVE", "CI", "MATCHES", "CONTAINS", "BEGINSWITH", "ENDSWITH", "BETWEEN", "NULL", "NIL", "SELF", "TRUE", "YES", "FALSE", "NO", "FIRST", "LAST", "SIZE", "ANYKEY", "SUBQUERY", "FETCH", "CAST", "TRUEPREDICATE", "FALSEPREDICATE"]
    open var keyPath: String { if case .path(nil, let p) = _own { return p }; return "" }
    open var variable: String { switch _own { case .variable(let v), .sub(_, let v, _): return v; default: return "" } }
    open var collection: Any { switch _own { case .list(let all): return all; case .sub(let e, _, _): return e; default: return [] } }
    private static let signs = ["+": "add:to:", "-": "from:subtract:", "*": "multiply:by:", "/": "divide:by:", "**": "raise:toPower:"]
    open var function: String {
        switch _own {
        case .sum(let s, _, _): Self.signs[s] ?? s
        case .called(let n, let with): n == "FUNCTION" ? with[1].constantValue as? String ?? "" : with.isEmpty || n.contains(":") ? n : n + ":"
        case .item: "objectFrom:withIndex:"
        case .path(.some, _), .dot: "valueForKeyPath:"
        default: ""
        }
    }
    open var arguments: [NSExpression]? {
        switch _own {
        case .sum(_, let a, let b), .item(let a, let b): [a, b]
        case .called(let n, let with): n == "FUNCTION" ? Array(with.dropFirst(2)) : with
        case .path(.some, let p): [NSExpression(.path(nil, p))]
        case .dot(_, let w): [NSExpression(.word(w))]
        case .block(_, let with): with
        default: nil
        }
    }
    open var operand: NSExpression { switch _own { case .path(.some(let of), _), .dot(let of, _): of; case .called("FUNCTION", let with): with[0]; default: NSExpression(.constant(nil)) } }
    open var left: NSExpression { if case .sets(_, let a, _) = _own { return a }; return self }
    open var right: NSExpression { if case .sets(_, _, let b) = _own { return b }; return self }
    open var predicate: NSPredicate { switch _own { case .sub(_, _, let p), .either(let p, _, _): p; default: NSPredicate(value: true) } }
    open var `true`: NSExpression { if case .either(_, let a, _) = _own { return a }; return self }
    open var `false`: NSExpression { if case .either(_, _, let b) = _own { return b }; return self }
    open func allowEvaluation() {}
    open func expressionValue(with object: Any?, context: NSMutableDictionary?) -> Any? { value(object, context as? [String: Any]) }

    public func _value(_ object: Any?, _ bound: [String: Any]?) -> Any? { value(object, bound) }
    func value(_ object: Any?, _ bound: [String: Any]?) -> Any? {
        switch _own {
        case .constant(let v): return v is NSNull ? nil : v
        case .object: return object
        case .variable(let v):
            guard let found = bound?[v] else { fatalError("Can't get value for '\(v)' in bindings") }
            return found
        case .path(let of, let p): return Self.follow(of.map { $0.value(object, bound) } ?? object, p)
        case .list(let all): return all.map { $0.value(object, bound) ?? NSNull() }
        case .sum(let sign, let a, let b):
            let (l, r) = (a.value(object, bound), b.value(object, bound))
            if let x = l as? Int, let y = r as? Int, let whole = ["+": x + y, "-": x - y, "*": x * y][sign] { return whole }
            guard let x = _Judge.number(l), let y = _Judge.number(r) else { return nil }
            switch sign { case "+": return x + y; case "-": return x - y; case "*": return x * y; case "/": return x / y; default: return pow(x, y) }
        case .item(let of, let at):
            let from = of.value(object, bound)
            if case .word(let w) = at._own { return _Judge.list(from).flatMap { w == "FIRST" ? $0.first : w == "LAST" ? $0.last : $0.count } }
            let key = at.value(object, bound)
            if !(from is NSDictionary), let all = _Judge.list(from) {
                guard let i = _Judge.number(key), i >= 0, Int(i) < all.count else { return nil }
                return all[Int(i)]
            }
            return (key as? String).flatMap { Self.follow(from, $0) }
        case .called(let name, let with):
            let given = with.map { $0.value(object, bound) }, all = given.first.flatMap { _Judge.list($0) } ?? given.compactMap { $0 }
            let numbers = all.compactMap { _Judge.number($0) }, one = given.first.flatMap { _Judge.number($0) } ?? 0
            switch name {
            case "count": return all.count
            case "sum": return numbers.reduce(0, +)
            case "average": return numbers.isEmpty ? nil : numbers.reduce(0, +) / Double(numbers.count)
            case "min": return numbers.min()
            case "max": return numbers.max()
            case "abs": return abs(one)
            case "ceiling": return one.rounded(.up)
            case "floor": return one.rounded(.down)
            case "trunc": return one.rounded(.towardZero)
            case "sqrt": return one.squareRoot()
            case "ln": return log(one)
            case "log": return log10(one)
            case "exp": return exp(one)
            case "uppercase": return (given.first as? String)?.uppercased()
            case "lowercase": return (given.first as? String)?.lowercased()
            case "length": return (given.first as? String)?.utf16.count
            case "now": return Date()
            case "canonical": return (given.first as? String)?.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            case "modulus:by:", "modulus": return given.count == 2 ? _Judge.number(given[0]).flatMap { a in _Judge.number(given[1]).map { a.truncatingRemainder(dividingBy: $0) } } : nil
            case "add:to:": return NSExpression(.sum("+", with[0], with[1])).value(object, bound)
            case "from:subtract:": return NSExpression(.sum("-", with[0], with[1])).value(object, bound)
            case "multiply:by:": return NSExpression(.sum("*", with[0], with[1])).value(object, bound)
            case "divide:by:": return NSExpression(.sum("/", with[0], with[1])).value(object, bound)
            case "raise:toPower:": return NSExpression(.sum("**", with[0], with[1])).value(object, bound)
            case "distinct": var seen = Set<AnyHashable>(); return all.filter { ($0 as? AnyHashable).map { seen.insert($0).inserted } ?? true }
            case "CAST": let to = given.count > 1 ? given[1] as? String ?? "" : ""; return to == "NSDate" ? Date(timeIntervalSinceReferenceDate: one) : to == "NSNumber" ? one : given[0]
            case "FUNCTION":
                guard let o = given[0] else { return nil }
                return Selector(given[1] as? String ?? "").send(to: o as AnyObject, given.count > 2 ? given[2] : nil, given.count > 3 ? given[3] : nil)
            // A request and a context of Core Data's, which knows how
            case "FETCH": return given.count > 1 ? given[1].flatMap { Selector("_fetched:countOnly:").send(to: $0 as AnyObject, given[0], given.count > 2 ? given[2] : nil) } : nil
            default: fatalError("the function \(name) of a predicate isn't here yet")
            }
        case .block(let f, let with): return f(object, (with ?? []).map { $0.value(object, bound) ?? NSNull() }, nil)
        case .sub(let of, let name, let p): return (_Judge.list(of.value(object, bound)) ?? []).filter { one in var b = bound ?? [:]; b[name] = one; return p.evaluate(with: object, substitutionVariables: b) }
        case .either(let p, let a, let b): return p.evaluate(with: object, substitutionVariables: bound) ? a.value(object, bound) : b.value(object, bound)
        case .sets(let how, let a, let b):
            let x = (_Judge.list(a.value(object, bound)) ?? []).compactMap { $0 as? AnyHashable }, y = Set((_Judge.list(b.value(object, bound)) ?? []).compactMap { $0 as? AnyHashable })
            return how == "UNION" ? Set(x).union(y) : how == "MINUS" ? Set(x).subtracting(y) : Set(x).intersection(y)
        case .word, .dot: return nil
        case .any: fatalError("the expression of any key has no value")
        }
    }
    fileprivate func _bound(_ v: [String: Any]) -> NSExpression {
        switch _own {
        case .variable(let n): return v[n].map { $0 as? NSExpression ?? NSExpression(.constant($0)) } ?? self
        case .path(.some(let of), let p):
            let o = of._bound(v)
            if case .object = o._own { return NSExpression(.path(nil, p)) }
            return NSExpression(.path(o, p))
        case .list(let all): return NSExpression(.list(all.map { $0._bound(v) }))
        case .sum(let s, let a, let b): return NSExpression(.sum(s, a._bound(v), b._bound(v)))
        case .item(let a, let b): return NSExpression(.item(a._bound(v), b._bound(v)))
        case .dot(let a, let w): return NSExpression(.dot(a._bound(v), w))
        case .called(let n, let with): return NSExpression(.called(n, with.map { $0._bound(v) }))
        case .sub(let of, let n, let p): var v = v; v[n] = nil; return NSExpression(.sub(of._bound(v), n, p._bound(v)))
        case .either(let p, let a, let b): return NSExpression(.either(p._bound(v), a._bound(v), b._bound(v)))
        case .sets(let n, let a, let b): return NSExpression(.sets(n, a._bound(v), b._bound(v)))
        default: return self
        }
    }
    /// A path from something: of each thing in it when that is a list.
    private static func follow(_ from: Any?, _ path: String) -> Any? {
        var now = from, words = path.split(separator: ".").map(String.init)[...]
        while let word = words.popFirst() {
            if word == "@count" { return _Judge.list(now)?.count }
            if word.hasPrefix("@distinctUnion") || word.hasPrefix("@union") {
                // Of lists in a list, what each of them has
                var all = (_Judge.list(now) ?? []).flatMap { one -> [Any] in word.hasSuffix("Objects") ? [one] : _Judge.list(one) ?? [] }.compactMap { words.isEmpty ? $0 : follow($0, words.joined(separator: ".")) }
                if word.hasPrefix("@distinct") { var seen = Set<AnyHashable>(); all = all.filter { ($0 as? AnyHashable).map { seen.insert($0).inserted } ?? true } }
                return all
            }
            if word.hasPrefix("@") {
                let all = (_Judge.list(now) ?? []).compactMap { words.isEmpty ? $0 : follow($0, words.joined(separator: ".")) }
                return NSExpression(.called(["@avg": "average"][word] ?? String(word.dropFirst()), [NSExpression(.constant(all))])).value(nil, nil)
            }
            if !(now is NSDictionary), let all = _Judge.list(now) { now = all.map { follow($0, word) ?? NSNull() } } else { now = one(now, word) }
            if now == nil { return nil }
        }
        return now
    }
    private static func one(_ of: Any?, _ key: String) -> Any? {
        switch of {
        case nil: return nil
        case let d as [String: Any]: return d[key].flatMap { $0 is NSNull ? nil : $0 }
        case let d as NSDictionary: return d.object(forKey: key).flatMap { $0 is NSNull ? nil : $0 }
        case let o as NSObject: return o.value(forKey: key)
        case let s as String where key == "length": return s.utf16.count
        default: _raise(NSExceptionName("NSUnknownKeyException"), "[\(type(of: of!)) valueForUndefinedKey:]: this class is not key value coding-compliant for the key \(key).")
        }
    }
    open override var description: String {
        switch _own {
        case .constant(let v): return Self.written(v)
        case .object: return "SELF"
        case .variable(let v): return "$\(v)"
        case .path(let of, let p): return (of.map { "\($0)." } ?? "") + p.split(separator: ".", omittingEmptySubsequences: false).map { Self.taken.contains($0.uppercased()) ? "#\($0)" : String($0) }.joined(separator: ".")
        case .list(let all): return "{\(all.map(\.description).joined(separator: ", "))}"
        case .sum(let sign, let a, let b):
            func part(_ e: NSExpression) -> String { if case .sum = e._own { return "(\(e))" }; return "\(e)" }
            return "\(part(a)) \(sign) \(part(b))"
        case .item(let of, let at): return "\(of)[\(at)]"
        // Apple's puts a space after the name of what is called.
        case .called("FUNCTION", let with) where with.count > 2: return "FUNCTION(\(with[0]), \(with[1]) , \(with.dropFirst(2).map(\.description).joined(separator: ", ")))"
        case .called("FETCH", let with) where with.count == 3 && with[2].constantValue is Bool: return "FETCH(\(with[0]), \(with[1]), \(with[2].constantValue as! Bool ? "YES" : "NO"))"
        case .called(let name, let with): return "\(name)\(with.isEmpty || name.contains(":") ? "" : ":")(\(with.map(\.description).joined(separator: ", ")))"
        case .block: return "BLOCK"
        case .sub(let of, let v, let p): return "SUBQUERY(\(of), $\(v), \(p.predicateFormat))"
        case .either(let p, let a, let b): return "TERNARY(\(p.predicateFormat), \(a), \(b))"
        case .sets(let how, let a, let b): return "\(a) \(how) \(b)"
        case .any: return "ANYKEY"
        case .word(let w): return w
        case .dot(let of, let w): return "\(of).\(w)"
        }
    }
    static func written(_ v: Any?) -> String {
        switch v {
        case nil: "nil"
        case is NSNull: "nil"
        case let s as String: "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
        case let b as Bool: b ? "1" : "0"
        case let d as Date: "CAST(\(d.timeIntervalSinceReferenceDate), \"NSDate\")"
        default: _Judge.list(v).map { "{\($0.map { written($0) }.joined(separator: ", "))}" } ?? "\(v!)"
        }
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSExpression)?.description == description }
    open override var hash: Int { description.hash }
}

open class NSPredicate: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    // Apple's gives who reads a text one of the class that it turns out to be. Here it becomes that one, so what the classes below have is all here: none of them may have anything of its own.
    fileprivate final var chosen: Selector?
    private final let asked: ((Any?, [String: Any]?) -> Bool)?, always: Bool?
    fileprivate final let pair: (left: NSExpression, right: NSExpression, modifier: NSComparisonPredicate.Modifier, type: NSComparisonPredicate.Operator, options: NSComparisonPredicate.Options)?
    fileprivate final let group: (type: NSCompoundPredicate.LogicalType, parts: [NSPredicate])?
    public init(value: Bool) { (asked, always, pair, group) = (nil, value, nil, nil); super.init() }
    public init(block: @escaping @Sendable (Any?, [String: Any]?) -> Bool) { (asked, always, pair, group) = (block, nil, nil, nil); super.init() }
    public convenience init(format: String, _ with: CVarArg...) { self.init(format: format, argumentArray: with) }
    public init(format: String, argumentArray: [Any]?) {
        var r = _Reader(format, argumentArray ?? [])
        let p = r.any()
        r.end()
        (asked, always, pair, group) = (p.asked, p.always, p.pair, p.group)
        super.init()
        become(p)
    }
    /// An object begins with its class.
    private final func become(_ p: NSPredicate) { UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()).copyMemory(from: Unmanaged.passUnretained(p).toOpaque(), byteCount: 8) }
    public init?<Input: NSObject>(_ p: Predicate<Input>) {
        var t = _Turned()
        guard let p = try? t.predicate(p._says) else { return nil }
        (asked, always, pair, group) = (p.asked, p.always, p.pair, p.group)
        super.init()
        become(p)
    }
    fileprivate init(_ p: (NSExpression, NSExpression, NSComparisonPredicate.Modifier, NSComparisonPredicate.Operator, NSComparisonPredicate.Options)?, _ g: (NSCompoundPredicate.LogicalType, [NSPredicate])?) {
        (asked, always) = (nil, nil)
        pair = p.map { (left: $0.0, right: $0.1, modifier: $0.2, type: $0.3, options: $0.4) }
        group = g.map { (type: $0.0, parts: $0.1) }
        super.init()
    }
    override init() { (asked, always, pair, group) = (nil, nil, nil, nil); super.init() }
    public convenience init(format: String, arguments: CVaListPointer) { self.init(format: format, argumentArray: _Reader.given(format, arguments)) }
    public required init?(coder: NSCoder) { unready("an NSPredicate from an archive") }
    public func encode(with c: NSCoder) { unready("an NSPredicate in an archive") as Void }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }

    open var predicateFormat: String { always.map { $0 ? "TRUEPREDICATE" : "FALSEPREDICATE" } ?? _says.map { "\($0)" } ?? "BLOCKPREDICATE" }
    open func evaluate(with object: Any?) -> Bool { evaluate(with: object, substitutionVariables: nil) }
    open func evaluate(with object: Any?, substitutionVariables bound: [String: Any]?) -> Bool { asked?(object, bound) ?? always ?? false }
    open func withSubstitutionVariables(_ v: [String: Any]) -> Self { unsafeDowncast(_bound(v), to: Self.self) }
    fileprivate func _bound(_ v: [String: Any]) -> NSPredicate {
        if let asked { return NSPredicate { asked($0, ($1 ?? [:]).merging(v) { $1 }) } }
        return self
    }
    /// What a `#Predicate` says that this one was made of
    public private(set) var _says: _Asked?
    public convenience init(_says s: _Asked, _ f: @escaping (Any) throws -> Bool) { self.init { o, _ in (try? o.map(f)) ?? false }; _says = s }
    public final var _value: Bool? { always }
    open func allowEvaluation() {}
    /// Each part of it is shown to `v`, which throws at what it doesn't want.
    open func allowEvaluation(validator v: any NSPredicateValidating) throws { unready("NSPredicate.allowEvaluation(validator:)") }
    open override var description: String { predicateFormat }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSPredicate).map { $0 === self || asked == nil && $0.predicateFormat == predicateFormat } ?? false }
    open override var hash: Int { predicateFormat.hash }
}
open class NSCompoundPredicate: NSPredicate, @unchecked Sendable {
    @_foreign("NSCompoundPredicateType") public enum LogicalType: UInt, Sendable { case not, and, or }
    open var compoundPredicateType: LogicalType { group!.type }
    private final var parts: [NSPredicate] { group!.parts }
    open var subpredicates: [Any] { parts }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public init(type: LogicalType, subpredicates: [NSPredicate]) { super.init(nil, (type, subpredicates)) }
    public convenience init(andPredicateWithSubpredicates all: [NSPredicate]) { self.init(type: .and, subpredicates: all) }
    public convenience init(orPredicateWithSubpredicates all: [NSPredicate]) { self.init(type: .or, subpredicates: all) }
    public convenience init(notPredicateWithSubpredicate one: NSPredicate) { self.init(type: .not, subpredicates: [one]) }
    open override func evaluate(with object: Any?, substitutionVariables bound: [String: Any]?) -> Bool {
        switch compoundPredicateType {
        case .not: !(parts.first?.evaluate(with: object, substitutionVariables: bound) ?? true)
        case .and: parts.allSatisfy { $0.evaluate(with: object, substitutionVariables: bound) }
        case .or: parts.contains { $0.evaluate(with: object, substitutionVariables: bound) }
        }
    }
    fileprivate override func _bound(_ v: [String: Any]) -> NSPredicate { NSCompoundPredicate(type: compoundPredicateType, subpredicates: parts.map { $0._bound(v) }) }
    open override var predicateFormat: String {
        func one(_ p: NSPredicate) -> String {
            guard let c = p as? NSCompoundPredicate, c.compoundPredicateType == .not || c.parts.count > 1, c.compoundPredicateType != compoundPredicateType else { return p.predicateFormat }
            return "(\(p.predicateFormat))"
        }
        if compoundPredicateType == .not { return "NOT \(parts.first.map(one) ?? "")" }
        if parts.isEmpty { return compoundPredicateType == .and ? "TRUEPREDICATE" : "FALSEPREDICATE" }
        return parts.map(one).joined(separator: compoundPredicateType == .and ? " AND " : " OR ")
    }
}
extension NSExpression { public convenience init?<Input: NSObject, Output>(_ e: Expression<Input, Output>) { var t = _Turned(); guard let e = try? t.expression(e._says) else { return nil }; self.init(e._own) } }
/// What a `#Predicate` says, in the older words, as Swift's own Foundation turns it. What these have no words for isn't turned at all.
private struct _Turned {
    struct No: Error {}
    private enum Part { case expression(NSExpression), truth(NSPredicate) }
    private var names: [Int: NSExpression] = [0: .expressionForEvaluatedObject()], locals = 0
    private static func constant(_ v: Any?) -> NSExpression { NSExpression(forConstantValue: v) }
    private static func compare(_ a: NSExpression, _ how: NSComparisonPredicate.Operator, _ b: NSExpression, _ o: NSComparisonPredicate.Options = []) -> NSPredicate { NSComparisonPredicate(leftExpression: a, rightExpression: b, modifier: .direct, type: how, options: o) }
    private static func plain(_ v: Any?) throws -> Any? {
        switch v.flatMap(_bareValue) {
        case nil: return nil
        case let r as ComparisonResult: return r.rawValue
        case let c as Character: return String(c)
        case let v? where v is String || v is UUID || v is Date || v is Data || v is URL || v is Decimal || v is NSNumber: return v
        case let s as any Sequence: return try all(s)
        case let r as any _Ranging where r._ends.from != nil && r._ends.to != nil && r._ends.closed: return [try plain(r._ends.from) ?? NSNull(), try plain(r._ends.to) ?? NSNull()]
        default: throw No()
        }
    }
    private static func all<S: Sequence>(_ s: S) throws -> [Any] { try s.map { try plain($0) ?? NSNull() } }

    mutating func expression(_ a: _Asked) throws -> NSExpression { switch try part(a) { case .expression(let e): e; case .truth(let p): NSExpression(forConditional: p, trueExpression: Self.constant(true), falseExpression: Self.constant(false)) } }
    mutating func predicate(_ a: _Asked) throws -> NSPredicate { switch try part(a) { case .expression(let e): Self.compare(e, .equalTo, Self.constant(true)); case .truth(let p): p } }
    private func adding(_ e: NSExpression, _ p: String) -> NSExpression {
        switch e._own { case .object: NSExpression(forKeyPath: p); case .path(let of, let n) where !n.contains("@"): NSExpression(.path(of, "\(n).\(p)")); default: NSExpression(.path(e, p)) }
    }
    /// A name within a closure: what goes by it, and what is said of that
    private mutating func local(_ i: Int) -> String { locals += 1; let n = "_local_\(locals)"; names[i] = NSExpression(forVariable: n); return n }
    private mutating func found(_ of: _Asked, _ i: Int, _ body: _Asked, not: Bool = false) throws -> NSExpression {
        let n = local(i), from = try expression(of), p = try predicate(body)
        return NSExpression(forSubquery: from, usingIteratorVariable: n, predicate: not ? NSCompoundPredicate(notPredicateWithSubpredicate: p) : p)
    }
    private mutating func bound(_ of: _Asked, _ i: Int, _ yes: _Asked) throws -> NSExpression {
        let e = try expression(of)
        names[i] = e
        return NSExpression(forConditional: Self.compare(e, .notEqualTo, Self.constant(nil)), trueExpression: try expression(yes), falseExpression: Self.constant(nil))
    }
    private func or(_ a: NSExpression, _ b: NSExpression) -> NSExpression { NSExpression(forConditional: Self.compare(a, .notEqualTo, Self.constant(nil)), trueExpression: a, falseExpression: b) }
    private mutating func part(_ a: _Asked) throws -> Part {
        if let (of, rest) = _Telling.chained(a, -1 - names.count) { return .expression(try bound(of, -1 - names.count, rest)) }
        switch a {
        case .input(let i): guard let e = names[i] else { throw No() }; return .expression(e)
        case .value(let v): return .expression(Self.constant(try Self.plain(v)))
        case .chain(let of): return try part(of)
        case .path(let of, let n):
            let e = try expression(of)
            // Of an object it is a variable of its own that is called so.
            if case .object = e._own { return .expression(adding(e, n)) }
            if case .variable = e._own { return .expression(adding(e, n)) }
            if n == "count" { return .expression(adding(e, "@count")) }
            if n == "isEmpty" { return .truth(Self.compare(adding(e, "@count"), .equalTo, Self.constant(0))) }
            return .expression(adding(e, n))
        case .bind(let of, let i, let yes, let no): return .expression(or(try bound(of, i, yes), try expression(no)))
        case .each(let f, let of, let i, let body):
            switch f {
            case "contains": return .truth(Self.compare(adding(try found(of, i, body), "@count"), .notEqualTo, Self.constant(0)))
            case "allSatisfy": return .truth(Self.compare(adding(try found(of, i, body, not: true), "@count"), .equalTo, Self.constant(0)))
            case "filter": return .expression(try found(of, i, body))
            case "flatMap": return .expression(try bound(of, i, body))
            default: throw No()
            }
        case .call("evaluate", let all):
            guard case .value(let v) = all[0], let p = v.flatMap(_bareValue) as? any _Saying else { throw No() }
            var inner = _Turned()
            inner.locals = locals
            for (i, x) in all.dropFirst().enumerated() { inner.names[i] = try expression(x) }
            defer { locals = inner.locals }
            return try inner.part(p._says)
        case .call(let f, let all): return try called(f, all)
        case .cast, .unsaid: throw No()
        }
    }
    private mutating func called(_ f: String, _ all: [_Asked]) throws -> Part {
        switch (f, all.count) {
        case ("!", 1): return .truth(NSCompoundPredicate(notPredicateWithSubpredicate: try predicate(all[0])))
        case ("-", 1): return .expression(NSExpression(.sum("*", try expression(all[0]), Self.constant(-1))))
        case ("unwrap", 1): return try part(all[0])
        case ("min", 1), ("max", 1): return .expression(adding(try expression(all[0]), "@\(f).self"))
        case ("?:", 3): return .expression(NSExpression(forConditional: try predicate(all[0]), trueExpression: try expression(all[1]), falseExpression: try expression(all[2])))
        case ("&&", 2): return .truth(NSCompoundPredicate(andPredicateWithSubpredicates: [try predicate(all[0]), try predicate(all[1])]))
        case ("||", 2): return .truth(NSCompoundPredicate(orPredicateWithSubpredicates: [try predicate(all[0]), try predicate(all[1])]))
        case ("contains", 2):
            let x = try expression(all[1])
            if case .call("..<", let ends) = all[0] { return .truth(NSCompoundPredicate(andPredicateWithSubpredicates: [Self.compare(x, .greaterThanOrEqualTo, try expression(ends[0])), Self.compare(x, .lessThan, try expression(ends[1]))])) }
            if case .call("...", let ends) = all[0] { return .truth(Self.compare(x, .between, NSExpression(forAggregate: [try expression(ends[0]), try expression(ends[1])]))) }
            if case .value(let v) = all[0], let r = v.flatMap(_bareValue) as? any _Ranging {
                let e = r._ends
                // Numbers from one end to the other are all written down.
                if e.from != nil, e.to != nil, e.closed { return .truth(Self.compare(x, .between, try expression(all[0]))) }
                let parts = [try e.from.map { Self.compare(x, .greaterThanOrEqualTo, Self.constant(try Self.plain($0))) }, try e.to.map { Self.compare(x, e.closed ? .lessThanOrEqualTo : .lessThan, Self.constant(try Self.plain($0))) }].compactMap { $0 }
                return .truth(parts.count == 1 ? parts[0] : NSCompoundPredicate(andPredicateWithSubpredicates: parts))
            }
            let of = try expression(all[0])
            return .truth(of.constantValue is [Any] ? Self.compare(x, .in, of) : Self.compare(of, .contains, x))
        case ("starts", 2): return .truth(Self.compare(try expression(all[0]), .beginsWith, try expression(all[1])))
        case ("localizedStandardContains", 2): return .truth(Self.compare(try expression(all[0]), .contains, try expression(all[1]), [.caseInsensitive, .diacriticInsensitive]))
        case ("caseInsensitiveCompare", 2), ("localizedCompare", 2):
            let (a, b) = (try expression(all[0]), try expression(all[1])), o: NSComparisonPredicate.Options = f == "localizedCompare" ? .init(rawValue: 8) : .caseInsensitive
            let other = NSExpression(forConditional: Self.compare(a, .lessThan, b, o), trueExpression: Self.constant(-1), falseExpression: Self.constant(1))
            return .expression(NSExpression(forConditional: Self.compare(a, .equalTo, b, o), trueExpression: Self.constant(0), falseExpression: other))
        case ("??", 2): return .expression(or(try expression(all[0]), try expression(all[1])))
        case ("+", 2), ("-", 2), ("*", 2), ("/", 2): return .expression(NSExpression(.sum(f, try expression(all[0]), try expression(all[1]))))
        default:
            guard all.count == 2, let how = ["==": NSComparisonPredicate.Operator.equalTo, "!=": .notEqualTo, "<": .lessThan, "<=": .lessThanOrEqualTo, ">": .greaterThan, ">=": .greaterThanOrEqualTo][f] else { throw No() }
            return .truth(Self.compare(try expression(all[0]), how, try expression(all[1])))
        }
    }
}

open class NSComparisonPredicate: NSPredicate, @unchecked Sendable {
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let caseInsensitive = Self(rawValue: 1), diacriticInsensitive = Self(rawValue: 2), normalized = Self(rawValue: 4) }
    @_foreign("NSComparisonPredicateModifier") public enum Modifier: UInt, Sendable { case direct, all, any }
    @_foreign("NSPredicateOperatorType") public enum Operator: UInt, Sendable { case lessThan, lessThanOrEqualTo, greaterThan, greaterThanOrEqualTo, equalTo, notEqualTo, matches, like, beginsWith, endsWith, `in`, customSelector, contains = 99, between }
    open var leftExpression: NSExpression { pair!.left }
    open var rightExpression: NSExpression { pair!.right }
    open var comparisonPredicateModifier: Modifier { pair!.modifier }
    open var predicateOperatorType: Operator { pair!.type }
    open var options: Options { pair!.options }
    /// What the left one is asked with the right one
    open var customSelector: Selector? { chosen }
    public convenience init(leftExpression l: NSExpression, rightExpression r: NSExpression, customSelector s: Selector) { self.init(leftExpression: l, rightExpression: r, modifier: .direct, type: .customSelector); chosen = s }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public init(leftExpression l: NSExpression, rightExpression r: NSExpression, modifier: Modifier, type: Operator, options: Options = []) {
        super.init((l, r, modifier, type, options), nil)
    }
    open override func evaluate(with object: Any?, substitutionVariables bound: [String: Any]?) -> Bool {
        let a = leftExpression.value(object, bound), b = rightExpression.value(object, bound), judge = _Judge(how: predicateOperatorType, options: options)
        if let customSelector { let r = a.flatMap { customSelector.send(to: $0 as AnyObject, b) }; return r as? Bool ?? (r as? NSNumber)?.boolValue ?? false }
        switch comparisonPredicateModifier {
        case .direct: return judge.holds(a, b)
        case .all: return (_Judge.list(a) ?? []).allSatisfy { judge.holds($0, b) }
        case .any: return (_Judge.list(a) ?? []).contains { judge.holds($0, b) }
        }
    }
    fileprivate override func _bound(_ v: [String: Any]) -> NSPredicate { NSComparisonPredicate(leftExpression: leftExpression._bound(v), rightExpression: rightExpression._bound(v), modifier: comparisonPredicateModifier, type: predicateOperatorType, options: options) }
    static let signs: [Operator: String] = [.lessThan: "<", .lessThanOrEqualTo: "<=", .greaterThan: ">", .greaterThanOrEqualTo: ">=", .equalTo: "==", .notEqualTo: "!=", .matches: "MATCHES", .like: "LIKE", .beginsWith: "BEGINSWITH", .endsWith: "ENDSWITH", .in: "IN", .contains: "CONTAINS", .between: "BETWEEN"]
    open override var predicateFormat: String {
        let marks = (options.contains(.caseInsensitive) ? "c" : "") + (options.contains(.diacriticInsensitive) ? "d" : "") + (options.contains(.normalized) ? "n" : "")
        let who = [Modifier.all: "ALL ", .any: "ANY "][comparisonPredicateModifier] ?? ""
        return "\(who)\(leftExpression) \(Self.signs[predicateOperatorType] ?? "?")\(marks.isEmpty ? "" : "[\(marks)]") \(rightExpression)"
    }
}

/// How two things compare.
struct _Judge {
    let how: NSComparisonPredicate.Operator, options: NSComparisonPredicate.Options
    static func number(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue ?? (v as? String).flatMap { Double($0) } }
    static func list(_ v: Any?) -> [Any]? {
        switch v {
        case let a as [Any]: a
        case let a as NSArray: a.map { $0 }
        case let s as NSSet: s.allObjects
        case let s as Set<AnyHashable>: s.map { $0.base }
        case let d as NSDictionary: d.allValues
        default: nil
        }
    }
    private func text(_ v: Any?) -> String? {
        guard var s = v as? String ?? (v as? NSNumber)?.stringValue else { return nil }
        if options.contains(.diacriticInsensitive) { s = s.folding(options: .diacriticInsensitive, locale: nil) }
        return options.contains(.caseInsensitive) ? s.lowercased() : s
    }
    private var ways: String.CompareOptions {
        var o: String.CompareOptions = options.contains(.caseInsensitive) ? .caseInsensitive : []
        if options.contains(.diacriticInsensitive) { o.insert(.diacriticInsensitive) }
        return o
    }
    /// Whether one is in the other, as NSString finds it
    private func has(_ a: Any?, _ b: Any?, _ o: String.CompareOptions = []) -> Bool {
        guard let x = a as? String ?? (a as? NSNumber)?.stringValue, let y = b as? String ?? (b as? NSNumber)?.stringValue, !y.isEmpty else { return false }
        return x.find(y, ways.union(o), from: x.startIndex, to: x.endIndex, loose: true) != nil
    }
    private func order(_ a: Any?, _ b: Any?) -> Int? {
        if let x = a as? String, let y = b as? String {
            // Every letter as it is written; and where neither case nor marks count, full width doesn't either.
            if options.isDisjoint(with: [.caseInsensitive, .diacriticInsensitive]) { if x.utf8.elementsEqual(y.utf8) { return 0 } else { return x < y ? -1 : 1 } }
            if ways.rawValue.nonzeroBitCount == 2 { let (x, y) = (folded(x, ways.union(.widthInsensitive)).unmarked, folded(y, ways.union(.widthInsensitive)).unmarked); return x == y ? 0 : x < y ? -1 : 1 }
            let (x, y) = (text(x)!, text(y)!); return x == y ? 0 : x < y ? -1 : 1
        }
        if let x = a as? Date, let y = b as? Date { return x == y ? 0 : x < y ? -1 : 1 }
        if a is NSNumber || b is NSNumber, let x = Self.number(a), let y = Self.number(b) { return x == y ? 0 : x < y ? -1 : 1 }
        return nil
    }
    private func same(_ a: Any?, _ b: Any?) -> Bool {
        if a == nil || b == nil || a is NSNull || b is NSNull { return (a == nil || a is NSNull) && (b == nil || b is NSNull) }
        if let o = order(a, b) { return o == 0 }
        if let x = Self.list(a), let y = Self.list(b) { return x.count == y.count && zip(x, y).allSatisfy { same($0, $1) } }
        if let x = a as? AnyHashable, let y = b as? AnyHashable { return x == y }
        return (a as AnyObject) === (b as AnyObject)
    }
    func holds(_ a: Any?, _ b: Any?) -> Bool {
        switch how {
        case .equalTo: return same(a, b)
        case .notEqualTo: return !same(a, b)
        case .lessThan: return order(a, b).map { $0 < 0 } ?? false
        case .lessThanOrEqualTo: return order(a, b).map { $0 <= 0 } ?? false
        case .greaterThan: return order(a, b).map { $0 > 0 } ?? false
        case .greaterThanOrEqualTo: return order(a, b).map { $0 >= 0 } ?? false
        case .between: return Self.list(b).map { $0.count == 2 && (order(a, $0[0]) ?? -1) >= 0 && (order(a, $0[1]) ?? 1) <= 0 } ?? false
        case .in:
            if let all = Self.list(b) { return all.contains { same(a, $0) } }
            return has(b, a)
        case .contains:
            if let all = Self.list(a) { return all.contains { same($0, b) } }
            return has(a, b)
        case .beginsWith: return has(a, b, .anchored)
        case .endsWith: return has(a, b, [.anchored, .backwards])
        case .like, .matches:
            guard var x = a as? String, var p = b as? String else { return false }
            if how == .like, ways.rawValue.nonzeroBitCount == 2 { (x, p) = (folded(x, ways).precomposedStringWithCompatibilityMapping, folded(p, ways).precomposedStringWithCompatibilityMapping) }
            if how == .like { p = p.map { $0 == "*" ? "(?s:.*)" : $0 == "?" ? "(?s:.)" : NSRegularExpression.escapedPattern(for: String($0)) }.joined() }
            let s = options.contains(.diacriticInsensitive) ? x.folding(options: .diacriticInsensitive, locale: nil) : x
            guard let r = try? NSRegularExpression(pattern: "(?:\(p))\\z", options: options.contains(.caseInsensitive) ? .caseInsensitive : []) else { fatalError("Can't do regex matching, reason: (Can't open pattern \(p))") }
            return r.firstMatch(in: s, options: .anchored, range: NSRange(location: 0, length: s.utf16.count)) != nil
        case .customSelector: return false
        }
    }
}

/// Reads a condition.
struct _Reader {
    private enum Word: Equatable { case name(String), text(String), number(Double, Bool), sign(String), hole(String), variable(String), end }
    private var words: [Word] = [], at = 0, given: [Any], used = 0
    private let whole: String
    init(_ s: String, _ g: [Any]) { (whole, given) = (s, solids(g)); split() }
    /// What C's list has for the holes, each as its letters say
    static func given(_ s: String, _ list: CVaListPointer) -> [Any] {
        guard let at = UnsafePointer<UInt64>(bitPattern: list._address) else { return [] }
        return _Reader(s, []).words.compactMap { w -> String? in if case .hole(let h) = w { h } else { nil } }.enumerated().map { i, h in
            let bits = at[i], wide = h.contains { "lqztj".contains($0) }
            switch h.last! {
            case "@", "K": return UnsafeRawPointer(bitPattern: UInt(bits)).map { Unmanaged<NSObject>.fromOpaque($0).takeUnretainedValue() } ?? NSNull()
            case "d", "i", "D": return wide ? NSNumber(value: Int64(bitPattern: bits)) : NSNumber(value: Int32(truncatingIfNeeded: bits))
            case "f", "F", "e", "E", "g", "G", "a", "A": return NSNumber(value: Double(bitPattern: bits))
            default: return wide ? NSNumber(value: bits) : NSNumber(value: UInt32(truncatingIfNeeded: bits))
            }
        }
    }
    private func wrong() -> Never { _raise(.invalidArgumentException, "Unable to parse the format string \"\(whole)\"") }
    private mutating func split() {
        let c = Array(whole)
        var i = 0
        func isName(_ x: Character) -> Bool { x.isLetter || x.isNumber || x == "_" }
        while i < c.count {
            let x = c[i]
            if x.isWhitespace { i += 1; continue }
            if x == "\"" || x == "'" {
                var s = ""
                i += 1
                while i < c.count, c[i] != x {
                    if c[i] == "\\", i + 1 < c.count { i += 1; s.append(["n": "\n", "t": "\t", "r": "\r"][c[i]] ?? c[i]) } else { s.append(c[i]) }
                    i += 1
                }
                if i == c.count { wrong() }
                i += 1
                words.append(.text(s))
            } else if x.isNumber {
                var s = ""
                while i < c.count, c[i].isNumber || c[i] == "." || c[i] == "e" || c[i] == "E" || ((c[i] == "-" || c[i] == "+") && (s.last == "e" || s.last == "E")) { s.append(c[i]); i += 1 }
                guard let v = Double(s) else { wrong() }
                words.append(.number(v, !s.contains { ".eE".contains($0) }))
            } else if x == "%" {
                var s = ""
                i += 1
                while i < c.count, "lhqztj0123456789.".contains(c[i]) { s.append(c[i]); i += 1 }
                if i == c.count { wrong() }
                s.append(c[i])
                i += 1
                words.append(.hole(s))
            } else if x == "$" {
                var s = ""
                i += 1
                while i < c.count, isName(c[i]) { s.append(c[i]); i += 1 }
                words.append(.variable(s))
            } else if isName(x) || x == "@" || x == "#" {
                // A name after `#` is no word of the language.
                var s = x == "#" ? "" : String(x)
                i += 1
                while i < c.count, isName(c[i]) { s.append(c[i]); i += 1 }
                words.append(.name(x == "#" ? "\u{0}" + s : s))
            } else {
                let two = i + 1 < c.count ? String(c[i...i + 1]) : ""
                if ["==", "!=", "<>", "<=", "=<", ">=", "=>", "&&", "||", "**", ":="].contains(two) { words.append(.sign(two)); i += 2 } else { words.append(.sign(String(x))); i += 1 }
            }
        }
        words.append(.end)
    }
    private func isWord(_ s: String) -> Bool { if case .name(let n) = words[at] { return n.uppercased() == s }; return false }
    private mutating func take(word s: String) -> Bool { if isWord(s) { at += 1; return true }; return false }
    private mutating func take(_ s: String) -> Bool { if words[at] == .sign(s) { at += 1; return true }; return false }
    mutating func end() { if words[at] != .end { wrong() } }

    mutating func any() -> NSPredicate {
        var all = [both()]
        while take(word: "OR") || take("||") { all.append(both()) }
        return all.count == 1 ? all[0] : NSCompoundPredicate(orPredicateWithSubpredicates: all)
    }
    private mutating func both() -> NSPredicate {
        var all = [one()]
        while take(word: "AND") || take("&&") { all.append(one()) }
        return all.count == 1 ? all[0] : NSCompoundPredicate(andPredicateWithSubpredicates: all)
    }
    private mutating func one() -> NSPredicate {
        if take(word: "NOT") || take("!") { return NSCompoundPredicate(notPredicateWithSubpredicate: one()) }
        if take(word: "TRUEPREDICATE") { return NSPredicate(value: true) }
        if take(word: "FALSEPREDICATE") { return NSPredicate(value: false) }
        if case .hole("@") = words[at], used < given.count, let p = given[used] as? NSPredicate { at += 1; used += 1; return p }
        if words[at] == .sign("(") {
            // A condition, or a sum that is compared with something
            var deep = 0, j = at, isSum = false
            repeat {
                if words[j] == .sign("(") { deep += 1 } else if words[j] == .sign(")") { deep -= 1 } else if words[j] == .end { wrong() }
                j += 1
            } while deep > 0
            switch words[j] {
            case .sign(let s): isSum = !["&&", "||", ")", ","].contains(s)
            case .name(let n): isSum = !["AND", "OR"].contains(n.uppercased())
            default: break
            }
            if !isSum { at += 1; let p = any(); if !take(")") { wrong() }; return p }
        }
        return comparison()
    }
    private mutating func comparison() -> NSPredicate {
        var modifier = NSComparisonPredicate.Modifier.direct, none = false
        if take(word: "ANY") || take(word: "SOME") { modifier = .any } else if take(word: "ALL") { modifier = .all } else if take(word: "NONE") { (modifier, none) = (.any, true) }
        let left = sums(), how: NSComparisonPredicate.Operator
        switch words[at] {
        case .sign(let s):
            guard let h: NSComparisonPredicate.Operator = ["=": .equalTo, "==": .equalTo, "!=": .notEqualTo, "<>": .notEqualTo, "<": .lessThan, "<=": .lessThanOrEqualTo, "=<": .lessThanOrEqualTo, ">": .greaterThan, ">=": .greaterThanOrEqualTo, "=>": .greaterThanOrEqualTo][s] else { wrong() }
            how = h
        case .name(let n):
            guard let h: NSComparisonPredicate.Operator = ["BEGINSWITH": .beginsWith, "ENDSWITH": .endsWith, "CONTAINS": .contains, "LIKE": .like, "MATCHES": .matches, "IN": .in, "BETWEEN": .between][n.uppercased()] else { wrong() }
            how = h
        default: wrong()
        }
        at += 1
        var options: NSComparisonPredicate.Options = []
        if words[at] == .sign("["), case .name(let marks) = words[at + 1], words[at + 2] == .sign("]") {
            if marks.contains("c") { options.insert(.caseInsensitive) }
            if marks.contains("d") { options.insert(.diacriticInsensitive) }
            if marks.contains("n") { options.insert(.normalized) }
            at += 3
        }
        let p = NSComparisonPredicate(leftExpression: left, rightExpression: sums(), modifier: modifier, type: how, options: options)
        return none ? NSCompoundPredicate(notPredicateWithSubpredicate: p) : p
    }
    mutating func sums() -> NSExpression {
        var e = products()
        while true {
            if take("+") { e = NSExpression(.sum("+", e, products())) } else if take("-") { e = NSExpression(.sum("-", e, products())) } else { return e }
        }
    }
    private mutating func products() -> NSExpression {
        var e = powers()
        while true {
            if take("*") { e = NSExpression(.sum("*", e, powers())) } else if take("/") { e = NSExpression(.sum("/", e, powers())) } else { return e }
        }
    }
    private mutating func powers() -> NSExpression { let e = member(); return take("**") ? NSExpression(.sum("**", e, powers())) : e }
    /// Something, and what is asked of it: `a.b[2].c`
    private mutating func member() -> NSExpression {
        var e = thing()
        while true {
            if take(".") {
                let more: String
                switch words[at] {
                case .name(let n) where NSExpression.places.contains(n.uppercased()): at += 1; e = NSExpression(.dot(e, n.uppercased())); continue
                case .name(let n): more = n.replacingOccurrences(of: "\u{0}", with: "")
                case .hole("K"): more = next() as? String ?? ""
                default: wrong()
                }
                at += 1
                switch e._own {
                case .path(let of, let p): e = NSExpression(.path(of, p + "." + more))
                case .object: e = NSExpression(.path(nil, more))
                default: e = NSExpression(.path(e, more))
                }
            } else if words[at] == .sign("["), case .path = e._own {
                at += 1
                let i: NSExpression
                i = sums()
                if !take("]") { wrong() }
                e = NSExpression(.item(e, i))
            } else { return e }
        }
    }
    private mutating func next() -> Any? {
        if used >= given.count { fatalError("Insufficient arguments for conversion characters specified in format string.") }
        used += 1
        return given[used - 1]
    }
    private mutating func thing() -> NSExpression {
        let word = words[at]
        at += 1
        switch word {
        case .text(let s): return NSExpression(.constant(s))
        case .number(let v, let isWhole): return NSExpression(.constant(isWhole && abs(v) < 1e15 ? Int(v) : v))
        case .variable(let v): return NSExpression(.variable(v))
        case .hole("K"): return NSExpression(.path(nil, next() as? String ?? ""))
        case .hole: let v = next(); return v as? NSExpression ?? NSExpression(.constant(v))
        case .sign("-"):
            if case .number(let v, let isWhole) = words[at] { at += 1; return NSExpression(.constant(isWhole && v < 1e15 ? -Int(v) : -v)) }
            return NSExpression(.sum("-", NSExpression(.constant(0)), member()))
        case .sign("("): let e = sums(); if !take(")") { wrong() }; return e
        case .sign("{"):
            var all: [NSExpression] = []
            while !take("}") { all.append(sums()); if !take(","), words[at] != .sign("}") { wrong() } }
            return NSExpression(.list(all))
        case .name(let n):
            switch n.uppercased() {
            case "SELF": return NSExpression(.object)
            case "TRUE", "YES": return NSExpression(.constant(true))
            case "FALSE", "NO": return NSExpression(.constant(false))
            case "NIL", "NULL": return NSExpression(.constant(nil))
            default: break
            }
            // `sum:(x)` is the same as `sum(x)`.
            if words[at] == .sign(":"), words[at + 1] == .sign("(") { at += 1 }
            if words[at] == .sign("(") {
                at += 1
                if n.uppercased() == "SUBQUERY" {
                    let of = sums()
                    guard take(","), case .variable(let v) = words[at] else { wrong() }
                    at += 1
                    guard take(",") else { wrong() }
                    let p = any()
                    if !take(")") { wrong() }
                    return NSExpression(.sub(of, v, p))
                }
                if n.uppercased() == "TERNARY" {
                    let p = any()
                    guard take(",") else { wrong() }
                    let a = sums()
                    guard take(",") else { wrong() }
                    let b = sums()
                    if !take(")") { wrong() }
                    return NSExpression(.either(p, a, b))
                }
                var all: [NSExpression] = []
                while !take(")") { all.append(sums()); if !take(","), words[at] != .sign(")") { wrong() } }
                return NSExpression(.called(n, all))
            }
            if NSExpression.places.contains(n.uppercased()) { return NSExpression(.word(n.uppercased())) }
            if NSExpression.taken.contains(n.uppercased()) { wrong() }
            return NSExpression(.path(nil, n.replacingOccurrences(of: "\u{0}", with: "")))
        default: wrong()
        }
    }
}

extension NSArray { public func filtered(using p: NSPredicate) -> [Any] { self.filter { p.evaluate(with: $0) } } }
extension NSMutableArray { public func filter(using p: NSPredicate) { let left = filtered(using: p); removeAllObjects(); addObjects(from: left) } }
extension NSSet { public func filtered(using p: NSPredicate) -> Set<AnyHashable> { Set(allObjects.filter { p.evaluate(with: $0) }.compactMap { $0 as? AnyHashable }) } }
