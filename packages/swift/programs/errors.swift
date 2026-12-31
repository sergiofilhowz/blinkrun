enum E: Error, Equatable { case bad(Int), worse }
struct Fancy: Error, CustomStringConvertible { let why: String; var description: String { "Fancy(\(why))" } }
func f(_ n: Int) throws -> Int { if n > 5 { throw E.bad(n) }; if n < 0 { throw E.worse }; if n == 5 { throw Fancy(why: "five") }; return n * 2 }
for i in [1, 6, -1, 5] { do { print(try f(i)) } catch E.bad(let n) where n > 5 { print("bad \(n)") } catch E.worse { print("worse") } catch let e as Fancy { print(e) } catch { print("?") } }
func g() throws { defer { print("g done") }; _ = try f(9); print("never") }
do { try g() } catch { print(error) }
print((try? f(2)) ?? -1, (try? f(7)) as Any)
func h() { defer { print("1") }; defer { print("2") }; print("body"); for i in 0..<2 { defer { print("loop \(i)") }; if i == 1 { return } } }
h()
let r: Result<Int, E> = .failure(.worse); switch r { case .success(let v): print(v); case .failure(let e): print("fail", e) }
let r2 = Result { try f(3) }; print(try! r2.get(), (try? r2.map { $0 + 1 }.get()) ?? 0)
func typed(_ b: Bool) throws(E) -> String { if b { throw .bad(1) }; return "ok" }
do { print(try typed(false)); print(try typed(true)) } catch { print("typed", error == .bad(1)) }
func re(_ f: () throws -> Void) rethrows { try f() }
re { print("re") }; do { try re { throw E.worse } } catch { print("caught", error) }
class R { let n: Int; init(_ n: Int) throws { self.n = n; if n == 0 { throw E.worse } }; deinit { print("free \(n)") } }
do { let a = try R(1); print(a.n); _ = try R(0) } catch { print("init", error) }
func deep(_ n: Int) throws -> Int { let r = try R(n); return try deep(n - 1) + r.n }
do { _ = try deep(3) } catch { print("deep", error) }
struct P { let a: Int; init?(_ s: String) { guard let n = Int(s) else { return nil }; a = n } }
print(P("12")?.a as Any, P("zz")?.a as Any)
let vals = ["1", "x", "3"]; print(vals.compactMap { Int($0) }, vals.compactMap(Int.init).reduce(0, +))
do { let xs = try ["1", "2"].map { s -> Int in guard let n = Int(s) else { throw E.bad(0) }; return n }; print(xs) } catch { print("no") }
func multi() throws -> (Int, String) { (try f(1), "m") }; let (aa, bb) = try multi(); print(aa, bb)
