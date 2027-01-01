typealias Case = (literal: String, utf16: [UInt8], n: Int)
let all: [Case] = [Case("Test", [0, 84], 1), Case(literal: "b", utf16: [], n: 2)]
print(all)
typealias Pair<T> = (T, T)
print(Pair<Int>(1, 2), Pair<Double>(3, 4))
typealias Maybe = Int?
print(Maybe(3) as Any)
func make<T>(_ a: T, _ b: T) -> (T, T) { typealias Two = (T, T); return Two(a, b) }
print(make("x", "y"), make(1, 2).1)
func inside() { typealias One = (name: String, all: [UInt8]); let l: [One] = [One("a", [1]), One(name: "b", all: [])]; print(l) }
inside()
