// ways: --language=6
// What a function gives for its `some P`: one type, that is a `P`, whichever `return` it is.
// Checked against Apple's own words (test/type/opaque.swift).

protocol P {}
extension Int: P {}
extension String: P {}
struct No {}
class Base {}
class Sub: Base {}

func a(_ x: Bool, _ y: Int, _ z: String) -> some P { // refused: function declares an opaque return type 'some P', but the return statements in its body do not have matching underlying types
    if x { return y } else { return z }
}
func b(_ x: Bool) -> [(some P, some P)] { // refused: function declares an opaque return type 'some P', but the return statements in its body do not have matching underlying types
    if x { return [(1, 2)] }
    return [(1, "")]
}
func c() -> some P { // refused: function declares an opaque return type, but has no return statements in its body from which to infer an underlying type
    let a = 1
    _ = a
    "x"
}
func d() -> some P { No() } // refused: return type of global function 'd()' requires that 'No' conform to 'P'
func e() -> some P {
    let n = No()
    return n // refused: return type of global function 'e()' requires that 'No' conform to 'P'
}
func f() -> some P { fatalError() } // refused: return type of global function 'f()' requires that 'Never' conform to 'P'
func g() -> some Base { No() } // refused: return type of global function 'g()' requires that 'No' inherit from 'Base'
func h() -> some Base & P { Base() } // refused: return type of global function 'h()' requires that 'Base' conform to 'P'
func i() -> some P { // refused: function declares an opaque return type 'some P', but the return statements in its body do not have matching underlying types
    // Only the first `if` may give another type.
    if #available(iOS 17, *) { return 1 } else if #available(iOS 16, *) { return 2 }
    return ""
}

struct S {
    func j() -> some P { No() } // refused: return type of instance method 'j()' requires that 'No' conform to 'P'
    var k: some P { No() } // refused: return type of property 'k' requires that 'No' conform to 'P'
    subscript(i: Int) -> some P { No() } // refused: return type of subscript 'subscript(_:)' requires that 'No' conform to 'P'
    static func l(x: Int) -> [some P] { [No()] } // refused: return type of static method 'l(x:)' requires that 'No' conform to 'P'
    let m = n() // refused: property definition has inferred type 'some P', involving the 'some' return type of another declaration
    static let o = (n(), 1) // refused: property definition has inferred type '(some P, Int)', involving the 'some' return type of another declaration
    let p: some P // refused: property declares an opaque return type, but has no initializer expression from which to infer an underlying type
}

func n() -> some P { 1 }
let q: Int = n() // refused: cannot convert value of type 'some P' to specified type 'Int'
let r: some P = 4

func s() {
    let t = n()
    let u: some P = 5
    _ = (t, u)
}
