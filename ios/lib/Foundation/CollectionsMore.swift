// What collections of Objective-C have besides what an app usually asks of them.

extension NSIndexSet {
    private func places(_ r: NSRange?, _ o: NSEnumerationOptions) -> [Int] { let all = r.map { Array(held.intersection(IndexSet(integersIn: $0.location..<$0.upperBound))) } ?? Array(held); return o.contains(.reverse) ? all.reversed() : all }
    private func first(_ all: [Int], _ f: (Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> Int {
        var stop = ObjCBool(false)
        for i in all { if f(i, &stop) { return i }; if stop.boolValue { break } }
        return NSNotFound
    }
    private func every(_ all: [Int], _ f: (Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet {
        var stop = ObjCBool(false), out = IndexSet()
        for i in all { if f(i, &stop) { out.insert(i) }; if stop.boolValue { break } }
        return out
    }
    public func intersects(in r: NSRange) -> Bool { held.intersects(integersIn: r.location..<r.upperBound) }
    public func countOfIndexes(in r: NSRange) -> Int { held.count(in: r.location..<r.upperBound) }
    public func index(passingTest f: (Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> Int { first(places(nil, []), f) }
    public func index(options o: NSEnumerationOptions = [], passingTest f: (Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> Int { first(places(nil, o), f) }
    public func index(in r: NSRange, options o: NSEnumerationOptions = [], passingTest f: (Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> Int { first(places(r, o), f) }
    public func indexes(passingTest f: (Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet { every(places(nil, []), f) }
    public func indexes(options o: NSEnumerationOptions = [], passingTest f: (Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet { every(places(nil, o), f) }
    public func indexes(in r: NSRange, options o: NSEnumerationOptions = [], passingTest f: (Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet { every(places(r, o), f) }
    public func indexLessThanOrEqual(to i: Int) -> Int { held.integerLessThanOrEqualTo(i) ?? NSNotFound }
    public func indexGreaterThanOrEqual(to i: Int) -> Int { held.integerGreaterThanOrEqualTo(i) ?? NSNotFound }
    /// The range is then what of it is still to be asked for.
    public func getIndexes(_ into: UnsafeMutablePointer<Int>, maxCount: Int, inIndexRange range: NSRangePointer?) -> Int {
        let all = places(range?.pointee, []).prefix(maxCount)
        for (n, i) in all.enumerated() { into[n] = i }
        if let range, let last = all.last { range.pointee = NSRange(location: last + 1, length: range.pointee.upperBound - last - 1) }
        return all.count
    }
}
extension NSIndexPath {
    public func adding(_ i: Int) -> IndexPath { held.appending(i) }
    public func removingLastIndex() -> IndexPath { held.dropLast() }
    public func getIndexes(_ into: UnsafeMutablePointer<Int>, range r: NSRange) { for n in 0..<r.length { into[n] = held[r.location + n] } }
}

extension NSOrderedSet {
    private func places(_ among: [Int], _ o: NSEnumerationOptions, _ f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet {
        var stop = ObjCBool(false), out = IndexSet()
        for i in o.contains(.reverse) ? among.reversed() : among { if f(list[i], i, &stop) { out.insert(i) }; if stop.boolValue { break } }
        return out
    }
    public func indexes(ofObjectsPassingTest f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet { places(Array(list.indices), [], f) }
    public func indexes(options o: NSEnumerationOptions = [], ofObjectsPassingTest f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet { places(Array(list.indices), o, f) }
    public func indexes(ofObjectsAt s: IndexSet, options o: NSEnumerationOptions = [], passingTest f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Bool) -> IndexSet { places(Array(s), o, f) }
    public func intersectsSet(_ s: Set<AnyHashable>) -> Bool { s.contains { contains($0.base) } }
    public func isSubset(of s: Set<AnyHashable>) -> Bool { let o = NSOrderedSet(set: s); return isSubset(of: o) }
}
extension NSMutableOrderedSet {
    public func setObject(_ x: Any, at i: Int) { if i == count { add(x) } else { replaceObject(at: i, with: x) } }
    public func sortRange(_ r: NSRange, options: NSSortOptions = [], usingComparator f: (Any, Any) -> ComparisonResult) {
        // Swift's sorting keeps the order of what is equal, as one that is asked to be stable does.
        let sorted = list[r.location..<r.upperBound].sorted { f($0, $1) == .orderedAscending }
        var all = list
        all.replaceSubrange(r.location..<r.upperBound, with: sorted)
        removeAllObjects()
        addObjects(from: all)
    }
    public func unionSet(_ s: Set<AnyHashable>) { addObjects(from: s.map { $0.base }) }
    public func minusSet(_ s: Set<AnyHashable>) { removeObjects(in: s.map { $0.base }) }
    public func intersectSet(_ s: Set<AnyHashable>) { intersect(NSOrderedSet(set: s)) }
}

extension NSCharacterSet {
    public func hasMemberInPlane(_ plane: UInt8) -> Bool { held.hasMember(inPlane: plane) }
}
extension NSMutableCharacterSet {
    open class func control() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .controlCharacters) }
    open class func whitespace() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .whitespaces) }
    open class func whitespaceAndNewline() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .whitespacesAndNewlines) }
    open class func decimalDigit() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .decimalDigits) }
    open class func letter() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .letters) }
    open class func lowercaseLetter() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .lowercaseLetters) }
    open class func uppercaseLetter() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .uppercaseLetters) }
    open class func nonBase() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .nonBaseCharacters) }
    open class func alphanumeric() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .alphanumerics) }
    open class func decomposable() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .decomposables) }
    open class func illegal() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .illegalCharacters) }
    open class func punctuation() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .punctuationCharacters) }
    open class func capitalizedLetter() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .capitalizedLetters) }
    open class func symbol() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .symbols) }
    open class func newline() -> NSMutableCharacterSet { NSMutableCharacterSet(set: .newlines) }
}

extension NSArray {
    /// Something that only `sortedArrayUsingFunction:context:hint:` reads, which Swift hasn't
    public var sortedArrayHint: Data { Data() }
}

/// What a file is like, as `attributesOfItem(atPath:)` tells it
extension NSDictionary {
    private func number(_ k: FileAttributeKey) -> NSNumber? { self[k.rawValue] as? NSNumber ?? self[k] as? NSNumber }
    private func text(_ k: FileAttributeKey) -> String? { self[k.rawValue] as? String ?? self[k] as? String }
    public func fileOwnerAccountID() -> NSNumber? { number(.ownerAccountID) }
    public func fileOwnerAccountName() -> String? { text(.ownerAccountName) }
    public func fileGroupOwnerAccountID() -> NSNumber? { number(.groupOwnerAccountID) }
    public func fileGroupOwnerAccountName() -> String? { text(.groupOwnerAccountName) }
    public func fileExtensionHidden() -> Bool { number(.extensionHidden)?.boolValue ?? false }
    public func fileIsImmutable() -> Bool { number(.immutable)?.boolValue ?? false }
    public func fileIsAppendOnly() -> Bool { number(.appendOnly)?.boolValue ?? false }
    public func fileSystemFileNumber() -> Int { number(.systemFileNumber)?.intValue ?? 0 }
    public func fileSystemNumber() -> Int { number(.systemNumber)?.intValue ?? 0 }
    public func fileHFSTypeCode() -> OSType { number(.hfsTypeCode)?.uint32Value ?? 0 }
    public func fileHFSCreatorCode() -> OSType { number(.hfsCreatorCode)?.uint32Value ?? 0 }
    /// What `sharedKeySet` gives only makes looking up faster.
    public class func sharedKeySet(forKeys keys: [any NSCopying]) -> Any { NSSet(array: keys) }
}

// MARK: How two lists differ

@_foreign public enum NSCollectionChangeType: Int, Sendable { case insert, remove }
@_foreign public struct NSOrderedCollectionDifferenceCalculationOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let omitInsertedObjects = Self(rawValue: 1), omitRemovedObjects = Self(rawValue: 2), inferMoves = Self(rawValue: 4)
}
/// Something that came or went. Only Objective-C makes these from two lists: Swift has `difference(from:)` of its own. Of what was moved, each of the two knows where the other is.
open class NSOrderedCollectionChange: NSObject, @unchecked Sendable {
    public let object: Any?, changeType: NSCollectionChangeType, index: Int, associatedIndex: Int
    public init(object: Any?, type: NSCollectionChangeType, index: Int, associatedIndex: Int) { (self.object, changeType, self.index, self.associatedIndex) = (object, type, index, associatedIndex) }
    public convenience init(object: Any?, type: NSCollectionChangeType, index: Int) { self.init(object: object, type: type, index: index, associatedIndex: NSNotFound) }
    open override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? NSOrderedCollectionChange, o.changeType == changeType, o.index == index, o.associatedIndex == associatedIndex else { return false }
        return object.map { a in o.object.map { same(a, $0) } ?? false } ?? (o.object == nil)
    }
    open override var hash: Int { index << 1 | changeType.rawValue }
}
open class NSOrderedCollectionDifference: NSObject, Sequence, @unchecked Sendable {
    public let insertions: [NSOrderedCollectionChange], removals: [NSOrderedCollectionChange]
    public init(changes: [NSOrderedCollectionChange]) {
        (insertions, removals) = (changes.filter { $0.changeType == .insert }.sorted { $0.index < $1.index }, changes.filter { $0.changeType == .remove }.sorted { $0.index < $1.index })
        super.init()
        for all in [insertions, removals] where zip(all, all.dropFirst()).contains(where: { $0.index == $1.index }) { _raise(.invalidArgumentException, "Remove index duplicated between index set and additional changes parameters") }
        // What moved goes from one place and comes to another, and each of the two knows the other one.
        func pairs(_ all: [NSOrderedCollectionChange], _ turned: Bool) -> [[Int]] { all.filter { $0.associatedIndex != NSNotFound }.map { turned ? [$0.associatedIndex, $0.index] : [$0.index, $0.associatedIndex] } }
        if Set(pairs(insertions, false)) != Set(pairs(removals, true)) { _raise(.invalidArgumentException, "Inconsistent associations for moves") }
    }
    open override var description: String {
        func many(_ n: Int, _ s: String) -> String { "\(n) \(s)\(n == 1 ? "" : "s")" }
        return super.description + "(\(many(insertions.count, "insertion")), \(many(removals.count, "removal")))"
    }
    public convenience init(insert inserts: IndexSet, insertedObjects: [Any]?, remove removes: IndexSet, removedObjects: [Any]?) { self.init(insert: inserts, insertedObjects: insertedObjects, remove: removes, removedObjects: removedObjects, additionalChanges: []) }
    public convenience init(insert inserts: IndexSet, insertedObjects: [Any]?, remove removes: IndexSet, removedObjects: [Any]?, additionalChanges more: [NSOrderedCollectionChange]) {
        for (places, objects, what) in [(inserts, insertedObjects, "inserted"), (removes, removedObjects, "removed")] { if let objects, objects.count != places.count { _raise(.invalidArgumentException, "Count of \(what) objects does not match count of \(what) indexes") } }
        func all(_ places: IndexSet, _ objects: [Any]?, _ type: NSCollectionChangeType) -> [NSOrderedCollectionChange] { places.enumerated().map { n, i in NSOrderedCollectionChange(object: objects?[n], type: type, index: i) } }
        self.init(changes: all(inserts, insertedObjects, .insert) + all(removes, removedObjects, .remove) + more)
    }
    public convenience init(insertIndexes a: IndexSet, insertedObjects: [Any]?, removeIndexes b: IndexSet, removedObjects: [Any]?) { self.init(insert: a, insertedObjects: insertedObjects, remove: b, removedObjects: removedObjects) }
    public convenience init(insertIndexes a: IndexSet, insertedObjects: [Any]?, removeIndexes b: IndexSet, removedObjects: [Any]?, additionalChanges more: [NSOrderedCollectionChange]) { self.init(insert: a, insertedObjects: insertedObjects, remove: b, removedObjects: removedObjects, additionalChanges: more) }
    open var hasChanges: Bool { !insertions.isEmpty || !removals.isEmpty }
    public func makeIterator() -> IndexingIterator<[NSOrderedCollectionChange]> { (removals.reversed() + insertions).makeIterator() }
    public func transformingChanges(_ f: (NSOrderedCollectionChange) -> NSOrderedCollectionChange) -> CollectionDifference<Any> {
        let all = (removals + insertions).map(f).map { c -> CollectionDifference<Any>.Change in
            let with = c.associatedIndex == NSNotFound ? nil : c.associatedIndex
            return c.changeType == .insert ? .insert(offset: c.index, element: c.object ?? NSNull(), associatedWith: with) : .remove(offset: c.index, element: c.object ?? NSNull(), associatedWith: with)
        }
        guard let made = CollectionDifference<Any>(all) else { _raise(.invalidArgumentException, "*** -[NSOrderedCollectionDifference differenceByTransformingChangesWithBlock:]: changes that don't go together") }
        return made
    }
    /// What goes forward from one list to the other, the other way
    open func inverse() -> Self {
        func turned(_ c: NSOrderedCollectionChange) -> NSOrderedCollectionChange { NSOrderedCollectionChange(object: c.object, type: c.changeType == .insert ? .remove : .insert, index: c.index, associatedIndex: c.associatedIndex) }
        return NSOrderedCollectionDifference(changes: (insertions + removals).map(turned)) as! Self
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSOrderedCollectionDifference).map { o in NSArray(array: insertions).isEqual(to: o.insertions) && NSArray(array: removals).isEqual(to: o.removals) } ?? false }
    open override var hash: Int { insertions.count << 8 | removals.count }
}
