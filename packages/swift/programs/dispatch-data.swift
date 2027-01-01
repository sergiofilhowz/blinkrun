// Bytes in pieces, as Dispatch has them.
import Dispatch
import Foundation

func text(_ d: DispatchData) -> String { String(decoding: Array(d), as: UTF8.self) }
func made(_ s: String) -> DispatchData { Array(s.utf8).withUnsafeBytes { DispatchData(bytes: $0) } }
func pieces(_ d: DispatchData) -> [String] { d.regions.map { "\($0.startIndex)..<\($0.endIndex) \(String(decoding: Array($0), as: UTF8.self))" } }
var d = made("hello ")
print(d.count, d.startIndex, d.endIndex, d.isEmpty, DispatchData.empty.count, DispatchData.empty.isEmpty)
d.append(made("world")); d.append(made("")); d.append(made("!"))
print(text(d), d.count, pieces(d))
"and more".utf8CString.withUnsafeBufferPointer { b in b.baseAddress!.withMemoryRebound(to: UInt8.self, capacity: 9) { d.append($0, count: 8) } }
[UInt8(1), 2, 3].withUnsafeBytes { d.append($0) }
[UInt16(0x4142), 0x4344].withUnsafeBufferPointer { d.append($0) }
print(d.count, d.regions.count, d[0], d[11], d[20], d[d.count - 1])
print(d.first!, d.last!, d.index(after: 3), d.index(before: 3), d.firstIndex(of: 119) ?? -1, d.contains(200))
// Copies
var room = [UInt8](repeating: 46, count: 12)
room.withUnsafeMutableBytes { d.copyBytes(to: $0, count: 8) }; print(String(decoding: room, as: UTF8.self))
room.withUnsafeMutableBytes { d.copyBytes(to: $0, from: 4..<14) }; print(String(decoding: room, as: UTF8.self))
room.withUnsafeMutableBufferPointer { b in d.copyBytes(to: b.baseAddress!, count: 3) }; print(String(decoding: room, as: UTF8.self))
room.withUnsafeMutableBufferPointer { b in d.copyBytes(to: b.baseAddress!, from: 6..<9) }; print(String(decoding: room, as: UTF8.self))
print(room.withUnsafeMutableBufferPointer { d.copyBytes(to: $0) }, room.withUnsafeMutableBufferPointer { d.copyBytes(to: $0, from: 1..<4) }, room.withUnsafeMutableBufferPointer { d.copyBytes(to: $0, from: 3..<3) }, String(decoding: room, as: UTF8.self))
var words = [UInt32](repeating: 0, count: 2)
print(words.withUnsafeMutableBufferPointer { d.copyBytes(to: $0) }, words.withUnsafeMutableBufferPointer { d.copyBytes(to: $0, from: 0..<6) }, words)
// Parts
let part = d.subdata(in: 3..<15)
print(text(part), part.count, pieces(part), part[0])
let slice = d[6..<11]
print(slice.startIndex, slice.count, String(decoding: Array(slice), as: UTF8.self))
for at in [0, 5, 6, 11, 12, 25] { let (r, offset) = d.region(location: at); print(at, offset, r.count, r[0]) }
// Whole
d.withUnsafeBytes { (p: UnsafePointer<UInt8>) in print("whole", p[0], p[6], p[11], p[12]) }
print("still", d.regions.count)
d.enumerateBytes { b, at, stop in print("  ", at, b.count, b[0]); if at > 10 { stop = true } }
print(Data(d).count, Data(d.subdata(in: 0..<5)) == Data("hello".utf8), [UInt8](d).count, Array(d.reversed().prefix(3)))
var i = d.makeIterator(), n = 0
while i.next() != nil { n += 1 }
print("went through", n)
// Without a copy
func lent(_ s: String, _ say: String) -> DispatchData {
    let p = UnsafeMutableRawBufferPointer.allocate(byteCount: s.utf8.count, alignment: 1)
    p.copyBytes(from: s.utf8)
    return DispatchData(bytesNoCopy: UnsafeRawBufferPointer(p), deallocator: .custom(nil, { p.deallocate(); print(say) }))
}
do {
    var one = lent("lent", "given back")
    print(text(one), one.count)
    one.append(made(" and kept"))
    let two = one.subdata(in: 1..<6)
    one = made("x")
    print(text(two))
}
usleep(50_000)
let p = malloc(4)!; memset(p, 65, 4)
print(text(DispatchData(bytesNoCopy: UnsafeRawBufferPointer(start: p, count: 4), deallocator: .free)))
var e = DispatchData.empty
e.append(made("first")); print(text(e), e.regions.count, made("a").regions.count, DispatchData.empty.regions.count)
var joined = Data(); joined.append(contentsOf: d.subdata(in: 0..<11)); print(joined.count)
for r in d.regions { joined.append(contentsOf: r) }; print(joined.count)
// Later
let done = DispatchSemaphore(value: 0)
var order: [String] = []
let queue = DispatchQueue(label: "q")
let late = DispatchWorkItem { order.append("late"); done.signal() }, never = DispatchWorkItem { order.append("never") }
queue.asyncAfter(deadline: .now() + .milliseconds(60), execute: late)
queue.asyncAfter(deadline: .now() + .milliseconds(20), execute: never)
queue.asyncAfter(deadline: .now() + .milliseconds(30)) { order.append("closure") }
queue.asyncAfter(wallDeadline: .now() + .milliseconds(40), execute: DispatchWorkItem { order.append("wall") })
never.cancel()
done.wait(); print(order)
