// What a stream tells its delegate, and how often: two ends that know each other, data, files, scheduled late. The Mac's output.
import Foundation
final class Ear: NSObject, StreamDelegate {
    let name: String, acts: (Ear, Stream, Stream.Event) -> Void
    var all: [UInt] = []
    init(_ n: String, _ a: @escaping (Ear, Stream, Stream.Event) -> Void = { _, _, _ in }) { name = n; acts = a }
    func stream(_ s: Stream, handle e: Stream.Event) { all.append(e.rawValue); if all.count < 50 { acts(self, s, e) } }
    func show(_ t: String) { print(name, t, all.count > 12 ? "many" : "\(all)"); all = [] }
}
func go(_ s: Double = 0.1) { let end = Date() + s; while Date() < end { if !RunLoop.current.run(mode: .default, before: end) { usleep(1000) } } }
func listen(_ s: Stream, _ e: Ear) { s.delegate = e; s.schedule(in: .current, forMode: .default); s.open() }
func pair(_ n: Int) -> (InputStream, OutputStream) { var i: InputStream?, o: OutputStream?; Stream.getBoundStreams(withBufferSize: n, inputStream: &i, outputStream: &o); return (i!, o!) }
func part1() throws {
    print("-- nobody writes, nobody reads")
    let (i, o) = pair(4), a = Ear("in"), b = Ear("out")
    listen(i, a); listen(o, b); go(); a.show("open"); b.show("open")
    print(o.write([1, 2], maxLength: 2)); go(); a.show("2 written"); b.show("2 written")
    print(o.write([3], maxLength: 1)); go(); a.show("1 more"); b.show("1 more")
    print(o.write([4, 5, 6], maxLength: 3), o.hasSpaceAvailable); go(); a.show("full"); b.show("full")
    var r = [UInt8](repeating: 0, count: 8)
    print(i.read(&r, maxLength: 1)); go(); a.show("1 read"); b.show("1 read")
    print(i.read(&r, maxLength: 8), i.hasBytesAvailable); go(); a.show("all read"); b.show("all read")
    print(o.write([7], maxLength: 1)); go(); a.show("written again"); b.show("written again")
    o.close(); go(); a.show("out closed"); b.show("out closed"); print(i.streamStatus.rawValue, o.streamStatus.rawValue)
    print(i.read(&r, maxLength: 8)); go(); a.show("rest read"); print(i.streamStatus.rawValue)
    print(i.read(&r, maxLength: 8)); go(); a.show("read at the end"); print(i.streamStatus.rawValue)
    i.close(); go(); a.show("closed")
}

func part2() throws {
    print("-- one byte for each event")
    let (i, o) = pair(4)
    let a = Ear("in") { _, s, e in if e == .hasBytesAvailable { var r = [UInt8](repeating: 0, count: 1); _ = (s as! InputStream).read(&r, maxLength: 1) } }
    let b = Ear("out") { me, s, e in if e == .hasSpaceAvailable, me.all.count < 6 { _ = (s as! OutputStream).write([1], maxLength: 1) } }
    listen(i, a); listen(o, b); go(); a.show("went"); b.show("went")
    o.close(); go(); a.show("closed"); b.show("closed"); i.close()
}

func part3() throws {
    print("-- the reader goes first")
    let (i, o) = pair(4), a = Ear("in"), b = Ear("out")
    listen(i, a); listen(o, b); go(); a.show("open"); b.show("open")
    i.close(); go(); a.show("in closed"); b.show("in closed"); print(o.streamStatus.rawValue, o.hasSpaceAvailable)
    print(o.write([1], maxLength: 1), o.streamStatus.rawValue, o.streamError.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "nil"); go(); b.show("written"); o.close()
}

func part4() throws {
    print("-- bytes and files")
    let a = Ear("data"), d = InputStream(data: Data([1, 2, 3]))
    listen(d, a); go(); a.show("open")
    var r = [UInt8](repeating: 0, count: 8)
    print(d.read(&r, maxLength: 1)); go(); a.show("1 read"); print(d.read(&r, maxLength: 8)); go(); a.show("all read"); print(d.streamStatus.rawValue, d.hasBytesAvailable); print(d.read(&r, maxLength: 8)); go(); a.show("end read"); print(d.streamStatus.rawValue)
    let e = Ear("empty"), f = InputStream(data: Data()); listen(f, e); go(); e.show("open"); print(f.streamStatus.rawValue)
    let g = Ear("memory"), m = OutputStream.toMemory(); listen(m, g); go(); g.show("open"); print(m.write([1, 2], maxLength: 2)); go(); g.show("written"); m.close(); go(); g.show("closed")
    let room = UnsafeMutablePointer<UInt8>.allocate(capacity: 4), h = Ear("buffer"), b = OutputStream(toBuffer: room, capacity: 4)
    listen(b, h); go(); h.show("open"); print(b.write([1, 2], maxLength: 2)); go(); h.show("2"); print(b.write([1, 2], maxLength: 2), b.hasSpaceAvailable, b.streamStatus.rawValue); go(); h.show("full"); print(b.write([1, 2], maxLength: 2), b.streamStatus.rawValue, b.streamError.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "nil"); go(); h.show("over")
    let path = NSTemporaryDirectory() + "rest-\(getpid()).txt"
    try Data([1, 2, 3, 4]).write(to: URL(fileURLWithPath: path))
    let k = Ear("file"), fi = InputStream(fileAtPath: path)!
    listen(fi, k); go(); k.show("open"); print(fi.read(&r, maxLength: 2)); go(); k.show("2 read"); print(fi.read(&r, maxLength: 8)); go(); k.show("all read"); print(fi.read(&r, maxLength: 8)); go(); k.show("end read"); fi.close()
    let l = Ear("to file"), fo = OutputStream(toFileAtPath: path, append: false)!
    listen(fo, l); go(); l.show("open"); print(fo.write([1], maxLength: 1)); go(); l.show("written"); fo.close()
    unlink(path)
}

func part5() throws {
    print("-- scheduled, taken off and scheduled again")
    let (i, o) = pair(4), a = Ear("in")
    i.delegate = a; i.open(); o.open(); _ = o.write([1, 2], maxLength: 2); go(); a.show("not scheduled")
    i.schedule(in: .current, forMode: .default); go(); a.show("scheduled")
    i.remove(from: .current, forMode: .default); go(); _ = o.write([3], maxLength: 1); go(); a.show("taken off")
    i.schedule(in: .current, forMode: .default); go(); a.show("again")
    i.close(); o.close()
}
try part1(); try part2(); try part3(); try part4(); try part5()
