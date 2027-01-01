// What was wrong once: each of these as a Mac answers it.
import Foundation
do {
    struct N { var n = 1 }; let p = UnsafeMutablePointer<N>.allocate(capacity: 1); p.initialize(to: N()); let all = [p]; all.last?.pointee.n = 5; print(p.pointee.n); all.first?.pointee.n += 2; print(p.pointee.n)
}
do {
    class K { var n = 1 }; let ks = [K()]; ks.first?.n += 2; ks.last?.n = ks[0].n * 2; print(ks[0].n)
}
do {
    var a: String? = "a", b: String? = "b"; print(strcmp(a, b) < 0, strcmp(a ?? "", b ?? "") < 0)
}
do {
    struct B { let p = UnsafeMutablePointer<(Int, Int)>.allocate(capacity: 2); var q: UnsafeMutablePointer<(Int, Int)> { p }; func f() -> UnsafeMutablePointer<(Int, Int)> { p } }; let b = B(); b.p[0] = (1, 2); b.q.pointee.1 = 7; b.q[1] = (3, 4); b.q[1].0 += 1; b.f().pointee.0 = 9; b.f()[0].1 -= 1; print(b.p[0], b.p[1])
}
do {
    let all = [[1, 2, 3]]; all[0].withUnsafeBufferPointer { print($0.count) }; var m = [3, 2, 1]; m.withUnsafeMutableBufferPointer { $0[0] = 9; $0.sort(); $0.swapAt(0, 1); $0[$0.count - 1] += 1 }; print(m)
}
do {
    struct R { var v: [Int] { get { [1] } nonmutating set { print("set", newValue) } } }; let r = R(); r.v[0] = 5; r.v.append(2); [r].last?.v[0] += 3; [r].last!.v = []
}
do {
    struct R { var n: Int { get { 1 } nonmutating set { print("set", newValue) } } }; struct H { var r: R { print("get"); return R() } }; H().r.n = 2; let h = H(); h.r.n += 1; var o: H? = h; o?.r.n = 4; o = nil; o?.r.n = 5
}
do {
    var d = Data([1, 2, 3]); d.withUnsafeMutableBytes { $0[0] = 7; $0.bindMemory(to: UInt8.self)[1] = 8; $0.baseAddress!.assumingMemoryBound(to: UInt8.self).pointee += 1 }; print(Array(d))
}
