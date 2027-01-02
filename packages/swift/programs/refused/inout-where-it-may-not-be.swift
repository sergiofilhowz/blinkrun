// `inout` outside of a function's own parameters
struct A {
    subscript(a: inout Int) -> Int { a } // refused
    subscript(a: Int, b b: inout Int) -> Int { get { a } set {} } // refused
    func b(_ x: inout Int) {}
    init(c: inout Int) {}
    var d: inout Int { fatalError() } // refused
    func e() -> inout Int { fatalError() } // refused
    func f(_ x: (inout Int) -> Void) {}
    func g(_ x: [inout Int]) {} // refused
    func h(_ x: inout Int...) {} // refused
    func i(_ x: inout Int = 1) {} // refused
}
enum B { case a(inout Int) } // refused
typealias C = inout Int // refused
typealias D = (inout Int) -> Void
let e: inout Int = 1 // refused
let f: (inout Int, Int) -> Void = { $0 = $1 }
let g = { (x: inout Int) in x = 1 }
