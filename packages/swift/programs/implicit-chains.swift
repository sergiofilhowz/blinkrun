// `.x.y` where only a protocol is asked for: `.x` is found by what it is a member of, and what the chain ends as is given.
protocol Ink { var name: String { get } }
struct Plain: Ink { let name: String; func faint(_ n: Int) -> Mixed<Plain> { Mixed(own: self, n: n) }; var shaded: Shade { Shade(of: name) } }
struct Level: Ink { let n: Int; var name: String { "level \(n)" } }
struct Shade: Ink { let of: String; var name: String { "shade of \(of)" } }
struct Mixed<I: Ink>: Ink { let own: I, n: Int; var name: String { "\(own.name) at \(n)" } }
extension Ink { func twice() -> some Ink { Mixed(own: self, n: 2) } }
extension Ink where Self == Plain { static var red: Plain { Plain(name: "red") }; static func mixed(_ a: String, _ b: String) -> Plain { Plain(name: a + b) } }
extension Ink where Self == Level { static var second: Level { Level(n: 2) } }
func draw<I: Ink>(_ i: I) -> String { i.name }
func drawn(_ i: some Ink, over j: some Ink) -> String { i.name + " over " + j.name }

print(draw(.red))
print(draw(.red.shaded))
print(draw(.red.faint(3)))
print(draw(.mixed("a", "b").faint(4)))
print(draw(.second.twice()))
print(drawn(.red.shaded, over: .second))
print(drawn(.second.twice().twice(), over: .red.faint(1)))
let all = [1, 2].map { draw(.red.faint($0)) }
print(all)
