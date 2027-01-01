// Ranges between cases that only the function which takes the range says the type of
enum Size: Int, Comparable { case small, medium, large, huge; static func < (a: Size, b: Size) -> Bool { a.rawValue < b.rawValue } }
let all: [Size] = [.small, .medium, .large, .huge]
struct Text {
    func size(_ s: Size) -> [Size] { [s] }
    func size<R: RangeExpression>(_ r: R) -> [Size] where R.Bound == Size { all.filter(r.contains) }
}
func only<R>(_ r: R) -> [Size] where R: RangeExpression, R.Bound == Size { all.filter(r.contains) }
func show() {
    print(only(.medium ... .large), only(.medium ..< .large), only(...(.medium)), only(..<(.medium)), only((.large)...))
    let t = Text()
    print(t.size(.huge), t.size(.medium ... .huge), t.size(...(.large)), t.size((.large)...), t.size(Size.small ... .medium))
}
show()
