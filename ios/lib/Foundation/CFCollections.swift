// Core Foundation's collections. Those that hold objects are Foundation's own. What holds something else, or holds in a
// way that an app says by functions of its own, holds a `_Pointed` for each, which knows that way.

// MARK: Who gives out memory

public typealias CFAllocatorAllocateCallBack = @convention(c) (CFIndex, CFOptionFlags, UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public typealias CFAllocatorReallocateCallBack = @convention(c) (UnsafeMutableRawPointer?, CFIndex, CFOptionFlags, UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public typealias CFAllocatorDeallocateCallBack = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void
public typealias CFAllocatorPreferredSizeCallBack = @convention(c) (CFIndex, CFOptionFlags, UnsafeMutableRawPointer?) -> CFIndex
public typealias CFAllocatorTypeID = UInt64
public struct CFAllocatorContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!
    public var retain: CFAllocatorRetainCallBack!, release: CFAllocatorReleaseCallBack!, copyDescription: CFAllocatorCopyDescriptionCallBack!
    public var allocate: CFAllocatorAllocateCallBack!, reallocate: CFAllocatorReallocateCallBack!, deallocate: CFAllocatorDeallocateCallBack!, preferredSize: CFAllocatorPreferredSizeCallBack!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: CFAllocatorRetainCallBack!, release: CFAllocatorReleaseCallBack!, copyDescription: CFAllocatorCopyDescriptionCallBack!, allocate: CFAllocatorAllocateCallBack!, reallocate: CFAllocatorReallocateCallBack!, deallocate: CFAllocatorDeallocateCallBack!, preferredSize: CFAllocatorPreferredSizeCallBack!) {
        (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription)
        (self.allocate, self.reallocate, self.deallocate, self.preferredSize) = (allocate, reallocate, deallocate, preferredSize)
    }
}
/// Objects themselves are made by Swift, whoever is named; the bytes that an app asks for, and those it hands over to be freed, go through these.
public final class CFAllocator: _CFKind, @unchecked Sendable {
    public var _cfType: CFTypeID { CFAllocatorGetTypeID() }
    fileprivate let context: CFAllocatorContext?, none: Bool
    fileprivate nonisolated(unsafe) static var usual: CFAllocator = kCFAllocatorSystemDefault
    @_spi(Modules) public init(_ c: CFAllocatorContext? = nil, none: Bool = false) {
        var c = c
        if let keep = c?.retain, let info = c?.info { c?.info = UnsafeMutableRawPointer(mutating: keep(info)) }
        (context, self.none) = (c, none)
    }
    var info: UnsafeMutableRawPointer? { context?.info }
    deinit { if let info = context?.info { context?.release?(info) } }
    func allocate(_ n: Int, _ hint: CFOptionFlags) -> UnsafeMutableRawPointer? {
        if none || n <= 0 { return nil }
        return context.map { $0.allocate?(n, hint, $0.info) } ?? malloc(n)
    }
    func free(_ p: UnsafeMutableRawPointer?) {
        guard let p, !none else { return }
        if let context { context.deallocate?(p, context.info) } else { Darwin.free(p) }
    }
}
public let kCFAllocatorDefault: CFAllocator? = nil
/// Who allocates is one and the same; the last frees nothing.
public let kCFAllocatorSystemDefault: CFAllocator! = CFAllocator(), kCFAllocatorMalloc: CFAllocator! = CFAllocator(), kCFAllocatorMallocZone: CFAllocator! = CFAllocator(), kCFAllocatorNull: CFAllocator! = CFAllocator(none: true)
/// For one that is made with its own functions
public let kCFAllocatorUseContext: CFAllocator! = CFAllocator()
extension Optional<CFAllocator> { var own: CFAllocator { self ?? CFAllocator.usual } }
public func CFAllocatorCreate(_ allocator: CFAllocator!, _ context: UnsafeMutablePointer<CFAllocatorContext>!) -> Unmanaged<CFAllocator>! { .passRetained(CFAllocator(context.pointee)) }
public func CFAllocatorAllocate(_ allocator: CFAllocator!, _ size: CFIndex, _ hint: CFOptionFlags) -> UnsafeMutableRawPointer! { allocator.own.allocate(size, hint) }
public func CFAllocatorAllocateBytes(_ allocator: CFAllocator!, _ size: CFIndex, _ hint: CFOptionFlags) -> UnsafeMutableRawPointer! { allocator.own.allocate(size, hint) }
public func CFAllocatorAllocateTyped(_ allocator: CFAllocator!, _ size: CFIndex, _ descriptor: CFAllocatorTypeID, _ hint: CFOptionFlags) -> UnsafeMutableRawPointer! { allocator.own.allocate(size, hint) }
public func CFAllocatorDeallocate(_ allocator: CFAllocator!, _ ptr: UnsafeMutableRawPointer!) { allocator.own.free(ptr) }
/// Nothing that was there and no size is nothing; no size frees it.
public func CFAllocatorReallocate(_ allocator: CFAllocator!, _ ptr: UnsafeMutableRawPointer!, _ newsize: CFIndex, _ hint: CFOptionFlags) -> UnsafeMutableRawPointer! {
    let a = allocator.own
    guard ptr != nil else { return a.allocate(newsize, hint) }
    if newsize <= 0 { a.free(ptr); return nil }
    if a.none { return nil }
    return a.context.map { $0.reallocate?(ptr, newsize, hint, $0.info) } ?? realloc(ptr, newsize)
}
public func CFAllocatorReallocateBytes(_ allocator: CFAllocator!, _ ptr: UnsafeMutableRawPointer!, _ newsize: CFIndex, _ hint: CFOptionFlags) -> UnsafeMutableRawPointer! { CFAllocatorReallocate(allocator, ptr, newsize, hint) }
public func CFAllocatorReallocateTyped(_ allocator: CFAllocator!, _ ptr: UnsafeMutableRawPointer!, _ newsize: CFIndex, _ descriptor: CFAllocatorTypeID, _ hint: CFOptionFlags) -> UnsafeMutableRawPointer! { CFAllocatorReallocate(allocator, ptr, newsize, hint) }
public func CFAllocatorGetPreferredSizeForSize(_ allocator: CFAllocator!, _ size: CFIndex, _ hint: CFOptionFlags) -> CFIndex {
    let a = allocator.own
    guard let c = a.context else { return a.none ? size : malloc_good_size(size) }
    return max(size, c.preferredSize?(size, hint, c.info) ?? size)
}
public func CFAllocatorGetDefault() -> Unmanaged<CFAllocator>! { .passUnretained(CFAllocator.usual) }
public func CFAllocatorSetDefault(_ allocator: CFAllocator!) { if let allocator { CFAllocator.usual = allocator } }
public func CFAllocatorGetContext(_ allocator: CFAllocator!, _ context: UnsafeMutablePointer<CFAllocatorContext>!) { context.pointee = allocator.own.context ?? CFAllocatorContext() }
public func CFGetAllocator(_ cf: CFTypeRef!) -> CFAllocator! { kCFAllocatorSystemDefault }

// MARK: What is held, and how

typealias _Retain = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> UnsafeRawPointer?
typealias _Release = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> Void
typealias _Describe = @convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?
typealias _Equal = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean
typealias _Hash = @convention(c) (UnsafeRawPointer?) -> CFHashCode

// What the sets of functions for objects say, which an app may also call
private let keep: _Retain = { _, p in p.map { UnsafeRawPointer(Unmanaged<AnyObject>.fromOpaque($0).retain().toOpaque()) } }
private let copy: _Retain = { _, p in p.map { UnsafeRawPointer(Unmanaged<AnyObject>.passRetained(CFStringCreateCopy(nil, Unmanaged<CFString>.fromOpaque($0).takeUnretainedValue())).toOpaque()) } }
private let drop: _Release = { _, p in if let p { Unmanaged<AnyObject>.fromOpaque(p).release() } }
private let describe: _Describe = { p in p.map { .passRetained(CFCopyDescription(Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue())) } }
private let equal: _Equal = { a, b in
    guard let a, let b else { return DarwinBoolean(a == b) }
    return DarwinBoolean(CFEqual(Unmanaged<AnyObject>.fromOpaque(a).takeUnretainedValue(), Unmanaged<AnyObject>.fromOpaque(b).takeUnretainedValue()))
}
private let hashed: _Hash = { p in p.map { CFHash(Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue()) } ?? 0 }

/// How a collection holds what is put into it
final class _Ways: @unchecked Sendable {
    let retain: _Retain?, release: _Release?, describe: _Describe?, equal: _Equal?, hash: _Hash?, isOfObjects: Bool
    init(_ retain: _Retain?, _ release: _Release?, _ describe: _Describe?, _ equal: _Equal?, _ hash: _Hash?) {
        (self.retain, self.release, self.describe, self.equal, self.hash) = (retain, release, describe, equal, hash)
        let r = retain.map { unsafeBitCast($0, to: Int.self) }
        isOfObjects = r == unsafeBitCast(keep, to: Int.self) || r == unsafeBitCast(copy, to: Int.self)
    }
    static let objects = _Ways(keep, drop, Foundation.describe, Foundation.equal, hashed), none = _Ways(nil, nil, nil, nil, nil)
    /// As it goes into a collection, or only to be looked for
    func held(_ p: UnsafeRawPointer?, lent: Bool = false) -> Any {
        if isOfObjects, let p { return Unmanaged<AnyObject>.fromOpaque(p).takeUnretainedValue() }
        return _Pointed(p, self, lent)
    }
}
final class _Pointed: NSObject, @unchecked Sendable {
    let at: UnsafeRawPointer?, ways: _Ways, lent: Bool
    init(_ p: UnsafeRawPointer?, _ w: _Ways, _ lent: Bool) { (at, ways, self.lent) = (lent ? p : w.retain.map { $0(kCFAllocatorSystemDefault, p) } ?? p, w, lent) }
    deinit { if !lent { ways.release?(kCFAllocatorSystemDefault, at) } }
    override func isEqual(_ o: Any?) -> Bool { (o as? _Pointed).map { at == $0.at || ways.equal?(at, $0.at).boolValue ?? false } ?? false }
    override var hash: Int { Int(bitPattern: ways.hash?(at) ?? UInt(bitPattern: at)) }
    override var description: String { ways.describe?(at)?.takeRetainedValue() as String? ?? "<\(_cfPlace(at))>" }
}
private protocol WithWays: AnyObject { var ways: _Ways { get } }
final class _CFArray: NSMutableArray, WithWays, @unchecked Sendable {
    let ways: _Ways
    init(_ all: [Any], _ w: _Ways) { ways = w; super.init(array: all) }
    required init?(coder: NSCoder) { fatalError() }
    required init(arrayLiteral all: Any...) { fatalError() }
}
final class _CFSet: NSMutableSet, WithWays, @unchecked Sendable {
    let ways: _Ways
    init(_ all: [Any], _ w: _Ways) { ways = w; super.init(array: all) }
    override var _isOurs: Bool { true }
    required init?(coder: NSCoder) { fatalError() }
    required init(arrayLiteral all: Any...) { fatalError() }
}
/// Its keys are held in the one way, what belongs to them in the other.
final class _CFDictionary: NSMutableDictionary, WithWays, @unchecked Sendable {
    let ways: _Ways, values: _Ways
    init(_ k: _Ways, _ v: _Ways) { (ways, values) = (k, v); super.init(held: [:]) }
    required init?(coder: NSCoder) { fatalError() }
    required init(dictionaryLiteral all: (Any, Any)...) { fatalError() }
}
private func ways(_ c: AnyObject) -> _Ways { (c as? any WithWays)?.ways ?? .objects }

/// Strings and numbers are kept as Swift has them. The objects that somebody got a pointer to are there as long as the collection is, and each time the same.
private final class Boxes: @unchecked Sendable {
    let lock = NSLock()
    var all: [AnyHashable: AnyObject] = [:]
    nonisolated(unsafe) static let key = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1)), making = NSLock()
    static func of(_ c: AnyObject) -> Boxes {
        making.withLock {
            if let b = objc_getAssociatedObject(c, key) as? Boxes { return b }
            let b = Boxes()
            objc_setAssociatedObject(c, key, b, .OBJC_ASSOCIATION_RETAIN)
            return b
        }
    }
}
private struct KeyItself: Hashable { let key: AnyHashable }
private func pointer(_ x: Any, in c: AnyObject, at place: @autoclosure () -> AnyHashable) -> UnsafeRawPointer? {
    if let p = x as? _Pointed { return p.at }
    if type(of: x) is AnyClass { return UnsafeRawPointer(Unmanaged.passUnretained(x as AnyObject).toOpaque()) }
    let b = Boxes.of(c), place = place()
    return b.lock.withLock {
        if let old = b.all[place], same(old, x) { return UnsafeRawPointer(Unmanaged.passUnretained(old).toOpaque()) }
        let new = x as AnyObject
        b.all[place] = new
        return UnsafeRawPointer(Unmanaged.passUnretained(new).toOpaque())
    }
}
private func read(_ p: UnsafePointer<UnsafeRawPointer?>?, _ n: Int, _ w: _Ways) -> [Any] { (0..<max(0, n)).map { w.held(p![$0]) } }
private extension CFRange { var all: Range<Int> { location..<location + length } }

// MARK: Lists

public typealias CFComparatorFunction = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> CFComparisonResult
public typealias CFArrayRetainCallBack = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFArrayReleaseCallBack = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> Void
public typealias CFArrayCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?
public typealias CFArrayEqualCallBack = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean
public typealias CFArrayApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public struct CFArrayCallBacks {
    public var version: CFIndex = 0, retain: CFArrayRetainCallBack!, release: CFArrayReleaseCallBack!, copyDescription: CFArrayCopyDescriptionCallBack!, equal: CFArrayEqualCallBack!
    public init() {}
    public init(version: CFIndex, retain: CFArrayRetainCallBack!, release: CFArrayReleaseCallBack!, copyDescription: CFArrayCopyDescriptionCallBack!, equal: CFArrayEqualCallBack!) { (self.version, self.retain, self.release, self.copyDescription, self.equal) = (version, retain, release, copyDescription, equal) }
    fileprivate var ways: _Ways { _Ways(retain, release, copyDescription, equal, nil) }
}
nonisolated(unsafe) public let kCFTypeArrayCallBacks = CFArrayCallBacks(version: 0, retain: keep, release: drop, copyDescription: describe, equal: equal)
public func CFArrayCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ numValues: CFIndex, _ callBacks: UnsafePointer<CFArrayCallBacks>!) -> CFArray! {
    let w = callBacks?.pointee.ways ?? .none, all = read(values, numValues, w)
    return w.isOfObjects ? NSArray(array: all) : _CFArray(all, w)
}
public func CFArrayCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callBacks: UnsafePointer<CFArrayCallBacks>!) -> CFMutableArray! {
    let w = callBacks?.pointee.ways ?? .none
    return w.isOfObjects ? NSMutableArray() : _CFArray([], w)
}
public func CFArrayCreateCopy(_ allocator: CFAllocator!, _ theArray: CFArray!) -> CFArray! { (theArray as? _CFArray).map { _CFArray($0.copies, $0.ways) } ?? theArray.copy() as? CFArray }
public func CFArrayCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ theArray: CFArray!) -> CFMutableArray! { (theArray as? _CFArray).map { _CFArray($0.copies, $0.ways) } ?? NSMutableArray(array: theArray) }
private extension _CFArray { var copies: [Any] { map { ways.held(($0 as! _Pointed).at) } } }
public func CFArrayGetCount(_ a: CFArray) -> CFIndex { a.count }
public func CFArrayGetValueAtIndex(_ a: CFArray, _ i: CFIndex) -> UnsafeRawPointer! { pointer(a.object(at: i), in: a, at: i) }
public func CFArrayGetValues(_ theArray: CFArray!, _ range: CFRange, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) { for (n, i) in range.all.enumerated() { values[n] = CFArrayGetValueAtIndex(theArray, i) } }
private func places(_ a: CFArray, _ r: CFRange, _ p: UnsafeRawPointer?) -> some BidirectionalCollection<Int> {
    let x = ways(a).held(p, lent: true)
    return r.all.lazy.filter { same(a.object(at: $0), x) }
}
public func CFArrayContainsValue(_ theArray: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!) -> Bool { !places(theArray, range, value).isEmpty }
public func CFArrayGetCountOfValue(_ theArray: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!) -> CFIndex { places(theArray, range, value).count }
public func CFArrayGetFirstIndexOfValue(_ theArray: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!) -> CFIndex { places(theArray, range, value).first ?? kCFNotFound }
public func CFArrayGetLastIndexOfValue(_ theArray: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!) -> CFIndex { places(theArray, range, value).last ?? kCFNotFound }
public func CFArrayApplyFunction(_ theArray: CFArray!, _ range: CFRange, _ applier: CFArrayApplierFunction!, _ context: UnsafeMutableRawPointer!) { for i in range.all { applier(CFArrayGetValueAtIndex(theArray, i), context) } }
/// Where it is, or else where it would go
public func CFArrayBSearchValues(_ theArray: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!, _ comparator: CFComparatorFunction!, _ context: UnsafeMutableRawPointer!) -> CFIndex {
    var low = range.location, high = range.location + range.length
    while low < high {
        let m = (low + high) / 2
        switch comparator(CFArrayGetValueAtIndex(theArray, m), value, context) {
        case .compareLessThan: low = m + 1
        case .compareEqualTo: return m
        case .compareGreaterThan: high = m
        }
    }
    return low
}
public func CFArrayAppendValue(_ theArray: CFMutableArray!, _ value: UnsafeRawPointer!) { theArray.add(ways(theArray).held(value)) }
public func CFArrayAppendArray(_ theArray: CFMutableArray!, _ otherArray: CFArray!, _ otherRange: CFRange) { let w = ways(theArray); for i in otherRange.all { theArray.add(w.held(CFArrayGetValueAtIndex(otherArray, i))) } }
public func CFArrayInsertValueAtIndex(_ theArray: CFMutableArray!, _ idx: CFIndex, _ value: UnsafeRawPointer!) { theArray.insert(ways(theArray).held(value), at: idx) }
/// One behind the last is added.
public func CFArraySetValueAtIndex(_ theArray: CFMutableArray!, _ idx: CFIndex, _ value: UnsafeRawPointer!) { if idx == theArray.count { CFArrayAppendValue(theArray, value) } else { theArray.replaceObject(at: idx, with: ways(theArray).held(value)) } }
public func CFArrayReplaceValues(_ theArray: CFMutableArray!, _ range: CFRange, _ newValues: UnsafeMutablePointer<UnsafeRawPointer?>!, _ newCount: CFIndex) { theArray.replaceObjects(in: NSRange(location: range.location, length: range.length), withObjectsFrom: read(newValues, newCount, ways(theArray))) }
public func CFArrayExchangeValuesAtIndices(_ theArray: CFMutableArray!, _ idx1: CFIndex, _ idx2: CFIndex) { theArray.exchangeObject(at: idx1, withObjectAt: idx2) }
public func CFArrayRemoveValueAtIndex(_ theArray: CFMutableArray!, _ idx: CFIndex) { theArray.removeObject(at: idx) }
public func CFArrayRemoveAllValues(_ theArray: CFMutableArray!) { theArray.removeAllObjects() }
public func CFArraySortValues(_ theArray: CFMutableArray!, _ range: CFRange, _ comparator: CFComparatorFunction!, _ context: UnsafeMutableRawPointer!) {
    let all = range.all.map { (theArray.object(at: $0), CFArrayGetValueAtIndex(theArray, $0)) }.sorted { comparator($0.1, $1.1, context) == .compareLessThan }
    for (i, x) in zip(range.all, all) { theArray.replaceObject(at: i, with: x.0) }
}

// MARK: Tables

public typealias CFDictionaryRetainCallBack = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFDictionaryReleaseCallBack = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> Void
public typealias CFDictionaryCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?
public typealias CFDictionaryEqualCallBack = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean
public typealias CFDictionaryHashCallBack = @convention(c) (UnsafeRawPointer?) -> CFHashCode
public typealias CFDictionaryApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public struct CFDictionaryKeyCallBacks {
    public var version: CFIndex = 0, retain: CFDictionaryRetainCallBack!, release: CFDictionaryReleaseCallBack!, copyDescription: CFDictionaryCopyDescriptionCallBack!, equal: CFDictionaryEqualCallBack!, hash: CFDictionaryHashCallBack!
    public init() {}
    public init(version: CFIndex, retain: CFDictionaryRetainCallBack!, release: CFDictionaryReleaseCallBack!, copyDescription: CFDictionaryCopyDescriptionCallBack!, equal: CFDictionaryEqualCallBack!, hash: CFDictionaryHashCallBack!) { (self.version, self.retain, self.release, self.copyDescription, self.equal, self.hash) = (version, retain, release, copyDescription, equal, hash) }
    fileprivate var ways: _Ways { _Ways(retain, release, copyDescription, equal, hash) }
}
public struct CFDictionaryValueCallBacks {
    public var version: CFIndex = 0, retain: CFDictionaryRetainCallBack!, release: CFDictionaryReleaseCallBack!, copyDescription: CFDictionaryCopyDescriptionCallBack!, equal: CFDictionaryEqualCallBack!
    public init() {}
    public init(version: CFIndex, retain: CFDictionaryRetainCallBack!, release: CFDictionaryReleaseCallBack!, copyDescription: CFDictionaryCopyDescriptionCallBack!, equal: CFDictionaryEqualCallBack!) { (self.version, self.retain, self.release, self.copyDescription, self.equal) = (version, retain, release, copyDescription, equal) }
    fileprivate var ways: _Ways { _Ways(retain, release, copyDescription, equal, nil) }
}
nonisolated(unsafe) public let kCFTypeDictionaryKeyCallBacks = CFDictionaryKeyCallBacks(version: 0, retain: keep, release: drop, copyDescription: describe, equal: equal, hash: hashed)
nonisolated(unsafe) public let kCFCopyStringDictionaryKeyCallBacks = CFDictionaryKeyCallBacks(version: 0, retain: copy, release: drop, copyDescription: describe, equal: equal, hash: hashed)
nonisolated(unsafe) public let kCFTypeDictionaryValueCallBacks = CFDictionaryValueCallBacks(version: 0, retain: keep, release: drop, copyDescription: describe, equal: equal)
private func table(_ k: _Ways, _ v: _Ways) -> NSMutableDictionary { k.isOfObjects && v.isOfObjects ? NSMutableDictionary() : _CFDictionary(k, v) }
private func values(_ d: CFDictionary) -> _Ways { (d as? _CFDictionary)?.values ?? .objects }
private func found(_ d: CFDictionary, _ key: UnsafeRawPointer?) -> (key: Any, value: Any?) { let k = ways(d).held(key, lent: true); return (k, d.object(forKey: k)) }
public func CFDictionaryCreate(_ allocator: CFAllocator!, _ keys: UnsafeMutablePointer<UnsafeRawPointer?>!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ numValues: CFIndex, _ keyCallBacks: UnsafePointer<CFDictionaryKeyCallBacks>!, _ valueCallBacks: UnsafePointer<CFDictionaryValueCallBacks>!) -> CFDictionary! {
    let d = table(keyCallBacks?.pointee.ways ?? .none, valueCallBacks?.pointee.ways ?? .none)
    for i in 0..<max(0, numValues) { CFDictionaryAddValue(d, keys[i], values[i]) }
    return d is _CFDictionary ? d : d.copy() as? CFDictionary
}
public func CFDictionaryCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ keyCallBacks: UnsafePointer<CFDictionaryKeyCallBacks>!, _ valueCallBacks: UnsafePointer<CFDictionaryValueCallBacks>!) -> CFMutableDictionary! { table(keyCallBacks?.pointee.ways ?? .none, valueCallBacks?.pointee.ways ?? .none) }
private func copied(_ d: _CFDictionary) -> _CFDictionary {
    let new = _CFDictionary(d.ways, d.values)
    for (k, v) in d { CFDictionaryAddValue(new, pointer(k, in: d, at: KeyItself(key: plainKey(k))), pointer(v, in: d, at: plainKey(k))) }
    return new
}
public func CFDictionaryCreateCopy(_ allocator: CFAllocator!, _ theDict: CFDictionary!) -> CFDictionary! { (theDict as? _CFDictionary).map(copied) ?? theDict.copy() as? CFDictionary }
public func CFDictionaryCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ theDict: CFDictionary!) -> CFMutableDictionary! { (theDict as? _CFDictionary).map(copied) ?? theDict.mutableCopy() as? CFMutableDictionary }
public func CFDictionaryGetCount(_ d: CFDictionary) -> CFIndex { d.count }
public func CFDictionaryGetValue(_ d: CFDictionary, _ key: UnsafeRawPointer!) -> UnsafeRawPointer! { let (k, x) = found(d, key); return x.flatMap { pointer($0, in: d, at: plainKey(k)) } }
public func CFDictionaryGetValueIfPresent(_ theDict: CFDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool {
    let (k, x) = found(theDict, key)
    guard let x else { return false }
    value?.pointee = pointer(x, in: theDict, at: plainKey(k))
    return true
}
public func CFDictionaryContainsKey(_ theDict: CFDictionary!, _ key: UnsafeRawPointer!) -> Bool { found(theDict, key).value != nil }
public func CFDictionaryGetCountOfKey(_ theDict: CFDictionary!, _ key: UnsafeRawPointer!) -> CFIndex { found(theDict, key).value == nil ? 0 : 1 }
public func CFDictionaryGetCountOfValue(_ theDict: CFDictionary!, _ value: UnsafeRawPointer!) -> CFIndex { theDict.allKeys(for: values(theDict).held(value, lent: true)).count }
public func CFDictionaryContainsValue(_ theDict: CFDictionary!, _ value: UnsafeRawPointer!) -> Bool { CFDictionaryGetCountOfValue(theDict, value) > 0 }
public func CFDictionaryGetKeysAndValues(_ theDict: CFDictionary!, _ keys: UnsafeMutablePointer<UnsafeRawPointer?>!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) {
    for (i, one) in theDict.enumerated() {
        keys?[i] = pointer(one.key, in: theDict, at: KeyItself(key: plainKey(one.key)))
        values?[i] = pointer(one.value, in: theDict, at: plainKey(one.key))
    }
}
public func CFDictionaryApplyFunction(_ theDict: CFDictionary!, _ applier: CFDictionaryApplierFunction!, _ context: UnsafeMutableRawPointer!) { for (k, v) in theDict { applier(pointer(k, in: theDict, at: KeyItself(key: plainKey(k))), pointer(v, in: theDict, at: plainKey(k)), context) } }
/// Only where there is none of that key
public func CFDictionaryAddValue(_ theDict: CFMutableDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeRawPointer!) { if !CFDictionaryContainsKey(theDict, key) { theDict[ways(theDict).held(key)] = values(theDict).held(value) } }
/// The key that is there stays.
public func CFDictionarySetValue(_ theDict: CFMutableDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeRawPointer!) { let (k, x) = found(theDict, key); theDict[x == nil ? ways(theDict).held(key) : k] = values(theDict).held(value) }
public func CFDictionaryReplaceValue(_ theDict: CFMutableDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeRawPointer!) { if CFDictionaryContainsKey(theDict, key) { CFDictionarySetValue(theDict, key, value) } }
public func CFDictionaryRemoveValue(_ theDict: CFMutableDictionary!, _ key: UnsafeRawPointer!) { theDict.removeObject(forKey: ways(theDict).held(key, lent: true)) }
public func CFDictionaryRemoveAllValues(_ theDict: CFMutableDictionary!) { theDict.removeAllObjects() }

// MARK: Sets

public typealias CFSetRetainCallBack = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFSetReleaseCallBack = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> Void
public typealias CFSetCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?
public typealias CFSetEqualCallBack = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean
public typealias CFSetHashCallBack = @convention(c) (UnsafeRawPointer?) -> CFHashCode
public typealias CFSetApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public struct CFSetCallBacks {
    public var version: CFIndex = 0, retain: CFSetRetainCallBack!, release: CFSetReleaseCallBack!, copyDescription: CFSetCopyDescriptionCallBack!, equal: CFSetEqualCallBack!, hash: CFSetHashCallBack!
    public init() {}
    public init(version: CFIndex, retain: CFSetRetainCallBack!, release: CFSetReleaseCallBack!, copyDescription: CFSetCopyDescriptionCallBack!, equal: CFSetEqualCallBack!, hash: CFSetHashCallBack!) { (self.version, self.retain, self.release, self.copyDescription, self.equal, self.hash) = (version, retain, release, copyDescription, equal, hash) }
    fileprivate var ways: _Ways { _Ways(retain, release, copyDescription, equal, hash) }
}
nonisolated(unsafe) public let kCFTypeSetCallBacks = CFSetCallBacks(version: 0, retain: keep, release: drop, copyDescription: describe, equal: equal, hash: hashed)
nonisolated(unsafe) public let kCFCopyStringSetCallBacks = CFSetCallBacks(version: 0, retain: copy, release: drop, copyDescription: describe, equal: equal, hash: hashed)
private func found(_ s: CFSet, _ p: UnsafeRawPointer?) -> Any? { s.member(ways(s).held(p, lent: true)) }
private func pointer(_ x: Any, of s: CFSet) -> UnsafeRawPointer? { pointer(x, in: s, at: KeyItself(key: plainKey(x))) }
public func CFSetCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ numValues: CFIndex, _ callBacks: UnsafePointer<CFSetCallBacks>!) -> CFSet! {
    let w = callBacks?.pointee.ways ?? .none, all = read(values, numValues, w)
    return w.isOfObjects ? NSSet(array: all) : _CFSet(all, w)
}
public func CFSetCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callBacks: UnsafePointer<CFSetCallBacks>!) -> CFMutableSet! {
    let w = callBacks?.pointee.ways ?? .none
    return w.isOfObjects ? NSMutableSet() : _CFSet([], w)
}
private func copied(_ s: _CFSet) -> _CFSet { _CFSet(s.map { s.ways.held(($0 as! _Pointed).at) }, s.ways) }
public func CFSetCreateCopy(_ allocator: CFAllocator!, _ theSet: CFSet!) -> CFSet! { (theSet as? _CFSet).map(copied) ?? theSet.copy() as? CFSet }
public func CFSetCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ theSet: CFSet!) -> CFMutableSet! { (theSet as? _CFSet).map(copied) ?? theSet.mutableCopy() as? CFMutableSet }
public func CFSetGetCount(_ theSet: CFSet!) -> CFIndex { theSet.count }
public func CFSetContainsValue(_ theSet: CFSet!, _ value: UnsafeRawPointer!) -> Bool { found(theSet, value) != nil }
public func CFSetGetCountOfValue(_ theSet: CFSet!, _ value: UnsafeRawPointer!) -> CFIndex { found(theSet, value) == nil ? 0 : 1 }
public func CFSetGetValue(_ theSet: CFSet!, _ value: UnsafeRawPointer!) -> UnsafeRawPointer! { found(theSet, value).flatMap { pointer($0, of: theSet) } }
public func CFSetGetValueIfPresent(_ theSet: CFSet!, _ candidate: UnsafeRawPointer!, _ value: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool {
    guard let x = found(theSet, candidate) else { return false }
    value?.pointee = pointer(x, of: theSet)
    return true
}
public func CFSetGetValues(_ theSet: CFSet!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) { for (i, x) in theSet.enumerated() { values[i] = pointer(x, of: theSet) } }
public func CFSetApplyFunction(_ theSet: CFSet!, _ applier: CFSetApplierFunction!, _ context: UnsafeMutableRawPointer!) { for x in theSet { applier(pointer(x, of: theSet), context) } }
/// One that is there stays.
public func CFSetAddValue(_ theSet: CFMutableSet!, _ value: UnsafeRawPointer!) { if found(theSet, value) == nil { theSet.add(ways(theSet).held(value)) } }
public func CFSetReplaceValue(_ theSet: CFMutableSet!, _ value: UnsafeRawPointer!) { if found(theSet, value) != nil { CFSetSetValue(theSet, value) } }
public func CFSetSetValue(_ theSet: CFMutableSet!, _ value: UnsafeRawPointer!) { let x = ways(theSet).held(value); theSet.remove(x); theSet.add(x) }
public func CFSetRemoveValue(_ theSet: CFMutableSet!, _ value: UnsafeRawPointer!) { theSet.remove(ways(theSet).held(value, lent: true)) }
public func CFSetRemoveAllValues(_ theSet: CFMutableSet!) { theSet.removeAllObjects() }

// MARK: Sets that count

public typealias CFBagRetainCallBack = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFBagReleaseCallBack = @convention(c) (CFAllocator?, UnsafeRawPointer?) -> Void
public typealias CFBagCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?
public typealias CFBagEqualCallBack = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> DarwinBoolean
public typealias CFBagHashCallBack = @convention(c) (UnsafeRawPointer?) -> CFHashCode
public typealias CFBagApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public struct CFBagCallBacks {
    public var version: CFIndex = 0, retain: CFBagRetainCallBack!, release: CFBagReleaseCallBack!, copyDescription: CFBagCopyDescriptionCallBack!, equal: CFBagEqualCallBack!, hash: CFBagHashCallBack!
    public init() {}
    public init(version: CFIndex, retain: CFBagRetainCallBack!, release: CFBagReleaseCallBack!, copyDescription: CFBagCopyDescriptionCallBack!, equal: CFBagEqualCallBack!, hash: CFBagHashCallBack!) { (self.version, self.retain, self.release, self.copyDescription, self.equal, self.hash) = (version, retain, release, copyDescription, equal, hash) }
    fileprivate var ways: _Ways { _Ways(retain, release, copyDescription, equal, hash) }
}
nonisolated(unsafe) public let kCFTypeBagCallBacks = CFBagCallBacks(version: 0, retain: keep, release: drop, copyDescription: describe, equal: equal, hash: hashed)
nonisolated(unsafe) public let kCFCopyStringBagCallBacks = CFBagCallBacks(version: 0, retain: copy, release: drop, copyDescription: describe, equal: equal, hash: hashed)
/// Nothing but Core Foundation's functions looks into it, so that it holds all in its own way: also objects by their place.
public class CFBag: Hashable, _CFKind, @unchecked Sendable {
    fileprivate let ways: _Ways
    fileprivate var all: [_Pointed: Int] = [:]
    fileprivate init(_ w: _Ways, _ all: [_Pointed: Int] = [:]) { ways = w; for (x, n) in all { self.all[_Pointed(x.at, w, false)] = n } }
    fileprivate func add(_ p: UnsafeRawPointer?) { if let i = all.index(forKey: lent(p)) { all.values[i] += 1 } else { all[_Pointed(p, ways, false)] = 1 } }
    fileprivate func lent(_ p: UnsafeRawPointer?) -> _Pointed { _Pointed(p, ways, true) }
    fileprivate var each: [UnsafeRawPointer?] { all.flatMap { Array(repeating: $0.key.at, count: $0.value) } }
    public static func == (a: CFBag, b: CFBag) -> Bool { a.all == b.all }
    public func hash(into h: inout Hasher) { h.combine(all.values.reduce(0, +)) }
    public var _cfType: CFTypeID { CFBagGetTypeID() }
    fileprivate convenience init(copy b: CFBag) { self.init(b.ways, b.all) }
}
public final class CFMutableBag: CFBag, @unchecked Sendable {}
public func CFBagCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ numValues: CFIndex, _ callBacks: UnsafePointer<CFBagCallBacks>!) -> CFBag! { let b = CFBag(callBacks?.pointee.ways ?? .none); for i in 0..<max(0, numValues) { b.add(values[i]) }; return b }
public func CFBagCreateCopy(_ allocator: CFAllocator!, _ theBag: CFBag!) -> CFBag! { CFBag(copy: theBag) }
public func CFBagCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callBacks: UnsafePointer<CFBagCallBacks>!) -> CFMutableBag! { CFMutableBag(callBacks?.pointee.ways ?? .none) }
public func CFBagCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ theBag: CFBag!) -> CFMutableBag! { CFMutableBag(copy: theBag) }
public func CFBagGetCount(_ theBag: CFBag!) -> CFIndex { theBag.all.values.reduce(0, +) }
public func CFBagGetCountOfValue(_ theBag: CFBag!, _ value: UnsafeRawPointer!) -> CFIndex { theBag.all[theBag.lent(value)] ?? 0 }
public func CFBagContainsValue(_ theBag: CFBag!, _ value: UnsafeRawPointer!) -> Bool { CFBagGetCountOfValue(theBag, value) > 0 }
public func CFBagGetValue(_ theBag: CFBag!, _ value: UnsafeRawPointer!) -> UnsafeRawPointer! { theBag.all.index(forKey: theBag.lent(value)).flatMap { theBag.all[$0].key.at } }
public func CFBagGetValueIfPresent(_ theBag: CFBag!, _ candidate: UnsafeRawPointer!, _ value: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool {
    guard let i = theBag.all.index(forKey: theBag.lent(candidate)) else { return false }
    value?.pointee = theBag.all[i].key.at
    return true
}
public func CFBagGetValues(_ theBag: CFBag!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) { for (i, p) in theBag.each.enumerated() { values[i] = p } }
public func CFBagApplyFunction(_ theBag: CFBag!, _ applier: CFBagApplierFunction!, _ context: UnsafeMutableRawPointer!) { for p in theBag.each { applier(p, context) } }
public func CFBagAddValue(_ theBag: CFMutableBag!, _ value: UnsafeRawPointer!) { theBag.add(value) }
public func CFBagReplaceValue(_ theBag: CFMutableBag!, _ value: UnsafeRawPointer!) { if let n = theBag.all.removeValue(forKey: theBag.lent(value)) { theBag.all[_Pointed(value, theBag.ways, false)] = n } }
public func CFBagSetValue(_ theBag: CFMutableBag!, _ value: UnsafeRawPointer!) { if CFBagContainsValue(theBag, value) { CFBagReplaceValue(theBag, value) } else { theBag.add(value) } }
public func CFBagRemoveValue(_ theBag: CFMutableBag!, _ value: UnsafeRawPointer!) { let x = theBag.lent(value); if let n = theBag.all[x] { theBag.all[x] = n > 1 ? n - 1 : nil } }
public func CFBagRemoveAllValues(_ theBag: CFMutableBag!) { theBag.all = [:] }

// MARK: The least of all first

public struct CFBinaryHeapCompareContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!
    public var retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)!, release: (@convention(c) (UnsafeRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?)!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)!, release: (@convention(c) (UnsafeRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?)!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public struct CFBinaryHeapCallBacks {
    public var version: CFIndex = 0, retain: (@convention(c) (CFAllocator?, UnsafeRawPointer?) -> UnsafeRawPointer?)!, release: (@convention(c) (CFAllocator?, UnsafeRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?)!, compare: (@convention(c) (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> CFComparisonResult)!
    public init() {}
    public init(version: CFIndex, retain: (@convention(c) (CFAllocator?, UnsafeRawPointer?) -> UnsafeRawPointer?)!, release: (@convention(c) (CFAllocator?, UnsafeRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?)!, compare: (@convention(c) (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> CFComparisonResult)!) { (self.version, self.retain, self.release, self.copyDescription, self.compare) = (version, retain, release, copyDescription, compare) }
}
nonisolated(unsafe) public let kCFStringBinaryHeapCallBacks = CFBinaryHeapCallBacks(version: 0, retain: keep, release: drop, copyDescription: describe, compare: { a, b, _ in CFStringCompare(Unmanaged<CFString>.fromOpaque(a!).takeUnretainedValue(), Unmanaged<CFString>.fromOpaque(b!).takeUnretainedValue(), []) })
public typealias CFBinaryHeapApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public final class CFBinaryHeap: _CFKind, @unchecked Sendable {
    fileprivate let calls: CFBinaryHeapCallBacks
    fileprivate var context: CFBinaryHeapCompareContext
    /// From the largest to the smallest, which leaves first
    fileprivate var all: [_Pointed] = []
    fileprivate let ways: _Ways
    fileprivate init(_ k: CFBinaryHeapCallBacks, _ c: CFBinaryHeapCompareContext) {
        (calls, context, ways) = (k, c, _Ways(k.retain, k.release, k.copyDescription, nil, nil))
        if let keep = c.retain, let info = c.info { context.info = UnsafeMutableRawPointer(mutating: keep(info)) }
    }
    deinit { if let info = context.info { context.release?(info) } }
    fileprivate func order(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?) -> CFComparisonResult { calls.compare?(a, b, context.info) ?? (UInt(bitPattern: a) < UInt(bitPattern: b) ? .compareLessThan : a == b ? .compareEqualTo : .compareGreaterThan) }
    /// How many of them are larger
    fileprivate func place(_ p: UnsafeRawPointer?) -> Int {
        var low = 0, high = all.count
        while low < high { let m = (low + high) / 2; if order(all[m].at, p) == .compareGreaterThan { low = m + 1 } else { high = m } }
        return low
    }
    public var _cfType: CFTypeID { CFBinaryHeapGetTypeID() }
}
public func CFBinaryHeapCreate(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callBacks: UnsafePointer<CFBinaryHeapCallBacks>!, _ compareContext: UnsafePointer<CFBinaryHeapCompareContext>!) -> CFBinaryHeap! { CFBinaryHeap(callBacks?.pointee ?? CFBinaryHeapCallBacks(), compareContext?.pointee ?? CFBinaryHeapCompareContext()) }
public func CFBinaryHeapCreateCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ heap: CFBinaryHeap!) -> CFBinaryHeap! { let h = CFBinaryHeap(heap.calls, heap.context); h.all = heap.all.map { _Pointed($0.at, h.ways, false) }; return h }
public func CFBinaryHeapGetCount(_ heap: CFBinaryHeap!) -> CFIndex { heap.all.count }
public func CFBinaryHeapGetCountOfValue(_ heap: CFBinaryHeap!, _ value: UnsafeRawPointer!) -> CFIndex { heap.all[heap.place(value)...].prefix { heap.order($0.at, value) == .compareEqualTo }.count }
public func CFBinaryHeapContainsValue(_ heap: CFBinaryHeap!, _ value: UnsafeRawPointer!) -> Bool { CFBinaryHeapGetCountOfValue(heap, value) > 0 }
public func CFBinaryHeapGetMinimum(_ heap: CFBinaryHeap!) -> UnsafeRawPointer! { heap.all.last?.at }
public func CFBinaryHeapGetMinimumIfPresent(_ heap: CFBinaryHeap!, _ value: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool { if let x = heap.all.last { value?.pointee = x.at; return true }; return false }
public func CFBinaryHeapGetValues(_ heap: CFBinaryHeap!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) { for (i, x) in heap.all.reversed().enumerated() { values[i] = x.at } }
public func CFBinaryHeapApplyFunction(_ heap: CFBinaryHeap!, _ applier: CFBinaryHeapApplierFunction!, _ context: UnsafeMutableRawPointer!) { for x in heap.all.reversed() { applier(x.at, context) } }
public func CFBinaryHeapAddValue(_ heap: CFBinaryHeap!, _ value: UnsafeRawPointer!) { heap.all.insert(_Pointed(value, heap.ways, false), at: heap.place(value)) }
public func CFBinaryHeapRemoveMinimumValue(_ heap: CFBinaryHeap!) { _ = heap.all.popLast() }
public func CFBinaryHeapRemoveAllValues(_ heap: CFBinaryHeap!) { heap.all = [] }

// MARK: Trees

public typealias CFTreeRetainCallBack = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFTreeReleaseCallBack = @convention(c) (UnsafeRawPointer?) -> Void
public typealias CFTreeCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?
public typealias CFTreeApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public struct CFTreeContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!, retain: CFTreeRetainCallBack!, release: CFTreeReleaseCallBack!, copyDescription: CFTreeCopyDescriptionCallBack!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: CFTreeRetainCallBack!, release: CFTreeReleaseCallBack!, copyDescription: CFTreeCopyDescriptionCallBack!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public final class CFTree: _CFKind, @unchecked Sendable {
    fileprivate var context = CFTreeContext(), children: [CFTree] = []
    fileprivate weak var parent: CFTree?
    fileprivate init(_ c: CFTreeContext) { set(c) }
    fileprivate func set(_ c: CFTreeContext) {
        let old = context
        context = c
        if let keep = c.retain, let info = c.info { context.info = UnsafeMutableRawPointer(mutating: keep(info)) }
        if let info = old.info { old.release?(info) }
    }
    fileprivate func take(_ t: CFTree, at i: Int) { t.parent = self; children.insert(t, at: i) }
    fileprivate func leave() { let p = parent; parent = nil; p?.children.removeAll { $0 === self } }
    deinit { if let info = context.info { context.release?(info) } }
    public var _cfType: CFTypeID { CFTreeGetTypeID() }
}
public func CFTreeCreate(_ allocator: CFAllocator!, _ context: UnsafePointer<CFTreeContext>!) -> CFTree! { CFTree(context.pointee) }
public func CFTreeAppendChild(_ tree: CFTree!, _ newChild: CFTree!) { tree.take(newChild, at: tree.children.count) }
public func CFTreePrependChild(_ tree: CFTree!, _ newChild: CFTree!) { tree.take(newChild, at: 0) }
/// Behind it
public func CFTreeInsertSibling(_ tree: CFTree!, _ newSibling: CFTree!) { if let p = tree.parent { p.take(newSibling, at: p.children.firstIndex { $0 === tree }! + 1) } }
public func CFTreeRemove(_ tree: CFTree!) { tree.leave() }
public func CFTreeRemoveAllChildren(_ tree: CFTree!) { let gone = tree.children; tree.children = []; for c in gone { c.parent = nil } }
public func CFTreeSetContext(_ tree: CFTree!, _ context: UnsafePointer<CFTreeContext>!) { tree.set(context.pointee) }
public func CFTreeGetContext(_ tree: CFTree!, _ context: UnsafeMutablePointer<CFTreeContext>!) { context.pointee = tree.context }
public func CFTreeSortChildren(_ tree: CFTree!, _ comparator: CFComparatorFunction!, _ context: UnsafeMutableRawPointer!) { func p(_ t: CFTree) -> UnsafeRawPointer { UnsafeRawPointer(Unmanaged.passUnretained(t).toOpaque()) }; tree.children.sort { comparator(p($0), p($1), context) == .compareLessThan } }
public func CFTreeFindRoot(_ tree: CFTree!) -> CFTree! { var t: CFTree = tree; while let p = t.parent { t = p }; return t }
public func CFTreeGetParent(_ tree: CFTree!) -> CFTree! { tree.parent }
public func CFTreeGetFirstChild(_ tree: CFTree!) -> CFTree! { tree.children.first }
public func CFTreeGetNextSibling(_ tree: CFTree!) -> CFTree! { tree.parent.flatMap { p in p.children.drop { $0 !== tree }.dropFirst().first } }
public func CFTreeGetChildCount(_ tree: CFTree!) -> CFIndex { tree.children.count }
public func CFTreeGetChildAtIndex(_ tree: CFTree!, _ idx: CFIndex) -> CFTree! { tree.children.indices.contains(idx) ? tree.children[idx] : nil }
public func CFTreeGetChildren(_ tree: CFTree!, _ children: UnsafeMutablePointer<Unmanaged<CFTree>?>!) { for (i, c) in tree.children.enumerated() { children[i] = .passUnretained(c) } }
public func CFTreeApplyFunctionToChildren(_ tree: CFTree!, _ applier: CFTreeApplierFunction!, _ context: UnsafeMutableRawPointer!) { for c in tree.children { applier(Unmanaged.passUnretained(c).toOpaque(), context) } }

// MARK: Bits in a row, of which the first is the highest of the first byte

public typealias CFBit = UInt32
public class CFBitVector: Hashable, _CFKind, @unchecked Sendable {
    fileprivate var bits: [Bool]
    fileprivate init(_ b: [Bool]) { bits = b }
    fileprivate func places(_ r: CFRange, _ v: CFBit) -> some BidirectionalCollection<Int> { let bits = bits; return r.all.lazy.filter { bits[$0] == (v != 0) } }
    public static func == (a: CFBitVector, b: CFBitVector) -> Bool { a.bits == b.bits }
    public func hash(into h: inout Hasher) { h.combine(bits) }
    public var _cfType: CFTypeID { CFBitVectorGetTypeID() }
}
public final class CFMutableBitVector: CFBitVector, @unchecked Sendable {}
public func CFBitVectorCreate(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ numBits: CFIndex) -> CFBitVector! { CFBitVector((0..<numBits).map { bytes[$0 / 8] >> (7 - $0 % 8) & 1 != 0 }) }
public func CFBitVectorCreateCopy(_ allocator: CFAllocator!, _ bv: CFBitVector!) -> CFBitVector! { CFBitVector(bv.bits) }
public func CFBitVectorCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex) -> CFMutableBitVector! { CFMutableBitVector([]) }
public func CFBitVectorCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ bv: CFBitVector!) -> CFMutableBitVector! { CFMutableBitVector(bv.bits) }
public func CFBitVectorGetCount(_ bv: CFBitVector!) -> CFIndex { bv.bits.count }
public func CFBitVectorGetCountOfBit(_ bv: CFBitVector!, _ range: CFRange, _ value: CFBit) -> CFIndex { bv.places(range, value).count }
public func CFBitVectorContainsBit(_ bv: CFBitVector!, _ range: CFRange, _ value: CFBit) -> Bool { !bv.places(range, value).isEmpty }
public func CFBitVectorGetBitAtIndex(_ bv: CFBitVector!, _ idx: CFIndex) -> CFBit { bv.bits[idx] ? 1 : 0 }
public func CFBitVectorGetBits(_ bv: CFBitVector!, _ range: CFRange, _ bytes: UnsafeMutablePointer<UInt8>!) {
    for i in 0..<(range.length + 7) / 8 { bytes[i] = 0 }
    for (n, i) in range.all.enumerated() where bv.bits[i] { bytes[n / 8] |= 0x80 >> UInt8(n % 8) }
}
public func CFBitVectorGetFirstIndexOfBit(_ bv: CFBitVector!, _ range: CFRange, _ value: CFBit) -> CFIndex { bv.places(range, value).first ?? kCFNotFound }
public func CFBitVectorGetLastIndexOfBit(_ bv: CFBitVector!, _ range: CFRange, _ value: CFBit) -> CFIndex { bv.places(range, value).last ?? kCFNotFound }
public func CFBitVectorSetCount(_ bv: CFMutableBitVector!, _ count: CFIndex) { bv.bits = Array(bv.bits.prefix(count)) + Array(repeating: false, count: max(0, count - bv.bits.count)) }
public func CFBitVectorFlipBitAtIndex(_ bv: CFMutableBitVector!, _ idx: CFIndex) { bv.bits[idx].toggle() }
public func CFBitVectorFlipBits(_ bv: CFMutableBitVector!, _ range: CFRange) { for i in range.all { bv.bits[i].toggle() } }
public func CFBitVectorSetBitAtIndex(_ bv: CFMutableBitVector!, _ idx: CFIndex, _ value: CFBit) { bv.bits[idx] = value != 0 }
public func CFBitVectorSetBits(_ bv: CFMutableBitVector!, _ range: CFRange, _ value: CFBit) { for i in range.all { bv.bits[i] = value != 0 } }
public func CFBitVectorSetAllBits(_ bv: CFMutableBitVector!, _ value: CFBit) { for i in bv.bits.indices { bv.bits[i] = value != 0 } }

// MARK: What a collection says of itself, where Foundation doesn't say it

/// Of lists only those whose things are no objects
func _cfHeld(_ x: AnyObject) -> String? {
    func hashed(_ kind: String, _ all: [String]) -> String { "{type = immutable \(kind), count = \(all.count),\nentries =>\n" + all.enumerated().map { "\t\($0) : \($1)\n" }.joined() + "}\n" }
    func listed(_ all: [String]) -> String { "(\n" + all.enumerated().map { "\t\($0) : \($1)\n" }.joined() + ")" }
    switch x {
    case let a as _CFArray where !a.ways.isOfObjects: return "{type = immutable, count = \(a.count), values = \(listed(a.map { "\($0)" }))}"
    case let s as _CFSet where !s.ways.isOfObjects: return hashed("set", s.map { "\($0)" })
    case let d as _CFDictionary where !d.ways.isOfObjects: return hashed("dict", d.map { "\($0.key) = \($0.value)" })
    case let b as CFBag: return hashed("multiset", b.all.map { "\($0.key) (\($0.value))" })
    case let h as CFBinaryHeap: return "{count = \(h.all.count), capacity = \(max(4, h.all.count)), objects = \(listed(h.all.reversed().map(\.description)))}"
    case let t as CFTree: return "{children = \(t.children.count), context = <CFTree context \(_cfPlace(t.context.info))>}"
    case let b as CFBitVector: return "{count = \(b.bits.count), capacity = \((b.bits.count + 63) / 64 * 64), objects = \(listed([b.bits.map { $0 ? "1" : "0" }.joined()]))}"
    default: return nil
    }
}
