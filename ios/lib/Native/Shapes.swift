// What a type is made of, for whoever looks at values from outside.

@_native("rt.type_count") func _count(_ type: Any.Type) -> Int
@_native("rt.type_part") func _part(_ type: Any.Type, _ i: Int) -> Any.Type
@_native("rt.type_place") func _place(_ type: Any.Type, _ i: Int) -> Int
@_native("rt.type_label") func _label(_ type: Any.Type, _ i: Int) -> String
@_native("rt.type_what") func _what(_ type: Any.Type, _ which: Int) -> Int
@_native("rt.any_from") func _anyFrom(_ type: Any.Type, _ at: UnsafeRawPointer) -> Any
@_native("rt.reflect_count") func _parts(_ value: Any) -> Int
@_native("rt.reflect_child") func _child(_ value: Any, _ i: Int) -> Any
@_native("rt.reflect_case") func _case(_ value: Any) -> String

/// Known once for each type
public final class _Shape {
    public enum Kind: Int { case other, structure, object, choice, tuple, type, optional, anything }
    public let kind: Kind, size: Int
    /// Its bytes are all there is to it.
    public let plain: Bool
    /// The fields of a struct, the parts of a tuple
    public let fields: [(name: String, at: Int, type: Any.Type)]
    nonisolated(unsafe) private static var known: [ObjectIdentifier: _Shape] = [:]

    private init(_ type: Any.Type) {
        kind = Kind(rawValue: _what(type, 0)) ?? .other
        size = _what(type, 1)
        plain = _what(type, 2) != 0
        fields = (0..<_count(type)).map { (_label(type, $0), _place(type, $0), _part(type, $0)) }
    }
    public static func of(_ type: Any.Type) -> _Shape {
        if let one = known[ObjectIdentifier(type)] { return one }
        let one = _Shape(type)
        known[ObjectIdentifier(type)] = one
        return one
    }
}

/// A copy of the value of this type at an address
public func _value(_ type: Any.Type, at: UnsafeRawPointer) -> Any { _anyFrom(type, at) }

/// Whether two values are the same as far as anybody could tell: by their own `==`, by who they are, or by what they are made of.
public func _alike(_ a: Any, _ b: Any) -> Bool {
    let type = Swift.type(of: a)
    guard type == Swift.type(of: b) else { return false }
    let shape = _Shape.of(type)
    if shape.kind == .object { return (a as AnyObject) === (b as AnyObject) }
    if let a = a as? any Equatable { return _same(a, b) }
    switch shape.kind {
    case .type: return a as? Any.Type == b as? Any.Type
    case .choice, .optional: if _case(a) != _case(b) { return false }
    case .structure, .tuple: break
    default: return false
    }
    let count = _parts(a)
    guard count == _parts(b) else { return false }
    for i in 0..<count where !_alike(_child(a, i), _child(b, i)) { return false }
    return true
}
private func _same<E: Equatable>(_ a: E, _ b: Any) -> Bool { (b as? E).map { $0 == a } ?? false }

/// The same of two values of one type where they are kept. What `skip` says yes to isn't looked at.
public func _alike(_ type: Any.Type, _ a: UnsafeRawPointer, _ b: UnsafeRawPointer, skip: (Any.Type) -> Bool) -> Bool {
    let shape = _Shape.of(type)
    if shape.plain { return _bytes(a, b, shape.size) }
    if shape.kind == .object { return a.load(as: Int.self) == b.load(as: Int.self) }
    if type is any Equatable.Type { return _alike(_value(type, at: a), _value(type, at: b)) }
    if skip(type) { return true }
    switch shape.kind {
    case .structure, .tuple:
        for one in shape.fields where !_alike(one.type, a + one.at, b + one.at, skip: skip) { return false }
        return true
    case .choice, .optional, .anything: return _alike(_value(type, at: a), _value(type, at: b))
    // A closure: the same bytes are the same thing.
    default: return _bytes(a, b, shape.size)
    }
}
private func _bytes(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer, _ count: Int) -> Bool {
    for i in 0..<count where a.load(fromByteOffset: i, as: UInt8.self) != b.load(fromByteOffset: i, as: UInt8.self) { return false }
    return true
}
