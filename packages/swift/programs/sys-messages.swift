// Messages in pieces, what goes along with them, and files sent whole.
import Darwin
setvbuf(stdout, nil, _IONBF, 0)

func with<A, R>(_ a: inout A, _ body: (UnsafeMutablePointer<sockaddr>) -> R) -> R { withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { body($0) } } }
func sockets(_ family: Int32, _ type: Int32) -> (Int32, Int32) {
    if family == AF_UNIX { var two: [Int32] = [0, 0]; socketpair(family, type, 0, &two); return (two[0], two[1]) }
    let a = socket(family, type, 0), b = socket(family, type, 0)
    if family == AF_INET {
        var at = sockaddr_in(), n = socklen_t(16)
        at.sin_len = 16; at.sin_family = 2; at.sin_addr.s_addr = INADDR_LOOPBACK.bigEndian
        _ = with(&at) { bind(a, $0, 16) }; _ = with(&at) { getsockname(a, $0, &n) }
        if type == SOCK_STREAM { listen(a, 1) }
        _ = with(&at) { connect(b, $0, 16) }
    } else {
        var at = sockaddr_in6(), n = socklen_t(28)
        at.sin6_len = 28; at.sin6_family = 30; at.sin6_addr = in6addr_loopback
        _ = with(&at) { bind(a, $0, 28) }; _ = with(&at) { getsockname(a, $0, &n) }
        if type == SOCK_STREAM { listen(a, 1) }
        _ = with(&at) { connect(b, $0, 28) }
    }
    if type == SOCK_STREAM { let c = accept(a, nil, nil); close(a); return (c, b) }
    return (a, b)
}
func sends(_ s: Int32, _ pieces: [String], along: [(Int32, Int32, [UInt8])] = [], flags: Int32 = 0) -> String {
    var all = pieces.map { Array($0.utf8) }
    var vectors = all.indices.map { i in all[i].withUnsafeMutableBytes { iovec(iov_base: $0.baseAddress, iov_len: $0.count) } }
    var control: [UInt8] = []
    for (level, type, data) in along {
        var h = cmsghdr(cmsg_len: socklen_t(12 + data.count), cmsg_level: level, cmsg_type: type)
        control += withUnsafeBytes(of: &h) { Array($0) } + data + [UInt8](repeating: 0, count: (4 - data.count % 4) % 4)
    }
    let r = vectors.withUnsafeMutableBufferPointer { v in
        control.withUnsafeMutableBytes { c in
            var m = msghdr(msg_name: nil, msg_namelen: 0, msg_iov: v.baseAddress, msg_iovlen: Int32(v.count), msg_control: c.count == 0 ? nil : c.baseAddress, msg_controllen: socklen_t(c.count), msg_flags: 0)
            return sendmsg(s, &m, flags)
        }
    }
    withExtendedLifetime(all) {}
    return r < 0 ? "errno \(errno)" : "\(r)"
}
@discardableResult func receives(_ what: String, _ s: Int32, _ sizes: [Int], control: Int = 200, flags: Int32 = 0, shows: (Int32, Int32, [UInt8]) -> String = { "\($0) \($1) \($2)" }) -> [[UInt8]] {
    var pieces = sizes.map { [UInt8](repeating: 46, count: $0) }, name = sockaddr_storage(), c = [UInt8](repeating: 0, count: control), found: [[UInt8]] = []
    var vectors = pieces.indices.map { i in pieces[i].withUnsafeMutableBytes { iovec(iov_base: $0.baseAddress, iov_len: $0.count) } }
    vectors.withUnsafeMutableBufferPointer { v in
        c.withUnsafeMutableBytes { c in
            withUnsafeMutableBytes(of: &name) { n in
                var m = msghdr(msg_name: n.baseAddress, msg_namelen: 128, msg_iov: v.baseAddress, msg_iovlen: Int32(v.count), msg_control: c.count == 0 ? nil : c.baseAddress, msg_controllen: socklen_t(c.count), msg_flags: 0)
                let r = recvmsg(s, &m, flags)
                print(what, r < 0 ? "errno \(errno)" : "\(r)", "name", m.msg_namelen, "flags", m.msg_flags, "control", m.msg_controllen)
                var at = r < 0 ? 1000 : 0
                while at + 12 <= Int(m.msg_controllen) {
                    let h = c.loadUnaligned(fromByteOffset: at, as: cmsghdr.self), end = min(at + max(12, Int(h.cmsg_len)), Int(m.msg_controllen)), data = Array(c[(at + 12)..<end])
                    print("   along", h.cmsg_len, shows(h.cmsg_level, h.cmsg_type, data))
                    found.append(data)
                    at = (end + 3) & ~3
                }
            }
        }
    }
    print("  ", pieces.map { String(decoding: $0, as: UTF8.self) })
    return found
}
func on(_ s: Int32, _ level: Int32, _ name: Int32, _ value: Int32 = 1) { var v = value; if setsockopt(s, level, name, &v, 4) != 0 { print("option", level, name, errno) } }

print("sizes", MemoryLayout<iovec>.stride, MemoryLayout<msghdr>.stride, MemoryLayout<cmsghdr>.stride, MemoryLayout<in_pktinfo>.stride, MemoryLayout<in6_pktinfo>.stride, MemoryLayout<ip_mreq>.stride, MemoryLayout<ipv6_mreq>.stride, MemoryLayout<sockaddr_vm>.stride, MemoryLayout<sf_hdtr>.stride, MemoryLayout<tcp_connection_info>.stride, MemoryLayout<kevent>.stride, MemoryLayout<dirent>.stride, MemoryLayout<ifaddrs>.stride, MemoryLayout<passwd>.stride)
var (a, b) = sockets(AF_INET, SOCK_DGRAM)
print("sends", sends(b, ["one ", "two ", "three"]))
receives("in pieces", a, [3, 5, 10])
print("sends", sends(b, ["too long for that"])); receives("cut", a, [5])
print("sends", sends(b, [""])); receives("nothing", a, [5])
print("sends", sends(b, ["look"])); receives("looks", a, [5], flags: MSG_PEEK); receives("takes", a, [5]); receives("is left", a, [5], flags: MSG_DONTWAIT)
on(a, IPPROTO_IP, IP_RECVTOS); on(a, IPPROTO_IP, IP_RECVTTL); on(a, IPPROTO_IP, IP_RECVPKTINFO)
let four: (Int32, Int32, [UInt8]) -> String = { level, type, d in type == IP_RECVTOS ? "tos \(d)" : type == IP_RECVTTL ? "ttl \(d)" : type == IP_PKTINFO ? "info \(d.count) at \(d.first ?? 0) to \(Array(d.dropFirst(8)))" : "\(level) \(type) \(d)" }
on(b, IPPROTO_IP, IP_TOS, 0x28)
print("sends", sends(b, ["with words"])); receives("words", a, [20], shows: four)
print("sends", sends(b, ["ecn"], along: [(IPPROTO_IP, IP_TOS, [2, 0, 0, 0])])); receives("marked", a, [20], shows: four)
print("sends", sends(b, ["short"])); receives("no room", a, [20], control: 16, shows: four)
for n in [13, 14, 20, 30, 52, 53] { _ = sends(b, ["short"]); receives("room for \(n)", a, [20], control: n, shows: four) }
_ = sends(b, ["at once"]); receives("at once", a, [20], flags: MSG_DONTWAIT | MSG_PEEK, shows: four); receives("whole", a, [20], flags: MSG_WAITALL, shows: four)
print("sends", sends(b, ["none"])); receives("none", a, [20], control: 0)
print("sends", sends(b, ["bad"], along: [(IPPROTO_IP, 0x7777, [1, 2, 3, 4])]))
close(a); close(b)

(a, b) = sockets(AF_INET6, SOCK_DGRAM)
on(a, IPPROTO_IPV6, IPV6_RECVTCLASS); on(a, IPPROTO_IPV6, 61); on(b, IPPROTO_IPV6, IPV6_TCLASS, 0x28)
let six: (Int32, Int32, [UInt8]) -> String = { level, type, d in type == IPV6_TCLASS ? "class \(d)" : type == 46 ? "info \(d)" : "\(level) \(type) \(d)" }
print("sends", sends(b, ["over six"])); receives("six", a, [20], shows: six)
print("sends", sends(b, ["ecn"], along: [(IPPROTO_IPV6, IPV6_TCLASS, [1, 0, 0, 0])])); receives("marked", a, [20], shows: six)
close(a); close(b)

// Files given to another
(a, b) = sockets(AF_UNIX, SOCK_STREAM)
var two: [Int32] = [0, 0]
pipe(&two)
print("gives", sends(a, ["take this"], along: [(SOL_SOCKET, SCM_RIGHTS, withUnsafeBytes(of: two[1]) { Array($0) })]))
close(two[1])
let given = receives("a file", b, [20], shows: { "\($0) \($1) \($2.count)" }).first!.withUnsafeBytes { $0.loadUnaligned(as: Int32.self) }
print("writes", write(given, "through it", 10)); close(given)
var room = [UInt8](repeating: 0, count: 100)
print("reads", read(two[0], &room, 100), "and the end", read(two[0], &room, 100)); close(two[0])
receives("nobody yet", b, [5], flags: MSG_DONTWAIT)
// In pieces, over a stream
var texts = ["in ", "", "three ", "pieces"].map { Array($0.utf8) }
var vectors = texts.indices.map { i in texts[i].withUnsafeMutableBytes { iovec(iov_base: $0.baseAddress, iov_len: $0.count) } }
print("writev", writev(a, &vectors, 4), writev(a, &vectors, 0), errno)
var into = [[UInt8](repeating: 46, count: 4), [UInt8](repeating: 46, count: 20)]
vectors = into.indices.map { i in into[i].withUnsafeMutableBytes { iovec(iov_base: $0.baseAddress, iov_len: $0.count) } }
print("readv", readv(b, &vectors, 2), into.map { String(decoding: $0, as: UTF8.self) })
// More than a socket holds goes all the same, when it blocks
nonisolated(unsafe) var thread: pthread_t?
let reader = b
pthread_create(&thread, nil, { _ in
    var room = [UInt8](repeating: 0, count: 65536), got = 0
    while true { let n = read(reader, &room, 65536); if n <= 0 { break }; got += n }
    return UnsafeMutableRawPointer(bitPattern: got)
}, nil)
var big = [UInt8](repeating: 7, count: 3_000_000), small = [UInt8](repeating: 8, count: 77)
vectors = [small.withUnsafeMutableBytes { iovec(iov_base: $0.baseAddress, iov_len: $0.count) }, big.withUnsafeMutableBytes { iovec(iov_base: $0.baseAddress, iov_len: $0.count) }]
print("all of it", writev(a, &vectors, 2))
shutdown(a, SHUT_WR)
var result: UnsafeMutableRawPointer?
pthread_join(thread!, &result); print("came", Int(bitPattern: result))
close(a); close(b)

// Files sent whole
var path = Array("/tmp/blinkrun-sends-XXXXXX".utf8CString)
let file = mkstemp(&path)
write(file, "0123456789abcdefghij", 20)
(a, b) = sockets(AF_INET, SOCK_STREAM)
func send(_ what: String, _ f: Int32, _ s: Int32, _ offset: off_t, _ count: off_t, _ head: String? = nil, _ tail: String? = nil) {
    var n = count, h = Array((head ?? "").utf8), t = Array((tail ?? "").utf8)
    var hv = h.withUnsafeMutableBytes { iovec(iov_base: $0.baseAddress, iov_len: $0.count) }, tv = t.withUnsafeMutableBytes { iovec(iov_base: $0.baseAddress, iov_len: $0.count) }
    let r = withUnsafeMutablePointer(to: &hv) { hv in withUnsafeMutablePointer(to: &tv) { tv in
        var around = sf_hdtr(headers: head == nil ? nil : hv, hdr_cnt: head == nil ? 0 : 1, trailers: tail == nil ? nil : tv, trl_cnt: tail == nil ? 0 : 1)
        if head == nil, tail == nil { return sendfile(f, s, offset, &n, nil, 0) }
        return sendfile(f, s, offset, &n, &around, 0)
    } }
    print(what, r, r == 0 ? "" : "errno \(errno)", "went", n)
    usleep(5000)
    if r == 0, n > 0 { let got = read(b, &room, 100); print("  ", String(decoding: room[..<max(0, got)], as: UTF8.self)) }
}
send("all", file, a, 0, 0); send("a part", file, a, 5, 6); send("to the end", file, a, 15, 100); send("beyond", file, a, 50, 0)
send("with words around", file, a, 0, 0, "<", ">"); send("counted", file, a, 0, 10, "<<<", ">>>"); send("only words", file, a, 0, 2, "<<<", ">>>")
send("before the start", file, a, -1, 0); send("no file", 999, a, 0, 0); send("a pipe", b, a, 0, 0); send("to a file", file, file, 0, 0); send("to none", file, 999, 0, 0)
close(a); close(b)
(a, b) = sockets(AF_INET, SOCK_DGRAM); send("to datagrams", file, b, 0, 0); close(a); close(b)
let alone = socket(AF_INET, SOCK_STREAM, 0); send("to nobody", file, alone, 0, 0); close(alone)
close(file); unlink(path)
