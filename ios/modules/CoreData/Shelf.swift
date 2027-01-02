// All that a store has, in memory: rows by their numbers, in tables by their entities. Everybody in this process who opens the same file
// has the same shelf; other processes add to the file, and what they added is read before anything is asked.

/// What was there of an object at one time. It is never changed: who changes the object puts another one in its place.
public final class _Row {
    let values: [_Kept], entity: Int32, version: Int32, pk: Int64
    init(_ e: Int32, _ p: Int64, _ v: Int32, _ all: [_Kept]) { (entity, pk, version, values) = (e, p, v, all) }
    var link: _Link { _Link(entity: entity, pk: pk) }
    /// The stores that have read it or written it, a bit for each: see `_Older`
    var readers: UInt32 = 0
}
/// What a store has read of rows that somebody else has changed since, another coordinator of the same file or another process. Its contexts go
/// on seeing that, as Apple's do, until the row is fetched again, `stalenessInterval` is over or no object of theirs has it any more. With nobody else
/// there is never anything in it.
final class _Older: @unchecked Sendable {
    private var rows: [_Key: (row: _Row, since: Date)] = [:]
    private let lock = NSLock()
    private(set) var isEmpty = true
    func keep(_ k: _Key, _ r: _Row) { lock.withLock { if rows[k] == nil { rows[k] = (r, Date()) }; isEmpty = false } }
    func drop(_ k: _Key) { if isEmpty { return }; lock.withLock { rows[k] = nil; isEmpty = rows.isEmpty } }
    /// Less than nothing: however old it is
    func row(_ k: _Key, within t: TimeInterval = -1) -> _Row? {
        if isEmpty { return nil }
        return lock.withLock {
            guard let since = rows[k]?.since else { return nil }
            if isKnownUniquelyReferenced(&rows[k]!.row) || t >= 0 && -since.timeIntervalSinceNow >= t { rows[k] = nil; isEmpty = rows.isEmpty; return nil }
            return rows[k]!.row
        }
    }
}
/// The rows of an entity without one above it, and of all below it
struct _Table {
    private(set) var rows: [Int64: _Row] = [:]
    /// The numbers in the order in which they were given, and how many of them are gone
    private var order: [Int64] = [], gone = 0
    var last: Int64 = 0
    var count: Int { rows.count }
    subscript(pk: Int64) -> _Row? { rows[pk] }
    mutating func put(_ r: _Row) {
        if rows.updateValue(r, forKey: r.pk) != nil { return }
        // One that comes back has its place still.
        if let l = order.last, r.pk <= l { let i = order.partitioningIndex { $0 >= r.pk }; if order[i] == r.pk { gone -= 1 } else { order.insert(r.pk, at: i) } } else { order.append(r.pk) }
        last = max(last, r.pk)
    }
    mutating func remove(_ pk: Int64) -> _Row? {
        guard let r = rows.removeValue(forKey: pk) else { return nil }
        gone += 1
        if gone > 64, gone * 2 > order.count { order.removeAll { rows[$0] == nil }; gone = 0 }
        return r
    }
    func each(_ f: (_Row) -> Void) { for pk in order { if let r = rows[pk] { f(r) } } }
}
extension Array {
    /// The first place from which on all is so
    func partitioningIndex(_ f: (Element) -> Bool) -> Int { var a = 0, b = count; while a < b { let m = (a + b) / 2; if f(self[m]) { b = m } else { a = m + 1 } }; return a }
}

/// What a store knows of an entity: its name, which table it is in, and what its rows have in which place
struct _Sort {
    let name: String, root: Int32
    /// For a relationship to many that has its other side in rows with one: where that one is kept
    struct Many { let place: Int, root: Int32, back: Int }
    /// For one to one: the table it leads to
    struct One { let place: Int, root: Int32 }
    var many: [Many] = [], ones: [One] = [], unique: [[Int]] = []
    /// Where relationships to many are that have no other side. A table has one column for who somebody belongs to, and no room for two.
    var alone: [Int] = []
}

/// Something that is saved, one row of it
struct _Act {
    enum Kind: UInt8 { case insert, update, delete }
    let kind: Kind, entity: Int32, pk: Int64
    var row: _Row?, changed: [Int] = [], left: [(Int, _Kept)] = []
}
/// What was saved together, for who asks what has happened
public final class _Deed {
    /// `first` is the number of its first act among all that the store was ever told of.
    let number: Int, first: Int, when: Date, author: String?, context: String?, process: String, bundle: String, acts: [_Act]
    init(_ n: Int, first f: Int, _ w: Date, _ a: String?, _ c: String?, _ p: String, _ b: String, _ all: [_Act]) { (number, first, when, author, context, process, bundle, acts) = (n, f, w, a, c, p, b, all) }
}

public final class _Shelf {
    nonisolated(unsafe) private static var open: [String: () -> _Shelf?] = [:], count: Int32 = 0
    let number: Int32
    private(set) var file: _File?
    let readOnly: Bool
    var identifier = UUID().uuidString
    var metadata: [String: Any] = [:]
    /// Of the model that the rows are after: see `Written`
    fileprivate(set) var model: [[String: Any]] = []
    private(set) var sorts: [_Sort] = [], tables: [_Table] = [], deeds: [_Deed] = []
    private var byName: [String: Int32] = [:]
    private var saves = 0, told = 0
    /// Who belongs to whom, for relationships to many of which the other side has one: made when it is first asked for
    private var backs: [Int64: Known<Int64, [_Link]>] = [:]
    /// Which row has these values, for what there may be only one of
    private var uniques: [Int: Known<[_Kept], Int64>] = [:]
    /// The same for those that have no other side
    private var owners: [Int64: Known<Int64, Int64>] = [:]
    /// A store of objects, and not of tables
    var isMemory = false
    /// Who stands on it: more than one where an app opens a file twice. And who writes: nobody of these, when the file tells of what others did.
    private var holders: [(bit: UInt32, store: () -> NSPersistentStore?)] = [], joined: UInt32 = 0, writer: UInt32 = 0
    func joins(_ s: NSPersistentStore) -> UInt32 {
        let bit: UInt32 = joined < 32 ? 1 << joined : 0
        joined += 1
        holders.removeAll { $0.store()?._shelf == nil }
        holders.append((bit, { [weak s] in s }))
        return bit
    }
    private final class Known<K: Hashable, V> { var all: [K: V]; init(_ a: [K: V]) { all = a } }
    var tracks = false

    init(file f: _File?, readOnly r: Bool, _ n: Int32? = nil) { if n == nil { _Shelf.count += 1 }; (number, file, readOnly) = (n ?? _Shelf.count, f, r) }

    /// The shelf of a file that is there, or of a new one. Nil when the file is something else.
    static func at(_ path: String, readOnly: Bool) throws -> _Shelf? {
        if let known = open[path]?(), known.file?.isThere ?? false, !known.readOnly || readOnly { return known }
        let isNew = !FileManager.default.fileExists(atPath: path)
        let s = _Shelf(file: try _File(path, new: true, readOnly: readOnly), readOnly: readOnly)
        if !isNew, s.file!.size > 0 {
            guard s.catchUp() else { return nil }
            if !readOnly { try s.tidy() }
        }
        open[path] = { [weak s] in s }
        return s
    }
    static func forget(_ path: String) { open[path] = nil }
    static var besides: [String] { ["-wal", "-shm"] }
    var isNew: Bool { model.isEmpty }

    // MARK: What the rows are after

    /// Takes a model as the one of this store, which has none yet.
    func begin(_ entities: [NSEntityDescription], _ about: [String: Any]) throws {
        metadata = about
        model = Written.entities(entities)
        settle()
        try writeMeta()
    }
    func writeMeta() throws {
        guard let file, !readOnly else { return }
        var w = _Writing()
        w.bytes(try said(metadata))
        try file.add(1, w)
    }
    private func said(_ m: [String: Any]) throws -> [UInt8] { Array(try PropertyListSerialization.data(fromPropertyList: ["uuid": identifier, "metadata": m, "model": model] as [String: Any], format: .binary, options: 0)) }
    private func settle() {
        (sorts, byName, backs, owners, uniques) = ([], [:], [:], [:], [:])
        for (i, e) in model.enumerated() { byName[e["name"] as! String] = Int32(i) }
        for (i, e) in model.enumerated() {
            var s = _Sort(name: e["name"] as! String, root: Int32(root(i)))
            for (at, p) in (e["properties"] as! [[String: Any]]).enumerated() {
                guard let to = p["to"] as? String, let there = byName[to] else { continue }
                if p["max"] as? Int == 1 { s.ones.append(.init(place: at, root: Int32(root(Int(there))))) }
                else if p["inverse"] == nil { s.alone.append(at) }
                else if let back = p["derived"] as? Int { s.many.append(.init(place: at, root: Int32(root(Int(there))), back: back)) }
            }
            s.unique = e["unique"] as? [[Int]] ?? []
            sorts.append(s)
        }
        while tables.count < model.count { tables.append(_Table()) }
    }
    private func root(_ i: Int) -> Int { var at = i; while let up = model[at]["super"] as? String, let n = byName[up] { at = Int(n) }; return at }
    func entity(_ name: String) -> Int32? { byName[name] }

    // MARK: The file

    /// Reads what others have added.
    @discardableResult func catchUp() -> Bool {
        guard let file else { return true }
        if file.size <= file.end { return true }
        return file.follow { kind, r in
            switch kind {
            case 1: self.readMeta(r.rest())
            case 6: self.readMeta(Data((0..<r.number()).map { _ in r.one() })); self.readDeed(&r)
            case 2: self.readDeed(&r)
            case 3: let n = r.number(); self.deeds.removeAll { $0.number < n }
            case 4: let gone = Set((0..<r.number()).map { _ in r.number() }); self.deeds.removeAll { gone.contains($0.number) }
            case 5: self.told = r.number()
            default: break
            }
        } && !model.isEmpty
    }
    private func readMeta(_ d: Data) {
        guard let about = (try? PropertyListSerialization.propertyList(from: d, options: [], format: nil)) as? [String: Any] else { return }
        identifier = about["uuid"] as? String ?? identifier
        metadata = about["metadata"] as? [String: Any] ?? [:]
        model = about["model"] as? [[String: Any]] ?? []
        settle()
    }
    private func readDeed(_ r: inout _Reading) {
        // 0: only what it did; 1: also who did it; 2: who did it, and the rows aren't touched any more
        let number = r.number(), how = r.one(), tracked = how > 0
        saves = max(saves, number)
        var about: (Date, String?, String?, String, String)?
        if tracked { let t = Double(bitPattern: r.eight()), a = r.text(), c = r.text(), p = r.text(); about = (Date(timeIntervalSinceReferenceDate: t), a.isEmpty ? nil : a, c.isEmpty ? nil : c, p, r.text()) }
        var acts: [_Act] = []
        for _ in 0..<r.number() {
            let kind = _Act.Kind(rawValue: r.one())!, e = Int32(r.number()), pk = Int64(r.number())
            var act = _Act(kind: kind, entity: e, pk: pk)
            if kind != .delete, how < 2 { let v = Int32(r.number()), n = r.number(); act.row = _Row(e, pk, v, (0..<n).map { _ in r.value() }) }
            if tracked { act.changed = (0..<r.number()).map { _ in r.number() }; act.left = (0..<r.number()).map { _ in (r.number(), r.value()) } }
            if how < 2 { apply(act) }
            if tracked { act.row = nil; acts.append(act) }
        }
        if let a = about { deeds.append(_Deed(number, first: told + 1, a.0, a.1, a.2, a.3, a.4, acts)); told += acts.count }
    }
    private func write(_ number: Int, _ acts: [_Act], _ d: _Deed?, past: Bool = false, with m: [String: Any]? = nil) throws {
        guard let file else { return }
        var w = _Writing()
        if let m { let b = try said(m); w.number(b.count); w.bytes(b) }
        w.number(number); w.one(past ? 2 : d == nil ? 0 : 1)
        if let d { w.eight(d.when.timeIntervalSinceReferenceDate.bitPattern); w.text(d.author ?? ""); w.text(d.context ?? ""); w.text(d.process); w.text(d.bundle) }
        w.number(acts.count)
        for a in acts {
            w.one(a.kind.rawValue); w.number(Int(a.entity)); w.number(Int(a.pk))
            if !past, let r = a.row { w.number(Int(r.version)); w.number(r.values.count); for v in r.values { w.value(v) } }
            if d != nil { w.number(a.changed.count); for c in a.changed { w.number(c) }; w.number(a.left.count); for (i, v) in a.left { w.number(i); w.value(v) } }
        }
        try file.add(m == nil ? 2 : 6, w)
    }
    /// Writes the file anew when most of it is of the past.
    private func tidy() throws {
        guard let old = file, old.size > 1 << 20 else { return }
        var live = 0
        for t in tables { t.each { r in live += 24; for v in r.values { switch v { case .text(let s): live += 2 + s.utf8.count; case .blob(let b): live += b.count; case .links(let l): live += 4 * l.count; default: live += 9 } } } }
        guard live * 2 < old.size else { return }
        let path = old.path, aside = path + ".new"
        try? FileManager.default.removeItem(atPath: aside)
        file = try _File(aside, new: true, readOnly: false)
        defer { if file?.path == aside { file = old } }
        try writeMeta()
        for t in tables where t.count > 0 {
            var acts: [_Act] = []
            t.each { acts.append(_Act(kind: .insert, entity: $0.entity, pk: $0.pk, row: $0)) }
            try write(saves, acts, nil)
        }
        // Those that are forgotten have had their numbers too.
        var at = 0
        func skip(to n: Int) throws { if n != at { var w = _Writing(); w.number(n); try file?.add(5, w) }; at = n }
        for d in deeds { try skip(to: d.first - 1); try write(d.number, d.acts, d, past: true); at += d.acts.count }
        try skip(to: told)
        file = nil
        guard rename(aside, path) == 0 else { throw POSIXError(.EIO) }
        // The rows' large bytes are in the new file now.
        file = try _File(path, new: false, readOnly: false)
        (tables, deeds, told) = ([], [], 0)
        _ = catchUp()
    }

    /// As it is now, for who wants to go on seeing it so
    func frozen() -> _Shelf {
        let s = _Shelf(file: nil, readOnly: true, number)
        (s.identifier, s.metadata, s.model, s.sorts, s.tables, s.byName) = (identifier, metadata, model, sorts, tables, byName)
        return s
    }
    /// Becomes what another has.
    func take(_ o: _Shelf) throws {
        var acts: [_Act] = []
        for t in o.tables { t.each { r in if let e = entity(o.sorts[Int(r.entity)].name) { acts.append(_Act(kind: .insert, entity: e, pk: r.pk, row: _Row(e, r.pk, r.version, r.values.map { v in moved(v, o) }))) } } }
        try commit(acts, author: nil, context: nil)
        identifier = o.identifier
    }
    private func moved(_ v: _Kept, _ o: _Shelf) -> _Kept {
        func one(_ l: _Link) -> _Link? { entity(o.sorts[Int(l.entity)].name).map { _Link(entity: $0, pk: l.pk) } }
        switch v { case .link(let l): return one(l).map { .link($0) } ?? .none; case .links(let all): return .links(all.compactMap(one)); default: return v }
    }
    /// Writes all of it into another file, which has its name when it is whole.
    func written(to path: String) throws {
        let aside = path + ".new"
        try? FileManager.default.removeItem(atPath: aside)
        let out = _Shelf(file: try _File(aside, new: true, readOnly: false), readOnly: false)
        (out.identifier, out.metadata, out.model) = (identifier, metadata, model)
        out.settle()
        try out.writeMeta()
        try out.take(self)
        out.file = nil
        guard rename(aside, path) == 0 else { throw POSIXError(.EIO) }
        _Shelf.forget(path)
    }

    // MARK: Rows

    func row(_ root: Int32, _ pk: Int64) -> _Row? { tables[Int(root)][pk] }
    func row(_ l: _Link) -> _Row? { tables[Int(sorts[Int(l.entity)].root)][l.pk] }
    private func apply(_ a: _Act) {
        let sort = sorts[Int(a.entity)], t = Int(sort.root), old = a.kind == .insert ? nil : tables[t][a.pk]
        if let old, old.readers & ~writer != 0 { for h in holders where old.readers & ~writer & h.bit != 0 { h.store()?._older.keep(_Key(table: number << 12 + Int32(t), pk: a.pk), old) } }
        a.row?.readers = writer
        if !isMemory, let r = a.row { for place in sort.alone { take(r, from: old, t, place) } }
        if let r = a.row { tables[t].put(r) } else { _ = tables[t].remove(a.pk) }
        for (key, known) in backs where key >> 32 == Int64(sort.root) {
            let place = Int(key & 0xFFFF_FFFF)
            var was: Int64?, now: Int64?
            if let old, place < old.values.count, case .link(let l) = old.values[place] { was = l.pk }
            if let r = a.row, place < r.values.count, case .link(let l) = r.values[place] { now = l.pk }
            if was == now { continue }
            if let was, let i = known.all[was]?.firstIndex(where: { $0.pk == a.pk }) { known.all[was]!.remove(at: i) }
            if let now { known.all[now, default: []].append(_Link(entity: a.entity, pk: a.pk)) }
        }
        for (key, known) in uniques where key >> 16 == Int(a.entity) {
            let places = sorts[key >> 16].unique[key & 0xFFFF]
            if let old, let k = values(old, places), known.all[k] == a.pk { known.all[k] = nil }
            if let r = a.row, let k = values(r, places) { known.all[k] = a.pk }
        }
    }
    /// Who comes into this row's relationship leaves that of another row.
    private func take(_ r: _Row, from old: _Row?, _ t: Int, _ place: Int) {
        guard place < r.values.count, case .links(let now) = r.values[place] else { return }
        var had = Set<Int64>()
        if let old, place < old.values.count, case .links(let l) = old.values[place] { had = Set(l.map(\.pk)) }
        let new = now.filter { !had.contains($0.pk) }
        if new.isEmpty { return }
        let key = Int64(t) << 32 | Int64(place)
        let known = owners[key] ?? {
            var all: [Int64: Int64] = [:]
            tables[t].each { r in if place < r.values.count, case .links(let l) = r.values[place] { for x in l { all[x.pk] = r.pk } } }
            let k = Known(all)
            owners[key] = k
            return k
        }()
        for x in new {
            if let was = known.all.updateValue(r.pk, forKey: x.pk), was != r.pk, let row = tables[t][was], place < row.values.count, case .links(let l) = row.values[place] {
                let left = l.filter { $0.pk != x.pk }
                var all = row.values
                all[place] = left.isEmpty ? .none : .links(left)
                tables[t].put(_Row(row.entity, row.pk, row.version, all))
            }
        }
    }
    /// The rows that have this one on the other side, by where that is kept
    func back(_ m: _Sort.Many, to pk: Int64) -> [_Link] {
        let key = Int64(m.root) << 32 | Int64(m.back)
        if let known = backs[key] { return known.all[pk] ?? [] }
        var all: [Int64: [_Link]] = [:]
        tables[Int(m.root)].each { r in if m.back < r.values.count, case .link(let l) = r.values[m.back] { all[l.pk, default: []].append(r.link) } }
        backs[key] = Known(all)
        return all[pk] ?? []
    }
    private func values(_ r: _Row, _ places: [Int]) -> [_Kept]? { let all = places.map { r.values[$0] }; return all.contains { $0.isNone } ? nil : all }
    /// Another row with the same values where there may be but one
    func twin(_ entity: Int32, _ which: Int, _ all: [_Kept]) -> Int64? {
        let key = Int(entity) << 16 | which
        if let known = uniques[key] { return known.all[all] }
        var found: [[_Kept]: Int64] = [:]
        let places = sorts[Int(entity)].unique[which]
        tables[Int(sorts[Int(entity)].root)].each { r in if r.entity == entity, let k = self.values(r, places) { found[k] = r.pk } }
        uniques[key] = Known(found)
        return found[all]
    }
    func next(_ root: Int32) -> Int64 { tables[Int(root)].last += 1; return tables[Int(root)].last }

    /// All or nothing: the file has it first.
    func commit(_ acts: [_Act], author: String?, context: String?, by s: NSPersistentStore? = nil) throws {
        saves += 1
        writer = s?._bit ?? 0
        defer { writer = 0 }
        let d = tracks ? _Deed(saves, first: told + 1, Date(), author, context, ProcessInfo.processInfo.processName, Bundle.main.bundleIdentifier ?? "", acts.map { a in var a = a; a.row = nil; return a }) : nil
        do { try write(saves, acts, d, with: s?._untold) } catch { saves -= 1; throw error }
        if let m = s?._untold { (metadata, s!._untold) = (m, nil) }
        for a in acts { apply(a) }
        if let s, !s._older.isEmpty { for a in acts { s._older.drop(_Key(table: s._base + sorts[Int(a.entity)].root, pk: a.pk)) } }
        if let d { deeds.append(d); told += acts.count }
    }
    func forgetDeeds(before n: Int) throws { deeds.removeAll { $0.number < n }; if let file { var w = _Writing(); w.number(n); try file.add(3, w) } }
    func forgetDeeds(_ gone: Set<Int>) throws { deeds.removeAll { gone.contains($0.number) }; if let file { var w = _Writing(); w.number(gone.count); for n in gone { w.number(n) }; try file.add(4, w) } }
    var lastDeed: Int { deeds.last?.number ?? saves }
    func together<T>(_ f: () throws -> T) rethrows -> T { guard let file, !readOnly else { return try f() }; return try file.locked { catchUp(); return try f() } }
}
extension _Reading { mutating func rest() -> Data { var d: [UInt8] = []; while !isAtEnd { d.append(one()) }; return Data(d) } }

extension _Kept: Hashable {
    public static func == (a: _Kept, b: _Kept) -> Bool { same(a, b) }
    public func hash(into h: inout Hasher) {
        switch self {
        case .whole(let n): h.combine(n)
        case .real(let d): h.combine(d)
        case .text(let s): h.combine(s)
        case .pair(let a, let b): h.combine(a); h.combine(b)
        case .link(let l): h.combine(l)
        case .any(let t): if let v = t.value as? AnyHashable { h.combine(v) }
        case .blob(let b): h.combine(b.count)
        default: break
        }
    }
}
