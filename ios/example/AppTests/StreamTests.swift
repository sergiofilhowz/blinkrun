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
}
