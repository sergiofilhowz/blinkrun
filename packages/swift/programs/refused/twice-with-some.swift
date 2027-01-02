// ways: --language=5 --warnings --oldest=16.4
// Two that differ only in which `some` they give are the same, whatever is asked of it.
protocol P {}
protocol Q {}
struct A: P, Q {}
extension P {
  func one(_ a: Bool?) -> some P { A() }
  func one(_ a: Bool?) -> some P { A() } // refused: invalid redeclaration of 'one'
  func two() -> some P { A() }
  func two() -> some Q { A() } // refused: invalid redeclaration of 'two()'
  func three() -> some P { A() }
  func three() -> A { A() }
  func four(_ a: Int) -> some P { A() }
  func four(_ a: Bool) -> some P { A() }
  subscript(_ a: Int) -> some P { A() }
  subscript(_ a: Int) -> some Q { A() } // refused: invalid redeclaration of 'subscript(_:)'
  subscript(_ a: Bool) -> some P { A() }
  subscript(_ a: Bool) -> any P { A() }
  var five: some P { A() }
  var five: A { A() } // refused: invalid redeclaration of 'five'
}
func six() -> some P { A() }
func six() -> some P { A() } // refused: invalid redeclaration of 'six()'
