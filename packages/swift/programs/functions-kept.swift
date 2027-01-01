// Functions inside of functions that a closure keeps, and that keep themselves
class Undo { var all: [() -> Void] = []; func keep(_ h: @escaping () -> Void) { all.append(h) }; func run() { all.popLast()?() } }
do { let u = 1; func show(_ n: Int) { print(n, u) }; show(1) }
do {
    final class Box { var v = 0; deinit { print("box ends") } }
    let u = Undo(), box = Box()
    func set(_ n: Int) { let old = box.v; u.keep { set(old) }; box.v = n }
    for n in 1...3 { set(n) }
    while box.v != 0 { print(box.v); u.run(); _ = u.all.popLast() }
    print(box.v, u.all.count)
}
func steps() -> (up: () -> Int, down: () -> Int) {
    var at = 0
    func move(_ by: Int) -> Int { at += by; return at }
    func up() -> Int { move(2) }
    return (up, { move(-1) })
}
let (up, down) = steps()
print(up(), up(), down(), up())
func fib() -> (Int) -> Int { var known = [0: 0, 1: 1]; func f(_ n: Int) -> Int { if let k = known[n] { return k }; let v = f(n - 1) + f(n - 2); known[n] = v; return v }; return f }
print(fib()(60))
var later: (() -> Void)?
func chain() { let b = 7; func next(_ n: Int) { print(b, n); later = { next(n + 1) } }; next(3) }
chain(); later!(); later!(); later = nil
if true { var n = 0; func add() { n += 1 }; [1, 2, 3].forEach { _ in add() }; print(n) }
