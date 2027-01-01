// The same with `??` and others, optionals, variables that hold functions, `init` and `mutating`
func g() throws -> Int { 1 }
func o() throws -> Int? { 1 }
func s() async -> Int { 1 }
func so() async -> Int? { 1 }
func a1() throws { _ = (try o()) ?? 1; _ = try o() ?? 1; _ = try (o()) ?? g() }
func a2() throws { _ = (try o()) ?? g() } // refused
func a3() throws { _ = (try o()) ?? (try g()) } // refused
func a4() async { _ = await so() ?? 1; _ = (await so()) ?? 1 }
func a5() throws { _ = (try g()) == 1 && true; _ = (try g()) + 1 }
func re(_ x: Int, _ f: () throws -> Int) rethrows -> Int { try f() }
func a6() throws { _ = re(try g()) { 1 }; _ = re(try g(), { 2 }) }
func a7() throws { _ = re(try g()) { try g() } } // refused
func a8() throws { _ = !(try g() == 1); _ = -(try g()) }
func a9() throws { _ = [1, 2].map { $0 + 1 }.reduce(try g(), +) }
func b1() throws { _ = (try o())!; _ = (try o())?.description; _ = (try o())?.description ?? "" }
func b2() throws { _ = (try g(), 1).0; _ = (try g()).description.count; _ = "\((try g()) + 1)" }
func b3(_ p: () throws -> Int?) rethrows -> Int { (try p()) ?? 1 }
func b4(_ p: (() throws -> Int)?) rethrows -> Int { try p?() ?? 1 }
func b5(_ p: () throws -> Int) rethrows -> [Int] { try [1, 2].map { _ in try p() } }
func b6(_ p: () throws -> Int) rethrows -> [Int] { [1, 2].map { _ in try! p() } }
func b7(_ p: () throws -> Int) rethrows -> [Int] { var out: [Int] = []; for _ in 0..<2 { out.append(try p()) }; return out }
func b8(_ p: () throws -> Int) rethrows { defer { print(1) }; guard try p() == 1 else { return }; if try p() == 2 { print(2) } }
func b9(_ p: () throws -> Int) rethrows { func q() throws -> Int { try p() }; _ = try q() }
func c1(_ p: () throws -> Int) throws { func q() throws -> Int { try p() }; _ = try q() }
struct W { var f: () throws -> Int; var h: (() throws -> Void)?; func go() throws { _ = try f(); try h?(); h?() }; func no() { _ = f() } } // refused
func c2(_ w: W) throws { _ = try w.f(); _ = w.f(); try w.h?(); w.h?() } // refused
func c3(_ w: [String: () throws -> Int]) throws { _ = try w["a"]?(); _ = w["a"]!() } // refused
func c4() throws { let all: [() throws -> Int] = [g, { 1 }]; for f in all { _ = try f(); _ = f() } } // refused
func c5() throws { switch try g() { case try g(): print(1); default: break } }
func c6() throws { guard let x = try o(), let y = try? g() else { return }; _ = (x, y); guard let z = o() else { return }; _ = z } // refused
func c7() throws { if case 1? = try o() { }; if case 1? = o() { }; while let _ = o() {} } // refused
func c8() throws -> Int { return g() } // refused
func c9() throws -> Int { g() } // refused
func d1() throws -> [Int] { [try g(), g()] } // refused
func d2(_ x: inout Int) throws { x = g(); x += g(); x = try g() } // refused
enum En: Int { case a; init(_ x: String) throws { self = .a }; init?(q: Int) throws { return nil } }
func d3() throws { _ = try En("x"); _ = En("x"); _ = try En(q: 1); _ = En(q: 1) } // refused
func d4() throws { let a = try En.init("x"); _ = a; let f = En.init(q:); _ = try f(1); _ = f(1) } // refused
class K { convenience init(a: Int) throws { self.init() }; convenience init(b: Int) throws { try self.init(a: 1) }; convenience init(c: Int) throws { self.init(a: 1) }; convenience init(d: Int) { self.init(a: 1) } } // refused
extension Int { mutating func up() throws { self += 1 } }
func d5() throws { var x = 1; try x.up(); x.up(); var y: Int? = 1; try y?.up(); y?.up() } // refused
