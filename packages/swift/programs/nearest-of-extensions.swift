// Of two extensions of a generic type the one for a single type goes before the one for all that conform to something
import Foundation
protocol Shown { func shown() -> String }
extension Int: Shown { func shown() -> String { "int" } }
extension String: Shown { func shown() -> String { "text" } }
extension Array where Element == Int { func shown() -> String { "ints" } }
extension Array: Shown where Element: Shown {
    func shown() -> String {
        if Element.self == Int.self { return "through " + (self as! [Int]).shown() }
        return "all"
    }
}
struct Box<T> { var t: T }
extension Box where T: Shown { func shown() -> String { "shown" }; var kind: String { "shown" } }
extension Box where T == Int { func shown() -> String { "of an int" }; var kind: String { "of an int" } }
extension Box where T: BinaryInteger { func whole() -> String { "whole" } }
extension Box where T: SignedInteger { func whole() -> String { "signed" } }
func nearestOfExtensions() {
    func one(_ x: some Shown) -> String { x.shown() }
    func inside<T: Shown>(_ x: T) -> String { Box(t: x).shown() + ", " + Box(t: x).kind }
    print([1].shown(), ["a"].shown(), one([1]), one(["a"]))
    print(Box(t: 1).shown(), Box(t: "a").shown(), Box(t: 1).kind, Box(t: "a").kind, inside(1))
    print(Box(t: 1).whole(), Box(t: UInt(1)).whole())
}
nearestOfExtensions()
