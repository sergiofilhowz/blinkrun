// A closure that only says `Self` keeps the class of an object, and not the object.
class Kept {
    class var name: String { "Kept" }
    var keep: (() -> Void)?
    func here() -> () -> String { { Self.name } }
    func nested() -> () -> () -> String { { { Self.name } } }
    func both() -> () -> String { { Self.name + "\(ObjectIdentifier(self) == ObjectIdentifier(self))" } }
    func around() { keep = { print("kept", Self.name) } }
    func inner() -> () -> String { func f() -> String { Self.name }; return f }
    static func still() -> () -> String { { Self.name } }
    deinit { print("gone", type(of: self)) }
}
final class KeptOne: Kept { override class var name: String { "One" } }
class KeptTwo<T>: Kept { override class var name: String { "Two of \(T.self)" } ; func made() -> () -> Any.Type { { Self.self } } }
func sayLater(_ x: @autoclosure () -> String) { print(x()) }
extension Kept { func said() { sayLater(Self.name) } }
func closuresThatKeepClasses() {
    let a = KeptOne(); a.around(); a.keep!(); a.said()
    let f = KeptOne().here(), g = KeptTwo<Int>().nested(), h = KeptOne().inner(), i = KeptOne.still(), j = KeptTwo<String>().made()
    print(f(), g()(), h(), i(), j())
    let k = KeptOne().both()
    print("held"); print(k())
}
closuresThatKeepClasses()
