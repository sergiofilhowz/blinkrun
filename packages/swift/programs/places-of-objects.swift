// Where a method of Objective-C puts an object that it gives back besides its result: a type of its own, made from any place.
import Foundation

class Keeper: NSObject {
    func take(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, _ error: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool {
        guard let out = out else { error?.pointee = "no place"; return false }
        out.pointee = NSNumber(value: 7)
        return true
    }
}
let keeper = Keeper()
var object: AnyObject?
var said: NSString?
print(keeper.take(&object, nil), object as? Int ?? -1)
print(keeper.take(nil, &said), said ?? "nothing")
print(keeper.take(nil, nil))

// A place for some type of its own, seen as one for any object
func typed<T>(_ type: T.Type) -> T? {
    let place = UnsafeMutablePointer<T>.allocate(capacity: 1)
    defer { place.deallocate() }
    let seen: AutoreleasingUnsafeMutablePointer<AnyObject?> = AutoreleasingUnsafeMutablePointer<AnyObject?>.init(place)
    guard keeper.take(seen, nil) else { return nil }
    return seen.pointee as? T
}
print(typed(NSNumber.self) ?? 0)
let none: UnsafeMutablePointer<Int>? = nil
print(AutoreleasingUnsafeMutablePointer<AnyObject?>(none) == nil, MemoryLayout<AutoreleasingUnsafeMutablePointer<AnyObject?>>.size)
