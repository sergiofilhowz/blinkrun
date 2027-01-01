// Of two that a generic function may call, the one whose types conform to more
protocol Unboxed { static func from(_ n: Int) -> Self? }
protocol Coding { init(n: Int) }
struct Plain: Coding { var n: Int }
struct Boxed: Coding, Unboxed { var n: Int; static func from(_ n: Int) -> Boxed? { Boxed(n: n * 2) } }
struct Unboxer {
    func unbox<T: Coding>(_ n: Int) -> T { T(n: n) }
    func unbox<T: Coding & Unboxed>(_ n: Int) -> T { T.from(n)! }
    func unbox<T: Coding>(_ n: Int?) -> T? { guard let n else { return nil }; return unbox(n) as T }
}
protocol Stored { associatedtype Held; func put(_ h: Held) -> String; func put<T: Coding>(_ t: T) -> String }
struct Store: Stored {
    func put(_ h: Int) -> String { "int" }
    func put<T: Coding>(_ t: T) -> String { "coding" }
    func put<T: Coding & Unboxed>(_ t: T) -> String { "both" }
}
func through<S: Stored>(_ s: S) -> String { s.put(Boxed(n: 1)) }
func askingMore() {
    let u = Unboxer()
    let a: Plain = u.unbox(1), b: Boxed = u.unbox(1), c: Plain? = u.unbox(nil)
    print(a, b, c as Any, Store().put(Plain(n: 1)), Store().put(Boxed(n: 1)), through(Store()))
}
askingMore()
