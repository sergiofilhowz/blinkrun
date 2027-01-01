import Foundation
@dynamicMemberLookup struct W<T> { var v: T; subscript<U>(dynamicMember p: KeyPath<T, U>) -> U { v[keyPath: p] }; subscript(i: Int, with s: String) -> Int { i } ; subscript(named n: String) -> Int { 1 }; subscript() -> Int { 3 }
  static subscript(s: Int) -> Int { s } }
struct P { var a = 1; var list = [1, 2]; var d = ["a": 1]; var opt: P2? ; lazy var z = 3 }
struct P2 { var k = 2 }
final class O { var n = 1; var p: P = P() ; lazy var late = 2 }
print(\W<String>.count, \[Int][0], \W<String>[1, with: "x"], \W<String>[named: "q"], \W<String>[])
print(\P.a, \P.list[1], \P.d["a"], \P.opt?.k, \P.opt!.k, \P.self, \O.n, \O.p.a, \O.late, \P.list.count, \P.list.first)
print(\Int.self)
