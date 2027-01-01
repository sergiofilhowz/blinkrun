protocol Told: AnyObject { func told(_ s: String) }
@propertyWrapper struct Said<Value> {
    private var own: Value
    init(wrappedValue: Value) { own = wrappedValue }
    var projectedValue: String { "projected \(own)" }
    @available(*, unavailable) var wrappedValue: Value { get { fatalError() } set { fatalError() } }
    static subscript<T: Told>(_enclosingInstance on: T, wrapped wrapped: ReferenceWritableKeyPath<T, Value>, storage storage: ReferenceWritableKeyPath<T, Self>) -> Value {
        get { on[keyPath: storage].own }
        set { on.told("will \(newValue) was \(on[keyPath: storage].own)"); on[keyPath: storage].own = newValue }
    }
}
struct Table { static subscript(i: Int) -> Int { i * 2 }; static var kept = [1, 2, 3]
    static subscript(name n: String) -> Int { get { kept[n.count] } set { kept[n.count] = newValue } } }
print(Table[4], Table.self[5], type(of: Table())[6]); Table[name: "a"] += 10; print(Table.kept)
class Shop: Told {
    @Said var open = true
    @Said var names = ["a"]
    @Said var count: Int
    @Said var maybe: String?
    @Said var seen = 0 { didSet { print("didSet", oldValue, seen) } }
    var log: [String] = []
    init(_ n: Int) { count = n; maybe = nil; names.append("init"); count += 1 }
    func told(_ s: String) { log.append(s); print(s) }
}
final class Two<V>: Shop { @Said var v: V; init(v: V) { self.v = v; super.init(3); self.v = v } }
let s = Shop(5)
print(s.open, s.names, s.count, s.maybe ?? "nil")
s.open = false; s.names.append("b"); s.names[0] = "z"; s.count += 2; s.maybe = "x"; s.seen = 4
print(s.open, s.names, s.count, s.maybe ?? "nil", s.$names, s.log.count)
let t = Two(v: 1.5); t.v = 2; t.open.toggle(); print(t.v, t.open, t.$v)
s[keyPath: \.names] = []; print(s.names)
