// What a value looks like as text: protocols, `print`, `dump`, and mirrors.

protocol CustomStringConvertible { var description: String { get } }
protocol CustomDebugStringConvertible { var debugDescription: String { get } }
protocol LosslessStringConvertible: CustomStringConvertible { init?(_ description: String) }
protocol TextOutputStream { mutating func write(_ string: String) }
protocol TextOutputStreamable { func write<Target: TextOutputStream>(to target: inout Target) }
protocol CustomReflectable { var customMirror: Mirror { get } }
protocol CustomLeafReflectable: CustomReflectable {}
protocol CustomPlaygroundDisplayConvertible { var playgroundDescription: Any { get } }

@_native("rt.write") func _write(_ text: String, _ stream: Int)
@_native("rt.read_line") func _readLine(_ out: inout String) -> Bool

struct _Stdout: TextOutputStream { mutating func write(_ string: String) { _write(string, 1) } }

func print(_ items: Any..., separator: String = " ", terminator: String = "\n") {
    var out = ""
    var begun = false
    for one in items {
        if begun { out.append(separator) }
        begun = true
        _printAny(one, &out)
    }
    out.append(terminator)
    _write(out, 1)
}
func print<Target: TextOutputStream>(_ items: Any..., separator: String = " ", terminator: String = "\n", to output: inout Target) {
    var out = ""
    var begun = false
    for one in items {
        if begun { out.append(separator) }
        begun = true
        _printAny(one, &out)
    }
    out.append(terminator)
    output.write(out)
}
func debugPrint(_ items: Any..., separator: String = " ", terminator: String = "\n") {
    var out = ""
    var begun = false
    for one in items {
        if begun { out.append(separator) }
        begun = true
        _debugPrintAny(one, &out)
    }
    out.append(terminator)
    _write(out, 1)
}
func readLine(strippingNewline: Bool = true) -> String? {
    var out = ""
    if !_readLine(&out) { return nil }
    if strippingNewline && out.utf8.last == 10 { out.removeLast() }
    return out
}

func _print<T>(_ value: T, _ out: inout String) { _printAny(value, &out) }
func _debugPrint<T>(_ value: T, _ out: inout String) { _debugPrintAny(value, &out) }

func _printAny(_ value: Any, _ out: inout String) {
    if _reflectKind(value) == 6 { _structure(value, &out); return }
    if let text = value as? String { out.append(text); return }
    if let one = value as? any CustomStringConvertible { out.append(one.description); return }
    if let one = value as? any TextOutputStreamable { one.write(to: &out); return }
    if let one = value as? any CustomDebugStringConvertible { out.append(one.debugDescription); return }
    _structure(value, &out)
}
func _debugPrintAny(_ value: Any, _ out: inout String) {
    if _reflectKind(value) == 6 { _structure(value, &out); return }
    if let one = value as? any CustomDebugStringConvertible { out.append(one.debugDescription); return }
    if let one = value as? any CustomStringConvertible { out.append(one.description); return }
    if let one = value as? any TextOutputStreamable { one.write(to: &out); return }
    _structure(value, &out)
}

// What the compiler knows of a value that says nothing of itself
@_native("rt.reflect_kind") func _reflectKind(_ value: Any) -> Int
@_native("rt.reflect_count") func _reflectCount(_ value: Any) -> Int
@_native("rt.reflect_label") func _reflectLabel(_ value: Any, _ i: Int) -> String
@_native("rt.reflect_child") func _reflectChild(_ value: Any, _ i: Int) -> Any
// The name of the case, or of the class
@_native("rt.reflect_case") func _reflectCase(_ value: Any) -> String

// Kinds: 0 nothing to say (functions), 1 struct, 2 class, 3 enum, 4 tuple, 5 a type, 6 optional
func _structure(_ value: Any, _ out: inout String) {
    switch _reflectKind(value) {
    case 1:
        out.append(_typeName(_typeOf(value), false))
        out.append("(")
        var i = 0
        let n = _reflectCount(value)
        while i < n {
            if i > 0 { out.append(", ") }
            out.append(_reflectLabel(value, i))
            out.append(": ")
            _debugPrintAny(_reflectChild(value, i), &out)
            i = i + 1
        }
        out.append(")")
    case 2: out.append(_typeName(_typeOf(value), true))
    case 3:
        out.append(_reflectCase(value))
        let n = _reflectCount(value)
        if n > 0 {
            out.append("(")
            var i = 0
            while i < n {
                if i > 0 { out.append(", ") }
                let label = _reflectLabel(value, i)
                if !label.isEmpty { out.append(label); out.append(": ") }
                _debugPrintAny(_reflectChild(value, i), &out)
                i = i + 1
            }
            out.append(")")
        }
    case 4:
        out.append("(")
        var i = 0
        let n = _reflectCount(value)
        while i < n {
            if i > 0 { out.append(", ") }
            let label = _reflectLabel(value, i)
            // `.0` is what a `Mirror` calls it.
            if !label.isEmpty && label.utf8.first != 46 { out.append(label); out.append(": ") }
            _debugPrintAny(_reflectChild(value, i), &out)
            i = i + 1
        }
        out.append(")")
    case 5: out.append(_typeName(value as! Any.Type, false))
    case 6:
        if _reflectCount(value) == 0 { out.append("nil"); return }
        out.append("Optional(")
        _debugPrintAny(_reflectChild(value, 0), &out)
        out.append(")")
    default: out.append("(Function)")
    }
}
func _typeName(_ type: Any.Type, qualified: Bool = true) -> String { return _typeName(type, qualified) }

struct Mirror: CustomStringConvertible, CustomReflectable {
    typealias Child = (label: String?, value: Any)
    typealias Children = AnyCollection<Child>
    enum DisplayStyle: Sendable { case `struct`, `class`, `enum`, tuple, optional, collection, dictionary, set, foreignReference }
    enum AncestorRepresentation { case generated, customized(() -> Mirror), suppressed }
    let subjectType: Any.Type
    let children: Children
    let displayStyle: DisplayStyle?
    let superclassMirror: Mirror? = nil
    init(reflecting subject: Any) {
        if let own = subject as? any CustomReflectable { self = own.customMirror; return }
        subjectType = _typeOf(subject)
        var all: [Child] = []
        let n = _reflectCount(subject)
        var i = 0
        while i < n {
            let label = _reflectLabel(subject, i)
            all.append((label: label.isEmpty ? nil : label, value: _reflectChild(subject, i)))
            i = i + 1
        }
        switch _reflectKind(subject) {
        case 1: displayStyle = .struct
        case 2: displayStyle = .class
        case 3:
            displayStyle = .enum
            if n > 0 {
                let name = _reflectCase(subject)
                if n > 1 || all[0].label != nil { all = [(label: name, value: _reflectChild(subject, -1))] } else { all[0].label = name }
            }
        case 4: displayStyle = .tuple
        case 6: displayStyle = .optional
        default: displayStyle = nil
        }
        children = AnyCollection(all)
    }
    init<Subject, C: Collection>(_ subject: Subject, children: C, displayStyle: DisplayStyle? = nil, ancestorRepresentation: AncestorRepresentation = .generated) where C.Element == Child {
        subjectType = Subject.self
        self.children = AnyCollection(children)
        self.displayStyle = displayStyle
    }
    init<Subject, C: Collection>(_ subject: Subject, unlabeledChildren: C, displayStyle: DisplayStyle? = nil, ancestorRepresentation: AncestorRepresentation = .generated) {
        subjectType = Subject.self
        var all: [Child] = []
        for one in unlabeledChildren { all.append((label: nil, value: one)) }
        self.children = AnyCollection(all)
        self.displayStyle = displayStyle
    }
    init<Subject>(_ subject: Subject, children: KeyValuePairs<String, Any>, displayStyle: DisplayStyle? = nil, ancestorRepresentation: AncestorRepresentation = .generated) {
        subjectType = Subject.self
        var all: [Child] = []
        for (label, value) in children { all.append((label: label, value: value)) }
        self.children = AnyCollection(all)
        self.displayStyle = displayStyle
    }
    func descendant(_ first: String, _ rest: String...) -> Any? {
        guard var found = children.first(where: { $0.label == first })?.value else { return nil }
        for one in rest {
            guard let next = Mirror(reflecting: found).children.first(where: { $0.label == one })?.value else { return nil }
            found = next
        }
        return found
    }
    var customMirror: Mirror { return self }
    var description: String { return "Mirror for " + _typeName(subjectType, false) }
}
extension Array: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self, displayStyle: .collection) }
}
extension Set: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self, displayStyle: .set) }
}
extension Dictionary: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self, displayStyle: .dictionary) }
}

@discardableResult func dump<T>(_ value: T, name: String? = nil, indent: Int = 0, maxDepth: Int = Int.max, maxItems: Int = Int.max) -> T {
    var out = ""
    _dump(value, name, indent, maxDepth, &out)
    _write(out, 1)
    return value
}
@discardableResult func dump<T, Target: TextOutputStream>(_ value: T, to target: inout Target, name: String? = nil, indent: Int = 0, maxDepth: Int = Int.max, maxItems: Int = Int.max) -> T {
    var out = ""
    _dump(value, name, indent, maxDepth, &out)
    target.write(out)
    return value
}
func _dump(_ value: Any, _ name: String?, _ indent: Int, _ depth: Int, _ out: inout String) {
    let mirror = Mirror(reflecting: value)
    let all = mirror.children
    out.append(String(repeating: " ", count: indent))
    out.append(all.isEmpty ? "- " : (depth > 0 ? "▿ " : "▹ "))
    if let label = name { out.append(label); out.append(": ") }
    if mirror.displayStyle == .struct || mirror.displayStyle == .class { out.append(_typeName(mirror.subjectType, true)) } else { _debugPrintAny(value, &out) }
    out.append("\n")
    if depth <= 0 { return }
    for (label, child) in all { _dump(child, label, indent + 2, depth - 1, &out) }
}

// ---- any value that can be a key ----

struct AnyHashable: Hashable, CustomStringConvertible, CustomDebugStringConvertible {
    let _box: _HashableBox
    init<H: Hashable>(_ base: H) {
        if let same = base as? AnyHashable { self = same } else { _box = _ConcreteHashable(base) }
    }
    var base: Any { return _box._any }
    static func == (a: AnyHashable, b: AnyHashable) -> Bool { return a._box._equals(b._box) }
    func hash(into hasher: inout Hasher) { _box._hash(&hasher) }
    var description: String { return String(describing: base) }
    var debugDescription: String { return "AnyHashable(" + String(reflecting: base) + ")" }
}
class _HashableBox {
    var _any: Any { fatalError() }
    func _equals(_ other: _HashableBox) -> Bool { fatalError() }
    func _hash(_ hasher: inout Hasher) { fatalError() }
}
final class _ConcreteHashable<H: Hashable>: _HashableBox {
    let _value: H
    init(_ value: H) { _value = value }
    override var _any: Any { return _value }
    override func _equals(_ other: _HashableBox) -> Bool {
        if let same = other as? _ConcreteHashable<H> { return same._value == _value }
        // Numbers are equal across types
        if let a = _value as? any BinaryInteger, let b = other._any as? any BinaryInteger { return _sameNumber(a, b) }
        if let a = _value as? any BinaryFloatingPoint, let b = other._any as? any BinaryFloatingPoint { return _sameReal(a, b) }
        return false
    }
    override func _hash(_ hasher: inout Hasher) { _value.hash(into: &hasher) }
}
func _sameNumber<A: BinaryInteger, B: BinaryInteger>(_ a: A, _ b: B) -> Bool { return a == b }
func _sameReal<A: BinaryFloatingPoint, B: BinaryFloatingPoint>(_ a: A, _ b: B) -> Bool { return Double(a) == Double(b) }
protocol _HasCustomAnyHashableRepresentation {}
