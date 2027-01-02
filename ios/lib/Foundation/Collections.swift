// The collections that are objects. What is in them is kept as Swift has it: a String and not an NSString. A cast gives either.

/// Runs a body that can ask to stop, over what there is.
func eachUntilStopped<S: Sequence>(_ all: S, _ body: (S.Element, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false)
    withUnsafeMutablePointer(to: &stop) { p in for x in all { body(x, p); if p.pointee.boolValue { return } } }
}
func same(_ a: Any, _ b: Any) -> Bool {
    if let a = a as? AnyHashable, let b = b as? AnyHashable, a == b { return true }
    if let x = boxed(a), let y = boxed(b) { return x.isEqual(y) }
    return type(of: a) is AnyClass && type(of: b) is AnyClass && _EveryObject(it: a as AnyObject).isEqual(b)
}
/// As Swift has it, for a key: "a" is the same one whether it comes as a String or as an NSString.
func plainKey(_ key: Any) -> AnyHashable {
    if let s = key as? String { return AnyHashable(s) }
    if let o = key as? NSObject { return unboxed(o) as? AnyHashable ?? AnyHashable(o) }
    let key = solid(key)
    return key as? AnyHashable ?? AnyHashable(boxed(key) ?? SwiftValue(key))
}

private extension AnyHashable {
    /// What was given: `plainKey` puts what has no `==` into something that has one.
    var given: Any { (base as? SwiftValue)?.held ?? base }
}

/// What a loop of Objective-C goes over
public protocol NSFastEnumeration { func countByEnumerating(with state: UnsafeMutablePointer<NSFastEnumerationState>, objects buffer: AutoreleasingUnsafeMutablePointer<AnyObject?>, count n: Int) -> Int }
extension NSFastEnumeration { public func countByEnumerating(with state: UnsafeMutablePointer<NSFastEnumerationState>, objects buffer: AutoreleasingUnsafeMutablePointer<AnyObject?>, count n: Int) -> Int { unready("a loop of Objective-C's over a collection (countByEnumerating)") } }
extension NSArray: NSFastEnumeration {}
extension NSSet: NSFastEnumeration {}
extension NSDictionary: NSFastEnumeration {}
extension NSOrderedSet: NSFastEnumeration {}
extension NSEnumerator: NSFastEnumeration {}
/// What has a way of its own to be gone through: a generic class can't be asked for by its name.
protocol Looped { func loop() -> NSEnumerator }
extension NSMapTable: Looped { func loop() -> NSEnumerator { keyEnumerator() } }
extension NSHashTable: Looped { func loop() -> NSEnumerator { objectEnumerator() } }
extension NSPointerArray: Looped, NSFastEnumeration { func loop() -> NSEnumerator { Listing(allObjects) } }
extension NSOrderedCollectionDifference: Looped, NSFastEnumeration { func loop() -> NSEnumerator { Listing(Array(self)) } }
/// One of a module's own that has things in an order
@_spi(Modules) public protocol _Listed: NSFastEnumeration { var _all: [Any] { get } }
/// One after the other of whatever can be gone through: the things of a list, the keys of a dictionary.
public struct NSFastEnumerationIterator: IteratorProtocol {
    private let next_: () -> Any?
    public init(_ all: any NSFastEnumeration) {
        switch all {
        case let e as NSEnumerator: next_ = { e.nextObject() }
        case let a as NSArray: let e = a.objectEnumerator(); next_ = { e.nextObject() }
        case let s as NSSet: let e = s.objectEnumerator(); next_ = { e.nextObject() }
        case let o as NSOrderedSet: let e = o.objectEnumerator(); next_ = { e.nextObject() }
        case let d as NSDictionary: let e = d.keyEnumerator(); next_ = { e.nextObject() }
        case let l as any Looped: let e = l.loop(); next_ = { e.nextObject() }
        case let o as any _Listed: let e = Listing(o._all); next_ = { e.nextObject() }
        default: unready("NSFastEnumerationIterator of \(type(of: all))")
        }
    }
    public mutating func next() -> Any? { next_() }
}
open class NSEnumerator: NSObject, Sequence, IteratorProtocol {
    open func nextObject() -> Any? { nil }
    public func next() -> Any? { nextObject() }
    @available(*, noasync) public func makeIterator() -> NSEnumerator { self }
    open var allObjects: [Any] { Array(self) }
}
final class Listing: NSEnumerator {
    private var left: ArraySlice<Any>
    init(_ all: [Any]) { left = all[...] }
    override func nextObject() -> Any? { left.popFirst() }
}
@_foreign public struct NSBinarySearchingOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let firstEqual = Self(rawValue: 1 << 8), lastEqual = Self(rawValue: 1 << 9), insertionIndex = Self(rawValue: 1 << 10)
}
@_foreign public struct NSSortOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let concurrent = Self(rawValue: 1), stable = Self(rawValue: 16)
}

// MARK: Keys

/// What a key gives of each of them: `@sum.price` and its like say what becomes of it, and are no keys.
private func many(_ all: [Any], _ path: String, _ above: (String) -> Any?) -> Any? {
    guard path.hasPrefix("@") else { return above(path) }
    let parts = path.dropFirst().split(separator: ".", maxSplits: 1), rest = parts.count > 1 ? String(parts[1]) : nil
    if parts.first == "count" { return NSNumber(value: all.count) }
    guard let name = parts.first, let rest else { fatalError("[<NSArray> valueForKeyPath:]: \(path) says no key") }
    let values = all.compactMap { ($0 as AnyObject as? NSObject)?.value(forKeyPath: rest) }.filter { !($0 is NSNull) }
    func flat() -> [Any] { values.flatMap { ($0 as? NSArray)?.held ?? ($0 as? NSSet)?.allObjects ?? ($0 as? NSOrderedSet)?.array ?? [] } }
    func once(_ x: [Any]) -> NSArray { NSArray(array: NSOrderedSet(array: x).array) }
    func sum() -> Decimal { values.reduce(0) { $0 + (($1 as AnyObject as? NSNumber)?.decimalValue ?? 0) } }
    func most(_ wanted: ComparisonResult) -> Any? { values.dropFirst().reduce(values.first) { ordered($0!, $1) == wanted ? $1 : $0 } }
    switch name {
    case "sum": return NSDecimalNumber(decimal: sum())
    case "avg": return all.isEmpty ? nil : NSDecimalNumber(decimal: sum() / Decimal(all.count))
    case "min": return most(.orderedDescending)
    case "max": return most(.orderedAscending)
    case "unionOfObjects": return NSArray(array: values)
    case "distinctUnionOfObjects": return once(values)
    case "unionOfArrays": return NSArray(array: flat())
    case "distinctUnionOfArrays": return once(flat())
    case "distinctUnionOfSets": return NSSet(array: flat())
    default: fatalError("[<NSArray> valueForKeyPath:]: this class does not implement the \(name) operation.")
    }
}
private func ordered(_ a: Any, _ b: Any) -> ComparisonResult {
    switch (a as AnyObject, b as AnyObject) {
    case let (a as NSNumber, b as NSNumber): a.compare(b)
    case let (a as NSString, b as NSString): a.compare(b as String)
    case let (a as NSDate, b as NSDate): a.compare(b as Date)
    default: .orderedSame
    }
}
private func keyed(_ x: Any, _ key: String) -> Any? { (x as AnyObject as? NSObject)?.value(forKey: key) }

// MARK: Lists

open class NSArray: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, Sequence, ExpressibleByArrayLiteral, @unchecked Sendable {
    private var own: [Any]
    fileprivate final var isOurs: Bool { let t = type(of: self); return t == NSArray.self || t == NSMutableArray.self || t == _CFArray.self }
    /// What a class of somebody else's has is behind its `count` and its `object(at:)`, and changes by `insert` and the like.
    fileprivate(set) var held: [Any] {
        get { isOurs ? own : (0..<count).map { object(at: $0) } }
        _modify { yield &own }
    }
    /// For who asks by address: what isn't an object becomes one that stays.
    final func address(at i: Int) -> UnsafeRawPointer {
        let v = object(at: i), o = v as AnyObject
        if isOurs, !(type(of: v) is AnyClass) { own[i] = o }
        return UnsafeRawPointer(Unmanaged.passUnretained(o).toOpaque())
    }
    public override init() { own = [] }
    public init(array: [Any]) { own = solids(array) }
    public convenience init(objects: UnsafePointer<AnyObject>?, count: Int) { self.init(array: Array(UnsafeBufferPointer(start: objects, count: objects == nil ? 0 : count))) }
    public convenience init(object: Any) { self.init(array: [object]) }
    public convenience init(objects: Any...) { self.init(array: objects) }
    public required convenience init(arrayLiteral all: Any...) { self.init(array: all) }
    public convenience init(array: [Any], copyItems: Bool) { self.init(array: copyItems ? array.map { ($0 as? NSCopying)?.copy(with: nil) ?? $0 } : array) }
    public convenience init(array: NSArray) { self.init(array: array.held) }
    public convenience init(contentsOf url: URL, error: ()) throws {
        guard let all = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [Any] else { throw CocoaError(.propertyListReadCorrupt) }
        self.init(array: all)
    }
    public convenience init?(contentsOf url: URL) { do { try self.init(contentsOf: url, error: ()) } catch { return nil } }
    public convenience init?(contentsOfFile path: String) { self.init(contentsOf: URL(fileURLWithPath: path)) }
    public required convenience init?(coder: NSCoder) { self.init(array: coder.decodeObjects("NS.objects")) }
    public func encode(with coder: NSCoder) { coder.encodeObjects(held, "NS.objects") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { type(of: self) == NSArray.self ? self : NSArray(array: held) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableArray(array: held) }

    open var count: Int { own.count }
    /// That of each of them, with a `NSNull` for what has none
    open override func value(forKey key: String) -> Any { key.hasPrefix("@") ? value(forKeyPath: key)! : NSArray(array: held.map { keyed($0, key) ?? NSNull() }) }
    open override func value(forKeyPath path: String) -> Any? { many(held, path) { super.value(forKeyPath: $0) } }
    open override func setValue(_ x: Any?, forKey key: String) { for one in held { (one as AnyObject as? NSObject)?.setValue(x, forKey: key) } }
    open func object(at i: Int) -> Any { let all = own; return i >= 0 && i < all.count ? all[i] : beyond(i, all.count) }
    public subscript(i: Int) -> Any { object(at: i) }
    open var firstObject: Any? { count == 0 ? nil : object(at: 0) }
    open var lastObject: Any? { count == 0 ? nil : object(at: count - 1) }
    public func makeIterator() -> IndexingIterator<[Any]> { held.makeIterator() }
    open func objectEnumerator() -> NSEnumerator { Listing(held) }
    open func reverseObjectEnumerator() -> NSEnumerator { Listing(held.reversed()) }
    open func adding(_ x: Any) -> [Any] { held + [x] }
    open func addingObjects(from all: [Any]) -> [Any] { held + all }
    open func componentsJoined(by s: String) -> String { held.map { Formatted.shown($0, nil) }.joined(separator: s) }
    open func contains(_ x: Any) -> Bool { index(of: x) != NSNotFound }
    open func index(of x: Any) -> Int { held.firstIndex { same($0, x) } ?? NSNotFound }
    open func index(of x: Any, in r: NSRange) -> Int { held[r.location..<r.upperBound].firstIndex { same($0, x) } ?? NSNotFound }
    open func indexOfObjectIdentical(to x: Any) -> Int { held.firstIndex { $0 as AnyObject === x as AnyObject } ?? NSNotFound }
    open func index(of x: Any, inSortedRange r: NSRange, options o: NSBinarySearchingOptions = [], usingComparator c: (Any, Any) -> ComparisonResult) -> Int {
        func bound(_ after: Bool) -> Int {
            var low = r.location, high = r.upperBound
            while low < high { let m = (low + high) / 2, k = c(held[m], x); if k == .orderedAscending || after && k == .orderedSame { low = m + 1 } else { high = m } }
            return low
        }
        let first = bound(false), last = bound(true)
        if o.contains(.insertionIndex) { return o.contains(.firstEqual) ? first : last }
        return first == last ? NSNotFound : o.contains(.lastEqual) ? last - 1 : first
    }
    open func firstObjectCommon(with other: [Any]) -> Any? { held.first { x in other.contains { same($0, x) } } }
    open func subarray(with r: NSRange) -> [Any] { Array(held[r.location..<r.upperBound]) }
    open func objects(at i: IndexSet) -> [Any] { i.map { held[$0] } }
    open func enumerateObjects(options: NSEnumerationOptions = [], using f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {
        if options.contains(.reverse) { eachUntilStopped(held.indices.reversed()) { f(held[$0], $0, $1) } } else { eachUntilStopped(held.indices) { f(held[$0], $0, $1) } }
    }
    open func enumerateObjects(_ f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { enumerateObjects(options: [], using: f) }
    open func enumerateObjects(at s: IndexSet, options: NSEnumerationOptions = [], using f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {
        eachUntilStopped(options.contains(.reverse) ? Array(s.reversed()) : Array(s)) { f(held[$0], $0, $1) }
    }
    open func indexesOfObjects(options: NSEnumerationOptions = [], passingTest f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet {
        var out = IndexSet()
        enumerateObjects(options: options) { if f($0, $1, $2) { out.insert($1) } }
        return out
    }
    open func indexOfObject(options: NSEnumerationOptions = [], passingTest f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> Int {
        var out = NSNotFound
        enumerateObjects(options: options) { if f($0, $1, $2) { out = $1; $2.pointee = true } }
        return out
    }
    open func sortedArray(options: NSSortOptions = [], usingComparator c: (Any, Any) -> ComparisonResult) -> [Any] { held.sorted { c($0, $1) == .orderedAscending } }
    open func sortedArray(comparator c: (Any, Any) -> ComparisonResult) -> [Any] { sortedArray(usingComparator: c) }
    open func sortedArray(using all: [NSSortDescriptor]) -> [Any] { held.sorted { NSSortDescriptor.compare($0, $1, all) == .orderedAscending } }
    open func pathsMatchingExtensions(_ kinds: [String]) -> [String] { held.compactMap { $0 as? String }.filter { kinds.contains(Paths.ext($0)) } }

    open func write(to url: URL) throws { try PropertyListSerialization.data(fromPropertyList: held, format: .xml, options: 0).write(to: url, options: .atomic) }
    @discardableResult open func write(to url: URL, atomically: Bool) -> Bool { (try? write(to: url)) != nil }
    @discardableResult open func write(toFile path: String, atomically: Bool) -> Bool { write(to: URL(fileURLWithPath: path), atomically: atomically) }

    open func isEqual(to other: [Any]) -> Bool { held.count == other.count && zip(held, other).allSatisfy { same($0, $1) } }
    open override func isEqual(_ o: Any?) -> Bool { o as AnyObject? === self || (o as? NSArray).map { isEqual(to: $0.held) } ?? (o as? [Any]).map { isEqual(to: $0) } ?? false }
    open override var hash: Int { count }
    open override var description: String { OldStyle.text(held, 0) }
    open override var debugDescription: String {
        let kind = self is NSMutableArray ? "__NSArrayM" : count == 0 ? "__NSArray0" : count == 1 ? "__NSSingleObjectArrayI" : "__NSArrayI"
        let at = "0x" + String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16)
        return "<\(kind) \(at)>(\n" + held.map { (($0 as AnyObject) as? NSObject)?.debugDescription ?? "\($0)" }.joined(separator: ",\n") + "\n)\n"
    }
    open func description(withLocale locale: Any?, indent: Int = 0) -> String { String(repeating: "    ", count: indent) + OldStyle.text(held, indent) }
}

open class NSMutableArray: NSArray, @unchecked Sendable {
    public init(capacity: Int) { super.init(array: []) }
    public override init(array: [Any]) { super.init(array: array) }
    public override init() { super.init() }
    public override func copy(with zone: NSZone? = nil) -> Any { NSArray(array: held) }
    open override subscript(i: Int) -> Any { get { object(at: i) } set { if i == count { insert(newValue, at: i) } else { replaceObject(at: i, with: newValue) } } }
    open func add(_ x: Any) { if isOurs { held.append(solid(x)) } else { insert(x, at: count) } }
    open func insert(_ x: Any, at i: Int) { held.insert(solid(x), at: i) }
    open func removeLastObject() { if isOurs { _ = held.popLast() } else if count > 0 { removeObject(at: count - 1) } }
    open func removeObject(at i: Int) { held.remove(at: i) }
    open func replaceObject(at i: Int, with x: Any) { held[i] = solid(x) }
    private func removeEach(_ gone: (Any) -> Bool) { if isOurs { held.removeAll(where: gone) } else { for i in (0..<count).reversed() where gone(object(at: i)) { removeObject(at: i) } } }

    open func addObjects(from all: [Any]) { if isOurs { held += all } else { for x in all { insert(x, at: count) } } }
    open func insert(_ all: [Any], at places: IndexSet) { for (x, i) in zip(all, places) { insert(x, at: i) } }
    open func removeObjects(at i: IndexSet) { for r in i.rangeView.reversed() { removeObjects(in: NSRange(r)) } }
    open func removeObjects(in r: NSRange) { if isOurs { held.removeSubrange(r.location..<r.upperBound) } else { for _ in 0..<r.length { removeObject(at: r.location) } } }
    open func removeObjects(in all: [Any]) { removeEach { x in all.contains { same($0, x) } } }
    open func remove(_ x: Any) { removeEach { same($0, x) } }
    open func removeObject(identicalTo x: Any) { removeEach { $0 as AnyObject === x as AnyObject } }
    open func removeAllObjects() { if isOurs { held = [] } else { for i in (0..<count).reversed() { removeObject(at: i) } } }
    open func replaceObjects(at i: IndexSet, with all: [Any]) { for (i, x) in zip(i, all) { replaceObject(at: i, with: x) } }
    open func replaceObjects(in r: NSRange, withObjectsFrom all: [Any]) {
        if isOurs { held.replaceSubrange(r.location..<r.upperBound, with: all); return }
        for (i, x) in all.enumerated() { if i < r.length { replaceObject(at: r.location + i, with: x) } else { insert(x, at: r.location + i) } }
        if all.count < r.length { removeObjects(in: NSRange(location: r.location + all.count, length: r.length - all.count)) }
    }
    open func exchangeObject(at i: Int, withObjectAt j: Int) { let x = object(at: i); replaceObject(at: i, with: object(at: j)); replaceObject(at: j, with: x) }
    open func setArray(_ all: [Any]) { replaceObjects(in: NSRange(location: 0, length: count), withObjectsFrom: all) }
    private func put(_ all: [Any]) { if isOurs { held = all } else { for (i, x) in all.enumerated() { replaceObject(at: i, with: x) } } }
    open func sort(comparator c: Comparator) { put(held.sorted { c($0, $1) == .orderedAscending }) }
    open func sort(options: NSSortOptions = [], usingComparator c: Comparator) { sort(comparator: c) }
    open func sort(using all: [NSSortDescriptor]) { put(sortedArray(using: all)) }
}

// MARK: Tables

open class NSDictionary: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, Sequence, ExpressibleByDictionaryLiteral, @unchecked Sendable {
    /// All of it, or nothing while it is in `plain`: that is what is wanted of most that comes from a text of JSON.
    private var table: [AnyHashable: Any]
    fileprivate final var isOurs: Bool { let t = type(of: self); return t == NSDictionary.self || t == NSMutableDictionary.self || t == _CFDictionary.self }
    private(set) var plain: [String: Any]?
    /// Objects that were made for who asks by address for what isn't one: they stay as long as the dictionary.
    private var lent: [AnyHashable: AnyObject] = [:]
    final func address(_ v: Any, lentFor key: AnyHashable, asKey: Bool) -> UnsafeRawPointer {
        if type(of: v) is AnyClass { return UnsafeRawPointer(Unmanaged.passUnretained(v as AnyObject).toOpaque()) }
        let place: AnyHashable = asKey ? [key] as [AnyHashable] : key
        let o = lent[place] ?? v as AnyObject
        lent[place] = o
        return UnsafeRawPointer(Unmanaged.passUnretained(o).toOpaque())
    }
    fileprivate(set) var held: [AnyHashable: Any] {
        // What a class of somebody else's has is behind its `keyEnumerator` and its `object(forKey:)`.
        get { if !isOurs { return gathered() }; settle(); return table }
        _modify { settle(); yield &table }
    }
    private func gathered() -> [AnyHashable: Any] {
        var out: [AnyHashable: Any] = [:]
        for k in keyEnumerator() { out[plainKey(k)] = object(forKey: k) }
        return out
    }
    private func settle() {
        guard let p = plain else { return }
        table = Dictionary(uniqueKeysWithValues: p.lazy.map { (AnyHashable($0.key), $0.value) })
        plain = nil
    }
    public override init() { table = [:] }
    init(held: [AnyHashable: Any]) { table = held }
    init(plain: [String: Any]) { table = [:]; self.plain = plain }
    public init(dictionary: [AnyHashable: Any]) {
        // Keys that are Swift's already, as nearly all are, stay in the table that they come in.
        table = dictionary.keys.contains { $0.base is NSObject } ? Dictionary(dictionary.map { (plainKey($0.key.base), solid($0.value)) }) { $1 } : solids(dictionary)
    }
    convenience init(_ plain: [String: Any]) { self.init(plain: solids(plain)) }
    public convenience init(dictionary: [AnyHashable: Any], copyItems: Bool) { self.init(dictionary: copyItems ? dictionary.mapValues { ($0 as? NSCopying)?.copy(with: nil) ?? $0 } : dictionary) }
    public convenience init(dictionary: NSDictionary) { self.init(held: dictionary.held) }
    public convenience init(object: Any, forKey key: any NSCopying) { self.init(held: [plainKey(key): solid(object)]) }
    public convenience init(objects: [Any], forKeys keys: [Any]) { self.init(held: Dictionary(zip(keys.map(plainKey), solids(objects))) { a, _ in a }) }
    public required convenience init(dictionaryLiteral all: (Any, Any)...) { self.init(held: Dictionary(all.map { (plainKey($0), solid($1)) }) { $1 }) }
    public convenience init(contentsOf url: URL, error: ()) throws {
        guard let all = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any] else { throw CocoaError(.propertyListReadCorrupt) }
        self.init(all)
    }
    public convenience init?(contentsOf url: URL) { do { try self.init(contentsOf: url, error: ()) } catch { return nil } }
    public convenience init?(contentsOfFile path: String) { self.init(contentsOf: URL(fileURLWithPath: path)) }
    public required convenience init?(coder: NSCoder) { self.init(objects: coder.decodeObjects("NS.objects"), forKeys: coder.decodeObjects("NS.keys")) }
    public func encode(with coder: NSCoder) { let all = Array(held); coder.encodeObjects(all.map { $0.key.base }, "NS.keys"); coder.encodeObjects(all.map { $0.value }, "NS.objects") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { type(of: self) == NSDictionary.self ? self : NSDictionary(held: held) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableDictionary(held: held) }

    open var count: Int { settle(); return table.count }
    open var allKeys: [Any] { held.keys.map { $0.base as AnyObject } }
    open var allValues: [Any] { held.values.map { $0 as AnyObject } }
    open func object(forKey key: Any) -> Any? { settle(); return table[plainKey(key)] }
    open override func value(forKey key: String) -> Any? { key.hasPrefix("@") ? super.value(forKey: String(key.dropFirst())) : object(forKey: key) }
    open subscript(key: Any) -> Any? { object(forKey: key) }
    public func makeIterator() -> AnyIterator<(key: Any, value: Any)> { var i = held.makeIterator(); return AnyIterator { i.next().map { ($0.key.base, $0.value) } } }
    open func keyEnumerator() -> NSEnumerator { settle(); return Listing(table.keys.map { $0.base as AnyObject }) }
    open func objectEnumerator() -> NSEnumerator { Listing(allValues) }
    open func allKeys(for x: Any) -> [Any] { held.filter { same($0.value, x) }.map { $0.key.base as AnyObject } }
    open func objects(forKeys keys: [Any], notFoundMarker marker: Any) -> [Any] { keys.map { self[$0] ?? marker } }
    open func enumerateKeysAndObjects(options: NSEnumerationOptions = [], using f: (Any, Any, UnsafeMutablePointer<ObjCBool>) -> Void) { eachUntilStopped(held) { f($0.key.base, $0.value, $1) } }
    open func enumerateKeysAndObjects(_ f: (Any, Any, UnsafeMutablePointer<ObjCBool>) -> Void) { enumerateKeysAndObjects(options: [], using: f) }
    open func keysOfEntries(options: NSEnumerationOptions = [], passingTest f: (Any, Any, UnsafeMutablePointer<ObjCBool>) -> Bool) -> Set<AnyHashable> {
        var out = Set<AnyHashable>()
        eachUntilStopped(held) { if f($0.key.base, $0.value, $1) { out.insert($0.key) } }
        return out
    }
    open func keysSortedByValue(options: NSSortOptions = [], usingComparator c: (Any, Any) -> ComparisonResult) -> [Any] { held.sorted { c($0.value, $1.value) == .orderedAscending }.map { $0.key.base } }
    open func keysSortedByValue(comparator c: (Any, Any) -> ComparisonResult) -> [Any] { keysSortedByValue(usingComparator: c) }
    open func write(to url: URL) throws { try PropertyListSerialization.data(fromPropertyList: held, format: .xml, options: 0).write(to: url, options: .atomic) }
    @discardableResult open func write(to url: URL, atomically: Bool) -> Bool { (try? write(to: url)) != nil }
    @discardableResult open func write(toFile path: String, atomically: Bool) -> Bool { write(to: URL(fileURLWithPath: path), atomically: atomically) }

    open func isEqual(to other: [AnyHashable: Any]) -> Bool { isEqual(NSDictionary(dictionary: other)) }
    open override func isEqual(_ o: Any?) -> Bool {
        guard let other = o as? NSDictionary ?? (o as? [AnyHashable: Any]).map({ NSDictionary(dictionary: $0) }) else { return false }
        return other === self || held.count == other.held.count && held.allSatisfy { k, v in other.held[k].map { same(v, $0) } ?? false }
    }
    open override var hash: Int { count }
    open override var description: String { OldStyle.text(held, 0) }
    open func description(withLocale locale: Any?, indent: Int = 0) -> String { String(repeating: "    ", count: indent) + OldStyle.text(held, indent) }
    open var descriptionInStringsFileFormat: String { held.sorted { "\($0.key)" < "\($1.key)" }.map { "\(OldStyle.quoted("\($0.key)")) = \(OldStyle.quoted("\($0.value)"));\n" }.joined() }
}

open class NSMutableDictionary: NSDictionary, @unchecked Sendable {
    public override init() { super.init() }
    override init(held: [AnyHashable: Any]) { super.init(held: held) }
    override init(plain: [String: Any]) { super.init(plain: plain) }
    public override init(dictionary: [AnyHashable: Any]) { super.init(dictionary: dictionary) }
    public convenience init(capacity: Int) { self.init() }
    public override func copy(with zone: NSZone? = nil) -> Any { NSDictionary(held: held) }
    /// Whoever watches one of its keys hears of it.
    private func set(_ key: Any, _ x: Any?) {
        guard !KeyWatchers.all.isEmpty, let name = key as? String, KeyWatchers.all[ObjectIdentifier(self)] != nil else { held[plainKey(key)] = x.map(solid); return }
        willChangeValue(forKey: name)
        held[name] = x.map(solid)
        didChangeValue(forKey: name)
    }
    open override subscript(key: Any) -> Any? { get { object(forKey: key) } set { if let newValue { put(newValue, key) } else { removeObject(forKey: key) } } }
    open func setObject(_ x: Any, forKey key: any NSCopying) { set(key, x) }
    private func put(_ x: Any, _ key: Any) { if isOurs { set(key, x) } else { setObject(x, forKey: key as AnyObject as! any NSCopying) } }
    open override func setValue(_ x: Any?, forKey key: String) { self[key] = x }
    open func removeObject(forKey key: Any) { set(key, nil) }
    open func removeObjects(forKeys keys: [Any]) { for k in keys { removeObject(forKey: k) } }
    open func removeAllObjects() { if isOurs { held = [:] } else { removeObjects(forKeys: allKeys) } }
    open func addEntries(from other: [AnyHashable: Any]) {
        let all = NSDictionary(dictionary: other).held
        if isOurs { held.merge(all) { $1 } } else { for (k, v) in all { put(v, k.base) } }
    }
    open func setDictionary(_ other: [AnyHashable: Any]) { if isOurs { held = NSDictionary(dictionary: other).held } else { removeAllObjects(); addEntries(from: other) } }
}

// MARK: Sets

open class NSSet: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, Sequence, ExpressibleByArrayLiteral, @unchecked Sendable {
    private var own: Set<AnyHashable>
    open var _isOurs: Bool { let t = type(of: self); return t == NSSet.self || t == NSMutableSet.self || t == NSCountedSet.self }
    /// What a class of somebody else's has is behind its `objectEnumerator`, and changes by `add` and `remove`.
    fileprivate(set) var held: Set<AnyHashable> {
        get { _isOurs ? own : Set(objectEnumerator().map(plainKey)) }
        _modify { yield &own }
    }
    public override init() { own = [] }
    /// For a set that gets its objects when somebody wants them: `_isOurs` is asked before.
    public final func _fill(_ all: [Any]) { own = Set(all.map(plainKey)) }
    public init(set: Set<AnyHashable>) { own = set.contains { $0.base is NSObject } ? Set(set.map { plainKey($0.base) }) : set }
    public init(array: [Any]) { own = Set(array.map(plainKey)) }
    public convenience init(set: NSSet) { self.init(set: set.held) }
    public convenience init(object: Any) { self.init(array: [object]) }
    public convenience init(objects: Any...) { self.init(array: objects) }
    public required convenience init(arrayLiteral all: Any...) { self.init(array: all) }
    public required convenience init?(coder: NSCoder) { self.init(array: coder.decodeObjects("NS.objects")) }
    public func encode(with coder: NSCoder) { coder.encodeObjects(allObjects, "NS.objects") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { type(of: self) == NSSet.self ? self : NSSet(set: held) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableSet(set: held) }

    open var count: Int { own.count }
    open var allObjects: [Any] { _isOurs ? own.map { $0.given } : Array(objectEnumerator()) }
    open override func value(forKey key: String) -> Any { key.hasPrefix("@") ? value(forKeyPath: key)! : NSSet(array: held.compactMap { keyed($0.base, key) }) }
    open override func value(forKeyPath path: String) -> Any? { many(allObjects, path) { super.value(forKeyPath: $0) } }
    open override func setValue(_ x: Any?, forKey key: String) { for one in held { (one.base as AnyObject as? NSObject)?.setValue(x, forKey: key) } }
    open func anyObject() -> Any? { held.first?.given }
    open func contains(_ x: Any) -> Bool { member(x) != nil }
    open func member(_ x: Any) -> Any? { own.firstIndex(of: plainKey(x)).map { own[$0].given } }
    public func makeIterator() -> IndexingIterator<[Any]> { allObjects.makeIterator() }
    open func objectEnumerator() -> NSEnumerator { Listing(own.map { $0.given }) }
    open func adding(_ x: Any) -> Set<AnyHashable> { held.union([plainKey(x)]) }
    open func addingObjects(from other: Set<AnyHashable>) -> Set<AnyHashable> { held.union(NSSet(set: other).held) }
    open func addingObjects(from other: [Any]) -> Set<AnyHashable> { held.union(other.map(plainKey)) }
    open func intersects(_ other: Set<AnyHashable>) -> Bool { !held.isDisjoint(with: NSSet(set: other).held) }
    open func isSubset(of other: Set<AnyHashable>) -> Bool { held.isSubset(of: NSSet(set: other).held) }
    open func enumerateObjects(options: NSEnumerationOptions = [], using f: (Any, UnsafeMutablePointer<ObjCBool>) -> Void) { eachUntilStopped(held) { f($0.given, $1) } }
    open func enumerateObjects(_ f: (Any, UnsafeMutablePointer<ObjCBool>) -> Void) { enumerateObjects(options: [], using: f) }
    open func objects(options: NSEnumerationOptions = [], passingTest f: (Any, UnsafeMutablePointer<ObjCBool>) -> Bool) -> Set<AnyHashable> {
        var out = Set<AnyHashable>()
        eachUntilStopped(held) { if f($0.given, $1) { out.insert($0) } }
        return out
    }
    open func sortedArray(using all: [NSSortDescriptor]) -> [Any] { NSArray(array: allObjects).sortedArray(using: all) }
    open func isEqual(to other: Set<AnyHashable>) -> Bool { held == NSSet(set: other).held }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSSet).map { $0.held == held } ?? (o as? Set<AnyHashable>).map { isEqual(to: $0) } ?? false }
    open override var hash: Int { count }
    open override var description: String { OldStyle.set(allObjects, 0) }
}
open class NSMutableSet: NSSet, @unchecked Sendable {
    public convenience init(capacity: Int) { self.init() }
    public override func copy(with zone: NSZone? = nil) -> Any { NSSet(set: held) }
    /// For a set that stands for what somebody else has
    open func _changed() {}
    open func add(_ x: Any) { held.insert(plainKey(x)); _changed() }
    /// Makes it these, one by one if it is of somebody else's class.
    private func become(_ all: Set<AnyHashable>) {
        if _isOurs { held = all; _changed(); return }
        let before = held
        for x in before.subtracting(all) { remove(x.given) }
        for x in all.subtracting(before) { add(x.given) }
    }
    open func addObjects(from all: [Any]) { if _isOurs { for x in all { held.insert(plainKey(x)) }; _changed() } else { for x in all { add(x) } } }
    open func remove(_ x: Any) { held.remove(plainKey(x)); _changed() }
    open func removeAllObjects() { become([]) }
    open func union(_ o: Set<AnyHashable>) { become(held.union(NSSet(set: o).held)) }
    open func intersect(_ o: Set<AnyHashable>) { become(held.intersection(NSSet(set: o).held)) }
    open func minus(_ o: Set<AnyHashable>) { become(held.subtracting(NSSet(set: o).held)) }
    open func setSet(_ o: Set<AnyHashable>) { become(NSSet(set: o).held) }
    open func filter(using p: NSPredicate) { become(held.filter { p.evaluate(with: $0.given) }) }
}
open class NSCountedSet: NSMutableSet, @unchecked Sendable {
    private var times: [AnyHashable: Int] = [:]
    public override init() { super.init() }
    public override init(array: [Any]) { super.init(array: array); for x in array { times[plainKey(x), default: 0] += 1 } }
    public override init(set: Set<AnyHashable>) { super.init(set: set); for x in held { times[x] = 1 } }
    open func count(for x: Any) -> Int { times[plainKey(x)] ?? 0 }
    open override func add(_ x: Any) { times[plainKey(x), default: 0] += 1; super.add(x) }
    open override func addObjects(from all: [Any]) { for x in all { add(x) } }
    open override func remove(_ x: Any) { let k = plainKey(x); guard let n = times[k] else { return }; times[k] = n > 1 ? n - 1 : nil; if n == 1 { super.remove(x) } }
    open override func removeAllObjects() { times = [:]; super.removeAllObjects() }
}

/// A set that keeps the order in which things came.
open class NSOrderedSet: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, Sequence, ExpressibleByArrayLiteral, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("an ordered set from an archive") }
    open func encode(with c: NSCoder) { unready("an ordered set in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    fileprivate(set) var list: [Any] = []
    fileprivate(set) var there = Set<AnyHashable>()
    public override init() {}
    public init(array: [Any]) { for x in array where there.insert(plainKey(x)).inserted { list.append(x) } }
    public convenience init(object: Any) { self.init(array: [object]) }
    public convenience init(objects: Any...) { self.init(array: objects) }
    public convenience init(orderedSet: NSOrderedSet) { self.init(array: orderedSet.list) }
    public convenience init(set: Set<AnyHashable>) { self.init(array: set.map { $0.base }) }
    public required convenience init(arrayLiteral all: Any...) { self.init(array: all) }
    public func copy(with zone: NSZone? = nil) -> Any { NSOrderedSet(array: list) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableOrderedSet(array: list) }
    open var count: Int { list.count }
    open var array: [Any] { list }
    open override func value(forKey key: String) -> Any { key.hasPrefix("@") ? value(forKeyPath: key)! : NSOrderedSet(array: list.compactMap { keyed($0, key) }) }
    open override func value(forKeyPath path: String) -> Any? { many(list, path) { super.value(forKeyPath: $0) } }
    open override func setValue(_ x: Any?, forKey key: String) { for one in list { (one as AnyObject as? NSObject)?.setValue(x, forKey: key) } }
    open var set: Set<AnyHashable> { there }
    open var firstObject: Any? { list.first }
    open var lastObject: Any? { list.last }
    open var reversed: NSOrderedSet { NSOrderedSet(array: list.reversed()) }
    open func objectEnumerator() -> NSEnumerator { Listing(list) }
    open func reverseObjectEnumerator() -> NSEnumerator { Listing(list.reversed()) }
    open func object(at i: Int) -> Any { i >= 0 && i < list.count ? list[i] : beyond(i, list.count) }
    public subscript(i: Int) -> Any { object(at: i) }
    open func contains(_ x: Any) -> Bool { there.contains(plainKey(x)) }
    open func index(of x: Any) -> Int { contains(x) ? list.firstIndex { same($0, x) } ?? NSNotFound : NSNotFound }
    open func isSubset(of o: NSOrderedSet) -> Bool { there.isSubset(of: o.there) }
    open func intersects(_ o: NSOrderedSet) -> Bool { !there.isDisjoint(with: o.there) }
    public func makeIterator() -> IndexingIterator<[Any]> { list.makeIterator() }
    open func enumerateObjects(_ f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { eachUntilStopped(list.indices) { f(list[$0], $0, $1) } }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSOrderedSet).map { NSArray(array: list).isEqual(to: $0.list) } ?? false }
    open override var hash: Int { count }
    open override var description: String { OldStyle.set(list, 0) }
}
open class NSMutableOrderedSet: NSOrderedSet, @unchecked Sendable {
    /// For a set that stands for what somebody else has
    open func _changed() {}
    private func become(_ all: [Any]) { (list, there) = ([], []); for x in all where there.insert(plainKey(x)).inserted { list.append(x) }; _changed() }
    open func add(_ x: Any) { if there.insert(plainKey(x)).inserted { list.append(x); _changed() } }
    open func addObjects(from all: [Any]) { for x in all where there.insert(plainKey(x)).inserted { list.append(x) }; _changed() }
    open func insert(_ x: Any, at i: Int) { if there.insert(plainKey(x)).inserted { list.insert(x, at: i); _changed() } }
    open func insert(_ all: [Any], at places: IndexSet) { for (x, i) in zip(all, places) where there.insert(plainKey(x)).inserted { list.insert(x, at: i) }; _changed() }
    open func remove(_ x: Any) { if there.remove(plainKey(x)) != nil { list.removeAll { same($0, x) }; _changed() } }
    open func removeObject(at i: Int) { there.remove(plainKey(list.remove(at: i))); _changed() }
    open func removeObjects(at places: IndexSet) { for i in places.reversed() { there.remove(plainKey(list.remove(at: i))) }; _changed() }
    open func removeObjects(in all: [Any]) { let gone = Set(all.map(plainKey)); list.removeAll { gone.contains(plainKey($0)) }; there.subtract(gone); _changed() }
    open func removeAllObjects() { list = []; there = []; _changed() }
    open func replaceObject(at i: Int, with x: Any) { there.remove(plainKey(list[i])); there.insert(plainKey(x)); list[i] = x; _changed() }
    open func replaceObjects(at places: IndexSet, with all: [Any]) { for (i, x) in zip(places, all) { there.remove(plainKey(list[i])); there.insert(plainKey(x)); list[i] = x }; _changed() }
    open func exchangeObject(at i: Int, withObjectAt k: Int) { list.swapAt(i, k); _changed() }
    /// Those at `places` go to where `to` is once they are out.
    open func moveObjects(at places: IndexSet, to: Int) { let some = places.map { list[$0] }; for i in places.reversed() { list.remove(at: i) }; list.insert(contentsOf: some, at: to); _changed() }
    open func union(_ o: NSOrderedSet) { addObjects(from: o.list) }
    open func minus(_ o: NSOrderedSet) { removeObjects(in: o.list) }
    open func intersect(_ o: NSOrderedSet) { become(list.filter { o.contains($0) }) }
    open func sort(using all: [NSSortDescriptor]) { become(NSArray(array: list).sortedArray(using: all)) }
    open func sort(comparator f: (Any, Any) -> ComparisonResult) { become(list.sorted { f($0, $1) == .orderedAscending }) }
    open func filter(using p: NSPredicate) { become(list.filter { p.evaluate(with: $0) }) }
}
extension NSOrderedSet {
    public func sortedArray(using all: [NSSortDescriptor]) -> [Any] { NSArray(array: list).sortedArray(using: all) }
    public func filtered(using p: NSPredicate) -> NSOrderedSet { NSOrderedSet(array: list.filter { p.evaluate(with: $0) }) }
    public func objects(at places: IndexSet) -> [Any] { places.map { list[$0] } }
    public func enumerateObjects(options: NSEnumerationOptions, using f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { eachUntilStopped(options.contains(.reverse) ? Array(list.indices.reversed()) : Array(list.indices)) { f(list[$0], $0, $1) } }
}

open class NSSortDescriptor: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let key: String?, ascending: Bool, keyPath: AnyKeyPath?
    public private(set) var selector: Selector?
    let how: Comparator, value: (Any) -> Any?
    public init<Root, Value>(keyPath: KeyPath<Root, Value>, ascending: Bool, comparator: @escaping Comparator) {
        // What Objective-C knows has a name.
        (key, self.ascending, self.keyPath, how) = (Root.self is NSObject.Type ? keyPath._path : nil, ascending, keyPath, comparator)
        value = { ($0 as? Root).flatMap { _bareValue($0[keyPath: keyPath]) } }
    }
    public convenience init(key: String?, ascending: Bool, selector: Selector?) {
        self.init(key: key, ascending: ascending, comparator: selector.flatMap { Self.named[$0.name] } ?? { a, b in
            guard let selector, let r = selector.send(to: a as AnyObject, b) else { return NSSortDescriptor.natural(a, b) }
            return r as? ComparisonResult ?? (r as? NSNumber).flatMap { ComparisonResult(rawValue: $0.intValue) } ?? .orderedSame
        })
        self.selector = selector
    }
    /// The comparisons that texts have of themselves
    private static let named: [String: Comparator] = [
        "compare:": natural,
        "caseInsensitiveCompare:": { ($0 as? String).flatMap { a in ($1 as? String).map { a.caseInsensitiveCompare($0) } } ?? natural($0, $1) },
        "localizedCompare:": { ($0 as? String).flatMap { a in ($1 as? String).map { a.localizedCompare($0) } } ?? natural($0, $1) },
        "localizedCaseInsensitiveCompare:": { ($0 as? String).flatMap { a in ($1 as? String).map { a.localizedCaseInsensitiveCompare($0) } } ?? natural($0, $1) },
        "localizedStandardCompare:": { ($0 as? String).flatMap { a in ($1 as? String).map { a.localizedStandardCompare($0) } } ?? natural($0, $1) },
    ]
    public convenience init<Root, Value>(keyPath: KeyPath<Root, Value>, ascending: Bool) { self.init(keyPath: keyPath, ascending: ascending, comparator: NSSortDescriptor.natural); _isOwn = false }
    /// Whether its maker said how to compare
    public private(set) var _isOwn = true
    public init(key: String?, ascending: Bool, comparator: @escaping Comparator) {
        (self.key, self.ascending, keyPath, how) = (key, ascending, nil, comparator)
        value = { x in key == nil || key == "self" ? x : (x as AnyObject as? NSObject)?.value(forKeyPath: key!) }
    }
    public convenience init(key: String?, ascending: Bool) { self.init(key: key, ascending: ascending, comparator: NSSortDescriptor.natural); _isOwn = false }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public class var supportsSecureCoding: Bool { true }
    /// One with a comparator of the app's can't be kept: nobody knows what it does.
    public func encode(with c: NSCoder) {
        if _isOwn, selector == nil { _raise(.invalidArgumentException, "NSSortDescriptors using comparator blocks cannot be encoded") }
        c.encode(key, forKey: "NSKey"); c.encode(ascending, forKey: "NSAscending"); c.encode(selector?.name ?? "compare:", forKey: "NSSelector")
    }
    public required convenience init?(coder c: NSCoder) {
        self.init(key: c.decodeObject(of: NSString.self, forKey: "NSKey").map { String($0) }, ascending: c.decodeBool(forKey: "NSAscending"), selector: c.decodeObject(of: NSString.self, forKey: "NSSelector").map { Selector(String($0)) })
        isShut = c.requiresSecureCoding
    }
    /// What comes out of an archive calls nothing until the app says that it may.
    private var isShut = false
    open func allowEvaluation() { isShut = false }
    open var comparator: Comparator { how }
    open func compare(_ a: Any, to b: Any) -> ComparisonResult {
        if isShut { _raise(.invalidArgumentException, "NSSortDescriptor evaluation forbidden: -allowEvaluation wasn't called") }
        let r: ComparisonResult
        switch (value(a), value(b)) {
        case (nil, nil): r = .orderedSame
        case (nil, _): r = .orderedAscending
        case (_, nil): r = .orderedDescending
        case (let x?, let y?): r = how(x, y)
        }
        return ascending ? r : r.reversed
    }
    open var reversedSortDescriptor: Any { NSSortDescriptor(like: self) }
    private init(like o: NSSortDescriptor) { (key, ascending, keyPath, selector, how, value, _isOwn) = (o.key, !o.ascending, o.keyPath, o.selector, o.how, o.value, o._isOwn) }
    static func compare(_ a: Any, _ b: Any, _ all: [NSSortDescriptor]) -> ComparisonResult { for d in all { let r = d.compare(a, to: b); if r != .orderedSame { return r } }; return .orderedSame }
    static func natural(_ a: Any, _ b: Any) -> ComparisonResult {
        if let a = a as? String, let b = b as? String { return a.compare(b) }
        if let a = boxed(a) as? NSNumber, let b = boxed(b) as? NSNumber { return a.compare(b) }
        if let a = a as? Date, let b = b as? Date { return a.compare(b) }
        unready("sorting \(type(of: a)) with a sort descriptor that has no comparator")
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSSortDescriptor).map { $0.key == key && $0.ascending == ascending && $0.selector == selector && $0.keyPath == keyPath } ?? false }
    open override var hash: Int { (key ?? "").hashValue }
    open override var description: String { "(\(key ?? keyPath.map { "\($0)" } ?? "(null)"), \(ascending ? "ascending" : "descending"), NO, \(selector?.name ?? "compare:"))" }
}
/// What is in an optional that is known only as anything, however many there are around it
public func _unwrapped(_ v: Any) -> Any? { guard let m = v as? any OptionalValue else { return v }; return m.inner.flatMap { $0 }.flatMap(_unwrapped) }
/// The same, with nothing for an `NSNull`
public func _bareValue(_ v: Any) -> Any? { _unwrapped(v).flatMap { $0 is NSNull ? nil : $0 } }

// MARK: Text of the old kind, `{ a = 1; }`

enum OldStyle {
    static func text(_ v: Any, _ indent: Int) -> String {
        let pad = String(repeating: "    ", count: indent)
        switch v {
        case let v as NSArray: return list(v.held, pad, indent, "(", ")")
        case let v as NSSet: return quoted(v.description)
        case let v as NSDictionary: return pairs(v.held, pad, indent)
        case let v as String: return quoted(v)
        case let v as Data: return NSData(data: v).description
        case let v as NSData: return v.description
        case let v as [Any]: return list(v, pad, indent, "(", ")")
        case let v as [AnyHashable: Any]: return pairs(v, pad, indent)
        default: return quoted(v is NSObject || !(boxed(v) is NSObject?) || !(boxed(v) is SwiftValue?) ? Formatted.shown(v, nil) : String(reflecting: v))
        }
    }
    private static func pairs(_ v: [AnyHashable: Any], _ pad: String, _ indent: Int) -> String {
        // Apple sorts the keys when all of them are text.
        let keys = v.keys.allSatisfy { $0.base is String } ? v.keys.map { (parted($0.base as! String), $0) }.sorted { $0.0.lexicographicallyPrecedes($1.0) }.map { $0.1 } : Array(v.keys)
        return "{\n" + keys.map { "\(pad)    \(text($0.base, indent + 1)) = \(whole(v[$0]!, indent + 1));\n" }.joined() + pad + "}"
    }
    /// A letter and its accent are two to who sorts.
    private static func parted(_ s: String) -> String.UTF16View { (s.utf8.allSatisfy { $0 < 128 } ? s : s.decomposedStringWithCanonicalMapping).utf16 }
    private static func list(_ all: [Any], _ pad: String, _ indent: Int, _ open: String, _ close: String) -> String {
        "\(open)\n" + all.map { "\(pad)    \(whole($0, indent + 1))" }.joined(separator: ",\n") + (all.isEmpty ? "" : "\n") + pad + close
    }
    /// A collection in another starts on a line of its own after some spaces, which is how it has always been.
    private static func whole(_ v: Any, _ indent: Int) -> String {
        let t = text(v, indent)
        return v is NSArray || v is NSDictionary || v is [Any] || v is [AnyHashable: Any] ? String(repeating: "    ", count: indent) + t : t
    }
    /// A set has its objects as they say themselves, where a list puts them between quotes.
    static func set(_ all: [Any], _ indent: Int) -> String {
        let pad = String(repeating: "    ", count: indent)
        func one(_ v: Any) -> String { v is NSObject && !(v is String || v is NSNumber || v is NSDate || v is NSData || v is NSArray || v is NSDictionary || v is NSSet) ? Formatted.shown(v, nil) : whole(v, indent + 1) }
        return "{(\n" + all.map { "\(pad)    \(one($0))" }.joined(separator: ",\n") + (all.isEmpty ? "" : "\n") + pad + ")}"
    }
    static func quoted(_ s: String) -> String {
        if !s.isEmpty, s.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 || $0 >= 65 && $0 <= 90 || $0 >= 97 && $0 <= 122 }) { return s }
        var out = "\""
        for u in s.utf16 {
            switch u {
            case 34: out += "\\\""
            case 92: out += "\\\\"
            case 10: out += "\\n"
            case 9: out += "\\t"
            case 7: out += "\\a"
            case 8: out += "\\b"
            case 11: out += "\\v"
            case 12: out += "\\f"
            case 0..<128: out.unicodeScalars.append(Unicode.Scalar(UInt8(u)))
            default: let h = String(u, radix: 16); out += "\\U" + String(repeating: "0", count: 4 - h.count) + h
            }
        }
        return out + "\""
    }
}

// MARK: Tables that hold weakly, and the cache

/// How a collection of pointers holds, compares and describes them. Here only what the options say comes of it.
open class NSPointerFunctions: NSObject, NSCopying, @unchecked Sendable {
    let options: Options
    public init(options: Options = []) { self.options = options }
    public func copy(with zone: NSZone? = nil) -> Any { NSPointerFunctions(options: options) }
    private func own<T>(_ v: T?) { if v != nil { unready("functions of one's own for a collection of pointers (NSPointerFunctions)") as Void } }
    open var hashFunction: ((UnsafeRawPointer, ((UnsafeRawPointer) -> Int)?) -> Int)? { didSet { own(hashFunction) } }
    open var isEqualFunction: ((UnsafeRawPointer, UnsafeRawPointer, ((UnsafeRawPointer) -> Int)?) -> ObjCBool)? { didSet { own(isEqualFunction) } }
    open var sizeFunction: ((UnsafeRawPointer) -> Int)? { didSet { own(sizeFunction) } }
    open var descriptionFunction: ((UnsafeRawPointer) -> String?)? { didSet { own(descriptionFunction) } }
    open var acquireFunction: ((UnsafeRawPointer, ((UnsafeRawPointer) -> Int)?, ObjCBool) -> UnsafeMutableRawPointer)? { didSet { own(acquireFunction) } }
    open var relinquishFunction: ((UnsafeRawPointer, ((UnsafeRawPointer) -> Int)?) -> Void)? { didSet { own(relinquishFunction) } }
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let strongMemory: Options = [], opaqueMemory = Options(rawValue: 2), mallocMemory = Options(rawValue: 3), machVirtualMemory = Options(rawValue: 4), weakMemory = Options(rawValue: 5)
        public static let objectPersonality: Options = [], opaquePersonality = Options(rawValue: 256), objectPointerPersonality = Options(rawValue: 512), cStringPersonality = Options(rawValue: 768)
        public static let structPersonality = Options(rawValue: 1024), integerPersonality = Options(rawValue: 1280), copyIn = Options(rawValue: 65536)
    }
}
/// An object as a key: by what it says of itself when it is an NSObject, by where it is otherwise or when asked to.
struct ObjectKey: Hashable {
    let id: ObjectIdentifier, hash: Int
    weak var object: AnyObject?
    var held: AnyObject?
    let byPlace: Bool
    init(_ o: AnyObject, weakly: Bool, byPlace: Bool = false) {
        (id, object, held, self.byPlace) = (ObjectIdentifier(o), o, weakly ? nil : o, byPlace)
        hash = byPlace ? id.hashValue : (o as? NSObject)?.hash ?? id.hashValue
    }
    static func == (a: ObjectKey, b: ObjectKey) -> Bool {
        guard let x = a.object, let y = b.object else { return a.id == b.id && a.object == nil && b.object == nil }
        return x === y || !a.byPlace && (x as? NSObject)?.isEqual(y) == true
    }
    func hash(into h: inout Hasher) { h.combine(hash) }
}
@objc public final class NSMapTable<Key: AnyObject, Value: AnyObject>: NSObject, NSCopying, NSSecureCoding, NSFastEnumeration, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("a map table from an archive") }
    public func encode(with c: NSCoder) { unready("a map table in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { let other = NSMapTable(keyOptions: keys, valueOptions: values); for (k, v) in alive { other.setObject(v, forKey: k) }; return other }
    public typealias Options = NSPointerFunctions.Options
    private struct Slot { weak var weakly: Value?; var held: Value? }
    private var slots: [ObjectKey: Slot] = [:]
    private let keys: Options, values: Options
    /// Grows until the dead are worth looking for.
    private var sweepAt = 16
    public init(keyOptions: Options, valueOptions: Options, capacity: Int = 0) { (keys, values) = (keyOptions, valueOptions) }
    public convenience init(keyOptions: Options = [], valueOptions: Options = []) { self.init(keyOptions: keyOptions, valueOptions: valueOptions, capacity: 0) }
    public static func strongToStrongObjects() -> NSMapTable { NSMapTable(keyOptions: .strongMemory, valueOptions: .strongMemory) }
    public static func weakToStrongObjects() -> NSMapTable { NSMapTable(keyOptions: .weakMemory, valueOptions: .strongMemory) }
    public static func strongToWeakObjects() -> NSMapTable { NSMapTable(keyOptions: .strongMemory, valueOptions: .weakMemory) }
    public static func weakToWeakObjects() -> NSMapTable { NSMapTable(keyOptions: .weakMemory, valueOptions: .weakMemory) }

    private func key(_ k: Key, weakly: Bool) -> ObjectKey { ObjectKey(k, weakly: weakly, byPlace: keys.contains(.objectPointerPersonality)) }
    private var alive: [(Key, Value)] { slots.compactMap { k, s in (k.object as? Key).flatMap { k in (s.held ?? s.weakly).map { (k, $0) } } } }
    public var count: Int { slots.count }
    public func object(forKey k: Key?) -> Value? { k.flatMap { slots[key($0, weakly: true)] }.flatMap { $0.held ?? $0.weakly } }
    public func setObject(_ v: Value?, forKey k: Key?) {
        guard let k else { return }
        guard let v else { return removeObject(forKey: k) }
        if slots.count >= sweepAt { slots = slots.filter { $0.key.object != nil && ($0.value.held ?? $0.value.weakly) != nil }; sweepAt = max(16, slots.count * 2) }
        let place = key(k, weakly: keys.contains(.weakMemory))
        // One that is gone may have been where this one is now.
        slots[place] = nil
        slots[place] = Slot(weakly: v, held: values.contains(.weakMemory) ? nil : v)
    }
    public func removeObject(forKey k: Key?) { if let k { slots[key(k, weakly: true)] = nil } }
    public func removeAllObjects() { slots = [:] }
    public func keyEnumerator() -> NSEnumerator { Listing(alive.map { $0.0 }) }
    public func objectEnumerator() -> NSEnumerator? { Listing(alive.map { $0.1 }) }
    public var keyPointerFunctions: NSPointerFunctions { NSPointerFunctions(options: keys) }
    public var valuePointerFunctions: NSPointerFunctions { NSPointerFunctions(options: values) }
    public func dictionaryRepresentation() -> [AnyHashable: Any] { Dictionary(alive.map { (plainKey($0.0), $0.1 as Any) }) { $1 } }
}
@objc public final class NSHashTable<Object: AnyObject>: NSObject, NSCopying, NSSecureCoding, NSFastEnumeration, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("a hash table from an archive") }
    public func encode(with c: NSCoder) { unready("a hash table in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { let other = NSHashTable(options: options); for o in allObjects { other.add(o) }; return other }
    private var slots: Set<ObjectKey> = [], sweepAt = 16
    private let options: NSPointerFunctions.Options
    public var pointerFunctions: NSPointerFunctions { NSPointerFunctions(options: options) }
    public init(options: NSPointerFunctions.Options = [], capacity: Int = 0) { self.options = options }
    public static func weakObjects() -> NSHashTable { NSHashTable(options: .weakMemory) }
    private func key(_ o: Object, weakly: Bool) -> ObjectKey { ObjectKey(o, weakly: weakly, byPlace: options.contains(.objectPointerPersonality)) }
    public func add(_ o: Object?) {
        guard let o else { return }
        if slots.count >= sweepAt { slots = slots.filter { $0.object != nil }; sweepAt = max(16, slots.count * 2) }
        slots.insert(key(o, weakly: options.contains(.weakMemory)))
    }
    public func remove(_ o: Object?) { if let o { slots.remove(key(o, weakly: true)) } }
    public func removeAllObjects() { slots = [] }
    public func contains(_ o: Object?) -> Bool { o.map { slots.contains(key($0, weakly: true)) } ?? false }
    public func member(_ o: Object?) -> Object? { o.flatMap { slots.firstIndex(of: key($0, weakly: true)) }.flatMap { slots[$0].object as? Object } }
    public var allObjects: [Object] { slots.compactMap { $0.object as? Object } }
    public var anyObject: Object? { slots.lazy.compactMap { $0.object as? Object }.first }
    public var count: Int { slots.count }
    public func objectEnumerator() -> NSEnumerator { Listing(allObjects) }
    public var setRepresentation: Set<AnyHashable> { Set(allObjects.map(plainKey)) }
}

public protocol NSCacheDelegate: NSObjectProtocol { func cache(_ cache: NSCache<AnyObject, AnyObject>, willEvictObject obj: Any) }
extension NSCacheDelegate { public func cache(_ cache: NSCache<AnyObject, AnyObject>, willEvictObject obj: Any) {} }
public protocol NSDiscardableContent: AnyObject {
    func beginContentAccess() -> Bool
    func endContentAccess()
    func discardContentIfPossible()
    func isContentDiscarded() -> Bool
}
/// What was used longest ago goes first when there is too much.
@objc open class NSCache<KeyType: AnyObject, ObjectType: AnyObject>: NSObject, @unchecked Sendable {
    private struct Entry { var object: ObjectType, cost: Int, used: Int, content: (any NSDiscardableContent)? }
    private var entries: [ObjectKey: Entry] = [:], turn = 0, cost = 0
    open var name = ""
    open var totalCostLimit = 0 { didSet { trim() } }
    open var countLimit = 0 { didSet { trim() } }
    /// What has thrown its content away is then no longer in here.
    open var evictsObjectsWithDiscardedContent = true
    open weak var delegate: (any NSCacheDelegate)?
    public override init() {}
    open func object(forKey k: KeyType) -> ObjectType? {
        let key = ObjectKey(k, weakly: true)
        guard let one = entries[key] else { return nil }
        if let c = one.content, evictsObjectsWithDiscardedContent, c.isContentDiscarded() { out(entries.removeValue(forKey: key)!); return nil }
        // The order is only of use when there is a limit.
        if countLimit > 0 || totalCostLimit > 0 { turn += 1; entries[key]!.used = turn }
        return one.object
    }
    open func setObject(_ o: ObjectType, forKey k: KeyType) { setObject(o, forKey: k, cost: 0) }
    open func setObject(_ o: ObjectType, forKey k: KeyType, cost g: Int) {
        let key = ObjectKey(k, weakly: false)
        if let one = entries.removeValue(forKey: key) { if one.object === o { cost -= one.cost } else { out(one) } }
        turn += 1; cost += g
        entries[key] = Entry(object: o, cost: g, used: turn, content: o as? any NSDiscardableContent)
        trim()
    }
    open func removeObject(forKey k: KeyType) { if let one = entries.removeValue(forKey: ObjectKey(k, weakly: true)) { out(one) } }
    open func removeAllObjects() { let all = entries; entries = [:]; for one in all.values { out(one) } }
    /// Whoever leaves, for whatever reason, throws its content away, and the delegate hears of it.
    private func out(_ one: Entry) {
        cost -= one.cost
        one.content?.discardContentIfPossible()
        (delegate as? any NSCacheDelegate)?.cache(unsafeBitCast(self, to: NSCache<AnyObject, AnyObject>.self), willEvictObject: one.object)
    }
    /// Down to a little under the limit, so that the next ones don't look for the oldest again.
    private func trim() {
        guard countLimit > 0 && entries.count > countLimit || totalCostLimit > 0 && cost > totalCostLimit else { return }
        let roomy = countLimit > 64 ? countLimit - countLimit / 16 : countLimit
        for (k, one) in entries.sorted(by: { $0.value.used < $1.value.used }) {
            guard entries.count > 1, countLimit > 0 && entries.count > roomy || totalCostLimit > 0 && cost > totalCostLimit else { return }
            entries[k] = nil; out(one)
        }
    }
}
