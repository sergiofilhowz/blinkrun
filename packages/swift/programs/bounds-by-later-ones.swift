// A type parameter whose bound names something of a parameter that comes after it
protocol Case<Root, Value> { associatedtype Root; associatedtype Value; func get(_ r: Root) -> Value? }
protocol Bound<Value>: AnyObject { associatedtype Value; var value: Value { get set } }
final class Held<V>: Bound { var value: V; init(_ v: V) { value = v } }
final class Inner<Base: Bound<Path.Root?>, Path: Case>: Bound where Path.Root: Hashable {
    let base: Base, path: Path
    init(base: Base, path: Path) { self.base = base; self.path = path }
    var value: Path.Value? {
        get { base.value.flatMap(path.get) }
        set { if newValue == nil { base.value = nil } }
    }
}
func inner<B: Bound<P.Root?>, P: Case>(_ b: B, _ p: P) -> P.Value? { b.value.flatMap { p.get($0) } }
struct Len: Case { func get(_ s: String) -> Int? { s.isEmpty ? nil : s.count } }
let h = Held<String?>("four")
let i = Inner(base: h, path: Len())
print(i.value as Any, inner(h, Len()) as Any)
i.value = nil
print(h.value as Any, i.value as Any)
