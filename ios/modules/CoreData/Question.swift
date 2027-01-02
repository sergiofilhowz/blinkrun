// A condition, asked of rows as they lie in the store: no object is made for what doesn't fit. Names are looked up once, and what is
// compared with a constant is compared in the form that rows have it.

/// A row of a store, or an object that has changed since
enum _Who {
    case row(_Row, NSPersistentStore), object(NSManagedObject)
    var entity: NSEntityDescription { switch self { case .row(let r, let s): s._entities[Int(r.entity)]!; case .object(let o): o.entity } }
    var key: _Kept {
        switch self {
        case .row(let r, let s): .key(_Key(table: s._base + s._shelf!.sorts[Int(r.entity)].root, pk: r.pk))
        case .object(let o): .key(o._id._key)
        }
    }
}
enum _Got { case one(_Kept), many([_Kept]), whos([_Who]) }

extension _Kept {
    static func key(_ k: _Key) -> _Kept { .pair(UInt64(bitPattern: Int64(k.table)), UInt64(bitPattern: k.pk)) }
    /// Whatever a condition is asked to compare with
    public init(loose v: Any?) {
        switch v {
        case nil, is NSNull: self = .none
        case let s as String: self = .text(s)
        case let n as NSDecimalNumber: self = .any(_Thing(n))
        case let d as Decimal: self = .any(_Thing(NSDecimalNumber(decimal: d)))
        case let d as Date: self = .real(d.timeIntervalSinceReferenceDate)
        case let n as NSNumber: self = CFNumberIsFloat(n) ? .real(n.doubleValue) : .whole(n.int64Value)
        case let u as UUID: self = _Kept(u)
        case let d as Data: self = .blob(_Blob(d))
        case let o as NSManagedObject: self = .key(o._id._key)
        case let i as NSManagedObjectID: self = .key(i._key)
        case let k as any _Keyed: self = k._keptKey.map { .key($0._key) } ?? .none
        case let r as ComparisonResult: self = .whole(Int64(r.rawValue))
        default: self = _keyOf?(v!).map { .key($0._key) } ?? .any(_Thing(v!))
        }
    }
    var loose: Any? {
        switch self {
        case .whole(let n): NSNumber(value: n)
        case .real(let d): NSNumber(value: d)
        case .text(let s): s
        case .pair: uuid
        case .blob(let b): b.data
        case .any(let t): t.value
        default: nil
        }
    }
    var number: Double? {
        switch self {
        case .whole(let n): Double(n)
        case .real(let d): d
        case .any(let t): (t.value as? NSNumber)?.doubleValue
        case .text(let s): Double(s)
        default: nil
        }
    }
    /// Less, the same or more; nothing if they can't be compared
    static func order(_ a: _Kept, _ b: _Kept) -> Int? {
        switch (a, b) {
        case (.whole(let x), .whole(let y)): return x == y ? 0 : x < y ? -1 : 1
        case (.text(let x), .text(let y)): return x == y ? 0 : x < y ? -1 : 1
        case (.none, _), (_, .none), (.text, _), (_, .text): return nil
        case (.blob(let x), .blob(let y)): let a = x.data, b = y.data; return a == b ? 0 : a.lexicographicallyPrecedes(b) ? -1 : 1
        case (.any(let x), .any(let y)):
            if let m = x.value as? NSNumber, let n = y.value as? NSNumber { return m.compare(n).rawValue }
            if let m = x.value as? URL, let n = y.value as? URL { return m == n ? 0 : m.absoluteString < n.absoluteString ? -1 : 1 }
            return nil
        case (.any(let x), _): if let m = x.value as? NSNumber, let n = b.loose as? NSNumber { return m.compare(n).rawValue }; return nil
        case (_, .any(let y)): if let m = a.loose as? NSNumber, let n = y.value as? NSNumber { return m.compare(n).rawValue }; return nil
        default: if let x = a.number, let y = b.number { return x == y ? 0 : x < y ? -1 : 1 }; return nil
        }
    }
    /// The order in a sorted result, where nothing comes before something
    static func rank(_ a: _Kept, _ b: _Kept) -> Int {
        if a.isNone || b.isNone { return a.isNone && b.isNone ? 0 : a.isNone ? -1 : 1 }
        if case .pair(let x, let y) = a, case .pair(let z, let w) = b { return x == z && y == w ? 0 : (x.byteSwapped, y.byteSwapped) < (z.byteSwapped, w.byteSwapped) ? -1 : 1 }
        return order(a, b) ?? 0
    }
    static func equal(_ a: _Kept, _ b: _Kept) -> Bool {
        if let o = order(a, b) { return o == 0 }
        return same(a, b)
    }
}
/// The object that a model of SwiftData has
nonisolated(unsafe) public var _keyOf: ((Any) -> NSManagedObjectID?)?
/// What stands for an object without being one
public protocol _Keyed { var _keptKey: NSManagedObjectID? { get } }
func CFNumberIsFloat(_ n: NSNumber) -> Bool { let c = n.objCType.pointee; return c == 100 || c == 102 }

/// What a path of names leads to
struct _Path {
    enum Step { case one(Int), many(Int) }
    enum End { case value(Int), this, count, sums(String), entity }
    let steps: [Step], end: End, type: NSAttributeType, of: NSEntityDescription?, q: _Question
    var isMany: Bool { steps.contains { if case .many = $0 { return true }; return false } }
    var isObject: Bool { if case .this = end { return true }; return false }

    func read(_ w: _Who) -> _Got {
        if steps.isEmpty { return last(w) }
        var now = [w], many = false
        for s in steps {
            switch s {
            case .one(let i): if many { now = now.compactMap { q.one($0, i) } } else { guard let n = q.one(now[0], i) else { if case .count = end { return .one(.none) }; return .one(.none) }; now = [n] }
            case .many(let i): now = now.count == 1 ? q.many(now[0], i) : now.flatMap { q.many($0, i) }; many = true
            }
        }
        if !many { return last(now[0]) }
        switch end {
        case .count: return .one(.whole(Int64(now.count)))
        case .this: return .whos(now)
        case .value(let i): return .many(now.map { q.value($0, i) })
        case .entity: return .many(now.map { .text($0.entity.name ?? "") })
        case .sums: return .one(.none)
        }
    }
    private func last(_ w: _Who) -> _Got {
        switch end {
        case .value(let i): .one(q.value(w, i))
        case .this: .one(w.key)
        case .entity: .one(.text(w.entity.name ?? ""))
        case .count, .sums: .one(.none)
        }
    }
    func one(_ w: _Who) -> _Kept { if case .value(let i) = end, steps.isEmpty { return q.value(w, i) }; if case .one(let k) = read(w) { return k }; return .none }
}

final class _Question {
    let context: NSManagedObjectContext, store: NSPersistentStore?, shelf: _Shelf?
    typealias Test = (_Who) -> Int
    final class Box { var who: _Who? }
    typealias Bound = [String: (Box, NSEntityDescription)]
    struct Ask { let read: (_Who) -> _Got, type: NSAttributeType, fixed: _Got? }
    init(_ c: NSManagedObjectContext, _ s: NSPersistentStore?, _ f: _Shelf?) { (context, store, shelf) = (c, s, f) }

    // MARK: Who has what

    func value(_ w: _Who, _ i: Int) -> _Kept {
        switch w {
        case .row(let r, let s):
            switch r.values[i] {
            case .link(let l): return .key(_Key(table: s._base + s._shelf!.sorts[Int(l.entity)].root, pk: l.pk))
            case .blob(let b): if let a = s._entities[Int(r.entity)]?._all[i] as? NSAttributeDescription, a.attributeType == .transformableAttributeType { return _Turning.back(b.data, a) }; return .blob(b)
            case let v: return v
            }
        case .object(let o): if case .one(let x) = o._get(i) { return .key(x._id._key) }; return o._values[i]
        }
    }
    func one(_ w: _Who, _ i: Int) -> _Who? {
        switch w {
        case .row(let r, let s): if case .link(let l) = r.values[i] { return (shelf ?? context.shelf(s))?.row(l).map { .row($0, s) } }; return nil
        case .object(let o): return o._one(i).map { .object($0) }
        }
    }
    func many(_ w: _Who, _ i: Int) -> [_Who] {
        switch w {
        case .row(let r, let s):
            guard let f = shelf ?? context.shelf(s) else { return [] }
            if case .links(let all) = r.values[i] { return all.compactMap { f.row($0).map { .row($0, s) } } }
            guard let m = f.sorts[Int(r.entity)].many.first(where: { $0.place == i }) else { return [] }
            return f.back(m, to: r.pk).compactMap { f.row($0).map { .row($0, s) } }
        case .object(let o): return o._many(i).map { .object($0) }
        }
    }

    // MARK: What is asked for

    func path(_ words: [String], _ e: NSEntityDescription) -> _Path {
        var now = e, steps: [_Path.Step] = [], left = words[...]
        func wrong(_ w: String) -> Never { _raise(.invalidArgumentException, "keypath \(words.joined(separator: ".")) not found in entity \(e.name ?? "")") }
        while let w = left.popFirst() {
            if w == "self" || w == "SELF" || w == "objectID" { if left.isEmpty { break }; continue }
            if w == "@count" { return _Path(steps: steps, end: .count, type: .integer64AttributeType, of: nil, q: self) }
            if w == "entity" { return _Path(steps: steps, end: .entity, type: .stringAttributeType, of: nil, q: self) }
            guard let i = now._place(w) ?? now._family.lazy.compactMap({ $0._place(w) }).first else { wrong(w) }
            let p = now._place(w) != nil ? now._all[i] : now._family.first { $0._place(w) != nil }!._all[i]
            if let r = p as? NSRelationshipDescription { steps.append(r.isToMany ? .many(i) : .one(i)); now = r.destinationEntity ?? now; continue }
            return _Path(steps: steps, end: .value(i), type: (p as? NSAttributeDescription)?.attributeType ?? .undefinedAttributeType, of: nil, q: self)
        }
        return _Path(steps: steps, end: .this, type: .objectIDAttributeType, of: now, q: self)
    }
    private func fixed(_ k: _Kept, _ t: NSAttributeType = .undefinedAttributeType) -> Ask { let g = _Got.one(k); return Ask(read: { _ in g }, type: t, fixed: g) }
    private func list(_ v: Any) -> [Any]? {
        switch v {
        case let a as [Any]: a
        case let s as NSSet: s.allObjects
        case let s as NSOrderedSet: s.array
        case let a as NSArray: a.map { $0 }
        case let s as Set<AnyHashable>: s.map(\.base)
        default: nil
        }
    }
    func ask(_ x: NSExpression, _ e: NSEntityDescription, _ bound: Bound, _ like: NSAttributeType?) -> Ask {
        switch x._own {
        case .constant(let v):
            if let v, !(v is String), let all = list(v) { let g = _Got.many(all.map { _Kept(loose: $0) }); return Ask(read: { _ in g }, type: .undefinedAttributeType, fixed: g) }
            if let d = v as? NSEntityDescription { return fixed(.text(d.name ?? "")) }
            // A database makes a number of a text that is compared with one.
            if let s = v as? String, let like, like.rawValue >= 100, like.rawValue < 700, !(store?._isMemory ?? true), let n = Double(s) { return fixed(Int64(s).map { .whole($0) } ?? .real(n)) }
            return fixed(_Kept(loose: v))
        case .object: return Ask(read: { .one($0.key) }, type: .objectIDAttributeType, fixed: nil)
        case .variable(let n):
            guard let (box, _) = bound[n] else { fatalError("Can't get value for '\(n)' in bindings") }
            return Ask(read: { _ in .one(box.who!.key) }, type: .objectIDAttributeType, fixed: nil)
        case .list(let all):
            let parts = all.map { ask($0, e, bound, like) }
            func flat(_ g: _Got) -> [_Kept] { switch g { case .one(let k): [k]; case .many(let m): m; case .whos(let w): w.map(\.key) } }
            if parts.allSatisfy({ $0.fixed != nil }) { let g = _Got.many(parts.flatMap { flat($0.fixed!) }); return Ask(read: { _ in g }, type: .undefinedAttributeType, fixed: g) }
            return Ask(read: { w in .many(parts.flatMap { flat($0.read(w)) }) }, type: .undefinedAttributeType, fixed: nil)
        case .path(let of, let p):
            let words = p.split(separator: ".").map(String.init)
            if let of, case .variable(let n) = of._own {
                guard let (box, at) = bound[n] else { fatalError("Can't get value for '\(n)' in bindings") }
                let inner = ask(NSExpression(.path(nil, p)), at, bound, like)
                return Ask(read: { _ in inner.read(box.who!) }, type: inner.type, fixed: nil)
            }
            // Something is done with all that the path before it leads to.
            if let i = words.firstIndex(where: { $0.hasPrefix("@") }) {
                let from = of.map { NSExpression(.path($0, words[..<i].joined(separator: "."))) } ?? NSExpression(.path(nil, words[..<i].joined(separator: ".")))
                let rest = Array(words[(i + 1)...]), name = ["@avg": "average"][words[i]] ?? String(words[i].dropFirst())
                if i == 0, let of { return gathered(ask(of, e, bound, nil), target(of, e, bound), name, rest) }
                return gathered(ask(from, e, bound, nil), target(from, e, bound), name, rest)
            }
            if let of, case .object = of._own {} else if let of { return loosely(x, of, e) }
            let found = path(words, e)
            return Ask(read: found.read, type: found.type, fixed: nil)
        case .sum(let sign, let a, let b):
            let l = ask(a, e, bound, like), r = ask(b, e, bound, like), isDate = l.type == .dateAttributeType || r.type == .dateAttributeType
            return Ask(read: { w in
                guard case .one(let x) = l.read(w), case .one(let y) = r.read(w) else { return .one(.none) }
                if case .whole(let m) = x, case .whole(let n) = y { switch sign { case "+": return .one(.whole(m &+ n)); case "-": return .one(.whole(m &- n)); case "*": return .one(.whole(m &* n)); case "/": return .one(n == 0 ? .none : .whole(m / n)); default: break } }
                guard let m = x.number, let n = y.number else { return .one(.none) }
                switch sign { case "+": return .one(.real(m + n)); case "-": return .one(.real(m - n)); case "*": return .one(.real(m * n)); case "/": return .one(n == 0 ? .none : .real(m / n)); default: return .one(.real(pow(m, n))) }
            }, type: isDate ? .dateAttributeType : .doubleAttributeType, fixed: nil)
        case .called(let n, let with):
            guard let first = with.first else { if n == "now" { return fixed(.real(Date().timeIntervalSinceReferenceDate), .dateAttributeType) }; return loosely(x, x, e) }
            if ["count", "sum", "average", "min", "max"].contains(n) { return gathered(ask(first, e, bound, nil), nil, n, []) }
            let parts = with.map { ask($0, e, bound, nil) }
            return Ask(read: { w in
                let given = parts.map { a -> Any? in switch a.read(w) { case .one(let k): a.type == .dateAttributeType ? k.plain(a.type) : k.loose; case .many(let m): m.map { $0.loose ?? NSNull() }; case .whos(let m): m.map { _ in NSNull() } } }
                return .one(_Kept(loose: NSExpression(.called(n, given.map { NSExpression(.constant($0)) }))._value(nil, nil)))
            }, type: n == "now" ? .dateAttributeType : .undefinedAttributeType, fixed: nil)
        case .sub(let of, let v, let p):
            let from = ask(of, e, bound, nil), box = Box()
            guard let to = target(of, e, bound) else { fatalError("Unable to parse the subquery \(x)") }
            var b = bound
            b[v] = (box, to)
            let t = test(p, e, b)
            return Ask(read: { w in
                guard case .whos(let all) = from.read(w) else { return .whos([]) }
                let was = box.who
                defer { box.who = was }
                return .whos(all.filter { box.who = $0; return t(w) == 1 })
            }, type: .objectIDAttributeType, fixed: nil)
        case .either(let p, let a, let b):
            let t = test(p, e, bound), x = ask(a, e, bound, like), y = ask(b, e, bound, like)
            return Ask(read: { t($0) == 1 ? x.read($0) : y.read($0) }, type: x.type, fixed: nil)
        case .word(let w) where !(store?._isMemory ?? true): _raise(.invalidArgumentException, "Unsupported expression type (11, \(w))")
        default: return loosely(x, x, e)
        }
    }
    /// What rows can't tell is asked of the object.
    private func loosely(_ x: NSExpression, _ of: NSExpression, _ e: NSEntityDescription) -> Ask { Ask(read: { [context] w in .one(_Kept(loose: x._value(context._object(w), nil))) }, type: .undefinedAttributeType, fixed: nil) }
    /// The entity that an expression leads to
    private func target(_ x: NSExpression, _ e: NSEntityDescription, _ bound: Bound) -> NSEntityDescription? {
        switch x._own {
        case .path(.some(let of), let p): if case .variable(let n) = of._own, let (_, at) = bound[n] { return path(p.split(separator: ".").map(String.init), at).of }; return target(of, e, bound).flatMap { path(p.split(separator: ".").map(String.init), $0).of }
        case .path(nil, let p): return path(p.split(separator: ".").map(String.init), e).of
        case .sub(let of, _, _): return target(of, e, bound)
        case .variable(let n): return bound[n]?.1
        case .object: return e
        default: return nil
        }
    }
    private func gathered(_ from: Ask, _ to: NSEntityDescription?, _ name: String, _ rest: [String]) -> Ask {
        let more = to.flatMap { rest.isEmpty ? nil : path(rest, $0) }
        func all(_ w: _Who) -> [_Kept]? {
            switch from.read(w) {
            case .one(let k): return k.isNone ? [] : [k]
            case .many(let m): return m
            case .whos(let m): return more.map { p in m.flatMap { w -> [_Kept] in switch p.read(w) { case .one(let k): [k]; case .many(let k): k; case .whos(let k): k.map(\.key) } } } ?? m.map(\.key)
            }
        }
        let type = name == "count" ? .integer64AttributeType : more?.type ?? from.type
        return Ask(read: { w in
            guard let every = all(w) else { return .one(.none) }
            if name == "count" { return .one(.whole(Int64(every.count))) }
            let some = every.filter { !$0.isNone }
            switch name {
            case "min": return .one(some.min { _Kept.rank($0, $1) < 0 } ?? .none)
            case "max": return .one(some.max { _Kept.rank($0, $1) < 0 } ?? .none)
            case "sum": return .one(.real(some.reduce(0) { $0 + ($1.number ?? 0) }))
            case "average": return .one(some.isEmpty ? .none : .real(some.reduce(0) { $0 + ($1.number ?? 0) } / Double(some.count)))
            default: return .many(name.hasPrefix("distinct") ? Array(Set(every)) : every)
            }
        }, type: type, fixed: nil)
    }

    // MARK: Whether it is so: 1, 0, or -1 where a database says that it doesn't know

    func test(_ p: NSPredicate, _ e: NSEntityDescription, _ bound: Bound = [:]) -> Test {
        if let v = p._value { return { _ in v ? 1 : 0 } }
        if let s = p._says {
            do { let t = try _Inquiry(self).test(s, e); return { t($0) ? 1 : 0 } } catch { _raise(.invalidArgumentException, "Unsupported predicate \(p)") }
        }
        if let c = p as? NSCompoundPredicate {
            let parts = c.subpredicates.map { test($0 as! NSPredicate, e, bound) }
            switch c.compoundPredicateType {
            case .not: let t = parts[0]; return { w in let r = t(w); return r < 0 ? -1 : 1 - r }
            case .and: return { w in var all = 1; for t in parts { let r = t(w); if r == 0 { return 0 }; if r < 0 { all = -1 } }; return all }
            case .or: return { w in var all = 0; for t in parts { let r = t(w); if r == 1 { return 1 }; if r < 0 { all = -1 } }; return all }
            }
        }
        guard let c = p as? NSComparisonPredicate else {
            if store?._isMemory ?? true { return { [context] w in p.evaluate(with: context._object(w)) ? 1 : 0 } }
            _raise(.invalidArgumentException, "Unsupported predicate \(p)")
        }
        return compared(c, e, bound)
    }
    private func compared(_ c: NSComparisonPredicate, _ e: NSEntityDescription, _ bound: Bound) -> Test {
        let l = ask(c.leftExpression, e, bound, nil), r = ask(c.rightExpression, e, bound, l.type)
        // A store knows nothing of what compares with nothing, unless it is asked for that.
        let knows = !(store?._isMemory ?? true), holds = judge(c, l, r, knows)
        func flat(_ g: _Got) -> [_Kept] { switch g { case .one(let k): [k]; case .many(let m): m; case .whos(let w): w.map(\.key) } }
        switch c.comparisonPredicateModifier {
        case .any: return { w in flat(l.read(w)).contains { holds(.one($0), r.read(w)) == 1 } ? 1 : 0 }
        case .all where knows: _raise(.invalidArgumentException, "Unsupported predicate \(c)")
        case .all: return { w in flat(l.read(w)).allSatisfy { holds(.one($0), r.read(w)) == 1 } ? 1 : 0 }
        case .direct:
            return { w in let x = l.read(w), t = holds(x, r.read(w)); return t < 0 && !knows ? 0 : t }
        }
    }
    private func judge(_ c: NSComparisonPredicate, _ l: Ask, _ r: Ask, _ knows: Bool) -> (_Got, _Got) -> Int {
        func isNone(_ a: Ask) -> Bool { if case .one(let k)? = a.fixed { return k.isNone }; return false }
        let isNil = isNone(l) || isNone(r)
        let o = c.options, folds = !o.isDisjoint(with: [.caseInsensitive, .diacriticInsensitive])
        func fold(_ s: String) -> String {
            if s.utf8.allSatisfy({ $0 < 128 }) { return o.contains(.caseInsensitive) ? s.lowercased() : s }
            return s.folding(options: o.contains(.caseInsensitive) ? o.contains(.diacriticInsensitive) ? [.caseInsensitive, .diacriticInsensitive] : .caseInsensitive : .diacriticInsensitive, locale: nil)
        }
        func folded(_ k: _Kept) -> _Kept { if folds, case .text(let s) = k { return .text(fold(s)) }; return k }
        /// The right side is most often the same for all.
        var ready: _Kept?
        if case .one(let k)? = r.fixed { ready = folded(k) }
        func text(_ f: @escaping (String, String) -> Bool) -> (_Got, _Got) -> Int {
            { a, b in
                guard case .one(let x) = a, case .one(let y) = b else { return 0 }
                guard case .text(let s) = folded(x) else { return x.isNone ? -1 : 0 }
                guard case .text(let t) = ready ?? folded(y) else { return 0 }
                return f(s, t) ? 1 : 0
            }
        }
        func order(_ f: @escaping (Int) -> Bool) -> (_Got, _Got) -> Int {
            { a, b in
                guard case .one(let x) = a, case .one(let y) = b else { return 0 }
                return _Kept.order(folded(x), ready ?? folded(y)).map { f($0) ? 1 : 0 } ?? -1
            }
        }
        func same(_ a: _Got, _ b: _Got) -> Int {
            switch (a, b) {
            case (.one(let x), .one(let y)):
                let y = ready ?? folded(y)
                if x.isNone || y.isNone { return isNil || !knows ? x.isNone && y.isNone ? 1 : 0 : -1 }
                return _Kept.equal(folded(x), y) ? 1 : 0
            case (.many(let x), .many(let y)): return Set(x) == Set(y) ? 1 : 0
            case (.whos(let x), .many(let y)): return Set(x.map(\.key)) == Set(y) ? 1 : 0
            case (.whos(let x), .one(let y)): return y.isNone ? x.isEmpty ? 1 : 0 : x.contains { _Kept.equal($0.key, y) } ? 1 : 0
            case (.many(let x), .one(let y)): return x.contains { _Kept.equal($0, y) } ? 1 : 0
            default: return 0
            }
        }
        switch c.predicateOperatorType {
        case .equalTo: return same
        case .notEqualTo: return { a, b in let r = same(a, b); return r < 0 ? -1 : 1 - r }
        case .lessThan: return order { $0 < 0 }
        case .lessThanOrEqualTo: return order { $0 <= 0 }
        case .greaterThan: return order { $0 > 0 }
        case .greaterThanOrEqualTo: return order { $0 >= 0 }
        case .beginsWith: return text { $0.hasPrefix($1) }
        case .endsWith: return text { $0.hasSuffix($1) }
        case .contains:
            let t = text { !$1.isEmpty && $0.contains($1) }
            return { a, b in
                switch a {
                case .one: return t(a, b)
                case .whos(let all): if case .one(let y) = b { return all.contains { _Kept.equal($0.key, y) } ? 1 : 0 }; return 0
                case .many(let all): if case .one(let y) = b { return all.contains { _Kept.equal($0, y) } ? 1 : 0 }; return 0
                }
            }
        case .in:
            let set: Set<_Kept>? = { if case .many(let all)? = r.fixed { return Set(all.map(folded)) }; return nil }()
            // Whole and broken numbers are never in one place of a set.
            let mixed = set?.contains { if case .real = $0 { return true }; if case .any = $0 { return true }; return false } ?? false || l.type == .doubleAttributeType || l.type == .floatAttributeType || l.type == .decimalAttributeType
            let t = text { $1.contains($0) }
            return { a, b in
                switch b {
                case .one(let y):
                    if case .one(let x) = a, case .text = x, case .text = y { return t(a, b) }
                    if case .one(let x) = a { return !x.isNone && _Kept.equal(x, y) ? 1 : 0 }
                    return 0
                case .many(let all):
                    guard case .one(let x) = a else { return 0 }
                    if x.isNone { return -1 }
                    if let set, !mixed { return set.contains(folded(x)) ? 1 : 0 }
                    return all.contains { _Kept.equal(folded(x), folded($0)) } ? 1 : 0
                case .whos(let all): guard case .one(let x) = a else { return 0 }; return all.contains { _Kept.equal($0.key, x) } ? 1 : 0
                }
            }
        case .between:
            return { a, b in
                guard case .one(let x) = a, case .many(let m) = b, m.count == 2 else { return 0 }
                guard let low = _Kept.order(x, m[0]), let high = _Kept.order(x, m[1]) else { return -1 }
                return low >= 0 && high <= 0 ? 1 : 0
            }
        case .like, .matches:
            var known: (String, NSRegularExpression)?
            return { a, b in
                guard case .one(let x) = a, case .one(let y) = b, case .text(let p) = y else { return 0 }
                guard case .text(var s) = x else { return x.isNone ? -1 : 0 }
                if o.contains(.diacriticInsensitive) { s = s.folding(options: .diacriticInsensitive, locale: nil) }
                if known?.0 != p {
                    let form = c.predicateOperatorType == .matches ? p : p.map { $0 == "*" ? "(?s:.*)" : $0 == "?" ? "(?s:.)" : NSRegularExpression.escapedPattern(for: String($0)) }.joined()
                    guard let e = try? NSRegularExpression(pattern: "(?:\(form))\\z", options: o.contains(.caseInsensitive) ? .caseInsensitive : []) else { fatalError("Can't do regex matching, reason: (Can't open pattern \(p))") }
                    known = (p, e)
                }
                return known!.1.firstMatch(in: s, options: .anchored, range: NSRange(location: 0, length: s.utf16.count)) != nil ? 1 : 0
            }
        case .customSelector: _raise(.invalidArgumentException, "Unsupported predicate \(c)")
        }
    }
}
extension NSExpression {
    /// What a derived attribute comes to
    final func _derived(_ o: NSManagedObject) -> Any? {
        let q = _Question(o._context!, nil, nil), a = q.ask(self, o.entity, [:], nil)
        if case .one(let k) = a.read(.object(o)) { return a.type == .dateAttributeType ? k.plain(.dateAttributeType) : k.loose }
        return nil
    }
}
