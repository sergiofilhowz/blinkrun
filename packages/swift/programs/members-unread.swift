// What the types of a library have counts, whether anybody names it or not: a type is read as it is opened.
import Annex
import Foundation
import Shelf

var wrong = 0
func same<T: Equatable>(_ a: T, _ b: T, _ line: Int = #line) { if a != b { print("line \(line): \(a), not \(b)"); wrong += 1 } }

// Conformances that are looked up as it runs
same(((Crate() as Any) as? any Stacks)?.height(), 6)
same((secret() as? any Stacks)?.height(), 99)
same((Crate() as Any as? any Greets)?.greets(), "hello crate")
same(secret() is any Greets, false)
same((Box([1]) as Any) is any Equatable, true)
same((Box([{ 1 }]) as Any) is any Equatable, false)
same(Guest("you").greets(), "hello you")
// An associated type that only a function says
same(first(Letters()), "xxx")
same(Box([1, 2, 3]).map { $0 * 2 }, [2, 4, 6])
// Of another module, and in another module's extension
same(Crate().added, "added 2")
// What is given where nothing is said
same(Packs().pack(), 42)
same(Packs().pack(2), 12)
// Who overrides without anybody naming it
same((0...2).map { someone($0).says() }, ["base", "derived", "local"])
same((0...2).map { someone($0).tone }, [1, 2, 1])
same((0...2).map { someone($0)[3] }, [3, 30, 3])
same((0...2).map { wall($0).tint() }, ["white", "red", "blue"])
// What is made by itself
same(Season.allCases.map(\.rawValue), ["spring", "hot", "autumn"])
same(Season(rawValue: "hot") == .summer, true)
same(Set([Shape.dot, .line(1), .line(1), .area(wide: 1, high: 2)]).count, 3)
same(Plain.one == Plain.two, false)
same("\(Shape.area(wide: 1, high: 2))", "area(wide: 1, high: 2)")
let coder = JSONEncoder()
coder.outputFormatting = .sortedKeys
same(String(data: try coder.encode(Sheet()), encoding: .utf8), "{\"pages\":[1,2],\"title\":\"a\"}")
same(try JSONDecoder().decode(Sheet.self, from: Data("{\"title\":\"b\",\"pages\":[]}".utf8)).title, "b")
same(Mirror(reflecting: Sheet()).children.map { $0.label ?? "" }, ["title", "pages"])
same(Sheet() == Sheet(), true)
// Wrappers, builders, lookups, calls, operators, patterns, literals
Dials.shared = 3
var dials = Dials()
dials.own = 1
same([Dials.shared, dials.own], [6, 2])
same(dials.$own, "twice")
@Lines func lines() -> String { "a"; "b" }
same(lines(), "a|b")
same(Loose().anything, "no anything")
same(Calls()(1), 2)
same((0.5 * .full as Turn).by, 180)
switch 11 { case Near(10): break; default: same(1, 0) }
let kept: Kept = 5
same("\(kept)", "kept 5")
// Classes by their name (those of a library have no module in it), members by theirs, and who watches them
let kind = NSClassFromString("Lamp") as? NSObject.Type
same(kind != nil, true)
if let lamp = kind?.init() {
    same(lamp.responds(to: NSSelectorFromString("flip")), true)
    same(lamp.responds(to: NSSelectorFromString("flop")), false)
    _ = lamp.perform(NSSelectorFromString("flip"))
    same(lamp.value(forKey: "lit") as? Int, 1)
    final class Watches: NSObject {
        var heard: [Int] = []
        override func observeValue(forKeyPath p: String?, of o: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) { heard.append(change?[.newKey] as? Int ?? -1) }
    }
    let watches = Watches()
    lamp.addObserver(watches, forKeyPath: "lit", options: .new, context: nil)
    lamp.setValue(5, forKeyPath: "lit")
    lamp.removeObserver(watches, forKeyPath: "lit")
    same(watches.heard, [5])
    same((lamp.perform(NSSelectorFromString("dims:"), with: NSNumber(value: 2))?.takeUnretainedValue() as? NSNumber)?.intValue, 3)
    same("\(lamp)", "a lamp")
    same(NSArray(array: [lamp]).contains(Lamp()), false)
}
do { let other = Lamp(); other.flip() }
same(lampsGone() > 0, true)
final class Door: Panel { override func opens() -> String { "open" } }
same(Door().tells(), "open")
same(Words().tells(protocol: 1), "1s")
same("\(Words.Inner.deep)", "deep")
if wrong == 0 { print("all right") }
exit(Int32(wrong))
