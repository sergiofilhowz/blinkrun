import Testing
import UIKit
import XCTest
@testable import App

final class BasketTests: XCTestCase {
    private var basket: Basket!

    override func setUp() async throws { basket = Basket(); basket.add("Bread"); basket.add("Milk") }

    func testWhatIsBoughtIsNoLongerLeft() {
        basket.buy(basket.items[0].id)
        XCTAssertEqual(basket.left, 1)
    }

    func testItIsReadAsItWasSaved() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("basket.json"), other = Basket()
        try basket.save(to: file)
        try other.load(from: file)
        XCTAssertEqual(other.items, basket.items)
    }

    func testAChangeIsHeardOf() async {
        let heard = expectation(description: "the basket changed")
        withObservationTracking { _ = basket.left } onChange: { heard.fulfill() }
        basket.add("Salt")
        await fulfillment(of: [heard], timeout: 1)
    }

    func testAButtonCallsItsTarget() {
        let counter = Counter()
        counter.loadViewIfNeeded()
        counter.button.sendActions(for: .touchUpInside)
        XCTAssertEqual(counter.count, 1)
    }
}

@Test(arguments: [["a", "b"], ["b", "a"]])
func theSealIsOfTheNamesAlone(names: [String]) {
    let basket = Basket()
    names.forEach(basket.add)
    #expect(basket.seal == "7e18f737311b2dc3b2f269dd78396b0351f14fb66efa879f768cb23181883c78")
}

private func line(at place: SourceLocation = #_sourceLocation) -> Int { place.line }

@Test func aHelperIsToldWhereItWasCalled() {
    let here = #line, there = line()
    #expect(here == there && #_sourceLocation.line == there + 1)
}
