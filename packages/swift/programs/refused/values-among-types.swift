// Values among the parameters of a type: what may be one, and where
struct V<let n: Int> { var x = 0 }
func f<let n: Int>(_ a: V<n>, _ b: V<n>) {}
struct W<let n: String> {} // refused
struct X<let n: UInt> {} // refused
func g<let n: Int>() -> Int { n } // refused
func i<let n: Int>(_ x: n) {} // refused
func j<let n: Int>(_ v: V<n>) -> Int { n = 3; return n } // refused
extension V where n == 3 { func three() {} }
func k<T>(_ t: T.Type) {}
struct Y1<let n: Int> { static var s: Int { Self.n } }
struct Y2<let n: Int> { var i: Int { self.n } } // refused
struct Y3<let n: Int> { let n = 3; func f() -> Int { n } }
struct Y4<let n: Int> { func f() { n += 1 } } // refused
struct AB<let n> {} // refused
extension V where n: Equatable { func eq() {} } // refused
extension V where n == Int { func eqi() {} } // refused
func z1<let n: Int>(_ a: [n of Int]) {}
func z2<T>(_ a: [T of Int]) {} // refused
func z4<let n: Int>() { let t = n.self; _ = t; let u = type(of: n); _ = u } // refused
func t1() { f(V<1>(), V<2>()) } // refused
let a: V<3> = V<4>() // refused
let d = V() // refused
let e: V<Int> = V() // refused
let h: Array<3> = [] // refused
func t2() { V<3>().three() }
func t3() { V<4>().three() } // refused
k(V<2>.self)
let o: [3 of Int] = [1, 2] // refused
let p: [2 of Int] = [1, 2]
let q = V<5>().n // refused
let af = V<-1>() // refused
let ah: V<-1> = V()
let ag = V<0x10>()
let z3: [Int of Int] = [1] // refused

