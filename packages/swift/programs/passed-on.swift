// Conversions that Swift makes by itself: functions that stand for others, of two functions the one that waits, the type that a pattern says
import Foundation
func tell(_ s: String) { print(s) }
func part(_ n: String, _ body: () async throws -> Void) async { do { try await body() } catch { tell("thrown \(error)") } }
func none() -> Int? { nil }
func some() -> Int? { 3 }
func plain() -> Int { 4 }
func way(_ v: Int??) -> String { switch v { case .none: "none"; case .some(.none): "some none"; case .some(.some(let x)): "some some \(x)" } }
func deep(_ v: Int???) -> String { switch v { case .none: "none"; case .some(let x): "some " + way(x) } }
func call(_ f: () -> Int??) -> String { way(f()) }
func call3(_ f: () -> Int???) -> String { deep(f()) }
func give<T>(_ f: () -> T) -> T { f() }
struct Fut<V> { let v: V; func map<N>(_ f: (V) -> N) -> Fut<N> { Fut<N>(v: f(v)) }; func unwrap<N>(orReplace r: N) -> Fut<N> where V == N? { Fut<N>(v: v ?? r) }; func unwrap<N>(orElse r: () -> N) -> Fut<N> where V == N? { Fut<N>(v: v ?? r()) } }
final class Obj { let n: Int; init(_ n: Int) { self.n = n } }
enum Part<H, B> { case head(H), body(B), end([String]?) }
typealias RPart = Part<Int, String>
struct Chan { var q: [Any]; mutating func read<T>(as type: T.Type = T.self) throws -> T? { q.isEmpty ? nil : (q.removeFirst() as! T) } }
struct Typed<F: Error> {
    static func fixed(_ t: F.Type) -> String where F == any Error { "fixed" }
    static func of(_ t: F.Type) -> String where F == any Error { "fixed" }
    static func of(_ t: F.Type) -> String { "free \(t)" }
    static func make(failure: F.Type = (any Error).self, x: Int) -> String where F == any Error { "fixed" }
    static func make(failure: F.Type = F.self, x: Int) -> String { "free \(failure)" }
}
func two<F: Error>(_ t: F.Type) -> String where F == any Error { "fixed" }
func two<F: Error>(_ t: F.Type) -> String { "free \(t)" }
func check<T>(_ e: @autoclosure () throws -> T, _ what: String) { _ = try? e(); tell("\(what) doesn't wait") }
func check<T>(_ e: @autoclosure () async throws -> T, _ what: String) async { _ = try? await e(); tell("\(what) waits") }
func asks() async throws {
    await part("functions") {
        let f: () -> Int? = none, g: () -> Int?? = f, h: () -> Int??? = g, i: () -> Int??? = f; tell("\(way(g())) | \(deep(h())) | \(deep(i()))")
        let s: () -> Int? = some, t: () -> Int?? = s, u: () -> Int?? = plain; tell("\(way(t())) | \(way(u()))")
        tell("\(call(none)) | \(call(some)) | \(call(plain)) | \(call3(none)) | \(call3(plain))")
        let w: (Int??) -> String = way, x: (Int?) -> String = w, y: (Int) -> String = w; tell("\(x(nil)) | \(x(1)) | \(y(1))")
        let p: () -> (Int?, Int) = { (nil, 1) }, q: () -> (Int??, Int?) = p; tell("\(way(q().0)) \(q().1 as Any)")
        let v: Int? = nil, vv: Int?? = v; tell(way(vv))
    }
    await part("closures") {
        tell(call { nil }); tell(call { () -> Int? in nil }); tell(call { () -> Int? in let a = 1; return a > 1 ? 1 : nil }); tell(call { none() }); tell(call { let a = none(); return a }); tell(call { 5 })
        tell(call3 { () -> Int? in nil }); tell(call3 { () -> Int?? in nil }); tell(call3 { none() })
        let a: Int?? = give { () -> Int? in nil }; tell(way(a)); let b: Int?? = give { none() }; tell(way(b)); let c: Int?? = give(none); tell(way(c))
        let d: [Int??] = [1].map { _ in none() }; tell(way(d[0])); let e: [Int??] = [1].map { _ -> Int? in nil }; tell(way(e[0]))
    }
    await part("unwraps") {
        let o = Obj(1), f = Fut(v: 0)
        let a = f.map { _ -> Obj? in nil }.unwrap(orReplace: o).unwrap(orReplace: Obj(2)); tell("\(a.v.n)")
        let b = f.map { _ -> Obj? in nil }.unwrap(orElse: { o }).unwrap(orElse: { Obj(2) }); tell("\(b.v.n)")
        let c = f.map { _ in nil as Obj? }.unwrap(orReplace: o).unwrap(orReplace: Obj(2)); tell("\(c.v.n)")
        let d = f.map { x -> Obj? in let y = x; return y > 0 ? o : nil }.unwrap(orReplace: o).unwrap(orReplace: Obj(2)); tell("\(d.v.n)")
    }
    await part("types") {
        tell(Typed.of(CancellationError.self)); tell(Typed.of((any Error).self)); tell(Typed.make(failure: CancellationError.self, x: 1)); tell(Typed<any Error>.make(x: 1)); tell(Typed<CancellationError>.make(x: 1)); tell(two(CancellationError.self)); tell(two((any Error).self)); tell(Typed.fixed((any Error).self))
    }
    await part("waits") {
        func f() async { defer { check(1, "in defer") }; await check(2, "in the body") }; await f()
        func g() { check(3, "in a function that doesn't") }; g(); let c = { check(4, "in a closure") }; c()
    }
    await part("patterns") {
        var c = Chan(q: [RPart.head(3), RPart.end(nil), RPart.body("x"), RPart.body("y") as RPart?, RPart.head(1)] as [Any])
        guard case let RPart.head(h) = (try c.read())! else { return tell("not 1") }; tell("\(h)")
        guard case RPart.end(nil) = (try c.read())! else { return tell("not 2") }; tell("end")
        if case RPart.body(let s) = try c.read()! { tell(s) }
        if case RPart.body(let s)? = try c.read() { tell(s) } else { tell("not 4") }
        if case RPart.head(let s) = try c.read() { tell("\(s)") } else { tell("not 5") }
        let r = Result<Void, any Error>.success(()); switch r { case .success(): tell("case .success():"); case .failure: break }; if case .success(()) = r { tell("case .success(()):") }
    }
}
func question() async throws { try await asks() }
try await question()
