func tup<each T>(_ t: repeat each T) -> (repeat each T) { (repeat each t) }
print(tup(1, "a", 2.5)); print(tup(7)); print(tup())
func many<each T: CustomStringConvertible>(_ t: repeat each T) -> [String] { var out: [String] = []; repeat out.append((each t).description); return out }
print(many(1, true, "x"), many())
func two<each T, U>(_ a: U, _ t: repeat each T, last: Int = 9) -> String { "\(a) \((repeat each t)) \(last)" }
print(two("p", 1, 2)); print(two("p", 1, 2, last: 3)); print(two(1))
struct Box<T> { let t: T }
func boxes<each T>(_ t: repeat each T) -> (repeat Box<each T>) { (repeat Box(t: each t)) }
print(boxes(1, "b"))
func names<each T>(_ t: repeat (each T).Type) -> String { var s = ""; repeat s += "\((each t))," ; return s }
print(names(Int.self, String.self))
func over<T>(_ t: T) -> String { "one" }
func over<each T>(_ t: repeat each T) -> String { "pack" }
print(over(1), over(1, 2))
