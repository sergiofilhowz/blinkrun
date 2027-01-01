// Views of elements, room that is filled, objects with a tail, and the pieces of memory under them.
var numbers = [1, 2, 3, 4, 5]
func look(_ numbers: [Int]) {
    let s = numbers.span
    print(s.count, s[0], s[4], s.isEmpty, s.indices)
    print(s.extracting(1..<3).count, s.extracting(first: 2)[1], s.extracting(droppingFirst: 3)[0], s.extracting(last: 1)[0], s.extracting(droppingLast: 4).count)
    var total = 0
    for i in s.indices { total += s[i] }
    print(total)
    print(s.bytes.byteCount)
}
look(numbers)
func change(_ all: inout [Int]) {
    var m = all.mutableSpan
    m[0] = 10
    m.swapAt(1, 2)
    print(m.count, m[0], m[1])
}
change(&numbers)
print(numbers)
let made = [String](capacity: 4) { out in
    out.append("a")
    out.append("b")
    out.append("c")
    out.removeLast()
    print(out.count, out.capacity, out.freeCapacity, out.isFull)
}
print(made)
struct Failed: Error {}
do {
    _ = try [String](capacity: 2) { (out) throws(Failed) in
        out.append("x")
        throw Failed()
    }
} catch { print("caught", error) }

final class Tail: ManagedBuffer<Int, String> {
    static func make(_ all: [String]) -> Tail {
        let one = Tail.create(minimumCapacity: all.count) { buffer in all.count } as! Tail
        one.withUnsafeMutablePointerToElements { at in
            for (i, x) in all.enumerated() { (at + i).initialize(to: x) }
        }
        return one
    }
    func read(_ i: Int) -> String { withUnsafeMutablePointerToElements { $0[i] } }
    deinit {
        print("end of", header)
        _ = withUnsafeMutablePointers { h, e in e.deinitialize(count: h.pointee) }
    }
}
do {
    let tail = Tail.make(["one", "two", "three"])
    print(tail.header, tail.read(0), tail.read(2), tail.capacity >= 3, type(of: tail))
    let p = ManagedBufferPointer<Int, String>(unsafeBufferObject: tail)
    p.withUnsafeMutablePointers { h, e in print(h.pointee, e[1]) }
    print(p.header, p.buffer === tail)
}
final class Bare {
    deinit { print("bare ends") }
}
do {
    let p = ManagedBufferPointer<Int32, Double>(bufferClass: Bare.self, minimumCapacity: 3) { object, room in Int32(room(object) >= 3 ? 3 : 0) }
    p.withUnsafeMutablePointerToElements { $0.initialize(repeating: 1.5, count: 3) }
    print(p.header, p.withUnsafeMutablePointerToElements { $0[2] }, p.capacity >= 3, p.buffer is Bare)
}
var room = UnsafeMutableBufferPointer<String>.allocate(capacity: 3)
room.initializeElement(at: 0, to: "p")
room.initializeElement(at: 1, to: "q")
room.initializeElement(at: 2, to: "r")
print(room.moveElement(from: 1))
room.initializeElement(at: 1, to: "s")
room[0...1].reverse()
print(Array(room), Array(room.extracting(1...)))
room.deinitialize()
room.deallocate()
let small: UInt8 = numericCast(200)
print(small)
var text = ""
debugPrint("a", 1, separator: "-", to: &text)
print(text)
var line = [1, 2, 3, 4, 5]
line[0...1] = [9, 8]
line[2...].reverse()
print(line)
line[...1].sort()
line[...] = [1, 1]
print(line)
