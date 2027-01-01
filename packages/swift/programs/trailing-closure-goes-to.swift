func two(a: ((Int) -> Void)? = nil, b: (Int) -> Void = { _ in }) { a?(1); b(2) }
two { print("got", $0) }
func req(a: ((Int) -> Void)? = nil, b: (Int) -> Void) { a?(1); b(2) }
req { print("req", $0) }
func first(a: (Int) -> Void, b: ((Int) -> Void)? = nil) { a(1); b?(2) }
first { print("first", $0) }
func mid(a: () -> Void = {}, n: Int = 3, b: () -> Void = {}) { a(); print(n); b() }
mid { print("mid") }
mid(n: 4) { print("mid4") }
func three(a: () -> Void = { print("a") }, b: () -> Void = { print("b") }, c: () -> Void = { print("c") }) { a(); b(); c() }
three { print("x") }
three { print("x") } b: { print("y") }
three { print("x") } c: { print("y") }
struct S { let f: (() -> Void)?; let g: () -> Void; init(f: (() -> Void)? = nil, g: @escaping () -> Void = { print("dg") }) { self.f = f; self.g = g }; func go() { f?(); g() } }
S { print("s") }.go()
func var1(_ xs: Int..., f: () -> Void = { print("df") }, g: (() -> Void)? = nil) { print(xs); f(); g?() }
var1(1, 2) { print("v") }
func ty(a: (Int) -> Int = { $0 }, b: (String) -> Void = { _ in print("db") }) { print(a(5)); b("s") }
ty { $0 + 1 }
ty { print($0.count) }
