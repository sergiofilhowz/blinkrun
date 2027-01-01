// Where `repeat` and `each` have to stand and may not, and how many types a pack may be
func g1<each T>(_ t: repeat each T) { let x = t; _ = x } // refused
func g2<each T>(_ t: repeat each T) { print(t) } // refused
func g3<each T>(_ t: repeat each T) { print(each t) } // refused
func g4<each T>(_ t: repeat each T) { repeat print(1) } // refused
func g5<each T>(_ t: repeat each T) { let c: (Int, String) = (1, "a"); repeat print(each c) } // refused
func g6<each T>(_ t: each T) {} // refused
func g7<each T>(_ t: repeat each T) -> each T { fatalError() } // refused
func g8<each T, each U>(_ t: repeat each T, _ u: repeat each U) { repeat print(each t, each u) } // refused
func g9<each T, each U>(_ t: repeat each T, u: repeat each U) { repeat print(each t, each u) } // refused
func h1<each T>(_ t: repeat each T) { for x in each t {} } // refused
func h2<each T>(_ t: repeat each T) { for x in repeat t {} } // refused
func h3<each T>(_ t: [each T]) {} // refused
func h4<T>(_ t: repeat T) {} // refused
func h5<T>(_ t: repeat each T) {} // refused
func h6<each T>(_ t: repeat each T) { _ = T.self } // refused
func h7<each T>(_ t: repeat each T) { _ = (repeat (each T).self) }
func h8<each T>(_ t: repeat each T) { let y: each T = 1 } // refused
func h9<each T>(_ t: repeat each T) { _ = [repeat each t] } // refused
func i1<each T>(_ t: repeat each T, _ n: Int) {} // refused
func i2<each T>(_ t: repeat each T, n: Int) {}
struct Two<each A, each B> {} // refused
struct Last<A, each B, C> {}
struct One<each A> { var a: repeat each A } // refused
struct Bad<each A> { var a: each A } // refused
enum En<each A> { case a(repeat each A) } // refused
class Cl<each A> { var a: (repeat each A); init(_ a: repeat each A) { self.a = (repeat each a) } }
func i3<each T: Equatable>(_ t: repeat each T) {}
func calls() {
  i1(1, 2, 3) // refused
  i2(1, 2, n: 3)
  i3(1, [1], { 1 }) // refused
  let c: (Int, String) = (1, "a")
  g1(repeat each c) // refused
  _ = (repeat each c) // refused
  g9(1, 2, u: 3)
  let _: Last<Int, String> = Last()
  let _: Last<Int> = Last() // refused
  let _: One<Int, String>.Type = One<Int, Int>.self // refused
}

// One of a pack can't be changed where it is gone through, and all of a pack can't be one type.
func inc<T: Numeric>(_ x: inout T) { x += 1 }
struct Sums<each S: Numeric> { var s: (repeat each S); mutating func up() { repeat inc(&(each s)) } } // refused
struct Steps<each S: IteratorProtocol> {
    var its: (repeat each S)
    mutating func up() { repeat print((each its).next() as Any) } // refused
}
func all<each S: Sequence>(_ s: repeat each S) -> Int where repeat (each S).Element == Int { 0 } // refused
