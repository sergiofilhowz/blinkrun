// What a stream tells who schedules it only after it was opened, and what one end of a pair knows of itself after the end. The Mac's output.
import Foundation
final class Ear: NSObject, StreamDelegate {
    let name: String; var all: [UInt] = []
    init(_ n: String) { name = n }
    func stream(_ s: Stream, handle e: Stream.Event) { all.append(e.rawValue) }
    func show(_ t: String) { print(name, t, all.count > 12 ? "many" : "\(all)"); all = [] }
}
func go(_ s: Double = 0.1) { let end = Date() + s; while Date() < end { if !RunLoop.current.run(mode: .default, before: end) { usleep(1000) } } }
func pair(_ n: Int) -> (InputStream, OutputStream) { var i: InputStream?, o: OutputStream?; Stream.getBoundStreams(withBufferSize: n, inputStream: &i, outputStream: &o); return (i!, o!) }
/// Opened, then scheduled at once (`rest` 0) or later; then something is done
func late(_ n: String, _ s: Stream, _ rest: Double, _ act: () -> Void) {
    let e = Ear(n); s.delegate = e; s.open(); if rest > 0 { go(rest) }
    s.schedule(in: .current, forMode: .default); go(); e.show("scheduled \(s.streamStatus.rawValue)"); act(); go(); e.show("acted \(s.streamStatus.rawValue)"); act(); go(); e.show("again \(s.streamStatus.rawValue)"); s.close(); go(); e.show("closed")
}
var room = [UInt8](repeating: 0, count: 8)
func read(_ s: InputStream, _ n: Int) -> () -> Void { { print("read", s.read(&room, maxLength: n)) } }
func write(_ s: OutputStream, _ n: Int) -> () -> Void { { print("wrote", s.write([1, 2, 3, 4], maxLength: n)) } }
func plain() throws {
    let path = NSTemporaryDirectory() + "late-\(getpid()).txt"
    try Data([1, 2, 3, 4]).write(to: URL(fileURLWithPath: path))
    for r in [0, 0.05] {
        print("-- after", r)
        let d = InputStream(data: Data([1, 2, 3])); late("data", d, r, read(d, 2))
        let n = InputStream(data: Data()); late("empty", n, r, read(n, 2))
        let f = InputStream(fileAtPath: path)!; late("file", f, r, read(f, 4))
        let m = OutputStream.toMemory(); late("memory", m, r, write(m, 2))
        let w = OutputStream(toFileAtPath: path + "2", append: false)!; late("to file", w, r, write(w, 2))
        let (i, o) = pair(4); o.open(); late("pair in", i, r, write(o, 1)); o.close()
        let (j, p) = pair(4); j.open(); late("pair out", p, r, write(p, 2)); j.close()
        let (k, q) = pair(4); k.open(); q.open(); _ = q.write([1, 2, 3], maxLength: 3); let e = Ear("pair read late"); k.delegate = e; go(); k.schedule(in: .current, forMode: .default); go(); e.show("scheduled"); read(k, 1)(); go(); e.show("read 1"); read(k, 8)(); go(); e.show("read all"); q.close(); go(); e.show("other closed"); read(k, 8)(); go(); e.show("end \(k.streamStatus.rawValue)"); k.close()
        let none = InputStream(fileAtPath: path + "none")!; late("missing", none, r, read(none, 1))
    }
    unlink(path); unlink(path + "2")
}
func setters() {
    print("-- the delegate comes last")
    let d = InputStream(data: Data([1, 2, 3])), e = Ear("data"); d.schedule(in: .current, forMode: .default); d.open(); go(); d.delegate = e; go(); e.show("delegate"); read(d, 1)(); go(); e.show("read"); d.close()
    let (i, o) = pair(4), a = Ear("in"), b = Ear("out"); i.schedule(in: .current, forMode: .default); o.schedule(in: .current, forMode: .default); i.open(); o.open(); go(); i.delegate = a; o.delegate = b; go(); a.show("delegate"); b.show("delegate"); write(o, 1)(); go(); a.show("written"); b.show("written"); i.close(); o.close()
    print("-- its own delegate"); let s = InputStream(data: Data([1])); print(s.delegate === s, s.delegate == nil); s.delegate = e; print(s.delegate === e); s.delegate = nil; print(s.delegate === s)
}
func ends() {
    print("-- of itself after the end")
    for hears in [false, true] {
        let (i, o) = pair(4), a = Ear("in"); if hears { i.delegate = a; i.schedule(in: .current, forMode: .default) }; i.open(); o.open(); write(o, 2)(); o.close(); go()
        print(hears, i.hasBytesAvailable, i.streamStatus.rawValue); read(i, 8)(); print(i.hasBytesAvailable, i.streamStatus.rawValue); go(); print(i.hasBytesAvailable, i.streamStatus.rawValue)
        read(i, 8)(); print(i.hasBytesAvailable, i.streamStatus.rawValue, i.streamError == nil); go(); print(i.hasBytesAvailable, i.streamStatus.rawValue); read(i, 8)(); print(i.streamStatus.rawValue); go(); a.show("all"); i.close(); print(i.streamStatus.rawValue)
        let (j, p) = pair(4), b = Ear("out"); if hears { p.delegate = b; p.schedule(in: .current, forMode: .default) }; j.open(); p.open(); write(p, 2)(); j.close(); print(p.hasSpaceAvailable, p.streamStatus.rawValue, p.streamError == nil); write(p, 1)(); print(p.hasSpaceAvailable, p.streamStatus.rawValue, p.streamError.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "nil"); go(); b.show("all"); p.close()
        let (k, q) = pair(4); q.open(); write(q, 3)(); print(k.streamStatus.rawValue, q.hasSpaceAvailable, k.hasBytesAvailable); k.open(); print(k.hasBytesAvailable); k.close(); q.close()
    }
}
func queues() {
    print("-- on a queue")
    let q = DispatchQueue(label: "ears"), d = InputStream(data: Data([1, 2, 3])), e = Ear("data"); d.delegate = e; CFReadStreamSetDispatchQueue(d, q); d.open(); usleep(100_000); q.sync { e.show("open") }; read(d, 1)(); usleep(100_000); q.sync { e.show("read") }; d.close()
    let (i, o) = pair(4), a = Ear("in"), b = Ear("out"); i.delegate = a; o.delegate = b; CFReadStreamSetDispatchQueue(i, q); CFWriteStreamSetDispatchQueue(o, q); i.open(); o.open(); usleep(100_000); q.sync { a.show("open"); b.show("open") }
    write(o, 2)(); usleep(100_000); q.sync { a.show("written"); b.show("written") }; read(i, 8)(); usleep(100_000); q.sync { a.show("read"); b.show("read") }; o.close(); usleep(100_000); q.sync { a.show("closed"); b.show("closed") }; read(i, 8)(); usleep(100_000); q.sync { a.show("end") }; i.close()
    let (j, p) = pair(4), c = Ear("in late"); j.open(); p.open(); write(p, 2)(); j.delegate = c; CFReadStreamSetDispatchQueue(j, q); usleep(100_000); q.sync { c.show("queue") }; write(p, 1)(); usleep(100_000); q.sync { c.show("written") }; j.close(); p.close()
}
try plain(); setters(); ends(); queues()
