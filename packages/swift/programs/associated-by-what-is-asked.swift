// A type that a protocol asks for isn't taken from a member that gives something else
struct Place: Comparable { var n: Int; static func < (a: Place, b: Place) -> Bool { a.n < b.n } }
protocol Value {}
extension Int: Value {}
final class Line {
    let v = [1, 2, 3]
    subscript(_ i: Int) -> (any Value)? { v[i] }
    subscript<V: Value>(_ i: Int) -> V { v[i] as! V }
    subscript(_ c: some Equatable) -> (any Value)? { nil }
}
extension Line: RandomAccessCollection {
    typealias Index = Place
    var startIndex: Place { Place(n: 0) }
    var endIndex: Place { Place(n: 3) }
    subscript(position: Place) -> (String, Int) { ("c\(position.n)", v[position.n]) }
    func index(after i: Place) -> Place { Place(n: i.n + 1) }
    func index(before i: Place) -> Place { Place(n: i.n - 1) }
    func index(_ i: Place, offsetBy n: Int) -> Place { Place(n: i.n + n) }
    func distance(from a: Place, to b: Place) -> Int { b.n - a.n }
}
func line() {
    let r = Line()
    print(r.map { $0.0 }, r.count, r.last!, r.dropFirst().first!, r[0] as Int, type(of: r.dropFirst()))
}
line()
