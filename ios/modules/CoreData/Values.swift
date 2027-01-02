import Darwin

// What an object has, and what a store has of it: each property in its place, in the plainest form that there is for it.

public enum _Kept {
    case none, whole(Int64), real(Double), text(String), pair(UInt64, UInt64), blob(_Blob), any(_Thing)
    /// Of an object: who it belongs together with, or that nobody has asked yet
    case one(NSManagedObject), many(_Many?), fault
    /// The same of a store's row
    case link(_Link), links([_Link])
}
/// Another row: its entity's number in the store, and its own
public struct _Link: Hashable, Sendable { let entity: Int32, pk: Int64 }

/// What has no plainer form: a number with many digits, an address, whatever a transformer makes bytes of
public final class _Thing {
    public let value: Any
    /// What it was written as, or what makes it
    var bytes: Data?
    public init(_ v: Any, bytes: Data? = nil) { (value, self.bytes) = (v, bytes) }
}
/// One that is gone, as another that is gone has it
final class _Gone {
    weak var object: NSManagedObject?
    init(_ o: NSManagedObject) { object = o }
}
/// Bytes, which may have stayed in the store's file
public final class _Blob {
    private var held: Data?
    private let file: _File?, at: Int
    let count: Int
    public init(_ d: Data) { (held, file, at, count) = (d, nil, 0, d.count) }
    init(_ f: _File, _ at: Int, _ count: Int) { (held, file, self.at, self.count) = (nil, f, at, count) }
    public var data: Data { held ?? file!.read(at, count) }
    /// The same bytes once they are in a file: they needn't be here any more.
    func lies(in f: _File, at: Int) -> _Blob { _Blob(f, at, count) }
    var isFar: Bool { held == nil }
    func isIn(_ f: _File) -> Int? { file === f ? at : nil }
}
/// The objects of a relationship to many, each of them once, in the order in which they came
public final class _Many {
    public private(set) var list: [NSManagedObject]
    private var at: [ObjectIdentifier: Int]?
    public init(_ l: [NSManagedObject] = []) { list = l }
    public var count: Int { list.count }
    public func place(_ o: NSManagedObject) -> Int? {
        if let at { return at[ObjectIdentifier(o)] }
        if list.count < 12 { return list.firstIndex { $0 === o } }
        var all = [ObjectIdentifier: Int](minimumCapacity: list.count)
        for (i, one) in list.enumerated() { all[ObjectIdentifier(one)] = i }
        at = all
        return all[ObjectIdentifier(o)]
    }
    @discardableResult public func add(_ o: NSManagedObject) -> Bool {
        if place(o) != nil { return false }
        at?[ObjectIdentifier(o)] = list.count
        list.append(o)
        return true
    }
    @discardableResult func remove(_ o: NSManagedObject, ordered: Bool) -> Bool {
        guard let i = place(o) else { return false }
        if i == list.count - 1 { at?[ObjectIdentifier(o)] = nil; list.removeLast() }
        else if ordered { at = nil; list.remove(at: i) }
        else { let last = list.removeLast(); list[i] = last; at?[ObjectIdentifier(o)] = nil; at?[ObjectIdentifier(last)] = i }
        return true
    }
    func copied() -> _Many { _Many(list) }
}

extension _Kept {
    public var isNone: Bool { if case .none = self { return true }; return false }
    var isFault: Bool { if case .fault = self { return true }; return false }

    /// Whether they are the same to who asks what has changed
    static func same(_ a: _Kept, _ b: _Kept) -> Bool {
        switch (a, b) {
        case (.none, .none), (.fault, .fault): true
        case (.whole(let x), .whole(let y)): x == y
        case (.real(let x), .real(let y)): x == y
        case (.text(let x), .text(let y)): x == y
        case (.pair(let x, let z), .pair(let y, let w)): x == y && z == w
        case (.blob(let x), .blob(let y)): x === y || x.count == y.count && x.data == y.data
        case (.any(let x), .any(let y)): x === y || _alike(x.value, y.value)
        case (.one(let x), .one(let y)): x === y
        case (.many(let x), .many(let y)): (x?.list ?? []).elementsEqual(y?.list ?? [], by: ===)
        case (.link(let x), .link(let y)): x == y
        case (.links(let x), .links(let y)): x == y
        default: false
        }
    }

    /// From what the key of an object is set to
    init(_ v: Any?, as a: NSAttributeDescription) {
        guard let v, !(v is NSNull) else { self = .none; return }
        func wrong() -> Never {
            fatalError("Unacceptable type of value for attribute: property = \"\(a.name)\"; desired type = \(a.attributeValueClassName ?? ""); given type = \(Swift.type(of: v) == String.self ? "__NSCFString" : "\(Swift.type(of: v))"); value = \(v).")
        }
        switch a.attributeType {
        case .integer16AttributeType: guard let n = v as? NSNumber else { wrong() }; self = .whole(Int64(n.int16Value))
        case .integer32AttributeType: guard let n = v as? NSNumber else { wrong() }; self = .whole(Int64(n.int32Value))
        case .integer64AttributeType: guard let n = v as? NSNumber else { wrong() }; self = .whole(n.int64Value)
        case .booleanAttributeType: guard let n = v as? NSNumber else { wrong() }; let i = n.int64Value; self = .whole(i == 0 && n.boolValue ? 1 : i)
        case .doubleAttributeType: guard let n = v as? NSNumber else { wrong() }; self = .real(n.doubleValue)
        case .floatAttributeType: guard let n = v as? NSNumber else { wrong() }; self = .real(Double(n.floatValue))
        case .decimalAttributeType:
            if let n = v as? NSDecimalNumber { self = .any(_Thing(n)) } else if let d = v as? Decimal { self = .any(_Thing(NSDecimalNumber(decimal: d))) } else if let n = v as? NSNumber { self = .any(_Thing(NSDecimalNumber(decimal: n.decimalValue))) } else { wrong() }
        case .stringAttributeType: guard let s = v as? String else { wrong() }; self = .text(s)
        case .dateAttributeType: guard let d = v as? Date else { wrong() }; self = .real(d.timeIntervalSinceReferenceDate)
        case .binaryDataAttributeType: guard let d = v as? Data else { wrong() }; self = .blob(_Blob(d))
        case .UUIDAttributeType: guard let u = v as? UUID else { wrong() }; self = _Kept(u)
        case .URIAttributeType: guard let u = v as? URL else { wrong() }; self = .any(_Thing(u))
        case .objectIDAttributeType, .transformableAttributeType, .undefinedAttributeType, .compositeAttributeType: self = .any(_Thing(v))
        }
    }
    public init(_ u: UUID) { self = withUnsafeBytes(of: u.uuid) { .pair($0.loadUnaligned(as: UInt64.self), $0.loadUnaligned(fromByteOffset: 8, as: UInt64.self)) } }
    public var uuid: UUID? {
        guard case .pair(let a, let b) = self else { return nil }
        var u: uuid_t = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
        withUnsafeMutableBytes(of: &u) { $0.storeBytes(of: a, as: UInt64.self); $0.storeBytes(of: b, toByteOffset: 8, as: UInt64.self) }
        return UUID(uuid: u)
    }
    /// As the key of an object gives it
    func plain(_ t: NSAttributeType) -> Any? {
        switch self {
        case .whole(let n):
            switch t {
            // A number that is neither is kept as it is.
            case .booleanAttributeType: n == 0 || n == 1 ? NSNumber(value: n != 0) : NSNumber(value: n)
            case .integer16AttributeType: NSNumber(value: Int16(truncatingIfNeeded: n))
            case .integer32AttributeType: NSNumber(value: Int32(truncatingIfNeeded: n))
            default: NSNumber(value: n)
            }
        case .real(let d): t == .dateAttributeType ? Date(timeIntervalSinceReferenceDate: d) : t == .floatAttributeType ? NSNumber(value: Float(d)) : NSNumber(value: d)
        case .text(let s): s
        case .pair: uuid
        case .blob(let b): b.data
        case .any(let t): t.value
        default: nil
        }
    }
}
/// Whether two things are equal, whatever they are
func _alike(_ a: Any, _ b: Any) -> Bool {
    if let x = a as? AnyHashable, let y = b as? AnyHashable { return x == y }
    return (a as? NSObject)?.isEqual(b) ?? ((a as AnyObject) === (b as AnyObject))
}
