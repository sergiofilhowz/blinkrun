// What is made with `&&` and `||` is never worked out for the end of a body, other things are
func a1() -> Int { let b = true && true; if b { return 1 } } // refused
func a2() -> Int { let b = !false; if b { return 1 } }
func a3() -> Int { let b = false || true; if b { return 1 } } // refused
func a4() -> Int { let b = true && !false; if b { return 1 } } // refused
func a5() -> Int { if true && true { return 1 } } // refused
func a6() -> Int { if !false && true { return 1 } } // refused
func a7(_ c: Bool) -> Int { if c || true { return 1 } } // refused
func a8(_ c: Bool) -> Int { let b = c || true; if b { return 1 } } // refused
func a9() -> Int { let a = true, b = a && true; if b { return 1 } } // refused
func b1() -> Int { let a = 1 < 2 && 2 < 3; if a { return 1 } } // refused
func b2() -> Int { if 1 < 2 && 2 < 3 { return 1 } } // refused
func b3() -> Int { if 1 < 2, 2 < 3 { return 1 } }
func b4() -> Int { let a = 1 < 2; if a { return 1 } }
func b5() -> Int { let a = (true && true, 1); if a.0 { return 1 } } // refused
func b6() -> Int { guard true && true else { }; return 1 } // refused
func b7() -> Int { while true && true { } } // refused
func b8() -> Int { let x = true ? true : false; if x { return 1 } }
func b9() -> Int { let x: Bool = { true }(); if x { return 1 } } // refused
func c1() -> Int { switch true && true { case true: return 1; case false: break } } // refused
func c2() -> Int { let a = true && true; switch a { case true: return 1; case false: break } } // refused
func c3() -> Int { if !(true && false) { return 1 } } // refused
func c4() -> Int { let a = !(true && false); if a { return 1 } } // refused
func c5() -> Int { let a: Bool? = true; if a == true { return 1 } } // refused
func c6() -> Int { if (true && true) == true { return 1 } } // refused
