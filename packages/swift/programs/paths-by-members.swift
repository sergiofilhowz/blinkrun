// Paths through members that a type makes up itself: what is asked of them in brackets, which are the same, and where `\.a` begins.
private struct Path<Root, Value> { let embed: (Value) -> Root, extract: (Root) -> Value? }
private protocol Pathable { associatedtype All; static var all: All { get } }
@dynamicMemberLookup private struct Case<Value> {
    let embed: (Value) -> Any, extract: (Any) -> Value?
    subscript<Member>(dynamicMember k: KeyPath<Value.All, Path<Value, Member>>) -> Case<Member> where Value: Pathable {
        let p = Value.all[keyPath: k], s = self
        return Case<Member>(embed: { s.embed(p.embed($0)) }, extract: { s.extract($0).flatMap(p.extract) })
    }
}
private enum Rows<ID: Hashable, A>: Pathable {
    case element(id: ID, action: A)
    struct All {
        subscript(id id: ID) -> Path<Rows, A> { Path(embed: { .element(id: id, action: $0) }, extract: { if case .element(let i, let a) = $0, i == id { a } else { nil } }) }
        subscript(_ n: Int, plus m: Int = 1) -> Path<Rows, Int> { Path(embed: { _ in fatalError() }, extract: { _ in n + m }) }
    }
    static var all: All { All() }
}
private enum Action: Pathable {
    case tapped, rows(Rows<Int, String>)
    struct All { var rows: Path<Action, Rows<Int, String>> { Path(embed: Action.rows, extract: { if case .rows(let r) = $0 { r } else { nil } }) } }
    static var all: All { All() }
}
@dynamicMemberLookup private struct Lens<V> { var v: V; subscript<M>(dynamicMember k: KeyPath<V, M>) -> Lens<M> { Lens<M>(v: v[keyPath: k]) } }
@dynamicMemberLookup private struct Words { subscript(dynamicMember s: String) -> String { s + "!" } }
private struct P { var a = 1, b = [5, 6, 7], c = "c" }
private func one(_ n: Int) {
    let whole = Case<Action>(embed: { $0 }, extract: { $0 as? Action }), z = Action.rows(.element(id: 2, action: "z"))
    let k: KeyPath<Case<Action>, Case<String>> = \.rows[id: n], j: KeyPath<Case<Action>, Case<Int>> = \.rows[3], i: KeyPath<Case<Action>, Case<Int>> = \.rows[3, plus: n + 3]
    for made in [whole[keyPath: k].embed("x"), whole.rows[id: 2].embed("y")] { if case .rows(.element(let id, let a)) = made as! Action { print(id, a) } }
    print(whole.rows[id: 2].extract(z)!, whole[keyPath: k].extract(z) == nil, whole[keyPath: j].extract(z)!, whole[keyPath: i].extract(z)!, whole.rows[5].extract(z)!)
}
private func same(_ n: Int) {
    let x = \Lens<P>.a, y = \Lens<P>.c.count, z: KeyPath<Lens<P>, Lens<Int>> = \.b[n], w: KeyPath<Lens<P>, Lens<Int>> = \.b[n + 1]
    print(x == \Lens<P>.a, z == w, z == \.b[1], Set([z, w, \Lens<P>.b[1], \Lens<P>.b.count]).count)
    print(Lens(v: P())[keyPath: z].v, Lens(v: P())[keyPath: w].v, Lens(v: P())[keyPath: y].v)
    print(\Words.a == \Words.b, \Words.a == \Words.a, Words()[keyPath: \.long])
}
private func begins(_ q: KeyPath<P, Int>, _ part: PartialKeyPath<P>, _ maybe: PartialKeyPath<P>?) {
    print(q == \.a, q == \.b[1], \.a == q, q != \.a, part == \.b[1], part == \.a, maybe == \.a, maybe == nil, maybe == q)
    if q == \.a || q == \.b[1] { print("one of them") }
    switch part { case \.a: print("a"); case \.b[1]: print("b"); default: print("-") }
    print([q, \.b.count].contains(\.a))
}
func pathsByMembers() { one(1); same(1); begins(\.b[1], \.b[1], \.b[1]) }
pathsByMembers()
