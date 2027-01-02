// A name that is a variable's and a function's too is the variable's where nobody calls it
let some: [Double] = [1.5], none: [Double] = []
func show(_ x: Any) { print(x) }
func told<T>(_ x: T) { print(x, T.self) }
print(some.last ?? -1, some.first ?? 2)
show(some.last ?? 2)
told(some.last ?? 2)
told(none.last ?? 2)
print("\(some.last ?? 2) \(none.first ?? 2)")
let a: Any = some.last ?? 2, list: [Any] = [some.last ?? 2, 1]
print(a, list)
print(some.last as Any, [some.last ?? 1])
// What asks for a function gets that.
let seek: ((Double) throws -> Bool) throws -> Double? = some.first
print(try seek { $0 > 1 } as Any)
struct Pair { var size: Int { 1 }; func size(_ n: Int) -> Int { n } }
let any: Any = Pair().size, f: (Int) -> Int = Pair().size
print(any, f(3))
