// Who hears of a variable that an init or a deinit sets: of one's own there nobody, but by way of a closure, a function or a `defer` they do;
// of one of a class above always.
class A1 { var n = 0 { didSet { print("did", oldValue) } }; init() { n = 1; defer { n = 2 }; n = 3; func f() { n = 4 }; f(); { self.n = 5 }() } }; struct S1 { var n = 0 { didSet { print("s", oldValue) } }; init() { n = 1; defer { n = 2 }; func f(_ s: inout S1) { s.n = 4 }; f(&self); self.n = 7; set(8) }; mutating func set(_ k1: Int) { n = k1 } }; func k1() { _ = A1(); _ = S1() }
class A2 { var n = 0 { didSet { print("did", oldValue, n) } }; init() { n = 1; defer { n = 2 }; n = 3; func f() { n = 4 }; f(); { self.n = 5 }() } }; func k2() { _ = A2() }
struct S3 { var n = 0 { willSet { print("will", newValue) } didSet { print("s", oldValue) } }; init() { n = 1; defer { n = 2 }; self.n = 7; set(8) }; mutating func set(_ k3: Int) { n = k3 } }; func k3() { _ = S3() }
class A4 { var n: Int { didSet { print("did", oldValue, n) } }; var k4: [Int] = [] { didSet { print("k4", k4) } }; init(_ m: Int) { defer { n = 9; k4.append(3) }; n = m; k4.append(1); let f = { [self] in k4.append(2) }; f() } }; class B4: A4 { var z: Int { didSet { print("z") } }; init() { z = 1; super.init(4); z = 2; n = 5; defer { z = 3; n += 1 } } }; func k4() { _ = B4() }
class C5 { var n = 0 { didSet { print("did", n) } }; init?(_ ok: Bool) { defer { n = 4 }; if !ok { return nil }; n = 2 }; convenience init() { self.init(true)!; n = 8; defer { n = 9 } } }; func k5() { print(C5(false) == nil); _ = C5() }; extension C5: Equatable { static func == (a: C5, b: C5) -> Bool { a === b } }
class A6 { var n = 1 { didSet { print("did", oldValue, n) } } }; class B6: A6 { override init() { super.init(); n = 5; self.n = 6 } }; func k6() { _ = B6() }
class A7 { var n = 1 { didSet { print("did", oldValue, n) } } }; class B7: A7 { override var n: Int { didSet { print("B7", n) } }; override init() { super.init(); n = 5 } }; func k7() { _ = B7() }
class A8 { var n = 1 { didSet { print("did", oldValue, n) } }; init() { n = 2 }; convenience init(_ x: Int) { self.init(); n = x }; deinit { n = 7 } }; func k8() { _ = A8(4) }
struct A9 { var n = 1 { didSet { print("did", oldValue, n) } }; init() { n = 2 }; init(_ x: Int) { self.init(); n = x; var o = self; o.n = 3; self = o; n += 1 } }; extension A9 { init(y: Int) { self.init(); n = y } }; func k9() { _ = A9(4); _ = A9(y: 5) }
enum E10 { case a; static var z = 1 { didSet { print("z", z) } }; init() { Self.z = 4; self = .a } }; func k10() { _ = E10(); E10.z = 5 }
class A11 { var v: [Int] = [] { willSet { print("will", newValue) } didSet { print("did", v) } }; init() { v = [1]; v.append(2); v[0] = 9; modify11(&v); (v, _) = ([3], 4); { $0 += [4] }(&v); for i in 0..<1 { v.append(i) }; if true { v.removeAll() }; [1].forEach { v.append($0) } } }; func modify11(_ x: inout [Int]) { x.append(7) }; func k11() { _ = A11() }
print("-- 1"); k1()
print("-- 2"); k2()
print("-- 3"); k3()
print("-- 4"); k4()
print("-- 5"); k5()
print("-- 6"); k6()
print("-- 7"); k7()
print("-- 8"); k8()
print("-- 9"); k9()
print("-- 10"); k10()
print("-- 11"); k11()
