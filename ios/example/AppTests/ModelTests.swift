import FoundationModels
import XCTest

@Generable(description: "Something to cook") private struct Recipe: Equatable {
    @Guide(description: "What it is called") var name: String
    @Guide(description: "How hard it is", .range(1...5)) var level: Int
    @Guide(.maximumCount(3)) var steps: [Step]
    var note: String?
    var kind: Kind
    @Generable struct Step: Equatable { var text: String; var minutes: Double }
    @Generable enum Kind { case sweet, salty }
}
private struct Weather: Tool {
    let description = "Says how warm it is"
    @Generable struct Arguments { @Guide(description: "Where") var city: String }
    func call(arguments: Arguments) async throws -> String { "18 degrees in \(arguments.city)" }
}

/// What a model would make is read into an app's own types, with or without a model.
@MainActor final class ModelTests: XCTestCase {
    private let tea = Recipe(name: "Tea", level: 1, steps: [.init(text: "Boil", minutes: 3.5)], note: nil, kind: .sweet)

    func testAnAppsOwnTypesAreReadAndWritten() throws {
        let c = try GeneratedContent(json: #"{"name": "Tea", "level": 1, "steps": [{"text": "Boil", "minutes": 3.5}], "kind": "sweet"}"#)
        XCTAssertEqual(try Recipe(c), tea)
        XCTAssertEqual(try Recipe(tea.generatedContent), tea)
        XCTAssertEqual(try c.value(String.self, forProperty: "name"), "Tea")
        XCTAssertNil(try c.value(String?.self, forProperty: "note"))
        XCTAssertThrowsError(try Recipe(GeneratedContent(json: #"{"name": "Tea"}"#)))
    }
    func testWhatIsOnlyHalfSaid() throws {
        let c = try GeneratedContent(json: #"{"name": "Tea", "level": 2, "steps": [{"text": "Bo"#)
        XCTAssertFalse(c.isComplete)
        let part = try Recipe.PartiallyGenerated(c)
        XCTAssertEqual(part.name, "Tea")
        XCTAssertEqual(part.level, 2)
        XCTAssertEqual(part.steps?.first?.text, "Bo")
        XCTAssertNil(part.steps?.first?.minutes)
        XCTAssertNil(part.kind)
        XCTAssertThrowsError(try Recipe(c)) { XCTAssertEqual("\($0)", "GeneratedContent does not contain a property 'minutes'.\nContent: {\"text\": \"Bo\"}") }
    }
    func testADescription() throws {
        let said = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Recipe.generationSchema)) as? [String: Any]
        XCTAssertEqual(said?["title"] as? String, "Recipe")
        XCTAssertEqual(said?["x-order"] as? [String], ["name", "level", "steps", "note", "kind"])
        // A choice of texts stands where it is used, and a thing with names of its own among the others.
        XCTAssertEqual((said?["properties"] as? [String: [String: Any]])?["kind"]?["enum"] as? [String], ["sweet", "salty"])
        XCTAssertEqual((said?["$defs"] as? [String: Any])?.keys.sorted(), ["Step"])
        let schema = DynamicGenerationSchema(name: "Menu", properties: [.init(name: "dish", schema: DynamicGenerationSchema(type: String.self))])
        XCTAssertNoThrow(try GenerationSchema(root: schema, dependencies: []))
        XCTAssertThrowsError(try GenerationSchema(root: DynamicGenerationSchema(arrayOf: DynamicGenerationSchema(referenceTo: "Nobody")), dependencies: []))
    }
    func testATool() async throws {
        let answer = try await Weather().call(arguments: .init(GeneratedContent(json: #"{"city": "Porto"}"#)))
        XCTAssertEqual(answer, "18 degrees in Porto")
        XCTAssertEqual(Weather().name, "Weather")
    }
    func testWithoutAModelTheSessionRefuses() async throws {
        guard !SystemLanguageModel.default.isAvailable else { throw XCTSkip("this phone has one") }
        let session = LanguageModelSession(tools: [Weather()]) { "Be brief."; "Speak of food." }
        do { _ = try await session.respond(to: "Tea?", generating: Recipe.self); XCTFail("somebody answered") } catch {}
        do { for try await part in session.streamResponse(to: "Tea?") { XCTFail(part.content) }; XCTFail("it ended well") } catch {}
        XCTAssertFalse(session.isResponding)
    }
}
