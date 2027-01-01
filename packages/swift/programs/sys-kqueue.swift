// Waiting for files, timers and for each other with kqueue, as servers written for Apple's systems do.
import Darwin

func hex(_ n: some BinaryInteger) -> String { String(n, radix: 16) }
let names: [Int32: String] = [EVFILT_READ: "read", EVFILT_WRITE: "write", EVFILT_EXCEPT: "except", EVFILT_USER: "user", EVFILT_TIMER: "timer"]
let kq = kqueue()
print("a queue", kq > 2)
nonisolated(unsafe) var numbers: [Int32: String] = [:]
func show(_ e: kevent, data: Bool = true) -> String {
    let who = numbers[Int32(truncatingIfNeeded: e.ident)].map { "\($0)" } ?? "\(e.ident)"
    return "\(names[Int32(e.filter)] ?? "\(e.filter)") \(who) flags \(hex(e.flags)) fflags \(hex(e.fflags))\(data ? " data \(e.data)" : "") udata \(Int(bitPattern: e.udata))"
}
@discardableResult func change(_ ident: some BinaryInteger, _ filter: Int32, _ flags: Int32, _ fflags: UInt32 = 0, _ data: Int = 0, _ udata: Int = 0, room: Int = 0) -> Int32 {
    var c = kevent(ident: UInt(ident), filter: Int16(filter), flags: UInt16(flags), fflags: fflags, data: data, udata: UnsafeMutableRawPointer(bitPattern: udata))
    var out = Array(repeating: kevent(), count: 4)
    let r = kevent(kq, &c, 1, &out, Int32(room), nil)
    if r < 0 { print("   change", names[filter] ?? "\(filter)", "errno", errno) }
    for i in 0..<Int(max(0, r)) { print("   told", show(out[i])) }
    return r
}
func wait(_ what: String, _ ms: Int = 20, most: Int = 8, data: Bool = true, file: Bool = false) {
    var out = Array(repeating: kevent(), count: most)
    var t = timespec(tv_sec: 0, tv_nsec: ms * 1_000_000)
    let n = kevent(kq, nil, 0, &out, Int32(most), &t)
    print(what, n, n < 0 ? "errno \(errno)" : "")
    for line in out.prefix(Int(max(0, n))).map({ show($0, data: data) }).sorted() { print("   \(line)") }
}

// The program's own events
change(0, EVFILT_USER, EV_ADD | EV_ENABLE | EV_CLEAR, UInt32(NOTE_FFNOP), 0, 7)
wait("nothing yet")
change(0, EVFILT_USER, 0, UInt32(NOTE_TRIGGER) | UInt32(NOTE_FFNOP))
wait("triggered"); wait("and cleared")
change(0, EVFILT_USER, 0, UInt32(NOTE_TRIGGER) | NOTE_FFCOPY | 0x1234, 99)
wait("with flags of its own"); wait("once")
change(1, EVFILT_USER, EV_ADD, 0xF0)
change(1, EVFILT_USER, 0, UInt32(NOTE_FFOR | 0x0F) | UInt32(NOTE_TRIGGER))
wait("stays"); wait("until it is taken away")
change(1, EVFILT_USER, 0, UInt32(NOTE_FFAND) | 0x3C)
wait("and with and")
change(1, EVFILT_USER, EV_DELETE); change(1, EVFILT_USER, EV_DELETE)
wait("gone")
change(2, EVFILT_USER, EV_ADD | EV_ONESHOT); change(2, EVFILT_USER, 0, UInt32(NOTE_TRIGGER))
wait("one time"); change(2, EVFILT_USER, 0, UInt32(NOTE_TRIGGER))
change(3, EVFILT_USER, EV_ADD | EV_DISPATCH); change(3, EVFILT_USER, 0, UInt32(NOTE_TRIGGER))
wait("told and off"); wait("off"); change(3, EVFILT_USER, EV_ENABLE); wait("on again")
change(3, EVFILT_USER, EV_DELETE)
change(4, EVFILT_USER, EV_ADD | EV_DISABLE); change(4, EVFILT_USER, 0, UInt32(NOTE_TRIGGER)); wait("off from the start")
change(4, EVFILT_USER, EV_ENABLE); wait("on"); change(4, EVFILT_USER, EV_DELETE)

// What goes wrong
change(5, EVFILT_USER, 0, UInt32(NOTE_TRIGGER)); change(5, EVFILT_USER, 0, UInt32(NOTE_TRIGGER), room: 4)
change(999, EVFILT_READ, EV_ADD); change(999, EVFILT_READ, EV_ADD, room: 2)
change(6, EVFILT_USER, EV_ADD | EV_RECEIPT, room: 2); change(6, EVFILT_USER, EV_DELETE | EV_RECEIPT, room: 2)
change(6, 55, EV_ADD)
func asks(_ q: Int32, _ out: UnsafeMutablePointer<kevent>?, _ room: Int32) -> Int32 { return kevent(q, nil, 0, out, room, nil) }
func tells(_ c: kevent) { var c = c; kevent(kq, &c, 1, nil, 0, nil) }
print("no queue", asks(777, nil, 0), errno)

// A pipe
var two: [Int32] = [0, 0]
pipe(&two)
numbers[two[0]] = "r"; numbers[two[1]] = "w"
change(two[0], EVFILT_READ, EV_ADD, 0, 0, 11)
wait("empty")
write(two[1], "hello", 5)
wait("five"); wait("still")
var room = [UInt8](repeating: 0, count: 100)
read(two[0], &room, 2)
wait("three")
change(two[0], EVFILT_READ, EV_DISABLE); wait("off"); change(two[0], EVFILT_READ, EV_ENABLE); wait("on")
change(two[0], EVFILT_READ, EV_ADD, 0, 0, 12); wait("another word with it")
change(two[1], EVFILT_WRITE, EV_ADD, 0, 0, 13); wait("both", data: false); change(two[1], EVFILT_WRITE, EV_DELETE)
close(two[1]); wait("no more will come")
read(two[0], &room, 100); wait("and nothing is left")
close(two[0]); wait("closed")

// Sockets
func pair() -> (Int32, Int32) {
    var two: [Int32] = [0, 0]
    socketpair(AF_UNIX, SOCK_STREAM, 0, &two)
    return (two[0], two[1])
}
var (a, b) = pair()
numbers = [a: "a", b: "b"]
change(a, EVFILT_READ, EV_ADD, 0, 0, 1); change(a, EVFILT_EXCEPT, EV_ADD, UInt32(NOTE_LOWAT), .max, 2)
wait("nobody spoke")
write(b, "abc", 3); wait("spoke")
change(a, EVFILT_WRITE, EV_ADD, 0, 0, 3); wait("read and write", data: false); change(a, EVFILT_WRITE, EV_DELETE)
shutdown(b, SHUT_WR); wait("half closed")
read(a, &room, 100); wait("half closed and empty")
change(a, EVFILT_WRITE, EV_ADD, 0, 0, 3); wait("can still write", data: false)
close(b); wait("closed by the other", data: false)
close(a); wait("closed")

(a, b) = pair()
numbers = [a: "a", b: "b"]
change(a, EVFILT_READ, EV_ADD | EV_CLEAR)
write(b, "1", 1); wait("news"); wait("not twice"); write(b, "2", 1); wait("more news"); wait("not twice")
change(b, EVFILT_READ, EV_ADD | EV_ONESHOT); write(a, "x", 1); wait("one time"); wait("no more")
change(b, EVFILT_READ, EV_DELETE)
change(b, EVFILT_READ, EV_ADD | EV_DISPATCH); wait("told and off"); wait("off"); change(b, EVFILT_READ, EV_ENABLE | EV_DISPATCH); wait("on again")
close(a); close(b)

// Over the network
func local(_ port: UInt16) -> sockaddr_in {
    var s = sockaddr_in()
    s.sin_len = 16; s.sin_family = sa_family_t(AF_INET); s.sin_port = port.bigEndian; s.sin_addr.s_addr = INADDR_LOOPBACK.bigEndian
    return s
}
func with<R>(_ s: inout sockaddr_in, _ body: (UnsafeMutablePointer<sockaddr>) -> R) -> R { withUnsafeMutablePointer(to: &s) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { body($0) } } }
let server = socket(AF_INET, SOCK_STREAM, 0)
nonisolated(unsafe) var at = local(0)
var size = socklen_t(16)
_ = with(&at) { bind(server, $0, 16) }
listen(server, 10)
_ = with(&at) { getsockname(server, $0, &size) }
numbers = [server: "server"]
change(server, EVFILT_READ, EV_ADD)
wait("nobody came")
func call() -> Int32 {
    let c = socket(AF_INET, SOCK_STREAM, 0)
    _ = with(&at) { connect(c, $0, 16) }
    return c
}
let one = call(), other = call()
wait("two came")
let first = accept(server, nil, nil); wait("one is left"); let second = accept(server, nil, nil); wait("none is left")
change(server, EVFILT_READ, EV_DELETE)
numbers = [one: "one", other: "other", first: "first", second: "second"]
for (i, s) in [first, second].enumerated() { change(s, EVFILT_READ, EV_ADD, 0, 0, i); change(s, EVFILT_EXCEPT, EV_ADD, UInt32(NOTE_LOWAT), .max, i) }
write(one, "hey", 3); wait("the first speaks")
shutdown(one, SHUT_WR); usleep(5000); wait("and ends")
read(first, &room, 100); wait("and was read")
change(first, EVFILT_READ, EV_DELETE); change(first, EVFILT_EXCEPT, EV_DELETE)
write(first, "still", 5); close(first)
// Cut off
var off = linger(l_onoff: 1, l_linger: 0)
setsockopt(other, SOL_SOCKET, SO_LINGER, &off, 8)
close(other); wait("cut off")
change(second, EVFILT_WRITE, EV_ADD, 0, 0, 5); wait("for who writes too", data: false)
var e: Int32 = 0, n = socklen_t(4)
getsockopt(second, SOL_SOCKET, SO_ERROR, &e, &n); print("the error", e)
getsockopt(second, SOL_SOCKET, SO_ERROR, &e, &n); print("told once", e)
wait("without it", data: false)
close(second); close(one)
// Nobody listens there
close(server)
let c = socket(AF_INET, SOCK_STREAM, 0)
numbers = [c: "c"]
change(c, EVFILT_READ, EV_ADD); change(c, EVFILT_WRITE, EV_ADD); change(c, EVFILT_EXCEPT, EV_ADD, UInt32(NOTE_LOWAT), .max)
wait("before it calls", data: false)
_ = fcntl(c, F_SETFL, O_NONBLOCK)
print("calls", with(&at) { connect(c, $0, 16) }, errno == EINPROGRESS)
wait("refused", 500, data: false)
getsockopt(c, SOL_SOCKET, SO_ERROR, &e, &n); print("the error", e)
close(c)

// Timers
func timer(_ what: String, _ ms: Int = 200) {
    let from = clock_gettime_nsec_np(CLOCK_UPTIME_RAW)
    wait(what, ms)
    let took = Int(clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - from) / 1_000_000
    print("   in time", took >= 25 && took < 100 ? "yes" : "\(took)")
}
change(1, EVFILT_TIMER, EV_ADD | EV_ONESHOT, 0, 30, 5); timer("once"); wait("no more", 50)
change(1, EVFILT_TIMER, EV_DELETE)
change(1, EVFILT_TIMER, EV_ADD, UInt32(NOTE_USECONDS), 60_000); timer("again"); timer("and again"); usleep(190_000); wait("three were missed", 0)
change(1, EVFILT_TIMER, EV_ADD, UInt32(NOTE_NSECONDS), 40_000_000, 6); timer("another time")
change(1, EVFILT_TIMER, EV_DELETE); wait("gone", 60)
var now = timeval(); gettimeofday(&now, nil)
change(1, EVFILT_TIMER, EV_ADD, UInt32(NOTE_ABSOLUTE | NOTE_USECONDS), now.tv_sec * 1_000_000 + Int(now.tv_usec) + 30_000); timer("at an hour"); wait("once", 50)

// From another thread
var thread: pthread_t?
pthread_create(&thread, nil, { _ in
    usleep(30_000)
    tells(kevent(ident: 0, filter: Int16(EVFILT_USER), flags: 0, fflags: UInt32(NOTE_TRIGGER), data: 0, udata: nil))
    return nil
}, nil)
var out = [kevent(), kevent()]
print("woken", asks(kq, &out, 2), show(out[0]))
pthread_join(thread!, nil)
(a, b) = pair()
numbers = [a: "a"]
let given = a, writes = b
pthread_create(&thread, nil, { _ in
    usleep(20_000)
    tells(kevent(ident: UInt(given), filter: Int16(EVFILT_READ), flags: UInt16(EV_ADD), fflags: 0, data: 0, udata: nil))
    usleep(20_000)
    write(writes, "late", 4)
    return nil
}, nil)
print("added while it waits", asks(kq, &out, 2), show(out[0]))
pthread_join(thread!, nil)
// The fair share of each
let pairs = (0..<4).map { _ in pair() }
close(a)
for (i, p) in pairs.enumerated() { numbers[p.0] = "\(i)"; change(p.0, EVFILT_READ, EV_ADD); write(p.1, "x", 1) }
var seen: [String] = []
for _ in 0..<8 { _ = asks(kq, &out, 1); seen.append(numbers[Int32(out[0].ident)]!) }
print("each in turn", seen)
close(kq)
print("closed", asks(kq, &out, 1), errno)
