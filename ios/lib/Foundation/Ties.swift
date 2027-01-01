// What a program ties to an object by a key of its own: it is kept until the object ends, when all that was the object's own has
// been let go of already.

@_foreign public enum objc_AssociationPolicy: UInt, Sendable {
    case OBJC_ASSOCIATION_ASSIGN = 0, OBJC_ASSOCIATION_RETAIN_NONATOMIC = 1, OBJC_ASSOCIATION_COPY_NONATOMIC = 3, OBJC_ASSOCIATION_RETAIN = 0x301, OBJC_ASSOCIATION_COPY = 0x303
}
private struct Lent { unowned let object: AnyObject }
private enum Ties {
    static var all: [Int: [UnsafeRawPointer: Any]] = [:]
    static let begun: Void = _native_at_ends { at in Ties.end(at) }
    // The word of an object that says how many know of it, and in its first bit that something is tied to it
    static func mark(_ at: Int, _ on: Bool) {
        let word = UnsafeMutablePointer<UInt32>(bitPattern: at + 12)!
        word.pointee = on ? word.pointee | 0x8000_0000 : word.pointee & 0x7FFF_FFFF
    }
    static func end(_ at: Int) {
        let held = all.removeValue(forKey: at)
        mark(at, false)
        withExtendedLifetime(held) {}
    }
}
private func place(_ object: Any) -> Int { Int(bitPattern: Unmanaged.passUnretained(object as AnyObject).toOpaque()) }

public func objc_setAssociatedObject(_ object: Any, _ key: UnsafeRawPointer, _ value: Any?, _ policy: objc_AssociationPolicy) {
    let at = place(object)
    guard let value else {
        Ties.all[at]?[key] = nil
        return
    }
    _ = Ties.begun
    let kept: Any
    switch policy {
    case .OBJC_ASSOCIATION_ASSIGN: kept = Lent(object: value as AnyObject)
    case .OBJC_ASSOCIATION_COPY, .OBJC_ASSOCIATION_COPY_NONATOMIC: kept = (value as? any NSCopying)?.copy() ?? value
    default: kept = value
    }
    if Ties.all[at] == nil { Ties.mark(at, true) }
    Ties.all[at, default: [:]][key] = kept
}
public func objc_getAssociatedObject(_ object: Any, _ key: UnsafeRawPointer) -> Any? {
    let kept = Ties.all[place(object)]?[key]
    return (kept as? Lent)?.object ?? kept
}
public func objc_removeAssociatedObjects(_ object: Any) {
    let at = place(object)
    if Ties.all[at] != nil { Ties.end(at) }
}
