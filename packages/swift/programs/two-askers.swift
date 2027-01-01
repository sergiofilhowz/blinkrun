// Two modules that each ask a type for a `T`: each gets its own
import A
import B
func first<X: P>(_ x: X) -> X.T { return X.p() }
func second<X: Q>(_ x: X) -> X.T { return X.q() }
func both<X: P & Equatable, Y: Q>(_ x: X, _ y: Y) -> (X.T, Y.T, Y.U?) { (X.p(), Y.q(), Y.u()) }
func asked<X: R>(_ x: X) -> Bool { x.same(X.q()) }
func sizes<X: P, Y: Q>(_: X.Type, _: Y.Type) -> [Int] { [MemoryLayout<X.T>.size, MemoryLayout<Y.T>.size] }
print(first(1), second(1), first("a"), second("a"), first(true), second(true))
let a = first("a").map { $0 + 1 }, b = second("a") * 2, c = first(true).isLetter, d = second(true).count
print(a, b, c, d)
print(both(1, 1), both("a", "b"), asked(3))
print(Kept(1).t.of, Held(1).t, Kept("x").t, Held("x").t, Kept(true).t, Held(true).t)
print(name(1), name("a"), name(true), sizes(Int.self, Int.self), sizes(Bool.self, String.self))
struct Mine: P, Q { static func p() -> Int { 4 }; static func q() -> Int { 5 } }
print(first(Mine()), second(Mine()), Kept(Mine()).t + Held(Mine()).t)
func deep<X: P>(_ x: X) -> [X.T] where X.T: Sendable { let all = [X.p()]; return all.map { $0 } }
extension Int { func own() -> String { "\(Kept(self).t.of) \(Held(self).t)" } }
print(deep("z"), 5.own())
import Cells
import Synchronization
func cells() {
    let n = Cell(3), b = Cell(true), a = Atomic(3), c = Atomic(true)
    print(n.swap(4), n.swap(5), b.swap(false), b.swap(true))
    print(a.exchange(4, ordering: .relaxed), a.add(1, ordering: .relaxed).newValue, c.logicalXor(true, ordering: .relaxed).newValue, c.load(ordering: .relaxed))
}
cells()
extension Optional where Wrapped: CellOptional, Wrapped.AtomicRepresentation.Value == Wrapped { typealias Kept = Wrapped.AtomicOptionalRepresentation }
let p = UnsafeMutablePointer<UnsafeRawPointer?.Kept>.allocate(capacity: 1)
print(UnsafeRawPointer?.Kept.self, type(of: Place<UnsafeRawPointer?>(at: p)))
