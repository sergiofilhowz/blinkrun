import UIKit
import XCTest

private class Person: NSObject {
    @objc dynamic var first = "a", last = "b"
    @objc dynamic var friend: Person?
    @objc dynamic var tags: [String] = []
    @objc var still = 1
    @objc dynamic var full: String { "\(first) \(last)" }
    @objc class func keyPathsForValuesAffectingFull() -> Set<String> { ["first", "last"] }
    @objc dynamic var byHand = 0
    override class func automaticallyNotifiesObservers(forKey key: String) -> Bool { key != "byHand" }
    @objc nonisolated(unsafe) static var heard: [String] = []
    @objc class func hear(_ n: Notification) { heard.append(n.name.rawValue) }
}
private final class Watcher: NSObject {
    var seen: [String] = []
    override func observeValue(forKeyPath path: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        let kind = NSKeyValueChange(rawValue: change?[.kindKey] as? UInt ?? 0)
        seen.append("\(path ?? "") \(kind.map { "\($0.rawValue)" } ?? "?") \(change?[.oldKey] ?? "-") \(change?[.newKey] ?? "-") \((change?[.indexesKey] as? IndexSet).map { Array($0) } ?? [])")
    }
    func take() -> [String] { defer { seen = [] }; return seen }
}

/// Who watches the keys of objects: an app's own, and those of Apple's classes.
@MainActor final class WatchingTests: XCTestCase {
    private let w = Watcher()

    func testAKeyThatDependsOnOthers() {
        let p = Person()
        p.addObserver(w, forKeyPath: "full", options: [.old, .new], context: nil)
        var seen: [String] = []
        let token = p.observe(\.full, options: [.old, .new]) { seen.append("\($0.full) \($1.oldValue ?? "") > \($1.newValue ?? "")") }
        p.first = "c"
        p.setValue("d", forKey: "last")
        p.friend = Person()
        XCTAssertEqual(w.take(), ["full 1 a b c b []", "full 1 c b c d []"])
        XCTAssertEqual(seen, ["c b a b > c b", "c d c b > c d"])
        token.invalidate()
        p.removeObserver(w, forKeyPath: "full")
        p.first = "e"
        XCTAssertEqual(w.take() + seen.dropFirst(2), [])
    }
    func testAPathOfKeys() {
        let p = Person(), f = Person(), g = Person()
        (f.first, g.first) = ("f", "g")
        p.addObserver(w, forKeyPath: "friend.first", options: [.old, .new], context: nil)
        var seen: [String?] = []
        let token = p.observe(\.friend?.first, options: [.initial]) { o, _ in seen.append(o.friend?.first) }
        p.friend = f
        f.first = "ff"
        p.friend = g
        f.first = "nobody hears this"
        p.friend = nil
        XCTAssertEqual(w.take(), ["friend.first 1 <null> f []", "friend.first 1 f ff []", "friend.first 1 ff g []", "friend.first 1 g <null> []"])
        XCTAssertEqual(seen, [nil, "f", "ff", "g", nil])
        token.invalidate()
        p.removeObserver(w, forKeyPath: "friend.first")
    }
    func testByHandAndByParts() {
        let p = Person()
        for k in ["byHand", "still", "tags"] { p.addObserver(w, forKeyPath: k, options: [.old, .new], context: nil) }
        p.byHand = 1
        p.still = 2
        XCTAssertEqual(w.take(), [])
        p.willChangeValue(for: \.byHand); p.byHand = 2; p.didChangeValue(for: \.byHand)
        p.setValue(3, forKey: "still")
        XCTAssertEqual(w.take(), ["byHand 1 1 2 []", "still 1 2 3 []"])
        let tags = p.mutableArrayValue(forKey: "tags")
        tags.add("a"); tags.insert("b", at: 0); tags[1] = "c"; tags.removeObject(at: 0)
        XCTAssertEqual(p.tags, ["c"])
        XCTAssertEqual(w.take().map { $0.filter { !" \n".contains($0) } }, ["tags2-(a)[0]", "tags2-(b)[0]", "tags4(a)(c)[1]", "tags3(b)-[0]"])
        for k in ["byHand", "still", "tags"] { p.removeObserver(w, forKeyPath: k) }
    }
    func testAClassIsTold() {
        NotificationCenter.default.addObserver(Person.self, selector: #selector(Person.hear(_:)), name: Notification.Name("hey"), object: nil)
        NotificationCenter.default.post(name: Notification.Name("hey"), object: nil)
        NotificationCenter.default.removeObserver(Person.self)
        NotificationCenter.default.post(name: Notification.Name("hey"), object: nil)
        XCTAssertEqual(Person.heard, ["hey"])
    }
    /// A number becomes the kind that a variable is, and what has a raw value is that.
    func testValuesByTheirKeys() {
        let o = Kinds()
        for (k, v) in ["small": 3, "real": 4, "word": "x", "number": 5, "list": ["q"], "box": CGRect(x: 1, y: 2, width: 3, height: 4), "on": 1, "mood": 1, "name": "b", "maybe": "c"] as [String: Any] { o.setValue(v, forKey: k) }
        XCTAssertEqual(o.small, 3); XCTAssertEqual(o.real, 4); XCTAssertEqual(o.word, "x"); XCTAssertEqual(o.number, 5); XCTAssertEqual(o.list, ["q"]); XCTAssertEqual(o.box, CGRect(x: 1, y: 2, width: 3, height: 4))
        XCTAssertEqual([o.on, o.mood == .bad, o.name.rawValue == "b", o.maybe?.rawValue == "c"], [true, true, true, true])
        XCTAssertEqual(o.value(forKey: "mood") as? Int, 1)
        XCTAssertEqual(o.value(forKey: "name") as? String, "b")
        XCTAssertEqual(o.value(forKey: "box") as? CGRect, o.box)
        o.setValue(nil, forKey: "maybe"); o.setValue(nil, forKey: "word"); o.setValue(0, forKey: "on")
        XCTAssertNil(o.maybe); XCTAssertNil(o.word); XCTAssertFalse(o.on)
        XCTAssertNil(o.value(forKey: "maybe"))
    }
    func testWhatIsNotOurs() {
        let s = UIScrollView(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), p = Progress(totalUnitCount: 4), q = OperationQueue(), d = UserDefaults(suiteName: "watching")!
        d.removeObject(forKey: "size")
        let what: [(NSObject, String, () -> Void, String)] = [
            (s, "contentSize", { s.contentSize = CGSize(width: 100, height: 500) }, "contentSize 1 NSSize: {0, 0} NSSize: {100, 500} []"),
            (s, "contentOffset", { s.contentOffset.y = 10 }, "contentOffset 1 NSPoint: {0, 0} NSPoint: {0, 10} []"),
            (p, "fractionCompleted", { p.completedUnitCount = 2 }, "fractionCompleted 1 0 0.5 []"),
            (q, "suspended", { q.isSuspended = true }, "suspended 1 0 1 []"),
            (q, "operationCount", { q.addOperation {} }, "operationCount 1 0 1 []"),
            (d, "size", { d.set(3, forKey: "size") }, "size 1 <null> 3 []"),
        ]
        for (o, key, f, told) in what {
            o.addObserver(w, forKeyPath: key, options: [.old, .new], context: nil)
            f()
            XCTAssertEqual(w.take().last, told)
            o.removeObserver(w, forKeyPath: key)
        }
        d.removeObject(forKey: "size")
    }
}
@objc private enum Mood: Int { case good, bad }
private final class Kinds: NSObject {
    @objc var small: Int32 = 0, real = 0.0, word: String? = "w", number: NSNumber?, list: [String] = [], box = CGRect.zero, on = false
    @objc var mood = Mood.good, name = Notification.Name("a"), maybe: Notification.Name?
}
