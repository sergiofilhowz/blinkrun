import Foundation
// Streams of bytes, files and pairs, read by hand and by a run loop.
let path = NSTemporaryDirectory() + "blinkrun-streams.txt", url = URL(fileURLWithPath: path)
try Data("0123456789".utf8).write(to: url)
var room = [UInt8](repeating: 0, count: 64)
func text(_ n: Int) -> String { n < 0 ? "\(n)" : "\(n) " + String(decoding: room[..<n], as: UTF8.self) }
for (name, s) in [("data", InputStream(data: Data("abcdefgh".utf8))), ("file", InputStream(fileAtPath: path)!), ("url", InputStream(url: url)!), ("none", InputStream(fileAtPath: path + ".no")!), ("empty", InputStream(data: Data()))] {
    print(name, s.streamStatus.rawValue, s.hasBytesAvailable, s.read(&room, maxLength: 4), s.streamStatus.rawValue)
    s.open()
    print("  open", s.streamStatus.rawValue, s.hasBytesAvailable, s.streamError.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "nil")
    while true {
        let n = s.read(&room, maxLength: 5)
        print("  read", text(n), s.streamStatus.rawValue, s.hasBytesAvailable, s.property(forKey: .fileCurrentOffsetKey) as? Int ?? -1)
        if n <= 0 { break }
    }
    s.close(); print("  closed", s.streamStatus.rawValue, s.read(&room, maxLength: 1), s.hasBytesAvailable)
}
let seek = InputStream(fileAtPath: path)!; seek.open(); print(seek.setProperty(4, forKey: .fileCurrentOffsetKey), text(seek.read(&room, maxLength: 3)))
print("out")
let m = OutputStream.toMemory(); print(m.streamStatus.rawValue, m.hasSpaceAvailable); m.open(); print(m.streamStatus.rawValue, m.hasSpaceAvailable, m.write([1, 2, 3], maxLength: 3), m.write([4], maxLength: 1), m.streamStatus.rawValue, m.property(forKey: .dataWrittenToMemoryStreamKey) as? Data ?? Data()); m.close(); print(m.streamStatus.rawValue, (m.property(forKey: .dataWrittenToMemoryStreamKey) as? Data)?.count ?? -1, m.write([1], maxLength: 1))
for append in [false, true] { let f = OutputStream(toFileAtPath: path, append: append)!; f.open(); print(f.write(Array("xyz".utf8), maxLength: 3), f.streamStatus.rawValue); f.close(); print(try String(contentsOf: url, encoding: .utf8)) }
let o = OutputStream(url: url, append: false)!; o.open(); print(o.write([65, 66], maxLength: 1)); o.close(); print(try String(contentsOf: url, encoding: .utf8))
let bad = OutputStream(toFileAtPath: "/nowhere/x", append: false)!; bad.open(); print(bad.streamStatus.rawValue, (bad.streamError as NSError?)?.code ?? 0, bad.write([1], maxLength: 1))
var place = [UInt8](repeating: 0, count: 3); let b = OutputStream(toBuffer: &place, capacity: 3); b.open(); print(b.write([7, 8], maxLength: 2), b.hasSpaceAvailable, b.write([9, 10], maxLength: 2), b.hasSpaceAvailable, b.streamStatus.rawValue, b.write([1], maxLength: 1), b.streamStatus.rawValue)
print("a pair")
var i: InputStream?, w: OutputStream?
Stream.getBoundStreams(withBufferSize: 8, inputStream: &i, outputStream: &w)
i!.open(); w!.open(); print(i!.hasBytesAvailable, w!.hasSpaceAvailable, w!.write(Array("hello".utf8), maxLength: 5), i!.hasBytesAvailable, text(i!.read(&room, maxLength: 64)))
print(w!.write(Array("0123456789".utf8), maxLength: 10), w!.hasSpaceAvailable, text(i!.read(&room, maxLength: 64)), i!.hasBytesAvailable); w!.close(); print(i!.read(&room, maxLength: 4), i!.streamStatus.rawValue)
print("events")
final class D: NSObject, StreamDelegate {
    var got = 0
    func stream(_ s: Stream, handle e: Stream.Event) {
        print("  ", e.rawValue, s.streamStatus.rawValue)
        if e == .hasBytesAvailable { let n = (s as! InputStream).read(&room, maxLength: 5); print("   ", text(n)) }
        if e == .hasSpaceAvailable { got += 1; if got < 3 { print("   ", (s as! OutputStream).write([1], maxLength: 1)) } else { s.close(); s.remove(from: .current, forMode: .default) } }
        if e == .endEncountered || e == .errorOccurred { s.close() }
    }
}
let d = D()
for s in [InputStream(data: Data("abcdefgh".utf8)), InputStream(fileAtPath: path + ".no")!, OutputStream.toMemory()] as [Stream] { print(type(of: s) is InputStream.Type || s is InputStream); s.delegate = d; s.schedule(in: .current, forMode: .default); s.open(); RunLoop.current.run(until: Date() + 0.05) }
try FileManager.default.removeItem(at: url)
