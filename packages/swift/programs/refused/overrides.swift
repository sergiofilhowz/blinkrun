// What stands for a member of a class above, and says so or not
class A { init(a: Int) {}; required init(r: Int) {}; convenience init(c: Int) { self.init(a: c) }; init() {}; func f() {}; func g(_ x: Int) -> Int { x }; var v = 1; let k = 1; var c: Int { 1 }; final func z() {}; class func s() {}; static func t() {}; subscript(i: Int) -> Int { i }; func th() throws {}; private func p() {}; func o() -> A? { nil }; func e(_ x: A) {}; func gen<T>(_ t: T) {}; fileprivate var fp = 1 }
extension A { func ext() {} }
class B1: A { func f() {} } // refused
class B2: A { override func f() {} }
class B3: A { override func f(x: Int) {} } // refused
class B4: A { override func nothing() {} } // refused
class B5: A { func g(_ x: String) -> Int { 1 } }
class B6: A { func g(_ x: Int) -> String { "" } }
class B7: A { override func g(_ x: Int) -> String { "" } } // refused
class B8: A { var v = 2 } // refused
class B9: A { override var v: Int { get { 1 } set {} } }
class C1: A { override var v: Int { 1 } } // refused
class C2: A { override var k: Int { 2 } } // refused
class C3: A { override let k = 2 } // refused
class C4: A { var c: Int { 2 } } // refused
class C5: A { override var c: Int { get { 2 } set {} } }
class C6: A { func z() {} } // refused
class C7: A { override func z() {} } // refused
class C8: A { class func s() {} } // refused
class C9: A { override class func s() {} }
class D1: A { static func t() {} } // refused
class D2: A { override static func t() {} } // refused
class D3: A { override subscript(i: Int) -> Int { i } }
class D4: A { subscript(i: Int) -> Int { i } } // refused
class D5: A { override func th() {} }
class D6: A { func p() {} }
class D7: A { override func p() {} } // refused
class D8: A { override func o() -> B2 { B2() } }
class D9: A { override func e(_ x: A?) {} }
class E1: A { override func e(_ x: B2) {} } // refused
class E2: A { override func gen<U>(_ t: U) {} }
class E3: A { func ext() {} } // refused
class E4: A { override func ext() {} } // refused
class E5: A { init(a: Int) { super.init(a: a) } // refused
} // refused
class E6: A { override init(a: Int) { super.init(a: a) }
} // refused
class E7: A { override init(a: Int) { super.init(a: a) }; required init(r: Int) { super.init(r: r) } }
class E8: A { init(b: Int) { super.init(a: b) }
} // refused
class E9: A { var n = 1 }
class F1: A { init() { super.init(a: 1) }; required init(r: Int) { super.init(r: r) } } // refused
class F2: A { init(r: Int) { super.init(r: r) } } // refused
class F3: A { override init(r: Int) { super.init(r: r) } } // refused
class F4: A { override required init(r: Int) { super.init(r: r) } }
class F5: A { convenience init(a: Int) { self.init(r: a) }; required init(r: Int) { super.init(r: r) } } // refused
class F6: A { override convenience init(a: Int) { self.init(r: a) }; required init(r: Int) { super.init(r: r) } }
class F7: A { convenience init(c: Int) { self.init(r: 1) } }
class F8: A { override convenience init(c: Int) { self.init(r: 1) } } // refused
class F9: A { override init(z: Int) { super.init(a: z) }; required init(r: Int) { super.init(r: r) } } // refused
final class G1: A { init(b: Int) { super.init(a: 1) }
} // refused
class G2: A { let must: Int // refused
} // refused
class G3: B2 { override func f() {}; func f(_ x: Int) {} }
struct G4 { override func f() {} } // refused
class G5 { override func f() {}; override var x: Int { 1 } } // refused
final class G6 {}
class G7: G6 {} // refused
class G8: A { override func g(_ x: Int) -> Int { x }; override private func f() {} } // refused
class G9: A { override var fp: Int { get { 1 } set {} } }
class H1: A { override var v: Int { didSet {} } }
class H2: A { override var c: Int { didSet {} } } // refused
class H3: A { override var v = 5 } // refused
class H4: A { override func th() throws {}; func th(_ x: Int) throws {} }
class H5: A { override func f() throws {} } // refused
class H6: A { override func f() async {} } // refused
class H7<T>: A { override func g(_ x: Int) -> Int { 1 }; required init(r: Int) { super.init(r: r) }; init(t: T) { super.init(a: 1) } }
class I1<T> { func f(_ t: T) -> T { t }; var v: T { fatalError() } }
class I2: I1<Int> { override func f(_ t: Int) -> Int { t }; override var v: Int { 1 } }
class I3: I1<Int> { func f(_ t: Int) -> Int { t } } // refused
class I4: I1<Int> { override func f(_ t: String) -> String { t } } // refused
class I5<U>: I1<[U]> { override func f(_ t: [U]) -> [U] { t }; override var v: [U] { [] } }
extension B2 { override func g(_ x: Int) -> Int { 1 } } // refused
