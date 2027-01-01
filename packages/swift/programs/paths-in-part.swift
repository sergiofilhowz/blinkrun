// A key path that says only where it begins, or not even that: what is read through it, and what one that goes on from it is.
struct E { var m = [1, 2], n = 3 }
let x = E(), any: AnyKeyPath = \E.n, part: PartialKeyPath<E> = \E.m
print(x[keyPath: any] as Any, x[keyPath: part])
let all: [PartialKeyPath<E>] = [\.n, \.m]
for p in all { print(x[keyPath: p], "\(x[keyPath: p])", type(of: x[keyPath: p])) }
print(all.map { x[keyPath: $0] }, all.map { "\(x[keyPath: $0])" }.joined(separator: "|"))
if let v = x[keyPath: any] as? Int { print(v) }
let o = "text"[keyPath: any]; print(o as Any)
final class N { var s = "a", q: String? = "c"; let c = 4 }
struct R { var n: N?; var m = [1, 2]; var k = E() }
let chained = \R.n?.q, more = chained.appending(path: \.?.count), held = (\R.k).appending(path: \.n)
var r = R(); r.n = N(); r[keyPath: held] = 5
print(r[keyPath: more] as Any, r[keyPath: held], r.k.n, type(of: chained), type(of: held))
let first: AnyKeyPath = \R.k, second: AnyKeyPath = \E.n, half: PartialKeyPath<R> = \R.k
print(first.appending(path: second) == (\R.k.n), first.appending(path: \String.count) as Any, half.appending(path: second) == (\R.k.n), half.appending(path: \E.m) == (\R.k.m))
if let p = first.appending(path: second) as? WritableKeyPath<R, Int> { r[keyPath: p] += 1; print(r.k.n) }
if let p = half.appending(path: second) { print(r[keyPath: p]) }
if let p = (\R.n as AnyKeyPath).appending(path: \N?.!.s) as? ReferenceWritableKeyPath<R, String> { r[keyPath: p] = "z"; print(r.n!.s) }
let maybe: AnyKeyPath? = \R.k.n, perhaps: PartialKeyPath<R>? = \R.k, hashed: [AnyHashable] = [\R.m, 1]
print(maybe == \R.k.n, \R.m == maybe, maybe != \R.k.n, maybe == nil, perhaps == \.k, hashed[0] == AnyHashable(\R.m), hashed.contains(\R.k))
