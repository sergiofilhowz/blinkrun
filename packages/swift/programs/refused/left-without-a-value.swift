// What lacks where an expression is expected is told in the words of that place.
enum E { case 2 } // refused: enum 'case' name can only start with a letter or underscore, not a number
func 3() {} // refused: function name can only start with a letter or underscore, not a number
func f(_ x: Int = ) {} // refused: expected initial value after '='
enum F: Int { case a = ) } // refused: expected expression after '=' in 'case'
func g() { return ) } // refused: expected expression in 'return' statement
func h() { throw ) } // refused: expected expression in 'throw' statement
func i(_ x: Int?) { if let y = ) {} } // refused: expected expression after '=' in conditional binding
func j() { let z = 1 + ) } // refused: expected expression after operator
func k() { let w = true ? ) : 2 } // refused: expected expression after '?' in ternary expression
func l() { let w = true ? 1 : ) } // refused: expected expression after '? ... :' in ternary expression
func m() { for x in ) {} } // refused: expected Sequence expression for for-each loop
func n() { repeat {} while ) } // refused: expected expression in 'repeat-while' condition
func o() async { await ) } // refused: expected expression after 'await'
var v = 1
func p() { v = ) } // refused: expected expression in assignment
func q() {
    let q = // refused: expected initial value after '='
}
func r() { { [x = ] in }() } // refused: expected initializer for closure capture specifier
