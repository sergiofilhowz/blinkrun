// What counts as a use of a parameter in `<…>`, and what doesn't
protocol P {}
extension Int: P {}
struct Box<T>: P { var t: T }
typealias Id<T> = Int
func a1<T>() {} // refused
func a2<T>() -> T? { nil }
func a3<C: Collection>(_ e: C.Element) {} // refused
func a4<C: Collection, E>(_ c: C) where E == C.Element {}
func a5<T>() -> some P { 1 }
func a6<T: P>() -> Box<T>? { nil }
func a7<T>(_ x: Id<T>) {} // refused
func a8<T, U>(_ t: T) where U == [T] {}
func a9<T>() throws(T) {} // refused
func b1<T>(_ f: () throws(T) -> Void) {}
func b2<each T>() {} // refused
func b3<each T>() -> (repeat each T) { fatalError() }
func b4<T>(_ x: any Collection<T>) {}
func b5<T>(_ x: some Collection<T>) {}
func b6<T>(x: Int = 1) where T: P {} // refused
struct S {
  init<T>() {} // refused
  init<T>(of: T.Type) {}
  subscript<T>(i: Int) -> Int { i } // refused
  subscript<T>(i: Int) -> T? { nil }
  func c<T>() {} // refused
  static func d<T>() {} // refused
}
protocol Q { func e<T>(); associatedtype A; func f<T>() -> T where T == A } // refused
