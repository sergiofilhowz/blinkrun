import XCTest
import UniformTypeIdentifiers

/// What a localized text says of the values between its words, and what the disk says of a file.
final class ToldTests: XCTestCase {
    private typealias Told = AttributeScopes.FoundationAttributes.LocalizedStringArgumentAttributes
    private func part<K: AttributedStringKey>(_ s: AttributedString, _: K.Type) -> (String, K.Value)? {
        for r in s.runs { if let v = r.attributes[K.self] { return (String(s[r.range].characters), v) } }
        return nil
    }

    func testAValueInATextIsKnownAsWhatItIs() throws {
        let d = Date(timeIntervalSince1970: 0), to = d.addingTimeInterval(864_000)
        let one = part(AttributedString(localized: "\(d, format: .iso8601) a"), Told.LocalizedDateArgumentAttribute.self)
        XCTAssertEqual(one?.0, "1970-01-01T00:00:00Z")
        XCTAssertEqual(one?.1, d)
        XCTAssertEqual(part(AttributedString(localized: "\(d..<to, format: .interval) a"), Told.LocalizedDateIntervalArgumentAttribute.self)?.1, d..<to)
        let u = try XCTUnwrap(URL(string: "https://a.b"))
        let link = AttributedString(localized: "\(u, format: .url) a")
        XCTAssertEqual(link.runs.first?.link, u)
        XCTAssertEqual(link.runs.count, 2)
        XCTAssertNotNil(part(AttributedString(localized: "\(1234, format: .number.attributed) a"), Told.LocalizedNumericArgumentAttribute.self))
    }

    func testWhatIsSaidOfTheWordsAroundATextGoesBeforeItsOwn() {
        var g = AttributedString("red green")
        g[g.range(of: "green")!].inlinePresentationIntent = .code
        let s = AttributedString(localized: "a **b \(g)** c")
        XCTAssertEqual(s.runs.map { $0.inlinePresentationIntent?.rawValue ?? 0 }, [0, 2, 0])
        XCTAssertEqual("\(InlinePresentationIntent.code)", "NSInlinePresentationIntent(rawValue: 4)")
    }

    func testWordsAreBentUnlessItIsSaidOtherwise() {
        XCTAssertTrue(AttributedString.LocalizationOptions().inflect)
        var o = AttributedString.LocalizationOptions()
        o.inflect = false
        XCTAssertEqual(String(AttributedString(localized: "^[\(3) cup](inflect: true)").characters), "3 cups")
        XCTAssertEqual(String(AttributedString(localized: "^[\(3) cup](inflect: true)", options: o).characters), "3 cup")
        o.inflect = true
        o.concepts = [.termsOfAddress([.feminine])]
        // (Nothing in English goes with somebody, on a simulator.)
        XCTAssertEqual(String(AttributedString(localized: "^[they](inflect: true, referentConcept: 1) came", options: o).characters), "they came")
        XCTAssertEqual(String(AttributedString(localized: "^[Bienvenido](inflect: true, agreeWithConcept: 1, inflectionAlternative: 'Hola')", options: o).characters), "Hola")
    }

    func testTheKindOfAFileIsKnownWhenOnlyThatIsAskedFor() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("told")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("a.txt"), link = folder.appendingPathComponent("l")
        try Data("hello".utf8).write(to: file)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)
        func kind(_ u: URL) throws -> [String?] {
            let v = try u.resourceValues(forKeys: [.contentTypeKey, .localizedTypeDescriptionKey])
            return [v.contentType?.identifier, v.localizedTypeDescription]
        }
        XCTAssertEqual(try kind(file), ["public.plain-text", "text"])
        XCTAssertEqual(try kind(folder), ["public.folder", "Folder"])
        XCTAssertEqual(try kind(link), ["public.symlink", "Alias"])
        XCTAssertEqual(try file.resourceValues(forKeys: [.typeIdentifierKey]).typeIdentifier, "public.plain-text")
        XCTAssertEqual(try link.resourceValues(forKeys: [.isAliasFileKey]).isAliasFile, true)
        XCTAssertEqual(try file.resourceValues(forKeys: [.isAliasFileKey]).isAliasFile, false)
        XCTAssertEqual(try folder.appendingPathComponent("none").resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, false)
        XCTAssertThrowsError(try folder.appendingPathComponent("none").resourceValues(forKeys: [.nameKey]))
        // With another name the address goes on to say the old one.
        var moved = file, new = URLResourceValues()
        new.name = "b.txt"
        try moved.setResourceValues(new)
        XCTAssertEqual(moved.lastPathComponent, "a.txt")
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent("b.txt").path))
    }
}
