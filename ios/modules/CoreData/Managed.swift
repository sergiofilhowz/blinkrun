// What the compiler makes of `@NSManaged var name: String?`: `_managed(place)` to read it and `_manage(place, value)` to set it, in
// the form of its type.

/// A name, and where it is among what the last entity has that was asked
public final class _Place {
    let name: String
    private var entity: NSEntityDescription?, at = 0, isPrimitive = false
    public init(_ n: String) { name = n }
    func callAsFunction(_ o: NSManagedObject) -> Int {
        if entity === o.entity { return at }
        if let i = o.entity._place(name) { (entity, at) = (o.entity, i); return i }
        // `primitiveName` is the same without telling anybody.
        if name.hasPrefix("primitive"), let c = name.dropFirst(9).first, let i = o.entity._place(c.lowercased() + name.dropFirst(10)) { (entity, at, isPrimitive) = (o.entity, i, true); return i }
        fatalError("-[\(NSStringFromClass(type(of: o)).split(separator: ".").last ?? "") \(name)]: unrecognized selector sent to instance 0x\(String(UInt(bitPattern: ObjectIdentifier(o)), radix: 16))")
    }
    var isQuiet: Bool { isPrimitive }
}

extension NSManagedObject {
    public final class func _placed(_ name: String) -> _Place { _Place(name) }
    public final func _managed(_ p: _Place) -> String? { if case .text(let s) = _get(p(self)) { return s }; return nil }
    public final func _managed(_ p: _Place) -> String { _managed(p) ?? "" }
    private final func whole(_ p: _Place) -> Int64 { if case .whole(let n) = _get(p(self)) { return n }; return 0 }
    private final func real(_ p: _Place) -> Double { switch _get(p(self)) { case .real(let d): d; case .whole(let n): Double(n); default: 0 } }
    public final func _managed(_ p: _Place) -> Int64 { whole(p) }
    public final func _managed(_ p: _Place) -> Int32 { Int32(truncatingIfNeeded: whole(p)) }
    public final func _managed(_ p: _Place) -> Int16 { Int16(truncatingIfNeeded: whole(p)) }
    public final func _managed(_ p: _Place) -> Int { Int(whole(p)) }
    public final func _managed(_ p: _Place) -> Bool { whole(p) != 0 }
    public final func _managed(_ p: _Place) -> Double { real(p) }
    public final func _managed(_ p: _Place) -> Float { Float(real(p)) }
    public final func _managed(_ p: _Place) -> Date? { if case .real(let d) = _get(p(self)) { return Date(timeIntervalSinceReferenceDate: d) }; return nil }
    public final func _managed(_ p: _Place) -> Date { _managed(p) ?? _nothing(p) }
    public final func _managed(_ p: _Place) -> Data? { if case .blob(let b) = _get(p(self)) { return b.data }; return nil }
    public final func _managed(_ p: _Place) -> UUID? { _get(p(self)).uuid }
    /// Objective-C gives nothing here, and Swift ends the program when it meets it.
    private final func _nothing<T>(_ p: _Place) -> T { fatalError("Unexpectedly found nil while reading \(entity.name ?? "").\(p.name), whose type isn't optional") }
    public final func _managed<T: NSManagedObject>(_ p: _Place) -> T? {
        guard let o = _one(p(self)) else { return nil }
        return unsafeDowncast(o, to: T.self)
    }
    public final func _managed<T: NSManagedObject>(_ p: _Place) -> Set<T>? { Set(_many(p(self)).map { unsafeDowncast($0, to: T.self) }) }
    public final func _managed<T: NSManagedObject>(_ p: _Place) -> Set<T> { Set(_many(p(self)).map { unsafeDowncast($0, to: T.self) }) }
    public final func _managed<T: RawRepresentable>(_ p: _Place) -> T where T.RawValue: FixedWidthInteger { T(rawValue: T.RawValue(truncatingIfNeeded: whole(p))) ?? unsafeBitCast(T.RawValue(truncatingIfNeeded: whole(p)), to: T.self) }
    /// As the type says, also a set or an ordered one of what it is related to. A text that is kept may be wanted as what only its object is, `any NSCoding`.
    private final func _cast<T>(_ p: _Place) -> T? { _plain(p(self)).flatMap { $0 as? T ?? ($0 as AnyObject) as? T } }
    // Without these any object would be taken for one that is managed. A set has none of its own, which would be taken for any object as well.
    public final func _managed(_ p: _Place) -> NSObject? { _cast(p) }
    public final func _managed(_ p: _Place) -> NSObject { _cast(p) ?? _nothing(p) }
    public final func _managed(_ p: _Place) -> AnyObject? { _plain(p(self)).map { $0 as AnyObject } }
    public final func _managed(_ p: _Place) -> AnyObject { _managed(p) ?? _nothing(p) }
    public final func _managed<T>(_ p: _Place) -> T? { _cast(p) }
    public final func _managed<T>(_ p: _Place) -> T { _cast(p) ?? _nothing(p) }

    private final func put(_ p: _Place, _ v: _Kept) { let i = p(self); if p.isQuiet { if _state.contains(.fault) { _fire() }; _values[i] = v } else { _set(i, v) } }
    public final func _manage(_ p: _Place, _ v: String?) { put(p, v.map { .text($0) } ?? .none) }
    public final func _manage(_ p: _Place, _ v: Int64) { put(p, .whole(v)) }
    public final func _manage(_ p: _Place, _ v: Int32) { put(p, .whole(Int64(v))) }
    public final func _manage(_ p: _Place, _ v: Int16) { put(p, .whole(Int64(v))) }
    public final func _manage(_ p: _Place, _ v: Int) { put(p, .whole(Int64(v))) }
    public final func _manage(_ p: _Place, _ v: Bool) { put(p, .whole(v ? 1 : 0)) }
    public final func _manage(_ p: _Place, _ v: Double) { put(p, .real(v)) }
    public final func _manage(_ p: _Place, _ v: Float) { put(p, .real(Double(v))) }
    public final func _manage(_ p: _Place, _ v: Date?) { put(p, v.map { .real($0.timeIntervalSinceReferenceDate) } ?? .none) }
    public final func _manage(_ p: _Place, _ v: Data?) { put(p, v.map { .blob(_Blob($0)) } ?? .none) }
    public final func _manage(_ p: _Place, _ v: UUID?) { put(p, v.map { _Kept($0) } ?? .none) }
    public final func _manage(_ p: _Place, _ v: NSManagedObject?) { put(p, v.map { .one($0) } ?? .none) }
    public final func _manage<T: NSManagedObject>(_ p: _Place, _ v: Set<T>?) { let m = _Many(); for o in v ?? [] { m.add(o) }; put(p, .many(m)) }
    public final func _manage<T: RawRepresentable>(_ p: _Place, _ v: T) where T.RawValue: FixedWidthInteger { put(p, .whole(Int64(truncatingIfNeeded: v.rawValue))) }
    public final func _manage<T>(_ p: _Place, _ v: T) { let i = p(self); put(p, _taken(_unwrapped(v), entity._all[i])) }

    /// `addToTags`, `removeFromTags`, `insertIntoTags`, `replaceTags`, as the classes that Xcode writes have them
    public final func _managedDo(_ name: String, _ given: [Any]) {
        var words = name[...], what = ""
        for w in ["addTo", "removeFrom", "insertInto", "replace"] where name.hasPrefix(w) { what = w; words = name.dropFirst(w.count) }
        let first = words.prefix(1).lowercased() + words.dropFirst()
        guard !what.isEmpty, let i = entity._place(first) ?? entity._place(String(words)), let r = entity._all[i] as? NSRelationshipDescription else { fatalError("-[\(entity.managedObjectClassName ?? "") \(name)]: unrecognized selector sent to instance") }
        var all = _many(i)
        func list(_ v: Any) -> [NSManagedObject] { (v as? NSManagedObject).map { [$0] } ?? (v as? NSSet)?.allObjects.compactMap { $0 as? NSManagedObject } ?? (v as? NSOrderedSet)?.array.compactMap { $0 as? NSManagedObject } ?? (v as? [NSManagedObject]) ?? (v as? Set<NSManagedObject>).map { Array($0) } ?? [] }
        func places(_ v: Any) -> [Int] { (v as? Int).map { [$0] } ?? (v as? NSIndexSet).map { s in var a: [Int] = []; s.enumerate { i, _ in a.append(i) }; return a } ?? (v as? IndexSet).map { Array($0) } ?? [] }
        switch what {
        case "addTo":
            let new = list(given[0])
            // One more in a large relationship is no reason to copy it.
            for o in new { _add(i, r, o) }
            return
        case "removeFrom":
            if given[0] is Int || given[0] is NSIndexSet || given[0] is IndexSet { for p in places(given[0]).reversed() { all.remove(at: p) } } else { for o in list(given[0]) { _take(i, r, o) }; return }
        case "insertInto": for (p, o) in zip(places(given[1]), list(given[0])) { all.removeAll { $0 === o }; all.insert(o, at: min(p, all.count)) }
        default: for (p, o) in zip(places(given[0]), list(given[1])) { all[p] = o }
        }
        _set(i, .many(_Many(all)))
    }
}
