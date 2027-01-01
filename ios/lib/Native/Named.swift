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

@_native("rt.class_named") func _named(_ name: String) -> Int
/// The class of this name: `Module.Name`, what `@objc(Name)` says, or one of Apple's in what the program has
public func _classNamed(_ name: String) -> AnyClass? {
    let found = _named(name)
    return found == 0 ? nil : unsafeBitCast(found, to: Any.Type.self) as? AnyClass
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
