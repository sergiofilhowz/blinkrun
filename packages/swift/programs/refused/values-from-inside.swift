// A `let` gets its value where it is, not in what is inside of that
func c3() { let x: Int; defer { x = 1 }; print(1) } // refused
func c5() { let x: Int; do { defer { x = 1 }; print(1) }; print(x) } // refused
func k1() { let x: Int; try? { x = try t() }(); print(x) } // refused
func t() throws -> Int { 1 }
func k4() { let x: Int; _ = { x = 1 } } // refused
func k5() { let x: Int; x = 1; _ = { let y: Int; y = x; print(y) } }
func k6() { let x: Int; func g() { x = 1 }; x = 2 } // refused
func k7() { let x: (Int, Int); _ = { x.0 = 1 } } // refused
class C { let x: Int; var y: Int; init(c: Int) { [1].forEach { x = $0 }; y = 1 } } // refused
struct S { let x: Int; init(c: Int) { [1].forEach { x = $0 } } } // refused
