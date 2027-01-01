// Wrappers on parameters, on variables of functions inside of functions, and by other names; who watches a variable that an `init` sets
@propertyWrapper struct Clamp<V: Comparable> {
    var held: V; let all: ClosedRange<V>
    init(wrappedValue: V, _ all: ClosedRange<V>) { self.all = all; held = min(max(wrappedValue, all.lowerBound), all.upperBound) }
    var wrappedValue: V { get { held } set { held = min(max(newValue, all.lowerBound), all.upperBound) } }
    var projectedValue: String { "\(held) of \(all)" }
}
@propertyWrapper struct Raised<T> { var wrappedValue: T; var projectedValue: Self { self } }
typealias Up = Raised
typealias UpInt = Raised<Int>

func area(@Clamp(0...10) _ w: Int, @Clamp(0...5) by h: Int = 9) -> Int { w * h }
func told(@Clamp(0...10) n: Int) { print(n, $n, _n.held) }
func raised(@Up _ a: String, @UpInt b: Int) { print(a, _a, b, $b) }
struct Box {
    @Up var a: Int; @UpInt var b = 2
    static func size(@Clamp(1...3) _ n: Int) -> Int { n }
    func sum(@Clamp(0...1) _ n: Int) -> Int { a + b + n }
}
func inner() {
    func deeper() -> [Int] {
        @Clamp(0...100) var n = 250
        let more = { n += 1; n -= 30 }
        more(); more()
        return [n, _n.held]
    }
    print(deeper())
}

class Watched {
    var n = 0 { didSet { print("did", oldValue, n) } }
    init() {
        n = 1
        defer { n = 2 }
        n = 3
        func f() { n = 4 }
        f()
        _ = { self.n = 5 }()
    }
}
struct Counted {
    var n = 0 { willSet { print("will", newValue) } }
    init() { n = 1; defer { n = 2 }; self.n = 7 }
}

func adds(_ all: (Int, Int...) -> Int) { print(all(1), all(1, 2), all(1, 2, 3)) }
func count(_ a: Int, _ more: Int...) -> Int { a * 100 + more.count }

print(area(20, by: 4), area(3), area(-1))
told(n: 77)
raised("x", b: 4)
print(Box(a: 1).sum(50), Box.size(0), Box.size(9), Box(a: 3))
inner()
_ = Watched(); _ = Counted()
adds(count); adds { $0 + $1.reduce(0, +) }; adds { a, more in a - more.count }
let held = count, all: [(Int, Int...) -> Int] = [count, { $1.last ?? $0 }]
print(held(1, 2, 3), all.map { $0(7, 8, 9) }, type(of: held))
