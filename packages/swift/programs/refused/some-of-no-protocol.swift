// ways: --language=6
// `some`, `any` and the `:` of a type parameter take protocols; `some` and the `:` a class too.
// Checked against Apple's own words (test/type/opaque.swift, explicit_existential.swift).

protocol P { associatedtype Body: P; var body: Body { get } }
struct Plain: P { var body: some P { self } }
class Base {}
enum Kind { case a }
typealias Other = Plain
typealias Both = Base & Sendable

// A type of the app's own takes the name of a protocol it meant.
protocol Scene { associatedtype Body: Scene; var body: Body { get } }
enum Inner {
    struct Scene {}
    struct App {
        var body: some Scene { Scene() } // refused: a 'some' type must specify only 'Any', 'AnyObject', protocols, and/or a base class
    }
}

func a() -> some Plain { Plain() } // refused: a 'some' type must specify only 'Any', 'AnyObject', protocols, and/or a base class
func b() -> some Kind { Kind.a } // refused: a 'some' type must specify only 'Any', 'AnyObject', protocols, and/or a base class
func c() -> [some Other] { [Plain()] } // refused: a 'some' type must specify only 'Any', 'AnyObject', protocols, and/or a base class
func d<T>(_ t: T) -> some T { t } // refused: a 'some' type must specify only 'Any', 'AnyObject', protocols, and/or a base class
let e: some Int = 1 // refused: a 'some' type must specify only 'Any', 'AnyObject', protocols, and/or a base class

func f(_ x: some Plain) {} // refused: type 'some Plain' constrained to non-protocol, non-class type 'Plain'
func g<T: Int>(_ t: T) {} // refused: type 'T' constrained to non-protocol, non-class type 'Int'
func h<T: P>(_ t: T) where T.Body: Plain {} // refused: type 'T.Body' constrained to non-protocol, non-class type 'Plain'
func i<T, U: T>(_ t: T, _ u: U) {} // refused: type 'U' constrained to non-protocol, non-class type 'T'

let j: any Plain = Plain() // refused: 'any' has no effect on concrete type 'Plain'
func k<T>(_ t: T) { let _: any T = t } // refused: 'any' has no effect on type parameter 'T'

protocol Makes {
    associatedtype X: Int // refused: type 'Self.X' constrained to non-protocol, non-class type 'Int'
    func make() -> some P // refused: 'some' type cannot be the return type of a protocol requirement; did you mean to add an associated type?
    var made: some P { get } // refused: 'some' type cannot be the return type of a protocol requirement; did you mean to add an associated type?
}
typealias Some = some P // refused: 'some' types are only permitted in properties, subscripts, and functions

// All of these are right.
func l() -> some Base { Base() }
func m() -> some Any { 1 }
func n() -> some AnyObject { Base() }
func o() -> some Both { Base() }
func p(_ a: any Both, _ b: any Sendable, _ c: any (P & Sendable), _ d: any P.Type, _ e: (any P)?) {}
func q<T: Base & P, U: AnyObject, V: ~Copyable, W: Both>(_ t: T, _ u: U, _ v: consuming V, _ w: W) {}
