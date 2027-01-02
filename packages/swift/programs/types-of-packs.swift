// The types of a pack as values: `(each P).self` in a loop, in a tuple, given on, in a function and in a type
func one<T>(_ t: T.Type) -> T.Type { print(T.self); return t }
func names<each P>(_ p: repeat each P) -> [String] { var n: [String] = []; for t in repeat (each P).self { n.append("\(t)") }; return n }
func lengths<each P>(_ p: repeat each P) -> Int {
    func g(_ t: repeat (each P).Type) -> Int { var n = 0; for x in repeat each t { n += "\(x)".count }; return n }
    return g(repeat (each P).self)
}
struct Kinds<each P> {
    func names() -> [String] { var n: [String] = []; for t in repeat (each P).self { n.append("\(t)") }; return n }
    func sizes() -> [Int] { var n: [Int] = []; for s in repeat MemoryLayout<each P>.size { n.append(s) }; return n }
    func all() -> (repeat (each P).Type) { (repeat (each P).self) }
    func through() -> (repeat (each P).Type) { (repeat one((each P).self)) }
    static func list() -> [Any.Type] { var a: [Any.Type] = []; repeat a.append((each P).self); return a }
}
func main() {
    print(names(1, "a"), names(), names(2), lengths(1, "a"), lengths(), lengths(2.5))
    print(Kinds<Int, String>().names(), Kinds< >().names(), Kinds<Int8, Int>().sizes())
    print(Kinds<Int, Bool>().all(), Kinds<Int, Bool>().through(), Kinds<Int, Bool>.list().count)
}
main()
