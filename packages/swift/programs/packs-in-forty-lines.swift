// Parameter packs, forty small things of them. The Mac's output.
import Foundation
func say(_ n: Int) { print("-- \(n)") }
func say<T>(_ one: T?) { print(one as Any) }
final class Walk<I: IteratorProtocol> { var i: I; init(_ i: I) { self.i = i }; func next() -> I.Element? { i.next() }; func one() throws -> I.Element { guard let x = i.next() else { throw CancellationError() }; return x } }
enum C1 {
    static func all<each T: CustomStringConvertible>(_ t: repeat each T) -> [String] { var o: [String] = []; for x in repeat each t { o.append(x.description) }; return o }
    static func k() { print(all(1, "a", 2.5), all()) }
}
enum C2 {
    static func eq<each T: Equatable>(_ a: (repeat each T), _ b: (repeat each T)) -> Bool { for (x, y) in repeat (each a, each b) { if x != y { return false } }; return true }
    static func k() { print(eq((1, "a"), (1, "a")), eq((1, "a"), (1, "b"))) }
}
enum C3 {
    static func f<each T>(_ t: repeat each T) { for x in repeat each t { if x is String { continue }; if x is Double { break }; print(x, type(of: x)) }; print("end") }
    static func k() { f(1, "a", true, 2.5, 3); f("a"); f() }
}
enum C4 {
    static func f<each T>(_ t: repeat each T) -> [() -> String] { var o: [() -> String] = []; for x in repeat each t { o.append(two(x)) }; return o }
    static func two<X>(_ x: X) -> () -> String { let y = [x, x]; return { "\(y)" } }
    static func k() { print(f(1, "a").map { $0() }) }
}
enum C5 {
    static func f<each A, each B>(_ a: repeat each A, b: repeat each B) { for x in repeat each a { for y in repeat each b { print(x, y) } }; repeat print(each b) }
    static func k() { f(1, 2, b: "a", "b", "c") }
}
enum C6 {
    static func f<each A, each B>(_ a: repeat each A, b: repeat each B) -> ((repeat each A), (repeat each B)) { ((repeat each a), (repeat each b)) }
    static func k() { print(f(1, 2, b: "a", "b", "c")) }
}
enum C7 {
    static func f<each A>(_ a: repeat each A) { for x in repeat each a { print(x); repeat print(each a) } }
    static func k() { f(1, 2) }
}
enum C8 {
    static func f<each A>(_ a: repeat each A) throws -> Int { var n = 0; outer: for x in repeat each a { for i in 0..<3 { if let v = x as? Int, v == i { n += 1; continue outer } }; if x is Bool { throw CancellationError() } }; return n }
    static func k() { print((try? f(1, 2, "a")) as Any, (try? f(1, true)) as Any) }
}
enum C9 {
    static func all<each T: CustomStringConvertible>(_ t: repeat each T) -> [String] { var o: [String] = []; for x in repeat each t { o.append(x.description) }; return o }
    static func k() { print(all(1, "a")) }
}
enum C10 {
    static func all<each T>(_ t: repeat each T) { for x in repeat each t { print(x) } }
    static func k() { all(1, "a") }
}
enum C11 {
    static func all<each T>(_ t: repeat each T) -> Int { var n = 0; for _ in repeat each t { n += 1 }; return n }
    static func k() { print(all(1, "a")) }
}
func go() { say(1); C1.k(); say(2); C2.k(); say(3); C3.k(); say(4); C4.k(); say(5); C5.k(); say(6); C6.k(); say(7); C7.k(); say(8); C8.k(); say(9); C9.k(); say(10); C10.k(); say(11); C11.k() }
go()
