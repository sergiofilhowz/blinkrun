// What a type throws is found out by what it has
struct E1: Error {}
protocol Loads { associatedtype Failure: Error; associatedtype Value; func load() throws(Failure) -> Value }
struct A: Loads { func load() throws(E1) -> Int { throw E1() } }
struct B: Loads { func load() -> Int { 2 } }
struct C: Loads { func load() throws -> Int { 3 } }
func kind<L: Loads>(_ l: L) -> String { "\(L.Failure.self) \(L.Value.self)" }
print(kind(A()), kind(B()), kind(C()))
do { _ = try A().load() } catch { print(error) }
struct Up: AsyncSequence { struct I: AsyncIteratorProtocol { var n = 0; mutating func next() async -> Int? { n += 1; return n < 4 ? n : nil } }; func makeAsyncIterator() -> I { I() } }
struct Down: AsyncSequence { struct I: AsyncIteratorProtocol { var n = 3; mutating func next() async throws -> Int? { n -= 1; if n < 0 { throw E1() }; return n } }; func makeAsyncIterator() -> I { I() } }
struct Own: AsyncSequence { struct I: AsyncIteratorProtocol { var n = 3; mutating func next(isolation: isolated (any Actor)?) async throws(E1) -> Int? { n -= 1; if n < 0 { throw E1() }; return n } }; func makeAsyncIterator() -> I { I() } }
func fails<S: AsyncSequence>(_ s: S) -> String { "\(S.Failure.self) \(S.AsyncIterator.Failure.self)" }
print(fails(Up()), fails(Down()), fails(Own()), fails(AsyncStream<Int> { _ in }), fails(AsyncThrowingStream<Int, any Error> { _ in }))
for await x in Up() { print(x) }
do { for try await x in Down() { print(x) } } catch { print(error) }
do { for try await x in Own() { print(x) } } catch { print(error) }
await withTaskGroup(of: Int.self) { g in g.addTask { 1 }; print(fails(g)); for await x in g { print(x) } }
try await withThrowingTaskGroup(of: Int.self) { g in g.addTask { 1 }; print(fails(g)); for try await x in g { print(x) } }
