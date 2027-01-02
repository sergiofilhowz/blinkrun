// What an `AnyObject` has isn't known, but what some class has for Objective-C may be asked of it: an optional comes of it, or what is in it where an
// optional won't do
import Foundation

class Shelf: NSObject {
    @objc var label = "novels", books = 3, owner: String? = nil, beside: Shelf?
    @objc func stack(_ n: Int) -> Int { books += n; return books }
    @objc func stack(_ n: Int, to other: String) -> String { "\(n) to \(other)" }
    @objc func move(_ n: Int, from a: String, by way: String) -> String { "\(n) from \(a) by \(way)" }
    @objc func clear() { books = 0 }
    @objc func each(_ f: (Int) -> Void) { for i in 0..<2 { f(i) } }
    @objc func first() -> String? { nil }
    @objc func size(of s: NSString) -> Double { Double(s.length) / 2 }
}
class Higher: Shelf { override func stack(_ n: Int) -> Int { super.stack(n * 10) } }
class Box: NSObject { @objc var books = 7; @objc(stackBook:) func stack(book: Int) -> Int { book } }
@objcMembers class Bag: NSObject { var weight = 1.5; func carry() -> String { "carried" } }

let shelf: AnyObject = Shelf(), higher: AnyObject = Higher(), box: AnyObject = Box(), bag: AnyObject = Bag(), text: AnyObject = "twelve" as NSString
print(shelf.label as Any, box.label as Any, shelf.books as Any, box.books as Any, text.books as Any)
let count: Int = shelf.books; print(count, shelf.books + 1, shelf.books == nil, box.label == nil)
print(shelf.stack?(2) as Any, higher.stack?(2) as Any, box.stack?(2) as Any, shelf.stack(1))
print(shelf.stack(1, to: "b"), shelf.move(1, from: "a", by: "hand"), (shelf.stack?(2, to: "c")).map { $0.count } as Any)
shelf.clear(); print(shelf.books!, shelf.clear?() as Any, box.clear?() as Any)
shelf.each { print("each", $0) }
print(shelf.first() as Any, shelf.first?() as Any, shelf.owner as Any, shelf.size(of: "four"))
if let n = box.books { print("box of", n) }
if let l = box.label { print("label", l) } else { print("no label") }
guard let f = shelf.stack as ((Int) -> Int)? else { fatalError() }
print(f(5), f(5), shelf.books as Any)
print(bag.weight as Any, bag.carry(), bag.carry?().count as Any)
print(text.length as Any, text.hasPrefix("tw"), text.uppercased as Any, text.integerValue as Any)
print((NSNumber(value: 2.5) as AnyObject).doubleValue as Any, ([1, 2, 3] as AnyObject).count as Any, ("41" as AnyObject).integerValue + 1)
(shelf as! Shelf).beside = Box() as AnyObject as? Shelf ?? Higher()
print(shelf.beside??.label as Any, shelf.beside??.stack(1) as Any)
print(shelf.responds(to: #selector(Shelf.clear)), box.responds(to: #selector(Shelf.clear)), shelf.isKind(of: Shelf.self), shelf.description?.hasPrefix("<") as Any)
func total(_ all: [AnyObject]) -> Int { all.reduce(0) { $0 + ($1.books ?? 100) } }
print(total([box, shelf, text]), [shelf, box].map { $0.books as Int? })
print(type(of: shelf.label), type(of: shelf.books), type(of: shelf.owner))
