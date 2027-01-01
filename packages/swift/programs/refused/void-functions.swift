// A function that takes nothing goes where one of `Void` is asked for, if it is an argument
func g() -> Int { 1 }
let a: (()) -> Int = g // refused
var c: (Void) -> Int = g // refused
c = g // refused
let d = g as (Void) -> Int // refused
func e() -> (Void) -> Int { g } // refused
struct S { var f: (Void) -> Int }
_ = S(f: g)
let l: [(Void) -> Int] = [g] // refused
func z(_ x: (Void) -> Int) { t(x) }; let y: () -> Int = g // refused
func t(_ f: () -> Int) {}
func u(_ f: (Void) -> Int) {}
u({ 1 }); u { 1 }; u(y)
