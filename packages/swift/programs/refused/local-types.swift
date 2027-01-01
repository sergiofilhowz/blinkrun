// The same for types that are declared in a function
protocol P { var a: Int { get }; func b() }
func f() {
    struct S: P { var a: Int { 1 } } // refused
    class A { func f() {}; func g() {} }
    class B: A { func f() {} // refused
        override func h() {} } // refused
    class C: A { override func f() { print("f") }; override func g() {} }
    C().f()
}
f()
func g() {
    struct S: P, Equatable { var a: Int { 1 }; func b() {} }
    enum E: Comparable { case a, b }
    print(S() == S(), E.a < .b)
}
g()
