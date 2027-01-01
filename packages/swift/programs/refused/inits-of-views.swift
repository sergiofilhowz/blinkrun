// The same with what SwiftUI, Combine and Observation wrap, with actors and with what waits
import SwiftUI
import Observation
import Combine
@Observable final class Ob1 { var a: Int; var b: Int; let c: Int; @ObservationIgnored var d: Int
    init() { a = 1; b = a; c = 2; d = 3 } // refused
    init(x: Int) { a = x; b = 1; c = 2 } // refused
    init(y: Int) { a = y; c = 2; d = 1 } // refused
    init(z: Int) { a = z; b = 2; c = 2; d = a + c } // refused
    init(w: Int) { a = w; b = 2; c = 3; d = 1; a = 5; f() }
    init(v: Int) { a = v; c = 3; d = c; b = d }
    func f() {} }
final class Pu: ObservableObject { @Published var a: Int; @Published var b = 1; @Published var k: Int?; let c: Int; private var bag = Set<AnyCancellable>()
    init() { a = 1; c = 2 }
    init(x: Int) { c = 1; a = x; b = a; k = 2 }
    init(y: Int) { a = y; b = a; c = 1 } // refused
    init(z: Int) { a = z; $a.sink { _ in }.store(in: &bag); c = 1 } // refused
    init(w: Int) { c = 1; $a.sink { _ in }.store(in: &bag); a = 2 } // refused
    init(v: Int) { c = 1; _a = Published(initialValue: v); print(a) }
    init(u: Int) { c = 1; _a = .init(wrappedValue: u) } }
struct Vi: View { @State var a: Int; @Binding var b: Int; let c: Int; @Environment(\.colorScheme) var s; @State private var n: Int?; @StateObject var m: Pu; @FocusState var foc: Bool
    init(b: Binding<Int>) { _b = b; a = 1; c = 1; _m = StateObject(wrappedValue: Pu()) }
    init(x: Binding<Int>) { self._b = x; self.a = 1; c = a; _m = StateObject(wrappedValue: Pu()) } // refused
    init(y: Binding<Int>) { _b = y; _a = State(initialValue: y.wrappedValue); c = 1; n = 3; _m = StateObject(wrappedValue: Pu()); a = 3 }
    init(z: Binding<Int>) { _b = z; _a = .init(initialValue: 2); c = z.wrappedValue; _m = .init(wrappedValue: Pu()); print(s, foc) }
    init(w: Binding<Int>) { _b = w; c = 1; _m = .init(wrappedValue: Pu()) } // refused
    init(v: Binding<Int>) { _b = v; a = b; c = 1; _m = .init(wrappedValue: Pu()) } // refused
    var body: some View { Text("a") } }
actor Ac { var a: Int; let b: Int; init() { a = 1; b = 2; Task { await self.f() } }; init(x: Int) async { a = x; b = 1; await f() }; func f() {}; init(y: Int) async { a = y; await f(); b = 1 } } // refused
struct Ge<T: Comparable> { var a: T; var b: [T]; init(_ x: T) { a = x; b = [x]; b.sort(); b.append(a) }; init(y: T) { b.append(y); a = y; b = [] }; init(z: T) { b = []; for _ in 0..<2 { b.append(z) }; a = b[0] } } // refused
func te(_ x: Int?) -> some View { if let x { return Text("\(x)") }; print(1) } // refused
@ViewBuilder func tf(_ x: Int?) -> some View { if let x { Text("\(x)") } }
struct Cf: Sequence, IteratorProtocol { var n = 0; mutating func next() -> Int? { n += 1; if n < 3 { return n } } } // refused
extension Int { init(a: Int) { self = a }; init(b: Int) { self.init(b) }; init(c: Int) { if c > 1 { self = 2 } }; init?(d: String) { guard let x = Int(d) else { return nil }; self = x } } // refused
extension String { init(a: Int) { self = ""; append("a") }; init(b: Int) { append("b"); self = "" }; init(c: Int) { self.init(); for _ in 0..<c { append("c") } } } // refused
struct Opt: OptionSet { let rawValue: Int; init(rawValue: Int) { self.rawValue = rawValue }; init(a: Int) { rawValue = a; insert(.x) }; static let x = Opt(rawValue: 1) }
struct Co: Codable { var a: Int; var b: String?; let c: Int; enum K: String, CodingKey { case a, b, c }
    init(from d: any Decoder) throws { let k = try d.container(keyedBy: K.self); a = try k.decode(Int.self, forKey: .a); b = try k.decodeIfPresent(String.self, forKey: .b); c = try k.decode(Int.self, forKey: .c) }
    init(x d: any Decoder) throws { let k = try d.container(keyedBy: K.self); a = try k.decode(Int.self, forKey: .a); b = nil } // refused
    init(y d: any Decoder) throws { let k = try d.container(keyedBy: K.self); do { a = try k.decode(Int.self, forKey: .a) } catch { a = 1 }; c = (try? k.decode(Int.self, forKey: .c)) ?? a } }
class VC: NSObject { let t: Int; var u: Int!; unowned var o: VC; weak var w: VC?; init(t: Int, o: VC) { self.t = t; self.o = o; super.init(); w = self }; init(x: Int) { t = x; super.init(); o = self }; init(y: Int, o: VC) { self.o = o; t = y }; required init?(coder: NSCoder) { fatalError() }; required init?(c: NSCoder) { nil }; init?(d: NSCoder) { return nil } } // refused
func asy() async throws -> Int { let x: Int; do { x = try await g(); } catch is CancellationError { return 0 }; return x }
func g() async throws -> Int { let a: Int; let b: Int; async let c = 1; (a, b) = await (c, 2); return a + b }
func wg() async -> Int { await withTaskGroup(of: Int.self) { g in g.addTask { 1 }; for await x in g { return x } } } // refused
func wg2() async -> Int { await withCheckedContinuation { c in c.resume(returning: 1); print(1) } }
func clo() { let f: (Int) -> String = { switch $0 { case 1: return "a"; case 2: break; default: return "c" } }; print(f(1)); let h = { (a: Int) throws -> Int in if a > 1 { throw CancellationError() }; return 1 }; _ = h } // refused
func sw(_ x: Int, _ y: String?) -> String { switch (x, y) { case (1, let y?): return y; case (let a, nil) where a > 2: return "b"; default: print("c") }; } // refused
func unt(_ a: [Int]) -> Int { var i = 0; while i < a.count { defer { i += 1 }; if a[i] > 2 { return i } }; } // refused
func lbl(_ a: [[Int]]) -> Int? { outer: for x in a { for y in x { if y == 1 { continue outer }; if y == 2 { return y } } }; return nil }
func gd(_ a: Int?) { guard let a, a > 1 else { fatalError("x") }; print(a); guard a > 2 else { return print("b") }; guard a > 3 else { _ = a; exit(1) } }
