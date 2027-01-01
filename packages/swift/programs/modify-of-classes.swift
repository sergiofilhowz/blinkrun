import Foundation
// A property that is changed in place, in classes: of one that is overridden, and of one whose
// name only others override.
final class Box {
    var inner = 3
    var value: Int { get { return inner } _modify { defer { print("end") }; yield &inner } }
}
let b = Box()
b.value -= 1
b.value = b.value * 10
print(b.value)

class Shelf {
    var books = ["a"]
    var all: [String] {
        get { return books }
        _modify { print("shelf"); yield &books }
    }
    subscript(i: Int) -> String { get { books[i] } _modify { yield &books[i] } }
}
class Sorted: Shelf {
    override var all: [String] {
        get { return super.all.sorted() }
        set { print("sorted"); super.all = newValue.sorted() }
    }
    override subscript(i: Int) -> String { get { super[i].uppercased() } set { super[i] = newValue + "!" } }
}
for s in [Shelf(), Sorted()] {
    s.all.append("0")
    s.all = ["d", "b"] + s.all
    s[0] += "?"
    print(s.all, s[1], s.books)
}

// Classes of functions, which override what nobody else does.
class Shape { func corners() -> Int { 0 }; var title: String { "shape" }; class func make() -> String { "plain" } }
func tell(_ s: Shape) { print(s.corners(), s.title, type(of: s).make()) }
tell(Shape())
func later() {
    class Square: Shape {
        override func corners() -> Int { 4 }
        override var title: String { "square" }
        override class func make() -> String { "drawn" }
    }
    tell(Square())
    let closure = {
        final class Line: Square { override public func corners() -> Int { 2 } }
        tell(Line())
    }
    closure()
}
later()
