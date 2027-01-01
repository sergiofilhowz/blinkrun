// Types without values, tuples, wrappers, and `init`s that are called without being written
func a1(_ x: Never) -> Int { }
func a2(_ x: consuming Never) -> Int { }
func a3(_ x: Never?) -> Int { } // refused
func a4(_ x: Int, _ y: Never) -> Int { print(x); print(1) }
enum Nope {}
func a5(_ x: Nope) -> Int { }
func a6(_ x: (Int, Never)) -> Int { }
func a7(_ x: Result<Never, Never>) -> Int { } // refused
func a8(_ x: [Never]) -> Int { } // refused
let c1 = { (x: Never) -> Int in }
extension Never { func m() -> Int { }; var v: Int { } } // refused
func b1<T>(_ x: T) -> Int { } // refused
func b2(_ x: Never) -> Int { switch x {} }
func b3(_ x: Result<Int, Never>) -> Int { switch x { case .success(let a): return a } }
func b4(_ x: Result<Int, Never>) -> Int { do { return try x.get() } }
func b5(_ x: inout Never) -> Int { }
func b6(_ x: Result<Int, Never>) -> Int { do { return try x.get() } catch { } }
struct WP { @W2 var a: Int; var b: Int { a }; var c: Int
  init(x: Int) { a = x; c = b }  // refused
  init(y: Int) { _a = W2(wrappedValue: y); c = 1; a = 2 }
  init(z: Int) { self.a += 1; c = 2 } } // refused
@propertyWrapper struct W2 { var wrappedValue: Int }
struct Tu { let t: (Int, Int); init() { t = (1, 2) }; init(a: Int) { t.0 = 1; t.1 = 2; print(t) }; init(b: Int) { t.0 = 1 } } // refused
struct Gen<T> { let v: T; let w: T?; init(_ v: T) { self.v = v; w = nil }; init?(a: T?) { guard let a else { return nil }; v = a; w = a }; init(b: T) { self.init(b) } }
struct Def { var a: Int = 1; let b = 2; var c: String; init() { self = Def(c: "") }; init(c: String) { self.c = c }; init(d: String) { c = d; self = Def(c: "") } } // refused
class Base { var x = 1; init(a: Int) {}; convenience init() { self.init(a: 1) } }
class Sub1: Base { var y: Int; init(b: Int) { y = b; super.init(a: 1) }; init(c: Int) { y = 1 } } // refused
class Base2 { required init() {} }
class Sub2: Base2 { var y: Int; required init() { y = 1 }; init(c: Int) { y = c; x(); } ; func x() {} } // refused
class Base3 { init() throws {} }
class Sub3: Base3 { var y: Int; init(c: Int) throws { y = c } ; init(d: Int) { y = d; try! super.init() } }
class Base4 { init?() {} }
class Sub4: Base4 { var y: Int; init?(c: Int) { y = c } }
class Base6<T> { init() {} }
class Sub6: Base6<Int> { var y: Int; init(c: Int) { y = c; if c > 1 { return }; y = 2 } }
