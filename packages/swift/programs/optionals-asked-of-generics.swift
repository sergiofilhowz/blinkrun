// What a type asked for is where its value goes to an optional: the optional itself, if that does what is asked of it, or else what is in it.
final class A { let n: Int; init(_ n: Int, then: @escaping () -> Void = {}) { self.n = n } }
final class Keep {
    var all: [String: AnyObject] = [:]
    func state<S: AnyObject>(_ key: String, _ make: () -> S) -> S { if let s = all[key] as? S { return s }; let s = make(); all[key] = s; return s }
}
func same(_ a: @autoclosure () throws -> AnyObject?, _ b: @autoclosure () throws -> AnyObject?) -> Bool { (try? a()) === (try? b()) }
func objects() {
    let k = Keep()
    var a: A?
    a = k.state("a") { A(1) }
    let b: A? = k.state("a") { A(2) }
    print(a!.n, b!.n, same(k.state("a") { A(3) }, a), same(k.state("b") { A(3) }, a))
    let c: A?? = k.state("a") { A(4) }
    print(c!!.n)
}
protocol Named { var name: String { get } }
struct One: Named { var name = "one" }
struct Two: Equatable { var n = 2 }
struct Three: Hashable, Codable, Named { var n = 3; var name: String { "three" } }
class Base { var n: Int { 4 } }
final class Sub: Base { override var n: Int { 5 } }
func plain<T>(_ make: () -> T) -> T { print("T", T.self); return make() }
func named<T: Named>(_ make: () -> T) -> T { print("Named", T.self); return make() }
func equal<T: Equatable>(_ make: () -> T) -> T { print("Equatable", T.self); return make() }
func hashed<T: Hashable>(_ make: () -> T) -> T { print("Hashable", T.self); return make() }
func coded<T: Codable>(_ make: () -> T) -> T { print("Codable", T.self); return make() }
func both<T: Hashable & Named>(_ make: () -> T) -> T { print("both", T.self); return make() }
func based<T: Base>(_ make: () -> T) -> T { print("Base", T.self); return make() }
func compared<T: Comparable>(_ make: () -> T) -> T { print("Comparable", T.self); return make() }
func shown<T: CustomStringConvertible>(_ make: () -> T) -> T { print("shown", T.self); return make() }
func number<T: BinaryInteger>(_ make: () -> T) -> T { print("number", T.self); return make() }
func listed<T: Collection>(_ make: () -> T) -> T where T.Element: Equatable { print("listed", T.self); return make() }
func kinds() {
    let a: One? = named { One() }, b: One?? = named { One() }, c: One? = plain { One() }, d: One?? = plain { One() }
    let e: Two? = equal { Two() }, f: Two?? = equal { Two() }, g: Three? = hashed { Three() }, h: Three?? = coded { Three() }
    let i: Three? = both { Three() }, j: Base? = based { Base() }, k: Sub? = based { Sub() }, l: Base? = based { Sub() }
    let m: Int? = compared { 1 }, n: Int?? = shown { 2 }, o: Int? = number { 3 }, p: [Int]? = listed { [4] }, q: String?? = listed { "5" }
    print(a!.name, b!!.name, c!.name, d!!.name, e!.n, f!!.n, g!.n, h!!.n, i!.n, j!.n, k!.n, l!.n, m!, n!!, o!, p!, q!!)
}
func gone() {
    let a: Two? = equal { nil }, b: Two?? = equal { nil }, c: One? = plain { nil }, d: One?? = plain { nil }, e: Three? = hashed { nil }
    print(a == nil, b == nil, c == nil, d == nil, e == nil)
}
func several() {
    let a: One? = named { let o = One(); return o }, b: Two? = equal { print("made"); return Two() }, c: Sub? = based { let s = Sub(); print(s.n); return s }
    var d: Three?; d = hashed { let t = Three(); return t }
    func back() -> One? { named { One() } }
    func far() -> Two?? { equal { Two() } }
    print(a!.name, b!.n, c!.n, d!.n, back()!.name, far()!!.n)
}
func wider() {
    let a: Base = plain { Sub() }, b: any Named = plain { One() }, c: Base?? = based { Sub() }, d: (any Named)? = plain { One() }, e: (any Named)?? = plain { let o = One(); return o }
    let f: Base = plain { let s = Sub(); return s }, g: Base? = based { let s = Sub(); return s }
    print(a.n, b.name, c!!.n, d!.name, e!!.name, f.n, g!.n)
}
func go() { objects(); kinds(); gone(); several(); wider() }
go()
