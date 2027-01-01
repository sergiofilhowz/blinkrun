// The same in generic types, closures and functions inside, with casts, errors, classes, ranges and `where`
import Foundation
enum E: Error, CaseIterable { case a, b; @available(*, unavailable) case old } // refused
enum G<T> { case one(T), two(T, [T]), none }
enum Par<A, B> { case l(A), r(B) }
class K {}; class L: K {}; final class M: L, P {}
protocol P: AnyObject {}; protocol Q: P {}
struct H { enum In { case x, y(Out) }; enum Out { case p, q } ; var i = In.x; var o: Out? = .p
    func m() { switch i { case .x: print(1); case .y(.p): print(2) } } // refused
    var c: Int { switch (i, o) { case (.x, _): 1; case (.y, .p?): 2; case (.y(.q), .q): 3; case (.y, nil): 4 } } // refused
    var d: Int { switch (i, o) { case (.x, _): 1; case (.y, .p?): 2; case (_, .q): 3; case (.y, nil): 4 } } }
func g1<T>(_ g: G<T>) { switch g { case .one: print(1); case .two(_, let l) where l.isEmpty: print(2); case .none: print(3) } } // refused
func g2<T>(_ g: G<T>?) { switch g { case .one: print(1); case .two: print(2); case .none: print(3) } } // refused
func g3(_ g: G<Bool>) { switch g { case .one(true), .one(false): print(1); case .two(true, _): print(2); case .two: print(4); case .none: print(3) } }
func g4(_ g: G<Bool>) { switch g { case .one(true): print(1); case .two(true, _): print(2); case .two: print(4); case .none: print(3) } } // refused
func g5<A>(_ p: Par<A, Never>) -> A { switch p { case .l(let a): return a } }
func g6<A>(_ p: Par<A, Bool>) -> Int { switch p { case .l: return 1; case .r(false): return 2 } } // refused
func e1(_ e: E) { switch e { case .a: print(1); case .b: print(2) } }
func e2(_ e: any Error) { switch e { case E.a: print(1); case is E: print(2) } } // refused
func e3(_ e: any Error) { switch e { case let x as E: print(x); case let x as NSError: print(x.code) } }
func e4(_ e: any Error) { switch e { case let x as E: print(x); case let x: print(x) } }
func k1(_ k: K) { switch k { case is L: print(1); case is K: print(2) } }
func k2(_ k: K) { switch k { case is L: print(1); case is M: print(2) } } // refused
func k3(_ k: L) { switch k { case let m as M: print(m); case let x as K: print(x) } }
func k4(_ k: M) { switch k { case let m as any P: print(m) } }
func k5(_ k: any Q) { switch k { case let m as any P: print(m) } }
func k6(_ k: any P) { switch k { case let m as any Q: print(m) } } // refused
func k7(_ k: K?) { switch k { case let m as L: print(m); case nil: print(1) } } // refused
func k8(_ k: K?) { switch k { case let m as K?: print(m as Any) } }
func k9(_ k: M) { switch k { case let m as K?: print(m as Any) } }
func l1() -> (E) -> Int { { switch $0 { case .a: 1 } } } // refused
func l2(_ e: [E]) -> [Int] { e.map { x in switch x { case .a: return 1; case .b: return 2 } } }
func l3(_ e: [E]) -> [Int] { e.map { x in switch x { case .a: return 1 } } } // refused
func l4(_ e: E) { func inner() { switch e { case .b: print(1) } }; inner() } // refused
func l5(_ e: E) { return; switch e { case .b: print(1) } } // refused
func l6(_ e: E) { while true { switch e { case .b: break } } } // refused
func l7(_ e: E) { lbl: switch e { case .b: break lbl } } // refused
func t1(_ c: ComparisonResult) { switch c { case .orderedSame: print(1); case .orderedAscending: print(2) } } // refused
func t2(_ c: ComparisonResult) { switch c { case .orderedSame: print(1); case .orderedAscending: print(2); case .orderedDescending: print(3) } }
func t3(_ c: Int8) { switch c { case .min ... -1: print(1); case 0: print(2); case 1 ... .max: print(3) } } // refused
func t4(_ c: (Int, Int)) { switch c { case (0, _): print(1); case (_, 0): print(2); case (let a, let b): print(a, b) } }
func t5(_ c: (Int, Int)) { switch c { case (0, _): print(1); case (_, 0): print(2); case let (a, b) where a > b: print(a, b) } } // refused
func t6(_ c: (a: E, b: E)) { switch c { case (a: .a, b: _): print(1); case (.b, .b): print(2) } } // refused
func t7(_ c: [Int]) { switch c { case []: print(1); case [1]: print(2) } } // refused
func t8(_ c: Character) { switch c { case "a"..."z": print(1) } } // refused
func t9(_ x: Int, _ y: Int) { switch x { case y: print(1); case let y: print(y) } }
func u1(_ x: E) { let y = E.a; switch x { case y: print(1); case .b: print(2) } } // refused
func u2(_ x: Bool?) { switch x { case true: print(1); case false: print(2) } } // refused
func u3(_ x: Bool?) { switch x { case .some(true): print(1); case false?: print(2); case nil: print(3) } }
func u4(_ x: Bool, _ y: Bool) -> Int { switch x && y { case true: 1; case false: 0 } }
func u5(_ x: ((E, E), E)) { switch x { case ((.a, _), _), ((_, .b), _): print(1); case ((.b, .a), .a): print(2) } } // refused
func u6(_ x: E.Type) { switch x { case is E.Type: print(1) } }
func u7(_ x: any Error.Type) { switch x { case is E.Type: print(1) } } // refused
func u8(_ x: () -> Void) { switch x { case let f: f() } }
func u9(_ x: String?) { switch x { case let s? where s.isEmpty: print(1); case nil: print(2); case .some: print(3) } }
func v1(_ x: String?) { switch x { case let s? where s.isEmpty: print(1); case nil: print(2); case .some("a"): print(3) } } // refused
func v2(_ x: String?) { switch x { case let s where s == nil: print(1); case let s?: print(s) } } // refused
func v3(_ x: String?) { switch x { case let s where s == nil: print(1); case let s: print(s as Any) } }
var v4: Int { let x = E.a; switch x { case .a: return 1 } } // refused
let v5: Int = { switch E.a { case .b: return 1 } }() // refused
func w1(_ r: Result<E?, E>) { switch r { case .success(.a?): print(1); case .success(.b): print(2); case .failure(.a), .failure(.b): print(3) } } // refused
func w2(_ r: Result<E?, E>) { switch r { case .success(.a?): print(1); case .success(.b): print(2); case .failure(.a), .failure(.b): print(3); case .success(nil): print(4) } }
func w3(_ r: Result<Void, E>) { switch r { case .success: print(1); case .failure(let e): switch e { case .a: print(2) } } } // refused
func w4(_ r: Result<Void, E>) { switch r { case .success(()): print(1); case .failure(_): print(2) } }
