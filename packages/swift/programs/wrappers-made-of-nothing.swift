// A wrapper that says itself what it begins with, and is a class or has more `init`s in extensions.

@propertyWrapper
final class Flag {
    var wrappedValue = false
    let names: [String]
    init(_ names: String...) { self.names = names }
    var projectedValue: [String] { names }
}

@propertyWrapper
final class Key<Value> {
    var held: Value?
    var wrappedValue: Value { held! }
    init() {}
    var projectedValue: Value? { held }
}

protocol Empty { static var empty: Self { get } }
extension Int: Empty { static var empty: Int { 0 } }
extension String: Empty { static var empty: String { "-" } }

@propertyWrapper
enum Field<Value> {
    case none(Value), some(Value)
    var wrappedValue: Value {
        get { switch self { case .none(let one), .some(let one): one } }
        set { self = .some(newValue) }
    }
}
extension Field where Value: Empty { init() { self = .none(.empty) } }

final class Command {
    @Flag() var quiet: Bool
    @Flag("-v", "--verbose") var verbose: Bool
    @Key var name: String
    @Field() var count: Int
    @Field() var title: String
}

// An `==` of the program for all that a protocol is for stands for the one that is made.
protocol Named { var name: String { get } }
func == <N: Named>(a: N, b: N) -> Bool { a.name == b.name }
struct Person: Named, Equatable { var name: String, age: Int }

func wrappersOfNothing() {
    var command = Command()
    command.verbose = true
    command.count = 3
    print(command.quiet, command.verbose, command.$quiet, command.$verbose, command.$name as Any)
    print(command.count, command.title)
    let a = Person(name: "a", age: 1), b = Person(name: "a", age: 2)
    print(a == b, [a].contains(b), a != b)
}
wrappersOfNothing()
