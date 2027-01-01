// `_openExistential`, with which packages open what is in an `any` in Swift 5
protocol Named { var name: String { get } }
struct Cat: Named { var name = "cat" }
struct Dog: Named { var name = "dog"; var age = 3 }

func told<T: Named>(_ it: T) -> String { "\(T.self) \(it.name) \(MemoryLayout<T>.size)" }
let all: [any Named] = [Cat(), Dog()]
for one in all { print(_openExistential(one, do: told)) }
print(all.map { _openExistential($0, do: told) }.count)

func size<T>(_ type: T.Type) -> Int { MemoryLayout<T>.size }
let type: Any.Type = Int16.self
print(_openExistential(type, do: size))

func same(_ one: Any, _ other: Any) -> Bool {
    func open<T>(_: T.Type) -> Bool? { (Box<T>.self as? any Compares.Type)?.same(one, other) }
    return _openExistential(Swift.type(of: one), do: open) ?? false
}
enum Box<T> {}
protocol Compares { static func same(_ one: Any, _ other: Any) -> Bool }
extension Box: Compares where T: Equatable {
    static func same(_ one: Any, _ other: Any) -> Bool { one as? T == other as? T }
}
print(same(1, 1), same(1, 2), same("a", "a"), same(Cat(), Cat()))

func fails<T>(_ it: T) throws -> T { throw CancellationError() }
do { print(try _openExistential(1 as Any, do: fails)) } catch { print(error) }
