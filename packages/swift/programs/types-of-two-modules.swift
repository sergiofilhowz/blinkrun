// A type that two modules have: the one that has such an `init`, or as many parameters, is meant
import One
import Two
_ = Clock1(label: "a"); _ = Clock1(every: 1); _ = Clock1(label: "b", n: 2)
_ = Store<Int, String>(at: "x")
_ = Store<Int>(size: 1)
func f() { let c = Clock1(label: "q"); _ = c }
f()
