import AVFoundation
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
    /// All that an app may set tells who watches it, before and after; what stays as it is only where Apple's does.
    func testWhatAppleHasIsTold() async throws {
        let v = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10)), b = UIButton(type: .system), l = UILabel(), s = UIScrollView(frame: v.frame), n = UINavigationItem(title: "a")
        func told(_ o: NSObject, _ keys: String..., by f: () -> Void) -> [String] {
            for k in keys { o.addObserver(w, forKeyPath: k, options: [.old, .new], context: nil) }
            defer { for k in keys { o.removeObserver(w, forKeyPath: k) } }
            f()
            return w.take().map { String($0.dropLast(3)) }
        }
        XCTAssertEqual(told(v, "tag", "userInteractionEnabled", "transform", "center", "frame") { v.tag = 3; v.isUserInteractionEnabled = false; v.center.x = 5; v.transform = CGAffineTransform(scaleX: 2, y: 2) }, ["tag 1 0 3", "userInteractionEnabled 1 1 0", "center 1 NSPoint: {5, 5} NSPoint: {5, 5}", "transform 1 CGAffineTransform: {{1, 0, 0, 1}, {0, 0}} CGAffineTransform: {{2, 0, 0, 2}, {0, 0}}"])
        XCTAssertEqual(told(v.layer, "position", "bounds", "frame", "cornerRadius") { v.transform = .identity; v.frame = CGRect(x: 1, y: 2, width: 30, height: 40); v.center = v.center; v.layer.cornerRadius = 3 }, ["position 1 NSPoint: {5, 5} NSPoint: {16, 22}", "bounds 1 NSRect: {{0, 0}, {10, 10}} NSRect: {{0, 0}, {30, 40}}", "cornerRadius 1 0 3"])
        XCTAssertEqual(told(b, "enabled", "highlighted") { b.isEnabled = false; b.isHighlighted = true }, ["enabled 1 1 0", "highlighted 1 0 0"])
        XCTAssertEqual(told(l, "text") { l.text = "a" } + told(n, "title") { n.title = "b" }, ["text 1 <null> a", "title 1 a b"])
        XCTAssertEqual(told(s, "contentSize", "contentOffset", "contentInset", "bounds") { s.contentSize.height = 500; s.contentOffset.y = 10; s.contentOffset.y = 10; s.contentInset.top = 5 }, [
            "contentOffset 1 NSPoint: {0, 0} NSPoint: {0, 0}", "contentSize 1 NSSize: {0, 0} NSSize: {0, 500}",
            "bounds 1 NSRect: {{0, 0}, {10, 10}} NSRect: {{0, 10}, {10, 10}}", "contentOffset 1 NSPoint: {0, 0} NSPoint: {0, 10}", "contentOffset 1 NSPoint: {0, 10} NSPoint: {0, 10}",
            "contentOffset 1 NSPoint: {0, 10} NSPoint: {0, 10}", "contentInset 1 UIEdgeInsets: {0, 0, 0, 0} UIEdgeInsets: {5, 0, 0, 0}"])
        let p = AVPlayer()
        var seen: [String] = []
        let a = p.observe(\.status, options: [.new]) { p, c in seen.append("\(p.status.rawValue) \(c.newValue == nil)") }
        XCTAssertEqual(p.status, .unknown)
        p.replaceCurrentItem(with: AVPlayerItem(url: URL(fileURLWithPath: "/nothing.mp4")))
        for _ in 0..<100 where p.status == .unknown { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertEqual(seen, ["1 true"])
        a.invalidate()
    }
    func testAProgressOfOthers() {
        let p = Progress(totalUnitCount: 10), c = Progress(totalUnitCount: 2), keys = ["fractionCompleted", "completedUnitCount", "finished", "localizedDescription"]
        for k in keys { p.addObserver(w, forKeyPath: k, options: [.old, .new], context: nil) }
        p.addChild(c, withPendingUnitCount: 5)
        XCTAssertEqual(w.take(), [])
        c.completedUnitCount = 1
        XCTAssertEqual(w.take(), ["localizedDescription 1 0% completed 25% completed []", "fractionCompleted 1 0 0.25 []"])
        c.completedUnitCount = 2
        c.completedUnitCount = 2
        XCTAssertEqual(w.take(), ["localizedDescription 1 25% completed 50% completed []", "completedUnitCount 1 0 5 []", "localizedDescription 1 25% completed 50% completed []", "fractionCompleted 1 0.25 0.5 []"])
        p.completedUnitCount = 10
        XCTAssertEqual(w.take().first, "finished 1 0 1 []")
        for k in keys { p.removeObserver(w, forKeyPath: k) }
    }
    func testOperationsSayHowFarTheyAre() {
        let q = OperationQueue(), one = BlockOperation {}, two = BlockOperation {}, three = BlockOperation {}
        q.isSuspended = true
        two.addDependency(one)
        for k in ["isReady", "isExecuting", "isFinished"] { one.addObserver(w, forKeyPath: k, options: [.old, .new], context: nil) }
        two.addObserver(w, forKeyPath: "isReady", options: [.old, .new], context: nil)
        q.addOperation(one)
        q.isSuspended = false
        q.waitUntilAllOperationsAreFinished()
        one.waitUntilFinished()
        Thread.sleep(forTimeInterval: 0.1)
        XCTAssertEqual(w.take(), ["isExecuting 1 0 1 []", "isReady 1 0 1 []", "isExecuting 1 1 0 []", "isFinished 1 0 1 []"])
        for k in ["isReady", "isExecuting", "isFinished"] { one.removeObserver(w, forKeyPath: k) }
        two.removeObserver(w, forKeyPath: "isReady")
        three.addDependency(two)
        XCTAssertFalse(three.isReady)
        three.cancel()
        XCTAssertTrue(three.isReady)
    }
    func testAllWhoReadTheSameDefaultsHear() {
        let d = UserDefaults(suiteName: "watching.two")!, e = UserDefaults(suiteName: "watching.two")!
        d.removeObject(forKey: "level")
        var seen: [String] = []
        let a = d.observe(\.level, options: [.old, .new]) { d, c in seen.append("\(d.level) \(c.oldValue.map { "\($0)" } ?? "-") \(c.newValue.map { "\($0)" } ?? "-")") }
        e.set(1, forKey: "level"); e.set(1, forKey: "level"); d.set(2, forKey: "level"); d.removeObject(forKey: "level")
        XCTAssertEqual(seen, ["1 - 1", "2 1 2", "0 2 -"])
        a.invalidate()
    }
}
extension UserDefaults { @objc fileprivate dynamic var level: Int { integer(forKey: "level") } }
@objc private enum Mood: Int { case good, bad }
private final class Kinds: NSObject {
    @objc var small: Int32 = 0, real = 0.0, word: String? = "w", number: NSNumber?, list: [String] = [], box = CGRect.zero, on = false
    @objc var mood = Mood.good, name = Notification.Name("a"), maybe: Notification.Name?
}
