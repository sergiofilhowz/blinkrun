// key paths, observers, lazy, subscripts, wrappers, dynamic member lookup
struct Person { var name: String; var age: Int; var tags: [String] = []; var home = Address() }
struct Address { var street = "Main"; var number = 1; subscript(i: Int) -> Int { get { number + i } set { number = newValue - i } } }
class Account { var owner = Person(name: "Ann", age: 30); var balance = 0 { willSet { print("will", newValue) } didSet { print("did", oldValue, balance) } } }
let kp = \Person.name
var p = Person(name: "Bob", age: 20)
print(p[keyPath: kp], p[keyPath: \.age], p[keyPath: \.home.street])
p[keyPath: \.age] += 5
let w: WritableKeyPath<Person, String> = \.home.street
p[keyPath: w] = "Elm"
print(p.age, p.home.street, p[keyPath: \Person.home[3]])
let acc = Account()
acc[keyPath: \Account.balance] = 10
acc.balance += 5
acc.owner.tags.append("vip")
print(acc.owner.tags, acc[keyPath: \.owner.name])
let joined = (\Person.home).appending(path: \Address.number)
print(p[keyPath: joined])
print([p, acc.owner].map(\.name), [p, acc.owner].sorted { $0.name < $1.name }.map(\.age))
print(kp == \Person.name, kp == \Person.home.street, Set([kp as AnyKeyPath, \Person.age]).count)

struct Lazy { lazy var big: [Int] = { print("made"); return [1, 2, 3] }(); var n = 0 }
var l = Lazy(); print("before"); print(l.big.count); l.big.append(4); print(l.big); l.big = [9]; print(l.big)
class LazyC { let k = 7; lazy var double: Int = self.k * 2; lazy var f: () -> Int = { [unowned self] in self.k } }
let lc = LazyC(); print(lc.double, lc.f())

@propertyWrapper struct Clamped {
    private var value: Int; let range: ClosedRange<Int>
    var wrappedValue: Int { get { value } set { value = min(max(newValue, range.lowerBound), range.upperBound) } }
    var projectedValue: ClosedRange<Int> { range }
    init(wrappedValue: Int, _ range: ClosedRange<Int>) { self.range = range; value = min(max(wrappedValue, range.lowerBound), range.upperBound) }
}
@propertyWrapper struct Logged<T> { var wrappedValue: T { didSet { print("logged", wrappedValue) } }; init(wrappedValue: T) { self.wrappedValue = wrappedValue } }
struct Game { @Clamped(0...10) var level: Int = 20; @Logged var name = "x"; @Logged var opt: Int? = nil }
var g = Game(); print(g.level, g.$level); g.level = -4; print(g.level); g.name = "y"; g.opt = 3; g.name += "z"; print(g.name)

@dynamicMemberLookup struct Json { var d: [String: Int]; subscript(dynamicMember k: String) -> Int? { get { d[k] } set { d[k] = newValue } } }
var j = Json(d: ["a": 1]); print(j.a as Any, j.b as Any); j.c = 5; print(j.d.keys.sorted())
@dynamicMemberLookup struct Ref<T> { var value: T; subscript<U>(dynamicMember k: WritableKeyPath<T, U>) -> U { get { value[keyPath: k] } set { value[keyPath: k] = newValue } } }
var r = Ref(value: p); print(r.name, r.home.street); r.age = 77; r.home.number = 8; print(r.value.age, r.home.number)
struct Matrix { var d = [Double](repeating: 0, count: 4); subscript(r: Int, c: Int) -> Double { get { d[r * 2 + c] } set { d[r * 2 + c] = newValue } }; static subscript(x: String) -> String { x + "!" } }
var m = Matrix(); m[1, 0] = 2.5; m[0, 1] += 1; print(m.d, m[1, 0], Matrix["hi"])
struct Temp { var c: Double; var f: Double { get { c * 9 / 5 + 32 } set { c = (newValue - 32) * 5 / 9 } } }
var t = Temp(c: 100); print(t.f); t.f = 32; print(t.c)
struct Obs { var xs: [Int] = [] { didSet { print("xs", oldValue.count, xs.count) } } }
var o = Obs(); o.xs.append(1); o.xs[0] = 5; o.xs += [2, 3]; print(o.xs)
static_test()
func static_test() { S.count += 1; S.count += 1; print(S.count, S.shared.v); S.shared.v = 4; print(S.shared.v) }
struct S { static var count = { print("init count"); return 10 }(); static var shared = S(); var v = 3 }
struct Adder { let n: Int; func callAsFunction(_ x: Int) -> Int { x + n } }
print(Adder(n: 3)(4), [1, 2].map(Adder(n: 1).callAsFunction))
