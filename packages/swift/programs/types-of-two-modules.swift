// A type that two modules have: the one that has such an `init`, as many parameters, or the member that is asked for, is meant
import One
import Two
_ = Clock1(label: "a"); _ = Clock1(every: 1); _ = Clock1(label: "b", n: 2)
_ = Store<Int, String>(at: "x")
_ = Store<Int>(size: 1)
func f() { let c = Clock1(label: "q"); _ = c }
f()
print(Tint.clear.n, Tint.clear.wide(3))
print(Tint.dark.red, Tint(red: 2).red)
// One of them by another name: what is given says which
print(Shade(3).n, Shade("blue").name, [1, 2].map { Shade($0) }.count)
