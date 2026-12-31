// What keeps something: preferences, bundles, notices, undoing, progress, archives, caches; and the scanner.
let fm = FileManager.default
let place = fm.currentDirectoryPath + "/keep-\(ProcessInfo.processInfo.processIdentifier)"
try! fm.createDirectory(atPath: place, withIntermediateDirectories: true)
#if OWN
extension NotificationCenter {
    func addObserver(forName n: NSNotification.Name?, object: Any?, queue: Int?, using f: @escaping (Notification) -> Void) -> NSObjectProtocol { observe(n, object, f) }
}
#endif
func sorted(_ d: [String: Any]?) -> String { d.map { d in "[" + d.keys.sorted().map { "\($0)=\(d[$0]!)" }.joined(separator: ", ") + "]" } ?? "nil" }

func here(_ s: String) -> String { s.replacingOccurrences(of: fm.currentDirectoryPath, with: "HERE").replacingOccurrences(of: NSHomeDirectory(), with: "MINE") }
func show(_ v: Any?) -> String {
    switch v {
    case nil: return "nil"
    case let v as NSNumber: return v.stringValue
    case let v as Data: return "<\(v.count)>"
    case let v as [Any]: return "[" + v.map(show).joined(separator: ", ") + "]"
    case let v as [String: Any]: return "[" + v.keys.sorted().map { "\($0): \(show(v[$0]))" }.joined(separator: ", ") + "]"
    default: return "\(v!)"
    }
}
topic = "defaults "
do {
    let d = UserDefaults(suiteName: place + "/prefs")!
    func all(_ n: String, _ v: Any?) {
        d.set(v, forKey: "k")
        say("\(n)", [show(d.object(forKey: "k")), "s \(d.string(forKey: "k") ?? "nil")", "i \(d.integer(forKey: "k"))", "d \(d.double(forKey: "k"))", "f \(d.float(forKey: "k"))", "b \(d.bool(forKey: "k"))", "u \(here(d.url(forKey: "k")?.absoluteString ?? "nil"))", "a \(show(d.array(forKey: "k")))", "sa \(d.stringArray(forKey: "k").map { "\($0)" } ?? "nil")", "di \(sorted(d.dictionary(forKey: "k")))", "da \(d.data(forKey: "k").map { "\($0.count)" } ?? "nil")"])
    }
    for s in ["12", "-3.75", "1e3", " 7 x", "0x1f", "true", "YES", "yes", "Y", "no", "NO", "0", "1", "2", "", "/a/b", "http://x/y", "~/z", "false", "t", "3000000000", "-3000000000", " 12", "+12", "12 ", "a//b/../c", "/a/", "9999999999999999999"] { all("text '\(s)'", s) }
    all("int", 42); all("zero", 0); all("negative", -1); all("big", Int.max); all("double", 2.5); all("whole double", 3.0); all("true", true); all("false", false); all("float", Float(0.1)); all("data", Data([1, 2, 3])); all("array", [1, "a", 2.5] as [Any]); all("texts", ["a", "b"]); all("numbers", [1, 2]); all("table", ["a": 1, "b": "x"] as [String: Any]); all("date", Date(timeIntervalSince1970: 1e9)); all("nothing", nil)
    d.set(URL(string: "http://a.b/c"), forKey: "u"); say("url", ["\(d.url(forKey: "u")?.absoluteString ?? "nil")", "\(d.string(forKey: "u") ?? "nil")", "\(d.object(forKey: "u") is Data)"]); d.set(URL(fileURLWithPath: "/a b/c"), forKey: "u"); say("file url", ["\(d.url(forKey: "u")?.absoluteString ?? "nil")", "\(d.string(forKey: "u") ?? "nil")"])
    d.set(1, forKey: "one"); d.set("two", forKey: "two"); d.register(defaults: ["one": 100, "three": 3, "k": "registered"]); say("registered", [d.integer(forKey: "one"), d.integer(forKey: "three"), d.object(forKey: "k") as? String ?? "nil"] as [Any]); d.removeObject(forKey: "one"); say("falls back", d.integer(forKey: "one"))
    say("all of it", d.dictionaryRepresentation().keys.filter { ["one", "two", "three", "u", "k"].contains($0) }.sorted()); say("synced", d.synchronize())
    let e = UserDefaults(suiteName: place + "/prefs")!; say("another sees", [e.string(forKey: "two") ?? "nil", e.object(forKey: "one") as? Int ?? -1] as [Any]); e.set("changed", forKey: "two"); say("and back", d.string(forKey: "two"))
    nonisolated(unsafe) var told = 0; let o = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { _ in told += 1 }
    d.set(1, forKey: "n"); d.set(1, forKey: "n"); d.set(2, forKey: "n"); d.removeObject(forKey: "n"); d.removeObject(forKey: "n"); say("told", told > 0); NotificationCenter.default.removeObserver(o)
    d.setVolatileDomain(["v": 1], forName: "vol"); say("volatile", [sorted(d.volatileDomain(forName: "vol")), "\(d.object(forKey: "v") ?? "nil")"])
}

topic = "notices "
do {
    let c = NotificationCenter(), a = NSNotification.Name("a"), b = NSNotification.Name("b"), x = NSObject(), y = NSObject()
    nonisolated(unsafe) var log: [String] = []
    var held: [NSObjectProtocol] = []
    for (n, name, o) in [("a any", a, nil), ("a x", a, x), ("a y", a, y), ("any any", nil, nil), ("any x", nil, x), ("b any", b, nil)] as [(String, NSNotification.Name?, NSObject?)] { held.append(c.addObserver(forName: name, object: o, queue: nil) { _ in log.append(n) }) }
    func post(_ n: NSNotification.Name, _ o: Any?) -> [String] { log = []; c.post(name: n, object: o); return log.sorted() }
    say("a", post(a, nil)); say("a x", post(a, x)); say("a y", post(a, y)); say("b x", post(b, x)); say("c", post(NSNotification.Name("c"), nil)); c.removeObserver(held[0]); say("fewer", post(a, x)); c.removeObserver(held[3], name: nil, object: nil); say("fewer still", post(a, x)); c.removeObserver(held[4], name: b, object: x); say("not of that name", post(b, x))
    held.forEach { c.removeObserver($0) }; say("none", post(a, x))
    var one: NSObjectProtocol?; one = c.addObserver(forName: a, object: nil, queue: nil) { n in log.append("once \(n.userInfo?["k"] ?? "nil") \(n.object ?? "nil")"); c.removeObserver(one!) }; log = []; c.post(name: a, object: "o", userInfo: ["k": 1]); c.post(name: a, object: nil); say("once", log)
    let inner = c.addObserver(forName: a, object: nil, queue: nil) { _ in log.append("a["); c.post(name: b, object: nil); log.append("]") }, other = c.addObserver(forName: b, object: nil, queue: nil) { _ in log.append("b") }; log = []; c.post(name: a, object: nil); say("nested", log); c.removeObserver(inner); c.removeObserver(other)
    let n = Notification(name: a, object: "o", userInfo: ["k": 1]); say("one", ["\(n)", "\(n == Notification(name: a, object: "o", userInfo: ["k": 1]))", "\(n == Notification(name: a))", "\(n == Notification(name: a, object: "p", userInfo: ["k": 1]))", "\(Notification(name: a))"])
}

#if !JUDGE
topic = "undo "
do {
    final class Box { var v = 0 }
    let u = UndoManager(), box = Box()
    func state() -> [Any] { [box.v, u.canUndo, u.canRedo, u.groupingLevel, u.isUndoing, u.isRedoing, u.undoActionName, u.redoActionName] }
    func set(_ v: Int) { let old = box.v; u.registerUndo(withTarget: box) { _ in set(old) }; box.v = v }
    u.groupsByEvent = false; say("new", state())
    for v in 1...3 { u.beginUndoGrouping(); set(v); if v == 2 { u.setActionName("Two") }; u.endUndoGrouping(); say("set \(v)", state()) }
    u.undo(); say("undone", state()); u.undo(); say("undone twice", state()); u.redo(); say("redone", state()); u.beginUndoGrouping(); set(9); u.setActionName("Nine"); say("open", state()); u.endUndoGrouping(); say("redo is gone", state())
    say("menu", [u.undoMenuItemTitle, u.redoMenuItemTitle, u.undoMenuTitle(forUndoActionName: "X"), u.redoMenuTitle(forUndoActionName: "")])
    u.beginUndoGrouping(); set(10); u.beginUndoGrouping(); set(11); u.endUndoGrouping(); set(12); u.endUndoGrouping(); say("nested", state()); u.undo(); say("nested undone", state()); u.redo(); say("nested redone", state()); u.undoNestedGroup(); say("undone alone", state())
    u.disableUndoRegistration(); box.v = 50; u.registerUndo(withTarget: box) { _ in box.v = -1 }; say("off", [u.isUndoRegistrationEnabled] + state()); u.enableUndoRegistration(); u.removeAllActions(); say("cleared", state())
    u.levelsOfUndo = 2; for v in 1...4 { u.beginUndoGrouping(); set(v); u.endUndoGrouping() }; u.undo(); u.undo(); say("only two", state()); u.levelsOfUndo = 0; u.removeAllActions()
    let p = Box(); u.beginUndoGrouping(); u.registerUndo(withTarget: p) { $0.v = 7 }; u.registerUndo(withTarget: box) { $0.v = 8 }; u.endUndoGrouping(); u.removeAllActions(withTarget: box); u.undo(); say("one target's", [p.v] + state())
    nonisolated(unsafe) var log: [String] = []
    let os = [("open", NSNotification.Name.NSUndoManagerDidOpenUndoGroup), ("close", .NSUndoManagerDidCloseUndoGroup), ("willclose", .NSUndoManagerWillCloseUndoGroup), ("willundo", .NSUndoManagerWillUndoChange), ("undid", .NSUndoManagerDidUndoChange), ("willredo", .NSUndoManagerWillRedoChange), ("redid", .NSUndoManagerDidRedoChange)].map { n, k in NotificationCenter.default.addObserver(forName: k, object: u, queue: nil) { _ in log.append(n) } }
    u.beginUndoGrouping(); set(1); u.endUndoGrouping(); say("told of a group", log); log = []; u.undo(); say("told of undoing", log); log = []; u.redo(); say("told of redoing", log); os.forEach { NotificationCenter.default.removeObserver($0) }
    let w = UndoManager(), q = Box(); func put(_ v: Int) { let old = q.v; w.registerUndo(withTarget: q) { _ in put(old) }; q.v = v }
    put(1); say("by event", [q.v, w.canUndo, w.groupingLevel]); put(2); w.undo(); say("by event undone", [q.v, w.canUndo, w.canRedo, w.groupingLevel]); w.redo(); say("by event redone", [q.v, w.canUndo, w.canRedo, w.groupingLevel])
}

#endif
topic = "progress "
do {
    func state(_ p: Progress) -> [Any] { [p.fractionCompleted, p.isFinished, p.isIndeterminate, p.isCancelled, p.isPaused, p.localizedDescription ?? "nil", p.localizedAdditionalDescription ?? "nil"] }
    let p = Progress(totalUnitCount: 10); say("new", state(p)); p.completedUnitCount = 3; say("three", state(p)); p.completedUnitCount = 10; say("ten", state(p)); p.completedUnitCount = 12; say("more", state(p)); p.totalUnitCount = -1; say("unknown", state(p)); say("empty", state(Progress(totalUnitCount: 0)))
    let q = Progress(totalUnitCount: 4), a = Progress(totalUnitCount: 100), b = Progress(totalUnitCount: 10, parent: q, pendingUnitCount: 1); q.addChild(a, withPendingUnitCount: 2); a.completedUnitCount = 50; say("child", state(q)); b.completedUnitCount = 5; say("children", state(q)); a.completedUnitCount = 100; say("child done", [q.completedUnitCount] + state(q)); q.completedUnitCount += 1; b.completedUnitCount = 10; say("all done", [q.completedUnitCount] + state(q))
    let r = Progress(totalUnitCount: 2); r.becomeCurrent(withPendingUnitCount: 1); let c = Progress(totalUnitCount: 3); r.resignCurrent(); c.completedUnitCount = 3; say("current", [r.completedUnitCount] + state(r)); r.becomeCurrent(withPendingUnitCount: 1); r.resignCurrent(); say("nobody came", [r.completedUnitCount] + state(r))
    let m = Progress(totalUnitCount: 1), i = Progress(totalUnitCount: 1, parent: m, pendingUnitCount: 1); m.cancel(); m.cancel(); say("cancelled", [i.isCancelled, m.isCancelled]); m.pause(); say("paused", [m.isPaused, i.isPaused]); m.resume(); say("resumed", [m.isPaused, i.isPaused])
#if !JUDGE
    r.localizedDescription = "mine"; say("own words", state(r))
#endif
}

topic = "scan "
for s in ["12 abc", "  -7.5e3xyz", "0x1F g", "+5", "- 5", "1,234.5", "abc", "", "   ", ".5", "5.", "1e", "1e+", "99999999999999999999", "-99999999999999999999", "0b1", "inf", "nan", "é1", "१२", "12\n34", "ABCabc", "--1", "1.2.3", "0x", "0x1p3", "1E400", "-1", "-0", "- 1", "+ 1", "+", "-", "-.5", "- .5", "1e5", "1E5x", "1.5e", "1.5e-", "1.5e-2", ".", "-.", "1..2", "00012", "0x-1", "-0x1F", "0X1f", "x1F", "1,5", "12345678901234567890123456789012345678901234567890", "1e200", "1e-200", "∞", "-inf", "infinity", "NaN", "18446744073709551615", "18446744073709551616", "2147483648", "0x1.8p1", "0x.8", "0xFFFFFFFFFFFFFFFFF", "0x7fffffffffffffff", "0x8000000000000000", "1f", "1d", "+-1", "\u{2212}5", "１２"] {
    func each<T>(_ f: (Scanner) -> T?) -> String { let c = Scanner(string: s); let v = f(c); return "\(v.map { "\($0)" } ?? "nil")@\(s.distance(from: s.startIndex, to: c.currentIndex))" }
    say("'\(s.replacingOccurrences(of: "\n", with: "_"))'", [each { $0.scanInt() }, each { $0.scanInt32() }, each { $0.scanInt64() }, each { $0.scanUInt64() }, each { $0.scanInt(representation: .hexadecimal) }, each { $0.scanUInt64(representation: .hexadecimal) }, each { $0.scanInt32(representation: .hexadecimal) }, each { $0.scanDouble() }, each { $0.scanFloat() }, each { $0.scanDecimal() }, each { $0.scanDouble(representation: .hexadecimal) }, each { $0.scanCharacter() }, each { $0.scanString("ab") }, each { $0.scanUpToString("c") }, each { $0.scanCharacters(from: .letters) }, each { $0.scanUpToCharacters(from: .decimalDigits) }, each { $0.isAtEnd }])
}
do {
    let c = Scanner(string: "Name: John Smith; age=42 ;x"); say("walk", [c.scanUpToString(":") ?? "nil", c.scanString(":") ?? "nil", c.scanUpToString(";") ?? "nil", c.scanCharacter().map { "\($0)" } ?? "nil", c.scanUpToCharacters(from: CharacterSet(charactersIn: "=")) ?? "nil", c.scanString("=") ?? "nil", "\(c.scanInt() ?? -1)", "\(c.isAtEnd)", c.scanUpToString("zz") ?? "nil", "\(c.isAtEnd)", c.scanCharacter().map { "\($0)" } ?? "nil"])
    let d = Scanner(string: "ab AB  Ab"); d.caseSensitive = true; say("exact", [d.scanString("AB") ?? "nil", d.scanString("ab") ?? "nil", d.scanString("ab") ?? "nil"]); d.caseSensitive = false; say("any case", [d.scanString("ab") ?? "nil", d.scanUpToString("AB") ?? "nil", d.scanString("aB") ?? "nil"])
    let e = Scanner(string: "a b"); e.charactersToBeSkipped = nil; say("nothing skipped", [e.scanCharacters(from: .letters) ?? "nil", e.scanCharacters(from: .letters) ?? "nil", e.scanString(" ") ?? "nil", e.scanString("b") ?? "nil"]); e.currentIndex = e.string.startIndex; say("again", e.scanCharacter())
}
