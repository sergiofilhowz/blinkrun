// What pointers and runs of memory do with what is in them: put it there, take it away, move it.
final class Seen {
    nonisolated(unsafe) static var alive = 0
    let n: Int
    init(_ n: Int) { self.n = n; Seen.alive += 1 }
    deinit { Seen.alive -= 1 }
}
struct Pair { var a: Int32 = 1; var b: Double = 2 }

func words() {
    let all = UnsafeMutableBufferPointer<Seen>.allocate(capacity: 6)
    defer { all.deallocate() }
    let end = all.initialize(fromContentsOf: [Seen(1), Seen(2), Seen(3)])
    print(end, Seen.alive, all[0].n)
    let more = all[end...].initialize(fromContentsOf: [Seen(4), Seen(5)])
    all.initializeElement(at: more, to: Seen(6))
    print(more, Seen.alive, all.map(\.n))
    all.swapAt(0, 5)
    print(all.map(\.n), all.moveElement(from: 1).n, Seen.alive)
    all.initializeElement(at: 1, to: Seen(20))
    let (rest, at) = all[2..<4].update(from: [Seen(30), Seen(40), Seen(50)])
    var left = rest
    print(at, left.next()!.n, all.map(\.n), Seen.alive)
    let other = UnsafeMutableBufferPointer<Seen>.allocate(capacity: 3)
    print(other.moveInitialize(fromContentsOf: all[3...]), other.map(\.n), Seen.alive)
    print(all[0..<3].moveUpdate(fromContentsOf: other), all[0..<3].map(\.n), Seen.alive)
    other.deallocate()
    all[0..<3].deinitialize()
    print(Seen.alive)
}
words()

func bytes() {
    let raw = UnsafeMutableRawBufferPointer.allocate(byteCount: 32, alignment: 8)
    defer { raw.deallocate() }
    let ints = raw.initializeMemory(as: Int32.self, repeating: 7)
    print(ints.count, ints.reduce(0, +))
    raw[4..<8].copyBytes(from: [1, 0, 0, 0])
    raw[8...].storeBytes(of: 9, toByteOffset: 4, as: Int32.self)
    print(Array(ints))
    let part = raw[4..<12]
    let fixed = UnsafeRawBufferPointer(rebasing: part)
    print(part.startIndex, fixed.startIndex, fixed.count, fixed.load(as: Int32.self), part.load(fromByteOffset: 4, as: Int32.self))
    print(UnsafeMutableRawBufferPointer(rebasing: part).bindMemory(to: Int32.self).map { $0 * 2 })
    let (_, made) = raw.initializeMemory(as: UInt16.self, from: [1, 2, 3])
    print(made.count, Array(made), made.extracting(1...).count)
    raw.withMemoryRebound(to: UInt8.self) { print($0[2], $0.count) }
    let start = raw.baseAddress!
    print((start + 3).alignedUp(for: Int64.self) - start, (start + 13).alignedDown(toMultipleOf: 4) - start)
}
bytes()

var pair = Pair()
withUnsafeMutablePointer(to: &pair) { p in
    p.pointer(to: \.b)!.pointee = 5
    print(p.pointee, UnsafeRawPointer(p.pointer(to: \.b)!) - UnsafeRawPointer(p))
    let b: UnsafePointer<Int32>? = UnsafePointer(p).pointer(to: \.a)
    print(b!.pointee)
}
let fives = [5, 6, 7].withUnsafeBufferPointer { all in
    (all.extracting(1...).first!, UnsafeBufferPointer(rebasing: all[1...]).reduce(0, +))
}
print(fives)
var list = [3, 1, 2]
list.withUnsafeMutableBufferPointer { all in
    all.withContiguousMutableStorageIfAvailable { $0.swapAt(0, 1) }
    print(all.update(fromContentsOf: [8]), all.withContiguousStorageIfAvailable { $0.count } ?? 0)
}
print(list, Void())
