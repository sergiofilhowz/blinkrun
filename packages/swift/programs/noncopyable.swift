// Structures that aren't copied: when each of them ends
struct One: ~Copyable {
    var n: Int
    init(_ n: Int) { self.n = n; print("made", n) }
    deinit { print("gone", n) }
    mutating func add(_ k: Int) { n += k }
    borrowing func look() -> Int { n * 10 }
    consuming func end() -> Int { let k = n; return k }
    consuming func forget() -> Int { let k = n; discard self; return k }
}
func part(_ name: String, _ body: () throws -> Void) { print("-", name); do { try body() } catch { print("threw", error) } }
func borrow(_ one: borrowing One) { print("borrowed", one.n) }
func take(_ one: consuming One) { print("took", one.n); one.n += 100; print("taken") }
func change(_ one: inout One) { one.add(1); one = One(one.n + 1000); print("changed", one.n) }
func make(_ n: Int) -> One { let one = One(n); print("making"); return one }

part("scope") { let a = One(1); let b = One(2); print(a.n + b.n); borrow(a); print("end") }
part("given away") { let a = One(3); take(a); print("after") }
part("moved") { let a = One(4); do { let b = a; print("inner", b.n) }; print("outer") }
part("replaced") { var a = One(5); a = One(6); print("now", a.n); a.add(4); print(a.look()) }
part("inout") { var a = One(7); change(&a); print("back", a.n) }
part("consuming") { let a = One(8); print(a.end()); print("after") }
part("discarded") { let a = One(9); print(a.forget()); print("after") }
part("returned") { let a = make(10); print("have", a.n) }
part("nobody") { _ = One(11); print("after"); _ = make(12); print("after") }
part("maybe") {
    for k in 0..<2 {
        let a = One(13 + k)
        if k == 0 { take(a) } else { print("kept", a.n) }
        print("turn", k)
    }
}
struct Pair: ~Copyable { var a: One, b: One; let tag: String }
part("inside") {
    var p = Pair(a: One(20), b: One(21), tag: "p")
    p.a = One(22)
    print(p.tag, p.a.n, p.b.n)
}
struct Outer: ~Copyable { var inner: One; init(_ n: Int) { inner = One(n) }; deinit { print("outer gone", inner.n) } }
part("nested") { let o = Outer(30); print(o.inner.n) }
part("optional") {
    var a: One? = One(40)
    print(a == nil, a?.n as Any)
    a = nil
    print("empty")
    a = One(41)
    if let b = consume a { print("got", b.n) }
    print("after")
    var c: One? = One(42)
    let d = c.take()
    print(c == nil)
    if let d { print("took out", d.n) }
}
final class Holder { var one = One(50); var other: One?; func give() -> One? { other.take() } }
part("in a class") {
    let h = Holder()
    h.one.add(1)
    print(h.one.n)
    h.other = One(52)
    if let o = h.give() { print("given", o.n) }
    h.one = One(53)
    print("done")
}
struct Failed: Error {}
part("thrown") { let a = One(60); print(a.n); if a.n == 60 { throw Failed() }; print("never") }
struct Box<T: ~Copyable>: ~Copyable { var value: T; deinit { print("box gone") } }
part("generic") { let b = Box(value: One(70)); print(b.value.n); let c = Box(value: 5); print(c.value) }
enum Choice: ~Copyable { case one(One), number(Int), none }
func open(_ c: consuming Choice) { switch consume c { case .one(let x): print("one", x.n); case .number(let n): print("number", n); case .none: print("none") }; print("opened") }
part("enum") { open(.one(One(80))); open(.number(5)); let c = Choice.one(One(81)); switch c { case .one(let x): print("look", x.n); default: break }; print("still") }
part("places") {
    let p = UnsafeMutablePointer<One>.allocate(capacity: 2)
    p.initialize(to: One(90)); (p + 1).initialize(to: One(91))
    p[0].add(5)
    let a = p.move()
    print("moved", a.n)
    (p + 1).deinitialize(count: 1)
    p.deallocate()
    print("end")
}
part("swapped") { var a = One(100), b = One(101); swap(&a, &b); print(a.n, b.n) }
part("closures") { let a = One(110); let f = { a.n + 1 }; print(f(), f()) }
func early(_ k: Int) -> Int { let a = One(120 + k); if k == 0 { return a.n }; let b = One(125); defer { print("deferred") }; return a.n + b.n }
part("early") { print(early(0)); print(early(1)) }
part("loop") { var last = One(130); for k in 1...2 { last = One(130 + k) }; print("last", last.n) }
