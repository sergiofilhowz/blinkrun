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

// Who hears of what is printed besides, all of it at once
nonisolated(unsafe) var _playgroundPrintHook: ((String) -> Void)?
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
    if let hook = _playgroundPrintHook { hook(out) }
}
func print<Target: TextOutputStream>(_ items: Any..., separator: String = " ", terminator: String = "\n", to output: inout Target) {
    // Whoever writes hears of each part, the first time of nothing.
    var before = ""
    for one in items {
        output.write(before)
        var out = ""
        _printAny(one, &out)
        output.write(out)
        before = separator
    }
    output.write(terminator)
}
func debugPrint<Target: TextOutputStream>(_ items: Any..., separator: String = " ", terminator: String = "\n", to output: inout Target) {
    var first = true
    for one in items {
        if !first { output.write(separator) }
        first = false
        output.write(String(reflecting: one))
    }
    output.write(terminator)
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
    if let hook = _playgroundPrintHook { hook(out) }
}
func readLine(strippingNewline: Bool = true) -> String? {
    var out = ""
    if !_readLine(&out) { return nil }
    if strippingNewline && out.utf8.last == 10 { out.removeLast() }
    return out
}

func _print<T>(_ value: T, _ out: inout String) {
    _printAny(value, &out)
    if _sort(value) == 8, !(value is any CustomStringConvertible) { _rawOfC(value, &out) }
}
func _debugPrint<T>(_ value: T, _ out: inout String) {
    _debugPrintAny(value, &out)
    if _sort(value) == 8, !(value is any CustomDebugStringConvertible), !(value is any CustomStringConvertible) { _rawOfC(value, &out) }
}
// What an enum of C says of itself where its type is known, and not only that it is an `Any`
func _rawOfC(_ value: Any, _ out: inout String) {
    guard let raw = (value as? any RawRepresentable)?.rawValue else { return }
    out.append("(rawValue: ")
    _debugPrintAny(raw, &out)
    out.append(")")
}
// What `_reflectKind` is for all values of the type
@_native("sort") func _sort<T>(_ value: T) -> Int

func _printAny(_ value: Any, _ out: inout String) {
    let kind = _reflectKind(value)
    if kind == 6 { _structure(value, &out); return }
    if kind == 2, let box = value as? __SwiftValue { _debugPrintAny(box._held, &out); return }
    if let text = value as? String { out.append(text); return }
    if let one = value as? any CustomStringConvertible { out.append(one.description); return }
    if let one = value as? any TextOutputStreamable { one.write(to: &out); return }
    if let one = value as? any CustomDebugStringConvertible { out.append(one.debugDescription); return }
    _structure(value, &out)
}
func _debugPrintAny(_ value: Any, _ out: inout String) {
    let kind = _reflectKind(value)
    if kind == 6 { _structure(value, &out, true); return }
    if kind == 2, let box = value as? __SwiftValue { _debugPrintAny(box._held, &out); return }
    if let one = value as? any CustomDebugStringConvertible { out.append(one.debugDescription); return }
    if let one = value as? any CustomStringConvertible { out.append(one.description); return }
    if let one = value as? any TextOutputStreamable { one.write(to: &out); return }
    _structure(value, &out, true)
}

// Of a value with a mirror of its own, that is what is seen of it.
func _structure(_ value: Any, _ mirror: Mirror, _ out: inout String, _ whole: Bool) {
    switch mirror.displayStyle {
    case .struct?, .tuple?:
        let named = mirror.displayStyle == .struct
        if named { out.append(_typeName(mirror.subjectType, whole)) }
        out.append("(")
        var begun = false
        for (label, child) in mirror.children {
            if begun { out.append(", ") }
            begun = true
            if let label, named || label.utf8.first != 46 { out.append(label); out.append(": ") }
            _debugPrintAny(child, &out)
        }
        out.append(")")
    case .enum?:
        let named = _reflectKind(value) == 3
        if whole || !named { out.append(_typeName(mirror.subjectType, whole)) }
        if named {
            if whole { out.append(".") }
            out.append(_reflectCase(value))
        }
        guard let (_, child) = mirror.children.first else { return }
        if _reflectKind(child) == 4 { _debugPrintAny(child, &out); return }
        out.append("(")
        _debugPrintAny(child, &out)
        out.append(")")
    case .optional?:
        if let (_, child) = mirror.children.first { _debugPrintAny(child, &out) } else { out.append("nil") }
    default: out.append(_typeName(mirror.subjectType, true))
    }
}

// What the compiler knows of a value that says nothing of itself
@_native("rt.reflect_kind") func _reflectKind(_ value: Any) -> Int
@_native("rt.reflect_count") func _reflectCount(_ value: Any) -> Int
@_native("rt.reflect_label") func _reflectLabel(_ value: Any, _ i: Int) -> String
@_native("rt.reflect_child") func _reflectChild(_ value: Any, _ i: Int) -> Any
// The name of the case, or of the class
@_native("rt.reflect_case") func _reflectCase(_ value: Any) -> String
// How many parts are of the classes `level` steps above and higher: -1 if there is no such class
@_native("rt.reflect_above") func _reflectAbove(_ value: Any, _ level: Int) -> Int
// What `@objc(Name)` says a class is called, or nothing
@_native("rt.objc_class") func _objcClass(_ type: Any.Type) -> String
@_native("rt.reflect_class") func _reflectClass(_ value: Any, _ level: Int) -> Any.Type

// Kinds: 0 nothing to say (functions), 1 struct, 2 class, 3 enum, 4 tuple, 5 a type, 6 optional
func _structure(_ value: Any, _ out: inout String, _ whole: Bool = false) {
    let kind = _reflectKind(value)
    if kind != 6, let one = value as? any CustomReflectable { _structure(value, one.customMirror, &out, whole); return }
    switch kind {
    case 1:
        out.append(_typeName(_typeOf(value), whole))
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
        if whole { out.append(_typeName(_typeOf(value), true)); out.append(".") }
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
    case 5: out.append(_typeName(value as! Any.Type, whole))
    // Of C: an enum whose cases have no names, and a name that is a text
    case 8: out.append(_typeName(_typeOf(value), whole))
    case 9: out.append("\(_typeName(_typeOf(value), whole))(_rawValue: \(_reflectChild(value, 0)))")
    case 6:
        if _reflectCount(value) == 0 { out.append("nil"); return }
        out.append("Optional(")
        _debugPrintAny(_reflectChild(value, 0), &out)
        out.append(")")
    default: out.append("(Function)")
    }
}
func _typeName(_ type: Any.Type, qualified: Bool = true) -> String { return _typeName(type, qualified) }
@_native("rt.class_named") func _typeNamed(_ name: String) -> Int
/// `Si`, `SaySSG`, `SiSg`: a type of the standard library, for what symbols have short names
private func _typeOfSwifts(_ left: inout Substring.UTF8View) -> Any.Type? {
    func list<T>(_ of: T.Type) -> Any.Type { [T].self }
    func maybe<T>(_ of: T.Type) -> Any.Type { T?.self }
    guard left.popFirst() == 83, let what = left.popFirst() else { return nil }
    var out: Any.Type
    switch what {
    case 105: out = Int.self
    case 117: out = UInt.self
    case 83: out = String.self
    case 115: out = Substring.self
    case 74: out = Character.self
    case 100: out = Double.self
    case 102: out = Float.self
    case 98: out = Bool.self
    case 97:
        guard left.popFirst() == 121, let of = _typeOfSwifts(&left), left.popFirst() == 71 else { return nil }
        out = list(of)
    default:
        _write("blinkrun: not ready yet: _typeByName of S\(String(UnicodeScalar(what)))\n", 2)
        _end(86)
        return nil
    }
    while left.starts(with: "Sg".utf8) { left = left.dropFirst(2); out = maybe(out) }
    return out
}
@_native("rt.case_held") func _heldBy(_ type: Int, _ tag: Int) -> Int
/// What a case of an enum holds, whose name in the description of the enum is where that is and which; or a type by its name.
@_silgen_name("swift_getTypeByMangledNameInContext")
public func _getTypeByMangledNameInContext(_ name: UnsafePointer<UInt8>, _ nameLength: UInt, genericContext: UnsafeRawPointer?, genericArguments: UnsafeRawPointer?) -> Any.Type? {
    let all = UnsafeBufferPointer(start: name, count: Int(nameLength))
    guard let first = all.first, first == 0x1F else { return _typeByName(String(decoding: all, as: UTF8.self)) }
    let of = UnsafeRawPointer(name + 1).loadUnaligned(as: Int.self)
    return unsafeBitCast(_heldBy(of, Int(String(decoding: all.dropFirst(9), as: UTF8.self))!), to: Any.Type.self)
}
/// Of a name as symbols have it, a type of a module inside of others or not: `3App5ThingV`; or a class as `App.Thing`. Nil for what isn't such a name, or none of the program's.
func _typeByName(_ name: String) -> Any.Type? {
    if name.utf8.filter({ $0 == 46 }).count == 1 {
        let found = _typeNamed(name)
        return found == 0 ? nil : unsafeBitCast(found, to: Any.Type.self)
    }
    var left = name.utf8[...], path: [String] = [], kind = ""
    if left.starts(with: "$s".utf8) { left = left.dropFirst(2) }
    if left.first == 83 {
        let found = _typeOfSwifts(&left)
        return left.isEmpty ? found : nil
    }
    while let first = left.first {
        if first < 48 || first > 57 { return nil }
        var n = 0
        while let c = left.first, c >= 48, c <= 57, n < 1 << 20 { n = n * 10 + Int(c - 48); left.removeFirst() }
        if n == 0 || left.count < n { return nil }
        path.append(String(left.prefix(n)) ?? "")
        left = left.dropFirst(n)
        if path.count == 1 { continue }
        guard let last = left.popFirst() else { return nil }
        kind = last == 86 ? "V:" : last == 79 ? "O:" : last == 67 ? "" : "?"
        if kind == "?" { return nil }
    }
    if path.count < 2 { return nil }
    let found = _typeNamed(kind + path.joined(separator: "."))
    return found == 0 ? nil : unsafeBitCast(found, to: Any.Type.self)
}

struct Mirror: CustomStringConvertible, CustomReflectable {
    typealias Child = (label: String?, value: Any)
    typealias Children = AnyCollection<Child>
    enum DisplayStyle: Sendable { case `struct`, `class`, `enum`, tuple, optional, collection, dictionary, set, foreignReference }
    enum AncestorRepresentation { case generated, customized(() -> Mirror), suppressed }
    let subjectType: Any.Type
    let children: Children
    let displayStyle: DisplayStyle?
    // The mirror of the class above, if there is one
    let _above: [Mirror]
    var superclassMirror: Mirror? { return _above.first }
    init(reflecting subject: Any) {
        if let own = subject as? any CustomReflectable { self = own.customMirror; return }
        if _reflectKind(subject) == 2 { self = Mirror(_object: subject, 0); return }
        _above = []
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
        case 1, 9: displayStyle = .struct
        case 8: displayStyle = .enum
        case 3:
            displayStyle = .enum
            if n > 0 {
                let name = _reflectCase(subject)
                if n > 1 || all[0].label != nil { all = [(label: name, value: _reflectChild(subject, -1))] } else { all[0].label = name }
            }
        case 4: displayStyle = .tuple
        case 6:
            displayStyle = .optional
            if n > 0 { all[0].label = "some" }
        default: displayStyle = nil
        }
        children = AnyCollection(all)
    }
    init(_object subject: Any, _ level: Int) {
        subjectType = _reflectClass(subject, level)
        displayStyle = .class
        let end = level == 0 ? _reflectCount(subject) : _reflectAbove(subject, level)
        var i = _reflectAbove(subject, level + 1)
        _above = i < 0 ? [] : [Mirror(_object: subject, level + 1)]
        if i < 0 { i = 0 }
        var all: [Child] = []
        while i < end {
            all.append((label: _reflectLabel(subject, i), value: _reflectChild(subject, i)))
            i = i + 1
        }
        children = AnyCollection(all)
    }
    init<Subject, C: Collection>(_ subject: Subject, children: C, displayStyle: DisplayStyle? = nil, ancestorRepresentation: AncestorRepresentation = .generated) where C.Element == Child {
        subjectType = Subject.self
        self.children = AnyCollection(children)
        self.displayStyle = displayStyle
        _above = []
    }
    init<Subject, C: Collection>(_ subject: Subject, unlabeledChildren: C, displayStyle: DisplayStyle? = nil, ancestorRepresentation: AncestorRepresentation = .generated) {
        subjectType = Subject.self
        var all: [Child] = []
        for one in unlabeledChildren { all.append((label: nil, value: one)) }
        self.children = AnyCollection(all)
        self.displayStyle = displayStyle
        _above = []
    }
    init<Subject>(_ subject: Subject, children: KeyValuePairs<String, Any>, displayStyle: DisplayStyle? = nil, ancestorRepresentation: AncestorRepresentation = .generated) {
        subjectType = Subject.self
        var all: [Child] = []
        for (label, value) in children { all.append((label: label, value: value)) }
        self.children = AnyCollection(all)
        self.displayStyle = displayStyle
        _above = []
    }
    func descendant(_ first: MirrorPath, _ rest: MirrorPath...) -> Any? {
        var found: Any? = nil, children = children
        for one in [first] + rest {
            if let f = found { children = Mirror(reflecting: f).children }
            if let label = one as? String {
                found = children.first { $0.label == label }?.value
            } else {
                let at = children.index(children.startIndex, offsetBy: one as! Int, limitedBy: children.endIndex)
                found = at.flatMap { $0 == children.endIndex ? nil : children[$0].value }
            }
            if found == nil { return nil }
        }
        return found
    }
    var customMirror: Mirror { return Mirror(self, children: [:]) }
    var description: String { return "Mirror for " + _typeName(subjectType, false) }
}
/// A label or a place, for `descendant`
protocol MirrorPath {}
extension Int: MirrorPath {}
extension String: MirrorPath {}
extension Array: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self, displayStyle: .collection) }
}
extension Set: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self, displayStyle: .set) }
}
extension Dictionary: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self, displayStyle: .dictionary) }
}
extension ArraySlice: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self, displayStyle: .collection) }
}
extension Optional: CustomReflectable {
    var customMirror: Mirror {
        guard case .some(let value) = self else { return Mirror(self, children: [:], displayStyle: .optional) }
        return Mirror(self, children: ["some": value], displayStyle: .optional)
    }
}
extension Range: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, children: ["lowerBound": lowerBound, "upperBound": upperBound]) }
}
extension ClosedRange: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, children: ["lowerBound": lowerBound, "upperBound": upperBound]) }
}
extension StrideTo: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, children: ["from": _start, "to": _end, "by": _stride]) }
}
extension StrideThrough: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, children: ["from": _start, "through": _end, "by": _stride]) }
}
extension CollectionOfOne: CustomReflectable, CustomDebugStringConvertible {
    var customMirror: Mirror { return Mirror(self, children: ["element": _element]) }
    var debugDescription: String { return "CollectionOfOne(" + String(reflecting: _element) + ")" }
}
extension AnyHashable: CustomReflectable {
    var customMirror: Mirror { return Mirror(self, children: ["value": base]) }
}
extension StaticString: CustomReflectable {
    var customMirror: Mirror { return _text.customMirror }
}
extension String.UTF8View: CustomReflectable, CustomDebugStringConvertible {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self) }
    var debugDescription: String { return "UTF8View(" + _whole.debugDescription + ")" }
}
extension String.UTF16View: CustomReflectable, CustomDebugStringConvertible {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self) }
    var debugDescription: String { return "StringUTF16(" + _whole.debugDescription + ")" }
}
extension String.UnicodeScalarView: CustomReflectable, CustomDebugStringConvertible {
    var customMirror: Mirror { return Mirror(self, unlabeledChildren: self) }
    var debugDescription: String { return "StringUnicodeScalarView(" + _whole.debugDescription + ")" }
}

extension Substring: CustomReflectable {
    var customMirror: Mirror { return String(self).customMirror }
}
extension CGFloat: CustomReflectable {
    var customMirror: Mirror { return Double(self).customMirror }
}

// What is all there is to see of itself
protocol _SeenWhole: CustomReflectable {}
extension _SeenWhole {
    var customMirror: Mirror { return Mirror(self, children: [:]) }
}
extension Int: _SeenWhole {}
extension UInt: _SeenWhole {}
extension Int8: _SeenWhole {}
extension UInt8: _SeenWhole {}
extension Int16: _SeenWhole {}
extension UInt16: _SeenWhole {}
extension Int32: _SeenWhole {}
extension UInt32: _SeenWhole {}
extension Int64: _SeenWhole {}
extension UInt64: _SeenWhole {}
extension Int128: _SeenWhole {}
extension UInt128: _SeenWhole {}
extension Float: _SeenWhole {}
extension Double: _SeenWhole {}
extension Bool: _SeenWhole {}
extension String: _SeenWhole {}
extension Character: _SeenWhole {}
extension Unicode.Scalar: _SeenWhole {}

protocol _SeenAsAddress: CustomReflectable, _Pointer {}
extension _SeenAsAddress {
    var customMirror: Mirror { return Mirror(self, children: ["pointerValue": UInt64(UInt(bitPattern: _address))]) }
}
extension UnsafePointer: _SeenAsAddress {}
extension UnsafeMutablePointer: _SeenAsAddress {}
extension UnsafeRawPointer: _SeenAsAddress {}
extension UnsafeMutableRawPointer: _SeenAsAddress {}
func _textOfBuffer(_ name: String, _ from: Int, _ count: Int) -> String {
    return name + "(start: " + (from == 0 ? "nil" : "0x" + _paddedHex(UInt64(UInt(bitPattern: from)), 16)) + ", count: " + String(count) + ")"
}
extension UnsafeBufferPointer: CustomDebugStringConvertible {
    var debugDescription: String { return _textOfBuffer("UnsafeBufferPointer", _from, count) }
}
extension UnsafeMutableBufferPointer: CustomDebugStringConvertible {
    var debugDescription: String { return _textOfBuffer("UnsafeMutableBufferPointer", _from, count) }
}
extension UnsafeRawBufferPointer: CustomDebugStringConvertible {
    var debugDescription: String { return _textOfBuffer("UnsafeRawBufferPointer", _bits(baseAddress, Int.self), count) }
}
extension UnsafeMutableRawBufferPointer: CustomDebugStringConvertible {
    var debugDescription: String { return _textOfBuffer("UnsafeMutableRawBufferPointer", _bits(baseAddress, Int.self), count) }
}

@discardableResult func dump<T>(_ value: T, name: String? = nil, indent: Int = 0, maxDepth: Int = Int.max, maxItems: Int = Int.max) -> T {
    var all = _Dump(maxItems)
    all.show(value, name, indent, maxDepth)
    _write(all.out, 1)
    return value
}
@discardableResult func dump<T, Target: TextOutputStream>(_ value: T, to target: inout Target, name: String? = nil, indent: Int = 0, maxDepth: Int = Int.max, maxItems: Int = Int.max) -> T {
    var all = _Dump(maxItems)
    all.show(value, name, indent, maxDepth)
    target.write(all.out)
    return value
}
struct _Dump {
    var out = ""
    var left: Int
    var seen: [ObjectIdentifier: Int] = [:]
    init(_ most: Int) { left = most }

    mutating func show(_ value: Any, _ name: String?, _ indent: Int, _ depth: Int) {
        if left <= 0 { return }
        left -= 1
        let mirror = Mirror(reflecting: value)
        let all = mirror.children
        out.append(String(repeating: " ", count: indent))
        out.append(all.isEmpty ? "- " : (depth <= 0 ? "▹ " : "▿ "))
        if let label = name { out.append(label); out.append(": ") }
        head(value, mirror)
        var id: ObjectIdentifier? = nil
        let kind = _reflectKind(value)
        if kind == 2 { id = ObjectIdentifier(value as! AnyObject) } else if kind == 5 { id = ObjectIdentifier(value as! Any.Type) }
        if let one = id {
            if let before = seen[one] {
                out.append(" #" + String(before) + "\n")
                return
            }
            out.append(" #" + String(seen.count))
            seen[one] = seen.count
        }
        out.append("\n")
        if depth <= 0 { return }
        if let above = mirror.superclassMirror { over(above, indent + 2, depth - 1) }
        parts(all, indent, depth)
    }
    mutating func over(_ mirror: Mirror, _ indent: Int, _ depth: Int) {
        if left <= 0 { return }
        left -= 1
        let all = mirror.children
        out.append(String(repeating: " ", count: indent))
        out.append(all.isEmpty ? "- " : (depth <= 0 ? "▹ " : "▿ "))
        out.append("super: " + _typeName(mirror.subjectType, true) + "\n")
        if depth <= 0 { return }
        if let above = mirror.superclassMirror { over(above, indent + 2, depth - 1) }
        parts(all, indent, depth)
    }
    mutating func parts(_ all: Mirror.Children, _ indent: Int, _ depth: Int) {
        var i = 0
        for (label, child) in all {
            if left <= 0 {
                let rest = all.count - i
                out.append(String(repeating: " ", count: indent + 4))
                out.append("(" + String(rest) + (i > 0 ? " more" : "") + (rest == 1 ? " child)\n" : " children)\n"))
                return
            }
            show(child, label, indent + 2, depth - 1)
            i += 1
        }
    }
    mutating func head(_ value: Any, _ mirror: Mirror) {
        let n = mirror.children.count
        switch mirror.displayStyle {
        case .tuple: out.append(n == 1 ? "(1 element)" : "(" + String(n) + " elements)"); return
        case .collection: out.append(n == 1 ? "1 element" : String(n) + " elements"); return
        case .dictionary: out.append(n == 1 ? "1 key/value pair" : String(n) + " key/value pairs"); return
        case .set: out.append(n == 1 ? "1 member" : String(n) + " members"); return
        default: break
        }
        if _reflectKind(value) == 6 { _debugPrintAny(value, &out); return }
        if let one = value as? any CustomDebugStringConvertible { out.append(one.debugDescription); return }
        if let one = value as? any CustomStringConvertible { out.append(one.description); return }
        if let one = value as? any TextOutputStreamable { one.write(to: &out); return }
        switch mirror.displayStyle {
        case .struct, .class: out.append(_typeName(mirror.subjectType, true))
        case .enum: out.append(_typeName(mirror.subjectType, true) + (_reflectKind(value) == 3 ? "." + _reflectCase(value) : ""))
        default: _debugPrintAny(value, &out)
        }
    }
}

// ---- any value that can be a key ----

struct AnyHashable: Hashable, CustomStringConvertible, CustomDebugStringConvertible {
    let _box: _HashableBox
    init(_box: _HashableBox) { self._box = _box }
    init<H: Hashable>(_ base: H) {
        if H.self == AnyHashable.self {
            self = base as! AnyHashable
        } else if let own = base as? any _HasCustomAnyHashableRepresentation, let made = own._toCustomAnyHashable() {
            self = made
        } else {
            _box = _ConcreteHashable(base)
        }
    }
    var base: Any { return _box._any }
    static func == (a: AnyHashable, b: AnyHashable) -> Bool { return a._box._plain._equals(b._box._plain) }
    func hash(into hasher: inout Hasher) { _box._plain._hash(&hasher) }
    var description: String { return String(describing: base) }
    var debugDescription: String { return "AnyHashable(" + String(reflecting: base) + ")" }
}
class _HashableBox {
    var _any: Any { fatalError() }
    /// What it is compared by: 1, 1.0 and UInt8(1) are the same key.
    var _plain: _HashableBox { return self }
    func _equals(_ other: _HashableBox) -> Bool { fatalError() }
    func _hash(_ hasher: inout Hasher) { fatalError() }
    func _holds(_ other: _HashableBox) -> Bool { return false }
}
final class _ConcreteHashable<H: Hashable>: _HashableBox {
    let _value: H
    init(_ value: H) { _value = value }
    override var _any: Any { return _value }
    override var _plain: _HashableBox {
        if let of = _value as? any _HashesAsOther { return of._plainBox }
        return self
    }
    override func _equals(_ other: _HashableBox) -> Bool {
        if let same = other as? _ConcreteHashable<H> { return same._value == _value }
        if H.self is AnyObject.Type {
            // Objects of one class seen as this one and as one above it
            if let there = other._any as? H { return there == _value }
            return other._holds(self)
        }
        return false
    }
    override func _hash(_ hasher: inout Hasher) { _value.hash(into: &hasher) }
    override func _holds(_ other: _HashableBox) -> Bool {
        if let there = other._any as? H { return there == _value }
        return false
    }
}
protocol _HasCustomAnyHashableRepresentation { func _toCustomAnyHashable() -> AnyHashable? }

/// Values that are the same key as others of another type
protocol _HashesAsOther { var _plainBox: _HashableBox { get } }
extension _HashesAsOther where Self: FixedWidthInteger {
    var _plainBox: _HashableBox {
        if self < 0 {
            if let less = Int64(exactly: self) { return _ConcreteHashable(less) }
            return _ConcreteHashable(Int128(truncatingIfNeeded: self))
        }
        if let more = UInt64(exactly: self) { return _ConcreteHashable(more) }
        return _ConcreteHashable(UInt128(truncatingIfNeeded: self))
    }
}
extension Int: _HashesAsOther {}
extension Int8: _HashesAsOther {}
extension Int16: _HashesAsOther {}
extension Int32: _HashesAsOther {}
extension Int64: _HashesAsOther {}
extension Int128: _HashesAsOther {}
extension UInt: _HashesAsOther {}
extension UInt8: _HashesAsOther {}
extension UInt16: _HashesAsOther {}
extension UInt32: _HashesAsOther {}
extension UInt64: _HashesAsOther {}
extension UInt128: _HashesAsOther {}
func _boxOfReal(_ x: Double) -> _HashableBox {
    if x < 0, let whole = Int64(exactly: x) { return _ConcreteHashable(whole) }
    if let whole = UInt64(exactly: x) { return _ConcreteHashable(whole) }
    return _ConcreteHashable(x)
}
extension Double: _HashesAsOther { var _plainBox: _HashableBox { return _boxOfReal(self) } }
extension Float: _HashesAsOther { var _plainBox: _HashableBox { return _boxOfReal(Double(self)) } }
extension CGFloat: _HashesAsOther { var _plainBox: _HashableBox { return _boxOfReal(Double(self)) } }
extension Array: _HashesAsOther where Element: Hashable {
    var _plainBox: _HashableBox { return _ConcreteHashable(map { AnyHashable($0) }) }
}
extension Set: _HashesAsOther {
    var _plainBox: _HashableBox { return _ConcreteHashable(Set<AnyHashable>(map { AnyHashable($0) })) }
}
extension Dictionary: _HashesAsOther where Value: Hashable {
    var _plainBox: _HashableBox {
        var all: [AnyHashable: AnyHashable] = [:]
        for (key, value) in self { all[AnyHashable(key)] = AnyHashable(value) }
        return _ConcreteHashable(all)
    }
}
extension Optional: _HashesAsOther where Wrapped: Hashable {
    var _plainBox: _HashableBox {
        if let value = self { return AnyHashable(value)._box._plain }
        return _ConcreteHashable(self)
    }
}
