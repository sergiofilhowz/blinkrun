// A member of two protocols of which a generic type has one only where its argument has it: the one of the other is meant.

protocol Seen { var name: String { get } }
protocol Tabbed: Seen {}
struct Word: Seen { var name: String { "word" } }
struct Leaf: Tabbed { var name: String { "leaf" } }
struct Pair<A: Seen, B: Seen>: Seen { let a: A, b: B; var name: String { a.name + "+" + b.name } }
@resultBuilder struct Build {
    static func buildBlock<A: Seen>(_ a: A) -> A { a }
    static func buildBlock<A: Seen, B: Seen>(_ a: A, _ b: B) -> Pair<A, B> { Pair(a: a, b: b) }
}
struct Box<C> { let c: C; init(of c: C, _ n: Int) { self.c = c } }
extension Box: Seen where C: Seen { var name: String { "box of " + c.name }; init(@Build _ f: () -> C) { self.init(of: f(), 0) } }
extension Box: Tabbed where C: Tabbed {}
struct Each<C> { let c: [C]; init(of c: [C], _ n: Int) { self.c = c } }
extension Each: Seen where C: Seen { var name: String { c.map(\.name).joined(separator: ",") }; init(_ n: Int, @Build _ f: (Int) -> C) { self.init(of: (0..<n).map(f), 0) } }
extension Each: Tabbed where C: Tabbed {}
struct Kept<C: Seen>: Seen { let c: C, by: String; var name: String { c.name + " " + by } }
extension Seen { func said(_ s: String = "", @Build _ f: () -> some Seen) -> some Seen { Kept(c: self, by: "seen \(f().name)") } }
extension Tabbed { func said(_ s: String = "", @Build _ f: () -> some Seen) -> some Tabbed { self } }

print(Box { Word(); Word() }.said { Word() }.name)
print(Box { Word() }.said { Word() }.name)
print(Box { Leaf() }.said { Word() }.name)
print(Each(2) { _ in Word().said { Leaf() } }.said { Word() }.name)
print(Each(2) { _ in Leaf() }.said { Word() }.name)
let b = Box { Word(); Word() }
print(b.said { Word() }.name)
