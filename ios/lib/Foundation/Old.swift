// What is left of OpenStep and of C: pages of memory, the order of bytes, tables made by functions, assertions' handler and stand-ins for objects.

/// An iPhone's is four times this machine's.
public func NSPageSize() -> Int { 16384 }
public func NSLogPageSize() -> Int { 14 }
public func NSRoundUpToMultipleOfPageSize(_ n: Int) -> Int { (n + NSPageSize() - 1) / NSPageSize() * NSPageSize() }
public func NSRoundDownToMultipleOfPageSize(_ n: Int) -> Int { n / NSPageSize() * NSPageSize() }
public func NSAllocateMemoryPages(_ n: Int) -> UnsafeMutableRawPointer { let p = UnsafeMutableRawPointer.allocate(byteCount: NSRoundUpToMultipleOfPageSize(n), alignment: NSPageSize()); p.initializeMemory(as: UInt8.self, repeating: 0, count: NSRoundUpToMultipleOfPageSize(n)); return p }
public func NSDeallocateMemoryPages(_ p: UnsafeMutableRawPointer, _ n: Int) { p.deallocate() }
public func NSCopyMemoryPages(_ from: UnsafeRawPointer, _ to: UnsafeMutableRawPointer, _ n: Int) { to.copyMemory(from: from, byteCount: n) }
public func NSOpenStepRootDirectory() -> String { "/" }

public let NS_UnknownByteOrder = 0, NS_LittleEndian = 1, NS_BigEndian = 2
public func NSHostByteOrder() -> Int { NS_LittleEndian }
public struct NSSwappedFloat: Sendable { public var v: UInt32; public init() { v = 0 }; public init(v: UInt32) { self.v = v } }
public struct NSSwappedDouble: Sendable { public var v: UInt64; public init() { v = 0 }; public init(v: UInt64) { self.v = v } }
public func NSSwapShort(_ x: UInt16) -> UInt16 { x.byteSwapped }
public func NSSwapBigShortToHost(_ x: UInt16) -> UInt16 { x.byteSwapped }
public func NSSwapHostShortToBig(_ x: UInt16) -> UInt16 { x.byteSwapped }
public func NSSwapLittleShortToHost(_ x: UInt16) -> UInt16 { x }
public func NSSwapHostShortToLittle(_ x: UInt16) -> UInt16 { x }
public func NSSwapInt(_ x: UInt32) -> UInt32 { x.byteSwapped }
public func NSSwapBigIntToHost(_ x: UInt32) -> UInt32 { x.byteSwapped }
public func NSSwapHostIntToBig(_ x: UInt32) -> UInt32 { x.byteSwapped }
public func NSSwapLittleIntToHost(_ x: UInt32) -> UInt32 { x }
public func NSSwapHostIntToLittle(_ x: UInt32) -> UInt32 { x }
public func NSSwapLong(_ x: UInt) -> UInt { x.byteSwapped }
public func NSSwapBigLongToHost(_ x: UInt) -> UInt { x.byteSwapped }
public func NSSwapHostLongToBig(_ x: UInt) -> UInt { x.byteSwapped }
public func NSSwapLittleLongToHost(_ x: UInt) -> UInt { x }
public func NSSwapHostLongToLittle(_ x: UInt) -> UInt { x }
public func NSSwapLongLong(_ x: UInt64) -> UInt64 { x.byteSwapped }
public func NSSwapBigLongLongToHost(_ x: UInt64) -> UInt64 { x.byteSwapped }
public func NSSwapHostLongLongToBig(_ x: UInt64) -> UInt64 { x.byteSwapped }
public func NSSwapLittleLongLongToHost(_ x: UInt64) -> UInt64 { x }
public func NSSwapHostLongLongToLittle(_ x: UInt64) -> UInt64 { x }
public func NSSwapFloat(_ x: NSSwappedFloat) -> NSSwappedFloat { NSSwappedFloat(v: x.v.byteSwapped) }
public func NSConvertHostFloatToSwapped(_ x: Float) -> NSSwappedFloat { NSSwappedFloat(v: x.bitPattern) }
public func NSConvertSwappedFloatToHost(_ x: NSSwappedFloat) -> Float { Float(bitPattern: x.v) }
public func NSSwapHostFloatToBig(_ x: Float) -> NSSwappedFloat { NSSwappedFloat(v: x.bitPattern.byteSwapped) }
public func NSSwapBigFloatToHost(_ x: NSSwappedFloat) -> Float { Float(bitPattern: x.v.byteSwapped) }
public func NSSwapHostFloatToLittle(_ x: Float) -> NSSwappedFloat { NSSwappedFloat(v: x.bitPattern) }
public func NSSwapLittleFloatToHost(_ x: NSSwappedFloat) -> Float { Float(bitPattern: x.v) }
public func NSSwapDouble(_ x: NSSwappedDouble) -> NSSwappedDouble { NSSwappedDouble(v: x.v.byteSwapped) }
public func NSConvertHostDoubleToSwapped(_ x: Double) -> NSSwappedDouble { NSSwappedDouble(v: x.bitPattern) }
public func NSConvertSwappedDoubleToHost(_ x: NSSwappedDouble) -> Double { Double(bitPattern: x.v) }
public func NSSwapHostDoubleToBig(_ x: Double) -> NSSwappedDouble { NSSwappedDouble(v: x.bitPattern.byteSwapped) }
public func NSSwapBigDoubleToHost(_ x: NSSwappedDouble) -> Double { Double(bitPattern: x.v.byteSwapped) }
public func NSSwapHostDoubleToLittle(_ x: Double) -> NSSwappedDouble { NSSwappedDouble(v: x.bitPattern) }
public func NSSwapLittleDoubleToHost(_ x: NSSwappedDouble) -> Double { Double(bitPattern: x.v) }

// MARK: Tables by functions

// A table here is of objects: one that C makes of bare pointers isn't to be had.
public typealias NSMapTableOptions = Int
public typealias NSHashTableOptions = Int
public let NSMapTableStrongMemory: NSPointerFunctions.Options = [], NSMapTableWeakMemory: NSPointerFunctions.Options = .weakMemory, NSMapTableObjectPointerPersonality: NSPointerFunctions.Options = .objectPointerPersonality, NSMapTableCopyIn: NSPointerFunctions.Options = .copyIn
public let NSHashTableStrongMemory: NSPointerFunctions.Options = [], NSHashTableWeakMemory: NSPointerFunctions.Options = .weakMemory, NSHashTableObjectPointerPersonality: NSPointerFunctions.Options = .objectPointerPersonality, NSHashTableCopyIn: NSPointerFunctions.Options = .copyIn
public typealias _Table = NSMapTable<AnyObject, AnyObject>
private func object(_ p: UnsafeRawPointer?) -> AnyObject? { p.map { Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue() } }
private func pointer(_ o: AnyObject?) -> UnsafeMutableRawPointer? { o.map { Unmanaged.passUnretained($0).toOpaque() } }
private func keys(_ t: _Table) -> [AnyObject] { t.keyEnumerator().allObjects.map { $0 as AnyObject } }
public func NSAllMapTableKeys(_ t: NSMapTable<AnyObject, AnyObject>) -> [Any] { keys(t) }
public func NSAllMapTableValues(_ t: NSMapTable<AnyObject, AnyObject>) -> [Any] { t.objectEnumerator()?.allObjects ?? [] }
public func NSCountMapTable(_ t: NSMapTable<AnyObject, AnyObject>) -> Int { t.count }
public func NSCompareMapTables(_ a: NSMapTable<AnyObject, AnyObject>, _ b: NSMapTable<AnyObject, AnyObject>) -> Bool { a.count == b.count && keys(a).allSatisfy { k in a.object(forKey: k).map { x in b.object(forKey: k).map { same(x, $0) } ?? false } ?? true } }
public func NSCopyMapTableWithZone(_ t: NSMapTable<AnyObject, AnyObject>, _ z: NSZone?) -> NSMapTable<AnyObject, AnyObject> { let new = _Table(keyOptions: t.keyPointerFunctions.options, valueOptions: t.valuePointerFunctions.options); for k in keys(t) { new.setObject(t.object(forKey: k), forKey: k) }; return new }
public func NSMapGet(_ t: NSMapTable<AnyObject, AnyObject>, _ k: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { pointer(t.object(forKey: object(k))) }
public func NSMapInsert(_ t: NSMapTable<AnyObject, AnyObject>, _ k: UnsafeRawPointer?, _ v: UnsafeRawPointer?) { t.setObject(object(v), forKey: object(k)) }
public func NSMapInsertKnownAbsent(_ t: NSMapTable<AnyObject, AnyObject>, _ k: UnsafeRawPointer?, _ v: UnsafeRawPointer?) {
    if NSMapGet(t, k) != nil { _raise(.invalidArgumentException, "*** NSMapInsertKnownAbsent(): item already in table") }
    NSMapInsert(t, k, v)
}
public func NSMapInsertIfAbsent(_ t: NSMapTable<AnyObject, AnyObject>, _ k: UnsafeRawPointer?, _ v: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { if let old = NSMapGet(t, k) { return old }; NSMapInsert(t, k, v); return nil }
public func NSMapMember(_ t: NSMapTable<AnyObject, AnyObject>, _ k: UnsafeRawPointer, _ was: UnsafeMutablePointer<UnsafeMutableRawPointer?>?, _ v: UnsafeMutablePointer<UnsafeMutableRawPointer?>?) -> Bool {
    guard let found = NSMapGet(t, k), let key = object(k) else { return false }
    was?.pointee = pointer(keys(t).first { same($0, key) })
    v?.pointee = found
    return true
}
public func NSMapRemove(_ t: NSMapTable<AnyObject, AnyObject>, _ k: UnsafeRawPointer?) { t.removeObject(forKey: object(k)) }
public func NSResetMapTable(_ t: NSMapTable<AnyObject, AnyObject>) { t.removeAllObjects() }
public func NSFreeMapTable(_ t: NSMapTable<AnyObject, AnyObject>) { t.removeAllObjects() }
public func NSStringFromMapTable(_ t: NSMapTable<AnyObject, AnyObject>) -> String { t.description }
/// Goes through what a table had when it was begun.
public struct NSMapEnumerator { var rest: [(AnyObject, AnyObject?)] = []; public init() {} }
public func NSEnumerateMapTable(_ t: NSMapTable<AnyObject, AnyObject>) -> NSMapEnumerator { var e = NSMapEnumerator(); e.rest = keys(t).map { ($0, t.object(forKey: $0)) }.reversed(); return e }
public func NSNextMapEnumeratorPair(_ e: UnsafeMutablePointer<NSMapEnumerator>, _ k: UnsafeMutablePointer<UnsafeMutableRawPointer?>?, _ v: UnsafeMutablePointer<UnsafeMutableRawPointer?>?) -> Bool { guard let next = e.pointee.rest.popLast() else { return false }; k?.pointee = pointer(next.0); v?.pointee = pointer(next.1); return true }
public func NSEndMapTableEnumeration(_ e: UnsafeMutablePointer<NSMapEnumerator>) { e.pointee.rest = [] }
public struct NSMapTableKeyCallBacks {
    public var hash: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> Int)?, isEqual: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer, UnsafeRawPointer) -> ObjCBool)?
    public var retain: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> Void)?, release: ((NSMapTable<AnyObject, AnyObject>, UnsafeMutableRawPointer) -> Void)?, describe: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> String?)?
    public var notAKeyMarker: UnsafeRawPointer?
    var own: NSPointerFunctions.Options?
    public init() {}
    init(own: NSPointerFunctions.Options) { self.own = own }
    public init(hash: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> Int)?, isEqual: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer, UnsafeRawPointer) -> ObjCBool)?, retain: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> Void)?, release: ((NSMapTable<AnyObject, AnyObject>, UnsafeMutableRawPointer) -> Void)?, describe: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> String?)?, notAKeyMarker: UnsafeRawPointer?) {
        (self.hash, self.isEqual, self.retain, self.release, self.describe, self.notAKeyMarker) = (hash, isEqual, retain, release, describe, notAKeyMarker)
    }
}
public struct NSMapTableValueCallBacks {
    public var retain: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> Void)?, release: ((NSMapTable<AnyObject, AnyObject>, UnsafeMutableRawPointer) -> Void)?, describe: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> String?)?
    var own: NSPointerFunctions.Options?
    public init() {}
    init(own: NSPointerFunctions.Options) { self.own = own }
    public init(retain: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> Void)?, release: ((NSMapTable<AnyObject, AnyObject>, UnsafeMutableRawPointer) -> Void)?, describe: ((NSMapTable<AnyObject, AnyObject>, UnsafeRawPointer) -> String?)?) { (self.retain, self.release, self.describe) = (retain, release, describe) }
}
nonisolated(unsafe) public let NSObjectMapKeyCallBacks = NSMapTableKeyCallBacks(own: []), NSNonRetainedObjectMapKeyCallBacks = NSMapTableKeyCallBacks(own: [.opaqueMemory, .objectPersonality])
nonisolated(unsafe) public let NSNonOwnedPointerMapKeyCallBacks = NSMapTableKeyCallBacks(), NSNonOwnedPointerOrNullMapKeyCallBacks = NSMapTableKeyCallBacks(), NSOwnedPointerMapKeyCallBacks = NSMapTableKeyCallBacks()
nonisolated(unsafe) public let NSObjectMapValueCallBacks = NSMapTableValueCallBacks(own: []), NSNonRetainedObjectMapValueCallBacks = NSMapTableValueCallBacks(own: [.opaqueMemory, .objectPersonality])
nonisolated(unsafe) public let NSNonOwnedPointerMapValueCallBacks = NSMapTableValueCallBacks(), NSOwnedPointerMapValueCallBacks = NSMapTableValueCallBacks()
public func NSCreateMapTable(_ k: NSMapTableKeyCallBacks, _ v: NSMapTableValueCallBacks, _ capacity: Int) -> NSMapTable<AnyObject, AnyObject> { NSCreateMapTableWithZone(k, v, capacity, nil) }
public func NSCreateMapTableWithZone(_ k: NSMapTableKeyCallBacks, _ v: NSMapTableValueCallBacks, _ capacity: Int, _ z: NSZone?) -> NSMapTable<AnyObject, AnyObject> {
    guard let a = k.own, let b = v.own else { unready("a map table of bare pointers (NSCreateMapTable)") }
    return NSMapTable(keyOptions: a, valueOptions: b, capacity: capacity)
}

public func NSAllHashTableObjects(_ t: NSHashTable<AnyObject>) -> [Any] { t.allObjects }
public func NSCountHashTable(_ t: NSHashTable<AnyObject>) -> Int { t.count }
public func NSCompareHashTables(_ a: NSHashTable<AnyObject>, _ b: NSHashTable<AnyObject>) -> Bool { a.count == b.count && a.allObjects.allSatisfy(b.contains) }
public func NSCopyHashTableWithZone(_ t: NSHashTable<AnyObject>, _ z: NSZone?) -> NSHashTable<AnyObject> { let new = NSHashTable<AnyObject>(options: t.pointerFunctions.options); for o in t.allObjects { new.add(o) }; return new }
/// Of something that isn't there, nil comes back as a pointer that C may only compare.
public func NSHashGet(_ t: NSHashTable<AnyObject>, _ p: UnsafeRawPointer?) -> UnsafeMutableRawPointer { guard let found = pointer(t.member(object(p))) else { unready("NSHashGet of what isn't in the table") }; return found }
public func NSHashInsert(_ t: NSHashTable<AnyObject>, _ p: UnsafeRawPointer?) { if let o = object(p) { if let old = t.member(o) { t.remove(old) }; t.add(o) } }
public func NSHashInsertKnownAbsent(_ t: NSHashTable<AnyObject>, _ p: UnsafeRawPointer?) {
    if t.contains(object(p)) { _raise(.invalidArgumentException, "*** NSHashInsertKnownAbsent(): item already in table") }
    t.add(object(p))
}
public func NSHashInsertIfAbsent(_ t: NSHashTable<AnyObject>, _ p: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { if let old = t.member(object(p)) { return pointer(old) }; t.add(object(p)); return nil }
public func NSHashRemove(_ t: NSHashTable<AnyObject>, _ p: UnsafeRawPointer?) { t.remove(object(p)) }
public func NSResetHashTable(_ t: NSHashTable<AnyObject>) { t.removeAllObjects() }
public func NSFreeHashTable(_ t: NSHashTable<AnyObject>) { t.removeAllObjects() }
public func NSStringFromHashTable(_ t: NSHashTable<AnyObject>) -> String { t.description }
public struct NSHashEnumerator { var rest: [AnyObject] = []; public init() {} }
public func NSEnumerateHashTable(_ t: NSHashTable<AnyObject>) -> NSHashEnumerator { var e = NSHashEnumerator(); e.rest = t.allObjects.reversed(); return e }
public func NSNextHashEnumeratorItem(_ e: UnsafeMutablePointer<NSHashEnumerator>) -> UnsafeMutableRawPointer? { pointer(e.pointee.rest.popLast()) }
public func NSEndHashTableEnumeration(_ e: UnsafeMutablePointer<NSHashEnumerator>) { e.pointee.rest = [] }
public struct NSHashTableCallBacks {
    public var hash: ((NSHashTable<AnyObject>, UnsafeRawPointer) -> Int)?, isEqual: ((NSHashTable<AnyObject>, UnsafeRawPointer, UnsafeRawPointer) -> ObjCBool)?
    public var retain: ((NSHashTable<AnyObject>, UnsafeRawPointer) -> Void)?, release: ((NSHashTable<AnyObject>, UnsafeMutableRawPointer) -> Void)?, describe: ((NSHashTable<AnyObject>, UnsafeRawPointer) -> String?)?
    var own: NSPointerFunctions.Options?
    public init() {}
    init(own: NSPointerFunctions.Options) { self.own = own }
    public init(hash: ((NSHashTable<AnyObject>, UnsafeRawPointer) -> Int)?, isEqual: ((NSHashTable<AnyObject>, UnsafeRawPointer, UnsafeRawPointer) -> ObjCBool)?, retain: ((NSHashTable<AnyObject>, UnsafeRawPointer) -> Void)?, release: ((NSHashTable<AnyObject>, UnsafeMutableRawPointer) -> Void)?, describe: ((NSHashTable<AnyObject>, UnsafeRawPointer) -> String?)?) {
        (self.hash, self.isEqual, self.retain, self.release, self.describe) = (hash, isEqual, retain, release, describe)
    }
}
nonisolated(unsafe) public let NSObjectHashCallBacks = NSHashTableCallBacks(own: []), NSNonRetainedObjectHashCallBacks = NSHashTableCallBacks(own: [.opaqueMemory, .objectPersonality]), NSOwnedObjectIdentityHashCallBacks = NSHashTableCallBacks(own: .objectPointerPersonality)
nonisolated(unsafe) public let NSNonOwnedPointerHashCallBacks = NSHashTableCallBacks(), NSOwnedPointerHashCallBacks = NSHashTableCallBacks(), NSPointerToStructHashCallBacks = NSHashTableCallBacks()
public func NSCreateHashTable(_ c: NSHashTableCallBacks, _ capacity: Int) -> NSHashTable<AnyObject> { NSCreateHashTableWithZone(c, capacity, nil) }
public func NSCreateHashTableWithZone(_ c: NSHashTableCallBacks, _ capacity: Int, _ z: NSZone?) -> NSHashTable<AnyObject> {
    guard let a = c.own else { unready("a hash table of bare pointers (NSCreateHashTable)") }
    return NSHashTable(options: a, capacity: capacity)
}

public struct NSFastEnumerationState {
    public var state: UInt, itemsPtr: AutoreleasingUnsafeMutablePointer<AnyObject?>?, mutationsPtr: UnsafeMutablePointer<UInt>?, extra: (UInt, UInt, UInt, UInt, UInt)
    public init() { self.init(state: 0, itemsPtr: nil, mutationsPtr: nil, extra: (0, 0, 0, 0, 0)) }
    public init(state: UInt, itemsPtr: AutoreleasingUnsafeMutablePointer<AnyObject?>?, mutationsPtr: UnsafeMutablePointer<UInt>?, extra: (UInt, UInt, UInt, UInt, UInt)) { (self.state, self.itemsPtr, self.mutationsPtr, self.extra) = (state, itemsPtr, mutationsPtr, extra) }
}

// MARK: What grammar has in Objective-C

@_foreign public enum NSGrammaticalCase: Int, Sendable { case notSet, nominative, accusative, dative, genitive, prepositional, ablative, adessive, allative, elative, illative, essive, inessive, locative, translative, instrumental }
@_foreign public enum NSGrammaticalPerson: Int, Sendable { case notSet, first, second, third }
@_foreign public enum NSGrammaticalPronounType: Int, Sendable { case notSet, personal, reflexive, possessive }
@_foreign public enum NSGrammaticalDefiniteness: Int, Sendable { case notSet, indefinite, definite }
@_foreign public enum NSGrammaticalDetermination: Int, Sendable { case notSet, independent, dependent }

// MARK: Assertions and exceptions

public let NSAssertionHandlerKey = "NSAssertionHandler"
/// Who NSAssert tells. Swift's own assertions don't.
open class NSAssertionHandler: NSObject, @unchecked Sendable {
    private static let one = NSAssertionHandler()
    open class var current: NSAssertionHandler { Thread.current.threadDictionary[NSAssertionHandlerKey] as? NSAssertionHandler ?? one }
}
public typealias NSUncaughtExceptionHandler = (NSException) -> Void
public func NSGetUncaughtExceptionHandler() -> ((NSException) -> Void)? { Uncaught.handler }
public func NSSetUncaughtExceptionHandler(_ f: ((NSException) -> Void)?) { Uncaught.handler = f }
enum Uncaught { nonisolated(unsafe) static var handler: ((NSException) -> Void)? }
