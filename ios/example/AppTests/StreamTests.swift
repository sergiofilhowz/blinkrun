import Combine
import XCTest

/// Values that come one after another, as models hand them on.
@MainActor final class StreamTests: XCTestCase {
    private final class Form: ObservableObject {
        @Published var name = ""
        @Published var age = 0
        @Published var ready = false
    }
    private enum Bad: Error { case luck }
    private var kept: Set<AnyCancellable> = []
    override func tearDown() async throws { kept = [] }

    func testAModelSaysItBeforeItIsSo() {
        let f = Form()
        var all: [String] = []
        f.$age.sink { all.append("\($0) while \(f.age)") }.store(in: &kept)
        f.objectWillChange.sink { all.append("will, \(f.age)") }.store(in: &kept)
        f.age = 1
        XCTAssertEqual(all.first, "0 while 0")
        XCTAssertEqual(Set(all.dropFirst()), ["1 while 0", "will, 0"])
    }
    func testAFormIsReadyOnceBothAreGiven() {
        let f = Form()
        Publishers.CombineLatest(f.$name.map { !$0.isEmpty }, f.$age.map { $0 > 17 }).map { $0 && $1 }.removeDuplicates().assign(to: &f.$ready)
        f.name = "Ann"
        XCTAssertFalse(f.ready)
        f.age = 20
        XCTAssertTrue(f.ready)
        f.name = ""
        XCTAssertFalse(f.ready)
    }
    func testOnlyTheLastOfAHurryIsHeard() {
        let typed = PassthroughSubject<String, Never>(), done = expectation(description: "heard")
        var heard: [String] = []
        typed.debounce(for: .milliseconds(50), scheduler: DispatchQueue.main).sink { heard.append($0); done.fulfill() }.store(in: &kept)
        for one in ["s", "se", "sea"] { typed.send(one) }
        XCTAssertEqual(heard, [])
        wait(for: [done], timeout: 5)
        XCTAssertEqual(heard, ["sea"])
    }
    func testWhatFailsIsTriedAgainAndThenReplaced() {
        var tries = 0
        var heard: [Int] = []
        Deferred { () -> AnyPublisher<Int, Bad> in
            tries += 1
            return [tries].publisher.setFailureType(to: Bad.self).append(Fail(error: .luck)).eraseToAnyPublisher()
        }.retry(2).catch { _ in Just(99) }.sink { heard.append($0) }.store(in: &kept)
        XCTAssertEqual(tries, 3)
        XCTAssertEqual(heard, [1, 2, 3, 99])
    }
    func testWhoAsksForTwoGetsTwo() {
        final class Two: Subscriber {
            var heard: [Int] = [], ended = false
            func receive(subscription: any Subscription) { subscription.request(.max(2)) }
            func receive(_ one: Int) -> Subscribers.Demand { heard.append(one); return .none }
            func receive(completion: Subscribers.Completion<Never>) { ended = true }
        }
        let some = Two(), all = Two()
        (1...9).publisher.filter { $0 % 2 == 0 }.subscribe(some)
        (1...2).publisher.map { $0 * 10 }.subscribe(all)
        XCTAssertEqual(some.heard, [2, 4])
        XCTAssertFalse(some.ended)
        XCTAssertEqual(all.heard, [10, 20])
        XCTAssertTrue(all.ended)
    }
    func testOnlyTheNewestIsFollowed() {
        let outer = PassthroughSubject<CurrentValueSubject<Int, Never>, Never>(), a = CurrentValueSubject<Int, Never>(1), b = CurrentValueSubject<Int, Never>(10)
        var heard: [Int] = []
        outer.switchToLatest().scan(0, +).sink { heard.append($0) }.store(in: &kept)
        outer.send(a)
        outer.send(b)
        a.send(2)
        b.send(20)
        XCTAssertEqual(heard, [1, 11, 31])
    }
    /// What is made of a publisher has the types that Apple's give, where two of a kind are one.
    func testWhatIsMadeOfAPublisherIsCalledAsApples() {
        func name<P: Publisher>(_ p: P) -> String { String(reflecting: P.self).replacingOccurrences(of: "Combine.", with: "") }
        let p = PassthroughSubject<Int, Never>(), s = "PassthroughSubject<Swift.Int, Swift.Never>"
        XCTAssertEqual(name(p.map { $0 + 1 }.map { $0 + 1 }), "Publishers.Map<\(s), Swift.Int>")
        XCTAssertEqual(name(p.map(\.description)), "Publishers.MapKeyPath<\(s), Swift.String>")
        XCTAssertEqual(name(p.filter { $0 > 1 }.filter { $0 > 2 }), "Publishers.Filter<\(s)>")
        XCTAssertEqual(name(p.compactMap { Optional($0) }.map { $0 }), "Publishers.CompactMap<\(s), Swift.Int>")
        XCTAssertEqual(name(p.tryMap { $0 }.map { $0 }), "Publishers.TryMap<\(s), Swift.Int>")
        XCTAssertEqual(name(p.dropFirst().dropFirst()), "Publishers.Drop<Publishers.Drop<\(s)>>")
        XCTAssertEqual(name(p.tryMin { $0 < $1 }), "Publishers.TryComparison<\(s)>")
        XCTAssertEqual(name(Just(1).map(\.description)), "Publishers.MapKeyPath<Just<Swift.Int>, Swift.String>")
        // Both run, one after the other, and of two that keep something both have to.
        var all: [String] = []
        let stop = [p.filter { $0 > 1 }.filter { $0 % 2 == 1 }.sink { all.append("f\($0)") }, p.compactMap { $0 > 2 ? $0 : nil }.map { $0 * 10 }.sink { all.append("c\($0)") }, p.map { $0 + 1 }.map { $0 * 2 }.sink { all.append("m\($0)") }]
        for n in 1...3 { p.send(n) }
        XCTAssertEqual(all, ["m4", "m6", "f3", "c30", "m8"])
        // Of nothing it counts nothing, where that is known beforehand.
        var counts: [Int] = []
        _ = Optional<Int>.none.publisher.count().sink { counts.append($0) }
        _ = Optional(5).publisher.count().sink { counts.append($0) }
        XCTAssertEqual(counts, [1])
        withExtendedLifetime(stop) {}
    }
}
