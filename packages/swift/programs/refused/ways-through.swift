// Ways that go together and apart: `switch`, loops, names, `defer`, `do`, functions inside
import Foundation
struct S1 { let a: Int
    init?(x: Int) {
        guard x > 1 else {
            return // refused
        }
        if x > 5 {
            return
        }
        a = 1
    }
    init(y: Int) {
        if y > 5 {
            a = 1
            return
        }
        if y > 3 {
            return // refused
        }
        print(1)
    }
    init(z: Int) {
        switch z { case 1:
            return // refused
        default:
            return
        }
    }
}
class K1 { init() {} }
class K2: K1 { let a: Int
    init(x: Int) {
        a = 1
    }
    init(y: Int) { // refused
        if y > 1 {
            a = 1
            return
        }
    }
    init(z: Int) { // refused
        print(z)
        if z > 1 { a = 1 }
    }
}
class K3 { init() {}; convenience init(x: Int) { self.init() } }
class K4: K3 { init(x: Int) { print(1) } }
class K5 { init() {}; init(x: Int) { } }
class K6: K5 { init(y: Int) { print(1) } } // refused
class K7: K5 { init(y: Int) { print(1); return } // refused
    init?(z: Int) { if z > 1 { return nil } } // refused
    init(w: Int) throws { throw E.a } }
enum E: Error { case a }
class K8 { var x: Int; init(x: Int = 1) { self.x = x } }
class K9: K8 { init(y: Int) { print(1) } }
class L1: K1 { init(y: Int) { self.y = y; print(self.y) }; var y: Int; func f() {}; init(a: Int) { y = 1; f() } } // refused
@propertyWrapper struct W { var wrappedValue: Int; var projectedValue: Int { 1 }; init(wrappedValue: Int) { self.wrappedValue = wrappedValue }; init(k: Int) { wrappedValue = k } }
@propertyWrapper struct X { var wrappedValue: Int { 1 }; init(k: Int) { } }
struct WS { @W var a: Int; @W var b: Int; var c: Int
    init() { a = 1; b = 2; c = 3 }
    init(a: Int) { _a = W(k: a) ; b = 1; c = 1 }
    init(b: Int) { _a = W(k: b); self.b = b; c = self.b } // refused
    init(c: Int) { _a = W(k: c); self.b = c; self.c = 1; self.b = 2; print(self.b) }
    init(d: Int) { _a = W(k: d); _ = _a; self.c = 1 } // refused
    init(e: Int) { _a = W(k: e); _ = $a; self.c = 1; self.b = 1 } // refused
    init(f: Int) { self.c = 1; self.a = 1; self.a = 2; self.b = 1 }
}
class WC { @W var a: Int; var c: Int; init() { a = 1; _ = a; c = 1 }; init(a: Int) { self.a = a; c = 2; self.a = 3 } } // refused
struct XS { @X var a: Int; init() { _a = X(k: 1) }; init(a: Int) { } } // refused
func lf(_ c: Bool) { let x: Int
    func a() -> Int { 1 }
    func b() -> Int { x }
    func d(_ x: Int) -> Int { x }
    _ = a(); _ = d(1)
    _ = b() // refused
    x = 1
    _ = b() }
func sw(_ e: Int) -> Int {
    let x: Int
    switch e {
    case 1: x = 1
    case 2: return 4
    case 3: fatalError()
    default: break
    }
    return x // refused
}
func lp(_ e: [Int]) {
    let x: Int
    for a in e where a > 1 {
        if a > 3 {
            x = 1
            break
        }
    }
    print(x) // refused
}
func lq(_ e: [Int]) {
    var x: Int
    while e.count > 1 {
        x = 2
        if x > 1 { continue }
        x = 3
    }
    print(x) // refused
    repeat {
        x = 2
        if x > 1 { continue }
    } while x > 2
    print(x)
}
func de(_ c: Bool) throws {
    let x: Int
    defer { // refused
        print(x)
    }
    if c { throw E.a }
    x = 1
}
func df(_ c: Bool) {
    let x: Int
    do {
        defer {
            print(1)
        }
        defer {
            print(x)
        }
        if c { x = 1 } else { x = 2 }
    }
    print(x)
}
func dg(_ c: Bool) {
    let x: Int
    let f = { // refused
        print(1)
        print(x)
    }
    x = 1
    f()
}
func dh(_ c: Bool) -> Int {
    let y: Int
    do {
        let k = try g1()
        do { _ = try g1() } catch E.a { print(1) }
        y = k
    } catch {
        return 1
    }
    return y
}
func di(_ c: Bool) -> Int {
    let y: Int
    do {
        do { _ = try g1() } catch E.a { y = 3 }
    } catch {
        y = 3
    }
    return y // refused
}
func g1() throws -> Int { 1 }
func lab(_ c: Bool) {
    let x: Int
    one: if c {
        if c { break one }
        x = 1
        print(x)
    } else { x = 2 }
    print(x) // refused
    two: do {
        if c { break two }
    }
    let y: Int
    three: do {
        if c { break three }
        y = 1
    }
    print(y) // refused
}
func opt(_ c: [Int]?) {
    let x: Int
    c?.forEach { _ in print(x) } // refused
    c?.count == 1 ? print(x) : print(2) // refused
    x = 1
}
func nn(_ c: Foundation.Thread?) -> Int { c?.stop(); print(1) } // refused
extension Foundation.Thread { func stop() -> Never { fatalError() } }
func op(_ c: Int) -> Int { let o: Int? = c; if let o { return o } }
func oq(_ c: Int) -> Int { var t = true; if t { return 1 }; t = false }
func or(_ c: Int) -> Int { let o = E2.a; switch o { case .a: return 1; case .b: break } }
func os(_ c: Int) -> Int { let x: Int; let t = true; if t { x = 1 }; return x } // refused
func ot(_ c: Int) -> Int { let t = c as Any; if t is Int { return 1 } } // refused
func ou(_ c: Int) -> Int { if c is Int { return 1 } }
enum E2 { case a, b }
