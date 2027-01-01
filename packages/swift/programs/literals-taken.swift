// Numbers in a list that a closure takes one by one: what the closure does with one says what they are.
struct S { let f: Float }
let a: [S] = [0.5, 0.25].map { S(f: $0) }
let b = [1, 2, 3].map { $0 * 2.5 }
let c = [1, 2].map { S(f: $0) }
let d: [Float] = [1, 2].map { $0 / 3 }
func half(_ x: Float) -> Float { x / 2 }
let e = [1.5, 2].map(half)
let g = [1, 2, 3].filter { $0 > 1 }.map { Double($0) * 1.5 }
let h = [1, 2, 3].reduce(0) { $0 + $1 }
let i = [1, 2, 3].map { "\($0)" }
print(a, b, c, d, e, g, h, i, type(of: b))
