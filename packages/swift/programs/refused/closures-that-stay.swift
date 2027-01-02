// What a closure that stays can't take with it. (Apple's says so once all types are right.)
func keep(_ f: @escaping () -> Void) {}
func use(_ f: () -> Void) { f() }
func lazily(_ f: @autoclosure @escaping () -> Int) {}
func now(_ f: @autoclosure () -> Int) { _ = f() }
var late: () -> Void = {}
func all(x: inout Int, f: () -> Void, yes: Bool) {
    use { x += 1; f() }
    now(x)
    keep { [x] in print(x) }
    keep { x += 1 } // refused: escaping closure captures 'inout' parameter 'x'
    keep { f() } // refused: escaping closure captures non-escaping parameter 'f'
    lazily(x) // refused: escaping autoclosure captures 'inout' parameter 'x'
    late = { print(x) } // refused: escaping closure captures 'inout' parameter 'x'
    keep { use { x += 1 } } // refused: escaping closure captures 'inout' parameter 'x'
    keep(yes ? { x += 1 } : {}) // refused: escaping closure captures 'inout' parameter 'x'
    let once = { x += 1 }
    once()
    let twice = { x += 1 } // refused: escaping closure captures 'inout' parameter 'x'
    keep(twice)
    let _ = { x += 1 }
    func more() { x += 1 }
    more()
    use(more)
    keep(more) // refused: escaping local function captures 'inout' parameter 'x'
    keep { more() } // refused: escaping closure captures 'inout' parameter 'x'
    var y = x
    keep { y += 1 }
}
struct Value {
    var x = 1
    mutating func grow() {
        use { x += 1 }
        keep { self.x += 1 } // refused: escaping closure captures mutating 'self' parameter
        keep { [self] in print(x) }
    }
    var double: Int {
        get { keep { print(x) }; return 1 }
        set { keep { x = 2 } } // refused: escaping closure captures mutating 'self' parameter
    }
    init() { keep { print(1) } }
}
