// What can't be said of several variables at once
struct A { var a: Int { 1 }, b: Int { 2 } } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
struct B { var a = 1 { didSet {} }, b = 2 } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
struct C { var a = 1, b = 2 { didSet {} } } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
struct D { var a: Int { get { 1 } set {} }, b = 2 } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
struct E { var a: Int, b: Int { 2 } } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
func f() { var a: Int { 1 }, b: Int { 2 }; print(a, b) } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
func g() { var a = 1 { didSet {} }, b = 2; a = b; b = a } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
struct H { static var a: Int { 1 }, b: Int { 2 } } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
class I { class var a: Int { 1 }, b: Int { 2 } } // refused: 'var' declarations with multiple variables cannot have explicit getters/setters
struct J { var (a, b): (Int, Int) { (1, 2) } } // refused: getter/setter can only be defined for a single variable
struct K { lazy var a = 1, b = 2 } // refused: 'lazy' cannot destructure an initializer
struct L { var _: Int { 1 } } // refused: getter/setter can only be defined for a single variable
struct M { var (a, b) = (1, 2) { didSet {} } } // refused: getter/setter can only be defined for a single variable
struct N { lazy var (a, b) = (1, 2) } // refused: 'lazy' cannot destructure an initializer
class O { weak var a: O?, b: O? }
struct P { let a: Int { 1 } } // refused
