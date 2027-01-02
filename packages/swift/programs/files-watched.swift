// What is told of files and folders that are watched, by DispatchSource and by kevent. The numbers that came aren't measured yet.
import Foundation
nonisolated(unsafe) var only = ""
let lock = NSRecursiveLock()
typealias One = Darwin.kevent
func tell(_ s: String) { lock.withLock { print(s) } }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { tell("== \(n)"); do { try await body() } catch { tell("thrown \(error)") } } }
let names: [(UInt, String)] = [(1, "delete"), (2, "write"), (4, "extend"), (8, "attrib"), (16, "link"), (32, "rename"), (64, "revoke"), (128, "none"), (256, "funlock")]
func words(_ n: UInt) -> String { let all = names.filter { n & $0.0 != 0 }.map(\.1), rest = n & ~511; return (all + (rest == 0 ? [] : ["\(rest)"])).joined(separator: "+") }
/// A folder of its own for each case
func fresh(_ n: String) throws -> String { let p = NSTemporaryDirectory() + "watching-\(n)-\(getpid())"; try? FileManager.default.removeItem(atPath: p); try FileManager.default.createDirectory(atPath: p, withIntermediateDirectories: true); return p }
final class Ear: @unchecked Sendable {
    let s: any DispatchSourceFileSystemObject, fd: Int32, q = DispatchQueue(label: "ear"); var all: [UInt] = [], calls = 0, ended = false
    init(_ path: String, _ mask: DispatchSource.FileSystemEvent = .all, how: Int32 = O_EVTONLY) {
        fd = open(path, how); if fd < 0 { tell("not opened \(errno)") }
        s = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: mask, queue: q)
        s.setEventHandler { [self] in calls += 1; all.append(s.data.rawValue) }; s.setCancelHandler { [self] in ended = true; close(fd) }; s.resume()
    }
    /// All that came since, whatever the number of calls
    func heard() async -> String { try? await Task.sleep(for: .milliseconds(20)); return q.sync { let r = all.reduce(0, |); all = []; return r == 0 ? "nothing" : words(r) } }
}
func after(_ n: String, _ e: Ear, _ body: () throws -> Void) async { do { try body() } catch { tell("\(n) threw \((error as NSError).code)") }; tell("\(n): \(await e.heard())") }
func put(_ p: String, _ s: String, _ how: Int32 = O_WRONLY | O_CREAT) { let f = open(p, how, 0o644); if f < 0 { tell("put \(errno)") }; if !s.isEmpty { _ = s.withCString { write(f, $0, strlen($0)) } }; close(f) }
func asks() async throws {
    try await part("file") {
        let d = try fresh("file"), f = d + "/a"; put(f, "hello"); let e = Ear(f); tell("first: \(await e.heard())")
        await after("written over", e) { put(f, "HE") }; await after("written longer", e) { put(f, "longer than it was") }; await after("appended", e) { put(f, "more", O_WRONLY | O_APPEND) }; await after("shortened", e) { truncate(f, 3) }; await after("lengthened", e) { truncate(f, 300) }; await after("the same length", e) { truncate(f, 300) }
        await after("opened with O_TRUNC", e) { put(f, "", O_WRONLY | O_TRUNC) }; await after("O_TRUNC of an empty one", e) { put(f, "", O_WRONLY | O_TRUNC) }; await after("O_TRUNC and written", e) { put(f, "x", O_WRONLY | O_TRUNC) }; await after("nothing written", e) { put(f, "", O_WRONLY) }
        await after("read", e) { _ = try Data(contentsOf: URL(filePath: f)) }; await after("chmod", e) { chmod(f, 0o600) }; await after("chmod, the same", e) { chmod(f, 0o600) }; await after("utimes", e) { utimes(f, nil) }; await after("setxattr", e) { setxattr(f, "test.a", "b", 1, 0, 0) }; await after("removexattr", e) { removexattr(f, "test.a", 0) }
        await after("chown", e) { chown(f, getuid(), getgid()) }; await after("fsync", e) { let n = open(f, O_RDWR); fsync(n); close(n) }; await after("pwrite", e) { let n = open(f, O_RDWR); pwrite(n, "z", 1, 0); close(n) }
        await after("a map that is written and synced", e) { truncate(f, 16384); let n = open(f, O_RDWR), m = mmap(nil, 16384, PROT_READ | PROT_WRITE, MAP_SHARED, n, 0)!; m.storeBytes(of: 7, as: UInt8.self); msync(m, 16384, MS_SYNC); munmap(m, 16384); close(n) }
        e.s.cancel()
    }
    try await part("links") {
        let d = try fresh("links"), f = d + "/a"; put(f, "hello"); let e = Ear(f)
        await after("a second name", e) { link(f, d + "/b") }; await after("the second away", e) { unlink(d + "/b") }; await after("a second again", e) { link(f, d + "/b") }; await after("the first away", e) { unlink(f) }; await after("written by the second", e) { put(d + "/b", "xx") }; await after("the last away", e) { unlink(d + "/b") }
        put(f, "new"); tell("another of that name: \(await e.heard())"); e.s.cancel()
        symlink(f, d + "/s"); let s = Ear(d + "/s"); await after("by a symbolic link", s) { put(f, "HE") }; await after("the link away", s) { unlink(d + "/s") }; s.s.cancel()
    }
    try await part("moved") {
        let d = try fresh("moved"), f = d + "/a"; mkdir(d + "/in", 0o755); put(f, "hello"); let e = Ear(f)
        await after("another name", e) { rename(f, d + "/b") }; await after("written then", e) { put(d + "/b", "HE") }; await after("into a folder", e) { rename(d + "/b", d + "/in/b") }; await after("the folder moved", e) { rename(d + "/in", d + "/out") }; await after("the same name", e) { rename(d + "/out/b", d + "/out/b") }
        put(d + "/new", "new"); await after("another moved over it", e) { rename(d + "/new", d + "/out/b") }; await after("written then", e) { put(d + "/out/b", "HE") }; e.s.cancel()
        put(d + "/x", "x"); put(d + "/y", "y"); let x = Ear(d + "/x"); await after("moved over another", x) { rename(d + "/x", d + "/y") }; await after("unlinked", x) { unlink(d + "/y") }; x.s.cancel()
        put(d + "/x", "x"); put(d + "/y", "y"); let k = Ear(d + "/x"), l = Ear(d + "/y"); await after("exchanged", k) { renamex_np(d + "/x", d + "/y", UInt32(RENAME_SWAP)) }; tell("the other: \(await l.heard())"); k.s.cancel(); l.s.cancel()
    }
    try await part("folder") {
        let d = try fresh("folder"), o = try fresh("other"); let e = Ear(d); tell("first: \(await e.heard())")
        await after("a file made", e) { put(d + "/a", "") }; await after("it is written", e) { put(d + "/a", "hello") }; await after("its mode", e) { chmod(d + "/a", 0o600) }; await after("another name", e) { rename(d + "/a", d + "/b") }; await after("moved out", e) { rename(d + "/b", o + "/b") }; await after("moved in", e) { rename(o + "/b", d + "/b") }
        await after("one over another", e) { put(d + "/c", "x"); rename(d + "/c", d + "/b") }; await after("unlinked", e) { unlink(d + "/b") }; await after("a folder made", e) { mkdir(d + "/f", 0o755) }; await after("a file in that", e) { put(d + "/f/a", "x") }; await after("that gone", e) { unlink(d + "/f/a") }; await after("the folder's name", e) { rename(d + "/f", d + "/g") }; await after("the folder moved out", e) { rename(d + "/g", o + "/g") }; await after("moved in", e) { rename(o + "/g", d + "/g") }; await after("the folder gone", e) { rmdir(d + "/g") }
        await after("a symbolic link", e) { symlink("x", d + "/s") }; await after("a second name of one", e) { put(o + "/z", "x"); link(o + "/z", d + "/z") }; await after("read", e) { _ = try FileManager.default.contentsOfDirectory(atPath: d) }; e.s.cancel()
    }
    try await part("folder-itself") {
        let d = try fresh("itself"), e = Ear(d); await after("its mode", e) { chmod(d, 0o700) }; await after("its time", e) { utimes(d, nil) }; await after("an attribute", e) { setxattr(d, "test.a", "b", 1, 0, 0) }; await after("its name", e) { rename(d, d + "-b") }; await after("a file made then", e) { put(d + "-b/a", "") }; await after("all of it gone", e) { try FileManager.default.removeItem(atPath: d + "-b") }; e.s.cancel()
    }
    try await part("foundation") {
        let d = try fresh("foundation"), f = d + "/a", u = URL(filePath: f), g = Ear(d); try Data("hello".utf8).write(to: u); tell("the folder: \(await g.heard())"); let e = Ear(f)
        await after("Data.write", e) { try Data("HELLO and more".utf8).write(to: u) }; tell("the folder: \(await g.heard())"); await after("shorter", e) { try Data("a".utf8).write(to: u) }; tell("the folder: \(await g.heard())"); await after("the same", e) { try Data("a".utf8).write(to: u) }; await after("createFile", e) { FileManager.default.createFile(atPath: f, contents: Data("b".utf8)) }; tell("the folder: \(await g.heard())"); e.s.cancel()
        let w = Ear(f); await after("FileHandle", w) { let h = try FileHandle(forWritingTo: u); try h.seekToEnd(); try h.write(contentsOf: Data("more".utf8)); try h.close() }; await after("setAttributes", w) { try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1)], ofItemAtPath: f) }; await after("atomically", w) { try Data("c".utf8).write(to: u, options: .atomic) }; tell("the folder: \(await g.heard())"); await after("once more", w) { try Data("d".utf8).write(to: u, options: .atomic) }; tell("the folder: \(await g.heard())"); w.s.cancel()
        let m = Ear(f); await after("moveItem", m) { try FileManager.default.moveItem(atPath: f, toPath: d + "/b") }; tell("the folder: \(await g.heard())"); await after("copyItem", m) { try FileManager.default.copyItem(atPath: d + "/b", toPath: f) }; tell("the folder: \(await g.heard())"); await after("removeItem", m) { try FileManager.default.removeItem(atPath: d + "/b") }; tell("the folder: \(await g.heard())"); m.s.cancel(); g.s.cancel()
    }
    try await part("masks") {
        let d = try fresh("masks"), f = d + "/a"; put(f, "hello"); let e = Ear(f, .write); tell("mask \(e.s.mask.rawValue) handle \(Int32(e.s.handle) == e.fd) data \(e.s.data.rawValue) cancelled \(e.s.isCancelled)")
        await after("appended", e) { put(f, "more", O_WRONLY | O_APPEND) }; await after("chmod", e) { chmod(f, 0o600) }; await after("unlinked", e) { unlink(f) }; tell("data outside \(e.s.data.rawValue)"); e.s.cancel(); try await Task.sleep(for: .milliseconds(50)); tell("ended \(e.q.sync { e.ended }) cancelled \(e.s.isCancelled)")
        put(f, "hello"); let n = Ear(f, [.delete, .rename]); await after("appended", n) { put(f, "more", O_WRONLY | O_APPEND) }; await after("moved", n) { rename(f, d + "/b") }; await after("unlinked", n) { unlink(d + "/b") }; n.s.cancel(); put(f, "x"); let z = Ear(f, []); await after("no mask", z) { put(f, "more", O_WRONLY | O_APPEND) }; tell("all \(DispatchSource.FileSystemEvent.all.rawValue)"); tell("\(type(of: z.s)) \(e.s is DispatchSource)"); z.s.cancel()
    }
    try await part("locks") {
        let d = try fresh("locks"), f = d + "/a"; put(f, "hello"); let e = Ear(f), n = open(f, O_RDWR); await after("flock", e) { flock(n, LOCK_EX) }; await after("flock undone", e) { flock(n, LOCK_UN) }; await after("undone again", e) { flock(n, LOCK_UN) }; var l = Darwin.flock(); l.l_type = Int16(F_WRLCK); l.l_whence = Int16(SEEK_SET); await after("fcntl", e) { _ = fcntl(n, F_SETLK, &l) }; l.l_type = Int16(F_UNLCK); await after("fcntl undone", e) { _ = fcntl(n, F_SETLK, &l) }; flock(n, LOCK_SH); await after("closed", e) { close(n) }; e.s.cancel()
    }
    try await part("two") {
        let d = try fresh("two"), f = d + "/a"; put(f, "hello"); let a = Ear(f), b = Ear(f); await after("two of one file", a) { put(f, "HE") }; tell("the other: \(await b.heard())"); a.s.cancel(); await after("one cancelled", b) { put(f, "HE") }; tell("the first: \(await a.heard())")
        let q = DispatchQueue(label: "q"), fd = open(f, O_EVTONLY), x = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .write, queue: q), y = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .all, queue: q); nonisolated(unsafe) var said: [String] = []
        x.setEventHandler { said.append("x \(words(x.data.rawValue))") }; y.setEventHandler { said.append("y \(words(y.data.rawValue))") }; x.resume(); y.resume(); try await Task.sleep(for: .milliseconds(50)); put(f, "more", O_WRONLY | O_APPEND); try await Task.sleep(for: .milliseconds(20)); tell("two of one number: \(q.sync { said.sorted() })"); x.cancel(); y.cancel(); b.s.cancel()
    }
    try await part("held") {
        let d = try fresh("held"), f = d + "/a"; put(f, "hello"); let e = Ear(f); _ = await e.heard(); e.s.suspend(); await after("while it is suspended", e) { put(f, "HE"); chmod(f, 0o600) }; let n = e.q.sync { e.calls }; e.s.resume(); tell("after it: \(await e.heard()) in \(e.q.sync { e.calls } - n)")
        e.q.suspend(); put(f, "a"); usleep(2000); put(f, "more", O_WRONLY | O_APPEND); usleep(2000); chmod(f, 0o644); usleep(2000); let m = e.calls; e.q.resume(); tell("after the queue: \(await e.heard()) in \(e.q.sync { e.calls } - m)")
        e.q.sync { put(f, "HE") }; e.s.cancel(); tell("cancelled right after: \(await e.heard()) ended \(e.ended)")
    }
    try await part("wrong") {
        let d = try fresh("wrong"); var p: [Int32] = [0, 0]; pipe(&p); let q = DispatchQueue(label: "w")
        for (n, fd) in [("closed", Int32(900)), ("-1", -1), ("a pipe", p[0]), ("/dev/null", open("/dev/null", O_RDONLY))] { nonisolated(unsafe) var said: [String] = []; let s = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .all, queue: q); s.setEventHandler { said.append("event \(words(s.data.rawValue))") }; s.setCancelHandler { said.append("cancel") }; s.setRegistrationHandler { said.append("registered") }; s.resume(); if n == "a pipe" { _ = write(p[1], "x", 1) }; try await Task.sleep(for: .milliseconds(100)); tell("\(n): \(q.sync { said }) \(s.isCancelled)"); s.cancel(); try await Task.sleep(for: .milliseconds(50)); tell("\(n): \(q.sync { said })") }
        for (n, fd) in [("closed", Int32(900)), ("-1", -1), ("a pipe", p[0]), ("/dev/null", open("/dev/null", O_RDONLY)), ("a folder", open(d, O_RDONLY))] { let k = kqueue(); var c = One(ident: UInt(bitPattern: Int(fd)), filter: Int16(EVFILT_VNODE), flags: UInt16(EV_ADD | EV_CLEAR), fflags: UInt32(NOTE_WRITE), data: 0, udata: nil); errno = 0; let r = kevent(k, &c, 1, nil, 0, nil); tell("kevent of \(n): \(r) \(errno)"); close(k) }
    }
    try await part("kevent") {
        let d = try fresh("kevent"), f = d + "/a", k = kqueue(); put(f, "hello"); let fd = open(f, O_EVTONLY); var c = One(ident: UInt(fd), filter: Int16(EVFILT_VNODE), flags: UInt16(EV_ADD | EV_CLEAR), fflags: UInt32(NOTE_WRITE | NOTE_DELETE | NOTE_EXTEND), data: 0, udata: UnsafeMutableRawPointer(bitPattern: 5)), now = timespec(tv_sec: 0, tv_nsec: 50_000_000); kevent(k, &c, 1, nil, 0, nil)
        func ask(_ n: String) { var e = [One](repeating: One(), count: 4); let r = kevent(k, nil, 0, &e, 4, &now); tell("\(n): \(r)" + e.prefix(Int(max(0, r))).map { " | \(Int32($0.ident) == fd) \($0.filter) flags \($0.flags) \(words(UInt($0.fflags))) \($0.data) \(Int(bitPattern: $0.udata))" }.joined()) }
        ask("first"); put(f, "HE"); ask("written"); ask("again"); put(f, "more", O_WRONLY | O_APPEND); chmod(f, 0o600); ask("appended"); rename(f, d + "/b"); ask("moved"); unlink(d + "/b"); ask("unlinked"); ask("again"); c.flags = UInt16(EV_DELETE); tell("taken away \(kevent(k, &c, 1, nil, 0, nil))"); tell("and again \(kevent(k, &c, 1, nil, 0, nil)) \(errno)"); close(fd); close(k)
    }
    try await part("kevent-stays") {
        let d = try fresh("stays"), f = d + "/a", k = kqueue(); put(f, "hello"); let fd = open(f, O_EVTONLY); var c = One(ident: UInt(fd), filter: Int16(EVFILT_VNODE), flags: UInt16(EV_ADD), fflags: UInt32(NOTE_WRITE | NOTE_ATTRIB), data: 0, udata: nil), now = timespec(tv_sec: 0, tv_nsec: 50_000_000); kevent(k, &c, 1, nil, 0, nil)
        func ask(_ n: String) { var e = [One](repeating: One(), count: 4); let r = kevent(k, nil, 0, &e, 4, &now); tell("\(n): \(r)" + e.prefix(Int(max(0, r))).map { " | \($0.filter) flags \($0.flags) \(words(UInt($0.fflags)))" }.joined()) }
        put(f, "HE"); ask("written"); ask("again"); chmod(f, 0o600); ask("and its mode"); ask("again"); c.flags = UInt16(EV_ADD | EV_ONESHOT); kevent(k, &c, 1, nil, 0, nil); put(f, "HE"); ask("once"); put(f, "HE"); ask("no more"); c.flags = UInt16(EV_ADD | EV_DISPATCH); kevent(k, &c, 1, nil, 0, nil); put(f, "HE"); ask("dispatched"); put(f, "HE"); ask("off"); c.flags = UInt16(EV_ENABLE); kevent(k, &c, 1, nil, 0, nil); ask("on again"); close(fd); ask("closed"); close(k)
    }
    try await part("opened") {
        let d = try fresh("opened"), f = d + "/a"; put(f, "hello"); for (n, how) in [("O_RDONLY", O_RDONLY), ("O_RDWR", O_RDWR), ("O_WRONLY", O_WRONLY)] { let e = Ear(f, .all, how: how); await after(n, e) { put(f, "HE") }; await after("\(n), by its own number", e) { write(e.fd, "hello and more", 14) }; e.s.cancel() }
        let e = Ear(f); var b = [UInt8](repeating: 0, count: 3); tell("O_EVTONLY reads \(read(e.fd, &b, 3)) \(b) writes \(write(e.fd, "x", 1)) \(errno) flags \(fcntl(e.fd, F_GETFL))"); var s = stat(); tell("stat \(fstat(e.fd, &s)) \(s.st_size)"); e.s.cancel()
    }
}
func question() async throws { try await asks() }
try await question()
