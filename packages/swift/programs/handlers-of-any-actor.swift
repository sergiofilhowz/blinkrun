// What goes to an `@isolated(any)` handler may be short for what it takes, as anywhere.
final class One<A> { let n: Int; init(_ n: Int) { self.n = n } }
func first(_ h: @isolated(any) (Int) -> Void) async { await h(.init(1)); await h(.max) }
func second(_ h: @escaping @isolated(any) @Sendable (One<Int>, Bool?) async throws -> Int) async throws -> Int { try await h(.init(2), nil) }
await first { print($0) }
print(try await second { $0.n + ($1 == nil ? 1 : 0) })
