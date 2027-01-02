// What a literal or a default value is, when only what stands beside it, or what is asked of it,
// says so.

// Whole numbers by themselves are `Double`s where what is asked of them is a `Double`'s.
print((3.0 * 3 + 4 * 4).squareRoot(), (2 * 2.0).squareRoot(), (7 * 2).isMultiple(of: 7))

// An option says what its value is: `any Maker`, not the `Fixed` that is given.
protocol Option { associatedtype Value }
protocol Maker { var size: Int { get } }
struct Fixed: Maker { var size: Int }
struct MakerOption: Option { typealias Value = any Maker }
struct CountOption: Option { typealias Value = Int }
extension Option where Self == MakerOption { static var maker: Self { .init() } }
extension Option where Self == CountOption { static var count: Self { .init() } }

struct Later<T> {
    let value: T
    func then<U>(_ f: (T) -> Later<U>) -> Later<U> { f(value) }
}

struct Channel {
    func set<O: Option>(_ option: O, to value: O.Value) -> Later<Void> {
        print(value)
        return Later(value: ())
    }
    func all(_ n: Int) -> Later<Void> {
        set(.maker, to: Fixed(size: n)).then { set(.count, to: n) }
    }
}
_ = Channel().all(3)

// The lists inside a `Set` are points, as what it stands beside is a `Set` of those.
struct Point: Hashable, ExpressibleByArrayLiteral {
    var all: [Double]
    init(arrayLiteral elements: Double...) { all = elements }
}
func same<T: Equatable>(_ a: @autoclosure () -> T, _ b: @autoclosure () -> T) -> Bool { a() == b() }
let points: [Point] = [[0, 0.5], [0, 1]]
print(same(Set(points), Set([[0, 0.5], [0, 1]])), same(Set(points), Set([[1]])))

// A `Set` beside a list with optionals goes to one of optionals.
func these(_ a: Set<Int?>, _ b: Set<Int?>) -> Bool { a == b }
let some: Set<Int> = [1, 2]
print(these(some, [1, 2]), these(some, [1, nil]))

// What a `static` function leaves out says what the type around it is.
struct Stream<Element, Failure: Error> {
    let what: String
    static func make(
        of: Element.Type = Element.self, throwing: Failure.Type = Never.self, _ n: Int
    ) -> String {
        "\(Element.self) \(Failure.self) \(n)"
    }
}
struct Bad: Error {}
print(Stream.make(of: Int.self, 2), Stream.make(of: String.self, throwing: Bad.self, 3))
