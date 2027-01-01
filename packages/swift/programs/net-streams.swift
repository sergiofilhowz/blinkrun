// with Server Secure
// Streams to another computer: by run loop, by queue, and waiting; what they say of errors; TLS on them.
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
func told(_ e: (any Error)?) -> String { guard let n = e as NSError? else { return "nil" }; return "\(n.domain) \(n.code) \(n.userInfo.keys.sorted())" }
func pair(_ host: String, _ port: UInt16) -> (InputStream, OutputStream) { var i: InputStream?, o: OutputStream?; Stream.getStreamsToHost(withName: host, port: Int(port), inputStream: &i, outputStream: &o); return (i!, o!) }
func loop(_ seconds: Double = 3, until done: () -> Bool) { let t = Date() + seconds; while !done(), Date() < t { RunLoop.current.run(mode: .default, before: Date() + 0.01) } }
/// Says back what it hears until "bye", and how the other side ended
let heard = DispatchSemaphore(value: 0)
nonisolated(unsafe) var lastSeen = ""
let echoes = Server { p, k in
    while p.more() { let t = p.had; p.had = []; p.send(t); if t.suffix(3) == Array("bye".utf8) { return } }
    lastSeen = "ended"; heard.signal(); p.send("late")
}
let resets = Server { p, _ in _ = p.more(); var l = linger(l_onoff: 1, l_linger: 0); setsockopt(p.file, SOL_SOCKET, SO_LINGER, &l, socklen_t(MemoryLayout<linger>.size)) }

func byLoop() {
    let (i, o) = pair("127.0.0.1", echoes.port), ear = Ear()
    print("loop", i.streamStatus.rawValue, o.streamStatus.rawValue, i.hasBytesAvailable, o.hasSpaceAvailable, i.streamError == nil, i.property(forKey: .init("kCFStreamPropertySocketRemotePortNumber")) as? Int == Int(echoes.port), i.property(forKey: .init("kCFStreamPropertySocketRemoteHostName")) as Any, i.property(forKey: .socketSecurityLevelKey) as Any)
    for s in [i, o] { s.delegate = ear; s.schedule(in: .current, forMode: .default); s.open() }
    print(i.streamStatus.rawValue, o.streamStatus.rawValue)
    ear.toSend = Array("hello bye".utf8)
    var ended = false; ear.onEnd = { ended = true }
    loop { ended }
    print(String(decoding: ear.got, as: UTF8.self), ear.said["in"]!, ear.said["out"]!.prefix(2), i.streamStatus.rawValue, o.streamStatus.rawValue, i.hasBytesAvailable)
    print((i.property(forKey: .init("kCFStreamPropertySocketNativeHandle")) as? Data)?.count as Any)
    i.close(); o.close(); print(i.streamStatus.rawValue, o.streamStatus.rawValue, i.read(&ear.got, maxLength: 3), o.write([1], maxLength: 1))
}
func big() {
    let (i, o) = pair("127.0.0.1", echoes.port), ear = Ear()
    for s in [i, o] { s.delegate = ear; s.schedule(in: .current, forMode: .default); s.open() }
    let all = (0..<1_000_000).map { UInt8(truncatingIfNeeded: $0 &* 31) }; ear.toSend = all
    loop(10) { ear.got.count == all.count }; print("big", ear.got == all, ear.toSend.count); i.close(); o.close()
}
func waiting() {
    let (i, o) = pair("localhost", echoes.port); i.open(); o.open()
    print("waiting", o.write(Array("abc".utf8), maxLength: 3)); var b = [UInt8](repeating: 0, count: 10)
    print(i.read(&b, maxLength: 10), b[0], i.streamStatus.rawValue, o.streamStatus.rawValue); print(o.write(Array("bye".utf8), maxLength: 3), i.read(&b, maxLength: 10), i.read(&b, maxLength: 10), i.streamStatus.rawValue, i.read(&b, maxLength: 10))
    i.close(); o.close()
}
func halves() {
    let (i, o) = pair("127.0.0.1", echoes.port); i.open(); o.open(); var b = [UInt8](repeating: 0, count: 10)
    print("half", o.write(Array("abc".utf8), maxLength: 3), i.read(&b, maxLength: 10)); while heard.wait(timeout: .now()) == .success {}; lastSeen = ""
    o.close(); print(heard.wait(timeout: .now() + 0.5) == .success, lastSeen, i.streamStatus.rawValue); if lastSeen != "" { print(i.read(&b, maxLength: 10), String(decoding: b[..<4], as: UTF8.self)) }; i.close()
    let (j, p) = pair("127.0.0.1", echoes.port); j.open(); print(j.streamStatus.rawValue >= 1, p.streamStatus.rawValue); p.open(); print(p.write(Array("xy".utf8), maxLength: 2)); j.close(); print(p.write(Array("z".utf8), maxLength: 1), p.streamStatus.rawValue, told(p.streamError)); p.close()
}
func wrongs() {
    let free = Server { _, _ in }; close(free.file)
    for (name, host, port) in [("refused", "127.0.0.1", free.port), ("unknown", "nowhere.invalid", 80), ("reset", "127.0.0.1", resets.port)] {
        let (i, o) = pair(host, port), ear = Ear(); var n = 0; ear.onEnd = { n += 1 }; ear.toSend = [1, 2, 3]
        for s in [i, o] { s.delegate = ear; s.schedule(in: .current, forMode: .default); s.open() }
        loop(4) { n == 2 }; loop(0.1) { false }
        print(name, n, ear.said["in"] ?? [], ear.said["out"] ?? [], i.streamStatus.rawValue, o.streamStatus.rawValue, told(i.streamError), told(o.streamError)); var b: [UInt8] = [0]; print(i.read(&b, maxLength: 1), o.write(b, maxLength: 1)); i.close(); o.close(); print(i.streamStatus.rawValue, told(i.streamError))
    }
    let (i, o) = pair("127.0.0.1", free.port); i.open(); o.open(); var b: [UInt8] = [0]; print("waited", i.read(&b, maxLength: 1), i.streamStatus.rawValue, told(i.streamError), o.write(b, maxLength: 1), o.streamStatus.rawValue)
}
func byQueue() {
    var r: Unmanaged<CFReadStream>?, w: Unmanaged<CFWriteStream>?
    CFStreamCreatePairWithSocketToHost(nil, "127.0.0.1" as CFString, UInt32(echoes.port), &r, &w)
    let i = r!.takeRetainedValue() as InputStream, o = w!.takeRetainedValue() as OutputStream, ear = Ear(), q = DispatchQueue(label: "streams"), s = DispatchSemaphore(value: 0)
    i.delegate = ear; o.delegate = ear; ear.onEnd = { dispatchPrecondition(condition: .onQueue(q)); s.signal() }; ear.toSend = Array("queued bye".utf8)
    CFReadStreamSetDispatchQueue(i, q); CFWriteStreamSetDispatchQueue(o, q); print("queue", CFReadStreamOpen(i), CFWriteStreamOpen(o), CFReadStreamOpen(i))
    print(s.wait(timeout: .now() + 3) == .success); q.sync { print(String(decoding: ear.got, as: UTF8.self), ear.said["in"]!, CFReadStreamGetStatus(i) == .atEnd, CFReadStreamCopyError(i) == nil) }
    CFReadStreamSetDispatchQueue(i, nil); CFWriteStreamSetDispatchQueue(o, nil); CFReadStreamClose(i); CFWriteStreamClose(o); print(CFReadStreamGetStatus(i) == .closed)
}
let safe = Secured(echoes.port), olds = Secured(echoes.port, .old)
func secure() {
    for (name, port, believes) in [("trusted", safe.port, true), ("trusted 1.2", olds.port, true), ("doubted", safe.port, false)] {
        let (i, o) = pair("localhost", port), ear = Ear(); var ended = false; ear.onEnd = { ended = true }; ear.toSend = Array("secret bye".utf8)
        let level = i.setProperty(StreamSocketSecurityLevel.negotiatedSSL.rawValue, forKey: .socketSecurityLevelKey)
        let rules = believes ? i.setProperty([kCFStreamSSLValidatesCertificateChain as String: false], forKey: .init(kCFStreamPropertySSLSettings as String)) : true
        for s in [i, o] { s.delegate = ear; s.schedule(in: .current, forMode: .default); s.open() }
        loop(4) { ended }; loop(0.1) { false }
        print(name, level, rules, String(decoding: ear.got, as: UTF8.self), ear.said["in"]!, ear.said["out"]!.prefix(2), told(i.streamError), i.streamStatus.rawValue, o.streamStatus.rawValue, o.property(forKey: .socketSecurityLevelKey) as Any)
        if let t = o.property(forKey: .init(kCFStreamPropertySSLPeerTrust as String)) { print(SecTrustGetCertificateCount(t as! SecTrust)) } else { print("no trust") }
        i.close(); o.close()
    }
}
func go() { byLoop(); big(); waiting(); halves(); wrongs(); byQueue(); secure() }
go()
