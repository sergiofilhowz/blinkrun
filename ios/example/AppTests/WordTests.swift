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
        XCTAssertEqual(Bundle.main.localizations.filter { $0 != "Base" }.sorted(), ["en", "pt-BR"])
    }
}
