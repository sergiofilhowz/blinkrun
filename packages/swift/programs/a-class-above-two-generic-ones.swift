// What two values of a generic class are both of, where each is of something else.
class Base: Equatable {
    static func == (a: Base, b: Base) -> Bool { a === b }
}
class Box<T>: Base {}
final class One: Box<One> {}
class Other: Base {}

func same<T: Equatable>(_ a: T, _ b: T) -> Bool { a == b }

let one = One(), plain: Box<AnyObject>? = Box<AnyObject>(), other: Other? = Other()
print(same(other, one))
print(same(plain, one))
print(same(one, plain))
let up: Base = one
print(same(up, one))
let boxes = [Box<Int>(), Box<String>(), One()]
print(type(of: boxes))
let alike = [one, Box<One>()]
print(type(of: alike))

func takes(_ b: Box<AnyObject>) -> String { "any object" }
func takes(_ b: Base) -> String { "the base" }
print(takes(one))
