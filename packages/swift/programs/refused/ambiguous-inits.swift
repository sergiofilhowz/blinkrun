// A value of a type whose `init`s take the same but for a label
func e(_ b: Bool) { print(b) }
func t() {
    print(["a b"].map(String.init)) // refused
    e(["a b"].map(String.init) == ["a b"]) // refused
    let b: [String] = ["a b"].map(String.init); print(b) // refused
    print(["a b"[...]].map(String.init), [1, 2].map(String.init), ["1", "x"].compactMap(Int.init), ["1"].map(Double.init))
    let s = "a"; _ = [s].map(String.init) // refused
    _ = [s].map(Substring.init) // refused
    _ = [s].map(Character.init)
    _ = [1].map(Int.init) // refused
    _ = [1].map(Double.init)
    _ = [1.5].map(Int.init)
    _ = [s].map(String.init(describing:))
    let f: (String) -> String = String.init; _ = f // refused
    let g: (Int) -> String = String.init; _ = g
    _ = [[1]].map(Array.init)
    _ = [[1]].map(Set.init)
    _ = [[1]].map(Set<Int>.init)
    _ = [s].map(Optional.init)
    _ = s.map(String.init).joined()
    _ = [s].flatMap(Array.init)
    _ = [UInt8(1)].map(Unicode.Scalar.init)
    _ = [s].map(Unicode.Scalar.init)
    _ = [s].compactMap(Bool.init)
    _ = [Int8(1)].map(UInt8.init)
    _ = [Int8(1)].map(UInt8.init(bitPattern:))
    _ = ["a", "b"].reduce("", +)
    _ = [(1, 2)].map(Range.init)
}
struct A { let a: Int; init(a: Int) { self.a = a }; init(b: Int) { a = b }; init(c: String) { a = 0 } }
_ = [1].map(A.init) // refused
_ = ["1"].map(A.init)
t()
