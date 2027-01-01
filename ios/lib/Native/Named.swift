// Methods and variables of an object by the names that Objective-C has for them.

@_native("rt.message") func _find(_ out: inout (AnyObject, Any?, Any?) -> Any?, _ object: AnyObject, _ name: String, _ what: Int) -> Bool

/// 0: the method of this name, 1: what reads the variable of this name, 2: what writes it
public func _message(_ object: AnyObject, _ name: String, _ what: Int) -> ((AnyObject, Any?, Any?) -> Any?)? {
    var found: (AnyObject, Any?, Any?) -> Any? = { _, _, _ in nil }
    return _find(&found, object, name, what) ? found : nil
}

@_native("rt.message_holder") func _holder(_ object: AnyObject, _ name: String) -> Int
/// The class that has the method of this name, the object's own or one above it
public func _messageHolder(_ object: AnyObject, _ name: String) -> Any.Type? {
    let found = _holder(object, name)
    return found == 0 ? nil : unsafeBitCast(found, to: Any.Type.self)
}
