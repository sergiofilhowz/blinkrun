// `any P?` is an optional of any P, without the brackets, and so is `some P?` in a parameter.
protocol Near: AnyObject { var n: Int { get } }
final class One: Near {
    let n = 3
}
final class Holder {
    weak var near: any Near?
    var other: any Near? = nil
    var many: [any Near?] = []
}
func taken(_ x: some Near?) -> Int { x?.n ?? 0 }
func given(_ f: (any Near?) -> Int) -> Int { f(nil) }

let one = One(), h = Holder()
print(h.near == nil, h.other == nil)
h.near = one
h.other = one
h.many = [one, nil]
print(h.near!.n, h.other?.n ?? 0, h.many.compactMap { $0?.n }, taken(one), given { $0?.n ?? 7 })
