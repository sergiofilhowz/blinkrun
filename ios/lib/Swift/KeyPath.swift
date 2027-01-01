// A path is made by the compiler: what it is made of (so that two can be compared), and the functions that go through it.

struct _PathPart: Hashable {
    // A number for the property, or -1 for `!`, -2 for `?`, -3 for one more argument, -4 where a path
    // with a `?` in it makes an optional of what it leads to
    let what: Int
    let name: String
    let argument: AnyHashable?
    // How far into the value it is, or -1 where it isn't kept in it
    let place: Int
}

class AnyKeyPath: Hashable, CustomDebugStringConvertible, _AppendKeyPath {
    let _parts: [_PathPart]
    init(_parts: [_PathPart]) { self._parts = _parts }
    static func == (a: AnyKeyPath, b: AnyKeyPath) -> Bool { return a === b || (_identity(_typeOf(a)) == _identity(_typeOf(b)) && a._parts == b._parts) }
    func hash(into hasher: inout Hasher) { hasher.combine(_parts) }
    class var rootType: Any.Type { fatalError() }
    class var valueType: Any.Type { fatalError() }
    func _readAny(_ root: Any) -> Any? { fatalError() }
    // `more` from where this one ends, if it starts at a value of that type; and, of `more`, itself behind another
    func _joined(_ more: AnyKeyPath) -> AnyKeyPath? { fatalError() }
    func _behind<Before, Here>(_ first: KeyPath<Before, Here>) -> AnyKeyPath? { fatalError() }
    var debugDescription: String {
        var out = "\\" + _typeName(type(of: self).rootType, false)
        for one in _parts where one.what != -3 { out.append(one.what == -1 ? "!" : (one.what == -2 || one.what == -4 ? "?" : "." + one.name)) }
        return out
    }
    var _place: Int? {
        var at = 0
        for one in _parts {
            if one.place < 0 { return nil }
            at += one.place
        }
        return at
    }
    // The name of the last property, for those who look things up by it
    var _name: String { return _parts.last?.name ?? "self" }
    // The names of all of them, `author.name`
    var _path: String { return _parts.isEmpty ? "self" : _parts.filter { $0.what >= 0 }.map { $0.name }.joined(separator: ".") }
}
class PartialKeyPath<Root>: AnyKeyPath {
    override class var rootType: Any.Type { return Root.self }
    func _readPart(_ root: Root) -> Any { fatalError() }
}
class KeyPath<Root, Value>: PartialKeyPath<Root> {
    let _read: (Root) -> Value
    init(_parts: [_PathPart], _read: @escaping (Root) -> Value) { self._read = _read; super.init(_parts: _parts) }
    override class var valueType: Any.Type { return Value.self }
    override func _readPart(_ root: Root) -> Any { return _read(root) }
    override func _readAny(_ root: Any) -> Any? {
        guard let one = root as? Root else { return nil }
        return _read(one)
    }
    override func _joined(_ more: AnyKeyPath) -> AnyKeyPath? { return more._behind(self) }
    override func _behind<Before, Here>(_ first: KeyPath<Before, Here>) -> AnyKeyPath? { return (first as? KeyPath<Before, Root>)?.appending(path: self) }
    /// What comes of it can write if both can, whatever is known of them here.
    func appending<More>(path: KeyPath<Value, More>) -> KeyPath<Root, More> {
        if path is ReferenceWritableKeyPath<Value, More> || path is WritableKeyPath<Value, More> && self is WritableKeyPath<Root, Value> { return path._behind(self) as! KeyPath<Root, More> }
        let first = _read, second = path._read
        return KeyPath<Root, More>(_parts: _parts + path._parts, _read: { second(first($0)) })
    }
    func appending<More>(path: ReferenceWritableKeyPath<Value, More>) -> ReferenceWritableKeyPath<Root, More> {
        let first = _read, second = path._read, put = path._put
        return ReferenceWritableKeyPath<Root, More>(_parts: _parts + path._parts, _read: { second(first($0)) }, _put: { put(first($0), $1) })
    }
}
class WritableKeyPath<Root, Value>: KeyPath<Root, Value> {
    let _write: (inout Root, Value) -> Void
    init(_parts: [_PathPart], _read: @escaping (Root) -> Value, _write: @escaping (inout Root, Value) -> Void) {
        self._write = _write
        super.init(_parts: _parts, _read: _read)
    }
    override func _behind<Before, Here>(_ first: KeyPath<Before, Here>) -> AnyKeyPath? {
        guard let first = first as? WritableKeyPath<Before, Root> else { return (first as? KeyPath<Before, Root>)?.appending(path: self) }
        return (first as? ReferenceWritableKeyPath<Before, Root>)?.appending(path: self) ?? first.appending(path: self)
    }
    func appending<More>(path: WritableKeyPath<Value, More>) -> WritableKeyPath<Root, More> {
        if let path = path as? ReferenceWritableKeyPath<Value, More> { return appending(path: path) }
        let first = _read, second = path._read, write = _write, more = path._write
        return WritableKeyPath<Root, More>(_parts: _parts + path._parts, _read: { second(first($0)) }, _write: { root, new in
            var value = first(root)
            more(&value, new)
            write(&root, value)
        })
    }
    override func appending<More>(path: ReferenceWritableKeyPath<Value, More>) -> ReferenceWritableKeyPath<Root, More> { return super.appending(path: path) }
}
class ReferenceWritableKeyPath<Root, Value>: WritableKeyPath<Root, Value> {
    let _put: (Root, Value) -> Void
    init(_parts: [_PathPart], _read: @escaping (Root) -> Value, _put: @escaping (Root, Value) -> Void) {
        self._put = _put
        super.init(_parts: _parts, _read: _read, _write: { root, new in _put(root, new) })
    }
    override func _behind<Before, Here>(_ first: KeyPath<Before, Here>) -> AnyKeyPath? { return (first as? KeyPath<Before, Root>)?.appending(path: self) }
    override func appending<More>(path: WritableKeyPath<Value, More>) -> ReferenceWritableKeyPath<Root, More> {
        let first = _read, second = path._read, put = _put, more = path._write
        return ReferenceWritableKeyPath<Root, More>(_parts: _parts + path._parts, _read: { second(first($0)) }, _put: { root, new in
            var value = first(root)
            more(&value, new)
            put(root, value)
        })
    }
}

// Where nobody knows whether the second starts where the first ends
protocol _AppendKeyPath {}
extension _AppendKeyPath where Self == AnyKeyPath { func appending(path: AnyKeyPath) -> AnyKeyPath? { return _joined(path) } }
extension _AppendKeyPath {
    func appending<Root>(path: AnyKeyPath) -> PartialKeyPath<Root>? where Self == PartialKeyPath<Root> { return _joined(path) as? PartialKeyPath<Root> }
    func appending<Root, Other, More>(path: KeyPath<Other, More>) -> KeyPath<Root, More>? where Self == PartialKeyPath<Root> { return _joined(path) as? KeyPath<Root, More> }
    func appending<Root, Other, More>(path: ReferenceWritableKeyPath<Other, More>) -> ReferenceWritableKeyPath<Root, More>? where Self == PartialKeyPath<Root> { return _joined(path) as? ReferenceWritableKeyPath<Root, More> }
}

// ---- watched ----

// Who is told of a new value of a `dynamic` variable; nobody, until somebody watches one.
var _dynamicTold: ((AnyObject, String, Any, Any) -> Void)? = nil
func _dynamicSet<T>(_ object: AnyObject, _ name: String, _ old: T, _ new: T) { if let told = _dynamicTold { told(object, name, old, new) } }
