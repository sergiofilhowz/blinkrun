// Whatever is opened and closed, by hand or by what the library does, nobody closes, reads or writes a file that is somebody else's: pairs of sockets
// that are made as soon as a number is free stay the same ones, with nothing in them, and carry what they are given.
import Foundation
import Network
import CFNetwork

final class Held {
    var pairs: [(Int32, Int32, UInt64, UInt64)] = []
    static func which(_ f: Int32) -> UInt64 { var s = stat(); return fstat(f, &s) == 0 ? UInt64(s.st_ino) : 0 }
    func more(_ n: Int) { for _ in 0..<n { var two: [Int32] = [0, 0]; precondition(socketpair(AF_UNIX, SOCK_STREAM, 0, &two) == 0); pairs.append((two[0], two[1], Held.which(two[0]), Held.which(two[1]))) } }
    /// What is wrong with them, if anything is; then they go.
    func look() -> String {
        var wrong: [String] = []
        for (a, b, x, y) in pairs {
            if Held.which(a) != x || Held.which(b) != y { wrong.append("another file"); continue }
            for (f, g) in [(a, b), (b, a)] {
                var p = pollfd(fd: f, events: Int16(POLLIN), revents: 0), c: UInt8 = 0
                if poll(&p, 1, 0) != 0 { wrong.append("something in it") }
                if write(g, [7], 1) != 1 || read(f, &c, 1) != 1 || c != 7 { wrong.append("carries nothing") }
            }
            if close(a) != 0 || close(b) != 0 { wrong.append("closed before") }
        }
        pairs = []
        return wrong.isEmpty ? "stay" : "\(Set(wrong).sorted()) \(wrong.count)"
    }
}
func breathe(_ ms: Int) async { try? await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000) }
let q = DispatchQueue(label: "q")
func server(_ f: @escaping @Sendable (NWConnection) -> Void) async -> NWListener {
    let l = try! NWListener(using: .tcp, on: .any)
    l.newConnectionHandler = { c in c.start(queue: q); f(c) }
    await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { l.stateUpdateHandler = nil; k.resume() } }; l.start(queue: q) }
    return l
}
/// Answers by the path, of each connection as many as come.
func answers(_ c: NWConnection) {
    c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { d, _, end, e in
        guard let d, !d.isEmpty else { return c.cancel() }
        let t = String(decoding: d, as: UTF8.self)
        if t.contains("/drop") { return c.cancel() }
        if t.contains("/slow") { c.send(content: Data("HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\nslow".utf8), completion: .idempotent); return answers(c) }
        c.send(content: Data("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\(t.contains("/last") ? "Connection: close\r\n" : "")\r\nhi".utf8), completion: .contentProcessed { _ in if t.contains("/last") { c.cancel() } })
        if !t.contains("/last") { answers(c) }
    }
}
let times = 12
/// Does it many times, and takes every number that is free as soon as it goes on and once more while things end.
func round(_ name: String, _ body: (Int, Held) async -> Void) async {
    var all = Set<String>()
    for i in 0..<times { let h = Held(); h.more(2); await body(i, h); h.more(4); await breathe(2); h.more(4); await breathe(i % 3); all.insert(h.look()) }
    print(name, all.sorted().joined(separator: ", "))
}
let web = await server(answers), port = web.port!.rawValue
func at(_ p: String, _ s: String = "http") -> URL { URL(string: "\(s)://127.0.0.1:\(port)\(p)")! }
final class Ends: NSObject, URLSessionDataDelegate, URLSessionDownloadDelegate, @unchecked Sendable { func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {} }

await round("requests") { i, h in
    let s = URLSession(configuration: .ephemeral, delegate: i % 2 == 0 ? Ends() : nil, delegateQueue: nil)
    for p in ["/a", "/last", "/drop", "/b"] { _ = try? await s.data(from: at(p)) }
    let slow = s.dataTask(with: at("/slow")); slow.resume(); await breathe(2); slow.cancel(); h.more(1)
    _ = try? await s.download(from: at("/a")); let d = s.downloadTask(with: at("/slow")); d.resume(); await breathe(i % 3); d.cancel { _ in }
    if i % 3 == 0 { s.invalidateAndCancel() } else if i % 3 == 1 { s.finishTasksAndInvalidate() } else { await s.reset() }
}
await round("streams of a session and web sockets") { i, h in
    let s = URLSession(configuration: .ephemeral)
    let t = s.streamTask(withHostName: "127.0.0.1", port: Int(port)); t.resume(); try? await t.write(Data("GET /a HTTP/1.1\r\n\r\n".utf8), timeout: 5); _ = try? await t.readData(ofMinLength: 1, maxLength: 99, timeout: 5)
    if i % 2 == 0 { t.closeWrite(); t.closeRead() } else { t.cancel() }
    let w = s.webSocketTask(with: at("/last", "ws")); w.resume(); h.more(1); _ = try? await w.receive(); w.cancel(with: .goingAway, reason: nil); s.invalidateAndCancel()
}
await round("the old ways") { i, h in
    _ = try? await Task.detached { try Data(contentsOf: at("/a")) }.value
    let c = NSURLConnection(request: URLRequest(url: at("/slow")), delegate: nil, startImmediately: false); c?.cancel(); c?.cancel(); h.more(1)
    var r: InputStream?, w: OutputStream?
    Stream.getStreamsToHost(withName: "127.0.0.1", port: Int(port), inputStream: &r, outputStream: &w)
    r?.open(); w?.open(); _ = w?.write(Array("GET /last HTTP/1.1\r\n\r\n".utf8), maxLength: 22); await breathe(2); r?.close(); h.more(1); w?.close(); r?.close(); w?.close()
}
await round("connections") { i, h in
    for p in ["/a", "/drop", "/last"] {
        let c = NWConnection(host: "127.0.0.1", port: web.port!, using: .tcp); c.start(queue: q); c.send(content: Data("GET \(p) HTTP/1.1\r\n\r\n".utf8), completion: .idempotent)
        await withCheckedContinuation { k in c.receive(minimumIncompleteLength: 1, maximumLength: 999) { _, _, _, _ in k.resume() } }
        let m = c.metadata(definition: NWProtocolTCP.definition) as? NWProtocolTCP.Metadata
        if i % 2 == 0 { c.cancel() } else { c.forceCancel() }; h.more(1); c.cancel(); c.forceCancel(); await breathe(1); h.more(1); _ = m?.availableReceiveBuffer; c.send(content: Data([1]), completion: .idempotent); _ = c.currentPath
    }
    let n = NWConnection(host: "127.0.0.1", port: 9, using: .tcp); n.start(queue: q); await breathe(2); n.cancel()
}
await round("listeners") { i, h in
    let l = await server { c in if i % 2 == 0 { c.cancel() } else { c.forceCancel() } }
    let c = NWConnection(host: "127.0.0.1", port: l.port!, using: .tcp); c.start(queue: q); await breathe(2); l.cancel(); h.more(1); l.cancel(); c.cancel()
    let u = try! NWListener(using: .udp, on: .any); u.newConnectionHandler = { c in c.start(queue: q); c.receiveMessage { d, _, _, _ in c.send(content: d, completion: .idempotent); c.cancel() } }
    await withCheckedContinuation { k in u.stateUpdateHandler = { if $0 == .ready { u.stateUpdateHandler = nil; k.resume() } }; u.start(queue: q) }
    let d = NWConnection(host: "127.0.0.1", port: u.port!, using: .udp); d.start(queue: q); d.send(content: Data([1]), completion: .idempotent); await breathe(2); u.cancel(); h.more(1); d.cancel()
}
await round("files and pipes") { i, h in
    let p = Pipe(); p.fileHandleForReading.readabilityHandler = { _ = $0.availableData }; p.fileHandleForWriting.write(Data([1])); await breathe(1)
    try? p.fileHandleForReading.close(); h.more(1); try? p.fileHandleForReading.close(); p.fileHandleForWriting.closeFile()
    let path = NSTemporaryDirectory() + "numbers-stay-\(getpid())"; FileManager.default.createFile(atPath: path, contents: Data("abc".utf8))
    let f = FileHandle(forReadingAtPath: path)!; _ = f.readDataToEndOfFile(); f.closeFile(); h.more(1); f.closeFile(); _ = try? f.readToEnd()
    let s = InputStream(fileAtPath: path)!, o = OutputStream(toFileAtPath: path, append: true)!; s.open(); o.open(); _ = o.write([1], maxLength: 1); s.close(); o.close(); h.more(1); s.close(); o.close()
    let c = fopen(path, "r")!; _ = fgetc(c); fclose(c); if let d = opendir(NSTemporaryDirectory()) { _ = readdir(d); closedir(d) }; let t = tmpfile(); fputs("x", t); h.more(1); fclose(t); unlink(path)
}
await round("sockets by hand") { i, h in
    let k = kqueue(), a = socket(AF_INET, SOCK_STREAM, 0); var e = kevent(ident: UInt(a), filter: Int16(EVFILT_READ), flags: UInt16(EV_ADD), fflags: 0, data: 0, udata: nil); _ = kevent(k, &e, 1, nil, 0, nil)
    if i % 2 == 0 { close(a); h.more(1); close(k) } else { close(k); h.more(1); close(a) }
    var two: [Int32] = [0, 0]; _ = socketpair(AF_UNIX, SOCK_STREAM, 0, &two); let g = two[0]
    let r = DispatchSource.makeReadSource(fileDescriptor: g, queue: q); r.setEventHandler {}; r.setCancelHandler { close(g) }; r.activate(); await breathe(1); r.cancel(); r.cancel(); close(two[1]); await breathe(1)
    let x = dup(k), y = fcntl(1, F_DUPFD, 3); if x >= 0 { close(x) }; close(y)
}
await round("sockets and streams of CoreFoundation") { i, h in
    let s = CFSocketCreate(nil, PF_INET, SOCK_STREAM, IPPROTO_TCP, 0, nil, nil)!; CFSocketInvalidate(s); h.more(1); CFSocketInvalidate(s)
    var two: [Int32] = [0, 0]; _ = socketpair(AF_UNIX, SOCK_STREAM, 0, &two)
    let n = CFSocketCreateWithNative(nil, two[0], 0, nil, nil)!; CFSocketInvalidate(n); h.more(1); CFSocketInvalidate(n)
    var r: Unmanaged<CFReadStream>?, w: Unmanaged<CFWriteStream>?; CFStreamCreatePairWithSocket(nil, two[1], &r, &w)
    let a = r!.takeRetainedValue(), b = w!.takeRetainedValue(); CFReadStreamSetProperty(a, CFStreamPropertyKey(rawValue: kCFStreamPropertyShouldCloseNativeSocket), kCFBooleanTrue)
    _ = CFReadStreamOpen(a); _ = CFWriteStreamOpen(b); CFReadStreamClose(a); CFWriteStreamClose(b); h.more(1); CFReadStreamClose(a); CFWriteStreamClose(b)
    var i: InputStream?, o: OutputStream?; Stream.getBoundStreams(withBufferSize: 64, inputStream: &i, outputStream: &o); i!.open(); o!.open(); i!.close(); o!.close()
}
await round("services") { i, h in
    let s = NetService(domain: "local.", type: "_stay._tcp.", name: "n\(i)", port: 7); s.publish(); let b = NWBrowser(for: .bonjour(type: "_stay._tcp", domain: nil), using: .tcp); b.start(queue: q); await breathe(4); s.stop(); h.more(1); s.stop(); b.cancel(); b.cancel()
    _ = gethostbyname("localhost"); var all: UnsafeMutablePointer<addrinfo>?; getaddrinfo("localhost", "80", nil, &all); freeaddrinfo(all)
}
/// Who waits for something to read when his file is closed hears that it is, though another has the number by then.
await round("who waits while it is closed") { i, h in
    var two: [Int32] = [0, 0]; _ = socketpair(AF_UNIX, SOCK_STREAM, 0, &two); let f = two[0]
    let got = DispatchSemaphore(value: 0); nonisolated(unsafe) var n = 0, e: Int32 = 0
    Thread { var c: UInt8 = 0; n = read(f, &c, 1); e = errno; got.signal() }.start()
    await breathe(2); close(f); h.more(1)
    let (a, b, _, _) = h.pairs.last!, mine = a == f ? b : a; var c: UInt8 = 9; if a != f && b != f { print("another number") }
    write(mine, &c, 1); await breathe(2); let out = await Task.detached { got.waits() }.value
    if !out || n != -1 || e != EBADF { print("waited", out, n, e) }
    if read(mine == a ? b : a, &c, 1) != 1 { print("took it") }
    close(two[1])
}
extension DispatchSemaphore { func waits() -> Bool { wait(timeout: .now() + 1) == .success } }
func says(_ n: String, _ r: Int) { print(n, r, r < 0 ? String(cString: strerror(errno)) : "") }
/// In the file system: what nobody is connected to, and a line that is full
func named() {
    var c: UInt8 = 0; let a = socket(AF_UNIX, SOCK_STREAM, 0), l = socket(AF_UNIX, SOCK_STREAM, 0)
    says("read", read(a, &c, 1)); says("recv", recv(a, &c, 1, 0)); says("write", write(a, &c, 1))
    var at = sockaddr_un(); at.sun_family = sa_family_t(AF_UNIX); FileManager.default.changeCurrentDirectoryPath(NSTemporaryDirectory()); let path = "stay-\(getpid())"
    withUnsafeMutableBytes(of: &at.sun_path) { $0.copyBytes(from: path.utf8) }
    func with(_ f: (UnsafePointer<sockaddr>, socklen_t) -> Int32) -> Int { withUnsafePointer(to: &at) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Int(f($0, socklen_t(MemoryLayout<sockaddr_un>.size))) } } }
    says("connect to nothing", with { connect(a, $0, $1) }); says("bind", with { bind(l, $0, $1) }); says("connect to one that doesn't listen", with { connect(a, $0, $1) })
    says("listen", Int(listen(l, 1))); says("read of who listens", read(l, &c, 1)); let k = kqueue(); says("read of a kqueue", read(k, &c, 1)); close(k)
    var all: [Int32] = [], last = 0
    while last == 0, all.count < 9 { let s = socket(AF_UNIX, SOCK_STREAM, 0); all.append(s); last = with { connect(s, $0, $1) }; if last != 0 { says("one too many", last) } }
    says("connect twice", with { connect(all[0], $0, $1) }); for s in all + [a, l] { close(s) }; unlink(path)
}
named()
web.cancel()
