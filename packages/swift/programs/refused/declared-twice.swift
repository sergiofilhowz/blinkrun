// What is declared twice. A file's own is none of another file's business, and what differs by a
// type, a label or a place is not the same.
struct A { let a = 1 }
struct A { let b = 2 } // refused
func f(_ x: Int) -> Int { 1 }
func f(_ x: Int) -> Int { 2 } // refused
func f(_ x: Int) -> String { "" }
func f(x: Int) -> Int { 3 }
func f(_ x: inout Int) {}
func g<T>(_ t: T) {}
func g<T>(_ t: T) {} // refused
func g<T: Equatable>(_ t: T) {}
func g<T>(_ t: T) where T: Hashable {}
func h() {}
func h() async {}
typealias Name = Int
enum Name {} // refused
final class C {
    var x = 1
    static var x = 2
    var x: String { "" } // refused
    func go(_ a: Int, _ b: Int) {}
    func go(_ a: Int, _ c: Int) {} // refused
    static func go(_ a: Int, _ b: Int) {}
    init(a: Int) {}
    init(b: Int) {}
    init(a: Int) {} // refused
    subscript(_ i: Int) -> Int { i }
    subscript(_ i: Int) -> Int { i } // refused
    subscript(_ i: String) -> Int { 0 }
    struct In {}
    enum In {} // refused
}
extension C {
    func late() {}
}
extension C {
    func late() {} // refused
}
extension Array where Element == Int { func all() -> Int { 0 } }
extension Array where Element == String { func all() -> Int { 1 } }
protocol P { func ask() }
extension P { func ask() {} }
extension P where Self == Int { func ask() {} }
extension Int: P {}
@propertyWrapper struct Box { var wrappedValue = 0 }
struct Many {
    @Box var a = 1, b = 2 // refused
    @Box var c = 3
    @MainActor var d = 1, e = 2
}
struct Marked {
    func send(_ e: Any & Sendable) {}
    func send(_ e: Any) {}
    func act(_ f: @Sendable () -> Void) {}
    func act(_ f: () -> Void) {}
    func main(_ f: @MainActor () -> Void) {}
    func main(_ f: () -> Void) {}
    func own(_ f: consuming String) {}
    func own(_ f: String) {}
    func give(_ f: sending String) {}
    func give(_ f: String) {}
    func later(_ f: @autoclosure () -> Int) {}
    func later(_ f: () -> Int) {}
    func sure(_ f: String!) {}
    func sure(_ f: String?) {} // refused
}
// What another module has may be declared again.
extension Int { public var description: String { "mine" }; init() { self = 7 } }
extension Array { var isEmpty: Bool { true } }
