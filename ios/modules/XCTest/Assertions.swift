@_exported import BlinkrunFoundation
@_exported import UIKit

// What a test says must be so. The words of a failure are XCTest's own.

/// A test that has no more to say: skipped.
public struct XCTSkip: Error { public let message: String?, file: StaticString, line: UInt; public init(_ m: @autoclosure () -> String? = nil, file: StaticString = #filePath, line: UInt = #line) { (message, self.file, self.line) = (m(), file, line) } }
public func XCTSkipIf(_ on: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String? = nil, file: StaticString = #filePath, line: UInt = #line) throws { if try on() { throw XCTSkip(m(), file: file, line: line) } }
public func XCTSkipUnless(_ on: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String? = nil, file: StaticString = #filePath, line: UInt = #line) throws { if try !on() { throw XCTSkip(m(), file: file, line: line) } }

struct Unwrapped: Error, CustomStringConvertible { let description: String }

public func XCTFail(_ m: String = "", file: StaticString = #filePath, line: UInt = #line) { Going.fail("failed" + (m.isEmpty ? "" : " - \(m)"), "\(file)", line) }

/// One assertion: `wrong` says what is wrong, or nil.
private func check(_ name: String, _ m: () -> String, _ file: StaticString, _ line: UInt, _ wrong: () throws -> String?) {
    let said: String
    do { guard let w = try wrong() else { return }; said = w } catch { said = ": threw error \"\(error)\"" }
    let more = m()
    Going.fail("\(name) failed\(said.isEmpty ? "" : said.hasPrefix(":") ? said : ": \(said)")\(more.isEmpty ? "" : " - \(more)")", "\(file)", line)
}

public func XCTAssert(_ e: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertTrue", m, file, line) { try e() ? nil : "" } }
public func XCTAssertTrue(_ e: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertTrue", m, file, line) { try e() ? nil : "" } }
public func XCTAssertFalse(_ e: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertFalse", m, file, line) { try e() ? "" : nil } }
public func XCTAssertNil(_ e: @autoclosure () throws -> Any?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNil", m, file, line) { try e().map { "\"\($0)\"" } } }
public func XCTAssertNotNil(_ e: @autoclosure () throws -> Any?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNotNil", m, file, line) { try e() == nil ? "" : nil } }
public func XCTUnwrap<T>(_ e: @autoclosure () throws -> T?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) throws -> T {
    if let v = try e() { return v }
    let said = "XCTUnwrap failed: expected non-nil value of type \"\(T.self)\"" + (m().isEmpty ? "" : " - \(m())")
    Going.fail(said, "\(file)", line)
    throw Unwrapped(description: said)
}

public func XCTAssertEqual<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertEqual", m, file, line) { let (x, y) = (try a(), try b()); return x == y ? nil : "(\"\(x)\") is not equal to (\"\(y)\")" } }
public func XCTAssertNotEqual<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNotEqual", m, file, line) { let (x, y) = (try a(), try b()); return x != y ? nil : "(\"\(x)\") is equal to (\"\(y)\")" } }
private func near<T: FloatingPoint>(_ x: T, _ y: T, _ d: T) -> Bool { x == y || abs(x - y) <= d }
private func near<T: Numeric>(_ x: T, _ y: T, _ d: T) -> Bool where T: Comparable { (x > y ? x - y : y - x) <= d }
public func XCTAssertEqual<T: FloatingPoint>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, accuracy: T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertEqualWithAccuracy", m, file, line) { let (x, y) = (try a(), try b()); return near(x, y, accuracy) ? nil : "(\"\(x)\") is not equal to (\"\(y)\") +/- (\"\(accuracy)\")" } }
@_disfavoredOverload public func XCTAssertEqual<T: Numeric & Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, accuracy: T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertEqualWithAccuracy", m, file, line) { let (x, y) = (try a(), try b()); return near(x, y, accuracy) ? nil : "(\"\(x)\") is not equal to (\"\(y)\") +/- (\"\(accuracy)\")" } }
public func XCTAssertNotEqual<T: FloatingPoint>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, accuracy: T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNotEqualWithAccuracy", m, file, line) { let (x, y) = (try a(), try b()); return near(x, y, accuracy) ? "(\"\(x)\") is equal to (\"\(y)\") +/- (\"\(accuracy)\")" : nil } }
public func XCTAssertIdentical(_ a: @autoclosure () throws -> AnyObject?, _ b: @autoclosure () throws -> AnyObject?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertIdentical", m, file, line) { let (x, y) = (try a(), try b()); return x === y ? nil : "(\"\(x as Any)\") is not identical to (\"\(y as Any)\")" } }
public func XCTAssertNotIdentical(_ a: @autoclosure () throws -> AnyObject?, _ b: @autoclosure () throws -> AnyObject?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNotIdentical", m, file, line) { let (x, y) = (try a(), try b()); return x !== y ? nil : "(\"\(x as Any)\") is identical to (\"\(y as Any)\")" } }
public func XCTAssertGreaterThan<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertGreaterThan", m, file, line) { let (x, y) = (try a(), try b()); return x > y ? nil : "(\"\(x)\") is not greater than (\"\(y)\")" } }
public func XCTAssertGreaterThanOrEqual<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertGreaterThanOrEqual", m, file, line) { let (x, y) = (try a(), try b()); return x >= y ? nil : "(\"\(x)\") is less than (\"\(y)\")" } }
public func XCTAssertLessThan<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertLessThan", m, file, line) { let (x, y) = (try a(), try b()); return x < y ? nil : "(\"\(x)\") is not less than (\"\(y)\")" } }
public func XCTAssertLessThanOrEqual<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertLessThanOrEqual", m, file, line) { let (x, y) = (try a(), try b()); return x <= y ? nil : "(\"\(x)\") is greater than (\"\(y)\")" } }
public func XCTAssertThrowsError<T>(_ e: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line, _ look: (any Error) -> Void = { _ in }) {
    do { _ = try e() } catch { return look(error) }
    check("XCTAssertThrowsError", m, file, line) { ": did not throw an error" }
}
public func XCTAssertNoThrow<T>(_ e: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNoThrow", m, file, line) { _ = try e(); return nil } }
