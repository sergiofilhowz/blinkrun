// `inout`, `borrowing` and `consuming` within other types, closures and cases
struct InA {
    func a(_ x: Box<inout Int>) {} // refused: 'inout' may only be used on parameters
    func b(_ x: [(inout Int) -> Void]) {}
    func c(_ x: ((inout Int) -> Void)?) {}
    func d(_ x: (inout Int)) {}
    func e(_ x: (Int, inout Int)) {} // refused: 'inout' may only be used on parameters
    func f(_ x: inout Int?) {}
    func g(_ x: (inout Int)?) {} // refused: 'inout' may only be used on parameters
    func h() { let x: inout Int = 1; _ = x } // refused: 'inout' may only be used on parameters
    func i() { let x = 1 as inout Int; _ = x } // refused: 'inout' may only be used on parameters
    func j(_ x: (inout Int...) -> Void) {} // refused: 'inout' must not be used on variadic parameters
    func k(_ x: () -> inout Int) {} // refused: 'inout' may only be used on parameters
    var l: (inout Int) -> Void { { _ in } }
    func m<T>(_ x: T) where T == inout Int {} // refused: 'inout' may only be used on parameters
    func n(_ x: inout Int, _ y: inout Int...) {} // refused: 'inout' must not be used on variadic parameters
    func o(x: borrowing Int..., y: consuming Int = 1) {} // refused: 'borrowing' must not be used on variadic parameters
    subscript(p: borrowing Int) -> Int { 1 } // refused: 'borrowing' may only be used on function or initializer parameters
}
enum InB { case a(x: inout Int), b((inout Int) -> Void), c(Int, inout Int) } // refused: 'inout' may only be used on function or initializer parameters
