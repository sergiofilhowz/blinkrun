// What a `catch` gets where a closure that throws nothing stands in the `do`
enum Lack: Error { case none, other }
func copy(_ x: Int) throws(Lack) -> Int { if x == 1 { throw .other }; return x }
func passed<R>(_ f: (Int) throws -> R) rethrows -> R { try f(1) }
func typed<R, F: Error>(_ f: (Int) throws(F) -> R) throws(F) -> R { try f(1) }
func bad(_ x: Int) throws -> Int { x }
func fine(_ x: Int) -> Int { x }
func several(_ x: Int) throws(Lack) -> Int { do { _ = try copy(x); return passed({ q in let k = q; return k }) } catch { throw error } }
func severalTyped(_ x: Int) throws(Lack) -> Int { do { _ = try copy(x); return typed({ q in let k = q; return k }) } catch { throw error } }
func named(_ x: Int) throws(Lack) -> Int { do { _ = try copy(x); return passed(fine) + typed(fine) } catch { throw error } }
func chained(_ x: Int) throws(Lack) -> [Int] { do { _ = try copy(x); return [1, 2].sorted { $0 > $1 }.filter { $0 > 1 } } catch { throw error } }
func paths(_ x: Int) throws(Lack) -> [String] { do { _ = try copy(x); return [1, 2].map(\.description) } catch { throw error } }
func given(_ x: Int) throws(Lack) -> Int { do { return try typed(copy) } catch { throw error } }
func wide(_ x: Int) throws(Lack) -> Int { do { _ = try copy(x); return try passed(bad) } catch { print(type(of: error) == Lack.self); throw (error as? Lack) ?? .none } }
func errorsOfClosuresInADo() {
    for x in [1, 2] { print((try? several(x)) as Any, (try? severalTyped(x)) as Any, (try? named(x)) as Any, (try? chained(x)) as Any, (try? paths(x)) as Any, (try? given(x)) as Any, (try? wide(x)) as Any) }
}
errorsOfClosuresInADo()
