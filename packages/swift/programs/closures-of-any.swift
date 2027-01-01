// A closure that takes what belongs to an `any P`
protocol Spn { var n: Int { get } }
protocol Inst {}; struct I0: Inst {}
protocol Trc { associatedtype Span: Spn; func start() -> Span; associatedtype Instant: Inst }
extension Trc {
    func with<T>(_ name: String, at i: @autoclosure () -> some Inst = I0(), line: UInt = #line, _ op: (Self.Span) throws -> T) rethrows -> T { print("at"); return try op(start()) }
    func with<T>(_ name: String, line: UInt = #line, _ op: (Self.Span) throws -> T) rethrows -> T { print("plain"); return try op(start()) }
    func with<T>(_ name: String, isolation: isolated (any Actor)? = #isolation, line: UInt = #line, _ op: (Self.Span) async throws -> T) async rethrows -> T { try await op(start()) }
    func with<T>(_ name: String, line: UInt = #line, _ op: (Self.Span) async throws -> T) async rethrows -> T { try await op(start()) }
}
struct S: Spn { var n = 1 }
struct T: Trc { typealias Instant = I0; func start() -> S { S() } }
func go(_ t: any Trc, l: UInt) {
    t.with("a", line: l) { _ in
        // inside
    }
    t.with("b") { s in print(s.n); t.with("c", line: l + 1) { _ in } }
    let x = t.with("d") { $0.n }
    print(x)
}
go(T(), l: 1)
protocol Reach { var n: Int { get } }
protocol Trail { associatedtype Span: Reach; func start() -> Span; func each(_ f: (Span) -> Int) -> Int }
extension Trail {
    func with<T>(_ op: (Self.Span) -> T) -> T { return op(start()) }
}
struct Long: Reach { var k = 5, n = 1 }
struct Walk: Trail { func start() -> Long { Long() }; func each(_ f: (Long) -> Int) -> Int { f(Long()) + 1 } }
func first(_ t: any Trail) { print(t.with { $0.n }) }
func second(_ t: any Trail) { print(t.each { $0.n }) }
second(Walk())
first(Walk())
