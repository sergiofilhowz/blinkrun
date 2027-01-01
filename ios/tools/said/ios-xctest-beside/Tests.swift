import Foundation
import Testing
import XCTest

final class Thing { var n = 1 }
enum Wrong: Error, Equatable { case bad, worse(Int) }
struct Point: Equatable { var x = 1, y = 2; var on: Bool { false }; func has(_ n: Int) -> Bool { n == 0 }; static var yes: Bool { false }; static func no(_ n: Int) -> Bool { false } }
func bad() throws -> Int { throw Wrong.bad }
func fine() throws -> Int { 1 }
func isOn(_ b: Bool) -> Bool { b }

@Suite(.serialized) struct AAsserts {
    @Test func plain() { XCTAssert(Bool(false)) }
    @Test func yes() { XCTAssertTrue(Bool(false)) }
    @Test func no() { XCTAssertFalse(Bool(true)) }
    @Test func none() { XCTAssertNil(1 as Int?) }
    @Test func some() { XCTAssertNotNil(nil as Int?) }
    @Test func equal() { XCTAssertEqual(1, 2) }
    @Test func equalNear() { XCTAssertEqual(1.0, 2.0, accuracy: 0.5) }
    @Test func notEqual() { XCTAssertNotEqual(1, 1) }
    @Test func notEqualNear() { XCTAssertNotEqual(1.0, 1.1, accuracy: 0.5) }
    @Test func identical() { XCTAssertIdentical(Thing(), Thing()) }
    @Test func notIdentical() { let t = Thing(); XCTAssertNotIdentical(t, t) }
    @Test func less() { XCTAssertLessThan(2, 1) }
    @Test func lessOrEqual() { XCTAssertLessThanOrEqual(2, 1) }
    @Test func greater() { XCTAssertGreaterThan(1, 2) }
    @Test func greaterOrEqual() { XCTAssertGreaterThanOrEqual(1, 2) }
    @Test func throwsNone() { XCTAssertThrowsError(try fine()) }
    @Test func throwsOne() { XCTAssertNoThrow(try bad()) }
    @Test func thrownInside() { XCTAssertEqual(try bad(), 1) }
    @Test func unwrapThrown() throws { _ = try XCTUnwrap(bad() as Int?) }
    @Test func failNothing() { XCTFail() }
    @Test func skipIf() throws { try XCTSkipIf(true, "so") }
    @Test func skipUnless() throws { try XCTSkipUnless(false) }
    @Test func skipInside() { XCTAssertEqual(try { () throws -> Int in throw XCTSkip("in it") }(), 1) }
    @Test func expected() { XCTExpectFailure("known to fail"); XCTFail("as expected") }
    @Test func expectedAround() { XCTExpectFailure("around") { XCTFail("in it") } }
    @Test func expectedNot() { XCTExpectFailure("never") {} }
    @Test func waits() async { let e = XCTestExpectation(description: "never"); let r = await XCTWaiter().fulfillment(of: [e], timeout: 0.1); #expect(r == .completed) }
    @Test func waitsRight() async { let e = XCTestExpectation(description: "now"); e.fulfill(); let r = await XCTWaiter().fulfillment(of: [e], timeout: 1); #expect(r == .completed) }
    @Test func activity() { XCTContext.runActivity(named: "a step") { _ in XCTFail("in a step") } }
}

@Suite(.serialized) struct BConditions {
    @Test func member() { let p = Point(); #expect(p.on) }
    @Test func memberOfType() { #expect(Point.yes) }
    @Test func call() { let p = Point(); #expect(p.has(3)) }
    @Test func callOfType() { #expect(Point.no(3)) }
    @Test func free() { let no = false; #expect(isOn(no)) }
    @Test func chain() { let p: Point? = nil; #expect(p?.on == true) }
    @Test func chainMember() throws { let p: Point? = nil; _ = try #require(p?.x) }
    @Test func chainDeep() throws { let p: [Point]? = []; _ = try #require(p?.first?.x) }
    @Test func andShort() { let a = 1; #expect(a == 2 && a == 3) }
    @Test func orBoth() { let a = 1; #expect(a == 2 || a == 3 || a == 4) }
    @Test func choose() throws { let a: Int? = nil, b: Int? = nil; _ = try #require(a ?? b) }
    @Test func twiceNot() { let a = false; #expect(!(!a)) }
    @Test func notAnd() { let a = 1; #expect(!(a == 1 && a < 2)) }
    @Test func ternary() { let a = 1; #expect(a == 1 ? false : true) }
    @Test func subscripted() { let a = [false]; #expect(a[0]) }
    @Test func closure() { let a = [1, 2]; #expect(a.allSatisfy { $0 == 1 }) }
    @Test func closureInside() { let a = [1, 2]; #expect(a.allSatisfy({ $0 == 1 })) }
    @Test func number() { let a = 15; #expect(a == 0x10); #expect(a == 1_0) }
    @Test func double() { let a = 1.5; #expect(a == 2) }
    @Test func parens() { let a = 1; #expect((a == 2)) }
    @Test func tight() { let a = 1; #expect(a==2) }
    @Test func wide() { let a = 1; #expect(a   ==   2) }
    @Test func awaited() async { let a = 1; await #expect(a == 2) }
    @Test func long() { let a = Array(0..<40); #expect(a == []) }
    @Test func whole() throws { let p: Point? = nil; _ = try #require(p) }
    @Test func bothWays() { #expect { try bad() } throws: { _ in false } }
    @Test func bothWaysNone() { #expect { try fine() } throws: { _ in true } }
    @Test func bothWaysThrows() { #expect { try bad() } throws: { _ in throw Wrong.worse(1) } }
    @Test func throwsWorse() { #expect(throws: Wrong.worse(1)) { try bad() } }
    @Test func throwsAny() { #expect(throws: (any Error).self) { try fine() } }
    @Test func outside() async { await withCheckedContinuation { c in DispatchQueue.global().async { Issue.record("from a queue"); c.resume() } } }
    @Test(.timeLimit(.minutes(1))) func quick() {}
    @Test func cancelled() async throws { try await Task.sleep(for: .milliseconds(1)); throw CancellationError() }
}
@Suite struct CInit { init() { Issue.record("in init") }; @Test func a() {} }
final class DDeinit { deinit { Issue.record("in deinit") } }
@Suite final class EDeinit { deinit { Issue.record("in deinit") }; @Test func a() {} }
