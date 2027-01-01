// with Server
// Streams to another computer at their ends: what nobody reads, who writes to one that has gone, one of the two closed or opened alone,
// taken from the run loop and given back. The Mac's output.
let names: [UInt: String] = [1: "open", 2: "bytes", 4: "space", 8: "error", 16: "end"]
/// Notes what each stream says; events of space and bytes that repeat count once.
final class Ear: NSObject, StreamDelegate, @unchecked Sendable {
    var said: [String: [String]] = [:], got: [UInt8] = [], toSend: [UInt8] = [], reads = true
    var onEnd: () -> Void = {}
    func note(_ s: Stream, _ what: String) { let k = s is InputStream ? "in" : "out"; if said[k]?.last != what { said[k, default: []].append(what) } }
    func stream(_ s: Stream, handle e: Stream.Event) {
        note(s, names[e.rawValue] ?? "\(e.rawValue)")
        if let i = s as? InputStream, e == .hasBytesAvailable, reads { var b = [UInt8](repeating: 0, count: 65536); let n = i.read(&b, maxLength: b.count); if n > 0 { got += b[..<n] } else { note(s, "read \(n)") } }
        if let o = s as? OutputStream, e == .hasSpaceAvailable, !toSend.isEmpty { let n = o.write(toSend, maxLength: toSend.count); if n > 0 { toSend.removeFirst(n) } else { note(s, "wrote \(n)") } }
        if e == .endEncountered || e == .errorOccurred { onEnd() }
    }
}
func pair(_ host: String, _ port: UInt16) -> (InputStream, OutputStream) { var i: InputStream?, o: OutputStream?; Stream.getStreamsToHost(withName: host, port: Int(port), inputStream: &i, outputStream: &o); return (i!, o!) }
func loop(_ seconds: Double = 3, until done: () -> Bool) { let t = Date() + seconds; while !done(), Date() < t { RunLoop.current.run(mode: .default, before: Date() + 0.01) } }
func short(_ s: Stream) -> String { s.streamError.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "nil" }
/// Says back what it hears until "bye", and how the other side ended
let heard = DispatchSemaphore(value: 0)
nonisolated(unsafe) var lastSeen = ""
let echoes = Server { p, k in
    while p.more() { let t = p.had; p.had = []; p.send(t); if t.suffix(3) == Array("bye".utf8) { return } }
    lastSeen = "ended"; heard.signal(); p.send("late")
}
let resets = Server { p, _ in _ = p.more(); var l = linger(l_onoff: 1, l_linger: 0); setsockopt(p.file, SOL_SOCKET, SO_LINGER, &l, socklen_t(MemoryLayout<linger>.size)) }

/// Sends, and ends at once
let speaks = Server { p, _ in p.send("all") }
let quiet = Server { p, k in _ = p.more(); Thread.sleep(forTimeInterval: 0.3) }
func ends() {
    // Nobody reads what came, nor that it ended
    var (i, o) = pair("127.0.0.1", speaks.port), ear = Ear(); ear.reads = false
    for s in [i, o] { s.delegate = ear; s.schedule(in: .current, forMode: .default); s.open() }
    loop(0.5) { false }; print("unread", ear.said["in"] ?? [], ear.said["out"] ?? [], i.streamStatus.rawValue, i.hasBytesAvailable)
    var b = [UInt8](repeating: 0, count: 10); print(i.read(&b, maxLength: 2), i.hasBytesAvailable, i.streamStatus.rawValue, i.read(&b, maxLength: 10), i.hasBytesAvailable, i.streamStatus.rawValue); loop(0.2) { false }
    print(ear.said["in"]!, i.streamStatus.rawValue, i.read(&b, maxLength: 10), i.streamStatus.rawValue, i.hasBytesAvailable); loop(0.2) { false }; print(ear.said["in"]!, ear.said["out"]!)
    // Written to who has ended: the first goes, and then it says so
    var first = o.write([1, 2], maxLength: 2); loop(0.2) { false }; print("after the end", first, o.streamStatus.rawValue, short(o), o.hasSpaceAvailable); first = o.write([3], maxLength: 1); print(first, o.streamStatus.rawValue, short(o), i.streamStatus.rawValue, short(i)); loop(0.2) { false }; print(ear.said["in"]!, ear.said["out"]!)
    i.close(); o.close(); print(i.streamStatus.rawValue, o.streamStatus.rawValue)
    // What it answers is thrown away by one that is closed for reading only
    (i, o) = pair("127.0.0.1", echoes.port); ear = Ear(); for s in [i, o] { s.delegate = ear; s.schedule(in: .current, forMode: .default); s.open() }
    ear.toSend = Array("one".utf8); loop(1) { !ear.got.isEmpty }; i.close(); while heard.wait(timeout: .now()) == .success {}; lastSeen = ""
    print("left", String(decoding: ear.got, as: UTF8.self), o.streamStatus.rawValue, o.write(Array("two".utf8), maxLength: 3)); loop(0.2) { false }; print(lastSeen, o.write(Array("three".utf8), maxLength: 5), o.streamStatus.rawValue, short(o)); o.close(); print(heard.wait(timeout: .now() + 1) == .success, lastSeen)
    // Closed for writing: the other side doesn't hear of it until both are
    (i, o) = pair("127.0.0.1", echoes.port); i.open(); o.open(); while heard.wait(timeout: .now()) == .success {}; print(o.write(Array("four".utf8), maxLength: 4)); lastSeen = ""; o.close(); print(i.read(&b, maxLength: 10), heard.wait(timeout: .now() + 0.3) == .success); i.close(); print(heard.wait(timeout: .now() + 1) == .success, lastSeen, i.streamStatus.rawValue)
    // Thrown away, with nobody at a run loop
    (i, o) = pair("127.0.0.1", resets.port); i.open(); o.open(); print("thrown", o.write([1], maxLength: 1)); Thread.sleep(forTimeInterval: 0.3); print(i.streamStatus.rawValue, i.hasBytesAvailable, i.read(&b, maxLength: 1), i.streamStatus.rawValue, short(i)); print(o.write([1], maxLength: 1), o.streamStatus.rawValue, short(o), i.streamStatus.rawValue, short(i)); i.close(); o.close()
    // Only one of them is opened, heard by a run loop; then the other
    (i, o) = pair("127.0.0.1", quiet.port); ear = Ear(); o.delegate = ear; o.schedule(in: .current, forMode: .default); o.open(); loop(0.2) { false }; print("alone", ear.said, i.streamStatus.rawValue, o.streamStatus.rawValue)
    i.delegate = ear; i.schedule(in: .current, forMode: .default); i.open(); print(i.streamStatus.rawValue); loop(0.1) { false }; print(ear.said["in"] ?? []); print(o.write([1], maxLength: 1)); loop(1) { ear.said["in"]?.last == "end" }; print(ear.said["in"] ?? []); i.close(); o.close()
    // Taken from the loop and given back: what it says again
    (i, o) = pair("127.0.0.1", echoes.port); ear = Ear(); i.open(); o.open(); Thread.sleep(forTimeInterval: 0.2); print("late", i.streamStatus.rawValue, o.streamStatus.rawValue); for s in [i, o] { s.delegate = ear; s.schedule(in: .current, forMode: .default) }; loop(0.2) { false }; print(ear.said["in"] ?? [], ear.said["out"] ?? [])
    ear.said = [:]; for s in [i, o] { s.remove(from: .current, forMode: .default) }; print(o.write(Array("x bye".utf8), maxLength: 5)); loop(0.2) { false }; print(ear.said); for s in [i, o] { s.schedule(in: .current, forMode: .default) }; loop(0.5) { ear.said["in"]?.last == "end" }; print(ear.said["in"] ?? [], ear.said["out"] ?? [], String(decoding: ear.got, as: UTF8.self)); i.close(); o.close()
}
ends()
