// An override that gives a value where the one it stands for gives an optional, or takes an optional for a value: who knows only the class above gets what that one says.
class A { func f() -> Int? { nil }; var q: String? { nil }; func k(_ s: String) { print("A") }; func j(_ n: Int, _ m: inout Int) -> A? { nil }; subscript(i: Int) -> Int? { nil }; class func s() -> Int? { nil }; func t() throws -> Int? { nil }; func p(_ f: (Int) -> Void) {}; var v: (A?, Int?) { (nil, nil) } ; func w() async -> String? { nil }; func g<T>(_ t: T) -> T? { nil } }
class B: A { override func f() -> Int { 5 }; override var q: String { "q" }; override func k(_ s: String?) { print("B", s ?? "nil") }; override func j(_ n: Int?, _ m: inout Int) -> B { m += n ?? 0; return self }; override subscript(i: Int) -> Int { i * 2 }; override class func s() -> Int { 3 }; override func t() -> Int { 4 }; override var v: (A?, Int?) { (self, 1) }; override func w() async -> String { "w" }; override func g<T>(_ t: T) -> T { t } }
class C: B { override func f() -> Int { super.f() + 1 }; override var q: String { super.q + "c" } }
for a in [A(), B(), C()] as [A] {
    var m = 1
    a.k("x")
    let j = a.j(4, &m) != nil
    print(a.f() as Any, a.q as Any, j, m, a[4] as Any, (try? a.t()) as Any, a.v.1 as Any, await a.w() as Any, a.g("t") as Any, type(of: a).s() as Any)
}
