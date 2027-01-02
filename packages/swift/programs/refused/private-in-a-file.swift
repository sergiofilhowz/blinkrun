// In its own file a `private` member is for its type, what is in it and its extensions
class A {
    private var x = 1
    private func f() {}
    private static let s = 1
    fileprivate var y = 2
    private enum In { case a }
    private subscript(i: Int) -> Int { i }
    private(set) var r = 2
    init() {}
    struct Inner { func g(a: A) { a.f(); _ = a.x; _ = In.a; _ = A.s } }
}
private class Own { private init() {}; static let one = Own(); class In { let other = Own() } }
struct Kept { var wrappedValue: Int }
@propertyWrapper struct Wrap { var wrappedValue: Int }
struct W { @Wrap var a = 1; func own() { print(_a) } }
extension A { func more() { f(); x += 1; _ = self[2]; r = 3; let _: In = .a }; private func late() {} }
extension A.Inner { func h(a: A) { a.f(); a.late() } }
class B {
    func g(a: A) {
        _ = a.x // refused: 'x' is inaccessible due to 'private' protection level
        a.f() // refused: 'f' is inaccessible due to 'private' protection level
        _ = A.s // refused: 's' is inaccessible due to 'private' protection level
        _ = a[1] // refused: 'subscript' is inaccessible due to 'private' protection level
        a.y += a.r
        a.r = 3 // refused: cannot assign to property: 'r' setter is inaccessible
        a.late() // refused: 'late' is inaccessible due to 'private' protection level
        let _: A.In? = nil // refused: 'In' is inaccessible due to 'private' protection level
        _ = [a].map(\.x) // refused: 'x' is inaccessible due to 'private' protection level
    }
}
class C: A { func g() { f() } } // refused: 'f' is inaccessible due to 'private' protection level
func g() { _ = Own() } // refused: 'Own' initializer is inaccessible due to 'private' protection level
func h(w: W) { print(w.a, w._a) } // refused: '_a' is inaccessible due to 'private' protection level
// Another one of that name is meant.
protocol P {}
extension P { func n() -> Int { 1 } }
struct Q: P { private func n() -> String { "a" } }
func i(q: Q) -> Int { q.n() }
private extension A { func all() {}; var every: Int { 1 } }
func j(a: A) { a.all(); _ = a.every }
func late() {}
class D: A { func g() { late(); A().more() } }
