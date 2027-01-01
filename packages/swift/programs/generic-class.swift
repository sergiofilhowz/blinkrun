// A type parameter that is bounded by a class is the class that is wanted where it goes, and not the bound.
class View {
    let name: String
    required init(_ n: String) { name = n }
}
class Label: View { var words: String { "label \(name)" } }
final class Title: Label { override var words: String { "title \(name)" } }

struct Maker {
    func make<V: View>(_ n: String) -> V { V(n) }
    func made<V: View>(identifier n: String, creator: ((String) -> V?)? = nil) -> V { creator?(n) ?? V(n) }
    func all<V: View>(_ n: Int, _ make: (Int) -> V = { V("\($0)") }) -> [V] { (0..<n).map(make) }
    func again<V: View>(_ v: V?) -> V { v ?? V("none") }
}
func say(_ l: Label) { print(type(of: l), l.words) }

let m = Maker()
let a: Label = m.make("a")
say(a)
let b: Title = m.made(identifier: "b")
say(b)
say(m.made(identifier: "c"))
say(m.made(identifier: "d") as Title)
print((m.make("e") as Title).words)
say(m.made(identifier: "f") { Title($0 + $0) })
say(m.made(identifier: "g") { _ in nil } as Title)
let h: Label = m.made(identifier: "h") { Title($0) }
say(h)
let i: [Label] = m.all(2)
i.forEach(say)
let j: Label = m.again(nil)
say(j)
let k: Label? = m.make("k")
print(k?.words ?? "nil")
var l = Title("l") as Label
l = m.make("l2")
say(l)
print(type(of: m.make("m") as View))
