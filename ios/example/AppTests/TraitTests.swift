import CoreTransferable
import Foundation
import Testing
import XCTest

extension Tag {
    @Tag static var slow: Self
    enum Kitchen { @Tag static var warm: Tag }
}
/// What is around a test, written down as it happens
final class Diary: @unchecked Sendable {
    static let shared = Diary()
    private let lock = NSLock()
    private var all: [String] = []
    func add(_ s: String) { lock.withLock { all.append(s) } }
    func read(_ start: String) -> [String] { lock.withLock { all.filter { $0.hasPrefix(start) } } }
}
struct Around: SuiteTrait, TestTrait, TestScoping {
    let name: String, isRecursive: Bool
    func prepare(for test: Test) async throws { Diary.shared.add("\(name) prepares \(test.name)") }
    func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {
        Diary.shared.add("\(name) opens \(test.name)\(testCase == nil ? "" : " case")")
        try await function()
        Diary.shared.add("\(name) closes \(test.name)")
    }
}
extension Trait where Self == Around {
    static func around(_ name: String, isRecursive: Bool = false) -> Self { Around(name: name, isRecursive: isRecursive) }
}
enum Spill: Error, Equatable { case milk, tea(Int) }

@Suite(.serialized, .around("the suite"), .around("each", isRecursive: true), .tags(.slow)) struct TraitTests {
    @Test(.around("the test"), .tags(.Kitchen.warm), .bug("https://example.com/1", "once it was cold"), .timeLimit(.minutes(1)))
    func aTraitStandsAroundWhatItIsOf() throws {
        let test = try #require(Test.current)
        #expect(test.name == "aTraitStandsAroundWhatItIsOf()" && !test.isSuite && !test.isParameterized)
        #expect(test.tags == [.slow, .Kitchen.warm])
        #expect(test.associatedBugs.first?.title == "once it was cold" && test.timeLimit == .seconds(60))
        #expect(Diary.shared.read("the suite") == ["the suite prepares TraitTests", "the suite opens TraitTests"])
        #expect(Diary.shared.read("each prepares").prefix(2) == ["each prepares TraitTests", "each prepares aTraitStandsAroundWhatItIsOf()"])
        #expect(Diary.shared.read("each opens") == ["each opens aTraitStandsAroundWhatItIsOf() case"])
        #expect(Diary.shared.read("the test").last == "the test opens aTraitStandsAroundWhatItIsOf() case")
    }
    @Suite struct Inner {
        @Test func `what is in it is of it too`() throws {
            #expect(Test.current?.tags == [.slow])
            #expect(Diary.shared.read("each opens").count == 1)
        }
    }
    @Test(.disabled("nobody makes it")) func thisIsSkipped() { Issue.record("it ran") }
    @Test(.enabled { true }, .disabled(if: false)) func thisIsNot() {}
    @Test func aTestMayEndItself() throws { try Test.cancel("there is no oven") }
}

struct ArgumentTests {
    struct Cup: CustomTestStringConvertible { let of: String; var testDescription: String { "a cup of \(of)" } }
    @Test("Every one has its turn", arguments: 1...3) func numbers(_ n: Int) { #expect((1...3).contains(n)) }
    @Test(arguments: [Cup(of: "tea"), Cup(of: "milk")]) func values(cup: Cup) { #expect(String(describing: Test.Case.current != nil) == "true" && !cup.of.isEmpty) }
    @Test(arguments: ["a", "b"], [1, 2]) func everyPair(s: String, n: Int) { #expect("ab".contains(s) && n < 3) }
    @Test(arguments: zip(["a", "b"], [1, 2])) func sideBySide(s: String, n: Int) { #expect((s == "a") == (n == 1)) }
    @Test(arguments: ["one": 1, "two": 2]) func aTable(name: String, n: Int) { #expect(name.count == 3 && n > 0) }
}

struct IssueTests {
    /// What a test would be told with
    final class Heard: @unchecked Sendable { var all: [String] = [] }
    static let heard = Heard()
    private func words(_ f: () throws -> Void) -> [String] {
        Self.heard.all = []
        try? withKnownIssue(isIntermittent: true) { try f() } matching: { issue in
            Self.heard.all.append(([issue.description] + issue.comments.map(\.rawValue)).joined(separator: " | "))
            return true
        }
        return Self.heard.all
    }
    @Test func issuesSayWhatHappened() {
        let a = 1
        #expect(words { #expect(a == 2, "they differ") } == ["Expectation failed: a == 2 (error): they differ | they differ"])
        #expect(words { #expect(!(a == 1)) } == ["Expectation failed: !(a == 1) (error)"])
        #expect(words { _ = try #require(Int("x")) }.first == "Expectation failed: Int(\"x\") (error)")
        #expect(words { Issue.record("so it is", severity: .warning) } == ["Issue recorded (warning): so it is | so it is"])
        #expect(words { throw Spill.tea(2) } == ["Caught error: .tea(2) (error)"])
        #expect(words { #expect(throws: Spill.milk) { throw Spill.tea(1) } } == ["Expectation failed: expected error \".milk\" of type Spill, but \".tea(1)\" of type Spill was thrown instead (error)"])
    }
    @Test func anErrorIsGivenBack() throws {
        let one = #expect(throws: Spill.self) { throw Spill.tea(3) }
        #expect(one == .tea(3))
        #expect(throws: Never.self) {}
        #expect(try #require(throws: (any Error).self) { throw Spill.milk } as? Spill == .milk)
        #expect { throw Spill.tea(4) } throws: { $0 as? Spill == .tea(4) }
    }
    @Test func whatIsKnownIsNoFailure() {
        withKnownIssue("it is so") { Issue.record("always") }
        withKnownIssue(isIntermittent: true) {}
        withKnownIssue { Issue.record("only this") } matching: { $0.comments == ["only this"] }
        withKnownIssue { #expect(1 == Int("2")) } when: { true }
    }
    @Test func whatIsConfirmed() async {
        let n = await confirmation("it is heard twice", expectedCount: 2) { heard in heard(); heard(); return 5 }
        #expect(n == 5)
        await confirmation(expectedCount: 1...) { $0(count: 3) }
        await confirmation("never", expectedCount: 0) { _ in }
        await withKnownIssue { await confirmation { _ in } } matching: { String(describing: $0.kind) == "Confirmation was confirmed 0 times, but expected to be confirmed 1 time" }
    }
    @Test(.filterIssues { $0.comments != ["nothing of importance"] }) func aTraitHearsOfIssues() { Issue.record("nothing of importance") }
    @Test func assertionsOfXCTestAreHeard() {
        withKnownIssue { XCTAssertEqual(1, 2) } matching: { $0.comments.first?.rawValue.contains("is not equal to") == true || "\($0.comments)".contains("#expect(x == y)") }
    }
}

struct AttachedTests {
    struct Note: Transferable, Codable, Equatable {
        var words = "dear"
        static var transferRepresentation: some TransferRepresentation {
            CodableRepresentation(contentType: .json).suggestedFileName("a note")
            ProxyRepresentation(exporting: \.words)
        }
    }
    @Test func whatCanBeCarriedCanBeAttached() async throws {
        #expect(Note().exportedContentTypes() == [.json, .utf8PlainText] && Note.importedContentTypes() == [.json])
        let whole = try await Attachment(exporting: Note()), plain = try await Attachment(exporting: Note(), as: .plainText, named: "other")
        #expect(whole.preferredName == "a note.json" && whole.attachableValue == Note())
        #expect(try plain.withUnsafeBytes { String(decoding: $0, as: UTF8.self) } == "dear")
        #expect(try await Note(importing: Data(#"{"words": "so"}"#.utf8), contentType: .json) == Note(words: "so"))
        #expect(try await Note().withExportedFile(contentType: .json) { ($0.lastPathComponent, try Data(contentsOf: $0).count) } == ("a note.json", 16))
        await #expect(throws: (any Error).self) { try await Attachment(exporting: Note(), as: .png) }
    }
    struct Letter: Codable, Attachable { var to = "me" }
    @Test func whatIsAttachedHasAName() throws {
        #expect(Attachment("dear", named: "letter").preferredName == "letter.txt")
        #expect(Attachment([1, 2] as [UInt8]).preferredName == "untitled")
        let letter = Attachment(Letter(), named: "letter.json")
        #expect(try letter.withUnsafeBytes { Data($0) } == JSONEncoder().encode(Letter()))
        #expect(throws: CocoaError.self) { try Attachment(Letter(), named: "letter.png").withUnsafeBytes { _ in } }
        Attachment.record("kept", named: "kept")
    }
}
