// What a type answers for an associated type, without saying it, is a member of it where a value is
protocol P { associatedtype A; associatedtype B = [A]; static func f() -> A }
struct S: P { static func f() -> Int { 1 } }
struct G<T>: P { static func f() -> [T] { [] } }
class C: P { static func f() -> (Int, String) { (1, "a") } }
class D: C {}
enum Holder { struct In: P { static func f() -> Holder { .one }; static let own = A.self }; case one }
struct Count: Sequence, IteratorProtocol { var n = 3; mutating func next() -> Int? { n -= 1; return n < 0 ? nil : n } }
struct Shelf: Collection {
    var all = ["a", "b"]
    var startIndex: Int { 0 }
    var endIndex: Int { all.count }
    func index(after i: Int) -> Int { i + 1 }
    subscript(i: Int) -> String { all[i] }
}
print(S.A.self, S.B.self, G<Int>.A.self, G<Int>.B.self, D.A.self, Holder.In.A.one, Holder.In.own)
print(S.A(7) + 1, S.B(repeating: 2, count: 2), S.A.max, S.A.init("12") ?? 0)
print(Count.Element.self, Count.Iterator.self, Shelf.Element.self, Shelf.Index.self, Shelf.SubSequence.self, Shelf.Indices.self)
print([Int].Element.self, [Int: String].Key.self, [String: Int].Element.self, Range<Int>.Bound.self, String.Element("x"), Set<Int>.Index.self)
print(MemoryLayout<S.A>.size, [S.A](), type(of: S.A.self), [Shelf.Element]().count)
let all = Shelf(); print(all.map { Shelf.Element($0.reversed()) })
extension P { static func named() -> String { "\(A.self) \(Self.A.self) \(Self.B.self)" } }
print(S.named(), G<Bool>.named())
func at<T: P>(_: T.Type) -> Any.Type { T.A.self }
print(at(S.self), at(G<S.A>.self))
