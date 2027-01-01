// What `rethrows` beside a typed throw, and `Swift`'s modules by their other names
struct It<B: AsyncSequence>: AsyncIteratorProtocol {
  typealias Failure = B.Failure
  var b: B.AsyncIterator
  mutating func next() async rethrows -> B.Element? { try await next(isolation: nil) }
  mutating func next(isolation: isolated (any Actor)?) async throws(Failure) -> B.Element? { try await b.next(isolation: isolation) }
}
struct My: _Concurrency.AsyncSequence { typealias Element = Int; func makeAsyncIterator() -> AsyncStream<Int>.Iterator { AsyncStream { $0.yield(4); $0.finish() }.makeAsyncIterator() } }
func run() async { var i = It<AsyncStream<Int>>(b: AsyncStream { $0.yield(1); $0.finish() }.makeAsyncIterator()); print(await i.next() as Any); for await x in My() { print(x) } }
await run()
