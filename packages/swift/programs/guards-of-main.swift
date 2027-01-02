// `guard` among a program's own statements: what it binds is everyone's, as its variables are
import Foundation

func find(_ n: Int) async throws -> Int? { await Task.yield(); return n }
guard let x = Int("5") else { fatalError() }
let y = x + 1
func f() -> Int { x * y }
print(y, f())
guard let a = try await find(1), a > 0, var b = try await find(2) else { throw CancellationError() }
b += 1
func sum() -> Int { a + b }
print(sum())
struct P { var x = a; var double: Int { b * 2 } }
print(P(), P().double)
guard case let .success((m, n)) = Result<(Int, String), Error>.success((1, "x")) else { fatalError("no") }
print(m, n)
guard let url = URL(string: "http://a/b"), let host = url.host(), case 1...3 = host.count else { exit(1) }
let parts = URLComponents(url: url, resolvingAgainstBaseURL: false)
print(parts!.path, host, url)
guard b == 3 else { fatalError() }

// What gives a variable its value ends where nothing comes back from
let one = { guard let y = Int("5") else { fatalError() }; return y }()
let two: Int = { if one == 5 { return 2 } else { fatalError() } }()
print(one, two)

guard let none = Int("x") else { print("bye", b); exit(3) }
print(none)
