// What a function keeps to itself may be promised as a class alone.
class Base { var name: String { "base" } }
class Box<T>: Base { let held: T; init(_ t: T) { held = t } }
final class Sub: Box<Int> { override var name: String { "sub" }; init() { super.init(3) } }

func one() -> some Base { Sub() }
func two() -> some Box<Int> { Sub() }
var three: some Base { Box("x") }

protocol Makes {
    associatedtype Out: Base
    func make() -> Out
    func change(_ o: Out)
}
struct Maker: Makes {
    func make() -> some Base { Sub() }
    func change(_ o: Out) { print("changed", type(of: o), o.name) }
}
func go<M: Makes>(_ m: M) { m.change(m.make()) }

print(type(of: one()), one().name)
print(type(of: two()), two().held + 1)
print(type(of: three), three.name)
go(Maker())
let b: Base = one()
print(b is Sub)
