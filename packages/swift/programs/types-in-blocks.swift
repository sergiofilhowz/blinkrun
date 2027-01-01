// What was wrong once: each of these as a Mac answers it.
import Foundation
do {
    do { protocol P { func make() -> Self }; struct S: P { var a = 7; func make() -> S { S(a: 9) } }; let v: any P = S(); print((v.make() as! S).a) }; do { protocol P { }; struct S: P { var a: Double? = 1.5 }; let v: any P = S(); print((v as! S).a as Any) }
}
do {
    struct A { var g = 0 }; func f(_ n: Int) { if n > 0 { struct A { var y = 2; func g() -> A { self } }; print(A().g().y) } else { struct A { var z = 3 }; print(A().z) }; let c = { () -> Int in struct A { var w = 4 }; return A().w }; print(A().g, c(), (0..<1).map { _ in A().g }); func h(_ a: A) -> A { a }; print(h(A()).g) }; f(1); f(0)
}
do {
    func f(_ n: Int) -> String { switch n { case 0: enum K: String { case a = "zero" }; return K.a.rawValue; case 1: enum K: String { case a = "one"; var twice: String { K.a.rawValue + rawValue } }; return K.a.twice; default: typealias K = Int; return "\(K.max)" } }; print(f(0), f(1), f(2))
}
do {
    func f() { struct Node { var n: Int; var next: [Node] = []; static let one = Node(n: 1); struct In { var node: Node } }; func g() -> Node { struct Node2 { var of: Node }; return Node2(of: Node(n: 5, next: [.one])).of }; let i = Node.In(node: g()); print(i.node.n, i.node.next.map(\.n)) }; f()
}
