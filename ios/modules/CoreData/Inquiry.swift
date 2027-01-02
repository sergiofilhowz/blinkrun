// What a `#Predicate` says, asked of rows: here nothing is equal to nothing, as in Swift, and no answer is "unknown" as in a database.

/// A predicate that no store can be asked
public struct _Unsupported: Error { public let what: String; public var why: String? = nil }

public protocol _Maybe { static var inner: Any.Type { get } }
extension Optional: _Maybe { public static var inner: Any.Type { Wrapped.self } }
@_native("rt.type_count") private func count(_ t: Any.Type) -> Int
@_native("rt.type_part") private func part(_ t: Any.Type, _ i: Int) -> Any.Type
@_native("rt.type_label") private func label(_ t: Any.Type, _ i: Int) -> String
private func raw<R: RawRepresentable>(_: R.Type) -> Any.Type { R.RawValue.self }

final class _Inquiry {
    enum At { case who(_Who), kept(_Kept), many([_Kept]), whos([_Who]), range(any _Ranging), between(_Kept, _Kept) }
    /// What is known of a part before it is asked
    /// `made`: a struct or an enum of the app's, kept as a whole
    enum Kind { case one(NSEntityDescription), some(NSEntityDescription), value(NSAttributeType), list, made(Any.Type) }
    final class Slots { var all: [At]; init(_ n: Int) { all = Array(repeating: .kept(.none), count: n) } }
    typealias Read = (Slots) -> At
    private let q: _Question
    private var kinds: [Int: Kind] = [:], most = 0
    init(_ q: _Question) { self.q = q }

    func test(_ a: _Asked, _ e: NSEntityDescription) throws -> (_Who) -> Bool {
        kinds[0] = .one(e)
        let (r, _) = try part(a), slots = Slots(most + 1)
        return { slots.all[0] = .who($0); return Self.isTrue(r(slots)) }
    }
    private static func isTrue(_ a: At) -> Bool { if case .kept(.whole(let n)) = a { return n != 0 }; return false }
    private static func truth(_ b: Bool) -> At { .kept(.whole(b ? 1 : 0)) }
    private static func key(_ a: At) -> _Kept { switch a { case .who(let w): w.key; case .kept(let k): k; default: .none } }
    private static func list(_ a: At) -> [_Kept] { switch a { case .many(let m): m; case .whos(let w): w.map(\.key); case .kept(.any(let t)): plain(t.value).map(list) ?? []; default: [] } }
    private static func isNone(_ a: At) -> Bool { if case .kept(let k) = a { return k.isNone }; return false }

    /// What was given to it from outside
    private static func plain(_ v: Any?) -> At? {
        switch v.flatMap(_bareValue) {
        case nil: return .kept(.none)
        case let s as String: return .kept(.text(s))
        case let r as any _Ranging: return .range(r)
        case let a as [Any]: return .many(a.map { _Kept(loose: $0) })
        case let s as Set<AnyHashable>: return .many(s.map { _Kept(loose: $0.base) })
        case let v?: return .kept(_Kept(loose: v))
        }
    }
    /// Whether a store can be told of it
    private static func check(_ v: Any) throws {
        if v is any _Ranging || v is NSNumber || v is NSManagedObjectID || v is any _Keyed || v is any RawRepresentable || v is Character { return }
        if let a = v as? [Any] { if let x = a.first.flatMap(_bareValue) { try check(x) }; return }
        if let s = v as? Set<AnyHashable> { if let x = s.first { try check(x.base) }; return }
        switch v { case is String, is Date, is Data, is UUID, is URL, is Decimal: return; default: break }
        throw _Unsupported(what: "\(v)", why: "Captured/constant values of type '\(type(of: v))' are not supported")
    }
    /// What is kept in a variable of this type
    private static func kind(_ t: Any.Type) -> Kind {
        let t = (t as? any _Maybe.Type)?.inner ?? t
        switch t {
        case is String.Type: return .value(.stringAttributeType)
        case is Bool.Type: return .value(.booleanAttributeType)
        case is any FixedWidthInteger.Type: return .value(.integer64AttributeType)
        case is Double.Type, is Float.Type, is CGFloat.Type: return .value(.doubleAttributeType)
        case is Date.Type: return .value(.dateAttributeType)
        case is Data.Type, is UUID.Type, is URL.Type, is Decimal.Type: return .value(.undefinedAttributeType)
        default: return .made(t)
        }
    }
    private static func isWhole(_ a: _Asked, _ k: Kind) -> Bool {
        if case .value(let v) = a { return v.flatMap(_bareValue) is any FixedWidthInteger }
        if case .value(let t) = k { return [.integer16AttributeType, .integer32AttributeType, .integer64AttributeType].contains(t) }
        return false
    }
    /// The path as Core Data's texts have it
    private static func dotted(_ a: _Asked) -> String { switch a { case .path(.input, let n): n; case .path(let of, let n): "\(dotted(of)).\(n)"; case .chain(let of): dotted(of); default: "\(a)" } }
    private static func same(_ a: At, _ b: At) -> Bool {
        switch (a, b) {
        case (.many, _), (.whos, _), (_, .many), (_, .whos): let x = list(a), y = list(b); return x.count == y.count && (x == y || Set(x) == Set(y))
        default: let x = key(a), y = key(b); return x.isNone || y.isNone ? x.isNone && y.isNone : _Kept.equal(x, y)
        }
    }
    private static func isIn(_ k: _Kept, _ r: any _Ranging) -> Bool {
        let e = r._ends
        if let f = e.from, (_Kept.order(k, _Kept(loose: f)) ?? -1) < 0 { return false }
        if let t = e.to { let o = _Kept.order(k, _Kept(loose: t)) ?? 1; return e.closed ? o <= 0 : o < 0 }
        return true
    }

    private func part(_ a: _Asked) throws -> (Read, Kind) {
        switch a {
        case .input(let i): most = max(most, i); return ({ $0.all[i] }, kinds[i] ?? .list)
        case .value(let v): if let v = v.flatMap(_bareValue) { try Self.check(v) }; let x = Self.plain(v)!; return ({ _ in x }, .list)
        case .chain(let a): return try part(a)
        case .path(let of, let name): return try path(of, name, a)
        case .call(let f, let all): return try call(f, all, a)
        case .each(let f, let of, let i, let body):
            if f == "flatMap" { return try part(.bind(of, i, body, .value(nil))) }
            let (r, k) = try part(of)
            if case .some(let e) = k { kinds[i] = .one(e) } else { kinds[i] = .list }
            most = max(most, i)
            let (t, _) = try part(body)
            func each(_ s: Slots) -> [At] { switch r(s) { case .whos(let w): w.map { .who($0) }; case let m: Self.list(m).map { .kept($0) } } }
            func holds(_ s: Slots, _ x: At) -> Bool { s.all[i] = x; return Self.isTrue(t(s)) }
            switch f {
            case "contains": return ({ s in Self.truth(each(s).contains { holds(s, $0) }) }, .value(.booleanAttributeType))
            case "allSatisfy": return ({ s in Self.truth(each(s).allSatisfy { holds(s, $0) }) }, .value(.booleanAttributeType))
            case "filter": return ({ s in
                if case .whos(let w) = r(s) { return .whos(w.filter { holds(s, .who($0)) }) }
                return .many(Self.list(r(s)).filter { holds(s, .kept($0)) })
            }, k)
            default: throw _Unsupported(what: "\(a)")
            }
        case .bind(let v, let i, let yes, let no):
            let (r, k) = try part(v)
            kinds[i] = k; most = max(most, i)
            let (y, kind) = try part(yes), (n, _) = try part(no)
            return ({ s in let x = r(s); if Self.isNone(x) { return n(s) }; s.all[i] = x; return y(s) }, kind)
        case .cast(let of, let type, let how):
            guard let t = type as? AnyClass else { throw _Unsupported(what: "\(a)") }
            let (r, k) = try part(of)
            func fits(_ x: At) -> Bool { if case .who(let w) = x { return w.entity._isOf(t) }; return false }
            if how == 3 { return ({ Self.truth(fits(r($0))) }, .value(.booleanAttributeType)) }
            var kind = k
            if case .one(let e) = k, let below = e._family.first(where: { $0._stands(for: t) }) { kind = .one(below) }
            return ({ let x = r($0); return fits(x) ? x : .kept(.none) }, kind)
        case .unsaid(let s): throw _Unsupported(what: s)
        }
    }
    private func path(_ of: _Asked, _ name: String, _ whole: _Asked) throws -> (Read, Kind) {
        let (r, k) = try part(of)
        // A column that is one value has nothing to count.
        if case .value(.transformableAttributeType) = k, name == "count" || name == "isEmpty" { _raise(.invalidArgumentException, "Invalid keypath (request for aggregate operation on a toOne-only keypath): \(Self.dotted(of))") }
        switch (k, name) {
        case (.made(let t as any RawRepresentable.Type), "rawValue"):
            return ({ if case .kept(.any(let v)) = r($0), let v = v.value as? any RawRepresentable { return .kept(_Kept(loose: v.rawValue)) }; return .kept(.none) }, Self.kind(raw(t)))
        case (.made(let t), _):
            guard let i = (0..<count(t)).first(where: { label(t, $0) == name }) else { throw _Unsupported(what: "\(whole)") }
            return ({ if case .kept(.any(let v)) = r($0) { return .kept(_Kept(loose: _bareValue(_reflectChild(v.value, i)))) }; return .kept(.none) }, Self.kind(part(t, i)))
        case (.some, "count"), (.list, "count"): return ({ .kept(.whole(Int64(Self.list(r($0)).count))) }, .value(.integer64AttributeType))
        case (.some, "isEmpty"): return ({ if case .whos(let w) = r($0) { return Self.truth(w.isEmpty) }; return Self.truth(true) }, .value(.booleanAttributeType))
        case (.value, "isEmpty"), (.list, "isEmpty"): return ({ let x = r($0); if case .kept(.text(let s)) = x { return Self.truth(s.isEmpty) }; return Self.isNone(x) ? x : Self.truth(Self.list(x).isEmpty) }, .value(.booleanAttributeType))
        case (.value(.stringAttributeType), "count"): return ({ let x = r($0); if case .kept(.text(let s)) = x { return .kept(.whole(Int64(s.count))) }; return .kept(.none) }, .value(.integer64AttributeType))
        case (.value, "count"): return ({ .kept(.whole(Int64(Self.list(r($0)).count))) }, .value(.integer64AttributeType))
        case (.one(let e), _):
            guard let i = e._place(name) else {
                if ["persistentModelID", "objectID", "id", "self"].contains(name) { return ({ .kept(Self.key(r($0))) }, .value(.objectIDAttributeType)) }
                throw _Unsupported(what: "\(whole)")
            }
            let q = q
            guard let l = e._all[i] as? NSRelationshipDescription else {
                return ({ if case .who(let w) = r($0) { return .kept(q.value(w, i)) }; return .kept(.none) }, { let a = e._all[i] as? NSAttributeDescription; return a?._whole.map { .made($0) } ?? .value(a?.attributeType ?? .undefinedAttributeType) }())
            }
            guard let to = l.destinationEntity else { throw _Unsupported(what: "\(whole)") }
            if l.isToMany { return ({ if case .who(let w) = r($0) { return .whos(q.many(w, i)) }; return .whos([]) }, .some(to)) }
            return ({ if case .who(let w) = r($0), let o = q.one(w, i) { return .who(o) }; return .kept(.none) }, .one(to))
        default: throw _Unsupported(what: "\(whole)")
        }
    }
    private func call(_ f: String, _ all: [_Asked], _ whole: _Asked) throws -> (Read, Kind) {
        let truth = Kind.value(.booleanAttributeType)
        if f == "evaluate" {
            guard case .value(let v) = all[0], let p = v.flatMap(_bareValue) as? any _Saying else { throw _Unsupported(what: "\(whole)") }
            let inner = _Inquiry(q), given = try all.dropFirst().map { try part($0) }
            for (i, g) in given.enumerated() { inner.kinds[i] = g.1 }
            inner.most = given.count
            let (r, k) = try inner.part(p._says), slots = Slots(inner.most + 1)
            return ({ s in for (i, g) in given.enumerated() { slots.all[i] = g.0(s) }; return r(slots) }, k)
        }
        let parts = try all.map { try part($0) }, a = parts[0].0
        func number(_ whole: @escaping (Int64, Int64) -> Int64, _ real: @escaping (Double, Double) -> Double) -> Read {
            let b = parts[1].0
            return { s in
                let x = Self.key(a(s)), y = Self.key(b(s))
                if case .whole(let m) = x, case .whole(let n) = y { return .kept(.whole(whole(m, n))) }
                if case .text(let m) = x, case .text(let n) = y { return .kept(.text(m + n)) }
                guard let m = x.number, let n = y.number else { return .kept(.none) }
                return .kept(.real(real(m, n)))
            }
        }
        func order(_ f: @escaping (Int) -> Bool) -> Read { let b = parts[1].0; return { s in Self.truth(_Kept.order(Self.key(a(s)), Self.key(b(s))).map(f) ?? false) } }
        func text(_ f: @escaping (String, String) -> At) -> Read { let b = parts[1].0; return { s in if case .kept(.text(let x)) = a(s), case .kept(.text(let y)) = b(s) { return f(x, y) }; return .kept(.none) } }
        if parts.count == 2 {
            let b = parts[1].0
            switch f {
            case "==": return ({ Self.truth(Self.same(a($0), b($0))) }, truth)
            case "!=": return ({ Self.truth(!Self.same(a($0), b($0))) }, truth)
            case "&&": return ({ Self.truth(Self.isTrue(a($0)) && Self.isTrue(b($0))) }, truth)
            case "||": return ({ Self.truth(Self.isTrue(a($0)) || Self.isTrue(b($0))) }, truth)
            case "<": return (order { $0 < 0 }, truth)
            case "<=": return (order { $0 <= 0 }, truth)
            case ">": return (order { $0 > 0 }, truth)
            case ">=": return (order { $0 >= 0 }, truth)
            case "+": return (number({ $0 &+ $1 }, +), parts[0].1)
            case "-": return (number({ $0 &- $1 }, -), parts[0].1)
            case "*": return (number({ $0 &* $1 }, *), parts[0].1)
            case "/" where Self.isWhole(all[0], parts[0].1) || Self.isWhole(all[1], parts[1].1): throw _Unsupported(what: "\(whole)", why: "The 'Foundation.PredicateExpressions.IntDivision' operator is not supported")
            case "/": return (number({ $1 == 0 ? 0 : $0 / $1 }, /), parts[0].1)
            case "%": return (number({ $1 == 0 ? 0 : $0 % $1 }) { $0.truncatingRemainder(dividingBy: $1) }, parts[0].1)
            case "??": return ({ let x = a($0); return Self.isNone(x) ? b($0) : x }, parts[0].1)
            case "...": return ({ .between(Self.key(a($0)), Self.key(b($0))) }, .list)
            case "..<":
                print("CoreData: a #Predicate that makes a half-open range ends the app on iOS when a store is asked. Say `x >= a && x < b` instead of `(a..<b).contains(x)`")
                _raise(.invalidArgumentException, "-[__NSCFNumber constantValue]: unrecognized selector sent to instance 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))")
            // As in a database, nothing has the empty text in it.
            case "contains":
                // Apple's takes the bytes of the first row that has some for a text, and ends without a word.
                if case .value(.transformableAttributeType) = parts[0].1 {
                    let what = "\(all[0])"
                    return ({ if Self.isNone(a($0)) { return .kept(.none) }; fatalError("A #Predicate that looks into a collection of plain values (\(what)) ends the app on iOS when a store is asked. Keep them as models of their own, or look through what was fetched") }, truth)
                }
                // All numbers from one end to the other are told to the store, which takes two.
                if case .value(let v) = all[0], let c = v.flatMap(_bareValue) as? any Collection, c is any _Ranging, c.count != 2 {
                    _raise(.invalidArgumentException, "Unimplemented SQL generation for predicate : (\(Self.dotted(all[1])) BETWEEN {\(c.prefix(1000).map { "\($0)" }.joined(separator: ", "))})")
                }
                if case .value(let v) = all[0], let m = Self.plain(v), case .many(let list) = m {
                    // Whole and broken numbers may be equal without being in one place of a set.
                    let set = Set(list), mixed = list.contains { if case .whole = $0 { return false }; if case .text = $0 { return false }; if case .pair = $0 { return false }; return true }
                    return ({ let k = Self.key(b($0)); return Self.truth(mixed ? list.contains { Self.same(.kept($0), .kept(k)) } : set.contains(k)) }, truth)
                }
                return ({ s in
                    let x = a(s), y = b(s)
                    if case .between(let from, let to) = x { let k = Self.key(y); return Self.truth((_Kept.order(k, from) ?? -1) >= 0 && (_Kept.order(k, to) ?? 1) <= 0) }
                    if case .range(let r) = x { return Self.truth(Self.isIn(Self.key(y), r)) }
                    if case .kept(.text(let t)) = x { if case .kept(.text(let u)) = y { return Self.truth(!u.isEmpty && t.contains(u)) }; return Self.truth(false) }
                    if Self.isNone(x) { return x }
                    let k = Self.key(y)
                    return Self.truth(Self.list(x).contains { _Kept.equal($0, k) })
                }, truth)
            case "starts": return (text { Self.truth($0.hasPrefix($1)) }, truth)
            case "localizedStandardContains": return (text { Self.truth(!$1.isEmpty && $0.localizedStandardContains($1)) }, truth)
            case "caseInsensitiveCompare": return (text { .kept(.whole(Int64($0.caseInsensitiveCompare($1).rawValue))) }, .value(.integer64AttributeType))
            case "localizedCompare": return (text { .kept(.whole(Int64($0.localizedCompare($1).rawValue))) }, .value(.integer64AttributeType))
            default: break
            }
        }
        switch (f, parts.count) {
        case ("!", 1): return ({ Self.truth(!Self.isTrue(a($0))) }, truth)
        case ("unwrap", 1): return parts[0]
        case ("-", 1): return ({ switch Self.key(a($0)) { case .whole(let n): .kept(.whole(-n)); case let k: .kept(k.number.map { .real(-$0) } ?? .none) } }, parts[0].1)
        case ("?:", 3): let y = parts[1].0, n = parts[2].0; return ({ Self.isTrue(a($0)) ? y($0) : n($0) }, parts[1].1)
        case ("min", 1): return ({ .kept(Self.list(a($0)).min { _Kept.rank($0, $1) < 0 } ?? .none) }, .list)
        case ("max", 1): return ({ .kept(Self.list(a($0)).max { _Kept.rank($0, $1) < 0 } ?? .none) }, .list)
        default: throw _Unsupported(what: "\(whole)")
        }
    }
}
