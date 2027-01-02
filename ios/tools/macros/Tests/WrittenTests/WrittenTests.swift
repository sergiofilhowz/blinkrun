import Written
import XCTest

@Named struct Point { var x = 1 }
@Title struct Page {}
@Title struct Sheet: Titled {}
@AllFloor struct Money { var cents: Int; var notes: Int }
enum Inside { @Title struct Deep {}; #empties("Third") }
#empties("First", "Second")
final class Counter { var n = 0; @Doubled func add() { n += 1 } }

final class WrittenTests: XCTestCase {
    func testExpressions() {
        XCTAssertEqual(#twice(3), 6)
        XCTAssertEqual(#twice(1.5), 3)
        XCTAssertEqual(#again(4), 8)
        XCTAssertEqual([1, 2].map { #twice($0) }, [2, 4])
    }
    func testResultIsOfTheDeclaredType() { XCTAssertEqual(#half(3), 1.5) }
    func testLine() { XCTAssertEqual(#lineHere(), #line); XCTAssertEqual(#lineHere(), 20) }
    func testMember() { XCTAssertEqual(Point.typeName, "Point") }
    func testExtension() {
        XCTAssertEqual(Page.title, "Page")
        XCTAssertTrue(Page.self is any Titled.Type)
        XCTAssertEqual(Sheet.title, "Sheet")
        XCTAssertEqual(Inside.Deep.title, "Inside.Deep")
    }
    func testPeer() { let c = Counter(); c.addTwice(); XCTAssertEqual(c.n, 2) }
    func testAccessor() { var m = Money(); m.cents = -4; m.notes += 1; XCTAssertEqual(m.cents, 0); XCTAssertEqual(m.notes, 1) }
    func testDeclarations() { _ = First(); _ = Second(); _ = Inside.Third() }
    func testFence() {
        XCTAssertEqual(#tries("a file"), "refused")
        XCTAssertEqual(#tries("to write"), "refused")
        XCTAssertEqual(#tries("a folder"), "refused")
        XCTAssertEqual(#tries("the network"), "refused")
        XCTAssertEqual(#tries("a process"), "refused")
        XCTAssertEqual(#tries("the environment"), "refused")
    }
}
