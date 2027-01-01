// What an `init` of a class changes is what its caller has, through those of other classes too.
struct Reader {
    var at = 0
    mutating func next() -> Int { at += 1; return at }
}
class Base {
    let first: Int
    init(_ r: inout Reader) { first = r.next() }
    convenience init(twice r: inout Reader) { _ = r.next(); self.init(&r) }
}
final class Words: Base {
    let second: Int
    let third: String
    init(_ r: inout Reader, _ name: inout String) {
        second = r.next()
        name += "!"
        third = name
        super.init(&r)
    }
    init?(_ r: inout Reader, above least: Int) {
        second = r.next()
        third = ""
        super.init(&r)
        if first <= least { return nil }
    }
}
var r = Reader(), name = "one"
let b = Base(&r)
print(b.first, r.at)
let c = Base(twice: &r)
print(c.first, r.at)
let w = Words(&r, &name)
print(w.first, w.second, w.third, name, r.at)
print(Words(&r, above: 100) == nil, r.at)
print(Words(&r, above: 2)!.first, r.at)
func all(_ r: inout Reader) -> [Int] {
    var out: [Int] = []
    while r.at < 14 { let one = Base(&r); out.append(one.first) }
    return out
}
print(all(&r), r.at)
let make: (inout Reader) -> Base = Base.init(_:)
print(make(&r).first, r.at)
