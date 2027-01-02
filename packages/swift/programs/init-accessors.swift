// Variables whose accessors have an `init`: what an `init` gives them first goes to that one, and gives the
// fields that it names their first value.
struct Angle: CustomStringConvertible {
    var degrees: Double
    var radians: Double {
        @storageRestrictions(initializes: degrees)
        init(given) { print("init \(given)"); degrees = given * 100 }
        get { degrees / 100 }
        set { print("set \(newValue)"); degrees = newValue * 100 }
    }
    init(degrees: Double) { self.degrees = degrees }
    init(radians: Double) { self.radians = radians }
    init(twice: Double) { radians = twice; radians = twice + 1; radians += 1 }
    init(one: Double, or other: Double?) {
        if let other { self.degrees = other } else { self.radians = one }
        print("there", degrees)
    }
    var description: String { "\(degrees)°" }
}
print(Angle(degrees: 5), Angle(radians: 2))
print(Angle(twice: 1))
print(Angle(one: 3, or: nil), Angle(one: 3, or: 8))

// The one that nobody wrote takes the variable and not what it is kept in; `newValue` has no name of its own.
struct Kept { var n: Int; init(_ n: Int) { self.n = n } }
struct Item<T> {
    private var _name: String
    var name: String = "none" {
        @storageRestrictions(initializes: _name) init { print("name \(newValue)"); _name = newValue }
        get { _name }
        set { _name = newValue }
    }
    private var _pair: (Kept, [T])
    var pair: (Int, [T]) {
        @storageRestrictions(initializes: _pair) init(p) { _pair = (Kept(p.0), p.1) }
        get { (_pair.0.n, _pair.1) }
    }
    let id: Int
    var maybe: Int? { init { print("maybe \(String(describing: newValue))") } get { id } }
}
let item = Item<String>(pair: (4, ["a"]), id: 9)
print(item.name, item.pair, item.maybe ?? 0)
var other = Item(name: "mine", pair: (5, [1.5]), id: 7, maybe: 3)
other.name += "!"
print(other.name, other.pair)

// In a class, with what the one above has; with a field that is given beside it, and one that it only reads
class Above { let n: Int; init(n: Int) { self.n = n } }
final class Below: Above {
    let scale: Int
    var _all: [Int], _last: Int?
    var all: [Int] {
        @storageRestrictions(initializes: _all, _last, accesses: scale)
        init(given) { _all = given.map { $0 * scale }; _last = given.last }
        get { _all }
        set { _all = newValue; _last = nil }
    }
    init(_ all: [Int], scale: Int) {
        self.scale = scale
        self.all = all
        super.init(n: all.count)
        self.all.append(0)
    }
    deinit { print("gone") }
}
do { let b = Below([1, 2], scale: 10); print(b.all, b._last as Any, b.n) }

// Where a setter changes nothing of it, the first value does all the same.
struct Steady {
    var _n: Int
    var n: Int { @storageRestrictions(initializes: _n) init { _n = newValue } get { _n } nonmutating set { print("not \(newValue)") } }
    init(_ n: Int) { self.n = n; self.n = n + 1 }
}
print(Steady(3).n)

// In a class, `Self` is the one that is made.
class Base {
    class var step: Int { 1 }
    var _n: Int
    var n: Int {
        @storageRestrictions(initializes: _n) init(x) { _n = x * Self.step }
        get { _n } set { _n = newValue }
    }
    required init(_ n: Int) { self.n = n }
    static func make(_ n: Int) -> Self { Self(n) }
}
final class Tens: Base { override class var step: Int { 10 } }
print(Base(3).n, Tens(3).n, Tens.make(4).n, (Tens.self as Base.Type).init(5).n)
