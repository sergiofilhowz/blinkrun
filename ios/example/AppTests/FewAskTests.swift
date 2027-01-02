import SwiftUI
import XCTest

/// Small things that few apps ask for, as an iPhone answered them
final class FewAskTests: XCTestCase {
    private final class Counter: NSObject { var n = 0 }
    @MainActor private func set(_ u: UndoManager, _ c: Counter, _ n: Int) { let was = c.n; c.n = n; u.registerUndo(withTarget: c) { c in MainActor.assumeIsolated { self.set(u, c, was) } } }

    @MainActor func testGroupsThatAreOpenCountWhatWasClosedInThem() {
        let u = UndoManager(), c = Counter()
        u.groupsByEvent = false
        u.beginUndoGrouping()
        set(u, c, 1)
        XCTAssertTrue(u.canUndo)
        XCTAssertEqual(u.undoCount, 0)
        u.beginUndoGrouping(); set(u, c, 2); u.endUndoGrouping()
        XCTAssertEqual(u.undoCount, 1)
        u.endUndoGrouping()
        XCTAssertEqual(u.undoCount, 1)
        u.undo()
        XCTAssertEqual(c.n, 0)
        XCTAssertEqual([u.undoCount, u.redoCount], [0, 1])
        u.redo()
        XCTAssertEqual(c.n, 2)
        // An empty group is undone to nothing.
        u.beginUndoGrouping(); u.endUndoGrouping()
        XCTAssertEqual(u.undoCount, 2)
        u.undo()
        XCTAssertEqual([u.undoCount, u.redoCount], [1, 0])
    }

    func testHolesOfAnAddress() {
        func filled(_ s: String, _ v: String = "a/b?c#d") -> String? { URL.Template(s).flatMap { URL(template: $0, variables: [.init("v"): .text(v)]) }?.absoluteString }
        XCTAssertEqual(filled("https://x.y/a b{v}", "é"), "https://x.y/a%20b%C3%A9")
        XCTAssertEqual(filled("https://x.y/{v}"), "https://x.y/a%2Fb%3Fc%23d")
        XCTAssertEqual(filled("https://x.y/{+v}"), "https://x.y/a/b?c#d")
        XCTAssertEqual(filled("https://x.y/{#v}"), "https://x.y/#a/b?c%23d")
        XCTAssertEqual(filled("https://x.y/{v:02}", "abc"), "https://x.y/ab")
        XCTAssertNil(URL.Template("https://x.y/{v.w}"))
        XCTAssertNil(URL.Template("https://x.y/{%41}"))
    }

    func testWhatIsTheSameToAPredicate() {
        func holds(_ f: String, _ a: String, _ b: String) -> Bool { NSPredicate(format: f, b).evaluate(with: a) }
        // Letter by letter as they are written, if nothing else is said
        XCTAssertFalse(holds("SELF == %@", "é", "e\u{301}"))
        XCTAssertTrue(holds("SELF ==[cd] %@", "é", "E"))
        XCTAssertTrue(holds("SELF ==[cd] %@", "ß", "ss"))
        XCTAssertTrue(holds("SELF ==[cd] %@", "ａ", "a"))
        XCTAssertFalse(holds("SELF ==[cd] %@", "x²", "x2"))
        XCTAssertTrue(holds("SELF LIKE[cd] %@", "x²", "x2"))
        // And found as NSString finds it: a digit in every writing, one face in a family
        XCTAssertTrue(holds("SELF CONTAINS %@", "١٢٣", "1"))
        XCTAssertTrue(holds("SELF BEGINSWITH[c] %@", "１２", "1"))
        XCTAssertTrue(("١٢٣" as NSString).hasPrefix("1"))
        XCTAssertFalse("١٢٣".hasPrefix("1"))
        XCTAssertEqual(("a\r\nb" as NSString).components(separatedBy: "\r"), ["a", "\nb"])
        XCTAssertEqual("a\r\nb".components(separatedBy: "\r"), ["a\r\nb"])
        XCTAssertEqual("👍🏽".compare("👍", options: .diacriticInsensitive), .orderedSame)
    }

    func testPartsOfTheWorld() {
        XCTAssertEqual(Locale.Region("419").subRegions.map(\.identifier), ["013", "029", "005"])
        XCTAssertEqual(Locale.Region("EU").subRegions.count, 27)
        XCTAssertEqual(Locale.Region("AQ").continent?.identifier, "009")
        XCTAssertNil(Locale.Region("150").continent)
        XCTAssertTrue(Locale.Region("150").isISORegion)
        XCTAssertTrue(Locale.Script("latn").isISOScript)
        XCTAssertFalse(Locale.Script("Qaaa").isISOScript)
        XCTAssertEqual(Locale.windowsLocaleCode(fromIdentifier: "pt_BR"), 1046)
        XCTAssertEqual(Locale.identifier(fromWindowsLocaleCode: 1034), "es_ES@collation=traditional")
        XCTAssertNil(Locale.identifier(fromWindowsLocaleCode: 99999))
    }

    func testChangesOfAList() {
        let d = NSOrderedCollectionDifference(changes: [NSOrderedCollectionChange(object: "q", type: .insert, index: 2), NSOrderedCollectionChange(object: "b", type: .remove, index: 1), NSOrderedCollectionChange(object: "r", type: .insert, index: 0)])
        XCTAssertEqual(d.insertions.map(\.index), [0, 2])
        XCTAssertTrue(d.description.hasSuffix("(2 insertions, 1 removal)"))
    }

    @MainActor func testWhatWaitsForAnIdleMoment() {
        let c = NotificationCenter(), q = NotificationQueue(notificationCenter: c), n = Notification.Name("few"), heard = Heard()
        let o = c.addObserver(forName: n, object: nil, queue: nil) { heard.all.append($0.userInfo?["n"] as? Int ?? 0) }
        defer { c.removeObserver(o) }
        func note(_ i: Int) -> Notification { Notification(name: n, userInfo: ["n": i]) }
        // One that doesn't wait takes its place; of two alike the first stays.
        q.enqueue(note(1), postingStyle: .whenIdle); q.enqueue(note(2), postingStyle: .asap); q.enqueue(note(3), postingStyle: .asap)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        XCTAssertEqual(heard.all, [2])
    }
    private final class Heard: @unchecked Sendable { var all: [Int] = [] }

    @MainActor func testAValueThatAnActivityCarries() throws {
        struct Place: Codable, Equatable { var id = 5, name = "x", at = Date(timeIntervalSinceReferenceDate: 5), link = URL(string: "a:b")!, more: [String: Int] = ["k": 1] }
        let a = NSUserActivity(activityType: "a.b")
        a.userInfo = ["before": 1]
        try a.setTypedPayload(Place())
        XCTAssertEqual(a.userInfo?["id"] as? Int, 5)
        XCTAssertEqual(a.userInfo?["at"] as? Date, Date(timeIntervalSinceReferenceDate: 5))
        XCTAssertNil(a.userInfo?["before"])
        XCTAssertEqual(try a.typedPayload(Place.self), Place())
        XCTAssertThrowsError(try a.setTypedPayload([1, 2])) { XCTAssertEqual($0 as? NSUserActivity.TypedPayloadError, .encodingError) }
        XCTAssertEqual(a.userInfo?["id"] as? Int, 5)
    }

    func testPartsOfSizesAndOfTexts() {
        var style = Measurement<UnitInformationStorage>.AttributedStyle.ByteCount(style: .decimal, allowedUnits: .all, spellsOutZero: false, includesActualByteCount: false, locale: Locale(identifier: "en_US"))
        let s = style.format(Measurement(value: 1.5, unit: .megabytes))
        XCTAssertEqual(String(s.characters), "1.5 MB")
        XCTAssertEqual(s.runs.map { $0.byteCount != nil }, [true, true, true, false, true])
        style.spellsOutZero = true
        XCTAssertEqual(String(style.format(Measurement(value: 0, unit: .bytes)).characters), "Zero kB")
        var t = AttributedString("one two three")
        let parts = RangeSet([t.range(of: "one")!, t.range(of: "three")!])
        t[parts].foundation.link = URL(string: "a:b")
        XCTAssertEqual(t.runs.map { $0.link != nil }, [true, false, true])
        XCTAssertEqual(String(AttributedString(t[parts][t.range(of: "two three")!]).characters), "three")
    }
}
/// What the styles of Foundation are in JSON, and how they are told of.
final class StyleShapeTests: XCTestCase {
    private func json(_ v: some Encodable) throws -> String { let e = JSONEncoder(); e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]; return String(decoding: try e.encode([v]), as: UTF8.self) }
    func testAddresses() throws {
        XCTAssertEqual(try json(URL.FormatStyle.Component.host), "[8]")
        XCTAssertEqual(try json(URL.FormatStyle.ComponentDisplayOption.omitWhen(.host, matches: ["a.b"])), #"[{"condition":{"component":8,"requirements":["a.b"]},"option":0}]"#)
        XCTAssertEqual(try json(URL.FormatStyle.HostDisplayOption.omitSpecificSubdomains(["www"], includeMultiLevelSubdomains: true)), #"[{"omitMultiLevelSubdomains":true,"omitSpecificSubdomains":["www"],"option":{"displayed":{}}}]"#)
        XCTAssertEqual("\(URL.FormatStyle.ComponentDisplayOption.displayWhen(.user, matches: ["a"]))", #"displayed(condition: if username matches ["a"])"#)
        let style = URL.FormatStyle(host: .omitSpecificSubdomains(["www"], when: .scheme, matches: ["https"]), path: .omitWhen(.host, matches: ["www.a.b"]))
        XCTAssertEqual(style.format(URL(string: "https://www.a.b/c")!), "https://a.b"); XCTAssertEqual(style.format(URL(string: "ftp://www.a.c/c")!), "ftp://www.a.c/c")
    }
    func testNamesAndDays() throws {
        XCTAssertEqual(try json(PersonNameComponents()), "[{}]")
        XCTAssertEqual(try json(PersonNameComponents(givenName: "Ana", phoneticRepresentation: PersonNameComponents(givenName: "ana"))), #"[{"givenName":"Ana","phoneticRepresentation":{"givenName":"ana"}}]"#)
        XCTAssertEqual(try json(PersonNameComponents.FormatStyle(style: .long, locale: Locale(identifier: "en_US"))), #"[{"locale":{"current":0,"identifier":"en_US"},"style":3}]"#)
        XCTAssertTrue(try json(Date.VerbatimFormatStyle(format: "\(year: .defaultDigits)", timeZone: .gmt, calendar: Calendar(identifier: .gregorian))).contains(#""formatPattern":"y""#))
        XCTAssertTrue(try json(Locale.current).contains(#""current":1"#)); XCTAssertTrue(try json(Locale.current).contains(#""preferences":{"#))
    }
}
