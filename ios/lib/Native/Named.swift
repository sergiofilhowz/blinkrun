// Methods and variables of an object by the names that Objective-C has for them.

@_native("rt.message") func _find(_ out: inout (AnyObject, Any?, Any?) -> Any?, _ object: AnyObject, _ name: String, _ what: Int) -> Bool

/// 0: the method of this name, 1: what reads the variable of this name, 2: what writes it
public func _message(_ object: AnyObject, _ name: String, _ what: Int) -> ((AnyObject, Any?, Any?) -> Any?)? {
    var found: (AnyObject, Any?, Any?) -> Any? = { _, _, _ in nil }
    return _find(&found, object, name, what) ? found : nil
}

@_native("rt.message") func _find3(_ out: inout (AnyObject, Any?, Any?, Any?) -> Any?, _ object: AnyObject, _ name: String, _ what: Int) -> Bool
/// The method of this name, of three arguments
public func _message3(_ object: AnyObject, _ name: String) -> ((AnyObject, Any?, Any?, Any?) -> Any?)? {
    var found: (AnyObject, Any?, Any?, Any?) -> Any? = { _, _, _, _ in nil }
    return _find3(&found, object, name, 3) ? found : nil
}

@_native("rt.message") func _findTrying(_ out: inout (AnyObject, Any?, Any?) throws -> Any?, _ object: AnyObject, _ name: String, _ what: Int) -> Bool
/// The method of this name, which may throw: `save:error:` is a `save(_:) throws`.
public func _messageTrying(_ object: AnyObject, _ name: String) -> ((AnyObject, Any?, Any?) throws -> Any?)? {
    var found: (AnyObject, Any?, Any?) throws -> Any? = { _, _, _ in nil }
    return _findTrying(&found, object, name, 4) ? found : nil
}

@_native("rt.message") func _findOfClass(_ out: inout (AnyClass, Any?, Any?) -> Any?, _ type: Int, _ name: String, _ what: Int) -> Bool
/// What a class itself has of this name: a method, `class func` or `static func`, or a variable to read
public func _classMessage(_ type: AnyClass, _ name: String) -> ((AnyClass, Any?, Any?) -> Any?)? {
    var found: (AnyClass, Any?, Any?) -> Any? = { _, _, _ in nil }
    return _findOfClass(&found, unsafeBitCast(type, to: Int.self), name, 5) || _findOfClass(&found, unsafeBitCast(type, to: Int.self), name, 7) ? found : nil
}

@_native("rt.message") func _findOfObjects(_ out: inout (AnyObject, Any?, Any?) -> Any?, _ type: Int, _ name: String, _ what: Int) -> Bool
/// Whether the objects of a class have a method of this name
public func _answers(_ type: AnyClass, _ name: String) -> Bool {
    var found: (AnyObject, Any?, Any?) -> Any? = { _, _, _ in nil }
    return _findOfObjects(&found, unsafeBitCast(type, to: Int.self), name, 6)
}

@_native("rt.message_holder") func _holder(_ object: AnyObject, _ name: String) -> Int
/// The class that has the method of this name, the object's own or one above it
public func _messageHolder(_ object: AnyObject, _ name: String) -> Any.Type? {
    let found = _holder(object, name)
    return found == 0 ? nil : unsafeBitCast(found, to: Any.Type.self)
}

@_native("rt.written_name") func _writtenName(_ object: AnyObject, _ i: Int) -> String
/// The variables that the files of an app, its extensions of our classes too, let Objective-C write in an object of this kind
public func _written(_ object: AnyObject) -> [String] {
    var all: [String] = []
    while true { let n = _writtenName(object, all.count); if n.isEmpty { return all }; all.append(n) }
}

/// Where a function of the program is, by the symbol that Apple's compiler would give it: 0 if there is none, 1 if that can't be told.
@_native("rt.symbol") public func _symbol(_ name: String) -> Int

/// The functions being called, the last one first, a line of each: module, function, address and how far into it
@_native("rt.calls") public func _calls() -> String

/// The protocol of this name that Objective-C knows, as `any P`
public func _protocolNamed(_ name: String) -> Any.Type? {
    let found = _named("P:" + name)
    return found == 0 ? nil : unsafeBitCast(found, to: Any.Type.self)
}

@_native("rt.class_named") func _named(_ name: String) -> Int
/// The class of this name: `Module.Name`, what `@objc(Name)` says, or one of Apple's in what the program has. One that is inside of another
/// type goes by what `_nameInside` says.
public func _classNamed(_ name: String) -> AnyClass? {
    var name = name
    if name.hasPrefix("_Tt") {
        guard let path = _path(name.utf8.dropFirst(3)) else { return nil }
        name = path
    } else if name.utf8.lazy.filter({ $0 == 46 }).count > 1 {
        return nil
    }
    let found = _named(name)
    return found == 0 ? nil : unsafeBitCast(found, to: Any.Type.self) as? AnyClass
}
/// `_TtCV4main3Box4Lid` of the class `main.Box.Lid` in a struct, as the runtime of Objective-C knows it: what each is, the innermost first,
/// then their names. What is of a module itself, generic or private stays as it is.
public func _nameInside(_ name: String) -> String {
    let path = name.split(separator: ".")
    if path.count < 3 || name.utf8.contains(where: { $0 == 60 || $0 == 40 }) { return name }
    var kinds = "", names = "\(path[0].utf8.count)\(path[0])", at = String(path[0])
    for one in path.dropFirst() {
        at += "." + one
        names += "\(one.utf8.count)\(one)"
        if _named(at) != 0 { kinds = "C" + kinds } else if _named("V:" + at) != 0 { kinds = "V" + kinds } else if _named("O:" + at) != 0 { kinds = "O" + kinds } else { return name }
    }
    return "_Tt" + kinds + names
}
private func _path(_ text: Substring.UTF8View) -> String? {
    let kinds = text.prefix { $0 == 67 || $0 == 86 || $0 == 79 }
    var left = text.dropFirst(kinds.count), path: [String] = []
    while !left.isEmpty {
        let digits = left.prefix { $0 >= 48 && $0 <= 57 }
        guard let n = Int(String(Substring(digits))), n > 0, left.count - digits.count >= n else { return nil }
        left = left.dropFirst(digits.count)
        path.append(String(Substring(left.prefix(n))))
        left = left.dropFirst(n)
    }
    return kinds.first == 67 && path.count == kinds.count + 1 ? path.joined(separator: ".") : nil
}

@_native("rt.opener") func _open(_ out: inout (Any, AnyObject) -> Any?, _ type: Any.Type, _ module: String, _ name: String) -> Bool
/// What calls a function that is only known as a value of this type: of `name` and the number of its parameters, `name0`, `name1`…, the one
/// that is generic over their types and then the result's. Nil where the type is no function's, or nobody has written one for so many.
public func _opener(_ type: Any.Type, _ module: String, _ name: String) -> ((Any, AnyObject) -> Any?)? {
    var found: (Any, AnyObject) -> Any? = { _, _ in nil }
    return _open(&found, type, module, name) ? found : nil
}

/// The line that called, of the program's own files: `App/Tests.swift:12:9`, or "".
@_native("rt.where") public func _callerLine() -> String
/// The line of the last `throw`, by the nearest function there that is the program's own. Only a program with tests in it keeps it, until it is asked for.
@_native("rt.thrown_at") public func _thrownLine() -> String

@_native("rt.export_name") func _exportName(_ type: Any.Type, _ i: Int) -> String
@_native("rt.exported") func _exported(_ type: Any.Type, _ i: Int) -> Any
/// What a class has of its own of what its protocols under `JSExport` ask for: what it is with its name in Objective-C, and what calls it
/// (see packages/swift/src/run/exports.kova).
public func _exports(_ type: Any.Type) -> [(String, Any)] {
    var all: [(String, Any)] = []
    while true {
        let text = _exportName(type, all.count)
        if text.isEmpty { return all }
        all.append((text, _exported(type, all.count)))
    }
}
