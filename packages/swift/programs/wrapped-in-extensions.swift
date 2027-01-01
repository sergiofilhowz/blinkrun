// A variable of a type itself has its wrapper in an extension too, as the value of a task has.
struct Held {}

extension Held {
    @TaskLocal static var depth = 1
    @Twice static var two = 3
}

@propertyWrapper
struct Twice {
    private var half: Int
    var projectedValue: String { "half of it is \(half)" }
    var wrappedValue: Int {
        get { half * 2 }
        set { half = newValue }
    }
    init(wrappedValue: Int) { half = wrappedValue }
}

extension Held {
    static func deeper(_ work: () -> Void) {
        $depth.withValue(depth + 1, operation: work)
    }
}

Held.$depth.withValue(5) {
    print(Held.depth)
    Held.deeper { print(Held.depth) }
}
print(Held.depth)
print(Held.two, Held.$two)
Held.two = 4
print(Held.two, Held.$two)
