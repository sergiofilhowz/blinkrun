import CoreSpotlight
import FoundationModels
import XCTest

/// The phone's search as a tool of a model, which a phone may not have
@available(iOS 27, *) final class SpotlightToolTests: XCTestCase {
    private struct Me: ContactResolver { func userIdentity() -> ResolvedContact { var c = ResolvedContact(displayName: "Ann"); c.emailAddresses = ["ann@example.com"]; return c } }
    @Generable struct Ranks: CustomStage {
        static let name = "ranks", description = "Puts the newest first"
        static let inputTypes = [SearchPipelineDataType.items], outputType = SearchPipelineDataType.scoredItems
        var most: Int
        nonisolated(nonsending) func execute(items: [SearchableItem]) async throws -> SearchPipelineData { .scoredItems(items.prefix(most).enumerated().map { ScoredSearchableItem(item: $1, score: 1 / Double($0 + 1)) }) }
    }
    func testWhatAnAppSaysOfIt() async throws {
        var source = CoreSpotlightSource(fetchAttributes: [.title, .contentDescription])
        source.maximumResultCount = 5
        let tool = SpotlightSearchTool(configuration: .init(sources: [.coreSpotlight(source)], guide: .focused(.documents(.init(authors: [.creator]))), contactResolver: Me(), customStages: [Ranks(most: 3)]))
        XCTAssertEqual(tool.configuration.sources.count, 1); XCTAssertEqual(tool.configuration.contactResolver?.userIdentity().emailAddresses, ["ann@example.com"])
        guard case .focused = tool.configuration.guide?.level else { return XCTFail("another guide") }
        XCTAssertEqual(tool.configuration.guide?.format, .structured)
        let out = try await Ranks(most: 3).execute(items: [])
        guard case .scoredItems(let all) = out.payload else { return XCTFail("something else") }
        XCTAssertEqual(all.count, 0)
        let waits = Task { for await r in tool.searchResults { return r.label }; return "over" }
        waits.cancel()
        let end = await waits.value
        XCTAssertEqual(end, "over")
    }
}
