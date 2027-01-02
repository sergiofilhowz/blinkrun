// What is hung onto an object from outside, under the address of a variable: how an extension keeps a value of its own. It is kept
// until the object ends, when all that was the object's own has been let go of already.

@_foreign public enum objc_AssociationPolicy: UInt, Sendable {
    case OBJC_ASSOCIATION_ASSIGN = 0, OBJC_ASSOCIATION_RETAIN_NONATOMIC = 1, OBJC_ASSOCIATION_COPY_NONATOMIC = 3
    case OBJC_ASSOCIATION_RETAIN = 0o1401, OBJC_ASSOCIATION_COPY = 0o1403
}
private struct Associated {
    private var kept: Any?
    private weak var loose: AnyObject?
    init(_ value: Any, _ policy: objc_AssociationPolicy) {
        switch policy {
        // Nobody holds it. On an iPhone who reads it after its end reads what isn't there; here it's nil.
        case .OBJC_ASSOCIATION_ASSIGN: if type(of: value) is AnyClass { loose = value as AnyObject } else { kept = value }
        case .OBJC_ASSOCIATION_COPY, .OBJC_ASSOCIATION_COPY_NONATOMIC: kept = (value as? NSCopying)?.copy(with: nil) ?? value
        default: kept = value
        }
    }
    var value: Any? { kept ?? loose }
}
private enum Associations {
    static let lock = NSLock()
    nonisolated(unsafe) static var all: [Int: [UnsafeRawPointer: Associated]] = [:]
    static let begun: Void = _native_at_ends { at in Associations.end(at) }
    // The word of an object that says how many know of it, and in its first bit that something is hung onto it
    static func mark(_ at: Int, _ on: Bool) {
        let word = UnsafeMutablePointer<UInt32>(bitPattern: at + 12)!
        word.pointee = on ? word.pointee | 0x8000_0000 : word.pointee & 0x7FFF_FFFF
    }
    // What was there goes when others can ask again: its `deinit` may do so itself.
    static func end(_ at: Int) {
        lock.lock()
        let held = all.removeValue(forKey: at)
        if held != nil { mark(at, false) }
        lock.unlock()
        withExtendedLifetime(held) {}
    }
}
private func place(_ object: Any) -> Int {
    let object = solid(object)
    guard type(of: object) is AnyClass else { unready("what is associated with a \(type(of: object)), which is no object") }
    return Int(bitPattern: Unmanaged.passUnretained(object as AnyObject).toOpaque())
}

public func objc_setAssociatedObject(_ object: Any, _ key: UnsafeRawPointer, _ value: Any?, _ policy: objc_AssociationPolicy) {
    let at = place(object), new = value.map { Associated($0, policy) }
    _ = Associations.begun
    Associations.lock.lock()
    let old = Associations.all[at]?[key]
    if let new {
        if Associations.all[at] == nil { Associations.mark(at, true) }
        Associations.all[at, default: [:]][key] = new
    } else { Associations.all[at]?[key] = nil }
    Associations.lock.unlock()
    withExtendedLifetime(old) {}
}
public func objc_getAssociatedObject(_ object: Any, _ key: UnsafeRawPointer) -> Any? {
    let at = place(object)
    return Associations.lock.withLock { Associations.all[at]?[key]?.value }
}
public func objc_removeAssociatedObjects(_ object: Any) { Associations.end(place(object)) }
