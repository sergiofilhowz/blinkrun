// A list behind a key, `mutableArrayValue(forKey:)`, and what who watches it is told
import Foundation
final class Keeps: NSObject {
    @objc dynamic var names = NSMutableArray()
    @objc dynamic var words: [String] = ["a"]
    override func observeValue(forKeyPath path: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        let kind = NSKeyValueChange(rawValue: (change![.kindKey] as! NSNumber).uintValue)!
        print("  ", path!, kind.rawValue, "new", change![.newKey] as? [String] ?? [], "old", change![.oldKey] as? [String] ?? [], "at", (change![.indexesKey] as? IndexSet).map { Array($0) } ?? [], change![.notificationIsPriorKey] ?? "")
    }
}
let k = Keeps()
k.addObserver(k, forKeyPath: "names", options: [.new, .old], context: nil)
k.addObserver(k, forKeyPath: "words", options: [.new, .old], context: nil)
func step(_ what: String, _ key: String, _ f: (NSMutableArray) -> Void) { print(what); f(k.mutableArrayValue(forKey: key)); print("   ->", k.value(forKey: key) as! [String]) }
for key in ["names", "words"] {
    step("add", key) { $0.add("one") }
    step("add all", key) { $0.addObjects(from: ["two", "three"]) }
    step("insert", key) { $0.insert("zero", at: 0) }
    step("insert two", key) { $0.insert(["x", "y"], at: [1, 3]) }
    step("remove", key) { $0.remove("x") }
    step("remove at", key) { $0.removeObject(at: 0) }
    step("remove last", key) { $0.removeLastObject() }
    step("replace", key) { $0.replaceObject(at: 0, with: "r") }
    step("replace two", key) { $0.replaceObjects(at: [0, 1], with: ["p", "q"]) }
    step("set at", key) { $0[0] = "s" }
    step("exchange", key) { $0.exchangeObject(at: 0, withObjectAt: 1) }
    step("remove two", key) { $0.removeObjects(at: [0, 1]) }
    step("set array", key) { $0.setArray(["l", "m", "n"]) }
    step("remove all", key) { $0.removeAllObjects() }
}
let all = k.mutableArrayValue(forKey: "names")
k.names = ["whole"]
print(all.count, all.contains("whole"), all.index(of: "whole"), all)
