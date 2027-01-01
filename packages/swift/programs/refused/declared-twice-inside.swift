// What is declared twice in a block, a pattern or a list of parameters, and what of a type has the name
// of something else of it. A `guard` says nothing of what is before it, and a function of a block has
// nothing to do with its variables and types.
func first(_ n: Int) -> Int {
    let a = 1
    let a = 2 // refused
    var b = n
    if n > 0 { let b = 3; print(b) }
    func g() {}
    func g() {} // refused
    func g(_ x: Int) {}
    guard let c = Optional(4) else { return 0 }
    let c = 5 // refused
    for a in 0..<1 { print(a) }
    b += 1
    let (d, e) = (1, 2)
    let e = 3 // refused
    struct S {}
    struct S {} // refused
    let n = 9
    return a + b + c + d + e + n
}
func second(_ n: Int, _ o: Int?) {
    let a = 1
    func a() {}
    func b(_ x: Int) {}
    let b = 2
    func c(_ x: Int) {}
    func c(x: Int) {}
    func c(_ x: String) {}
    func c(_ y: Int) {} // refused
    enum E {}
    let E = 1 // refused
    typealias F = Int
    struct F {} // refused
    guard let n = o else { return }
    guard let o else { return }
    guard let o = o as Int? else { return }
    guard case let (p, q) = (1, 2), let p = o as Int? else { return }
    let q = 5 // refused
    let _ = 1, _ = 2
    lazy var r = 1
    var r: Int { 2 } // refused
    _ = { (x: Int) in let x = 2; let x = 3; _ = x } // refused
    if let s = o as Int? { let s = s; let s = 4; _ = s } // refused
    for t in 0..<1 { let t = t; _ = t }
    while let u = o as Int? { let u = u; _ = u }
    do { let a = 3; _ = a } catch { let error = 1; _ = error }
    switch n { case let v: let v = v; let v = 7; _ = v } // refused
    func g(_ x: Int) -> Int { let x = 1; var x = 2; return x } // refused
    func h(_ x: inout Int) {}
    func h(_ x: Int) {}
    func i() {}
    func i() async {}
    func j() -> Int { 1 }
    func j() -> String { "" }
    let k = 1, k = 2 // refused
    #if DEBUG
    let l = 1
    #else
    let l = 2
    #endif
    let l = 3 // refused
}
struct SecondS { init() { let a = 1; let a = 2 }; var v: Int { let b = 1; let b = 2; return b }; subscript(i: Int) -> Int { get { let c = 1; let c = 2; return c } } } // refused
func third(_ n: Int?, _ o: Int?) {
    guard let a = n else { return }
    guard let a = o else { return }
    guard let b = n, let b = o else { return }
    let c = 1
    guard let c = o else { return }
    guard var d = n else { return }
    var d = 2 // refused
    if let e = n, let e = o { _ = e }
    let (g, g) = (1, 2) // refused
    switch (1, 2) { case (let h, let h): _ = h } // refused
    for (i, i) in [(1, 2)] { _ = i } // refused
    func k(_ x: Int, _ x: Int) {} // refused
    _ = { (x: Int, x: Int) in } // refused
    _ = { x, x in x } as (Int, Int) -> Int // refused
    _ = (a, b, c, d, g)
    #if true
    let m = 1
    #endif
    let m = 2 // refused
    let `o` = 1
    let l: Int, l: Int // refused
    func q() {}; let q = 1; let q = 2 // refused
    func s(_ x: Int...) {}
    func s(_ x: [Int]) {}
    func t(_ x: Int = 1) {}
    func t(_ x: Int) {} // refused
    func u(_ x: @autoclosure () -> Int) {}
    func u(_ x: () -> Int) {}
    class V {}; func V() {}
    protocol W {}; typealias W = Int // refused
}
func fourth() {
    let E = 1
    enum E {} // refused
    let G = 1
    typealias G = Int // refused
    func H() {}
    enum H {}
    struct J {}
    func J(_ x: Int) {}
    func m<T>(_ x: T) {}
    func m<T>(_ x: T) {} // refused
}
struct FourthA {
    var x = 1
    func x() {} // refused
    func y() {}
    var y = 1 // refused
    func z(_ a: Int) {}
    var z = 1
    func w() {}
    var v: Int { 1 }
    func u() async {}
    var u: Int { 1 }
    struct t {}
    var t = 1
    func s() {}
    struct s {}
    func r<T>() -> T? { nil }
    var r = 1 // refused
}
enum FourthB {
    case a, b(Int), c(x: Int), d
    static var a = 1 // refused
    static func b(_ x: Int) -> Self { .a } // refused
    static func c(x: Int) -> Self { .a } // refused
    static func d() {}
    case e
    case e // refused
    case g(Int)
    case g(String) // refused
    case h(x: Int), h(y: Int)
    static var b: Int { 1 }
    var d: Int { 1 }
    static func c(y: Int) {}
}
extension FourthC { func a() {}; var b: Int { 1 } } // refused
extension FourthC { func b() {} } // refused
enum FifthB {
    case a(Int), b(Int), c(Int), d(Int), e(Int, Int), f
    static func a(_ x: String) -> Self { .f }
    static func b(_ x: Int) -> Int { 1 }
    static func c(x: Int) -> Self { .f }
    func d(_ x: Int) -> Self { .f }
    case e(Int)
    case f(Int) // refused
    case g(Int)
    case g // refused
    static let h = 1
    case h // refused
    static func i(_ x: Int) -> Self { .f }
    case i(Int) // refused
    static func j<T>(_ x: T) -> Self { .f }
    case j(Int)
    case k(Int)
    static func k(_ x: Int) async -> Self { .f }
}
struct FifthA {
    struct s {}
    static var s: Int { 1 } // refused
    struct t {}
    static func t() {} // refused
    struct u {}
    static func u(_ x: Int) {} // refused
    typealias v = Int
    static var v: Int { 1 } // refused
    var w: Int { get async { 1 } }
    func w() async {}
    func w() {} // refused
    static subscript(i: Int) -> Int { 1 }
    subscript(i: Int) -> Int { 1 }
    subscript(x i: Int) -> Int { 1 }
    subscript(i: Int) -> String { "" }
    var x: Int { 1 }
    func x(_ a: Int = 1) {}
    var y: () -> Void { {} }
    func y() throws {} // refused
    lazy var z = 1
    func z() -> String { "" } // refused
}
func a() {}
protocol FifthP { var q: Int { get }; func q() } // refused
extension FifthP { var r: Int { 1 }; func r() {} } // refused
extension FifthP where Self: AnyObject { func r() {}; var r: Int { 1 } } // refused
func dup(_ x: Int, _ x: Int) {} // refused
struct FifthI { init(x: Int, x y: Int, y: Int) {}; subscript(a: Int, a: Int) -> Int { 1 }; func two(x a: Int, x b: Int) {} } // refused
enum SixthX { case s; struct s {}; enum t {}; case t; case u(Int); struct u {}; static func v() {}; typealias v = Int } // refused
struct SixthY { static let a = 1; struct b {} }
extension SixthY { struct a {}; static func b() {}; enum c {}; func c() {} } // refused
func sixth(_ n: Int) {
    for i in 0..<n { let i = i; let j = i; let j = 2; _ = j } // refused
    [1].forEach { let k = $0; let k = 2; _ = k } // refused
    let g = { let l = 1; let l = 2; return l } // refused
    var h: Int { let m = 1; let m = 2; return m } // refused
    if case (let o, let o) = (1, 2) { _ = o } // refused
    do { try g2() } catch let (p, p) { _ = p } // refused
    func inner() { let q = 1; let q = 2; _ = q } // refused
    _ = (g, h)
}
func g2() throws {}
let closure = { let r = 1; let r = 2; _ = r } // refused
if true { let s = 1; let s = 2; _ = s } // refused
