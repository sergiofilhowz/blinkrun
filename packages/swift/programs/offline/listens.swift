import Darwin

// Another program of this machine that listens, as a service would: it says where, and at the end of its input how often somebody came.

func place(_ family: Int32, _ port: UInt16 = 0, _ any: Bool) -> [UInt8] {
    if family == AF_INET { return [16, 2, UInt8(port >> 8), UInt8(port & 255)] + (any ? [0, 0, 0, 0] : [127, 0, 0, 1]) + [UInt8](repeating: 0, count: 8) }
    return [28, 30, UInt8(port >> 8), UInt8(port & 255), 0, 0, 0, 0] + [UInt8](repeating: 0, count: 15) + [any ? 0 : 1] + [0, 0, 0, 0]
}
func bound(_ family: Int32, _ type: Int32, shared: Bool = false, any: Bool = true) -> (Int32, UInt16) {
    let s = socket(family, type, 0)
    var on: Int32 = 1
    if family == AF_INET6 { setsockopt(s, IPPROTO_IPV6, IPV6_V6ONLY, &on, 4) }
    if shared { setsockopt(s, SOL_SOCKET, SO_REUSEPORT, &on, 4) }
    var at = place(family, 0, any), size = socklen_t(at.count)
    let r = at.withUnsafeMutableBytes { b in bind(s, b.baseAddress!.assumingMemoryBound(to: sockaddr.self), size) }
    precondition(r == 0)
    if type == SOCK_STREAM { precondition(listen(s, 64) == 0) }
    at.withUnsafeMutableBytes { b in _ = getsockname(s, b.baseAddress!.assumingMemoryBound(to: sockaddr.self), &size) }
    return (s, UInt16(at[2]) << 8 | UInt16(at[3]))
}
let all = [
    ("tcp4", bound(AF_INET, SOCK_STREAM)), ("tcp6", bound(AF_INET6, SOCK_STREAM)), ("udp4", bound(AF_INET, SOCK_DGRAM)), ("udp6", bound(AF_INET6, SOCK_DGRAM)),
    ("sharedtcp", bound(AF_INET, SOCK_STREAM, shared: true, any: false)), ("sharedudp", bound(AF_INET, SOCK_DGRAM, shared: true, any: false)),
]
let path = CommandLine.arguments[1]
let near = socket(AF_UNIX, SOCK_STREAM, 0)
var name = sockaddr_un()
name.sun_family = sa_family_t(AF_UNIX)
withUnsafeMutableBytes(of: &name.sun_path) { b in for (i, c) in path.utf8.enumerated() { b[i] = c } }
precondition(withUnsafePointer(to: &name) { p in p.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(near, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } } == 0 && listen(near, 8) == 0)

var own = ""
var list: UnsafeMutablePointer<ifaddrs>?
getifaddrs(&list)
var one = list
while let p = one {
    if p.pointee.ifa_addr.pointee.sa_family == UInt8(AF_INET), p.pointee.ifa_flags & UInt32(IFF_LOOPBACK) == 0 {
        var text = [CChar](repeating: 0, count: 64)
        getnameinfo(p.pointee.ifa_addr, 16, &text, 64, nil, 0, NI_NUMERICHOST)
        own = String(cString: text)
    }
    one = p.pointee.ifa_next
}
print(all.map { "\($0.1.1)" }.joined(separator: " "), own.isEmpty ? "127.0.0.1" : own)
fflush(stdout)

let files = all.map(\.1.0) + [near], names = all.map(\.0) + ["unix"]
var came = [Int](repeating: 0, count: files.count), over = false
while true {
    var asked = files.map { pollfd(fd: $0, events: Int16(POLLIN), revents: 0) } + [pollfd(fd: over ? -1 : 0, events: Int16(POLLIN), revents: 0)]
    let n = poll(&asked, nfds_t(asked.count), over ? 300 : -1)
    if n == 0 { break }
    for (i, f) in files.enumerated() where asked[i].revents != 0 {
        came[i] += 1
        if names[i].contains("udp") { var b = [UInt8](repeating: 0, count: 64); recv(f, &b, 64, 0) } else { close(accept(f, nil, nil)) }
    }
    if asked[files.count].revents != 0 { var b: UInt8 = 0; if read(0, &b, 1) <= 0 { over = true } }
}
for (n, c) in zip(names, came) { print(n, c == 0 ? "nobody" : "somebody") }
