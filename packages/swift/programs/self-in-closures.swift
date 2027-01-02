// `Self` in a closure is the class of the object that made it, and holds on to the class alone.

class Shape {
    class var name: String { "shape" }
    class func has(_ k: String) -> Bool { false }
    required init() {}
    deinit { print("gone", Self.name) }
    private func asks(_ k: String?) -> Bool { k.map { Self.has($0) } ?? false }
    func tell() { print(asks("x"), [1, 2].map { "\(Self.name)\($0)" }) }
    func later() -> () -> String { { Self.name } }
    func deep() -> () -> () -> String { { { Self.name + "!" } } }
    func more() -> Shape { [0].map { _ in Self() }[0] }
    func through() -> String {
        func inner() -> String { Self.name }
        func outer() -> String { [0].map { _ in inner() }[0] }
        return outer()
    }
    func both() -> () -> String { { Self.name + " " + self.word } }
    var word: String { "word" }
    class func all() -> [String] { (0..<2).map { "\($0)\(Self.name)" } }
    lazy var late: String = { Self.name + " late" }()
}
final class Square: Shape {
    override class var name: String { "square" }
    override class func has(_ k: String) -> Bool { k == "x" }
    override var word: String { "side" }
}
class Box<T>: Shape {
    override class var name: String { "box of \(T.self)" }
    func types() -> [String] { [0].map { _ in "\(Self.self)" } }
}
protocol Named { static var title: String { get } }
extension Named { func titles() -> [String] { [1].map { _ in Self.title } } }
struct Plain: Named { static var title: String { "plain" } }
class Base: Named { class var title: String { "base" } }
class Below: Base { override class var title: String { "below" } }

func run() {
    let s: Shape = Square()
    s.tell()
    print(s.deep()()(), type(of: s.more()), s.through(), s.both()(), s.late)
    print(type(of: s).all(), Shape.all(), Box<Int>().types(), Box<[String]>().through())
    print(Plain().titles(), Below().titles(), (Below() as Base).titles())
}
run()
var name: (() -> String)?
do { let s = Square(); name = s.later() }
print("after")
print(name!())
