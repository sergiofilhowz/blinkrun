import Foundation
struct P: Hashable { enum In: Hashable { case a } }
final class K: Hashable { static func == (a: K, b: K) -> Bool { true }; func hash(into h: inout Hasher) {} }
struct W<T: Hashable> { struct Deep: Hashable {}
  subscript(a x: Double) -> Int { 1 }; subscript(b x: Bool) -> Int { 1 }; subscript(c x: P) -> Int { 1 }; subscript(d x: Int?) -> Int { 1 }
  subscript(e x: [Int]) -> Int { 1 }; subscript(f x: Character) -> Int { 1 }; subscript(g x: UInt8) -> Int { 1 }; subscript(h x: AnyHashable) -> Int { 1 }
  subscript(i x: Date) -> Int { 1 }; subscript(j x: P.In) -> Int { 1 }; subscript(k x: K) -> Int { 1 }; subscript(l x: T) -> Int { 1 }
  subscript(m x: Range<Int>) -> Int { 1 }; subscript(n x: String.Index) -> Int { 1 }; subscript(o x: Substring) -> Int { 1 }; subscript<U: Hashable>(p x: U) -> Int { 1 }
  subscript(q x: Set<Int>) -> Int { 1 }; subscript(s x: ObjectIdentifier) -> Int { 1 }; subscript(t x: UUID) -> Int { 1 }
  subscript(w x: Float, y: Int32) -> Int { 1 }
  subscript(x x: Int...) -> Int { 1 }
  var opt: Int? { nil }
}
print(\W<Int>[a: 1]); print(\W<Int>[b: true]); print(\W<Int>[c: P()]); print(\W<Int>[d: 1]); print(\W<Int>[e: [1]]); print(\W<Int>[f: "a"]); print(\W<Int>[g: 1])
print(\W<Int>[h: 1]); print(\W<Int>[i: Date()]); print(\W<Int>[j: .a]); print(\W<Int>[k: K()]); print(\W<Int>[l: 1]); print(\W<Int>[m: 1..<2]); print(\W<Int>[n: "".startIndex])
print(\W<Int>[o: "a"]); print(\W<Int>[p: 1]); print(\W<Int>[q: [1]]); print(\W<Int>[s: ObjectIdentifier(K())]); print(\W<Int>[t: UUID()]); print(\W<Int>[w: 1, 2])
