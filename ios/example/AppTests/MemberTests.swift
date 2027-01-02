import XCTest
import Foundation
import OSLog
import SwiftUI

/// Members of types that everyone has and that few ask for, as an iPhone has them.
final class MemberTests: XCTestCase {
    // MARK: Messages of a log

    private struct Point: CustomStringConvertible { var description: String { "point" } }
    func testALogWritesItsMessagesAndGivesThemBack() throws {
        let log = Logger(subsystem: "blinkrun.members", category: "log"), name = "secret", x = 3.14159, n = 42
        log.notice("\(x, format: .fixed(precision: 2), privacy: .public) \(n) \(UInt(255), format: .hex(includePrefix: true)) \(name, privacy: .public) \(true)")
        log.error("[\(n, align: .right(columns: 5))] [\(name, align: .left(columns: 8), privacy: .public)] \(Point(), privacy: .public)")
        os_log("old %{public}@ %d", log: OSLog(subsystem: "blinkrun.members", category: "log"), type: .error, "way" as NSString, 7)
        let all = try OSLogStore(scope: .currentProcessIdentifier).getEntries(matching: NSPredicate(format: "subsystem == %@", "blinkrun.members")).compactMap { $0 as? OSLogEntryLog }
        XCTAssertEqual(all.suffix(3).map(\.composedMessage), ["3.14 42 0xff secret true", "[   42] [secret  ] point", "old way 7"])
        XCTAssertEqual(all.suffix(3).map(\.level), [.notice, .error, .error])
    }
    func testALockThatSaysWhoHasIt() {
        let lock = OSAllocatedUnfairLock(initialState: 1)
        lock.withLock { $0 += 1; lock.precondition(.owner) }
        lock.precondition(.notOwner)
        XCTAssertEqual(lock.withLockIfAvailable { $0 }, 2)
    }

    // MARK: The parts of a date, which nobody makes a moment of

    func testThePartsOfADateAreWrittenAsTheyAre() throws {
        let c = DateComponents(year: 2024, month: 2, day: 31, hour: 24, minute: 5, second: 9)
        XCTAssertEqual(c.formatted(.iso8601), "2024-02-31T24:05:09Z")
        XCTAssertEqual(DateComponents().formatted(.iso8601), "1970-01-01T00:00:00Z")
        XCTAssertEqual(DateComponents(month: 3).formatted(.http), "Sun, 01 Mar 2000 00:00:00 GMT")
        let read = try DateComponents("2024-02-30T13:05:09.5Z", strategy: .iso8601)
        XCTAssertEqual([read.year, read.month, read.day, read.hour, read.nanosecond], [2024, 2, 30, 13, 500_000_000])
        XCTAssertEqual(read.calendar?.identifier, .iso8601)
        XCTAssertEqual(try DateComponents("Mon, 29 Feb 2024 13:05:09 GMT", strategy: .http).weekday, 2)
        XCTAssertThrowsError(try DateComponents("2024-13-01T00:00:00Z", strategy: .iso8601))
    }
    func testADateIsSpokenOfByHowFarItIsOrByItsName() {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .gmt
        let d = Date(timeIntervalSinceReferenceDate: 731_337_845), s = SystemFormatStyle.DateReference.reference(to: d, allowedFields: [.year, .month, .day, .hour, .minute], maxFieldCount: 2, thresholdField: .hour).locale(Locale(identifier: "en_US")).calendar(c).timeZone(.gmt)
        func said(_ seconds: Double) -> String { String(s.format(d + seconds).characters).replacingOccurrences(of: "\u{202F}", with: " ") }
        XCTAssertEqual([-69_120_000, -5_577_845, -393_845, -84_599, -3_569, 0, 30, 31, 172_800].map(said), ["March 2024", "Tuesday, March 5", "Tuesday 5, 1 PM", "in 23 hours", "in 59 minutes", "now", "now", "1 minute ago", "Tuesday 5, 1 PM"])
        XCTAssertEqual(s.discreteInput(after: d - 5_577_845)?.timeIntervalSince(d), -393_845)
    }

    // MARK: XML

    private final class Hearer: NSObject, XMLParserDelegate {
        var heard: [String] = []
        func parser(_ p: XMLParser, foundInternalEntityDeclarationWithName n: String, value: String?) { heard.append("\(n)=\(value ?? "")") }
        func parser(_ p: XMLParser, foundAttributeDeclarationWithName n: String, forElement e: String, type: String?, defaultValue: String?) { heard.append("\(e).\(n)=\(defaultValue ?? "-")") }
        func parser(_ p: XMLParser, didStartElement e: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) { heard.append("<\(e)\(attributes.sorted { $0.key < $1.key }.map { " \($0.key)=\($0.value)" }.joined())>") }
        func parser(_ p: XMLParser, didEndElement e: String, namespaceURI: String?, qualifiedName: String?) { heard.append("</\(e)>") }
        func parser(_ p: XMLParser, foundCharacters s: String) { heard.append(s) }
    }
    func testWhatAnXMLFileSaysOfItselfIsReadAndTold() {
        func heard(_ s: String) -> [String] { let p = XMLParser(data: Data(s.utf8)), h = Hearer(); p.delegate = h; p.parse(); return h.heard }
        XCTAssertEqual(heard(#"<!DOCTYPE a [<!ENTITY e "o<b>w</b>n">]><a>x&e;y</a>"#), ["e=o<b>w</b>n", "<a>", "x", "<b>", "w", "</b>", "n", "y", "</a>"])
        XCTAssertEqual(heard(#"<!DOCTYPE a [<!ENTITY e "own">]><a k="x&e;y"/>"#), ["e=own", "<a k=xowny>", "</a>"])
        XCTAssertEqual(heard(#"<!DOCTYPE a [<!ATTLIST a k CDATA "usual">]><a/>"#), ["a.k=usual", "<a k=usual>", "</a>"])
    }

    // MARK: Files that several have open

    private final class Shower: NSObject, NSFilePresenter, @unchecked Sendable {
        let presentedItemURL: URL?, presentedItemOperationQueue = OperationQueue()
        private let lock = NSLock()
        private var all: [String] = []
        init(_ u: URL) { presentedItemURL = u }
        func add(_ s: String) { lock.withLock { all.append(s) } }
        var heard: [String] { lock.withLock { all } }
        func relinquishPresentedItem(toWriter writer: @escaping @Sendable ((@Sendable () -> Void)?) -> Void) { add("writer"); writer { self.add("again") } }
        func savePresentedItemChanges(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { add("save"); completionHandler(nil) }
        func relinquishPresentedItem(toReader reader: @escaping @Sendable ((@Sendable () -> Void)?) -> Void) { add("reader"); reader(nil) }
    }
    func testWhoShowsAFileIsAskedBeforeItIsReadOrWritten() throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), p = Shower(u)
        try Data("a".utf8).write(to: u)
        NSFileCoordinator.addFilePresenter(p)
        defer { NSFileCoordinator.removeFilePresenter(p); try? FileManager.default.removeItem(at: u) }
        NSFileCoordinator().coordinate(readingItemAt: u, error: nil) { _ in p.add("read") }
        XCTAssertEqual(p.heard, ["reader", "save", "read"])
        NSFileCoordinator().coordinate(writingItemAt: u, error: nil) { _ in p.add("written") }
        p.presentedItemOperationQueue.waitUntilAllOperationsAreFinished()
        XCTAssertEqual(p.heard.filter { $0 != "save" }, ["reader", "read", "writer", "written", "again"])
    }
    func testAFolderIsReadAsOneFileToBeSent() throws {
        let top = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: top, withIntermediateDirectories: true)
        try Data("hello".utf8).write(to: top.appendingPathComponent("é.txt"))
        defer { try? FileManager.default.removeItem(at: top) }
        var start: [UInt8] = [], ending = ""
        NSFileCoordinator().coordinate(readingItemAt: top, options: .forUploading, error: nil) { u in start = (try? Data(contentsOf: u)).map { Array($0.prefix(4)) } ?? []; ending = u.pathExtension }
        XCTAssertEqual(start, [0x50, 0x4B, 3, 4])
        XCTAssertEqual(ending, "zip")
    }

    // MARK: What is kept while there is room

    private final class Leaf: NSObject, NSDiscardableContent, NSCacheDelegate {
        nonisolated(unsafe) var seen: [String] = []
        func beginContentAccess() -> Bool { true }
        func endContentAccess() {}
        func discardContentIfPossible() { seen.append("discard") }
        func isContentDiscarded() -> Bool { false }
        func cache(_ c: NSCache<AnyObject, AnyObject>, willEvictObject o: Any) { seen.append("evict") }
    }
    func testACacheTellsWhatItLetsGo() {
        let c = NSCache<NSString, Leaf>(), a = Leaf(), d = Leaf()
        c.delegate = d
        c.setObject(a, forKey: "a")
        c.setObject(a, forKey: "a")
        XCTAssertEqual(d.seen, [])
        c.removeObject(forKey: "a")
        XCTAssertEqual(a.seen, ["discard"])
        XCTAssertEqual(d.seen, ["evict"])
    }

    // MARK: Small ones

    private struct Kept: CodableWithConfiguration {
        enum How { case short, long }
        enum Key: String, CodingKey { case n, number }
        let n: Int
        init(_ n: Int) { self.n = n }
        func encode(to e: any Encoder, configuration: How) throws { var c = e.container(keyedBy: Key.self); try c.encode(n, forKey: configuration == .short ? .n : .number) }
        init(from d: any Decoder, configuration: How) throws { n = try d.container(keyedBy: Key.self).decode(Int.self, forKey: configuration == .short ? .n : .number) }
    }
    func testAPropertyListIsWrittenInOneWayOrAnother() throws {
        let data = try PropertyListEncoder().encode(Kept(5), configuration: .long)
        XCTAssertEqual(try PropertyListDecoder().decode(Kept.self, from: data, configuration: .long).n, 5)
        XCTAssertThrowsError(try PropertyListDecoder().decode(Kept.self, from: data, configuration: .short))
    }
    func testOneConditionOfSeveral() throws {
        let small = #Predicate<Int> { $0 < 5 }, even = #Predicate<Int> { $0 % 2 == 0 }
        XCTAssertEqual(try [1, 2, 6, 7].filter(Predicate(all: [small, even])), [2])
        XCTAssertEqual(try [1, 2, 6, 7].filter(Predicate(any: [small, even])), [1, 2, 6])
    }
    func testClassesGoByTheirNamesInObjectiveC() {
        XCTAssertTrue(NSClassFromString("NSProgress") === Progress.self)
        XCTAssertTrue(NSClassFromString("NSOperationQueue") === OperationQueue.self)
        for name in ["NSNothing", "Progress", "Foundation.Progress", "Foundation.Bundle", "UIKit.UILabel"] { XCTAssertNil(NSClassFromString(name), name) }
    }
    func testAnIdentifierOfGivenNumbersAndSetsOfObjects() {
        let a = NSHashTable<NSString>(), b = NSHashTable<NSString>()
        for s in ["x", "y"] as [NSString] { a.add(s) }
        b.add("x")
        XCTAssertTrue(b.isSubset(of: a))
        a.minus(b)
        XCTAssertEqual(a.allObjects, ["y"])
        XCTAssertEqual(String.Encoding(ianaName: "iso-8859-1"), .isoLatin1)
    }
}
