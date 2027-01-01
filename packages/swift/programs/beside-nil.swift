struct Cell: Equatable { var w = 1.0 }
struct Plain { var w = 1.0 }
final class Thing {}
let s = Cell(), i = 3, p = Plain(), t = Thing()
print(i != nil, i == nil)
print(s != nil, s == nil)
print(p != nil, p == nil)
print(t != nil, nil == t)
print("a" != nil, nil != "a", 1.5 == nil)
func f<T>(_ x: T) -> Bool { x == nil }
print(f(1), f(Int?.none), f(Int?.some(2)))
var o: Int? = 3
if o != nil && i != nil { print("both") }
