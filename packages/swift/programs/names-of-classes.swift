import Foundation

// `color == .red`, where `==` is the one of the class above: the name is one of the class itself.
class Ink: NSObject { static let red = Ink(), blue = Ink() }
class Sea: Ink { static let deep = Sea() }

let b: Ink = .red
var a: Ink? = .red
var c: Ink! = .blue
print(b == .red, b != .red, .red == b, b == .blue)
print(a == .red, a != .blue, a == nil, a == .none)
print(c == .red ? 1 : c == .blue ? 2 : 3)
let s: Sea = .deep
print(s == .deep, .deep != s)
print([b, c!].map { $0 == .red ? "red" : $0 == .blue ? "blue" : "none" })
a = nil
print(a == .red, a?.hash == nil)
