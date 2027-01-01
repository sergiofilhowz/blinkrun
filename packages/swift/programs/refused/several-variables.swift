// What can't be said of several variables at once
struct A { var a: Int { 1 }, b: Int { 2 } } // refused
struct B { var a = 1 { didSet {} }, b = 2 } // refused
struct C { var a = 1, b = 2 { didSet {} } } // refused
struct D { var a: Int { get { 1 } set {} }, b = 2 } // refused
struct E { var a: Int, b: Int { 2 } } // refused
func f() { var a: Int { 1 }, b: Int { 2 }; print(a, b) } // refused
func g() { var a = 1 { didSet {} }, b = 2; a = b; b = a } // refused
struct H { static var a: Int { 1 }, b: Int { 2 } } // refused
class I { class var a: Int { 1 }, b: Int { 2 } } // refused
struct J { var (a, b): (Int, Int) { (1, 2) } } // refused
struct K { lazy var a = 1, b = 2 } // refused
struct L { var _: Int { 1 } } // refused
struct M { var (a, b) = (1, 2) { didSet {} } } // refused
struct N { lazy var (a, b) = (1, 2) } // refused
class O { weak var a: O?, b: O? }
struct P { let a: Int { 1 } } // refused
