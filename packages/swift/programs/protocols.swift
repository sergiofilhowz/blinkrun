protocol Greeter { var name: String { get }; func greet() -> String }
extension Greeter { func greet() -> String { return "Hello, \(name)" } }
struct A: Greeter { let name: String }
struct B: Greeter { let name: String; func greet() -> String { return "Yo \(name)" } }
let all: [any Greeter] = [A(name: "a"), B(name: "b")]
for g in all { print(g.greet()) }
func twice<T>(_ x: T, _ f: (T) -> T) -> T { return f(f(x)) }
print(twice(3) { $0 * 2 })
print(twice("a") { $0 + "b" })
func makeCounter() -> () -> Int { var n = 0; return { n += 1; return n } }
let c = makeCounter(); _ = c(); _ = c(); print(c())
struct Stack<T> { private var items: [T] = []; mutating func push(_ t: T) { items.append(t) }; mutating func pop() -> T? { return items.popLast() }; var count: Int { items.count } }
var s = Stack<Int>(); s.push(1); s.push(2); print(s.pop()!, s.count)
print([1,2,3,4].filter { $0 % 2 == 0 }.reduce(0, +))
print(zip([1,2],["x","y"]).map { "\($0)\($1)" }.joined(separator: ","))
print(Set([3,1,2,3]).sorted())
print("héllo".count, "héllo".uppercased(), Array("abc"), "a,b,c".split(separator: ","))
print(type(of: s), type(of: all))
