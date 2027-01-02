// What a closure of more than one statement gives, where its returns are of different kinds: as Apple's has it
import Foundation
enum Ev: Equatable { case a(Int), b(Int, Int), c; static let d = Ev.c }
class An {}; final class Dg: An {}; final class Ct: An {}
let all = [Ev.a(1), .a(3), .b(1, 1)], ns = [1, 2, 3], an = An(), dg = Dg()
func run<T>(_ f: () -> T) -> T { f() }
func may<T>(_ f: () -> T?) -> T? { f() }
func tries<T>(_ f: () throws -> T) -> T? { try? f() }
func show<T>(_ n: Int, _ x: T) { print(n, T.self, x) }
func f1() { show(1, all.compactMap { e in if all.count > 1 { return all.count > 2 ? e : nil }; return nil }) }
func f3() { show(3, all.compactMap { e in if all.count > 1 { return e }; return nil }) }
func f5() { show(5, all.compactMap { e in if all.count > 1 { return e }; if all.count > 5 { return nil }; return .b(1, 2) }) }
func f6() { show(6, all.compactMap { e in if all.count > 1 { return all.count > 2 ? e : nil }; return e }) }
func f7() { show(7, all.compactMap { e in if all.count > 1 { return e }; return all.count == 4 ? nil : .b(1, 2) }) }
func f8() { show(8, all.compactMap { e in if all.count > 1 { return all.count > 2 ? e : nil }; return all.count == 4 ? nil : .b(1, 2) }) }
func f10() { show(10, all.map { e in if all.count > 1 { return e }; return .b(1, 2) }) }
func f13() { show(13, all.map { e in if all.count > 1 { return all.count > 2 ? e : nil }; return e }) }
func f16() { show(16, run { if all.count > 1 { return 1.5 }; return 2 }) }
func f18() { show(18, run { if all.count > 1 { return an }; return dg }) }
func f20() { show(20, may { if all.count > 1 { return 1 }; return nil }) }
func f23() { show(23, may { if all.count > 1 { return ns.first }; return 1 }) }
func f24() { show(24, may { if all.count > 1 { return 1 }; return ns.first }) }
func f25() { show(25, run { if all.count > 1 { return ns.first }; return 1 }) }
func f27() { show(27, tries { if all.count > 1 { return ns.first }; return nil }) }
func f28() { let x: [Ev?] = all.map { e in if all.count > 1 { return e }; return nil }; show(28, x) }
func f29() { let x: Ev? = run { if all.count > 1 { return .c }; return nil }; show(29, x) }
func f30() { let x: Any = run { if all.count > 1 { return 1 }; return "a" }; show(30, x) }
func f32() { let x = run { if all.count > 1 { return [1] }; return [] }; show(32, x) }
func f34() { show(34, all.compactMap { e in switch e { case .a(let n): return n > 2 ? e : nil; case .b: return .c; case .c: return nil } }) }
func f36() { show(36, all.compactMap { e in switch e { case .a(let n): return n; case .b(let n, _): return n + 1; case .c: return nil } }) }
func f37() { show(37, all.flatMap { e in if all.count > 1 { return [e] }; return [] }) }
func f40() { show(40, ns.sorted { a, b in if a > 1 { return true }; return a < b }) }
func f41() { show(41, ns.map { n in if n > 1 { return "a" }; return "\(n)" }) }
func f42() { show(42, ns.map { n in if n > 1 { return ("a", n) }; return ("\(n)", 1) }) }
func f49() { show(49, ns.first.flatMap { n in if n > 1 { return n }; return nil }) }
func f50() { show(50, ns.first.flatMap { n in if n > 1 { return .some(n) }; return .none }) }
func f51() { show(51, may { do { return try tries { 1 }.map { $0 } } catch { return nil } }) }
func f52() { show(52, run { for n in ns where n > 2 { return Optional(n) }; return nil }) }
func f53() { show(53, run { for n in ns where n > 2 { return Result<Int, any Error>.success(n) }; return .failure(CancellationError()) }) }
func f54() { show(54, run { let r: Int?; if all.count > 1 { r = 1 } else { r = nil }; return r }) }
func f55() { show(55, all.compactMap { e -> Ev? in if all.count > 1 { return e }; return .b(1, 2) }) }
f1(); f3(); f5(); f6(); f7(); f8(); f10(); f13(); f16(); f18(); f20(); f23(); f24(); f25(); f27(); f28(); f29(); f30(); f32(); f34(); f36(); f37(); f40(); f41(); f42(); f49(); f50(); f51(); f52(); f53(); f54(); f55()
