// Classes of one's own under `NSArray`, `NSDictionary`, `NSSet`, `NSString` and the like: what they have is what the few
// methods say that they have to have, and all others go by those.
import Foundation
var calls: [String] = []
func say(_ s: String) { calls.append(s) }
func told(_ what: String, _ r: Any? = nil) { print(what, r.map { "\($0)" } ?? "-", "|", calls.joined(separator: " ")); calls = [] }
final class Few: NSArray, @unchecked Sendable {
    var own: [Any] = []
    convenience init(own: [Any]) { self.init(); self.own = own }
    override var count: Int { own.count }
    override func object(at i: Int) -> Any { own[i] }
}
final class Many: NSMutableArray, @unchecked Sendable {
    var own: [Any] = []
    convenience init(own: [Any]) { self.init(); self.own = own }
    override var count: Int { own.count }
    override func object(at i: Int) -> Any { own[i] }
    override func insert(_ x: Any, at i: Int) { say("insert(\(x),\(i))"); own.insert(x, at: i) }
    override func removeObject(at i: Int) { say("remove(\(i))"); own.remove(at: i) }
    override func add(_ x: Any) { say("add(\(x))"); own.append(x) }
    override func removeLastObject() { say("last"); own.removeLast() }
    override func replaceObject(at i: Int, with x: Any) { say("replace(\(i),\(x))"); own[i] = x }
}
final class Table: NSDictionary, @unchecked Sendable {
    var own: [String: Any] = [:]
    convenience init(own: [String: Any]) { self.init(); self.own = own }
    override var count: Int { own.count }
    override func object(forKey k: Any) -> Any? { own[k as! String] }
    override func keyEnumerator() -> NSEnumerator { (own.keys.sorted() as NSArray).objectEnumerator() }
}
final class Changing: NSMutableDictionary, @unchecked Sendable {
    var own: [String: Any] = [:]
    override var count: Int { own.count }
    override func object(forKey k: Any) -> Any? { own[k as! String] }
    override func keyEnumerator() -> NSEnumerator { (own.keys.sorted() as NSArray).objectEnumerator() }
    override func setObject(_ x: Any, forKey k: NSCopying) { say("set(\(k),\(x))"); own[k as! String] = x }
    override func removeObject(forKey k: Any) { say("remove(\(k))"); own[k as! String] = nil }
}
final class Group: NSSet, @unchecked Sendable {
    var own: [Int] = []
    convenience init(own: [Int]) { self.init(); self.own = own }
    override var count: Int { own.count }
    override func member(_ x: Any) -> Any? { (x as? Int).flatMap { own.contains($0) ? $0 : nil } }
    override func objectEnumerator() -> NSEnumerator { (own as NSArray).objectEnumerator() }
}
final class Letters: NSString, @unchecked Sendable {
    var own: [UInt16] = []
    convenience init(own: String) { self.init(); self.own = Array(own.utf16) }
    override var length: Int { own.count }
    override func character(at i: Int) -> unichar { own[i] }
}
final class Writing: NSMutableString, @unchecked Sendable {
    var own: [UInt16] = []
    override var length: Int { own.count }
    override func character(at i: Int) -> unichar { own[i] }
    override func replaceCharacters(in r: NSRange, with s: String) { say("write(\(r.location),\(r.length),\(s))"); own.replaceSubrange(r.location..<r.upperBound, with: Array(s.utf16)) }
}
func lists() {
    let few = Few(own: [3, 1, 2])
    print(few.count, few[1], few.firstObject as Any, few.lastObject as Any, few.contains(2), few.index(of: 2), few as? [Int] as Any, few.map { "\($0)" }, few.isEqual(to: [3, 1, 2]), few == [3, 1, 2] as NSArray, few.hash)
    print(few.componentsJoined(by: "-"), few.adding(4), few.subarray(with: NSRange(location: 1, length: 2)), few.sortedArray { ($0 as! Int) < ($1 as! Int) ? .orderedAscending : .orderedDescending }, (few.copy() as! NSArray).count, (few.mutableCopy() as! NSMutableArray).count, few.objectEnumerator().allObjects, few.reverseObjectEnumerator().allObjects)
    let many = Many(own: ["a", "b", "c"])
    many.addObjects(from: ["d", "e"]); told("addObjects", many as! [String])
    many.insert(["x", "y"], at: [0, 2]); told("insert", many as! [String])
    many.exchangeObject(at: 0, withObjectAt: 1); told("exchange", many as! [String])
    many.replaceObjects(in: NSRange(location: 1, length: 2), withObjectsFrom: ["p"]); told("replace less", many as! [String])
    many.replaceObjects(in: NSRange(location: 1, length: 1), withObjectsFrom: ["q", "r"]); told("replace more", many as! [String])
    many.replaceObjects(at: [0, 1], with: ["s", "t"]); told("replace at", many as! [String])
    many.remove("c"); told("remove", many as! [String])
    many.removeObjects(in: NSRange(location: 1, length: 2)); told("remove range", many as! [String])
    many.removeObjects(at: [0, 1]); told("remove at", many as! [String])
    many[0] = "w"; told("subscript", many as! [String])
    many.add("v"); told("add", many as! [String])
    many.sort(comparator: { ($0 as! String).compare($1 as! String) }); told("sort", many as! [String])
    many.setArray(["1", "2", "3"]); told("set", many as! [String])
    many.removeObjects(in: ["1", "3"]); told("remove in", many as! [String])
    many.setArray(["1", "2", "3"]); calls = []
    many.removeAllObjects(); told("remove all", many as! [String])
}
func tables() {
    let t = Table(own: ["b": 2, "a": 1])
    print(t.count, t["a"] as Any, t["z"] as Any, t.allKeys, t.allValues, t as? [String: Int] == ["a": 1, "b": 2], t.isEqual(to: ["a": 1, "b": 2]), t == ["a": 1, "b": 2] as NSDictionary, t.value(forKey: "b") as Any, t.hash, t.allKeys(for: 2))
    for (k, v) in t { print(k, v) }
    t.enumerateKeysAndObjects { k, v, _ in print(k, v) }
    let c = Changing()
    c["k"] = 1; told("subscript", c.count)
    c.addEntries(from: ["m": 2]); told("entries", c.count)
    c.setValue(3, forKey: "n"); told("value", c.count)
    c.setValue(nil, forKey: "n"); told("no value", c.count)
    c["k"] = nil; told("nil", c.count)
    c.setDictionary(["o": 4]); told("set", c.count)
    c.removeAllObjects(); told("remove all", c.count)
}
func groups() {
    let g = Group(own: [3, 1])
    print(g.count, g.contains(3), g.contains(4), g.allObjects, g.member(1) as Any, (g as? Set<Int>)?.sorted() as Any, g.isEqual(to: [1, 3]), g.adding(5).count, g.intersects([1]), g.isSubset(of: [1, 2, 3]))
    for x in g { print(x) }
}
func texts() {
    let l = Letters(own: "héllo wörld")
    print(l.length, l, l as String, l.uppercased, l.range(of: "wör"), l.substring(from: 6), l.isEqual(to: "héllo wörld"), l.hasPrefix("hé"), l.components(separatedBy: " "), (l as String).count, l.hash == ("héllo wörld" as NSString).hash)
    let w = Writing()
    w.append("abc"); told("append", w)
    w.insert("X", at: 1); told("insert", w)
    w.deleteCharacters(in: NSRange(location: 0, length: 1)); told("delete", w)
    w.setString("new text new"); told("set", w)
    print(w.replaceOccurrences(of: "new", with: "old", options: [], range: NSRange(location: 0, length: w.length))); told("occurrences", w)
    w.appendFormat("%d", 5); told("format", w)
}
lists(); tables(); groups(); texts()
