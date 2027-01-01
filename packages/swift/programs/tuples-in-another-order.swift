// A tuple whose names don't stand as those of the type that it goes to, or that has other ones
func a(_ on: Bool) -> (low: Int, high: Int) { if on { return (high: 3, low: 1) }; return (low: 5, high: 7) }
func b() -> (Int, Int) { let t: (Int, Int) = (x: 1, y: 2); return t }
struct Range2 { var ends: (from: Double, to: Double) }
let r = Range2(ends: (to: 2, from: 1))
print(a(true), a(false), b(), r.ends)
var t: (low: Int, name: String) = (name: "a", low: 1)
t = (2, "b")
print(t)
t = (name: "c", low: 4)
print(t.low, t.name)
let maybe: (low: Int, high: Int)? = (high: 1, low: 2)
print(maybe!.low, maybe!.high)
let several: [(a: Int, b: Int)] = [(b: 1, a: 2), (a: 3, b: 4), (5, 6)]
print(several)
func way(_ on: Bool) -> (a: Int, b: Int) { on ? (b: 7, a: 8) : (a: 9, b: 10) }
print(way(true), way(false))
let mixed: (Int, last: String, Int) = (last: "z", 1, 2)
print(mixed.0, mixed.last, mixed.2)
let whole = (b: 1, a: "x"), turned: (a: String, b: Int) = whole
print(turned.a, turned.b, (whole as (a: String, b: Int)).a)
