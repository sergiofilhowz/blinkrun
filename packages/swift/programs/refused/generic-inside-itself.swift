// A generic type inside of itself is the one that it is in, and closures give one type
struct B<T> { var x: T; init(_ x: T) { self.x = x }
    func u1<U>(_ f: (T) -> U) -> B<U> { B(f(x)) } // refused
    func u2() -> Any { B(1) } // refused
    func u3() -> Any { B<Int>(1) }
    struct I<V> { init(_ v: V) {}
        func u4() -> Any { I(1) } // refused
        func u5(_ v: V) -> Any { I(v) }
        func u6() -> Any { B.I(1) }
    }
}
struct W<T> { struct I<U> { init() {}
    func f() -> I<Int> { I() } // refused
    func g() -> W<U>.I<T> { I() } } } // refused
protocol P: AnyObject { var k: Int { get } }
final class A: P { let k = 1 }
final class C: P { let k = 2 }
func r1(_ a: [Int]) -> [P] { let r = a.map { n in if n == 1 { return A() }; return C() }; return r } // refused
func r2(_ a: [Int]) -> Int { let r = a.map { n in if n == 1 { return 1 }; return "a" }; return r.count } // refused
func r3(_ a: [Int]) -> Int { a.map { n in if n == 1 { return A() }; return C() }.count } // refused
func r4(_ a: [Int]) -> [Double] { let r = a.map { n in if n == 1 { return 1 }; return 2.5 }; return r } // refused
func r5(_ a: [Int]) -> [Int] { a.map { n in if n == 1 { return A() }; return C() }.map { $0.k } } // refused
func r6(_ a: [Int]) -> [P] { a.map { n in if n == 1 { return A() }; return C() }.sorted { $0.k < $1.k }.reversed() }
func r7(_ a: [Int]) -> [Any] { a.map { n in if n == 1 { return "a" }; return 2 } }
func named<S: Sequence>(_ s: S) where S.Element == (key: Int, value: String) {}
func t4() { let p: [(Int, String)] = [(1, "a")]; named(p) }
func t6() { let p: [(a: Int, b: String)] = [(1, "a")]; named(p) } // refused
func t7() { let p: [(a: Int, b: String)] = [(1, "a")]; _ = Dictionary(uniqueKeysWithValues: p) }
func w3() { let q = [(x: 1, y: 2), (3, 4)]; print(q[1].y) } // refused
func w4() { let q = [(3, 4), (x: 1, y: 2)]; print(q[1].y) } // refused
class O { private(set) var p = 3; var m = 2 }
func w<R, V>(_ k: WritableKeyPath<R, V>) {}
func y1() { w(\O.p) } // refused
func y2() { w(\O.m) }
