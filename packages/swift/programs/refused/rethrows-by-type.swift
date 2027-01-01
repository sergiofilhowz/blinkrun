// What a `@rethrows protocol` asks for throws as the type does that it is of; `next()` too
@rethrows protocol Reads { associatedtype Out; func read() throws -> Out }
struct Twice<R: Reads>: Reads {
    let r: R
    func read() rethrows -> [R.Out] { [try r.read(), try r.read()] }
    func other() rethrows -> Int { try Int(fails()) } // refused: a function that `rethrows` throws only what comes from those that it is given
}
struct E: Error {}
func fails() throws -> Int { throw E() }
struct Over<B: AsyncSequence>: AsyncSequence {
    let b: B
    struct Iterator: AsyncIteratorProtocol {
        var b: B.AsyncIterator
        mutating func next() async rethrows -> B.Element? { try await b.next() }
    }
    func makeAsyncIterator() -> Iterator { Iterator(b: b.makeAsyncIterator()) }
}
func goes(_ a: AsyncStream<Int>, _ b: AsyncThrowingStream<Int, any Error>) async throws {
    for await x in Over(b: a) { print(x) }
    for try await x in Over(b: b) { print(x) }
    for await x in Over(b: b) { print(x) } // refused: for-in loop can throw, but is not marked with 'try'
}
