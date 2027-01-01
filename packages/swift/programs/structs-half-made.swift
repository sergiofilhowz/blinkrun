final class H { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("bye", n) } }
struct Oops: Error { let n: Int }
struct Buf: ~Copyable {
  var h: H
  var count: Int
  init(_ n: Int) { h = H(n); count = 0 }
  init(whole n: Int) throws { self.init(n); count = 1; throw Oops(n: n) }
  init(fields n: Int) throws { h = H(n); count = 5; throw Oops(n: n) }
  init(part n: Int) throws { h = H(n); if n > 0 { throw Oops(n: n) }; count = 5 }
  init(closure n: Int, _ f: (inout Buf) throws -> Void) throws { self.init(n); try f(&self) }
  init<E: Error>(typed n: Int, _ f: (inout Buf) throws(E) -> Void) throws(E) { self.init(n); try self.add(f) }
  init?(maybe n: Int) { self.init(n); count = 7; if n > 0 { return nil } }
  mutating func add<E: Error>(_ f: (inout Buf) throws(E) -> Void) throws(E) { count += 1; try f(&self) }
  deinit { print("end of", h.n, count) }
}
do { _ = try Buf(whole: 1) } catch { print(error) }
do { _ = try Buf(fields: 2) } catch { print(error) }
do { _ = try Buf(part: 3) } catch { print(error) }
do { _ = try Buf(closure: 4) { b in b.count = 9; throw Oops(n: 44) } } catch { print(error) }
do { let b = try Buf(typed: 5) { b throws(Oops) in b.count = 9; throw Oops(n: 55) }; print(b.count) } catch { print(error.n) }
if let b = Buf(maybe: 6) { print(b.count) } else { print("none") }
struct Out<E: ~Copyable>: ~Copyable { var p: UnsafeMutablePointer<E>; var n = 0
  init(_ c: Int) { p = .allocate(capacity: c) }
  mutating func add(_ e: consuming E) { (p + n).initialize(to: e); n += 1 }
  consuming func finish() -> Int { let r = n; p.deinitialize(count: n); p.deallocate(); discard self; return r }
  deinit { print("out ends", n); p.deinitialize(count: n); p.deallocate() } }
struct Box<E>: ~Copyable {
  var p: UnsafeMutablePointer<E>; var count: Int
  init(capacity: Int) { p = .allocate(capacity: capacity); count = 0 }
  init<F: Error>(capacity: Int, with f: (inout Out<E>) throws(F) -> Void) throws(F) {
    self.init(capacity: capacity)
    var out = Out<E>(capacity)
    defer { print("deferred", out.n) }
    try f(&out)
    count = out.n
  }
  deinit { print("box ends", count); p.deallocate() }
}
do { let b = try Box<H>(capacity: 3) { o throws(Oops) in o.add(H(10)); o.add(H(11)); throw Oops(n: 12) }; print(b.count) } catch { print(error.n) }
final class C { let h: H; var k: Int; init(_ n: Int) throws { h = H(n); k = 1; if n > 20 { throw Oops(n: n) } }; deinit { print("C ends", h.n) } }
do { _ = try C(21) } catch { print(error) }
