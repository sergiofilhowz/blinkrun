// What is hung onto an object from outside, under the address of a variable: how an extension keeps a value of its own.

public enum objc_AssociationPolicy: UInt, Sendable {
    case OBJC_ASSOCIATION_ASSIGN = 0, OBJC_ASSOCIATION_RETAIN_NONATOMIC = 1, OBJC_ASSOCIATION_COPY_NONATOMIC = 3
    case OBJC_ASSOCIATION_RETAIN = 0o1401, OBJC_ASSOCIATION_COPY = 0o1403
}
/// The object itself has them (`NSObject.associated`), so they go when it goes, after its own `deinit`.
struct Associated {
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
private let associations = NSLock()
/// An object of Swift's own has no place for them: who holds them in its place goes with it.
private final class Held: NSObject { }
nonisolated(unsafe) private var besides = NSMapTable<AnyObject, Held>.weakToStrongObjects()
private func holder(_ object: Any) -> NSObject {
    if let object = object as? NSObject { return object }
    guard type(of: object) is AnyClass else { unready("what is associated with a \(type(of: object)), which is no object") }
    let object = object as AnyObject
    associations.lock()
    defer { associations.unlock() }
    if let held = besides.object(forKey: object) { return held }
    let held = Held()
    besides.setObject(held, forKey: object)
    return held
}

public func objc_setAssociatedObject(_ object: Any, _ key: UnsafeRawPointer, _ value: Any?, _ policy: objc_AssociationPolicy) {
    let to = holder(object), new = value.map { Associated($0, policy) }
    associations.lock()
    let old = to.associated?[key]
    if let new { to.associated = to.associated ?? [:]; to.associated![key] = new } else { to.associated?[key] = nil }
    associations.unlock()
    // What was there goes here, when others can ask again: its `deinit` may do so itself.
    withExtendedLifetime(old) {}
}
public func objc_getAssociatedObject(_ object: Any, _ key: UnsafeRawPointer) -> Any? {
    let of = holder(object)
    associations.lock()
    defer { associations.unlock() }
    return of.associated?[key]?.value
}
public func objc_removeAssociatedObjects(_ object: Any) {
    let of = holder(object)
    associations.lock()
    let old = of.associated
    of.associated = nil
    associations.unlock()
    withExtendedLifetime(old) {}
}
