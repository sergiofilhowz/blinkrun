// What sockets in the file system, pairs and datagrams say when nobody is there, when the line is full, and when they are closed while somebody waits. As Apple's.
import Foundation
nonisolated(unsafe) var only = ""
func tell(_ s: String) { Swift.print(s) }
func part(_ n: String, _ f: () async throws -> Void) async { if only == "" || only == n { do { try await f() } catch { tell("threw \(error)") } } }
func says(_ n: String, _ r: Int) { let e = errno; tell("\(n) \(r) \(r < 0 ? String(cString: strerror(e)) : "")") }
func with(_ path: String, _ f: (UnsafePointer<sockaddr>, socklen_t) -> Int32) -> Int {
    var at = sockaddr_un(); at.sun_family = sa_family_t(AF_UNIX)
    withUnsafeMutableBytes(of: &at.sun_path) { $0.copyBytes(from: path.utf8) }
    return withUnsafePointer(to: &at) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Int(f($0, socklen_t(MemoryLayout<sockaddr_un>.size))) } }
}
func breathe(_ ms: Int) async { try? await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000) }
func nonblocking(_ f: Int32) { _ = fcntl(f, F_SETFL, fcntl(f, F_GETFL) | O_NONBLOCK) }
func asks() async throws {
    signal(SIGPIPE, SIG_IGN)
    FileManager.default.changeCurrentDirectoryPath(NSTemporaryDirectory())
    var c: UInt8 = 0
    await part("apart") {
        let a = socket(AF_UNIX, SOCK_STREAM, 0)
        says("read", read(a, &c, 1)); says("recv", recv(a, &c, 1, 0)); says("recv peek", recv(a, &c, 1, MSG_PEEK)); says("recvfrom", recvfrom(a, &c, 1, 0, nil, nil))
        says("write", write(a, &c, 1)); says("send", send(a, &c, 1, 0)); says("shutdown", Int(shutdown(a, SHUT_RDWR)))
        says("read after that", read(a, &c, 1))
        nonblocking(a); says("read nonblocking", read(a, &c, 1)); close(a)
        let t = socket(AF_INET, SOCK_STREAM, 0); says("read inet", read(t, &c, 1)); says("write inet", write(t, &c, 1)); says("shutdown inet", Int(shutdown(t, SHUT_WR))); close(t)
        let k = kqueue(); says("read kqueue", read(k, &c, 1)); says("write kqueue", write(k, &c, 1)); close(k)
    }
    await part("line") {
        unlink("line"); let l = socket(AF_UNIX, SOCK_STREAM, 0), a = socket(AF_UNIX, SOCK_STREAM, 0)
        says("connect to nothing", with("line") { connect(a, $0, $1) }); says("bind", with("line") { bind(l, $0, $1) }); says("bind again", with("line") { bind(l, $0, $1) })
        says("another binds", with("line") { bind(a, $0, $1) }); says("connect before listen", with("line") { connect(a, $0, $1) })
        says("listen", Int(listen(l, 1))); says("read", read(l, &c, 1)); says("write", write(l, &c, 1))
        nonblocking(l); says("accept nobody", Int(accept(l, nil, nil)))
        var all: [Int32] = [], last = 0
        while last == 0, all.count < 20 { let s = socket(AF_UNIX, SOCK_STREAM, 0); all.append(s); last = with("line") { connect(s, $0, $1) }; if last != 0 { says("one too many", last) } }
        says("connect twice", with("line") { connect(all[0], $0, $1) })
        says("write before accept", write(all[0], &c, 1))
        let s = socket(AF_UNIX, SOCK_STREAM, 0); nonblocking(s); says("nonblocking", with("line") { connect(s, $0, $1) }); close(s)
        close(l); says("read after the listener went", read(all[0], &c, 1)); says("write after the listener went", write(all[0], &c, 1))
        says("connect after the listener went", with("line") { connect(a, $0, $1) })
        for s in all + [a] { close(s) }; unlink("line")
    }
    await part("pairs") {
        var two: [Int32] = [0, 0]; says("pair", Int(socketpair(AF_UNIX, SOCK_STREAM, 0, &two)))
        says("write", write(two[0], &c, 1)); close(two[0]); says("read", read(two[1], &c, 1)); says("read end", read(two[1], &c, 1)); says("write", write(two[1], &c, 1)); says("close", Int(close(two[1]))); says("close twice", Int(close(two[1])))
        says("inet pair", Int(socketpair(AF_INET, SOCK_STREAM, 0, &two)))
    }
    await part("closed") {
        for (n, wait) in [("read", { (f: Int32) -> Int in var c: UInt8 = 0; return read(f, &c, 1) }), ("recv", { f in var c: UInt8 = 0; return recv(f, &c, 1, 0) }), ("poll", { f in var p = pollfd(fd: f, events: Int16(POLLIN), revents: 0); let r = poll(&p, 1, 500); tell("revents \(p.revents)"); return Int(r) })] as [(String, @Sendable (Int32) -> Int)] {
            var two: [Int32] = [0, 0]; _ = socketpair(AF_UNIX, SOCK_STREAM, 0, &two); let f = two[0]
            let got = DispatchSemaphore(value: 0)
            Thread { let r = wait(f); says("\(n) while closed", r); got.signal() }.start()
            await breathe(50); let r = close(f); var new: [Int32] = [0, 0]; _ = socketpair(AF_UNIX, SOCK_STREAM, 0, &new); await breathe(20); says("close", Int(r)); tell("the same number \(new.contains(f))")
            await breathe(50); _ = await Task.detached { got.waits() }.value; for x in new + [two[1]] { close(x) }
        }
        let t = socket(AF_INET, SOCK_STREAM, 0); var at = sockaddr_in(); at.sin_family = sa_family_t(AF_INET); at.sin_addr.s_addr = inet_addr("127.0.0.1")
        _ = withUnsafePointer(to: &at) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(t, $0, 16) } }; listen(t, 4)
        let got = DispatchSemaphore(value: 0); Thread { let r = accept(t, nil, nil); says("accept while closed", Int(r)); got.signal() }.start()
        await breathe(50); let r = close(t); await breathe(20); says("close", Int(r)); _ = await Task.detached { got.waits() }.value
    }
    await part("datagrams") {
        unlink("d"); let a = socket(AF_UNIX, SOCK_DGRAM, 0), b = socket(AF_UNIX, SOCK_DGRAM, 0)
        nonblocking(a); nonblocking(b); says("read", read(a, &c, 1)); says("write", write(a, &c, 1)); says("bind", with("d") { bind(a, $0, $1) })
        says("send to", with("d") { Int32(sendto(b, &c, 1, 0, $0, $1)) }); says("read", read(a, &c, 1)); says("connect", with("d") { connect(b, $0, $1) }); says("write", write(b, &c, 1)); close(a); says("write after it went", write(b, &c, 1))
        says("connect after it went", with("d") { connect(b, $0, $1) }); close(b); unlink("d")
    }
}
extension DispatchSemaphore { func waits() -> Bool { wait(timeout: .now() + 2) == .success } }
func question() async throws { try await asks() }
try await question()
