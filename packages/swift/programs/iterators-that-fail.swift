// A parameter called `Failure`, and aliases that hold for some types only
struct E1: Error {}
struct G<Element, Failure: Error>: AsyncSequence { let e: Element; struct I: AsyncIteratorProtocol { let e: Element; var n = 0; mutating func next() async throws -> Element? { n += 1; return n < 3 ? e : nil } }; func makeAsyncIterator() -> I { I(e: e) } }
struct H<Element, Failure: Error>: AsyncSequence { let e: Element; struct AsyncIterator: AsyncIteratorProtocol { let e: Element; var n = 0; mutating func next() async -> Element? { n += 1; return n < 3 ? e : nil } }; func makeAsyncIterator() -> AsyncIterator { AsyncIterator(e: e) } }
struct J<Failure: Error>: AsyncSequence { struct AsyncIterator: AsyncIteratorProtocol { mutating func next() async -> Int? { nil }; mutating func next(isolation: isolated (any Actor)?) async throws(Failure) -> Int? { nil } }; func makeAsyncIterator() -> AsyncIterator { AsyncIterator() } }
func fails<S: AsyncSequence>(_ s: S) -> String { "\(S.Failure.self) \(S.AsyncIterator.Failure.self)" }
print(fails(G<Int, E1>(e: 1)), fails(H<Int, E1>(e: 1)), fails(J<E1>()), G<Int, E1>.Failure.self)
for try await x in G<Int, E1>(e: 1) { print(x) }
for await x in H<Int, E1>(e: 2) { print(x) }
protocol Has { associatedtype Item; func give(_ f: (Item) -> Void) }
class Base<T> { init() {} }
extension Base where T: Comparable { typealias Item = [T]; func give(_ f: ([T]) -> Void) { f([]) } }
extension Base where T == Any { typealias Item = Bool; func give(_ f: (Bool) -> Void) { f(true) } }
class One: Base<Int>, Has {}
class Two: Base<Any> {}
extension Two: Has {}
func item<H: Has>(_ h: H) -> String { var s = ""; h.give { s = "\($0)" }; return "\(H.Item.self) \(s)" }
print(item(One()), item(Two()), Base<Int>.Item.self, Base<Any>.Item.self, One.Item.self)
extension G { static func made(_ f: Failure.Type = Failure.self) -> String { "\(f) \(Failure.self) \(Self.Failure.self)" } }
print(G<Int, E1>.made())
