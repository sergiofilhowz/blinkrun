// A function that takes one goes before one that takes any number of them.
struct A<R> { var n: Int }
func f(_ a: Int) -> String { "one" }
func f(_ a: Int...) -> String { "many" }
func g(_ a: A<Int>) -> String { "one" }
func g(_ a: A<Int>...) -> String { "many" }
func g(_ a: [A<Int>]) -> String { "list" }
func h<T>(_ a: T) -> String { "one" }
func h<T>(_ a: T...) -> String { "many" }
print(f(1), f(), f(1, 2), g(A(n: 1)), g([A(n: 1)]), g(A(n: 1), A(n: 2)), h(3), h(3, 4))

protocol Asks { associatedtype R; var log: [String] { get set } }
extension Asks {
    private func with(_ a: A<R>) -> Self { var c = self; c.log.append("\(a.n)"); return c }
    func with(_ a: A<R>...) -> Self { with(a) }
    func with(_ a: [A<R>]) -> Self { a.reduce(self) { all, one in all.with(one) } }
}
struct Q<R>: Asks { var log: [String] = [] }
print(Q<Int>().with(A(n: 1), A(n: 2)).log, Q<Int>().with([A(n: 3)]).log)
