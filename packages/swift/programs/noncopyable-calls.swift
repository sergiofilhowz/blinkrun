// What isn't copied, given to functions that are values
struct One: ~Copyable { var n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone", n) } }
func take(_ one: consuming One) { print("took", one.n) }
func look(_ one: borrowing One) -> Int { one.n }
func change(_ one: inout One) { one.n += 1 }
func part(_ name: String, _ body: () -> Void) { print("-", name); body() }
part("kept in a name") {
    let t: (consuming One) -> Void = take, l: (borrowing One) -> Int = look, c: (inout One) -> Void = change
    var a = One(1); c(&a); print(l(a)); t(a); print("after")
}
part("closures") {
    let t: (consuming One) -> Int = { one in let k = one.n; print("in"); return k }
    print(t(One(10))); let a = One(11); print(t(a)); print("after")
    let pass: (consuming One) -> One = { $0 }
    let b = pass(One(12)); print("has", b.n)
    let l: (borrowing One) -> Int = { $0.n * 2 }
    print(l(b)); print("end")
}
func with<R: ~Copyable>(_ n: Int, _ body: (consuming One) -> R) -> R { body(One(n)) }
func lent<R>(_ n: Int, _ body: (borrowing One) throws -> R) rethrows -> R { let one = One(n); return try body(one) }
func changed(_ n: Int, _ body: (inout One) -> Void) { var one = One(n); body(&one); print("now", one.n) }
part("given") {
    print(with(20) { one in one.n })
    let kept = with(21) { one in print("kept"); return one }
    print("kept", kept.n)
    with(22, take)
    print(lent(23) { $0.n }); changed(24) { $0.n += 100 }; changed(25) { $0 = One($0.n * 2) }
}
struct Slot: ~Copyable { var one: One?; mutating func put(_ new: consuming One) -> One? { let old = one.take(); one = consume new; return old }; deinit { print("slot gone", one == nil) } }
part("slot") { var s = Slot(one: nil); if s.put(One(30)) == nil { print("was empty") }; if let old = s.put(One(31)) { print("had", old.n) }; print("end") }
final class Pool { var free: [Int] = [1, 2]; func lend() -> Lent { Lent(pool: self, n: free.removeLast()) } }
struct Lent: ~Copyable { let pool: Pool; let n: Int; deinit { pool.free.append(n); print("back", n) } }
part("lent") { let p = Pool(); do { let a = p.lend(), b = p.lend(); print(a.n, b.n, p.free.count) }; print(p.free) }
struct File: ~Copyable { let fd: Int; init?(_ fd: Int) { guard fd > 0 else { return nil }; self.fd = fd }; consuming func close() { print("close", fd); discard self }; deinit { print("closed by itself", fd) } }
part("file") { if let f = File(3) { f.close() }; if let f = File(4) { print(f.fd) }; print(File(0) == nil) }
struct Once: ~Copyable { private let run: () -> Void; init(_ run: @escaping () -> Void) { self.run = run }; consuming func callAsFunction() { run() } }
part("once") { let o = Once { print("ran") }; o() }
