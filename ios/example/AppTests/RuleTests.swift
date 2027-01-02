import XCTest
import Foundation

/// An app's own attributes, each with a rule of when it ends or how far it reaches.
private enum Plain: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { typealias Value = Int; static let name = "my.plain"; static let markdownName = "plain" }
private enum Alone: CodableAttributedStringKey { typealias Value = Int; static let name = "my.alone"; static let inheritedByAddedText = false }
private enum Fragile: CodableAttributedStringKey { typealias Value = Int; static let name = "my.fragile"; static var invalidationConditions: Set<AttributedString.AttributeInvalidationCondition>? { [.textChanged] } }
private enum Tied: CodableAttributedStringKey { typealias Value = Int; static let name = "my.tied"; static var invalidationConditions: Set<AttributedString.AttributeInvalidationCondition>? { [.attributeChanged(Plain.self)] } }
private enum Whole: CodableAttributedStringKey { typealias Value = Int; static let name = "my.whole"; static var runBoundaries: AttributedString.AttributeRunBoundaries? { .paragraph } }
private enum Star: CodableAttributedStringKey { typealias Value = Int; static let name = "my.star"; static var runBoundaries: AttributedString.AttributeRunBoundaries? { .character("*") } }
private struct Mine: AttributeScope { let plain: Plain; let alone: Alone; let fragile: Fragile; let tied: Tied; let whole: Whole; let star: Star }

/// Each answer is an iPhone's of iOS 27 (the question ios-data-looks).
final class RuleTests: XCTestCase {
    private func show(_ s: AttributedString) -> String {
        s.runs.map { r in
            let all = [r[Plain.self].map { "p\($0)" }, r[Alone.self].map { "a\($0)" }, r[Fragile.self].map { "f\($0)" }, r[Tied.self].map { "t\($0)" }, r[Whole.self].map { "w\($0)" }, r[Star.self].map { "s\($0)" }, r.markdownSourcePosition.map { "@\($0.startLine):\($0.startColumn)-\($0.endLine):\($0.endColumn)" }]
            return String(s[r.range].characters).replacingOccurrences(of: "\n", with: "/") + "[" + all.compactMap { $0 }.joined(separator: " ") + "]"
        }.joined()
    }
    private func at(_ s: AttributedString, _ a: Int, _ b: Int) -> Range<AttributedString.Index> { s.index(s.startIndex, offsetByCharacters: a)..<s.index(s.startIndex, offsetByCharacters: b) }
    private func base() -> AttributedString {
        var s = AttributedString("ab*cd ef\ngh*ij\nkl")
        s[at(s, 1, 5)][Plain.self] = 1; s[at(s, 1, 5)][Alone.self] = 2; s[at(s, 1, 5)][Fragile.self] = 3; s[at(s, 1, 5)][Tied.self] = 4
        return s
    }
    private func after(_ f: (inout AttributedString) -> Void) -> String { var s = base(); f(&s); return show(s) }

    func testWhatAnEditLeaves() {
        XCTAssertEqual(after { _ in }, "a[]b*cd[p1 a2 f3 t4] ef/gh*ij/kl[]")
        XCTAssertEqual(after { $0.characters.insert("X", at: $0.index($0.startIndex, offsetByCharacters: 1)) }, "aX[]b*cd[p1 a2 f3 t4] ef/gh*ij/kl[]", "beside it")
        XCTAssertEqual(after { $0.characters.replaceSubrange(self.at($0, 3, 4), with: "X") }, "a[]b*[p1 a2 t4]X[p1 t4]d[p1 a2 t4] ef/gh*ij/kl[]", "letters have what is inherited")
        XCTAssertEqual(after { $0.replaceSubrange(self.at($0, 3, 4), with: AttributedString("X")) }, "a[]b*[p1 a2 t4]X[]d[p1 a2 t4] ef/gh*ij/kl[]", "a text has its own")
    }
    func testWhatAnotherAttributeEnds() {
        XCTAssertEqual(after { $0[self.at($0, 2, 3)][Plain.self] = 9 }, "a[]b[p1 a2 f3 t4]*[p9 a2 f3]cd[p1 a2 f3 t4] ef/gh*ij/kl[]")
        XCTAssertEqual(after { $0[self.at($0, 2, 3)][Plain.self] = 1 }, "a[]b*cd[p1 a2 f3 t4] ef/gh*ij/kl[]", "as it was")
        XCTAssertEqual(after { var c = AttributeContainer(); c[Plain.self] = 7; c[Tied.self] = 8; $0[self.at($0, 2, 3)].mergeAttributes(c) }, "a[]b[p1 a2 f3 t4]*[p7 a2 f3 t8]cd[p1 a2 f3 t4] ef/gh*ij/kl[]", "set together")
    }
    func testWhatReachesAsFarAsItsParagraph() {
        XCTAssertEqual(after { $0[self.at($0, 2, 3)][Whole.self] = 5 }, "a[w5]b*cd[p1 a2 f3 t4 w5] ef/[w5]gh*ij/kl[]")
        XCTAssertEqual(after { $0[self.at($0, 7, 10)][Whole.self] = 5 }, "a[w5]b*cd[p1 a2 f3 t4 w5] ef/gh*ij/[w5]kl[]")
        XCTAssertEqual(after { $0[self.at($0, 2, 3)][Star.self] = 6 }, "a[]b[p1 a2 f3 t4]*[p1 a2 f3 t4 s6]cd[p1 a2 f3 t4] ef/gh*ij/kl[]")
        XCTAssertEqual(after { $0[self.at($0, 0, 1)][Star.self] = 6 }, "a[]b*cd[p1 a2 f3 t4] ef/gh*ij/kl[]", "no star there")
        XCTAssertTrue(after { $0[self.at($0, 0, 9)][Whole.self] = 5; $0[self.at($0, 9, 17)][Whole.self] = 6; $0.characters.removeSubrange(self.at($0, 8, 9)) }.hasSuffix(" efgh*ij/[w5]kl[w6]"), "a paragraph is as it begins")
    }
    func testWhereWordsStoodInTheirMarkdown() throws {
        for (words, kind, said) in [("**a** b", AttributedString.MarkdownParsingOptions.InterpretedSyntax.full, "a[@1:3-1:3] b[@1:6-1:7]"), ("- a\n- b", .full, "a[@1:3-1:3]b[@2:3-2:3]"), ("- a\n- b", .inlineOnly, "- a/- b[@1:1-1:7]"), ("`a b`", .full, "a b[@1:2-1:4]"), ("[a](https://x.y) b", .full, "a[@1:2-1:2] b[@1:17-1:18]"), ("```\na\nb\n```", .full, "a/b/[@1:1-4:3]")] {
            XCTAssertEqual(show(try AttributedString(markdown: words, options: .init(interpretedSyntax: kind, appliesSourcePositionAttributes: true))), said, words)
        }
    }
    func testAWrongValueInMarkdown() throws {
        XCTAssertEqual(show(try AttributedString(markdown: "^[a](plain: 3) b", including: Mine.self)), "a[p3] b[]")
        XCTAssertThrowsError(try AttributedString(markdown: "^[a](plain: 'x') b", including: Mine.self, options: .init(allowsExtendedAttributes: true, failurePolicy: .throwError))) { XCTAssertTrue($0 is DecodingError) }
    }
    func testWhichGoOverFromAndToAnNSAttributedString() throws {
        let ns = NSAttributedString(string: "a", attributes: [.init("my.plain"): 1, .init("my.other"): 2, .link: URL(string: "https://a.b")!])
        XCTAssertEqual(show(AttributedString(ns)), "a[]"); XCTAssertNotNil(AttributedString(ns).link)
        XCTAssertEqual(show(try AttributedString(ns, including: Mine.self)), "a[p1]"); XCTAssertNil(try AttributedString(ns, including: Mine.self).link)
        XCTAssertThrowsError(try AttributedString(NSAttributedString(string: "a", attributes: [.init("my.plain"): "x"]), including: Mine.self))
        var s = AttributedString("a"); s[Plain.self] = 1; s.link = URL(string: "https://a.b")
        XCTAssertEqual(NSAttributedString(s).attributes(at: 0, effectiveRange: nil).keys.map(\.rawValue), ["NSLink"])
        XCTAssertEqual(try NSAttributedString(s, including: Mine.self).attributes(at: 0, effectiveRange: nil).keys.map(\.rawValue), ["my.plain"])
    }
}
