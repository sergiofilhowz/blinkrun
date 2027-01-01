import Foundation
import Testing
import XCTest
import UIKit

func say(_ s: String) { print("§ \(s)") }

struct Point: Equatable { var x = 1, y = 2 }
enum Color2: String, CaseIterable { case red, green }
enum Plain: CaseIterable { case one, two(Int); static var allCases: [Plain] { [.one, .two(3)] } }
final class Thing { var name = "thing" }
struct Named: CustomTestStringConvertible { let n: Int; var testDescription: String { "named \(n)" } }
enum Wrong: Error, Equatable { case bad, worse(Int) }
struct Told: LocalizedError { var errorDescription: String? { "told" } }
extension Tag { @Tag static var slow: Self; @Tag static var net: Self }

@Suite(.serialized) struct AExpect {
    @Test func equal() { let a = 1; #expect(a == 2) }
    @Test func equalWords() { let a = "one"; #expect(a == "two", "they differ") }
    @Test func equalLists() { let a = [1, 2, 3]; #expect(a == [1, 3, 4]) }
    @Test func equalStructs() { let a = Point(); #expect(a == Point(x: 1, y: 3)) }
    @Test func less() { let a = 3.5, b = 2.0; #expect(a < b) }
    @Test func contains() { let all = ["a", "b"]; #expect(all.contains("c")) }
    @Test func empty() { let all = [1, 2]; #expect(all.isEmpty) }
    @Test func not() { let yes = true; #expect(!yes) }
    @Test func notCall() { let all = [1]; #expect(!all.contains(1)) }
    @Test func notParens() { let a = 1, b = 1; #expect(!(a == b)) }
    @Test func both() { let a = 1, b = 2; #expect(a == 1 && b == 3) }
    @Test func either() { let a = 1, b = 2; #expect(a == 2 || b == 3) }
    @Test func value() { let yes = false; #expect(yes) }
    @Test func literal() { #expect(Bool(false)) }
    @Test func kinds() { let v: Any = 1; #expect(v is String) }
    @Test func optional() { let a: Int? = nil; #expect(a == 1) }
    @Test func optionalThere() { let a: Int? = 4; #expect(a == nil) }
    @Test func optionalNotNil() { let a: Int? = nil; #expect(a != nil) }
    @Test func enums() { let a = Color2.red; #expect(a == .green) }
    @Test func classes() { let a = Thing(), b = Thing(); #expect(a === b) }
    @Test func property() { let t = Point(); #expect(t.x == 5) }
    @Test func function() { func two() -> Int { 2 }; #expect(two() == 3) }
    @Test func functionOfTwo() { func same(_ a: Int, as b: Int) -> Bool { a == b }; #expect(same(1, as: 2)) }
    @Test func awaited() async { func two() async -> Int { 2 }; #expect(await two() == 3) }
    @Test func tried() throws { func two() throws -> Int { 2 }; #expect(try two() == 3) }
    @Test func manyLines() { let a = 1; #expect(
        a
            == 2
    ) }
    @Test func twice() { let a = 1; #expect(a == 2); #expect(a == 3, "second \(a)") }
    @Test func aComment() {
        // why this is so
        #expect(1 == Int("2"))
    }
    @Test func require() throws { let a = 1; try #require(a == 2); say("not reached") }
    @Test func unwrap() throws { let a: Int? = nil; let b = try #require(a); say("not reached \(b)") }
    @Test func unwrapCall() throws { let all: [Int] = []; _ = try #require(all.first, "there is one") }
    @Test func unwrapCast() throws { let v: Any = 1; _ = try #require(v as? String) }
    @Test func requireCaught() { do { try #require(1 == Int("2")) } catch { say("caught \(type(of: error)) | \(error)") } }
    @Test func text() { let s = "line one\nline two"; #expect(s == "line one\nline 2") }
    @Test func sets() { let s: Set = [1]; #expect(s == [2]) }
    @Test func maps() { let s = ["a": 1]; #expect(s == ["a": 2]) }
    @Test func ranges() { let r = 1..<3; #expect(r == 1..<4); #expect((1...3) == (1...4)) }
    @Test func data() { let d = Data([1, 2]); #expect(d == Data([3])) }
    @Test func dates() { let d = Date(timeIntervalSince1970: 0); #expect(d == Date(timeIntervalSince1970: 1)) }
}

@Suite(.serialized) struct BThrows {
    func fails(_ e: Wrong?) throws -> Int { if let e { throw e }; return 1 }
    @Test func none() { #expect(throws: Wrong.self) { try fails(nil) } }
    @Test func another() { #expect(throws: DecodingError.self) { try fails(.bad) } }
    @Test func never() { #expect(throws: Never.self) { try fails(.bad) } }
    @Test func instance() { #expect(throws: Wrong.bad) { try fails(.worse(1)) } }
    @Test func instanceNone() { #expect(throws: Wrong.bad, "why") { try fails(nil) } }
    @Test func returned() { let e = #expect(throws: Wrong.self) { try fails(.worse(2)) }; say("returned \(String(describing: e))") }
    @Test func required() throws { let e = try #require(throws: Wrong.self) { try fails(.worse(2)) }; say("required \(e)"); _ = try #require(throws: Wrong.self) { try fails(nil) }; say("not reached") }
    @Test func thrown() throws { _ = try fails(.worse(3)) }
    @Test func thrownNS() throws { throw NSError(domain: "dom", code: 3, userInfo: [NSLocalizedDescriptionKey: "said"]) }
    @Test func thrownTold() throws { throw Told() }
    @Test func thrownMissing() throws { _ = try Data(contentsOf: URL(fileURLWithPath: "/nowhere/x")) }
    @Test func thrownDecoding() throws { _ = try JSONDecoder().decode([Int].self, from: Data("{}".utf8)) }
}

@Suite(.serialized) struct CIssues {
    @Test func record() { Issue.record("recorded") }
    @Test func recordNothing() { Issue.record() }
    @Test func recordError() { Issue.record(Wrong.worse(4), "with words") }
    @Test func warning() { Issue.record("only a warning", severity: .warning) }
    @Test func warningAndError() { Issue.record("a warning", severity: .warning); Issue.record("an error") }
    @Test func known() { withKnownIssue { #expect(1 == Int("2")) } }
    @Test func knownWhy() { withKnownIssue("a known one") { Issue.record("inside") } }
    @Test func knownThrown() { withKnownIssue { throw Wrong.bad } }
    @Test func knownNot() { withKnownIssue("none came") {} }
    @Test func knownIntermittent() { withKnownIssue(isIntermittent: true) {} }
    @Test func knownWhen() { withKnownIssue { Issue.record("not known") } when: { false } }
    @Test func knownMatching() throws { try withKnownIssue { Issue.record("one"); throw Wrong.bad } matching: { $0.error != nil } }
    @Test func knownOther() throws { try withKnownIssue { throw Wrong.bad } matching: { $0.error == nil }; say("not reached") }
    @Test func knownLater() async { await withKnownIssue { await Task.yield(); Issue.record("later") } }
    @Test func knownAndNot() { withKnownIssue { Issue.record("known") }; Issue.record("unknown") }
    @Test func confirmed() async { await confirmation("heard") { c in c(); c() } }
    @Test func confirmedNever() async { await confirmation { _ in } }
    @Test func confirmedNone() async { await confirmation(expectedCount: 0) { c in c() } }
    @Test func confirmedRange() async { await confirmation(expectedCount: 2...3) { c in c() } }
    @Test func confirmedFrom() async { await confirmation("from", expectedCount: 2...) { c in c() } }
    @Test func confirmedRight() async { let n = await confirmation(expectedCount: 2) { c in c(count: 2); return 5 }; say("confirmed \(n)") }
    @Test func detached() async { await Task.detached { Issue.record("detached") }.value }
    @Test func description() { let i = withKnown(); say("\(i)"); say(String(reflecting: i)); say("\(i.kind) | \(i.severity) | \(i.comments) | \(String(describing: i.sourceLocation)) | \(i.isFailure)") }
    func withKnown() -> Issue { Issue.record("described") }
}

@Suite("Arguments, by name", .serialized, .tags(.slow)) struct DArguments {
    @Test(arguments: [1, 2]) func label(n: Int) { #expect(n == 1) }
    @Test(arguments: ["a", "b"]) func noLabel(_ s: String) { #expect(s == "a") }
    @Test(arguments: ["a"]) func two(of s: String) { Issue.record("of") }
    @Test(arguments: [1, 2], ["x", "y"]) func table(n: Int, s: String) { if n == 2 { Issue.record("two") } }
    @Test(arguments: zip([1, 2], ["x", "y"])) func zipped(n: Int, s: String) { say("zipped \(n) \(s)") }
    @Test(arguments: [(1, "x"), (2, "y")]) func pairs(n: Int, s: String) { say("pairs \(n) \(s)") }
    @Test(arguments: ["a": 1]) func map(k: String, v: Int) { say("map \(k) \(v)") }
    @Test(arguments: Color2.allCases) func colors(_ c: Color2) { say("color") }
    @Test(arguments: Plain.allCases) func plain(_ c: Plain) { say("plain") }
    @Test(arguments: [Point()]) func points(_ p: Point) { say("point") }
    @Test(arguments: [Named(n: 1)]) func named(_ p: Named) { say("named") }
    @Test(arguments: [Optional(1), nil]) func optionals(_ p: Int?) { say("optional") }
    @Test(arguments: 1...2) func range(_ p: Int) { say("range") }
    @Test(arguments: [Int]()) func nothing(_ p: Int) { say("not reached") }
    @Test("With a name", arguments: [1]) func shown(_ n: Int) throws { Issue.record("named") ; throw Wrong.bad }
    @Test(arguments: [[1, 2], []]) func lists(_ p: [Int]) { say("list") }
    @Test(arguments: [1.5, 2]) func numbers(_ p: Double) { say("number") }
    @Test func current() { let t = Test.current!; say("\(t.name) | \(String(describing: t.displayName)) | \(t.id) | \(t.tags.sorted()) | \(t.isParameterized) | \(t.isSuite) | \(t.sourceLocation) | \(t.traits) | \(String(describing: Test.Case.current?.isParameterized))") }
}

struct Around: TestTrait, SuiteTrait, TestScoping {
    var name: String, deep = false
    var isRecursive: Bool { deep }
    func prepare(for test: Test) async throws { say("prepare \(name) for \(test.name)") }
    func provideScope(for test: Test, testCase: Test.Case?, performing f: @Sendable () async throws -> Void) async throws {
        say("\(name) in \(test.name) case \(testCase != nil)"); try await f(); say("\(name) out \(test.name)")
    }
}
struct AroundTest: TestTrait, TestScoping {
    func provideScope(for test: Test, testCase: Test.Case?, performing f: @Sendable () async throws -> Void) async throws { say("before \(test.name)"); try await f(); say("after \(test.name)") }
}
struct Breaks: TestTrait { func prepare(for test: Test) async throws { throw Wrong.bad } }
struct Skips: TestTrait, TestScoping { func provideScope(for test: Test, testCase: Test.Case?, performing f: @Sendable () async throws -> Void) async throws { say("the body isn't run") } }

@Suite(Around(name: "suite"), .serialized) struct EScopes {
    init() { say("init") }
    @Test(AroundTest(), Around(name: "test")) func one() { say("one") }
    @Test(Around(name: "test"), arguments: [1, 2]) func cases(_ n: Int) { say("case \(n)") }
    @Suite(Around(name: "deep", deep: true)) struct Inner { @Test func inside() { say("inside") }; @Suite struct More { @Test func more() { say("more") } } }
    @Test(Breaks()) func broken() { say("not reached") }
    @Test(Skips()) func skipped() { say("not reached") }
    @Test(.disabled("not now")) func disabled() { say("not reached") }
    @Test(.disabled()) func disabledQuietly() { say("not reached") }
    @Test(.enabled(if: false, "never")) func notEnabled() { say("not reached") }
    @Test(.enabled("asks") { true }) func enabled() { say("enabled") }
    @Test(.disabled("first"), .disabled("second")) func disabledTwice() {}
    @Test(.bug("https://example.com/1", "a bug"), .tags(.net)) func bug() { say("\(Test.current!.associatedBugs) \(Test.current!.comments) \(Test.current!.tags)"); Issue.record("with a bug") }
    @Test(.bug(id: 12), .timeLimit(.minutes(1))) func limit() { say("\(Test.current!.associatedBugs) \(String(describing: Test.current!.timeLimit))") }
    @Test(.compactMapIssues { i in var i = i; i.comments.append("mapped"); return i }) func mapped() { Issue.record("was") }
    @Test(.filterIssues { $0.error != nil }) func filtered() { Issue.record("not seen") }
}
@Suite(.disabled("all of it")) struct FOff { @Test func a() {}; @Test func b() {} }
@Suite(Around(name: "outer", deep: true)) struct GPlain { @Test func a() { say("a") } }

@Suite(.serialized) final class HLife {
    var n = 0
    init() async throws { say("life begins") }
    deinit { say("life ends") }
    @Test func one() { n += 1; say("n \(n)") }
    @Test func two() { n += 1; say("n \(n)") }
    @Test static func still() { say("static") }
    @Test func cancelled() throws { try Test.cancel("enough"); say("not reached") }
    @Test func cancelledQuietly() throws { try Test.cancel() }
    @Test(arguments: [1, 2]) func cancelledCase(_ n: Int) throws { if n == 1 { try Test.cancel("one of them") }; say("case \(n)") }
    @Test func cancelledAfter() throws { Issue.record("first"); try Test.cancel("after an issue") }
}
struct IBroken { init() throws { throw Wrong.bad }; @Test func a() { say("not reached") } }

struct Letter: Codable, Attachable { var a = 1 }
struct Raw: Attachable { func withUnsafeBytes<R>(for a: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { try Array("raw".utf8).withUnsafeBytes(body) }; func preferredName(for a: borrowing Attachment<Self>, basedOn s: String) -> String { s + ".raw" } }
struct Bad: Attachable { func withUnsafeBytes<R>(for a: borrowing Attachment<Self>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { throw Wrong.bad } }
@Suite(.serialized) struct JAttach {
    @Test func words() { Attachment.record("words", named: "words"); Attachment.record("words"); Attachment.record("dotted", named: "a.md") }
    @Test func bytes() { Attachment.record([UInt8](arrayLiteral: 1, 2), named: "bytes.bin"); Attachment.record(Data([1]), named: "data") }
    @Test func coded() { Attachment.record(Letter(), named: "letter"); Attachment.record(Letter(), named: "letter.plist"); Attachment.record(Letter(), named: "letter.png") }
    @Test func own() { let a = Attachment(Raw(), named: "own"); say("\(a) | \(a.preferredName)"); Attachment.record(a) }
    @Test func bad() { Attachment.record(Bad(), named: "bad") }
    @Test func file() async throws { let u = FileManager.default.temporaryDirectory.appendingPathComponent("f.txt"); try "file".write(to: u, atomically: true, encoding: .utf8); Attachment.record(try await Attachment(contentsOf: u)); Attachment.record(try await Attachment(contentsOf: u, named: "other")) }
    @Test @MainActor func picture() { let i = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { $0.fill(CGRect(x: 0, y: 0, width: 4, height: 4)) }; Attachment.record(i, named: "picture"); Attachment.record(i, named: "picture", as: .jpeg) }
}

@Test func `a name with spaces`() { #expect(1 == Int("2")) }
@Test("Shown so") func shown() { #expect(1 == Int("2")) }
@Suite("A suite, by name") struct KNamed { @Test func a() { Issue.record("in a named one") }; @Test("b, by name") func b() {} }
struct LDescribed { @Test func words() { for v in [1, "a", Point(), Color2.red, Plain.two(3), Named(n: 2), 1..<3, 1...3, [1], ["a"], ["k": 1], Optional<Int>.none as Any, Wrong.worse(1), Int.self, Thing.self, UIView.ContentMode.left, CGRect.zero, Date(timeIntervalSince1970: 0), Selector(("a")), (1, 2), 1.0 as Float, "s".dropFirst(0), Character("c")] as [Any] { say(String(describingForTest: v)) } } }

// Both libraries in one test
final class MMixed: XCTestCase {
    func testExpect() { let a = 1; #expect(a == 2, "mixed") }
    func testRecord() { Issue.record("mixed") }
    func testWarning() { Issue.record("mixed", severity: .warning) }
    func testRequire() throws { let a = 1; try #require(a == 2); say("not reached") }
    func testKnown() { withKnownIssue { Issue.record("mixed") } }
    func testCancel() throws { try Test.cancel("stop"); say("not reached") }
    func testCurrent() { say("current \(String(describing: Test.current?.name))") }
}
@Suite(.serialized) struct NMixed {
    @Test func fail() { XCTFail("from XCTest") }
    @Test func equal() { XCTAssertEqual(1, 2, "words") }
    @Test func unwrap() throws { _ = try XCTUnwrap(nil as Int?); say("not reached") }
    @Test func skip() throws { throw XCTSkip("skipped so") }
    @Test func known() { withKnownIssue { XCTFail("known") } }
}
@Suite(.serialized, .compactMapIssues { i in var i = i; i.comments.append("+"); return i }) struct OMapped { @Test func once() { Issue.record("how often") } }
