// `inout` outside of a function's own parameters
struct A {
    subscript(a: inout Int) -> Int { a } // refused: 'inout' may only be used on function or initializer parameters
    subscript(a: Int, b b: inout Int) -> Int { get { a } set {} } // refused
    func b(_ x: inout Int) {}
    init(c: inout Int) {}
    var d: inout Int { fatalError() } // refused: 'inout' may only be used on parameters
    func e() -> inout Int { fatalError() } // refused: 'inout' may only be used on parameters
    func f(_ x: (inout Int) -> Void) {}
    func g(_ x: [inout Int]) {} // refused: 'inout' may only be used on parameters
    func h(_ x: inout Int...) {} // refused: 'inout' must not be used on variadic parameters
    func i(_ x: inout Int = 1) {} // refused: cannot provide default value to inout parameter 'x'
}
enum B { case a(inout Int) } // refused: 'inout' may only be used on function or initializer parameters
typealias C = inout Int // refused: 'inout' may only be used on parameters
typealias D = (inout Int) -> Void
let e: inout Int = 1 // refused: 'inout' may only be used on parameters
let f: (inout Int, Int) -> Void = { $0 = $1 }
let g = { (x: inout Int) in x = 1 }
