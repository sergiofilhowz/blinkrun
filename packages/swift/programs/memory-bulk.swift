// Memory filled and copied in one piece has what it had one by one, also where the two overlap; what is found in a collection is found at once.
struct Pad { var a: UInt8, b: Int32, c: UInt8 }
final class Obj { nonisolated(unsafe) static var alive = 0; let n: Int; init(_ n: Int) { self.n = n; Obj.alive += 1 }; deinit { Obj.alive -= 1 } }
func sum(_ p: UnsafeMutablePointer<UInt8>, _ n: Int) -> Int { var h = 7; for i in 0..<n { h = (h &* 31 &+ Int(p[i])) & 0xFFFFFF }; return h }

let p = UnsafeMutablePointer<UInt8>.allocate(capacity: 200_000)
var line: [Int] = []
for n in [0, 1, 15, 16, 17, 31, 32, 33, 34, 63, 64, 65, 100, 1000, 32767, 32768, 32769, 65537, 150_001] {
    p.initialize(repeating: 1, count: 200_000)
    (p + 3).initialize(repeating: 9, count: n)
    var nines = 0; for i in 0..<200_000 where p[i] == 9 { nines += 1 }
    line.append(nines); if p[2] != 1 || p[3 + n] != 1 { print("outside", n) }
}
print(line)
let w = UnsafeMutablePointer<Pad>.allocate(capacity: 500)
for n in [5, 33, 500] { w.initialize(repeating: Pad(a: 1, b: -7, c: 3), count: n); print(n, (0..<n).allSatisfy { w[$0].a == 1 && w[$0].b == -7 && w[$0].c == 3 }) }
// Onto itself, forward and back, near and far
for (from, to, n) in [(0, 1, 100), (1, 0, 100), (0, 7, 5000), (7, 0, 5000), (0, 40, 41), (40, 0, 41), (0, 20_000, 60_000), (20_000, 0, 60_000), (5, 5, 10)] {
    for i in 0..<100_000 { p[i] = UInt8(truncatingIfNeeded: i &* 131) }
    (p + to).update(from: p + from, count: n); let a = sum(p, 100_000)
    for i in 0..<100_000 { p[i] = UInt8(truncatingIfNeeded: i &* 131) }
    UnsafeMutableRawPointer(p + to).copyMemory(from: p + from, byteCount: n)
    print(from, to, n, a, a == sum(p, 100_000))
}
// Objects are kept and let go
do {
    let o = UnsafeMutablePointer<Obj>.allocate(capacity: 50), q = UnsafeMutablePointer<Obj>.allocate(capacity: 50)
    o.initialize(repeating: Obj(4), count: 50); print(Obj.alive)
    q.initialize(from: o, count: 50); o.update(repeating: Obj(5), count: 50); print(Obj.alive, q[49].n, o[49].n)
    q.update(from: o, count: 50); print(Obj.alive, q[0].n)
    o.deinitialize(count: 50); q.deinitialize(count: 50); print(Obj.alive)
}
// Out of all kinds of collections
let b = UnsafeMutableRawBufferPointer.allocate(byteCount: 64, alignment: 8)
b.initializeMemory(as: UInt8.self, repeating: 46)
b.copyBytes(from: [1, 2, 3]); b[3...].copyBytes(from: [4, 5, 6][1...]); b[10...].copyBytes(from: "héllo".utf8); b[20...].copyBytes(from: [UInt8]()); b[30...].copyBytes(from: (1...5).map { UInt8($0) }.reversed()); b[40...].copyBytes(from: CollectionOfOne(77)); b[50...].copyBytes(from: repeatElement(8, count: 9))
print(Array(b))
// At once
struct Counted: RandomAccessCollection {
    nonisolated(unsafe) static var steps = 0
    let startIndex = 0, endIndex = 1000
    subscript(i: Int) -> Int { i }
    func index(after i: Int) -> Int { Counted.steps += 1; return i + 1 }
    func index(before i: Int) -> Int { Counted.steps += 1; return i - 1 }
}
let c = Counted()
for (name, f) in [("dropFirst", { c.dropFirst(500).first! }), ("prefix", { c.prefix(500).count }), ("dropLast", { c.dropLast(500).count }), ("suffix", { c.suffix(500).first! }), ("offset", { c.index(3, offsetBy: 400) })] as [(String, () -> Int)] { Counted.steps = 0; print(name, f(), Counted.steps) }
let a = Array(0..<100)
print(a.index(0, offsetBy: 150, limitedBy: 100) as Any, a.index(100, offsetBy: -150, limitedBy: 0) as Any, a.index(0, offsetBy: 5, limitedBy: -3) as Any, a.index(5, offsetBy: -2, limitedBy: 9) as Any, a.index(0, offsetBy: 100, limitedBy: 100) as Any)
print(Array(a.dropFirst(97)), Array(a.dropFirst(200)), Array(a.suffix(2)), Array(a[10..<20].dropFirst(8)), Array(a[10..<20].prefix(2)), Array((0..<10).dropLast(8)), Array(a.reversed().dropFirst(98)))
