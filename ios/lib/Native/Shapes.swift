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
    public let type: Any.Type, kind: Kind, size: Int
    /// Whether its `==` tells all there is to tell. An app's own may leave something out, as one that looks at an `id` alone does,
    /// so that isn't taken at its word.
    fileprivate let isTold: Bool
    /// For whoever asks often: what it found out of this type. Nobody has while it is 0.
    nonisolated(unsafe) public var note = 0
    /// Its bytes are all there is to it.
    public let plain: Bool
    /// The fields of a struct, the parts of a tuple
    public let fields: [(name: String, at: Int, type: Any.Type)]
    nonisolated(unsafe) private static var known: [ObjectIdentifier: _Shape] = [:]

    private init(_ type: Any.Type) {
        (self.type, isTold) = (type, type is any Equatable.Type && Self.isOurs(String(reflecting: type)))
        kind = Kind(rawValue: _what(type, 0)) ?? .other
        size = _what(type, 1)
        plain = _what(type, 2) != 0
        fields = (0..<_count(type)).map { (_label(type, $0), _place(type, $0), _part(type, $0)) }
    }
    /// Whether all the modules that a type's name has are of the system: `Swift.Array<App.Thing>` has one that isn't.
    private static func isOurs(_ name: String) -> Bool {
        var word = "", inside = false
        for c in name {
            if c == "." {
                if !inside, !["Swift", "Foundation", "CoreGraphics", "QuartzCore", "UIKit", "SwiftUI", "UniformTypeIdentifiers"].contains(word) { return false }
                (word, inside) = ("", true)
            } else if c.isLetter || c.isNumber || c == "_" { word.append(c) } else { (word, inside) = ("", false) }
        }
        return true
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

private func _same<E: Equatable>(_ a: E, _ b: Any) -> Bool { (b as? E).map { $0 == a } ?? false }

/// Whether two values of one type are the same as far as anybody could tell, where they are kept: by the `==` of the system's own, by
/// who they are, or by what they are made of. `ask` is asked first of each part that isn't the same bytes: nil leaves it to what is here.
public func _alike(_ type: Any.Type, _ a: UnsafeRawPointer, _ b: UnsafeRawPointer, ask: (_Shape, UnsafeRawPointer, UnsafeRawPointer) -> Bool?) -> Bool {
    let shape = _Shape.of(type)
    // The same bytes are the same thing, whatever it is: nobody need ask its `==`, nor look into a closure.
    if _bytes(a, b, shape.size) { return true }
    if shape.plain { return false }
    if let known = ask(shape, a, b) { return known }
    if shape.kind == .object { return false }
    if shape.isTold { return (_value(type, at: a) as? any Equatable).map { _same($0, _value(type, at: b)) } ?? false }
    if shape.kind == .structure || shape.kind == .tuple {
        for one in shape.fields where !_alike(one.type, a + one.at, b + one.at, ask: ask) { return false }
        return true
    }
    return _alike(_value(type, at: a), _value(type, at: b), ask)
}
/// The same of two values out of their places, such as what an enum's case has.
private func _alike(_ a: Any, _ b: Any, _ ask: (_Shape, UnsafeRawPointer, UnsafeRawPointer) -> Bool?) -> Bool {
    let type = Swift.type(of: a)
    guard type == Swift.type(of: b) else { return false }
    let shape = _Shape.of(type)
    if shape.kind == .object {
        let x = a as AnyObject, y = b as AnyObject
        return x === y || withUnsafeBytes(of: x) { x in withUnsafeBytes(of: y) { y in ask(shape, x.baseAddress!, y.baseAddress!) } } ?? false
    }
    if shape.isTold { return (a as? any Equatable).map { _same($0, b) } ?? false }
    switch shape.kind {
    case .type: return a as? Any.Type == b as? Any.Type
    case .choice, .optional: if _case(a) != _case(b) { return false }
    case .structure, .tuple: break
    default: return false
    }
    let count = _parts(a)
    guard count == _parts(b) else { return false }
    for i in 0..<count where !_alike(_child(a, i), _child(b, i), ask) { return false }
    return true
}
private func _bytes(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer, _ count: Int) -> Bool {
    var i = 0
    while i + 8 <= count { if a.loadUnaligned(fromByteOffset: i, as: Int.self) != b.loadUnaligned(fromByteOffset: i, as: Int.self) { return false }; i += 8 }
    while i < count { if a.load(fromByteOffset: i, as: UInt8.self) != b.load(fromByteOffset: i, as: UInt8.self) { return false }; i += 1 }
    return true
}
