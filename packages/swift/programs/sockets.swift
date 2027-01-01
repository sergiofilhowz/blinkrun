// with Server
// What a program says to C's sockets, with Apple's structures and numbers.
var a4 = in_addr(), a6 = in6_addr()
print(inet_pton(AF_INET, "192.168.1.20", &a4), a4.s_addr == UInt32(0xC0A8_0114).bigEndian, inet_pton(AF_INET, "1.2.3", &a4), inet_pton(AF_INET6, "fe80::1", &a6))
var room = [CChar](repeating: 0, count: Int(INET6_ADDRSTRLEN))
for s in ["::", "::1", "2001:db8:0:0:1:0:0:1", "1:0:0:2:3:0:0:4", "::ffff:1.2.3.4", "0:0:1::"] {
    print(s, inet_pton(AF_INET6, s, &a6), inet_ntop(AF_INET6, &a6, &room, socklen_t(room.count)).map { String(cString: $0) } ?? "nil")
}
print(inet_ntop(AF_INET, &a4, &room, 3) == nil, errno == ENOSPC, String(cString: strerror(errno)))
print(inet_addr("127.1") == UInt32(0x7F00_0001).bigEndian, inet_addr("0x7f.1") == UInt32(0x7F00_0001).bigEndian, inet_addr("x") == INADDR_NONE, String(cString: inet_ntoa(in_addr(s_addr: inet_addr("10.0.0.7")))))
print(MemoryLayout<sockaddr_in>.size, MemoryLayout<sockaddr_in6>.size, MemoryLayout<sockaddr>.size, MemoryLayout<sockaddr_storage>.size, MemoryLayout<sockaddr_un>.size, MemoryLayout<addrinfo>.size, MemoryLayout<pollfd>.size, MemoryLayout<timeval>.size)

let server = Server { peer, k in
    var said = ""
    while let r = peer.request() { said = r.head; peer.answer("200 OK", "", "\(k): \(said.split(separator: "\r\n")[0])") }
}
func connected(_ port: UInt16) -> Int32 {
    let s = socket(AF_INET, SOCK_STREAM, 0)
    var a = sockaddr_in()
    a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    a.sin_family = sa_family_t(AF_INET)
    a.sin_port = port.bigEndian
    a.sin_addr.s_addr = inet_addr("127.0.0.1")
    let r = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    if r != 0 { print("connect", String(cString: strerror(errno))); close(s); return -1 }
    return s
}
let s = connected(server.port)
let ask = Array("GET /one HTTP/1.1\r\n\r\nGET /two HTTP/1.1\r\n\r\n".utf8)
print(send(s, ask, ask.count, 0))
var got = [UInt8](repeating: 0, count: 1000), all = ""
while !all.contains("/two") { let n = recv(s, &got, got.count, 0); all += String(decoding: got[..<n], as: UTF8.self) }
print(all)
var who = sockaddr_in(), size = socklen_t(MemoryLayout<sockaddr_in>.size)
print(withUnsafeMutablePointer(to: &who) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getpeername(s, $0, &size) } }, size, who.sin_family, UInt16(bigEndian: who.sin_port) == server.port, who.sin_len)
// Without waiting, and for no longer than a time
print(fcntl(s, F_GETFL, 0) & O_NONBLOCK != 0, fcntl(s, F_SETFL, fcntl(s, F_GETFL, 0) | O_NONBLOCK), fcntl(s, F_GETFL, 0) & O_NONBLOCK != 0)
print(recv(s, &got, 10, 0), errno == EAGAIN, errno == EWOULDBLOCK)
_ = fcntl(s, F_SETFL, 0)
var t = timeval(tv_sec: 0, tv_usec: 30_000)
print(setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &t, socklen_t(MemoryLayout<timeval>.size)))
let before = Date()
print(recv(s, &got, 10, 0), errno == EAGAIN, (0.025...1).contains(Date().timeIntervalSince(before)))
var p = [pollfd(fd: s, events: Int16(POLLIN | POLLOUT), revents: 0)]
print(poll(&p, 1, 0), p[0].revents == Int16(POLLOUT))
p[0].events = Int16(POLLIN)
print(poll(&p, 1, 10), p[0].revents)
var one: Int32 = 1, n = socklen_t(4)
print(setsockopt(s, IPPROTO_TCP, TCP_NODELAY, &one, 4), setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, &one, 4), getsockopt(s, SOL_SOCKET, SO_TYPE, &one, &n), one, getsockopt(s, SOL_SOCKET, SO_ERROR, &one, &n), one)
print(shutdown(s, SHUT_WR), recv(s, &got, 10, 0), close(s), close(s), errno == EBADF, String(cString: strerror(EBADF)))
print(connected(1))
// Datagrams, and two ends
let d = socket(AF_INET, SOCK_DGRAM, 0), e = socket(AF_INET, SOCK_DGRAM, 0)
var at = sockaddr_in(), length = socklen_t(MemoryLayout<sockaddr_in>.size)
at.sin_family = sa_family_t(AF_INET); at.sin_addr.s_addr = inet_addr("127.0.0.1")
withUnsafeMutablePointer(to: &at) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { print(bind(d, $0, length), getsockname(d, $0, &length)) } }
print(withUnsafePointer(to: &at) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { sendto(e, [1, 2, 3] as [UInt8], 3, 0, $0, length) } })
print(withUnsafeMutablePointer(to: &who) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { recvfrom(d, &got, 100, 0, $0, &size) } }, got[..<3], who.sin_addr.s_addr == inet_addr("127.0.0.1"))
var two: [Int32] = [0, 0]
print(socketpair(AF_UNIX, SOCK_STREAM, 0, &two), write(two[0], "hey", 3), read(two[1], &got, 100), close(two[0]), read(two[1], &got, 100))
print(pipe(&two))
Thread.detachNewThread { Thread.sleep(forTimeInterval: 0.01); _ = write(two[1], "late", 4); close(two[1]) }
print(read(two[0], &got, 100), String(decoding: got[..<4], as: UTF8.self), read(two[0], &got, 100))
// Names
func names(_ host: String, _ service: String, _ family: Int32 = AF_UNSPEC, _ flags: Int32 = 0) {
    var hints = addrinfo(ai_flags: flags, ai_family: family, ai_socktype: SOCK_STREAM, ai_protocol: 0, ai_addrlen: 0, ai_canonname: nil, ai_addr: nil, ai_next: nil), list: UnsafeMutablePointer<addrinfo>?
    let r = host.isEmpty ? getaddrinfo(nil, service, &hints, &list) : getaddrinfo(host, service, &hints, &list)
    if r != 0 { return print(host, service, r, String(cString: gai_strerror(r))) }
    var out: [String] = [], at = list
    while let one = at {
        var h = [CChar](repeating: 0, count: Int(NI_MAXHOST)), p = [CChar](repeating: 0, count: 32)
        getnameinfo(one.pointee.ai_addr, one.pointee.ai_addrlen, &h, socklen_t(h.count), &p, 32, NI_NUMERICHOST | NI_NUMERICSERV)
        out.append("\(String(cString: h)) \(String(cString: p)) \(one.pointee.ai_family) \(one.pointee.ai_socktype) \(one.pointee.ai_protocol) \(one.pointee.ai_addrlen)")
        at = one.pointee.ai_next
    }
    freeaddrinfo(list)
    print(host, service, out.sorted())
}
names("127.0.0.1", "80"); names("::1", "https"); names("localhost", "8080"); names("localhost", "http", AF_INET); names("", "9000", AF_INET, AI_PASSIVE); names("name", "1", AF_UNSPEC, AI_NUMERICHOST); names("127.0.0.1", "80", AF_INET6); names("nothing.invalid", "80")
