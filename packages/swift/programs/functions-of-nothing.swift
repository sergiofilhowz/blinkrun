// Functions that take nothing, given for those of `Void`
func g() -> Int { print("g"); return 1 }
func h() { print("h") }
func take<T, U>(_ x: T, _ f: (T) -> U) -> U { f(x) }
func esc<T>(_ x: T, _ f: @escaping (T) -> Void) -> () -> Void { { f(x) } }
struct I7 { var a = 1; func m() { print("m") }; static func s() -> String { "s" } }
print([(), ()].map(g))
[(), ()].forEach(h)
print(take((), g)); take((), h); take((), I7().m); print(take((), I7.s), take((), I7.init))
esc((), h)()
esc((), I7().m)()
