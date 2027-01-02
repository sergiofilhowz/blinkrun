// A function that is lent is called, or lent on, and isn't kept
func keep(_ f: @escaping () -> Void) {}
func use(_ f: () -> Void) { f() }
func maybe(_ f: (() -> Void)?) { f?() }
func same<T>(_ t: T) -> T { t }
func any(_ a: Any) {}
struct Box { var f: () -> Void }
enum One { case of(() -> Void) }
var late: () -> Void = {}
func all(_ f: () -> Void, g: @escaping () -> Void, h: @autoclosure () -> Int) -> () -> Void {
    f()
    use(f)
    use { f() }
    keep(g)
    late = g
    _ = h()
    keep(f) // refused: passing non-escaping parameter 'f' to function expecting an '@escaping' closure
    maybe(f) // refused: passing non-escaping parameter 'f' to function expecting an '@escaping' closure
    late = f // refused: assigning non-escaping parameter 'f' to an '@escaping' closure
    _ = same(f) // refused: converting non-escaping parameter 'f' to generic parameter 'T' may allow it to escape
    any(f) // refused: converting non-escaping value to 'Any' may allow it to escape
    _ = Box(f: f) // refused: passing non-escaping parameter 'f' to function expecting an '@escaping' closure
    _ = One.of(f) // refused: passing non-escaping parameter 'f' to function expecting an '@escaping' closure
    _ = [f] // refused: using non-escaping parameter 'f' in a context expecting an '@escaping' closure
    withoutActuallyEscaping(f) { keep($0) }
    let own = f
    own()
    if h() > 1 { return g }
    return f // refused: using non-escaping parameter 'f' in a context expecting an '@escaping' closure
}
func alone(_ f: () -> Void) -> () -> Void {
    f // refused: using non-escaping parameter 'f' in a context expecting an '@escaping' closure
}
struct Pair {
    let f: () -> Void, n: Int
    init(_ f: () -> Void, _ n: Int) {
        (self.f, self.n) = (f, n) // refused: assigning non-escaping parameter 'f' to an '@escaping' closure
    }
}
