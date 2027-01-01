// Operators of a type's own that make an expression, in functions that take one or a closure
protocol Sayable {}
protocol Queryable: Sayable {}
protocol Columned: Queryable { var name: String { get } }
extension Columned where Self: CodingKey { var name: String { stringValue } }
struct Query: Queryable { var s: String }
struct Column: Queryable { var n: String; init(_ n: String) { self.n = n } }
extension Int: Sayable {}
extension Bool: Sayable {}
extension Queryable {
    static func == (l: Self, r: (any Sayable)?) -> Query { Query(s: "any \(r as Any)") }
    static func == (l: Self, r: Bool) -> Query { Query(s: "bool \(r)") }
    static func == (l: (any Sayable)?, r: Self) -> Query { Query(s: "left \(l as Any)") }
    static func == (l: Bool, r: Self) -> Query { Query(s: "left bool \(l)") }
    static func == (l: Self, r: some Queryable) -> Query { Query(s: "both") }
    static func != (l: Self, r: (any Sayable)?) -> Query { Query(s: "not any \(r as Any)") }
    static func != (l: Self, r: Bool) -> Query { Query(s: "not bool \(r)") }
    static func != (l: Self, r: some Queryable) -> Query { Query(s: "not both") }
    static func ?? (l: Self, r: some Sayable) -> Query { Query(s: "or \(r)") }
}
struct Request<T> {
    typealias Parts = Never.Type
    var all: [String] = []
    func filter(_ p: some Queryable) -> Self { var c = self; if let q = p as? Query { c.all.append(q.s) }; return c }
    func filter(literal: String) -> Self { self }
    func filter(_ p: (Parts) throws -> any Queryable) rethrows -> Self { self }
    func including<A>(all: Request<A>) -> Self { var c = self; c.all += all.all; return c }
    func including<A>(optional: Request<A>) -> Self { self }
    func forKey(_ k: String) -> Self { self }
    func forKey(_ k: some CodingKey) -> Self { self }
}
struct Record {
    static func many<T>(_ t: T.Type, key: String? = nil) -> Request<T> { Request() }
    func first(_ c: some Collection<String>) -> String { "texts" }
    func first(_ c: some Collection<any Columned>) -> String { "any" }
    func first(_ c: some Collection<some Columned>) -> String { "some" }
}
func inner(_ n: Int) -> Request<String> { Record.many(String.self).filter(Column("c") == n).forKey("x") }
func queries() {
    let r = Request<Int>().filter(Column("a") != 3)
        .including(all: Record.many(Int.self).filter(Column("b") == 7)
            .including(all: Record.many(String.self).filter(Column("c") == 11).forKey("x"))
            .including(all: Record.many(String.self).filter(Column("d") != true).forKey("y"))
            .forKey("z"))
        .including(all: Record.many(Int.self).filter(Column("b") != Column("e"))
            .including(all: Record.many(String.self).filter(Column("c") == nil).forKey("x"))
            .including(all: Record.many(String.self).filter(Column("d") ?? 2).forKey("y"))
            .forKey("z"))
    print(r.all)
    enum CodingKeys: String, CodingKey, Columned { case name, other }
    let some: Set<CodingKeys> = [.name]
    let same: Bool = CodingKeys.name == CodingKeys.other
    print(CodingKeys.other.name, some.contains(.name), some.contains(.other), same)
    print(Record().first(["a"]), Record().first([CodingKeys.name]), Record().first([CodingKeys.name] as [any Columned]))
}
queries()
