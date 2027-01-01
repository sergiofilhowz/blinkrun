final class A { var n = 0; func go(_ f: @autoclosure () -> () -> Void) { f()() }
    func keep(_ f: @autoclosure @escaping () -> () -> Void) -> () -> Void { { f()() } }
    func a() { go { [weak self] in self?.n += 1 }; go({ self.n += 10 }); let x = 100; go { [x, me = self] in me.n += x } }
    func b() -> () -> Void { var k = 0; let f = keep { [weak self] in k += 1; self?.n += k }; f(); f(); return f }
    func c(_ h: (() -> Int)?) -> Int { let g = h ?? { [weak self] in self?.n ?? -1 }; return g() } }
let a = A(); a.a(); print(a.n); let f = a.b(); print(a.n); f(); print(a.n); print(a.c(nil), a.c { 3 })
