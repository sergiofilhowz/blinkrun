// What a function that `rethrows` may throw
enum E: Error { case a, b }
func g() throws -> Int { 1 }
func b1(_ p: () throws -> Int) rethrows -> Int { let q = p; return try q() } // refused
func b2(_ p: () throws -> Int) rethrows -> Int { let q = { try g() }; return try q() } // refused
func b3(_ p: () throws -> Int) rethrows -> Int { func q() throws -> Int { try g() }; return try q() }
func b4(_ p: () throws -> Int) rethrows -> Int { func q() throws -> Int { 1 }; return try q() }
func b5(_ p: () throws -> Int) rethrows -> Int { func q() throws -> Int { throw E.a }; return try q() }
func b6(_ p: () throws -> Int) rethrows -> Int { func q(_ f: () throws -> Int) rethrows -> Int { try f() }; return try q(g) } // refused
func b7(_ p: () throws -> Int) rethrows -> Int { try [1].map { _ in try g() }[0] }
func b8(_ p: () throws -> Int) rethrows -> Int { try [1].map { _ in throw E.a }[0] }
func b9(_ p: () throws -> Int) rethrows -> Int { try Result { try g() }.get() } // refused
func c1(_ p: () throws -> Int) rethrows -> Int { try Result { try p() }.get() } // refused
func c2(_ p: () throws -> Int) rethrows -> Int { do { return try p() } catch let e as E { throw e } catch { throw error } }
func c3(_ p: () throws -> Int) rethrows -> Int { do { _ = try p(); return try g() } catch { throw error } } // refused
struct S { let f: () throws -> Int; func m(_ p: () throws -> Int) rethrows -> Int { try f() } } // refused
func c4(_ p: () throws -> Int, _ n: Int = 0) rethrows -> Int { n == 2 ? 1 : try c4(p, n + 1) }
func c5<X: Sequence>(_ x: X, _ p: (X.Element) throws -> Bool) rethrows -> Int { var n = 0; for i in x where try p(i) { n += 1 }; return n }
