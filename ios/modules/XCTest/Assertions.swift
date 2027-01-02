@_exported import Foundation
@_exported import UIKit

// What a test says must be so. The words of a failure are XCTest's own.

/// What a skip says, and where
public final class XCTSkippedTestContext: NSObject {
    public let message: String?
    let said: String, file: String, line: UInt
    init(_ message: String?, _ said: String, _ file: String, _ line: UInt) { (self.message, self.said, self.file, self.line) = (message, said, file, line) }
}
/// A test that has no more to say: skipped.
public struct XCTSkip: Error, CustomNSError {
    let skippedTestContext: XCTSkippedTestContext
    public let errorCode: Int
    public static var errorDomain: String { "com.apple.XCTestErrorDomain" }
    public var errorUserInfo: [String: Any] { ["XCTestErrorUserInfoKeyShouldIgnore": true, "XCTestErrorUserInfoKeySkippedTestContext": skippedTestContext] }
    public var message: String? { skippedTestContext.message }
    public init(_ m: String? = nil, file: StaticString = #filePath, line: UInt = #line) { self.init(m, "", file, line) }
    init(_ m: String?, _ said: String, _ file: StaticString, _ line: UInt) { self.init(XCTSkippedTestContext(m, said, "\(file)", line)) }
    init(_ c: XCTSkippedTestContext) { (skippedTestContext, errorCode) = (c, 106) }
}
/// What is asked before a skip may throw, which is a skip as well.
private func skip(_ m: () -> String?, _ file: StaticString, _ line: UInt, _ on: () throws -> Bool) throws {
    do { guard try on() else { return } } catch { throw XCTSkip(m(), ": threw error \"\(error.localizedDescription)\"", file, line) }
    throw XCTSkip(m(), "", file, line)
}
public func XCTSkipIf(_ on: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String? = nil, file: StaticString = #filePath, line: UInt = #line) throws { try skip(m, file, line) { try on() } }
public func XCTSkipUnless(_ on: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String? = nil, file: StaticString = #filePath, line: UInt = #line) throws { try skip(m, file, line) { try !on() } }

struct UnwrappingOptional: Error, CustomNSError {
    let errorCode: Int, errorUserInfo: [String: Any]
    static var errorDomain: String { "com.apple.XCTestErrorDomain" }
    init() { (errorCode, errorUserInfo) = (105, ["XCTestErrorUserInfoKeyShouldIgnore": true]) }
}

/// What a test of the interface couldn't do: it ends with that, whatever it says of going on.
public func _XCTAutomationFail(_ m: String, _ shows: [(String, Data, String)] = []) { let (f, l) = Going.caller(); Going.fail(m, f, l, ._automation, ends: true, shows: shows.map { XCTAttachment(uniformTypeIdentifier: $0.2, name: $0.0, payload: $0.1) }) }
/// Something around the test went wrong; it goes on.
public func _XCTSystemFail(_ m: String) { let (f, l) = Going.caller(); Going.fail(m, f, l, .system) }
/// The app ended by itself while the test was on, which is found out at its end.
/// Something that an audit found: the test goes on with the next, if it goes on after failures.
public func _XCTAuditFail(_ m: String, _ detail: String, _ shows: [(String, Data, String)]) { let (f, l) = Going.caller(); Going.fail(m, f, l, ._automation, detail: detail, shows: shows.map { XCTAttachment(uniformTypeIdentifier: $0.2, name: $0.0, payload: $0.1) }) }
@MainActor public func _XCTCrashFail(_ m: String) {
    let test = Going.now?.test
    test?.place = .unknown
    Going.fail(m, "<unknown>", 0, ._automation)
    test?.place = nil
}
/// What nobody may do, in the words of the exception that Apple's throws.
public func _XCTException(_ m: String, _ name: String) { Going.breaks(m, name) }
public func XCTFail(_ m: String = "", file: StaticString = #filePath, line: UInt = #line) { Going.fail("failed" + (m.isEmpty ? "" : " - \(m)"), "\(file)", line) }

/// One assertion: `wrong` says what is wrong, or nil.
private func check(_ name: String, _ m: () -> String, _ file: StaticString, _ line: UInt, _ thrown: XCTIssue.IssueType = .uncaughtException, _ wrong: () throws -> String?) {
    _Looks.add()
    let said: String
    var name = name, type = XCTIssue.IssueType.assertionFailure
    do { guard let w = try wrong() else { return }; said = w } catch {
        (said, type) = (": threw error \"\(error)\"", thrown)
        if name.hasSuffix("WithAccuracy") { name.removeLast("WithAccuracy".count) }
    }
    let more = m()
    Going.fail("\(name) failed\(said.isEmpty ? "" : said.hasPrefix(":") ? said : ": \(said)")\(more.isEmpty ? "" : " - \(more)")", "\(file)", line, type)
}

public func XCTAssert(_ e: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertTrue", m, file, line) { try e() ? nil : "" } }
public func XCTAssertTrue(_ e: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertTrue", m, file, line) { try e() ? nil : "" } }
public func XCTAssertFalse(_ e: @autoclosure () throws -> Bool, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertFalse", m, file, line) { try e() ? "" : nil } }
public func XCTAssertNil(_ e: @autoclosure () throws -> Any?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNil", m, file, line) { try e().map { "\"\($0)\"" } } }
public func XCTAssertNotNil(_ e: @autoclosure () throws -> Any?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNotNil", m, file, line) { try e() == nil ? "" : nil } }
public func XCTUnwrap<T>(_ e: @autoclosure () throws -> T?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) throws -> T {
    _Looks.add()
    let more = { let m = m(); return m.isEmpty ? "" : " - \(m)" }
    do { if let v = try e() { return v } } catch {
        Going.fail("XCTUnwrap failed: threw error \"\(error)\"" + more(), "\(file)", line, .uncaughtException)
        Going.now?.again = ("\(error)", "\(file):\(line):0")
        throw error
    }
    Going.fail("XCTUnwrap failed: expected non-nil value of type \"\(T.self)\"" + more(), "\(file)", line)
    throw UnwrappingOptional()
}

public func XCTAssertEqual<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertEqual", m, file, line) { let (x, y) = (try a(), try b()); return x == y ? nil : "(\"\(x)\") is not equal to (\"\(y)\")" } }
public func XCTAssertNotEqual<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNotEqual", m, file, line) { let (x, y) = (try a(), try b()); return x != y ? nil : "(\"\(x)\") is equal to (\"\(y)\")" } }
private func near<T: FloatingPoint>(_ x: T, _ y: T, _ d: T) -> Bool { x == y || abs(x - y) <= d }
private func near<T: Numeric>(_ x: T, _ y: T, _ d: T) -> Bool where T: Comparable { (x > y ? x - y : y - x) <= d }
public func XCTAssertEqual<T: FloatingPoint>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, accuracy: T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertEqualWithAccuracy", m, file, line) { let (x, y) = (try a(), try b()); return near(x, y, accuracy) ? nil : "(\"\(x)\") is not equal to (\"\(y)\") +/- (\"\(accuracy)\")" } }
@_disfavoredOverload public func XCTAssertEqual<T: Numeric & Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, accuracy: T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertEqualWithAccuracy", m, file, line) { let (x, y) = (try a(), try b()); return near(x, y, accuracy) ? nil : "(\"\(x)\") is not equal to (\"\(y)\") +/- (\"\(accuracy)\")" } }
public func XCTAssertNotEqual<T: FloatingPoint>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, accuracy: T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNotEqualWithAccuracy", m, file, line) { let (x, y) = (try a(), try b()); return near(x, y, accuracy) ? "(\"\(x)\") is equal to (\"\(y)\") +/- (\"\(accuracy)\")" : nil } }
private func named(_ o: AnyObject?) -> String { o.map { "\($0)" } ?? "nil" }
public func XCTAssertIdentical(_ a: @autoclosure () throws -> AnyObject?, _ b: @autoclosure () throws -> AnyObject?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertIdentical", m, file, line) { let (x, y) = (try a(), try b()); return x === y ? nil : "(\"\(named(x))\") is not identical to (\"\(named(y))\")" } }
public func XCTAssertNotIdentical(_ a: @autoclosure () throws -> AnyObject?, _ b: @autoclosure () throws -> AnyObject?, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNotIdentical", m, file, line) { let (x, y) = (try a(), try b()); return x !== y ? nil : "(\"\(named(x))\") is identical to (\"\(named(y))\")" } }
public func XCTAssertGreaterThan<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertGreaterThan", m, file, line) { let (x, y) = (try a(), try b()); return x > y ? nil : "(\"\(x)\") is not greater than (\"\(y)\")" } }
public func XCTAssertGreaterThanOrEqual<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertGreaterThanOrEqual", m, file, line) { let (x, y) = (try a(), try b()); return x >= y ? nil : "(\"\(x)\") is less than (\"\(y)\")" } }
public func XCTAssertLessThan<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertLessThan", m, file, line) { let (x, y) = (try a(), try b()); return x < y ? nil : "(\"\(x)\") is not less than (\"\(y)\")" } }
public func XCTAssertLessThanOrEqual<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertLessThanOrEqual", m, file, line) { let (x, y) = (try a(), try b()); return x <= y ? nil : "(\"\(x)\") is greater than (\"\(y)\")" } }
public func XCTAssertThrowsError<T>(_ e: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line, _ look: (any Error) -> Void = { _ in }) {
    do { _ = try e() } catch { _Looks.add(); return look(error) }
    check("XCTAssertThrowsError", m, file, line) { ": did not throw an error" }
}
public func XCTAssertNoThrow<T>(_ e: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "", file: StaticString = #filePath, line: UInt = #line) { check("XCTAssertNoThrow", m, file, line, .assertionFailure) { _ = try e(); return nil } }
