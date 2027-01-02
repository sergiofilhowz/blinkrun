import Combine

// One thing that an app keeps. Until somebody asks for what it has it is a fault: it knows who it is, and the store knows the rest.

public struct _Key: Hashable, Sendable { let table: Int32, pk: Int64 }

open class NSManagedObjectID: NSObject, NSCopying, @unchecked Sendable {
    public final let entity: NSEntityDescription
    private final weak var store: NSPersistentStore?
    private final let of: String
    final let _key: _Key
    nonisolated(unsafe) private static var last: Int64 = 0
    /// Of an object that no store has yet
    init(new e: NSEntityDescription) { NSManagedObjectID.last -= 1; (entity, store, of, _key) = (e, nil, "", _Key(table: -1, pk: NSManagedObjectID.last)) }
    init(_ i: NSManagedObjectID, _ e: NSEntityDescription) { (entity, store, of, _key) = (e, nil, "", i._key) }
    init(_ e: NSEntityDescription, _ s: NSPersistentStore, _ k: _Key) { (entity, store, of, _key) = (e, s, s.identifier, k) }
    open var persistentStore: NSPersistentStore? { store }
    open var isTemporaryID: Bool { _key.table < 0 }
    open func uriRepresentation() -> URL { URL(string: _text)! }
    public final var _text: String { isTemporaryID ? "x-coredata:///\(entity.name ?? "")/t\(NSManagedObjectID.run)\(1 - _key.pk)" : what.map { "x-coredata://\(NSManagedObjectID._safe(of))/\(entity.name ?? "")/p\(NSManagedObjectID._safe("\($0)"))" } ?? "x-coredata://\(of)/\(entity.name ?? "")/p\(_key.pk)" }
    public static func _safe(_ s: String) -> String { s.addingPercentEncoding(withAllowedCharacters: CharacterSet.urlPathAllowed.subtracting(CharacterSet(charactersIn: "/"))) ?? s }
    private final var what: Any? { NSPersistentStore._hasOwn ? store?._said?.all[_key]?.what : nil }
    /// Temporary ones are told apart from those of another run.
    private static let run = UUID().uuidString
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSManagedObjectID).map { $0._key == _key } ?? false }
    open override var hash: Int { Int(truncatingIfNeeded: _key.pk) ^ Int(_key.table) << 40 }
    open override var description: String { "0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16)) <\(_text)>" }
    /// Which one it is among those of its store, or of those that are in none; and the same of what `_text` said.
    public final var _number: Int64 { what == nil ? _key.pk : NSManagedObjectID._number(_text) }
    public static func _number(_ text: String) -> Int64 { let n = text[(text.lastIndex(of: "/") ?? text.startIndex)...].dropFirst(); return n.first == "p" ? Int64(n.dropFirst()) ?? Int64(n.hashValue) : 1 - (Int64(n.dropFirst(1 + run.count)) ?? 1) }
    public final func _is(_ o: NSManagedObjectID) -> Bool { _key == o._key }
}
@_foreign public struct NSSnapshotEventType: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let undoInsertion = Self(rawValue: 2), undoDeletion = Self(rawValue: 4), undoUpdate = Self(rawValue: 8), rollback = Self(rawValue: 16), refresh = Self(rawValue: 32), mergePolicy = Self(rawValue: 64)
}

/// Which of its properties somebody has set
struct _Marks {
    private var low: UInt64 = 0, high = Set<Int>()
    var isEmpty: Bool { low == 0 && high.isEmpty }
    subscript(i: Int) -> Bool {
        get { i < 64 ? low >> UInt64(i) & 1 == 1 : high.contains(i) }
        set { if i < 64 { if newValue { low |= 1 << UInt64(i) } else { low &= ~(1 << UInt64(i)) } } else if newValue { high.insert(i) } else { high.remove(i) } }
    }
    var all: [Int] { (0..<64).filter { low >> UInt64($0) & 1 == 1 } + high.sorted() }
}

open class NSManagedObject: NSObject, ObservableObject, @unchecked Sendable {
    /// What is so of it in its context
    struct State: OptionSet { let rawValue: UInt8; init(rawValue: UInt8) { self.rawValue = rawValue }; static let inserted = Self(rawValue: 1), updated = Self(rawValue: 2), deleted = Self(rawValue: 4), fault = Self(rawValue: 8), gone = Self(rawValue: 16), quiet = Self(rawValue: 32), waking = Self(rawValue: 64) }
    /// What it was before the event that is being dealt with
    struct Before { let values: [_Kept], state: State, marks: _Marks }

    public final private(set) var entity: NSEntityDescription
    final unowned(unsafe) var _context: NSManagedObjectContext?
    final var _id: NSManagedObjectID
    final var _values: [_Kept] = []
    /// What the store, or the context above, had when it was last asked
    final var _row: _Row?
    /// The same of a fault: nothing of it is there, but its store knows that somebody goes by this row
    final var _seen: _Row?
    final var _state: State = []
    final var _marks = _Marks()
    final var _before: Before?
    /// Who stands for it in SwiftData, and the same while nobody else may keep it: as long as it has changes
    public final weak var _model: AnyObject?
    public final var _held: AnyObject?

    /// An object that is known already is made here, as `init` is the same for all of them.
    nonisolated(unsafe) static var found: (NSManagedObjectID, NSManagedObjectContext)?

    public init(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) {
        self.entity = entity
        if let (id, c) = NSManagedObject.found {
            NSManagedObject.found = nil
            (_id, _context, _state) = (id, c, .fault)
            super.init()
            return
        }
        if entity.isAbstract { fatalError("Cannot create object with abstract entity '\(entity.name ?? "")'") }
        _id = NSManagedObjectID(new: entity)
        _values = entity._beginning
        super.init()
        context?.insert(self)
    }
    public convenience init(context: NSManagedObjectContext) {
        let me = type(of: self) as NSManagedObject.Type
        guard let e = context._modelHere?._entity(of: me) ?? me._entity else { fatalError("An NSManagedObject of class '\(NSStringFromClass(me))' must have a valid NSEntityDescription.") }
        self.init(entity: e, insertInto: context)
    }
    deinit {
        guard let _context else { return }
        if !_state.contains(.fault) { willTurnIntoFault(); didTurnIntoFault() }
        _context._forget(self)
    }

    private final class var _entity: NSEntityDescription? { NSPersistentStoreCoordinator._models.reversed().lazy.compactMap { $0()?._entity(of: self) }.first }
    open class func entity() -> NSEntityDescription {
        // Apple's gives nothing here, which Swift can't see: what it is asked for is nothing as well.
        guard let e = _entity else { NSLog("CoreData: error: +[%@ entity] Failed to find a unique match for an NSEntityDescription to a managed object subclass", NSStringFromClass(self)); return NSEntityDescription() }
        return e
    }
    open class func fetchRequest() -> NSFetchRequest<any NSFetchRequestResult> { NSFetchRequest(entityName: _entity?.name ?? NSStringFromClass(self).split(separator: ".").last.map(String.init)!) }
    open class var contextShouldIgnoreUnmodeledPropertyChanges: Bool { true }

    open var managedObjectContext: NSManagedObjectContext? { _context }
    open var objectID: NSManagedObjectID { _id }
    open var isInserted: Bool { _state.contains(.inserted) }
    open var isUpdated: Bool { _state.contains(.updated) && !_state.contains(.inserted) && !_state.contains(.deleted) }
    open var isDeleted: Bool { _state.contains(.deleted) }
    open var isFault: Bool { _state.contains(.fault) }
    open var hasChanges: Bool { !_state.intersection([.inserted, .updated, .deleted]).isEmpty }
    open var hasPersistentChangedValues: Bool { isInserted || _marks.all.contains { !entity._all[$0].isTransient && !_isSame($0) } }
    open var faultingState: Int { isFault ? 1 : 0 }

    final var _told: ObservableObjectPublisher?
    /// Who is asked for its values by those who are told that it has others: it says nothing more of them.
    nonisolated(unsafe) static var _asked: NSManagedObject?
    /// Something will be different: the property in this place, or any of them if it is below 0.
    open func _willChange(_ i: Int) { _told?.send() }
    /// Tells who watches keys of it, all of them or those in these places, around a change that comes at once. The first key hears first
    /// that something will be different, and last that it is. Who has `nothing` after it has become a fault, and isn't asked.
    final func _tells(_ places: [Int]? = nil, nothing: Bool = false, _ change: () -> Void) {
        guard let told = _dynamicTold, _isWatched(self) else { change(); return }
        let all = entity._all, names = places.map { $0.map { all[$0].name } } ?? all.map(\.name)
        for n in names { told(self, n, true) }
        change()
        // Whoever heard of it may have been the last to watch.
        for n in names.reversed() { if nothing { _tellsOf(self, n, false, nothing: true) } else { _dynamicTold?(self, n, false) } }
    }
    /// Tells of one that comes into a relationship to many, or goes.
    private func _tellsPart(_ r: NSRelationshipDescription, _ kind: NSKeyValueChange, _ o: NSManagedObject, at: Int?, _ before: Bool) {
        if _dynamicTold != nil, _isWatched(self) { Foundation._tellsPart(self, r.name, before, kind, at: r.isOrdered ? IndexSet(integer: at ?? 0) : nil, [o]) }
    }
    public final var objectWillChange: ObservableObjectPublisher { if let _told { return _told }; let p = ObservableObjectPublisher(); _told = p; return p }

    // MARK: What happens to it

    open func awakeFromFetch() {}
    open func awakeFromInsert() {}
    open func awake(fromSnapshotEvents flags: NSSnapshotEventType) {}
    open func prepareForDeletion() {}
    open func willSave() {}
    open func didSave() {}
    open func willTurnIntoFault() {}
    open func didTurnIntoFault() {}

    // MARK: What it has

    /// It is asked for what it has, which nobody knows any more: its context is gone, or the store has no such row. Here it goes on with nothing in it.
    open func _isLost(_ c: NSManagedObjectContext?) {}
    /// Becomes what the store has of it.
    final func _fire() {
        guard let c = _context else {
            // One whose context is gone stays a fault, and has nothing.
            if _state.contains(.gone) { _isLost(nil); if _values.isEmpty { _values = entity._nothing }; return }
            _state.remove(.fault)
            _values = entity._beginning
            return
        }
        guard let r = c._newest(self) else {
            _isLost(c)
            guard c.shouldHandleInaccessibleFault(self, for: _id, triggeredByProperty: nil) else { fatalError("CoreData could not fulfill a fault for '\(_id)'") }
            _state.remove(.fault)
            _state.insert(.gone)
            _values = entity._nothing
            c._lost(self)
            return
        }
        if _dynamicTold != nil, Self._asked !== self, _isWatched(self) {
            // As long as it is a fault its keys have nothing.
            _values = entity._nothing
            _state.remove(.fault)
            _tells { (_row, _seen, _values) = (r, nil, r.values) }
        } else {
            (_row, _seen, _values) = (r, nil, r.values)
            _state.remove(.fault)
        }
        _quietly { awakeFromFetch() }
    }
    final func _quietly(_ f: () -> Void) { let was = _state.contains(.quiet); _state.insert(.quiet); f(); if !was { _state.remove(.quiet) } }
    /// What is in this place, in the form that objects have it
    public final func _get(_ i: Int) -> _Kept {
        if _state.contains(.fault) { _fire() }
        let v = _values[i]
        switch v {
        case .link(let l):
            let o = _context.flatMap { $0._object(l, near: self) }
            let now = o.map { _Kept.one($0) } ?? .none
            _values[i] = now
            return now
        case .none, .links:
            guard let r = entity._all[i] as? NSRelationshipDescription, r.isToMany else { return v }
            let now = _Kept.many(_context?._members(of: self, r, v))
            _values[i] = now
            return now
        case .blob(let b):
            guard let a = entity._all[i] as? NSAttributeDescription, a.attributeType == .transformableAttributeType else { return v }
            let now = _Turning.back(b.data, a)
            _values[i] = now
            return now
        case .any(let t) where _state.contains(.gone): return (t.value as? _Gone).map { $0.object.map { .one($0) } ?? .none } ?? v
        default: return v
        }
    }
    /// The same, for what wants neither objects nor what is made of bytes: whether anything is there
    final func _isSame(_ i: Int) -> Bool {
        guard let r = _row else { return false }
        if case .many = _values[i] { return Set(_many(i).map(\._id)) == Set(_committed(i).map { ($0 as? _Many)?.list.map(\._id) ?? [] } ?? []) }
        let there = r.values[i], now = _values[i]
        if case .one(let o) = now { if case .link(let l) = there { return _context?._key(l, near: self) == o._id._key }; return false }
        if case .any(let t) = now, case .blob(let b) = there { return t.bytes.map { $0 == b.data } ?? false }
        return _Kept.same(there, now)
    }
    private func _committed(_ i: Int) -> Any? { guard let r = _row, let d = entity._all[i] as? NSRelationshipDescription else { return nil }; return _context?._members(of: self, d, r.values[i], committed: true) }
    final func _many(_ i: Int) -> [NSManagedObject] { if case .many(let m) = _get(i) { return m?.list ?? [] }; return [] }
    public final func _one(_ i: Int) -> NSManagedObject? { if case .one(let o) = _get(i) { return o }; return nil }

    /// Becomes one of another entity that says the same of it, in a model of a container. What it belongs together with is taken out of it
    /// for who puts it back.
    public final func _become(_ e: NSEntityDescription) -> [(Int, _Kept)] {
        var links: [(Int, _Kept)] = []
        for (i, p) in entity._all.enumerated() where p is NSRelationshipDescription {
            if case .any = _values[i] { _values[i] = _get(i) }
            switch _values[i] { case .one: links.append((i, _values[i])); _values[i] = .none; case .many(let m?) where m.count > 0: links.append((i, _values[i])); _values[i] = .many(nil); default: break }
        }
        if e !== entity { entity = e; _id = NSManagedObjectID(_id, e) }
        return links
    }
    /// Notes that something will be different, before it is.
    final func _touch(_ i: Int) {
        if _state.contains(.quiet) { return }
        if _before == nil, let _context { _before = Before(values: _values, state: _state, marks: _marks); _context._waits(self) }
        _marks[i] = true
        if !_state.contains(.updated) { _state.insert(.updated); _context?._note(self) }
        _willChange(i)
    }
    /// Puts a value into its place, and tells who is on the other side.
    public final func _set(_ i: Int, _ v: _Kept) {
        if _state.contains(.fault) { _fire() }
        let p = entity._all[i]
        if let r = p as? NSRelationshipDescription { _relate(i, r, v); return }
        _dynamicTold?(self, p.name, true)
        _touch(i)
        _values[i] = v
        _dynamicTold?(self, p.name, false)
    }
    /// Sets a relationship: who isn't on the other side any more hears of it, and who is there now.
    private func _relate(_ i: Int, _ r: NSRelationshipDescription, _ v: _Kept) {
        _dynamicTold?(self, r.name, true)
        if r.isToMany {
            let was = _many(i)
            var now: [NSManagedObject] = []
            if case .many(let m) = v { now = m?.list ?? [] }
            for o in now { _belongs(o, r) }
            _touch(i)
            let kept = _Many(now)
            _values[i] = .many(kept)
            if let back = r.inverseRelationship {
                let before = _Many(was)
                for o in was where kept.place(o) == nil { o._lose(back, self) }
                for o in now where before.place(o) == nil { o._gain(back, self) }
            }
        } else {
            let was = _one(i)
            var now: NSManagedObject?
            if case .one(let o) = v { now = o; _belongs(o, r) }
            _touch(i)
            _values[i] = v
            if was !== now, let back = r.inverseRelationship { was?._lose(back, self); now?._gain(back, self) }
        }
        _dynamicTold?(self, r.name, false)
    }
    private func _belongs(_ o: NSManagedObject, _ r: NSRelationshipDescription) {
        if let a = _context, let b = o._context, a !== b { fatalError("Illegal attempt to establish a relationship '\(r.name)' between objects in different contexts (source = \(self) , destination = \(o))") }
        if let to = r.destinationEntity, !o.entity.isKindOf(entity: to) { fatalError("Unacceptable type of value for to-\(r.isToMany ? "many" : "one") relationship: property = \"\(r.name)\"; desired type = \(to.managedObjectClassName ?? ""); given type = \(NSStringFromClass(type(of: o))); value = \(o).") }
        // Who belongs to an object of a context comes into it too.
        if let c = _context, o._context == nil, !o._state.contains(.gone) { c.insert(o) }
    }
    /// One more, and one less, of a relationship to many
    final func _add(_ i: Int, _ r: NSRelationshipDescription, _ o: NSManagedObject) {
        _ = _get(i)
        _belongs(o, r)
        guard case .many(let m) = _values[i], m?.place(o) == nil else { return }
        _gain(r, o)
        if let back = r.inverseRelationship { o._gain(back, self) }
    }
    final func _take(_ i: Int, _ r: NSRelationshipDescription, _ o: NSManagedObject) {
        _ = _get(i)
        guard case .many(let m?) = _values[i], m.place(o) != nil else { return }
        _lose(r, o)
        if let back = r.inverseRelationship { o._lose(back, self) }
    }
    /// The other side says that they belong together no more.
    final func _lose(_ r: NSRelationshipDescription, _ o: NSManagedObject) {
        if _state.contains(.gone) { return }
        if _state.contains(.fault) { _fire() }
        let i = r._at
        if r.isToMany {
            guard case .many(let m?) = _get(i), let at = m.place(o) else { return }
            _tellsPart(r, .removal, o, at: at, true)
            _touch(i)
            let c = _own(m, i)
            c.remove(o, ordered: r._keepsOrder)
            _tellsPart(r, .removal, o, at: at, false)
        } else if _one(i) === o {
            _dynamicTold?(self, r.name, true)
            _touch(i)
            _values[i] = .none
            _dynamicTold?(self, r.name, false)
        }
    }
    final func _gain(_ r: NSRelationshipDescription, _ o: NSManagedObject) {
        if _state.contains(.fault) { _fire() }
        let i = r._at
        if r.isToMany {
            guard case .many(let m) = _get(i), m?.place(o) == nil else { return }
            _tellsPart(r, .insertion, o, at: m?.count ?? 0, true)
            _touch(i)
            if let m { _own(m, i).add(o) } else { _values[i] = .many(_Many([o])) }
            _tellsPart(r, .insertion, o, at: m?.count ?? 0, false)
        } else {
            let was = _one(i)
            if was === o { return }
            _dynamicTold?(self, r.name, true)
            _touch(i)
            _values[i] = .one(o)
            if let was, let back = r.inverseRelationship { was._lose(back, self) }
            _dynamicTold?(self, r.name, false)
        }
    }
    /// The list that may be changed: what it was before the event stays as it is.
    private func _own(_ m: _Many, _ i: Int) -> _Many {
        if let b = _before, i < b.values.count, case .many(let was) = b.values[i], was === m { let c = m.copied(); _values[i] = .many(c); return c }
        return m
    }

    /// A set that says whose it is
    final func _related(_ i: Int) -> NSSet {
        return _NSFaultingMutableSet(self, i, isThere: _has(i))
    }

    /// Whether it has the other side of a relationship already
    final func _has(_ i: Int) -> Bool {
        if _state.contains(.fault) || i >= _values.count { return false }
        switch _values[i] { case .link, .links: return false; case .none: return (entity._all[i] as? NSRelationshipDescription)?.isToMany != true; default: return true }
    }

    /// Has the other sides of these relationships, one after the other.
    final func _fetchAhead(_ path: ArraySlice<String>) {
        guard let k = path.first, let i = entity._place(k), let r = entity._all[i] as? NSRelationshipDescription else { return }
        for o in r.isToMany ? _many(i) : _one(i).map { [$0] } ?? [] { o._fetchAhead(path.dropFirst()) }
    }

    // MARK: By the names

    /// As the key gives it
    final func _plain(_ i: Int) -> Any? {
        let p = entity._all[i]
        if let r = p as? NSRelationshipDescription, r.isToMany, !r.isOrdered { return _related(i) }
        switch _get(i) {
        case .one(let o): return o
        case .many(let m): return NSOrderedSet(array: m?.list ?? [])
        case .none where p is NSFetchedPropertyDescription: return _context?._fetched(self, p as! NSFetchedPropertyDescription)
        case let v: return v.plain((p as? NSAttributeDescription)?.attributeType ?? .undefinedAttributeType)
        }
    }
    /// What the key was given, as it is kept
    final func _taken(_ v: Any?, _ p: NSPropertyDescription) -> _Kept {
        if let a = p as? NSAttributeDescription { return _Kept(v, as: a) }
        guard let r = p as? NSRelationshipDescription, let v, !(v is NSNull) else { return p is NSRelationshipDescription && (p as! NSRelationshipDescription).isToMany ? .many(nil) : .none }
        func wrong() -> Never { fatalError("Unacceptable type of value for to-\(r.isToMany ? "many" : "one") relationship: property = \"\(r.name)\"; desired type = \(r.isToMany ? r.isOrdered ? "NSOrderedSet" : "NSSet" : r.destinationEntity?.managedObjectClassName ?? ""); given type = \(type(of: v)); value = \(v).") }
        if !r.isToMany { guard let o = v as? NSManagedObject else { wrong() }; return .one(o) }
        let all: [Any]
        if let s = v as? NSOrderedSet { all = s.array } else if let s = v as? NSSet { all = s.allObjects } else if let s = v as? Set<NSManagedObject> { all = Array(s) } else if let s = v as? [NSManagedObject] { all = s } else { wrong() }
        let m = _Many()
        for x in all { guard let o = x as? NSManagedObject else { wrong() }; m.add(o) }
        return .many(m)
    }
    open override func value(forKey key: String) -> Any? { if let i = entity._place(key) { return _plain(i).map { $0 as AnyObject } }; return super.value(forKey: key) }
    open override func setValue(_ v: Any?, forKey key: String) {
        guard let i = entity._place(key) else { return super.setValue(v, forKey: key) }
        _set(i, _taken(v, entity._all[i]))
    }
    open override func value(forUndefinedKey key: String) -> Any? { fatalError("[<\(NSStringFromClass(type(of: self))) 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))> valueForUndefinedKey:]: the entity \(entity.name ?? "") is not key value coding-compliant for the key \"\(key)\".") }
    open override func setValue(_ value: Any?, forUndefinedKey key: String) { fatalError("[<\(NSStringFromClass(type(of: self))) 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))> setValue:forUndefinedKey:]: the entity \(entity.name ?? "") is not key value coding-compliant for the key \"\(key)\".") }
    open func primitiveValue(forKey key: String) -> Any? { guard let i = entity._place(key) else { return value(forUndefinedKey: key) }; return _plain(i).map { $0 as AnyObject } }
    open func setPrimitiveValue(_ v: Any?, forKey key: String) {
        guard let i = entity._place(key) else { return setValue(v, forUndefinedKey: key) }
        if _state.contains(.fault) { _fire() }
        _values[i] = _taken(v, entity._all[i])
    }
    open func willAccessValue(forKey key: String?) { if _state.contains(.fault) { _fire() } }
    open func didAccessValue(forKey key: String?) {}
    private var _changing: [Int: [NSManagedObject]] { get { _context?._changing[ObjectIdentifier(self)] ?? [:] } set { _context?._changing[ObjectIdentifier(self)] = newValue.isEmpty ? nil : newValue } }
    /// Who writes a setter by hand says so before and after: then it counts as set.
    open override func willChangeValue(forKey key: String) {
        super.willChangeValue(forKey: key)
        guard let i = entity._place(key) else { return }
        if _state.contains(.fault) { _fire() }
        if let r = entity._all[i] as? NSRelationshipDescription { _changing[i] = r.isToMany ? _many(i) : _one(i).map { [$0] } ?? [] }
        _touch(i)
    }
    open override func didChangeValue(forKey key: String) {
        if let i = entity._place(key), let r = entity._all[i] as? NSRelationshipDescription, let was = _changing[i] {
            _changing[i] = nil
            let now = r.isToMany ? _many(i) : _one(i).map { [$0] } ?? []
            if let back = r.inverseRelationship {
                for o in was where !now.contains(where: { $0 === o }) { o._lose(back, self) }
                for o in now where !was.contains(where: { $0 === o }) { o._gain(back, self) }
            }
        }
        super.didChangeValue(forKey: key)
    }
    open override func willChangeValue(forKey key: String, withSetMutation m: NSKeyValueSetMutationKind, using objects: Set<AnyHashable>) { willChangeValue(forKey: key) }
    open override func didChangeValue(forKey key: String, withSetMutation m: NSKeyValueSetMutationKind, using objects: Set<AnyHashable>) { didChangeValue(forKey: key) }
    open override func mutableSetValue(forKey key: String) -> NSMutableSet { guard let i = entity._place(key) else { return value(forUndefinedKey: key) as! NSMutableSet }; return LiveSet(self, i) }
    open override func mutableOrderedSetValue(forKey key: String) -> NSMutableOrderedSet { guard let i = entity._place(key) else { return value(forUndefinedKey: key) as! NSMutableOrderedSet }; return LiveOrderedSet(self, i) }

    open func hasFault(forRelationshipNamed key: String) -> Bool {
        guard let i = entity._place(key), let r = entity._all[i] as? NSRelationshipDescription else { return false }
        if isFault { return true }
        switch _values[i] { case .link, .links: return true; case .none: return r.isToMany; case .one(let o): return o.isFault; default: return false }
    }
    open func objectIDs(forRelationshipNamed key: String) -> [NSManagedObjectID] { entity._place(key).map { i in (entity._all[i] as? NSRelationshipDescription)?.isToMany == true ? (_has(i) ? _many(i) : _others(i)).map(\._id) : _one(i).map { [$0._id] } ?? [] } ?? [] }
    /// Who is on the other side of a relationship to many that it hasn't been asked for, which it stays
    private func _others(_ i: Int) -> [NSManagedObject] { if _state.contains(.fault) { _fire() }; return _context?._members(of: self, entity._all[i] as! NSRelationshipDescription, _values[i]).list ?? [] }
    open func changedValues() -> [String: Any] { Dictionary(_marks.all.filter { isInserted || !_isSame($0) }.map { (entity._all[$0].name, _plain($0) ?? NSNull()) }) { $1 } }
    open func changedValuesForCurrentEvent() -> [String: Any] {
        guard let b = _before else { return [:] }
        return Dictionary(_marks.all.filter { !b.marks[$0] || $0 < b.values.count && !_Kept.same(b.values[$0], _values[$0]) }.map { i in
            let old: Any? = i < b.values.count ? _past(b.values[i], i) : nil
            return (entity._all[i].name, old ?? NSNull())
        }) { $1 }
    }
    private func _past(_ v: _Kept, _ i: Int) -> Any? {
        switch v {
        case .one(let o): o
        case .many(let m): NSSet(array: m?.list ?? [])
        case .link(let l): _context?._object(l, near: self)
        case .links: _context.map { NSSet(array: $0._members(of: self, entity._all[i] as! NSRelationshipDescription, v, committed: true).list) }
        case .blob(let b) where (entity._all[i] as? NSAttributeDescription)?.attributeType == .transformableAttributeType: _Turning.back(b.data, entity._all[i] as! NSAttributeDescription).plain(.transformableAttributeType)
        default: v.plain((entity._all[i] as? NSAttributeDescription)?.attributeType ?? .undefinedAttributeType)
        }
    }
    open func committedValues(forKeys keys: [String]?) -> [String: Any] {
        willAccessValue(forKey: nil)
        guard let r = _row else { return [:] }
        var out: [String: Any] = [:]
        for k in keys ?? entity._all.map(\.name) {
            guard let i = entity._place(k) else { continue }
            if let d = entity._all[i] as? NSRelationshipDescription, d.isToMany { out[k] = NSSet(array: (_context?._members(of: self, d, r.values[i], committed: true).list) ?? []) } else { out[k] = _past(r.values[i], i) ?? NSNull() }
        }
        return out
    }

    // MARK: Whether it may be saved

    open override func validateValue(_ value: AutoreleasingUnsafeMutablePointer<AnyObject?>, forKey key: String) throws {
        guard let i = entity._place(key) else { return }
        let bad = _wrong(i, _taken(value.pointee, entity._all[i]), value.pointee)
        if !bad.isEmpty { throw _several(bad) }
        if let ask = entity._asked(of: self).first(where: { $0.0 == i })?.1, let other = try _ask(ask, value.pointee) { value.pointee = other is NSNull ? nil : other as AnyObject }
    }
    open func validateForInsert() throws { try _validate() }
    open func validateForUpdate() throws { try _validate() }
    open func validateForDelete() throws { let all = _denied(); if !all.isEmpty { throw _several(all) } }

    open override var description: String { "<\(entity._objectType == nil || entity.managedObjectModel?._isSwiftData != true ? NSStringFromClass(type(of: self)).split(separator: ".").last ?? "" : "NSManagedObject"): 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))> (entity: \(entity.name ?? ""); id: \(_id); data: \(_listed))" }
    private var _listed: String {
        if isFault { return "<fault>" }
        func one(_ i: Int) -> String {
            let p = entity._all[i]
            func id(_ o: NSManagedObject) -> String { "\"\(o._id)\"" }
            switch _values[i] {
            case .many(let m): return (m?.list ?? []).isEmpty ? "    (\n    )" : "    (\n" + m!.list.map { "        \(id($0))" }.joined(separator: ",\n") + "\n    )"
            case .one(let o): return id(o)
            case .link(let l): return _context?._object(l, near: self).map(id) ?? "nil"
            case .links: return "\"<relationship fault: 0x0 '\(p.name)'>\""
            case .none: return (p as? NSRelationshipDescription)?.isToMany == true ? "\"<relationship fault: 0x0 '\(p.name)'>\"" : "nil"
            default: return NSDictionary(dictionary: ["": _plain(i) ?? NSNull()]).description.split(separator: "=", maxSplits: 1).last.map { String($0.dropFirst().prefix { $0 != "\n" }.dropLast()) } ?? ""
            }
        }
        return "{\n" + entity._all.indices.map { "    \(entity._all[$0].name) = \(one($0));\n" }.joined() + "}"
    }
}
extension NSRelationshipDescription { final var _keepsOrder: Bool { isOrdered || entity.managedObjectModel?._isSwiftData ?? false } }

/// What a relationship to many gives, under the name that Apple's has. Its objects are looked for when it is first asked for one of them, and until then
/// it says so.
final class _NSFaultingMutableSet: NSSet, @unchecked Sendable {
    private var of: NSManagedObject!, at = 0, isThere = true
    convenience init(_ o: NSManagedObject, _ i: Int, isThere: Bool) {
        self.init()
        (of, at, self.isThere) = (o, i, isThere)
        if isThere { _fill(o._many(i)) }
    }
    override var _isOurs: Bool { if !isThere { isThere = true; _fill(of._many(at)) }; return true }
    override var count: Int { _isOurs ? super.count : 0 }
    override var description: String {
        let whose = "Relationship '\(of.entity._all[at].name)'", object = "on managed object (0x\(String(UInt(bitPattern: ObjectIdentifier(of)), radix: 16))) \(of.description)"
        return isThere ? "\(whose) \(object) with objects \(super.description)" : "\(whose) fault \(object)"
    }
}
/// What is at a key of an object, for who wants to change it in place
private final class LiveSet: NSMutableSet, @unchecked Sendable {
    private var of: NSManagedObject?, at = 0
    convenience init(_ o: NSManagedObject, _ i: Int) { self.init(array: o._many(i)); (of, at) = (o, i) }
    override var _isOurs: Bool { true }
    override func _changed() {
        guard let of else { return }
        let was = Set(of._many(at) as [AnyHashable]), now = Set(allObjects.compactMap { $0 as? NSManagedObject } as [AnyHashable]), name = of.entity._all[at].name
        // Some that come, or some that go, are told as such.
        let kind: NSKeyValueChange = was.isSubset(of: now) ? .insertion : now.isSubset(of: was) ? .removal : .setting, set = { of._set(self.at, of._taken(NSSet(set: self), of.entity._all[self.at])) }
        if kind == .setting || !_isWatched(of) { set(); return }
        let some = was.symmetricDifference(now)
        _tellsPart(of, name, true, kind, some); set(); _tellsPart(of, name, false, kind, some)
    }
}
private final class LiveOrderedSet: NSMutableOrderedSet, @unchecked Sendable {
    private var of: NSManagedObject?, at = 0
    convenience init(_ o: NSManagedObject, _ i: Int) { self.init(array: o._many(i)); (of, at) = (o, i) }
    override func _changed() {
        guard let of else { return }
        let set = { of._set(self.at, of._taken(NSOrderedSet(array: self.array), of.entity._all[self.at])) }
        guard _isWatched(of) else { set(); return }
        let name = of.entity._all[at].name, (kind, places) = _step(of._many(at), array)
        if kind == .setting { set() } else { _tellsPart(of, name, true, kind, at: places); set(); _tellsPart(of, name, false, kind, at: places) }
    }
}

extension NSManagedObject {
    /// As Apple's, which came with iOS 18: beside the class, not in it.
    public subscript(key: String) -> Any? { get { value(forKey: key) } set { setValue(newValue, forKey: key) } }
}
