// Conditions that don't hold, and types that can't be what is asked of them
protocol P { func p() }
struct Box<T> { var t: T }
extension Box: P where T: P { func p() { print("box") } }
struct Yes: P { func p() { print("yes") } }
struct No {}
struct Needs<T: P> { var t: T }
struct Obj<T: AnyObject> { weak var t: T? }
struct Eq<T> where T: Equatable { var t: T }
class C {}
protocol Q: AnyObject {}
final class D: C, Q {}
enum E<T: Hashable> { case a(T) }
typealias Al<T: P> = Needs<T>
func takes(_ p: any P) { p.p() }
func gives() -> any P { Box(t: No()) } // refused
func givesSome() -> some P { Box(t: No()) } // refused
takes(Box(t: Yes()))
takes(Box(t: No())) // refused
let a: any P = Box<No>(t: No()) // refused
let b: [any P] = [Yes(), Box(t: No())] // refused
let c = Box(t: No()) as any P // refused
let d = Box(t: No()) as? any P
let e: Needs<No>? = nil // refused
let f = Needs<No>(t: No()) // refused
let g: Needs<Box<Yes>>? = nil
let h: Needs<Box<No>>? = nil // refused
let i: Obj<No>? = nil // refused
let j: Obj<any P>? = nil // refused
let l: Obj<C>? = nil
let m: Eq<No>? = nil // refused
let n: Eq<[Int]>? = nil
let o: Eq<[No]>? = nil // refused
let p: [Needs<No>] = [] // refused
func q(_ x: Needs<No>) {} // refused
func r() -> Set<No> { [] } // refused
struct S { var x: Dictionary<No, Int>; let y: Needs<Int> } // refused
let s: E<No>? = nil // refused
let t: Al<No>? = nil // refused
typealias Bad = Needs<No> // refused
class F: Gen<No> {} // refused
class Gen<T: P> {}
let u: (No) -> Needs<No> = { _ in fatalError() } // refused
let v = Needs<any P>(t: Yes()) // refused
let w = [No: Int]() // refused
let x = Set<Box<No>>() // refused
let y: Eq<any Equatable>? = nil // refused
func z<T>(_ t: T) { let _: Needs<T>? = nil } // refused
func z1<T: P>(_ t: T) { let _: Needs<T>? = nil }
let da = [No(): 1] // refused
let db = [No: Int]() // refused
func df(_ x: [String: No]) {}
df([:])
let dc = [[No](): 1] // refused
let dd = [1: No()], de = ["a": 1, "b": 2]
func dg<K>(_ k: K) { _ = [k: 1] } // refused
let dh = Dictionary(uniqueKeysWithValues: [(No(), 1)]) // refused
let di = Set([No()]) // refused
