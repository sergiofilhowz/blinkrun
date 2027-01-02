import XCTest
import Foundation

/// What Foundation has for the few who need it: predicates put together by hand, addresses with holes, archives that somebody listens to.
final class SeldomTests: XCTestCase {
    typealias E = PredicateExpressions
    struct Item { var name: String, size: Int, tags: [String], note: String?, ages: [String: Int] }
    let items = [Item(name: "Ábaco", size: 3, tags: ["a", "b"], note: nil, ages: ["x": 1]), Item(name: "Bola", size: 10, tags: [], note: "round", ages: [:]), Item(name: "casa", size: -2, tags: ["b"], note: "big", ages: ["x": 5])]
    private func says(_ p: Predicate<Item>) -> String { items.map { i in do { return try p.evaluate(i) ? "1" : "0" } catch { return "x" } }.joined() }

    func testAPredicateIsPutTogetherByHand() throws {
        XCTAssertEqual(says(Predicate { E.build_Equal(lhs: E.build_KeyPath(root: E.build_Arg($0), keyPath: \.size), rhs: E.build_Arg(3)) }), "100")
        XCTAssertEqual(says(Predicate { E.build_Comparison(lhs: E.build_KeyPath(root: E.build_Arg($0), keyPath: \.size), rhs: E.build_Arg(5), op: .lessThan) }), "101")
        XCTAssertEqual(says(Predicate { E.build_localizedStandardContains(E.build_KeyPath(root: E.build_Arg($0), keyPath: \.name), E.build_Arg("aba")) }), "100")
        XCTAssertEqual(says(Predicate { E.build_contains(E.build_KeyPath(root: E.build_Arg($0), keyPath: \.tags), where: { E.build_Equal(lhs: E.build_Arg($0), rhs: E.build_Arg("b")) }) }), "101")
        XCTAssertEqual(says(Predicate { E.build_Equal(lhs: E.build_ForcedUnwrap(E.build_KeyPath(root: E.build_Arg($0), keyPath: \.note)), rhs: E.build_Arg("big")) }), "x01")
        XCTAssertEqual(says(Predicate { E.build_contains(E.build_ClosedRange(lower: E.build_Arg(0), upper: E.build_Arg(3)), E.build_KeyPath(root: E.build_Arg($0), keyPath: \.size)) }), "100")
        XCTAssertEqual(says(Predicate { E.build_Comparison(lhs: E.build_subscript(E.build_KeyPath(root: E.build_Arg($0), keyPath: \.ages), E.build_Arg("x"), default: E.build_Arg(9)), rhs: E.build_Arg(4), op: .greaterThan) }), "011")
        let small = #Predicate<Item> { $0.size < 5 }
        XCTAssertEqual(says(Predicate { E.build_Negation(E.build_evaluate(E.build_Arg(small), E.build_Arg($0))) }), "010")
        let v = E.Variable<Int>(), twice = E.Arithmetic(lhs: v, rhs: E.Value(2), op: .multiply)
        XCTAssertEqual(try twice.evaluate(PredicateBindings((v, 21))), 42)
        XCTAssertThrowsError(try twice.evaluate(PredicateBindings()))
    }

    /// Of the examples in RFC 6570
    func testAnAddressWithHoles() throws {
        let given: [(String, URL.Template.Value)] = [("who", "fred"), ("hello", "Hello World!"), ("x", "1024"), ("y", "768"), ("empty", ""), ("path", "/foo/bar"), ("list", .list(["red", "green", "blue"])), ("keys", .associativeList([("semi", ";"), ("dot", "."), ("comma", ",")]))]
        let v = Dictionary(uniqueKeysWithValues: given.map { (URL.Template.VariableName($0.0), $0.1) })
        for (form, filled) in [
            ("{who}", "fred"), ("{hello}", "Hello%20World%21"), ("{+hello}", "Hello%20World!"), ("a{#path,x}/here", "a#/foo/bar,1024/here"), ("{x,y}", "1024,768"), ("{who:3}", "fre"), ("{/list*}", "/red/green/blue"), ("X{.list}", "X.red,green,blue"),
            ("{;x,y,empty}", ";x=1024;y=768;empty"), ("{?x,y,empty}", "?x=1024&y=768&empty="), ("{?none,y}", "?y=768"), ("?fixed=yes{&x}", "?fixed=yes&x=1024"), ("{?keys*}", "?semi=%3B&dot=.&comma=%2C"), ("{?keys}", "?keys=semi,%3B,dot,.,comma,%2C"), ("{list*}", "red,green,blue"),
        ] { XCTAssertEqual(URL(template: try XCTUnwrap(URL.Template("https://a.com/" + form)), variables: v)?.absoluteString, "https://a.com/" + filled, form) }
        for bad in ["{", "}", "{}", "{a", "{a b}", "{a:0}", "{a:10000}"] { XCTAssertNil(URL.Template("https://a.com/" + bad), bad) }
    }

    private final class Listener: NSObject, NSKeyedArchiverDelegate, NSKeyedUnarchiverDelegate {
        var seen: [String] = []
        func archiver(_ a: NSKeyedArchiver, willEncode o: Any) -> Any? { o as? String == "old" ? "new" : o }
        func archiverWillFinish(_ a: NSKeyedArchiver) { seen.append("ends") }
        func archiverDidFinish(_ a: NSKeyedArchiver) { seen.append("ended") }
        func unarchiver(_ u: NSKeyedUnarchiver, didDecode o: Any?) -> Any? { if let s = o as? String { seen.append(s) }; return o }
    }
    func testWhoListensToAnArchive() throws {
        let l = Listener(), a = NSKeyedArchiver(requiringSecureCoding: true)
        a.delegate = l
        a.encode("old" as NSString, forKey: "a")
        a.encode(Data([1, 2, 3]))
        a.finishEncoding()
        XCTAssertEqual(l.seen, ["ends", "ended"])
        let u = try NSKeyedUnarchiver(forReadingFrom: a.encodedData)
        u.delegate = l
        XCTAssertEqual(u.decodeObject(of: NSString.self, forKey: "a"), "new")
        XCTAssertEqual(u.decodeData(), Data([1, 2, 3]))
        XCTAssertEqual(l.seen.last, "new")
    }

    func testFoldersComeBackAfterWhatIsInThem() throws {
        let top = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: top) }
        try FileManager.default.createDirectory(at: top.appendingPathComponent("a/b"), withIntermediateDirectories: true)
        try Data().write(to: top.appendingPathComponent("a/b/f"))
        let e = try XCTUnwrap(FileManager.default.enumerator(at: top, includingPropertiesForKeys: nil, options: .includesDirectoriesPostOrder))
        var all: [String] = []
        while let u = e.nextObject() as? URL { all.append(u.lastPathComponent + (e.isEnumeratingDirectoryPostOrder ? "<" : "")) }
        XCTAssertEqual(all, ["a", "b", "f", "b<", "a<"])
    }

    func testNumbersWithFewGroupsAndNamesInPieces() {
        let f = NumberFormatter()
        (f.numberStyle, f.locale) = (.decimal, Locale(identifier: "en_US"))
        f.minimumGroupingDigits = 2
        XCTAssertEqual([1234, 12345].map { f.string(from: $0) }, ["1234", "12,345"])
        let n = PersonNameComponentsFormatter().annotatedString(from: PersonNameComponents(givenName: "Ana", familyName: "Lima"))
        XCTAssertEqual(n.string, "Ana Lima")
        XCTAssertEqual(n.attribute(NSAttributedString.Key(NSPersonNameComponentKey), at: 5, effectiveRange: nil) as? String, NSPersonNameComponentFamilyName)
    }

    @MainActor func testAnUndoManagerTellsByMessages() {
        let u = UndoManager()
        u.groupsByEvent = false
        var seen: [String] = []
        let a = NotificationCenter.default.addObserver(of: u, for: .didCloseUndoGroup) { seen.append("closed \($0.groupIsDiscardable)") }, b = NotificationCenter.default.addObserver(of: UndoManager.self, for: .didUndoChange) { _ in seen.append("undone") }
        u.beginUndoGrouping()
        u.registerUndo(withTarget: self) { _ in seen.append("undo") }
        u.endUndoGrouping()
        u.undo()
        XCTAssertEqual(seen, ["closed false", "undo", "undone"])
        NotificationCenter.default.removeObserver(a)
        NotificationCenter.default.removeObserver(b)
    }
    func testARuleThatRepeatsIsWrittenInShort() throws {
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = .gmt
        var rule = Calendar.RecurrenceRule(calendar: calendar, frequency: .monthly, end: .afterOccurrences(2))
        rule.weekdays = [.nth(2, .friday)]; rule.months = [2, 3, 4]
        let text = try JSONSerialization.jsonObject(with: JSONEncoder().encode(rule)) as? [String: Any]
        XCTAssertEqual(text?["end"] as? [String: Int], ["count": 2])
        XCTAssertEqual(text?["frequency"] as? Int, 5)
        XCTAssertEqual(text?["months"] as? [Int], [2, 3, 4])
        XCTAssertEqual((text?["weekdays"] as? [[String: Any]])?.first as NSDictionary?, ["n": 2, "weekday": "fri"])
        XCTAssertEqual(try JSONDecoder().decode(Calendar.RecurrenceRule.self, from: JSONEncoder().encode(rule)), rule)
        // Of a range only what is in it counts.
        let start = Date(timeIntervalSince1970: 1_704_067_200), days = Calendar.RecurrenceRule(calendar: calendar, frequency: .daily, end: .afterOccurrences(2))
        XCTAssertEqual(Array(days.recurrences(of: start, in: start.addingTimeInterval(86400 * 3)..<start.addingTimeInterval(86400 * 9))).map { $0.timeIntervalSince(start) / 86400 }, [3, 4])
    }
    func testAResourceWithoutATag() async {
        let request = NSBundleResourceRequest(tags: ["nobody"])
        XCTAssertEqual(request.loadingPriority, 0.5)
        let there = await request.conditionallyBeginAccessingResources()
        XCTAssertFalse(there)
        do { try await request.beginAccessingResources(); XCTFail("found") } catch { XCTAssertEqual((error as NSError).code, NSBundleOnDemandResourceInvalidTagError) }
    }
}
