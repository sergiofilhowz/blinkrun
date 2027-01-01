struct Bad: Error {}
func report<R>(_ body: () throws -> R) -> R? { do { return try body() } catch { print("R", error); return nil } }
func report<R>(_ body: () throws -> R?) -> R? { do { return try body() } catch { print("R?", error); return nil } }
func later<R>(_ body: () async throws -> R) async -> R? { do { return try await body() } catch { print("async R", error); return nil } }
func later<R>(_ body: () async throws -> R?) async -> R? { do { return try await body() } catch { print("async R?", error); return nil } }
report { throw Bad() }
report { print("x"); throw Bad() }
await later { await Task.yield(); throw Bad() }
let a = await later { await Task.yield(); return 3 }
print(a as Any)
let _: Int? = report { throw Bad() }
func f() -> Int { print("f"); return 1 }
let _ = f()
let _: Int = f()
let _: Int? = f()
let (_, b) = (f(), f())
