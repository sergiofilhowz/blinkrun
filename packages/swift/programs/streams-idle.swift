import Foundation
// A pair of streams of which nobody writes into the one costs nothing and holds up nobody, on a queue or on a run loop, and says only once
// that there is room.
final class Ear: NSObject, StreamDelegate {
    let name: String
    init(_ n: String) { name = n }
    func stream(_ s: Stream, handle e: Stream.Event) {
        print(name, s is InputStream ? "in" : "out", e.rawValue)
        if e == .hasBytesAvailable { var b = [UInt8](repeating: 0, count: 3); let k = (s as! InputStream).read(&b, maxLength: 3); print("read", b[..<k]) }
    }
}
func pair() -> (InputStream, OutputStream) { var i: InputStream?, o: OutputStream?; Stream.getBoundStreams(withBufferSize: 4, inputStream: &i, outputStream: &o); return (i!, o!) }
func cpu() -> Double { Double(clock()) / Double(CLOCKS_PER_SEC) }

let (i, o) = pair(), one = Ear("queue"), t0 = Date(), c0 = cpu()
CFReadStreamSetDispatchQueue(i, DispatchQueue(label: "idle"))
i.delegate = one
i.open()
usleep(200_000)
print("went on", Date().timeIntervalSince(t0) < 5, cpu() - c0 < 0.1)

let (j, p) = pair(), two = Ear("loop")
for s in [j, p] as [Stream] { s.delegate = two; s.schedule(in: .main, forMode: .default); s.open() }
RunLoop.main.run(until: Date() + 0.1)
let c = cpu()
RunLoop.main.run(until: Date() + 0.3)
print("rests", cpu() - c < 0.1)
print(p.write([1, 2, 3, 4, 5], maxLength: 5))
RunLoop.main.run(until: Date() + 0.1)
p.close()
RunLoop.main.run(until: Date() + 0.1)

// Work of the library alone, one piece after another on one queue: the others have their turn all the same.
let busy = DispatchQueue(label: "busy"), pipe = Pipe(), lock = NSLock()
nonisolated(unsafe) var over = false
busy.async { @Sendable func again() { if !lock.withLock({ over }) { busy.async(execute: again) } }; again() }
DispatchQueue.global().asyncAfter(deadline: .now() + 0.05) { pipe.fileHandleForWriting.write(Data("through".utf8)) }
print(String(decoding: pipe.fileHandleForReading.availableData, as: UTF8.self))
lock.withLock { over = true }
