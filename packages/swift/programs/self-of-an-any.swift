// What a method of a class gives as `Self` is, called on an `any P` of such objects, an `any P`.

class L { func me() -> Self { self }; func maybe() -> Self? { self } ; var tag: Int { 1 } }
protocol P: L { var x: Int { get } }
protocol Q { var y: Int { get } }
final class M: L, P, Q { let x = 7; let y = 8 }
let p: any P = M()
print(p.me().x, p.maybe()?.x ?? 0)
let o: (any P)? = p
print(o?.maybe()?.x ?? 0, (o?.maybe() ?? p).x)
let q: L & Q = M()
print(q.me().y, q.maybe()!.y, q.me().tag)
