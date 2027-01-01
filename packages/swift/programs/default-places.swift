// Where a default argument is that says so, and in what: `#line`, `#column` and `#function` of who calls.
func place(_ n: Int = 0, _ line: Int = #line, _ column: Int = #column, _ name: String = #function, f: () -> Void = {}) -> String { "\(line):\(column) \(name)" }
struct S {
    var a = place()
    static var b = place()
    lazy var c = place()
    var d: String { place() }
    var e: String { get { place() } set { print(place(), "set") } }
    static let g = { place() }()
    subscript(_ n: Int, _ line: Int = #line, _ column: Int = #column, _ name: String = #function) -> String { "\(line):\(column) \(name)" }
    init() {}
    init(_ n: Int, _ line: Int = #line, _ column: Int = #column, _ name: String = #function) { print("init", line, column, name) }
    func m(a: Int, _ b: Int) { print(place(), #function, #column) }
    enum E { case x(Int = #line, Int = #column, String = #function) }
    subscript(x x: Int) -> String { place() }
}
final class K { deinit { print(place(), "deinit") }; var w = 1 { didSet { print(place(), "didSet") } } }
extension S { static var h: String { place() } }
var s = S()
print(s.a, "|", S.b, "|", s.c, "|", s.d, "|", s.e, "|", S.g, "|", S.h, "|", s[x: 1])
s.e = ""
s.m(a: 1, 2)
func g() { func inner() { print(place()) }; inner(); let c = { print(place()) }; c() }
g()
do { let k = K(); k.w = 2 }
@propertyWrapper struct W { var wrappedValue: Int; var said: String; init(wrappedValue: Int, _ l: Int = #line, _ c: Int = #column, _ f: String = #function) { self.wrappedValue = wrappedValue; said = "\(l):\(c) \(f)" }; var projectedValue: String { said } }
struct U { @W var a = 1; @W() var b = 2; @W(wrappedValue: 3) var c: Int; static var z: String { place() } }
let u = U(); print(u.$a, "|", u.$b, "|", u.$c, U.z)
func local() { @W var q = 1; print($q) }
local()
