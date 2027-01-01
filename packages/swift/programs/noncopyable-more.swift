// What isn't copied in the harder places: parts, ways that meet, what fails to be made, generics
struct One: ~Copyable {
    var n: Int
    init(_ n: Int) { self.n = n }
    deinit { print("gone", n) }
}
struct Failed: Error {}
func take(_ one: consuming One) { print("took", one.n) }
func part(_ name: String, _ body: () throws -> Void) { print("-", name); do { try body() } catch { print("threw", error) } }

struct Empty: ~Copyable { deinit { print("empty gone") } }
part("empty") { let e = Empty(); _ = e; print(MemoryLayout<Empty>.size, MemoryLayout<One>.size); let f = Empty(); _ = consume f; print("end") }

struct Big: ~Copyable { var a = 1, b = 2, c = 3, d = 4, e = 5, name = "big"; var one: One; deinit { print("big gone", a + b + c + d + e, name) } }
func grow(_ b: inout Big) { b.a += 10; b.one = One(b.one.n + 1) }
func eat(_ b: consuming Big) { b.name += "!"; print("eat", b.name) }
part("big") { var b = Big(one: One(200)); grow(&b); print(b.a, b.one.n); eat(b); print("end") }

struct Pair: ~Copyable { var a: One, b: One }
part("a part of it") { let p = Pair(a: One(210), b: One(211)); take(p.a); print("rest") }
part("both parts") { let p = Pair(a: One(212), b: One(213)); take(p.b); take(p.a); print("rest") }
struct Opened: ~Copyable { var value: One, other: One; consuming func open() -> One { return value } }
part("opened") { let o = Opened(value: One(214), other: One(215)).open(); print("has", o.n) }

func ways(_ k: Int) {
    let a = One(220 + k), b = One(230 + k)
    if k == 0 { take(a) } else if k == 1 { take(b) } else { print("neither") }
    print("met")
}
part("ways") { for k in 0..<3 { ways(k) } }
func leaves(_ k: Int) { let a = One(240 + k); if k == 0 { take(a); return }; print("still", a.n); switch k { case 1: take(a); case 2: print("two"); default: return }; print("after") }
part("leaves") { for k in 0..<4 { leaves(k) } }
func stops(_ n: Int) { let a = One(250 + n); for i in 0..<3 { if i == n { take(a); break }; print("turn", i, a.n) }; print("out") }
part("stops") { stops(1) }
func refills() { var a = One(260); for i in 1...2 { take(a); a = One(260 + i) }; print("last", a.n) }
part("refills") { refills() }

part("later") { let a: One; if CommandLine.arguments.count > 100 { a = One(270) } else { a = One(271) }; print(a.n); var b: One; b = One(272); b = One(273); print(b.n) }

struct Made: ~Copyable {
    var a: One, b: One
    init(_ n: Int, fail: Int) throws {
        a = One(n)
        if fail == 1 { throw Failed() }
        b = One(n + 1)
    }
}
part("made") { let m = try Made(280, fail: 0); print(m.a.n, m.b.n) }
part("not made") { let m = try Made(290, fail: 1); print(m.a.n) }
struct Maybe: ~Copyable { var a: One; init?(_ n: Int) { if n < 0 { return nil }; a = One(n) } }
part("maybe") { if let m = Maybe(300) { print("there", m.a.n) }; if let m = Maybe(-1) { print("there", m.a.n) } else { print("nil") } }

final class Holder {
    var one: One, other: One? = One(310)
    let plain: String
    init(_ n: Int) { if n > 0 { one = One(n) } else { one = One(1) }; plain = "p" }
    init(failing n: Int) throws { one = One(n); if n > 0 { throw Failed() }; plain = "q" }
    deinit { print("holder gone", one.n) }
}
part("class") { let h = Holder(311); print(h.one.n); let o = h.other.take(); print(h.other == nil); if let o { print("took out", o.n) }; h.other = One(312) }
part("class that fails") { let h = try Holder(failing: 320); print(h.one.n) }

protocol Ends: ~Copyable { var id: Int { get }; consuming func end() -> Int; mutating func step() }
extension One: Ends { var id: Int { n }; consuming func end() -> Int { print("ending"); return n }; mutating func step() { n += 1 } }
func run<T: Ends & ~Copyable>(_ x: consuming T) -> Int { x.step(); print("id", x.id); return x.end() }
func look<T: Ends & ~Copyable>(_ x: borrowing T) -> Int { x.id * 2 }
part("protocol") { let a = One(330); print(look(a)); print(run(a)); print("end") }

struct Box<T: ~Copyable>: ~Copyable { private var value: T; init(_ value: consuming T) { self.value = value }; consuming func open() -> T { return value }; func with<R>(_ f: (borrowing T) -> R) -> R { f(value) }; mutating func swapped(_ new: consuming T) -> T { let old = value; self = Box(new); return old } }
part("box") { var b = Box(One(340)); print(b.with { $0.n }); let old = b.swapped(One(341)); print("old", old.n); let o = b.open(); print("open", o.n) }

enum State: ~Copyable { case idle, busy(One), pair(One, One); mutating func next() { switch consume self { case .idle: self = .busy(One(350)); case .busy(let o): print("was", o.n); self = .pair(One(351), One(352)); case .pair(let a, _): print("first", a.n); self = .idle } } }
part("states") { var s = State.idle; s.next(); s.next(); print("two"); s.next(); print("idle") }

func opt(_ a: consuming One?) { guard let a else { print("none"); return }; print("some", a.n) }
part("guard") { opt(nil); opt(One(360)); let p: One? = One(361); if p != nil { print("is there") } }
part("defer") { let a = One(370); defer { print("deferred", a.n) }; print("body") }
part("address") { let a = One(380); withUnsafePointer(to: a) { print($0.pointee.n) }; var b = One(381); withUnsafeMutablePointer(to: &b) { $0.pointee.n += 1; $0.pointee = One($0.pointee.n + 1) }; print(b.n) }
var top = One(390)
top = One(391)
take(exchange(&top, with: One(392)))
print("top", top.n)
func exchange(_ a: inout One, with b: consuming One) -> One { let old = a; a = b; return old }
func later() async { let a = One(400); await Task.yield(); print("awaited", a.n); await eats(a); print("async end") }
func eats(_ a: consuming One) async { await Task.yield(); print("async took", a.n) }
await later()
