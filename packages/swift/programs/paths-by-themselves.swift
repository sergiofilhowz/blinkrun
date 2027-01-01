// Key paths that are called as they are written, types of `A & B` that are called, and what goes to
// both an `any P` and an `Any`.
@dynamicMemberLookup struct Case<Value> {
    subscript<Part>(dynamicMember path: KeyPath<Value, Part>) -> Case<Part> { Case<Part>() }
}
extension KeyPath {
    func callAsFunction<Whole, Part>(_ value: Part) -> Whole?
    where Root == Case<Whole>, Value == Case<Part> {
        print(Whole.self, Part.self, value)
        return nil
    }
}
struct Size: Equatable { var width = 1; var name = "a" }
print((\Case<Size>.width)(3) == nil, (\Case<Size>.name)("b") == nil)
func same<T: Equatable>(_ a: @autoclosure () -> T, _ b: @autoclosure () -> T) -> Bool { a() == b() }
print(same((\Case<Size>.width)(3), .some(Size())))

var counts = [PartialKeyPath<Size> & Sendable: Int](uniqueKeysWithValues: [(\Size.width, 1)])
let more: [PartialKeyPath<Size> & Sendable: Int] = [\.name: 2]
counts.merge(more) { $1 }
print(counts[\.width] ?? 0, counts[\.name] ?? 0, counts.count)
var errors = [Error & Sendable]()
errors.append(CancellationError())
print(errors.count)

protocol Shape {}
extension Int: Shape {}
enum Either { case shape(Shape), number(Int) }
struct Path<Root, Value> {
    let embed: (Value) -> Root
    init(_ embed: @escaping (Value) -> Root) { self.embed = embed }
    func extract(from root: Root) -> Value? { nil }
}
func isNil(_ value: @autoclosure () -> Any?) -> Bool { value() == nil }
print(isNil(Path(Either.shape).extract(from: .number(100))))
print(same(Path(Either.shape).extract(from: .shape(100)) as? Int, nil))
