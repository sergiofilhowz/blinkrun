// Where `borrowing`, `consuming`, `isolated` and `sending` have no place
actor Act {}
struct M {
    func a(x: borrowing Int = 1) {}
    func b(x: consuming Int = 1) {}
    func c(_ x: (borrowing Int) -> Void) {}
    func d() -> borrowing Int { 1 } // refused: 'borrowing' may only be used on parameters
    func e(_ x: [borrowing Int]) {} // refused: 'borrowing' may only be used on parameters
    func f(_ x: consuming Int...) {} // refused: 'consuming' must not be used on variadic parameters
    func g(_ x: (borrowing Int)) {}
    func h(_ x: __owned Int...) {} // refused: '__owned' must not be used on variadic parameters
    func i(_ x: isolated Act...) {} // refused: 'isolated' may only be used on parameters
    func j(_ x: sending Act...) {} // refused: 'sending' may only be used on parameters and results
    func k(_ x: [isolated Act]) {} // refused: 'isolated' may only be used on parameters
    func l(_ x: [sending Act]) {} // refused: 'sending' may only be used on parameters and results
    func m() -> sending Act { Act() }
    func n() -> isolated Act { Act() } // refused: 'isolated' may only be used on parameters
    func o() { let x: consuming Int = 1; _ = x } // refused: 'consuming' may only be used on parameters
    func p() { let x: sending Act = Act(); _ = x } // refused: 'sending' may only be used on parameters and results
    func q() { let x: isolated Act = Act(); _ = x } // refused: 'isolated' may only be used on parameters
    func r(_ x: isolated Act = Act()) {}
    func s(_ x: inout borrowing Int) {} // refused: parameter may have at most one of the 'inout', 'borrowing', or 'consuming' specifiers
    func t(_ x: (sending Act) -> Void) {}
    var v: consuming Int { 1 } // refused: 'consuming' may only be used on parameters
    subscript(a x: consuming Int) -> Int { 1 } // refused: 'consuming' may only be used on function or initializer parameters
    subscript(b x: __owned Int) -> Int { 1 } // refused: '__owned' may only be used on function or initializer parameters
    subscript(c x: isolated Act) -> Int { 1 }
    subscript(d x: sending Act) -> Int { 1 }
}
enum Ma { case a(borrowing Int) } // refused: 'borrowing' may only be used on function or initializer parameters
enum Mb { case a(isolated Act) } // refused: 'isolated' may only be used on parameters
enum Mc { case a(sending Act) } // refused: 'sending' may only be used on parameters and results
enum Md { case a(__owned Int) } // refused: '__owned' may only be used on function or initializer parameters
typealias Me = consuming Int // refused: 'consuming' may only be used on parameters
typealias Mf = sending Act // refused: 'sending' may only be used on parameters and results
