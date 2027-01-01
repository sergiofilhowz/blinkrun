// A closure gives this class here and that one there: where its values go says that they are `any P`
protocol Part: AnyObject { var place: Int { get } }
extension Part { var good: Bool { place > 1 } }
final class Plain: Part {
    let place: Int
    init(_ place: Int) { self.place = place }
}
final class Group: Part {
    var inside = ["a"]
    let place: Int
    init(_ place: Int) { self.place = place }
}
func parts(_ all: [Int]) -> [Part] {
    return all.map { n in
        if n == 1 { return Plain(n) }
        else if n == 2 { let m = n; return Group(m) }
        else { return Group(n) }
    }.filter(\.good)
}
print(parts([1, 2, 3]).map(\.place))
func sorted(_ all: [Int]) -> [Part] {
    return all.map { n in
        if n == 1 { return Plain(n) }
        return Group(n)
    }.sorted { $0.place > $1.place }
}
print(sorted([1, 2, 3]).map(\.place), type(of: sorted([1])))
func some(_ all: [Int]) -> [Part] {
    all.compactMap { n in
        guard n > 1 else { return nil }
        if n == 2 { return Plain(n) }
        return Group(n)
    }
}
print(some([1, 2, 3]).map { type(of: $0) })
