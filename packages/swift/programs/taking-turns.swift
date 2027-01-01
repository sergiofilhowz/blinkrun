import Foundation
final class Flag: @unchecked Sendable { private let l = NSLock(); private var v = false
    func set() { l.lock(); v = true; l.unlock() }
    func get() -> Bool { l.lock(); defer { l.unlock() }; return v } }
// A thread that never waits, and one that stops it.
let stop = Flag(), done = Flag()
var turns = 0
Thread.detachNewThread { while !stop.get() { turns &+= 1 }; done.set() }
Thread.detachNewThread { var x = 0; for i in 0..<30_000_000 { x &+= i }; if x != 1 { stop.set() } }
let t0 = Date()
while !done.get(), Date().timeIntervalSince(t0) < 10 { Thread.sleep(forTimeInterval: 0.002) }
print(done.get(), turns > 0)
// The main thread turns in a loop until another has counted.
let counted = Flag()
Thread.detachNewThread { var s: [String] = []; for i in 0..<20000 { s.append("\(i)") }; if s.count == 20000 { counted.set() } }
let t1 = Date()
while !counted.get() { if Date().timeIntervalSince(t1) > 10 { break } }
print(counted.get())
// What objects hold is right after many turns.
final class Box { var all: [Int: String] = [:]; var n = 0 }
let sem = DispatchSemaphore(value: 0)
var sums = [Int](repeating: 0, count: 6)
let lock = NSLock()
for t in 0..<6 {
    Thread.detachNewThread {
        let b = Box()
        for i in 0..<30000 { b.all[i % 500] = "\(i)"; b.n += b.all[(i * 7) % 500]?.count ?? 0 }
        lock.lock(); sums[t] = b.n; lock.unlock()
        sem.signal()
    }
}
for _ in 0..<6 { sem.wait() }
print(Set(sums).count, sums[0])
// A static let whose value takes long is made once.
final class Made { nonisolated(unsafe) static var times = 0
    static let one: Int = { times += 1; var x = 0; for i in 0..<20_000_000 { x ^= i }; return x }() }
for _ in 0..<4 { Thread.detachNewThread { let v = Made.one; lock.lock(); sums[0] = v; lock.unlock(); sem.signal() } }
for _ in 0..<4 { sem.wait() }
print(Made.times, sums[0])
// Tasks: an actor isn't entered by two.
actor A { var in1 = 0, worst = 0; func work() { in1 += 1; worst = max(worst, in1); var x = 0; for i in 0..<3_000_000 { x &+= i }; if x > 0 { in1 -= 1 } } }
let a = A()
Task.detached { await withTaskGroup(of: Void.self) { g in for _ in 0..<5 { g.addTask { await a.work() } } }; print(await a.worst); sem.signal() }
sem.wait()
let parsed = Flag(), big = Data(("[" + String(repeating: "{\"a\":[1,2,3],\"b\":\"xyz\"},", count: 60000) + "1]").utf8)
var worst = 0.0, last = Date()
Thread.detachNewThread { let v = try! JSONSerialization.jsonObject(with: big) as! [Any]; if v.count == 60001 { parsed.set() } }
while !parsed.get() { Thread.sleep(forTimeInterval: 0.001); let n = Date(); worst = max(worst, n.timeIntervalSince(last)); last = n }
print(worst < 0.03 ? "short" : "\(worst)")
