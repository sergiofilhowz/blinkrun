import SwiftUI
import XCTest
@testable import App

/// What is said in the app's catalogue of texts: by number, by language, and by the names that Xcode makes of its keys.
@MainActor final class WordTests: XCTestCase {
    private func said(_ r: LocalizedStringResource, in language: String = "en") -> String { var r = r; r.locale = Locale(identifier: language); return String(localized: r) }
    func testANumberChoosesItsWords() {
        XCTAssertEqual([0, 1, 2].map { String(localized: "\($0) files") }, ["0 files", "One file", "2 files"])
        XCTAssertEqual([0, 1, 2].map { said("\($0) files") }, ["0 files", "One file", "2 files"])
        XCTAssertEqual([0, 1, 2].map { said("\($0) files", in: "pt-BR") }, ["0 arquivo", "1 arquivo", "2 arquivos"])
    }
    func testKeysHaveNames() {
        XCTAssertEqual([said(.tabNearby), said(.tabNearby, in: "pt-BR")], ["Near you", "Perto de você"])
        XCTAssertEqual(said(.leavesIn("M1", 4)), "M1 leaves in 4 min")
    }
    func testWhatIsNotThereIsSaidAsItIsAsked() {
        XCTAssertEqual(NSLocalizedString("Tab.Nearby", comment: ""), "Near you")
        XCTAssertEqual(NSLocalizedString("Nowhere", value: "instead", comment: ""), "instead")
        XCTAssertEqual(said("Nowhere \("at") all"), "Nowhere at all")
        XCTAssertEqual(Bundle.main.localizations.filter { $0 != "Base" }.sorted(), ["ar", "en", "pt-BR"])
    }
    /// What was written without values is no format yet.
    func testSignsOfPerCentStay() {
        XCTAssertEqual(String(localized: "%d%% read"), "%d%% of it read")
        XCTAssertEqual(String(format: String(localized: "%d%% read"), 30), "30% of it read")
        XCTAssertEqual(said("%d%% read"), "%d%% of it read")
        XCTAssertEqual(String(localized: "100% sure"), "100% sure")
        XCTAssertEqual([String(localized: "%lld files"), said("%lld files")], ["%#@value@", "%#@value@"])
    }
    func testAWordGoesWithItsNumber() {
        func said(_ v: String.LocalizationValue) -> String { String(AttributedString(localized: v).characters) }
        XCTAssertEqual([0, 1, 2].map { said("^[\($0) cup](inflect: true)") }, ["0 cups", "1 cup", "2 cups"])
        XCTAssertEqual(said("^[\(3) new message](inflect: true) in ^[\(1) folder](inflect: true)"), "3 new messages in 1 folder")
        XCTAssertEqual(["person", "box", "city", "child"].map { said("^[\(4) \($0)](inflect: true)") }, ["4 people", "4 boxes", "4 cities", "4 children"])
    }
    func testWhatIsToldOfWordsIsNotShown() {
        func wide(_ t: Text) -> CGFloat { UIHostingController(rootView: t.fixedSize()).sizeThatFits(in: CGSize(width: 1000, height: 100)).width }
        for n in 1...3 { XCTAssertEqual(wide(Text("^[\(n) cup](inflect: true) of tea")), wide(Text(verbatim: n == 1 ? "1 cup of tea" : "\(n) cups of tea")), accuracy: 0.01) }
        XCTAssertEqual(wide(Text("Of ^[some](nobody: 'knows')")), wide(Text(verbatim: "Of some")), accuracy: 0.01)
    }
    func testAnEncoderGivenAwayKeepsTheWhole() throws {
        let a = AttributedString(try NSAttributedString(markdown: "# One\n\n- *two*"))
        XCTAssertEqual(try JSONDecoder().decode(AttributedString.self, from: JSONEncoder().encode(a)), a)
    }
}
