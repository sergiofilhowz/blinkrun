// What a `some` of a parameter says may need what is asked of the other types, and an alias of a protocol may
// be reached by one below it: `(some P).Alias`, `K.Alias`.
protocol Cases { associatedtype Paths; static var paths: Paths { get } }
protocol Path<Root, Value> { associatedtype Root; associatedtype Value; func get(_ r: Root) -> Value? }
struct Box<Value> { var v: Value }
extension Box {
    subscript<Member>(path path: KeyPath<Value.Paths, some Path<Value, Member>>) -> Box<Member>? where Value: Cases {
        Value.paths[keyPath: path].get(v).map { Box<Member>(v: $0) }
    }
    subscript<Enum: Cases, Member>(path path: KeyPath<Enum.Paths, some Path<Enum, Member>>) -> Box<Member?> where Value == Enum? {
        Box<Member?>(v: v.flatMap { Enum.paths[keyPath: path].get($0) })
    }
}
enum Way: Cases {
    case left(Int), right(String)
    struct Paths { var left = Left(), right = Right() }
    static var paths: Paths { Paths() }
    struct Left: Path { func get(_ w: Way) -> Int? { if case .left(let n) = w { n } else { nil } } }
    struct Right: Path { func get(_ w: Way) -> String? { if case .right(let s) = w { s } else { nil } } }
}
print(Box(v: Way.left(3))[path: \.left]!.v + 1, Box(v: Way.left(3))[path: \.right] == nil)
print(Box<Way?>(v: .right("r"))[path: \.right].v ?? "-", Box<Way?>(v: nil)[path: \.left].v ?? 0)
func == <T>(a: Box<T>?, b: _OptionalNilComparisonType) -> Bool { if case .none = a { true } else { false } }

protocol Reads<Value> { associatedtype Value; func read() -> Value }
protocol Writes<Value>: Reads { func write(_ v: Value) }
extension Reads { typealias Default = WithDefault<Self> }
struct WithDefault<Base: Reads>: Reads { let base: Base, other: Base.Value; func read() -> Base.Value { other } }
struct File: Writes { var name: String; func read() -> Int { name.count }; func write(_ v: Int) { print("writes \(v)") } }
struct Shared<Value> {
    var v: Value
    init<K: Writes<Value>>(_ key: K.Default) { v = key.read(); key.base.write(v) }
    init(reads key: (some Reads<Value>).Default) { v = key.base.read() }
    init(both key: (some Writes<Value>).Default, _ other: some Reads<Value>) { v = other.read(); key.base.write(v) }
}
let key = WithDefault(base: File(name: "four"), other: 9)
print(Shared(key).v, Shared(reads: key).v, Shared(both: key, File(name: "seven77")).v)
