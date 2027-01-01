func f(_ n: Int) -> Int { print("f", n); return n }
let _ = f(1)
let _: Int = f(2)
let _: Int? = f(3)
let (_, b) = (f(4), f(5))
func g() { let _: Int? = f(7); let _: Int = f(8) }
g()
