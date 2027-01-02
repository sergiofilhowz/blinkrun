// Wrappers whose variable says only a part of its type, closures given to a wrapper, and functions
// that only the type of their errors sets apart
struct CoreErr: Error {}
func pool<T>(_ c: () throws(any Error) -> T) throws(any Error) -> T { try c() }
func pool<T>(_ c: () throws(CoreErr) -> T) throws(CoreErr) -> T { try c() }
func pool<T>(_ c: () -> T) -> T { c() }
@propertyWrapper struct Kept<O> { var wrappedValue: List<O>; init(_ p: Pub<O>) { wrappedValue = List() } }
struct List<O> { var all: [O] = [] }
struct Pub<O> {}
struct Thing { static let pub = Pub<Int>() }
struct Shown {
    @Kept(Thing.pub) private var all: List
    var n: Int { all.all.count + (all.all.first ?? 0) }
}
@propertyWrapper struct Get { var wrappedValue: String; init(_ n: String, get: (Int, String?) -> String) { wrappedValue = get(1, nil) } }
struct Has {
    @Get("a", get: { a, b in
        if let name = b { return name }
        let name: String
        switch a { case 0: name = "a"; default: name = "b" }
        return name
    })
    var x: String
}
print(Shown().n, Has().x)
@propertyWrapper struct Box<V> { var wrappedValue: V; init(wrappedValue: V) { self.wrappedValue = wrappedValue } }
struct Boxes { @Box var s: Set = [1, 2]; @Box var t: Dictionary = ["a": 1]; @Box var u: Array<_> = [1.5]; @Box var v: Optional = 3; let w = 2 }
print(Boxes().s.count, Boxes().t["a"]!, Boxes().u, Boxes().v!)
func which() throws { let a = try pool { () throws(CoreErr) -> Int in 1 }; print(a, pool { 2 }) }
try which()
