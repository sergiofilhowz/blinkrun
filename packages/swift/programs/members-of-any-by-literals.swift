// Implicit members in products, whose type only what is around them says
struct Arrow: CustomStringConvertible {
    var x = 0.0
    static let unit = Arrow(x: 1)
    static func * (a: Arrow, b: Double) -> Arrow { Arrow(x: a.x * b) }
    static func * (a: Double, b: Arrow) -> Arrow { b * a }
    static func + (a: Arrow, b: Arrow) -> Arrow { Arrow(x: a.x + b.x) }
    static prefix func - (a: Arrow) -> Arrow { a * -1 }
    var description: String { "\(x)" }
}
func shown(_ v: Arrow) { print(v) }
func pairShown<T>(_ a: T, _ b: T) { print(a, b) }
func arrows() {
    let r = 0.5, v = Arrow(x: 2), z: Arrow = .unit * r * 2
    shown(.unit * r); shown(.unit * r * 2); shown(-.unit); shown(-.unit * r * 2); shown(r * .unit * 2); shown(2 * .unit); shown(.unit * 2 * 3); shown(z)
    pairShown(v, .unit * r); pairShown(v, .unit * r * 2); pairShown(v, -.unit * r * 2); pairShown(v, -.unit * r + .unit * r); pairShown(v, v + -.unit * r * r)
}
arrows()
