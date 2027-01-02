// Who watches the keys of objects: paths of them, keys that depend on others, collections that change by parts.

@_foreign public struct NSKeyValueObservingOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let new = Self(rawValue: 1), old = Self(rawValue: 2), initial = Self(rawValue: 4), prior = Self(rawValue: 8)
}
@_foreign public enum NSKeyValueChange: UInt, Sendable { case setting = 1, insertion, removal, replacement }
@_foreign public enum NSKeyValueSetMutationKind: UInt, Sendable { case union = 1, minus, intersect, set }
@_foreign public struct NSKeyValueChangeKey: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let kindKey = Self(rawValue: "kind"), newKey = Self(rawValue: "new"), oldKey = Self(rawValue: "old"), indexesKey = Self(rawValue: "indexes"), notificationIsPriorKey = Self(rawValue: "notificationIsPrior")
}
public struct NSKeyValueObservedChange<Value> {
    public typealias Kind = NSKeyValueChange
    public let kind: Kind, newValue: Value?, oldValue: Value?, indexes: IndexSet?, isPrior: Bool
}
public final class NSKeyValueObservation: NSObject, @unchecked Sendable {
    private var watch: KeyWatch?
    fileprivate init(_ watch: KeyWatch) { self.watch = watch }
    public func invalidate() { watch?.end(); watch = nil }
    deinit { watch?.end() }
}

/// One who watches a path of keys from an object on
final class KeyWatch {
    weak var root: AnyObject?
    let path: [String], options: NSKeyValueObservingOptions, read: () -> Any, told: (Told) -> Void, nothing: Any
    /// Where it is kept, and whether that hangs on what objects are on the way
    var links: [WatchedKey] = [], isDeep = false, isOver = false
    struct Told { var kind = NSKeyValueChange.setting, old: Any?, new: Any?, indexes: IndexSet?, prior = false }

    init(_ root: AnyObject, _ path: [String], _ options: NSKeyValueObservingOptions, nothing: Any, read: @escaping () -> Any, told: @escaping (Told) -> Void) {
        (self.root, self.path, self.options, self.nothing, self.read, self.told) = (root, path, options, nothing, read, told)
        join()
    }
    func begin() { if options.contains(.initial) { told(Told(new: options.contains(.new) ? read() : nil)) } }
    func end() { isOver = true; leave() }
    private func leave() { for one in links { KeyWatchers.remove(one) }; links = [] }
    /// Where it hangs still, it keeps its place among those who are told.
    private var before: [WatchedKey] = []
    func join() {
        (before, links) = (links, [])
        if !isOver, let root { follow(root, path[...], true) }
        for one in before { KeyWatchers.remove(one) }
        before = []
    }
    private func follow(_ object: AnyObject, _ path: ArraySlice<String>, _ direct: Bool) {
        guard let key = path.first, !links.contains(where: { $0.object === object && $0.key == key && $0.rest == path.dropFirst() }) else { return }
        let rest = path.dropFirst()
        if let i = before.firstIndex(where: { $0.object === object && $0.key == key && $0.rest == rest }) { links.append(before.remove(at: i)) } else {
            let link = WatchedKey(object, key, rest, self, direct && rest.isEmpty)
            links.append(link)
            KeyWatchers.add(link)
        }
        guard let o = object as? NSObject else { return }
        for one in type(of: o).keyPathsForValuesAffectingValue(forKey: key) { follow(o, one.split(separator: ".").map(String.init)[...], false) }
        if !rest.isEmpty { isDeep = true; if let next = o.value(forKey: key) as? NSObject { follow(next, rest, direct) } }
    }
}
/// A key of an object that a watch hangs on
final class WatchedKey {
    weak var object: AnyObject?
    let id: ObjectIdentifier, key: String, name: String, rest: ArraySlice<String>, direct: Bool
    unowned let watch: KeyWatch
    init(_ object: AnyObject, _ key: String, _ rest: ArraySlice<String>, _ watch: KeyWatch, _ direct: Bool) { (self.object, self.key, self.rest, self.watch, self.direct) = (object, key, rest, watch, direct); (id, name) = (ObjectIdentifier(object), KeyWatchers.plain(key)) }
}

/// All who watch, by the object: nobody pays for it who isn't watched.
/// Who came last hears first of what has changed, and last of what will.
enum KeyWatchers {
    static var all: [ObjectIdentifier: [WatchedKey]] = [:]
    /// A bit for each of them: most objects are known by it not to be watched.
    private static var bits: UInt64 = 0
    private static func bit(_ id: ObjectIdentifier) -> UInt64 { let n = UInt(bitPattern: id); return 1 << UInt64((n >> 4 ^ n >> 10 ^ n >> 16) & 63) }
    /// What is changing: who was told before is told after. What a setter does inside of itself by another setter of the same key counts once.
    struct Change { let id: ObjectIdentifier, name: String, bySetter: Bool, isInner: Bool, kind: NSKeyValueChange, indexes: IndexSet?, added: Set<AnyHashable>?, who: [(KeyWatch, direct: Bool, old: Any?)] }
    static var changing: [Change] = []

    static func add(_ link: WatchedKey) {
        if all.isEmpty { _dynamicTold = { set($0, $1, $2) } }
        all[link.id, default: []].removeAll { $0.object == nil }
        all[link.id, default: []].append(link)
        bits |= bit(link.id)
    }
    static func remove(_ link: WatchedKey) {
        guard let i = all[link.id]?.firstIndex(where: { $0 === link }) else { return }
        all[link.id]!.remove(at: i)
        if all[link.id]!.isEmpty { all[link.id] = nil }
        if all.isEmpty { (_dynamicTold, bits) = (nil, 0) }
    }
    /// `isHidden` in Swift is `hidden` for Objective-C.
    static func plain(_ key: String) -> String {
        let u = Array(key.utf8.prefix(3))
        return u.count == 3 && u[0] == 105 && u[1] == 115 && u[2] >= 65 && u[2] <= 90 ? key.dropFirst(2).prefix(1).lowercased() + key.dropFirst(3) : key
    }
    private static func who(_ object: AnyObject, _ name: String) -> [WatchedKey] {
        var out: [WatchedKey] = []
        for one in all[ObjectIdentifier(object)] ?? [] where one.name == name && one.object === object && !out.contains(where: { $0.watch === one.watch }) { out.append(one) }
        return out
    }
    /// A `dynamic` variable is about to be set, or was.
    static func set(_ object: AnyObject, _ key: String, _ before: Bool) {
        guard bits & bit(ObjectIdentifier(object)) != 0 || !changing.isEmpty, all[ObjectIdentifier(object)] != nil || !changing.isEmpty, let o = object as? NSObject, type(of: o).automaticallyNotifiesObservers(forKey: key) else { return }
        if before { will(o, key, bySetter: true) } else { did(o, key, bySetter: true) }
    }
    /// With `nothing` the key has no value at the moment, and the object isn't asked for one.
    static func will(_ object: NSObject, _ key: String, bySetter: Bool = false, _ kind: NSKeyValueChange = .setting, _ indexes: IndexSet? = nil, _ mutation: (NSKeyValueSetMutationKind, Set<AnyHashable>)? = nil, nothing: Bool = false) {
        let name = plain(key), id = ObjectIdentifier(object)
        let isInner = bySetter && (changing.last.map { $0.id == id && $0.name == name && $0.bySetter } ?? false)
        let links = isInner ? [] : who(object, name)
        if links.isEmpty { if isInner || bySetter && !changing.isEmpty { changing.append(Change(id: id, name: name, bySetter: bySetter, isInner: isInner, kind: kind, indexes: nil, added: nil, who: [])) }; return }
        var gone: Set<AnyHashable> = [], added: Set<AnyHashable>?
        if let (how, given) = mutation, links.contains(where: \.direct) {
            let now = (object.value(forKey: key) as? NSSet).map { Set($0.allObjects.map(plainKey)) } ?? [], given = Set(given.map { plainKey($0.base) })
            switch how {
            case .union: added = given.subtracting(now)
            case .minus: gone = now.intersection(given)
            case .intersect: gone = now.subtracting(given)
            case .set: gone = now.subtracting(given); added = given.subtracting(now)
            }
        }
        var told: [(KeyWatch, direct: Bool, old: Any?)] = []
        // A set may be one that is filled when it is first looked at: then it would have what comes.
        for one in links {
            let w = one.watch, parts = one.direct && kind != .setting
            var old: Any?
            if w.options.contains(.old) {
                if nothing, one.direct || !one.rest.isEmpty { old = w.nothing } else if !parts { old = w.read(); _ = (old as? NSSet)?.count } else if mutation != nil { old = kind == .insertion ? nil : NSSet(set: gone) } else if kind != .insertion, let indexes { old = part(object, key, indexes) }
            }
            told.append((w, one.direct, old))
        }
        changing.append(Change(id: id, name: name, bySetter: bySetter, isInner: false, kind: kind, indexes: indexes, added: added, who: told))
        for (w, direct, old) in told where w.options.contains(.prior) && !w.isOver { w.told(.init(kind: direct ? kind : .setting, old: old, indexes: direct ? indexes : nil, prior: true)) }
    }
    static func did(_ object: NSObject, _ key: String, bySetter: Bool = false, nothing: Bool = false) {
        let name = plain(key), id = ObjectIdentifier(object)
        guard let i = changing.lastIndex(where: { $0.id == id && $0.name == name && $0.bySetter == bySetter }) else { return }
        let one = changing.remove(at: i)
        for (w, direct, old) in one.who.reversed() where !w.isOver {
            if w.isDeep { w.join() }
            let parts = direct && one.kind != .setting
            var new: Any?
            if w.options.contains(.new) {
                if nothing, direct || w.path.count > 1 { new = w.nothing } else if !parts { new = w.read() } else if let added = one.added { new = NSSet(set: added) } else if one.kind != .removal, let indexes = one.indexes { new = part(object, key, indexes) }
            }
            w.told(.init(kind: parts ? one.kind : .setting, old: old, new: new, indexes: parts ? one.indexes : nil))
        }
    }
    /// A class of ours says what a key had: it has its new value already.
    static func tell(_ object: AnyObject, _ key: String, _ old: Any) { if !all.isEmpty, all[ObjectIdentifier(object)] != nil { have(object, key, old) } }
    private static func have(_ object: AnyObject, _ key: String, _ old: Any) {
        let all = who(object, plain(key))
        func was(_ one: WatchedKey) -> Any? { !one.watch.options.contains(.old) ? nil : one.rest.isEmpty ? old : (old as? NSObject)?.value(forKeyPath: one.rest.joined(separator: ".")) as Any }
        for one in all where one.watch.options.contains(.prior) && !one.watch.isOver { one.watch.told(.init(old: was(one), prior: true)) }
        for one in all.reversed() where !one.watch.isOver {
            let w = one.watch, old = was(one)
            if w.isDeep { w.join() }
            w.told(.init(old: old, new: w.options.contains(.new) ? w.read() : nil))
        }
    }
    /// Those of a list that are at these places
    private static func part(_ object: NSObject, _ key: String, _ at: IndexSet) -> Any? {
        let all = object.value(forKey: key)
        guard let count = (all as? NSArray)?.count ?? (all as? NSOrderedSet)?.count else { return nil }
        if let last = at.last, last >= count { _raise(.rangeException, "-[\(NSStringFromClass(type(of: all as AnyObject))) objectsAtIndexes:]: index \(last) in index set beyond bounds \(count == 0 ? "for empty array" : "[0 .. \(count - 1)]")") }
        return NSArray(array: at.map { i in (all as? NSArray)?[i] ?? (all as! NSOrderedSet)[i] })
    }
    /// What classes say that a key depends on, `keyPathsForValuesAffectingName`, and whether `automaticallyNotifiesObserversOfName`
    private struct Of: Hashable { let type: ObjectIdentifier, key: String }
    private static var depends: [Of: ((AnyClass, Any?, Any?) -> Any?)?] = [:], automatic: [Of: Bool] = [:]
    static func affecting(_ type: AnyClass, _ key: String) -> Set<String> {
        let of = Of(type: ObjectIdentifier(type), key: key)
        if depends[of] == nil { depends[of] = .some(_classMessage(type, "keyPathsForValuesAffecting" + key.prefix(1).uppercased() + key.dropFirst())) }
        guard let call = depends[of]! else { return [] }
        let all = call(type, nil, nil)
        return all as? Set<String> ?? Set((all as? NSSet)?.allObjects as? [String] ?? [])
    }
    static func tells(_ type: AnyClass, _ key: String) -> Bool {
        let of = Of(type: ObjectIdentifier(type), key: key)
        if let known = automatic[of] { return known }
        let says = _classMessage(type, "automaticallyNotifiesObserversOf" + key.prefix(1).uppercased() + key.dropFirst())?(type, nil, nil) as? Bool ?? true
        automatic[of] = says
        return says
    }
}

extension NSObjectProtocol where Self: NSObject {
    public func observe<Value>(_ key: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        // What an object has is told as Objective-C has it: a number isn't a case of an enum again, and defaults have what was put under the name.
        let path = key._path, isBlind = (Value.self as? any RawRepresentable.Type).map { isOfNumbers($0) } ?? false
        let watch = KeyWatch(self, path.split(separator: ".").map(String.init), options, nothing: Value?.none as Any, read: { [weak self] in isBlind ? NSNull() : self is UserDefaults ? self!.value(forKeyPath: path) ?? NSNull() : self.map { $0[keyPath: key] as Any } ?? NSNull() }) { [weak self] c in
            guard let self else { return }
            if isBlind { return changeHandler(self, NSKeyValueObservedChange(kind: c.kind, newValue: nil, oldValue: nil, indexes: c.indexes, isPrior: c.prior)) }
            // What may be anything is given as the object that it is there, NSNull where it is nothing.
            func given(_ v: Any?) -> Value? { Value.self == Any?.self ? v.map { (($0 as! Any?).map { Optional($0) as Any } ?? NSNull()) as Any? as! Value } : v.flatMap { $0 as? Value } }
            changeHandler(self, NSKeyValueObservedChange(kind: c.kind, newValue: given(c.new), oldValue: given(c.old), indexes: c.indexes, isPrior: c.prior))
        }
        watch.begin()
        return NSKeyValueObservation(watch)
    }
    public func willChangeValue<Value>(for key: KeyPath<Self, Value>) { willChangeValue(forKey: key._path) }
    public func didChangeValue<Value>(for key: KeyPath<Self, Value>) { didChangeValue(forKey: key._path) }
    public func willChange<Value>(_ kind: NSKeyValueChange, valuesAt places: IndexSet, for key: KeyPath<Self, Value>) { willChange(kind, valuesAt: places, forKey: key._path) }
    public func didChange<Value>(_ kind: NSKeyValueChange, valuesAt places: IndexSet, for key: KeyPath<Self, Value>) { didChange(kind, valuesAt: places, forKey: key._path) }
    public func willChangeValue<Value>(for key: KeyPath<Self, Value>, withSetMutation m: NSKeyValueSetMutationKind, using all: Set<Value>) { willChangeValue(forKey: key._path, withSetMutation: m, using: all) }
    public func didChangeValue<Value>(for key: KeyPath<Self, Value>, withSetMutation m: NSKeyValueSetMutationKind, using all: Set<Value>) { didChangeValue(forKey: key._path, withSetMutation: m, using: all) }
    /// A class of ours says that a key has a new value.
    public func changed<Root, Value>(_ key: KeyPath<Root, Value>, from old: Value, to new: Value) {
        KeyWatchers.tell(self, key._name, old)
    }
}
private func isOfNumbers<R: RawRepresentable>(_ r: R.Type) -> Bool { R.RawValue.self is any FixedWidthInteger.Type }
/// A value as an object, and a case of an enum as its number
private func loose(_ x: Any) -> AnyObject { let x = solid(x); return x is NSObject ? x as AnyObject : ((x as? any RawRepresentable)?.rawValue ?? x) as AnyObject }
extension AnyKeyPath {
    /// The path as Objective-C knows it, where it begins at an object that it knows
    public var _kvcKeyPathString: String? { type(of: self).rootType is NSObject.Type && !_parts.isEmpty ? _path : nil }
}

extension NSObject {
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        let watch = KeyWatch(self, path.split(separator: ".").map(String.init), options, nothing: NSNull(), read: { [weak self] in self?.value(forKeyPath: path) ?? NSNull() }) { [weak self, weak observer] c in
            guard let self, let observer else { return }
            var change: [NSKeyValueChangeKey: Any] = [.kindKey: c.kind.rawValue]
            if let new = c.new { change[.newKey] = loose(new) }
            if let old = c.old { change[.oldKey] = loose(old) }
            if let indexes = c.indexes { change[.indexesKey] = indexes }
            if c.prior { change[.notificationIsPriorKey] = NSNumber(value: true) }
            observer.observeValue(forKeyPath: path, of: self, change: change, context: context)
        }
        let of = ObjectIdentifier(self)
        // One that lay here before and is gone
        Named.all.removeAll { $0.of == of && $0.watch.root == nil }
        Named.all.append(Named(who: ObjectIdentifier(observer), of: of, path: path, context: context, watch: watch))
        watch.begin()
    }
    public func removeObserver(_ observer: NSObject, forKeyPath path: String) { Named.remove(observer, path, self) { _ in true } }
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer?) { Named.remove(observer, path, self) { $0 == context } }
}
private struct Named {
    static var all: [Named] = []
    let who: ObjectIdentifier, of: ObjectIdentifier, path: String, context: UnsafeMutableRawPointer?, watch: KeyWatch
    static func remove(_ observer: NSObject, _ path: String, _ object: NSObject, _ fits: (UnsafeMutableRawPointer?) -> Bool) {
        // An object that is on its way out still has them, though nobody can reach it weakly any more: many a `deinit` takes them back.
        let of = ObjectIdentifier(object)
        guard let i = all.lastIndex(where: { $0.of == of && ($0.watch.root == nil || $0.watch.root === object) && $0.who == ObjectIdentifier(observer) && $0.path == path && fits($0.context) }) else {
            func name(_ o: NSObject) -> String { "<\(className(type(of: o))) 0x\(String(UInt(bitPattern: ObjectIdentifier(o)), radix: 16))>" }
            _raise(.rangeException, "Cannot remove an observer \(name(observer)) for the key path \"\(path)\" from \(name(object)) because it is not registered as an observer.")
        }
        all.remove(at: i).watch.end()
        all.removeAll { $0.watch.root == nil && $0.of != of }
    }
}

// MARK: Collections that change in place

/// The list at a key: whoever changes it changes what the object has, and who watches the key hears which of them.
final class LiveArray: NSMutableArray, @unchecked Sendable {
    private let of: NSObject, path: String
    init(_ of: NSObject, _ path: String) { (self.of, self.path) = (of, path); super.init() }
    required init?(coder: NSCoder) { nil }
    required init(arrayLiteral all: Any...) { fatalError() }
    private var now: NSArray { of.value(forKey: path) as? NSArray ?? NSArray() }
    private func change(_ kind: NSKeyValueChange, _ at: IndexSet, _ f: (NSMutableArray) -> Void) {
        let all = NSMutableArray(array: now as! [Any])
        KeyWatchers.will(of, path, bySetter: true, kind, at)
        f(all)
        of.setValue(all, forKey: path)
        KeyWatchers.did(of, path, bySetter: true)
    }
    // Several that are added at the end, and all that go, are told one by one, as Apple does.
    override var count: Int { now.count }
    override func object(at i: Int) -> Any { now.object(at: i) }
    override func add(_ x: Any) { insert(x, at: count) }
    override func insert(_ x: Any, at i: Int) { change(.insertion, [i]) { $0.insert(x, at: i) } }
    override func insert(_ all: [Any], at places: IndexSet) { change(.insertion, places) { $0.insert(all, at: places) } }
    override func removeObject(at i: Int) { change(.removal, [i]) { $0.removeObject(at: i) } }
    override func removeObjects(at places: IndexSet) { if !places.isEmpty { change(.removal, places) { $0.removeObjects(at: places) } } }
    override func replaceObject(at i: Int, with x: Any) { change(.replacement, [i]) { $0.replaceObject(at: i, with: x) } }
    override func replaceObjects(at places: IndexSet, with all: [Any]) { change(.replacement, places) { $0.replaceObjects(at: places, with: all) } }
    /// All that was there goes first, and then the new ones come. A list of one's own has each in the place of another.
    override func setArray(_ all: [Any]) { let new = all.map { $0 }; removeAllObjects(); addObjects(from: new) }
}
final class LiveSet: NSMutableSet, @unchecked Sendable {
    private let of: NSObject, path: String
    init(_ of: NSObject, _ path: String) { (self.of, self.path) = (of, path); super.init() }
    required convenience init(arrayLiteral all: Any...) { fatalError() }
    required convenience init?(coder: NSCoder) { nil }
    private var now: NSSet { of.value(forKey: path) as? NSSet ?? NSSet() }
    private func change(_ kind: NSKeyValueChange, _ how: NSKeyValueSetMutationKind, _ given: Set<AnyHashable>, _ f: (NSMutableSet) -> Void) {
        let all = NSMutableSet(set: now)
        KeyWatchers.will(of, path, bySetter: true, kind, nil, (how, given))
        f(all)
        of.setValue(all, forKey: path)
        KeyWatchers.did(of, path, bySetter: true)
    }
    override var count: Int { now.count }
    override func member(_ x: Any) -> Any? { now.member(x) }
    override func objectEnumerator() -> NSEnumerator { now.objectEnumerator() }
    override func add(_ x: Any) { change(.insertion, .union, [plainKey(x)]) { $0.add(x) } }
    override func addObjects(from all: [Any]) { change(.insertion, .union, Set(all.map(plainKey))) { $0.addObjects(from: all) } }
    override func remove(_ x: Any) { change(.removal, .minus, [plainKey(x)]) { $0.remove(x) } }
    override func removeAllObjects() { change(.removal, .intersect, []) { $0.removeAllObjects() } }
    override func union(_ o: Set<AnyHashable>) { change(.insertion, .union, o) { $0.union(o) } }
    override func minus(_ o: Set<AnyHashable>) { change(.removal, .minus, o) { $0.minus(o) } }
    override func intersect(_ o: Set<AnyHashable>) { change(.removal, .intersect, o) { $0.intersect(o) } }
    override func setSet(_ o: Set<AnyHashable>) { change(.replacement, .set, o) { $0.setSet(o) } }
}
final class LiveOrderedSet: NSMutableOrderedSet, @unchecked Sendable {
    private var of: NSObject?, path = ""
    convenience init(_ of: NSObject, _ path: String) { self.init(array: (of.value(forKey: path) as? NSOrderedSet)?.array ?? []); (self.of, self.path) = (of, path) }
    override func _changed() {
        guard let of else { return }
        let (kind, at) = _step((of.value(forKey: path) as? NSOrderedSet)?.array ?? [], array)
        KeyWatchers.will(of, path, bySetter: true, kind, at)
        of.setValue(NSOrderedSet(array: array), forKey: path)
        KeyWatchers.did(of, path, bySetter: true)
    }
}
/// A class of ours tells of a key of its own, before and after: with `nothing` when it has none at that moment, and can't be asked.
public func _tellsOf(_ object: NSObject, _ key: String, _ before: Bool, nothing: Bool) {
    guard !KeyWatchers.all.isEmpty, type(of: object).automaticallyNotifiesObservers(forKey: key) else { return }
    if before { KeyWatchers.will(object, key, bySetter: true, nothing: nothing) } else { KeyWatchers.did(object, key, bySetter: true, nothing: nothing) }
}
/// A class of ours has another value for a key, and had this one.
public func _tells(_ object: NSObject, _ key: String, from old: Any) { KeyWatchers.tell(object, key, old) }
/// The same of some that come or go: these places of a list, or these of a set
public func _tellsPart(_ object: NSObject, _ key: String, _ before: Bool, _ kind: NSKeyValueChange, at: IndexSet? = nil, _ all: Set<AnyHashable> = []) {
    guard !KeyWatchers.all.isEmpty, type(of: object).automaticallyNotifiesObservers(forKey: key) else { return }
    if before { KeyWatchers.will(object, key, bySetter: true, kind, at, at == nil ? (kind == .insertion ? .union : .minus, all) : nil) } else { KeyWatchers.did(object, key, bySetter: true) }
}
/// Whether somebody watches a key of it
public func _isWatched(_ object: AnyObject) -> Bool { KeyWatchers.all[ObjectIdentifier(object)]?.contains { $0.object === object } ?? false }
/// What one list became another by: some came, some went, or some are others.
public func _step(_ old: [Any], _ new: [Any]) -> (NSKeyValueChange, IndexSet?) {
    let was = Set(old.map(plainKey)), now = Set(new.map(plainKey))
    if old.count == new.count { return (.replacement, IndexSet(new.indices.filter { plainKey(old[$0]) != plainKey(new[$0]) })) }
    if was.isSubset(of: now) { return (.insertion, IndexSet(new.indices.filter { !was.contains(plainKey(new[$0])) })) }
    if now.isSubset(of: was) { return (.removal, IndexSet(old.indices.filter { !now.contains(plainKey(old[$0])) })) }
    return (.setting, nil)
}
