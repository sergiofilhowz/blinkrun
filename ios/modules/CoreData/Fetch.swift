import Dispatch

// What an app asks for, and what it gets.

@objc public protocol NSFetchRequestResult: NSObjectProtocol {}
extension NSManagedObject: NSFetchRequestResult {}
extension NSManagedObjectID: NSFetchRequestResult {}
extension NSDictionary: NSFetchRequestResult {}
extension NSNumber: NSFetchRequestResult {}

@_foreign public struct NSFetchRequestResultType: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let managedObjectResultType = Self([]), managedObjectIDResultType = Self(rawValue: 1), dictionaryResultType = Self(rawValue: 2), countResultType = Self(rawValue: 4)
}
@_foreign public enum NSPersistentStoreRequestType: UInt, Sendable { case fetchRequestType = 1, saveRequestType, batchInsertRequestType = 5, batchUpdateRequestType, batchDeleteRequestType }

open class NSPersistentStoreRequest: NSObject, NSCopying, @unchecked Sendable {
    open var affectedStores: [NSPersistentStore]?
    open var requestType: NSPersistentStoreRequestType { .fetchRequestType }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}
@objc open class NSFetchRequest<ResultType: NSFetchRequestResult>: NSPersistentStoreRequest, NSCoding, @unchecked Sendable {
    final var _name: String?, _entity: NSEntityDescription?
    /// What SwiftData was asked for with it
    public final var _origin: Any?
    open var entityName: String? { _entity?.name ?? _name }
    open var entity: NSEntityDescription? { get { _entity } set { _entity = newValue } }
    open var predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?
    open var fetchLimit = 0, fetchOffset = 0, fetchBatchSize = 0
    open var resultType = NSFetchRequestResultType.managedObjectResultType { didSet { if !resultType.isDisjoint(with: [.dictionaryResultType]) { includesPendingChanges = false } } }
    open var includesSubentities = true, includesPropertyValues = true, returnsObjectsAsFaults = true, includesPendingChanges = true, returnsDistinctResults = false, shouldRefreshRefetchedObjects = false
    open var relationshipKeyPathsForPrefetching: [String]?, havingPredicate: NSPredicate?
    /// Names become what the entity has under them, once it is known.
    open var propertiesToFetch: [Any]? { didSet { described(&propertiesToFetch) } }
    open var propertiesToGroupBy: [Any]? { didSet { described(&propertiesToGroupBy) } }
    private func described(_ all: inout [Any]?) {
        guard let e = _entity, let was = all, was.contains(where: { $0 is String }) else { return }
        all = was.map { ($0 as? String).flatMap { e.propertiesByName[$0] } ?? $0 }
    }
    public override init() { super.init() }
    public convenience init(entityName: String) { self.init(); _name = entityName }
    public required init?(coder: NSCoder) { unready("an archive of a fetch request") }
    open func encode(with c: NSCoder) { unready("an archive of a fetch request") }
    public override func copy(with zone: NSZone? = nil) -> Any {
        let c = NSFetchRequest<ResultType>()
        (c._name, c._entity, c.predicate, c.sortDescriptors, c.fetchLimit, c.fetchOffset, c.fetchBatchSize, c.resultType) = (_name, _entity, predicate, sortDescriptors, fetchLimit, fetchOffset, fetchBatchSize, resultType)
        (c.includesSubentities, c.includesPropertyValues, c.returnsObjectsAsFaults, c.includesPendingChanges, c.returnsDistinctResults, c.shouldRefreshRefetchedObjects) = (includesSubentities, includesPropertyValues, returnsObjectsAsFaults, includesPendingChanges, returnsDistinctResults, shouldRefreshRefetchedObjects)
        c._origin = _origin
        (c.relationshipKeyPathsForPrefetching, c.propertiesToFetch, c.propertiesToGroupBy, c.havingPredicate, c.affectedStores) = (relationshipKeyPathsForPrefetching, propertiesToFetch, propertiesToGroupBy, havingPredicate, affectedStores)
        return c
    }
    open func execute() throws -> [ResultType] {
        guard let c = NSManagedObjectContext._here else { fatalError("-[NSFetchRequest execute] may only be called from within a block of -[NSManagedObjectContext performBlock:]") }
        return try c.fetch(self)
    }
    open override var description: String { "<NSFetchRequest: 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))> (entity: \(entityName ?? "(null)"); predicate: (\(predicate.map { "\($0)" } ?? "(null)")); sortDescriptors: (\(sortDescriptors.map { "(\n" + $0.map { "    \"\($0)\"" }.joined(separator: ",\n") + "\n)" } ?? "(null)")); \(fetchLimit > 0 ? "limit: \(fetchLimit); " : "")\(fetchBatchSize > 0 ? "batch size: \(fetchBatchSize); " : "")type: \(["NSManagedObjectResultType", "NSManagedObjectIDResultType", "NSDictionaryResultType", "", "NSCountResultType"][Int(resultType.rawValue) & 7]); \(includesPropertyValues ? "" : "includesPropertyValues: NO; ")\(includesPendingChanges ? "" : "includesPendingChanges: NO; "))" }
}
@objc open class NSAsynchronousFetchRequest<ResultType: NSFetchRequestResult>: NSPersistentStoreRequest, @unchecked Sendable {
    public let fetchRequest: NSFetchRequest<ResultType>
    open var estimatedResultCount = 0
    let _tells: ((NSAsynchronousFetchResult<ResultType>) -> Void)?
    open var completionBlock: NSPersistentStoreAsynchronousFetchResultCompletionBlock? { _tells.map { f in { f($0 as AnyObject as! NSAsynchronousFetchResult<ResultType>) } } }
    public init(fetchRequest r: NSFetchRequest<ResultType>, completionBlock f: ((NSAsynchronousFetchResult<ResultType>) -> Void)? = nil) { (fetchRequest, _tells) = (r, f) }
}
public typealias NSPersistentStoreAsynchronousFetchResultCompletionBlock = (NSAsynchronousFetchResult<any NSFetchRequestResult>) -> Void
open class NSPersistentStoreResult: NSObject, @unchecked Sendable {}
open class NSPersistentStoreAsynchronousResult: NSPersistentStoreResult, @unchecked Sendable {
    public internal(set) var managedObjectContext: NSManagedObjectContext!, operationError: (any Error)?, progress: Progress?
    open func cancel() {}
}
@objc open class NSAsynchronousFetchResult<ResultType: NSFetchRequestResult>: NSPersistentStoreAsynchronousResult, @unchecked Sendable {
    public let fetchRequest: NSAsynchronousFetchRequest<ResultType>
    public internal(set) var finalResult: [ResultType]?
    init(_ r: NSAsynchronousFetchRequest<ResultType>, _ c: NSManagedObjectContext) { fetchRequest = r; super.init(); managedObjectContext = c }
}

extension NSManagedObjectContext {
    public func fetch<T: NSFetchRequestResult>(_ r: NSFetchRequest<T>) throws -> [T] { try _fetch(r).map { $0 as! T } }
    public func count<T: NSFetchRequestResult>(for r: NSFetchRequest<T>) throws -> Int {
        let e = _entity(r.entity, r.entityName)
        if NSPersistentStore._hasOwn, _inserted.count + _updated.count + _deleted.count == 0 || !r.includesPendingChanges {
            let c = r.copy() as! NSFetchRequest<any NSFetchRequestResult>
            c.resultType = .countResultType
            if let n = try _askedOf(c, e)?.first as? NSNumber { return n.intValue }
        }
        let all = try _found(e, r.includesSubentities, r.predicate, pending: r.includesPendingChanges, r.affectedStores).count, n = max(0, all - r.fetchOffset)
        return r.fetchLimit > 0 ? min(n, r.fetchLimit) : n
    }
    @discardableResult public func execute(_ r: NSPersistentStoreRequest) throws -> NSPersistentStoreResult {
        if let w = r as? any _Waiting { return w._run(self) }
        if let b = r as? NSBatchInsertRequest { return try b._run(self) }
        if let b = r as? NSBatchUpdateRequest { return try b._run(self) }
        if let b = r as? NSBatchDeleteRequest { return try b._run(self) }
        if let h = r as? NSPersistentHistoryChangeRequest { return try h._run(self) }
        if let e = r as? NSPersistentCloudKitContainerEventRequest { return NSPersistentCloudKitContainerEventResult(e.resultType) }
        if let f = r as? NSFetchRequest<any NSFetchRequestResult> { let all = try fetch(f); let a = NSAsynchronousFetchResult<any NSFetchRequestResult>(NSAsynchronousFetchRequest<any NSFetchRequestResult>(fetchRequest: f, completionBlock: nil), self); a.finalResult = all; return a }
        throw _wrong(134091, [:])
    }
    final func _entity(_ e: NSEntityDescription?, _ name: String?) -> NSEntityDescription {
        if let e { return _modelHere?.entitiesByName[e.name ?? ""] ?? e }
        guard let name else { fatalError("executeFetchRequest:error: A fetch request must have an entity.") }
        guard let found = _modelHere?.entitiesByName[name] else { fatalError("NSFetchRequest could not locate an NSEntityDescription for entity name '\(name)'") }
        return found
    }

    /// All that fit, as rows where there is no newer object here, without an order
    final func _found(_ e: NSEntityDescription, _ below: Bool, _ p: NSPredicate?, pending: Bool, _ only: [NSPersistentStore]? = nil) throws -> [_Who] {
        processPendingChanges()
        if let s = p?._says { _ = try _Inquiry(_Question(self, nil, nil)).test(s, e) }
        var all: [_Who] = []
        let changed = _inserted.count + _updated.count + _deleted.count > 0
        func isMine(_ k: _Key) -> Bool { guard changed, pending, let o = registeredObject(for: k) else { return false }; return !o._state.isDisjoint(with: [.inserted, .updated, .deleted]) }
        if let parent {
            for w in try parent._found(e, below, p, pending: true, only) { let o = parent._object(w); if !isMine(o._id._key) { all.append(.object(_object(o._id))) } }
        } else {
            for s in persistentStoreCoordinator?.persistentStores ?? [] where only?.contains { $0 === s } ?? true {
                guard let shelf = shelf(s), let n = shelf.entity(e.name ?? "") else { continue }
                if s._asks {
                    let r = NSFetchRequest<any NSFetchRequestResult>()
                    (r.entity, r.includesSubentities, r.predicate) = (e, below, p)
                    for o in try s._find(r, self) { if let o = o as? NSManagedObject ?? (o as? NSManagedObjectID).map(_object), !isMine(o._id._key) { all.append(.object(o)) } }
                    continue
                }
                if _pins.isEmpty { shelf.catchUp() }
                let q = _Question(self, s, shelf), test = p.map { q.test($0, e) }
                let family = below ? Set(e._family.compactMap { shelf.entity($0.name ?? "") }) : [n], isAll = family.count == 1 && e.superentity == nil && e.subentities.isEmpty
                shelf.tables[Int(shelf.sorts[Int(n)].root)].each { r in
                    if !isAll, !family.contains(r.entity) { return }
                    if changed, isMine(_Key(table: s._base + shelf.sorts[Int(r.entity)].root, pk: r.pk)) { return }
                    if let test, test(.row(r, s)) != 1 { return }
                    all.append(.row(r, s))
                }
            }
        }
        if changed, pending {
            let q = _Question(self, nil, nil), test = p.map { q.test($0, e) }
            var seen = Set<ObjectIdentifier>()
            for o in _updated.list + _inserted.list where o._state.isDisjoint(with: [.deleted, .gone]) && seen.insert(ObjectIdentifier(o)).inserted && (below ? o.entity.isKindOf(entity: e) : o.entity.name == e.name) {
                if let test, test(.object(o)) != 1 { continue }
                all.append(.object(o))
            }
        }
        return all
    }
    final func registeredObject(for k: _Key) -> NSManagedObject? { _registered(k) }
    final func _object(_ w: _Who) -> NSManagedObject {
        switch w {
        case .object(let o): return o
        case .row(let r, let s):
            let k = _Key(table: s._base + s._shelf!.sorts[Int(r.entity)].root, pk: r.pk)
            if let o = _registered(k) { return o }
            return _object(NSManagedObjectID(s._entities[Int(r.entity)]!, s, k))
        }
    }
    final func _sorted(_ all: [_Who], _ e: NSEntityDescription, _ by: [NSSortDescriptor]) -> [_Who] {
        let q = _Question(self, nil, nil), isTable = !(persistentStoreCoordinator?.persistentStores.contains { $0._isMemory } ?? true)
        var keys = by.map { d -> [_Kept] in
            if let k = d.key { let read = q.path(k.split(separator: ".").map(String.init), e); return all.map { read.one($0) } }
            return all.map { w in d.keyPath.flatMap { $0._readAny(_object(w)) }.map { _Kept(loose: _bare($0)) } ?? .none }
        }
        typealias Way = (up: Bool, text: ((String, String) -> ComparisonResult)?)
        let ways = by.map { d -> Way in
            switch d.selector?.name {
            // A database goes by the numbers of the letters.
            case "caseInsensitiveCompare:" where isTable: (d.ascending, { a, b in let x = a.lowercased(), y = b.lowercased(); return x == y ? .orderedSame : x < y ? .orderedAscending : .orderedDescending })
            case "caseInsensitiveCompare:": (d.ascending, { $0.caseInsensitiveCompare($1) })
            case "localizedCompare:": (d.ascending, { $0.localizedCompare($1) })
            case "localizedCaseInsensitiveCompare:": (d.ascending, { $0.localizedCaseInsensitiveCompare($1) })
            case "localizedStandardCompare:": (d.ascending, { $0.localizedStandardCompare($1) })
            case nil where d._isOwn: (d.ascending, { d.comparator($0, $1) })
            default: (d.ascending, nil)
            }
        }
        if all.count > 50 { for (i, d) in by.enumerated() { if let n = d.selector?.name, let text = ways[i].text { keys[i] = _Order.of(isTable ? n : n + "memory").places(keys[i], text) } } }
        return all.indices.sorted { a, b in
            for (i, w) in ways.enumerated() {
                let x = keys[i][a], y = keys[i][b], r: Int
                if let text = w.text, case .text(let s) = x, case .text(let t) = y { r = text(s, t).rawValue } else { r = _Kept.rank(x, y) }
                if r != 0 { return w.up == (r < 0) }
            }
            return a < b
        }.map { all[$0] }
    }
    final func _fetch<T: NSFetchRequestResult>(_ r: NSFetchRequest<T>) throws -> [Any] {
        guard persistentStoreCoordinator != nil else { fatalError("executeFetchRequest:error: the context has no persistent store coordinator") }
        let e = _entity(r.entity, r.entityName), isTable = r.resultType.contains(.dictionaryResultType)
        _stays()
        if NSPersistentStore._hasOwn, let all = try _askedOf(r as! NSFetchRequest<any NSFetchRequestResult>, e) { return all }
        var all = try _found(e, r.includesSubentities, r.predicate, pending: r.includesPendingChanges && !isTable, r.affectedStores)
        if isTable, r.propertiesToGroupBy != nil || r.returnsDistinctResults || _Table2.isWhole(r.propertiesToFetch) { return _cut(_Table2(self, e, r.propertiesToFetch, r.propertiesToGroupBy, r.havingPredicate, r.returnsDistinctResults).rows(all, r.sortDescriptors ?? []), r.fetchOffset, r.fetchLimit) }
        if let by = r.sortDescriptors, !by.isEmpty { all = _sorted(all, e, by) }
        all = _cut(all, r.fetchOffset, r.fetchLimit)
        if r.resultType.contains(.countResultType) { return [NSNumber(value: all.count)] }
        if isTable { return _Table2(self, e, r.propertiesToFetch, nil, nil, false).rows(all, []) }
        if r.resultType.contains(.managedObjectIDResultType) {
            return all.map { w in
                if case .row(let x, let s) = w { let k = _Key(table: s._base + s._shelf!.sorts[Int(x.entity)].root, pk: x.pk); return _registered(k)?._id ?? NSManagedObjectID(s._entities[Int(x.entity)]!, s, k) }
                return _object(w)._id
            }
        }
        let ahead: [[String]] = r.returnsObjectsAsFaults ? [] : (r.relationshipKeyPathsForPrefetching ?? []).map { $0.split(separator: ".").map(String.init) }
        return all.map { w in
            let o = _object(w)
            if _owner == nil, case .row(let x, let s) = w { x.readers |= s._bit; s._older.drop(o._id._key); if o._state.contains(.fault) { o._seen = x } }
            defer { for p in ahead { o._fetchAhead(p[...]) } }
            if o._state.contains(.fault) { if !r.returnsObjectsAsFaults { o._fire() } } else if r.shouldRefreshRefetchedObjects, let x = _newest(o) { renew(o, x) }
            return o
        }
    }
    /// Apple's context lives on until the event is over in which it fetched something: of one that nobody keeps the objects can still be read.
    private final func _stays() { if !_Lent.has(self, at: lent) { lent = _Lent.count; _Lent.add(self) } }
    private final func _cut<X>(_ all: [X], _ from: Int, _ most: Int) -> [X] {
        if from == 0, most == 0 || all.count <= most { return all }
        let rest = all.dropFirst(from)
        return Array(most > 0 ? rest.prefix(most) : rest)
    }
}
/// The order of texts as people expect it takes long to find out. A list is fetched again whenever something changes, and nearly all of its
/// texts were there before: these keep the places that they had.
private final class _Order {
    nonisolated(unsafe) private static var known: [String: _Order] = [:]
    static func of(_ how: String) -> _Order { let n = how + Locale.current.identifier; if let o = known[n] { return o }; let o = _Order(); known[n] = o; return o }
    /// All of them in order, and whether each is as good as the one before
    private var all: [String] = [], same: [Bool] = [], place: [String: Int64] = [:]

    func places(_ keys: [_Kept], _ compare: (String, String) -> ComparisonResult) -> [_Kept] {
        var new = Set<String>()
        for k in keys { if case .text(let s) = k, place[s] == nil { new.insert(s) } }
        if !new.isEmpty {
            if all.count > 20_000, all.count > 4 * keys.count { (all, same, place) = ([], [], [:]); return places(keys, compare) }
            add(new.sorted { compare($0, $1) == .orderedAscending }, compare)
        }
        return keys.map { if case .text(let s) = $0 { return .whole(place[s]!) }; return $0 }
    }
    private func add(_ new: [String], _ compare: (String, String) -> ComparisonResult) {
        var out: [String] = [], equal: [Bool] = [], from = 0
        out.reserveCapacity(all.count + new.count)
        equal.reserveCapacity(all.count + new.count)
        for s in new {
            var a = from, b = all.count
            while a < b { let m = (a + b) / 2; if compare(all[m], s) == .orderedAscending { a = m + 1 } else { b = m } }
            if a > from { out += all[from..<a]; equal += same[from..<a] }
            // One that is as good as this comes right after it.
            equal.append(out.last.map { compare($0, s) == .orderedSame } ?? false)
            out.append(s)
            if a < all.count { same[a] = compare(s, all[a]) == .orderedSame }
            from = a
        }
        out += all[from...]
        equal += same[from...]
        (all, same) = (out, equal)
        place.reserveCapacity(all.count)
        var n: Int64 = -1
        for (i, s) in all.enumerated() { if !same[i] { n += 1 }; place[s] = n }
    }
}
/// What is in an optional
func _bare(_ v: Any) -> Any? { if case Optional<Any>.some(let x) = v as Any? { return x }; return nil }

protocol _Waiting { func _run(_ c: NSManagedObjectContext) -> NSPersistentStoreResult }
extension NSAsynchronousFetchRequest: _Waiting {
    func _run(_ c: NSManagedObjectContext) -> NSPersistentStoreResult {
        let out = NSAsynchronousFetchResult(self, c)
        if let p = Progress.current() { out.progress = Progress(totalUnitCount: Int64(estimatedResultCount), parent: p, pendingUnitCount: 1) }
        c.perform { [self] in
            do { out.finalResult = try c.fetch(fetchRequest) } catch { out.operationError = error }
            _tells?(out)
        }
        return out
    }
}

/// A request for values instead of objects: one of its rows, or what a group of them comes to
private struct _Table2 {
    struct Column { let name: String, value: ([_Who]) -> Any?, isWhole: Bool }
    let columns: [Column], groups: [_Path]?, having: NSPredicate?, distinct: Bool, q: _Question

    static func isWhole(_ all: [Any]?) -> Bool { all?.contains { ($0 as? NSExpressionDescription)?.expression.map(sums) ?? false } ?? false }
    private static func sums(_ x: NSExpression) -> Bool { if case .called(let n, let with) = x._own { return ["sum", "count", "min", "max", "average"].contains(n) && !(with.first.map(hasMany) ?? false) || with.contains(where: sums) }; if case .sum(_, let a, let b) = x._own { return sums(a) || sums(b) }; return false }
    private static func hasMany(_ x: NSExpression) -> Bool { false }

    init(_ c: NSManagedObjectContext, _ e: NSEntityDescription, _ what: [Any]?, _ by: [Any]?, _ h: NSPredicate?, _ d: Bool) {
        let q = _Question(c, nil, nil)
        (having, distinct, self.q) = (h, d, q)
        func name(_ x: Any) -> String { (x as? NSPropertyDescription)?.name ?? x as? String ?? "" }
        groups = by.map { $0.map { q.path(name($0).split(separator: ".").map(String.init), e) } }
        columns = (what ?? e._all.filter { $0 is NSAttributeDescription }).map { x in
            if let d = x as? NSExpressionDescription, let ex = d.expression {
                if _Table2.sums(ex) { return Column(name: d.name, value: { who in _Table2.sum(ex, who, q, e).flatMap { _Table2.typed($0, d.expressionResultType) } }, isWhole: true) }
                return Column(name: d.name, value: { who in who.first.flatMap { w in let a = q.ask(ex, e, [:], nil); if case .one(let k) = a.read(w) { return (a.type == .objectIDAttributeType ? c._idOf(k) : nil) ?? k.plain(d.expressionResultType) ?? k.loose }; return nil } }, isWhole: false)
            }
            let p = q.path(name(x).split(separator: ".").map(String.init), e)
            return Column(name: name(x), value: { $0.first.flatMap { w in let k = p.one(w); return p.isObject ? c._idOf(k) : k.plain(p.type) } }, isWhole: false)
        }
    }
    private static func typed(_ v: Any, _ t: NSAttributeType) -> Any? {
        guard let n = v as? NSNumber else { return v }
        switch t {
        case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType: return NSNumber(value: n.int64Value)
        case .doubleAttributeType: return NSNumber(value: n.doubleValue)
        case .floatAttributeType: return NSNumber(value: n.floatValue)
        case .decimalAttributeType: return NSDecimalNumber(decimal: n.decimalValue)
        case .dateAttributeType: return Date(timeIntervalSinceReferenceDate: n.doubleValue)
        default: return n
        }
    }
    /// What a function over a group gives
    private static func sum(_ x: NSExpression, _ who: [_Who], _ q: _Question, _ e: NSEntityDescription) -> Any? {
        if case .called(let n, let with) = x._own, let of = with.first {
            let a = q.ask(of, e, [:], nil)
            let all = who.compactMap { w -> _Kept? in switch a.read(w) { case .one(let k): return k.isNone ? nil : k; case .many(let m): return .whole(Int64(m.count)); case .whos(let m): return .whole(Int64(m.count)) } }
            switch n {
            case "count": return NSNumber(value: all.count)
            case "min": return all.min { _Kept.rank($0, $1) < 0 }?.plain(a.type)
            case "max": return all.max { _Kept.rank($0, $1) < 0 }?.plain(a.type)
            case "sum", "average":
                if all.isEmpty { return n == "sum" ? NSNumber(value: 0) : nil }
                let t = all.reduce(0.0) { $0 + ($1.number ?? 0) }
                if n == "sum", all.allSatisfy({ if case .whole = $0 { return true }; return false }) { return NSNumber(value: Int64(t)) }
                return NSNumber(value: n == "sum" ? t : t / Double(all.count))
            default: break
            }
        }
        if case .sum(let s, let a, let b) = x._own { return NSExpression(.sum(s, NSExpression(.constant(sum(a, who, q, e))), NSExpression(.constant(sum(b, who, q, e)))))._value(nil, nil) }
        return who.first.flatMap { w in if case .one(let k) = q.ask(x, e, [:], nil).read(w) { return k.loose }; return nil }
    }
    func rows(_ all: [_Who], _ by: [NSSortDescriptor]) -> [NSDictionary] {
        var sets: [[_Who]] = []
        if let groups {
            var at: [[_Kept]: Int] = [:]
            for w in all { let k = groups.map { $0.one(w) }; if let i = at[k] { sets[i].append(w) } else { at[k] = sets.count; sets.append([w]) } }
        } else if columns.contains(where: \.isWhole) { sets = [all] } else { sets = all.map { [$0] } }
        var out = sets.map { who in let d = NSMutableDictionary(); for c in columns { if let v = c.value(who) { d.setObject(v, forKey: c.name as NSString) } }; return d as NSDictionary }
        if let having { out = out.filter { having.evaluate(with: $0) } }
        if distinct { var seen = Set<NSDictionary>(); out = out.filter { seen.insert($0).inserted } }
        if !by.isEmpty { out = out.enumerated().sorted { a, b in for d in by { let r = d.compare(a.1, to: b.1); if r != .orderedSame { return r == .orderedAscending } }; return a.0 < b.0 }.map(\.1) }
        return out
    }
}
extension NSManagedObjectContext { final func _idOf(_ k: _Kept) -> NSManagedObjectID? { if case .pair(let t, let p) = k { return _identify(_Key(table: Int32(truncatingIfNeeded: Int64(bitPattern: t)), pk: Int64(bitPattern: p))) }; return nil } }
