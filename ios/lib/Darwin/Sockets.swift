import Native

// Sockets, files by their numbers and names of machines, as C has them on Apple's systems. The structures have Apple's layout and the
// constants Apple's values; what the kernel is told is Linux's. A call that would hold up its thread leaves its stack instead: so every
// socket is without blocking for the kernel, and whether the program wanted that is kept here.

public typealias sa_family_t = UInt8
public typealias in_port_t = UInt16
public typealias in_addr_t = UInt32
public typealias socklen_t = UInt32
public typealias nfds_t = UInt32
public typealias ssize_t = Int

public struct sockaddr {
    public var sa_len: UInt8, sa_family: sa_family_t
    public var sa_data: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
    public init() { (sa_len, sa_family, sa_data) = (0, 0, (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) }
}
public struct in_addr {
    public var s_addr: in_addr_t
    public init() { s_addr = 0 }
    public init(s_addr: in_addr_t) { self.s_addr = s_addr }
}
public struct sockaddr_in {
    public var sin_len: UInt8, sin_family: sa_family_t, sin_port: in_port_t, sin_addr: in_addr
    public var sin_zero: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
    public init() { (sin_len, sin_family, sin_port, sin_addr, sin_zero) = (0, 0, 0, in_addr(), (0, 0, 0, 0, 0, 0, 0, 0)) }
    public init(sin_len: UInt8, sin_family: sa_family_t, sin_port: in_port_t, sin_addr: in_addr, sin_zero: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)) {
        (self.sin_len, self.sin_family, self.sin_port, self.sin_addr, self.sin_zero) = (sin_len, sin_family, sin_port, sin_addr, sin_zero)
    }
}
public struct in6_addr {
    public struct __Unnamed_union___u6_addr {
        public var __u6_addr32: (UInt32, UInt32, UInt32, UInt32)
        public init() { __u6_addr32 = (0, 0, 0, 0) }
        public init(__u6_addr32 a: (UInt32, UInt32, UInt32, UInt32)) { __u6_addr32 = a }
        public typealias Bytes = (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)
        public var __u6_addr8: Bytes { get { unsafeBitCast(__u6_addr32, to: Bytes.self) } set { __u6_addr32 = unsafeBitCast(newValue, to: (UInt32, UInt32, UInt32, UInt32).self) } }
        public init(__u6_addr8 a: Bytes) { __u6_addr32 = unsafeBitCast(a, to: (UInt32, UInt32, UInt32, UInt32).self) }
    }
    public var __u6_addr: __Unnamed_union___u6_addr
    public init() { __u6_addr = .init() }
    public init(__u6_addr: __Unnamed_union___u6_addr) { self.__u6_addr = __u6_addr }
}
public struct sockaddr_in6 {
    public var sin6_len: UInt8, sin6_family: sa_family_t, sin6_port: in_port_t, sin6_flowinfo: UInt32, sin6_addr: in6_addr, sin6_scope_id: UInt32
    public init() { (sin6_len, sin6_family, sin6_port, sin6_flowinfo, sin6_addr, sin6_scope_id) = (0, 0, 0, 0, in6_addr(), 0) }
    public init(sin6_len: UInt8, sin6_family: sa_family_t, sin6_port: in_port_t, sin6_flowinfo: UInt32, sin6_addr: in6_addr, sin6_scope_id: UInt32) {
        (self.sin6_len, self.sin6_family, self.sin6_port, self.sin6_flowinfo, self.sin6_addr, self.sin6_scope_id) = (sin6_len, sin6_family, sin6_port, sin6_flowinfo, sin6_addr, sin6_scope_id)
    }
}
public struct sockaddr_storage {
    public var ss_len: UInt8, ss_family: sa_family_t
    private typealias Three = (UInt64, UInt64, UInt64)
    private var pad: UInt32 = 0, rest: (Three, Three, Three, Three, Three) = ((0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0))
    public init() { (ss_len, ss_family) = (0, 0) }
}
public struct sockaddr_un {
    public typealias Eight = (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
    public var sun_len: UInt8, sun_family: sa_family_t
    public var sun_path: (Eight, Eight, Eight, Eight, Eight, Eight, Eight, Eight, Eight, Eight, Eight, Eight, Eight)
    public init() {
        let e: Eight = (0, 0, 0, 0, 0, 0, 0, 0)
        (sun_len, sun_family, sun_path) = (0, 0, (e, e, e, e, e, e, e, e, e, e, e, e, e))
    }
}
public struct addrinfo {
    public var ai_flags: Int32, ai_family: Int32, ai_socktype: Int32, ai_protocol: Int32, ai_addrlen: socklen_t
    public var ai_canonname: UnsafeMutablePointer<CChar>!, ai_addr: UnsafeMutablePointer<sockaddr>!, ai_next: UnsafeMutablePointer<addrinfo>!
    public init() { (ai_flags, ai_family, ai_socktype, ai_protocol, ai_addrlen, ai_canonname, ai_addr, ai_next) = (0, 0, 0, 0, 0, nil, nil, nil) }
    public init(ai_flags: Int32, ai_family: Int32, ai_socktype: Int32, ai_protocol: Int32, ai_addrlen: socklen_t, ai_canonname: UnsafeMutablePointer<CChar>!, ai_addr: UnsafeMutablePointer<sockaddr>!, ai_next: UnsafeMutablePointer<addrinfo>!) {
        (self.ai_flags, self.ai_family, self.ai_socktype, self.ai_protocol, self.ai_addrlen, self.ai_canonname, self.ai_addr, self.ai_next) = (ai_flags, ai_family, ai_socktype, ai_protocol, ai_addrlen, ai_canonname, ai_addr, ai_next)
    }
}
public struct pollfd {
    public var fd: Int32, events: Int16, revents: Int16
    public init() { (fd, events, revents) = (0, 0, 0) }
    public init(fd: Int32, events: Int16, revents: Int16) { (self.fd, self.events, self.revents) = (fd, events, revents) }
}
public struct timeval {
    public var tv_sec: Int, tv_usec: Int32
    /// C's structure ends where the next one would begin.
    private var pad: Int32 = 0
    public init() { (tv_sec, tv_usec) = (0, 0) }
    public init(tv_sec: Int, tv_usec: Int32) { (self.tv_sec, self.tv_usec) = (tv_sec, tv_usec) }
}
public struct linger {
    public var l_onoff: Int32, l_linger: Int32
    public init() { (l_onoff, l_linger) = (0, 0) }
    public init(l_onoff: Int32, l_linger: Int32) { (self.l_onoff, self.l_linger) = (l_onoff, l_linger) }
}

public let AF_UNSPEC: Int32 = 0, AF_UNIX: Int32 = 1, AF_LOCAL: Int32 = 1, AF_INET: Int32 = 2, AF_INET6: Int32 = 30, PF_UNSPEC: Int32 = 0, PF_UNIX: Int32 = 1, PF_LOCAL: Int32 = 1, PF_INET: Int32 = 2, PF_INET6: Int32 = 30
public let SOCK_STREAM: Int32 = 1, SOCK_DGRAM: Int32 = 2, SOCK_RAW: Int32 = 3, SOMAXCONN: Int32 = 128
public let IPPROTO_IP: Int32 = 0, IPPROTO_ICMP: Int32 = 1, IPPROTO_TCP: Int32 = 6, IPPROTO_UDP: Int32 = 17, IPPROTO_IPV6: Int32 = 41
public let SOL_SOCKET: Int32 = 0xFFFF, SO_DEBUG: Int32 = 1, SO_REUSEADDR: Int32 = 4, SO_KEEPALIVE: Int32 = 8, SO_BROADCAST: Int32 = 0x20, SO_LINGER: Int32 = 0x80, SO_LINGER_SEC: Int32 = 0x1080, SO_REUSEPORT: Int32 = 0x200
public let SO_SNDBUF: Int32 = 0x1001, SO_RCVBUF: Int32 = 0x1002, SO_SNDTIMEO: Int32 = 0x1005, SO_RCVTIMEO: Int32 = 0x1006, SO_ERROR: Int32 = 0x1007, SO_TYPE: Int32 = 0x1008, SO_NREAD: Int32 = 0x1020, SO_NOSIGPIPE: Int32 = 0x1022
public let TCP_NODELAY: Int32 = 1, TCP_KEEPALIVE: Int32 = 0x10, TCP_CONNECTIONTIMEOUT: Int32 = 0x20, TCP_KEEPINTVL: Int32 = 0x101, TCP_KEEPCNT: Int32 = 0x102, IPV6_V6ONLY: Int32 = 27, IPV6_UNICAST_HOPS: Int32 = 4
public let IP_TTL: Int32 = 4, IP_MULTICAST_IF: Int32 = 9, IP_MULTICAST_TTL: Int32 = 10, IP_MULTICAST_LOOP: Int32 = 11, IP_ADD_MEMBERSHIP: Int32 = 12, IP_DROP_MEMBERSHIP: Int32 = 13
public let SHUT_RD: Int32 = 0, SHUT_WR: Int32 = 1, SHUT_RDWR: Int32 = 2, MSG_OOB: Int32 = 1, MSG_PEEK: Int32 = 2, MSG_WAITALL: Int32 = 0x40, MSG_DONTWAIT: Int32 = 0x80, MSG_NOSIGNAL: Int32 = 0x80000
public let INADDR_ANY: in_addr_t = 0, INADDR_LOOPBACK: UInt32 = 0x7F00_0001, INADDR_BROADCAST: in_addr_t = 0xFFFF_FFFF, INADDR_NONE: in_addr_t = 0xFFFF_FFFF, INET_ADDRSTRLEN: Int32 = 16, INET6_ADDRSTRLEN: Int32 = 46
public let in6addr_any = in6_addr(), in6addr_loopback = in6_addr(__u6_addr: .init(__u6_addr32: (0, 0, 0, 0x0100_0000)))
public let POLLIN: Int32 = 1, POLLPRI: Int32 = 2, POLLOUT: Int32 = 4, POLLERR: Int32 = 8, POLLHUP: Int32 = 16, POLLNVAL: Int32 = 32, POLLRDNORM: Int32 = 0x40
public let F_DUPFD: Int32 = 0, F_GETFD: Int32 = 1, F_SETFD: Int32 = 2, F_GETFL: Int32 = 3, F_SETFL: Int32 = 4, F_SETNOSIGPIPE: Int32 = 73, FD_CLOEXEC: Int32 = 1
public let O_RDONLY: Int32 = 0, O_WRONLY: Int32 = 1, O_RDWR: Int32 = 2, O_NONBLOCK: Int32 = 4, O_APPEND: Int32 = 8, O_CREAT: Int32 = 0x200, O_TRUNC: Int32 = 0x400, O_EXCL: Int32 = 0x800, O_CLOEXEC: Int32 = 0x100_0000
public let AI_PASSIVE: Int32 = 1, AI_CANONNAME: Int32 = 2, AI_NUMERICHOST: Int32 = 4, AI_ALL: Int32 = 0x100, AI_V4MAPPED: Int32 = 0x800, AI_ADDRCONFIG: Int32 = 0x400, AI_NUMERICSERV: Int32 = 0x1000
public let NI_MAXHOST: Int32 = 1025, NI_MAXSERV: Int32 = 32, NI_NUMERICHOST: Int32 = 2, NI_NAMEREQD: Int32 = 4, NI_NUMERICSERV: Int32 = 8, NI_DGRAM: Int32 = 16
public let EAI_AGAIN: Int32 = 2, EAI_BADFLAGS: Int32 = 3, EAI_FAIL: Int32 = 4, EAI_FAMILY: Int32 = 5, EAI_MEMORY: Int32 = 6, EAI_NODATA: Int32 = 7, EAI_NONAME: Int32 = 8, EAI_SERVICE: Int32 = 9, EAI_SOCKTYPE: Int32 = 10, EAI_SYSTEM: Int32 = 11, EAI_BADHINTS: Int32 = 12, EAI_PROTOCOL: Int32 = 13, EAI_OVERFLOW: Int32 = 14
public let STDIN_FILENO: Int32 = 0, STDOUT_FILENO: Int32 = 1, STDERR_FILENO: Int32 = 2

// MARK: How the program sees a file

private struct Manner { var blocks = true, sends: UInt64 = 0, receives: UInt64 = 0, connecting = false }
/// The files that never block, though the program may think so
private var manners: [Int32: Manner] = [:]

@inline(__always) private func gave(_ r: Int) -> Int { if r < 0 { errno = Int32(-r); return -1 }; return r }
@inline(__always) private func gave(_ r: Int32) -> Int32 { if r < 0 { errno = -r; return -1 }; return r }
/// Goes on until the call has been done, or can't be: -35 is that it would have to wait.
private func done(_ file: Int32, _ events: UInt16, _ dont: Bool, _ call: () -> Int) -> Int {
    guard let manner = manners[file] else {
        // A file of somebody else's, that would hold up everybody
        if _look([(file, events)])[0] == 0 { _ = _waitFile(file, events) }
        return gave(call())
    }
    let time = events == 4 ? manner.sends : manner.receives, until = time == 0 ? UInt64.max : _now(0) &+ time
    while true {
        let r = call()
        if r != -35 || dont || !manner.blocks { return gave(r) }
        if _waitFile(file, events, until: until) == 0 { return gave(-35) }
        if manners[file] == nil { return gave(-9) }
    }
}
private func linux(_ a: UnsafePointer<sockaddr>, _ size: socklen_t) -> _Address {
    let raw = UnsafeRawBufferPointer(start: a, count: Int(size))
    var all = Array(raw), family = raw.count > 1 ? raw[1] : 0
    if family == 30 { family = 10 }
    if all.count > 1 { (all[0], all[1]) = (family, 0) }
    // A path ends at its zero, whatever comes after it.
    if family == 1, let end = all[2...].firstIndex(of: 0) { all = Array(all[...end]) }
    return _Address(raw: all)
}
private func give(_ a: _Address, _ to: UnsafeMutablePointer<sockaddr>?, _ size: UnsafeMutablePointer<socklen_t>?) {
    guard let to, let size else { return }
    var all = a.raw
    if all.count > 1 { (all[0], all[1]) = (UInt8(min(255, all.count)), a.isV6 ? 30 : UInt8(a.family)) }
    UnsafeMutableRawBufferPointer(start: to, count: Int(size.pointee)).copyBytes(from: all.prefix(Int(size.pointee)))
    size.pointee = socklen_t(all.count)
}
private func family(_ f: Int32) -> Int { return f == 30 ? 10 : Int(f) }

public func socket(_ domain: Int32, _ type: Int32, _ protocol: Int32) -> Int32 {
    let s = gave(_socket(family(domain), Int(type), Int(`protocol`)))
    if s >= 0 { manners[s] = Manner() }
    return s
}
public func socketpair(_ domain: Int32, _ type: Int32, _ protocol: Int32, _ two: UnsafeMutablePointer<Int32>!) -> Int32 {
    guard let (a, b) = _socketPair(family(domain), Int(type)) else { return gave(Int32(-102)) }
    (two[0], two[1], manners[a], manners[b]) = (a, b, Manner(), Manner())
    return 0
}
public func pipe(_ two: UnsafeMutablePointer<Int32>!) -> Int32 {
    guard let (a, b) = _pipe() else { return gave(Int32(-24)) }
    for one in [a, b] { _nonblocking(one); manners[one] = Manner() }
    (two[0], two[1]) = (a, b)
    return 0
}
public func bind(_ s: Int32, _ address: UnsafePointer<sockaddr>!, _ size: socklen_t) -> Int32 { return gave(_bind(s, linux(address, size))) }
public func listen(_ s: Int32, _ most: Int32) -> Int32 { return gave(_listen(s, most)) }
public func accept(_ s: Int32, _ from: UnsafeMutablePointer<sockaddr>!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 {
    var who: _Address?
    let r = Int32(done(s, 1, false) { let (r, a) = _accept(s); who = a; return Int(r) })
    if r >= 0 { manners[r] = Manner(); if let who { give(who, from, size) } }
    return r
}
public func connect(_ s: Int32, _ address: UnsafePointer<sockaddr>!, _ size: socklen_t) -> Int32 {
    let r = _beginConnect(s, linux(address, size))
    guard r == -36 || r == -37, manners[s]?.blocks ?? true else { return gave(r) }
    _ = _waitFile(s, 4)
    return gave(-_problem(s))
}
public func shutdown(_ s: Int32, _ how: Int32) -> Int32 { return gave(_shutdown(s, how)) }
private func flags(_ f: Int32) -> Int { return Int(f & 3) | (f & MSG_WAITALL != 0 ? 0x100 : 0) }
@discardableResult public func send(_ s: Int32, _ from: UnsafeRawPointer!, _ count: Int, _ flags: Int32) -> Int { return sendto(s, from, count, flags, nil, 0) }
@discardableResult public func sendto(_ s: Int32, _ from: UnsafeRawPointer!, _ count: Int, _ how: Int32, _ to: UnsafePointer<sockaddr>!, _ size: socklen_t) -> Int {
    let address = to.map { linux($0, size) }
    var gone = 0
    // A stream that blocks takes all of it.
    while true {
        let n = done(s, 4, how & MSG_DONTWAIT != 0) { _send(s, from + gone, count - gone, flags(how), to: address) }
        if n < 0 { return gone > 0 ? gone : n }
        gone += n
        if gone >= count || n == 0 || !(manners[s]?.blocks ?? false) || how & MSG_DONTWAIT != 0 { return gone }
    }
}
@discardableResult public func recv(_ s: Int32, _ into: UnsafeMutableRawPointer!, _ count: Int, _ how: Int32) -> Int {
    guard how & MSG_WAITALL != 0, how & (MSG_PEEK | MSG_DONTWAIT) == 0 else { return done(s, 1, how & MSG_DONTWAIT != 0) { _receive(s, into, count, flags(how)) } }
    var got = 0
    while got < count {
        let n = done(s, 1, false) { _receive(s, into + got, count - got) }
        if n < 0 && got == 0 { return n }
        if n <= 0 { break }
        got += n
    }
    return got
}
@discardableResult public func recvfrom(_ s: Int32, _ into: UnsafeMutableRawPointer!, _ count: Int, _ how: Int32, _ from: UnsafeMutablePointer<sockaddr>!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int {
    var who: _Address?
    let n = done(s, 1, how & MSG_DONTWAIT != 0) { let (n, a) = _receiveFrom(s, into, count, flags(how)); who = a; return n }
    if n >= 0, let who { give(who, from, size) }
    return n
}
public func getsockname(_ s: Int32, _ to: UnsafeMutablePointer<sockaddr>!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 {
    guard let a = _ownAddress(s) else { return gave(Int32(-9)) }
    give(a, to, size)
    return 0
}
public func getpeername(_ s: Int32, _ to: UnsafeMutablePointer<sockaddr>!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 {
    guard let a = _peerAddress(s) else { return gave(Int32(-57)) }
    give(a, to, size)
    return 0
}

/// Linux's level and name of an option; nil for one that it doesn't have.
private func option(_ level: Int32, _ name: Int32) -> (Int, Int)? {
    let all: [Int32: Int], own: Int
    switch level {
    case SOL_SOCKET: (own, all) = (1, [1: 1, 4: 2, 8: 9, 0x20: 6, 0x80: 13, 0x1080: 13, 0x200: 15, 0x1001: 7, 0x1002: 8, 0x1007: 4, 0x1008: 3])
    case IPPROTO_TCP: (own, all) = (6, [1: 1, 0x10: 4, 0x101: 5, 0x102: 6])
    case IPPROTO_IPV6: (own, all) = (41, [27: 26, 4: 16])
    case IPPROTO_IP: (own, all) = (0, [4: 2, 9: 32, 10: 33, 11: 34, 12: 35, 13: 36])
    default: return nil
    }
    return all[name].map { (own, $0) }
}
public func setsockopt(_ s: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeRawPointer!, _ size: socklen_t) -> Int32 {
    if level == SOL_SOCKET, name == SO_NOSIGPIPE { return 0 }
    if level == SOL_SOCKET, name == SO_SNDTIMEO || name == SO_RCVTIMEO {
        guard size >= 16, manners[s] != nil else { return gave(Int32(-22)) }
        let t = value.loadUnaligned(as: timeval.self), n = UInt64(max(0, t.tv_sec)) * 1_000_000_000 + UInt64(max(0, t.tv_usec)) * 1000
        if name == SO_SNDTIMEO { manners[s]!.sends = n } else { manners[s]!.receives = n }
        return 0
    }
    guard let (l, n) = option(level, name) else { return gave(Int32(-42)) }
    return gave(_setOption(s, l, n, value, Int(size)))
}
public func getsockopt(_ s: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeMutableRawPointer!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 {
    if level == SOL_SOCKET, name == SO_ERROR { value.storeBytes(of: _problem(s), as: Int32.self); size.pointee = 4; return 0 }
    if level == SOL_SOCKET, name == SO_NREAD { value.storeBytes(of: Int32(max(0, _native_waiting(s))), as: Int32.self); size.pointee = 4; return 0 }
    guard let (l, n) = option(level, name) else { return gave(Int32(-42)) }
    return gave(_option(s, l, n, value, size))
}

@discardableResult public func close(_ file: Int32) -> Int32 {
    manners[file] = nil
    return gave(_native_close(file))
}
@discardableResult public func read(_ file: Int32, _ into: UnsafeMutableRawPointer!, _ count: Int) -> Int { return done(file, 1, false) { _native_read(file, into, count) } }
@discardableResult public func write(_ file: Int32, _ from: UnsafeRawPointer!, _ count: Int) -> Int {
    if file == 1 || file == 2 { return gave(_native_write(file, from, count)) }
    var gone = 0
    while true {
        let n = done(file, 4, false) { _native_write(file, from + gone, count - gone) }
        if n < 0 { return gone > 0 ? gone : n }
        gone += n
        if gone >= count || n == 0 || !(manners[file]?.blocks ?? false) { return gone }
    }
}
public func fcntl(_ file: Int32, _ what: Int32) -> Int32 { return fcntl(file, what, Int32(0)) }
public func fcntl(_ file: Int32, _ what: Int32, _ value: Int32) -> Int32 {
    switch what {
    case F_GETFL:
        let r = _flagsOf(file)
        if r < 0 { return gave(r) }
        let waits = manners[file].map { !$0.blocks } ?? (r & 0o4000 != 0)
        return r & 3 | (waits ? O_NONBLOCK : 0) | (r & 0o2000 != 0 ? O_APPEND : 0)
    case F_SETFL:
        if manners[file] == nil {
            if value & O_NONBLOCK == 0 { return 0 }
            _nonblocking(file)
            manners[file] = Manner()
        }
        manners[file]!.blocks = value & O_NONBLOCK == 0
        return 0
    case F_GETFD: return FD_CLOEXEC
    case F_SETFD, F_SETNOSIGPIPE: return 0
    default: unready("fcntl(_, \(what))")
    }
}
public func poll(_ files: UnsafeMutablePointer<pollfd>!, _ count: nfds_t, _ timeout: Int32) -> Int32 {
    let all = (0..<Int(count)).map { (file: files[$0].fd, events: UInt16(bitPattern: files[$0].events & 7) | (files[$0].events & 0x40 != 0 ? 1 : 0)) }
    let until = timeout < 0 ? UInt64.max : _now(0) + UInt64(timeout) * 1_000_000
    var came = _look(all)
    while came.allSatisfy({ $0 == 0 }), _now(0) < until {
        _ = _waitFiles(all, until: until)
        came = _look(all)
    }
    for (i, one) in came.enumerated() { files[i].revents = Int16(bitPattern: one) | (one & 1 != 0 ? files[i].events & 0x40 : 0) }
    return Int32(came.filter { $0 != 0 }.count)
}

// MARK: Names and addresses

private func put(_ text: String, _ to: UnsafeMutablePointer<CChar>, _ room: Int) -> Bool {
    let bytes = Array(text.utf8)
    guard bytes.count < room else { return false }
    for (i, b) in bytes.enumerated() { to[i] = CChar(bitPattern: b) }
    to[bytes.count] = 0
    return true
}
public func inet_pton(_ family: Int32, _ text: UnsafePointer<CChar>!, _ to: UnsafeMutableRawPointer!) -> Int32 {
    guard family == AF_INET || family == AF_INET6 else { return gave(Int32(-47)) }
    guard let a = _Address(String(cString: text)), a.isV6 == (family == AF_INET6), a.scope == 0 else { return 0 }
    to.copyMemory(from: a.host, byteCount: a.host.count)
    return 1
}
public func inet_ntop(_ family: Int32, _ from: UnsafeRawPointer!, _ to: UnsafeMutablePointer<CChar>!, _ room: socklen_t) -> UnsafePointer<CChar>! {
    guard family == AF_INET || family == AF_INET6 else { _ = gave(Int32(-47)); return nil }
    let raw = Array(UnsafeRawBufferPointer(start: from, count: family == AF_INET ? 4 : 16))
    guard put((family == AF_INET ? _Address(v4: raw) : _Address(v6: raw)).text, to, Int(room)) else { _ = gave(Int32(-28)); return nil }
    return UnsafePointer(to)
}
public func inet_addr(_ text: UnsafePointer<CChar>!) -> in_addr_t { var a = in_addr(); return inet_aton(text, &a) == 1 ? a.s_addr : INADDR_NONE }
/// One to four numbers, the last of them for all the bytes that are left; each as C writes numbers.
public func inet_aton(_ text: UnsafePointer<CChar>!, _ to: UnsafeMutablePointer<in_addr>!) -> Int32 {
    let parts = String(cString: text).split(separator: ".", omittingEmptySubsequences: false)
    var numbers: [UInt32] = []
    for p in parts {
        let low = p.lowercased(), n = low.hasPrefix("0x") ? UInt32(low.dropFirst(2), radix: 16) : low.hasPrefix("0") && low.utf8.count > 1 ? UInt32(low.dropFirst(), radix: 8) : UInt32(low)
        guard let n else { return 0 }
        numbers.append(n)
    }
    guard (1...4).contains(numbers.count), numbers.dropLast().allSatisfy({ $0 < 256 }) else { return 0 }
    let last = numbers.last!, left = 32 - 8 * (numbers.count - 1)
    guard left == 32 || last < 1 << UInt32(left) else { return 0 }
    to.pointee.s_addr = (numbers.dropLast().enumerated().reduce(last) { $0 | $1.element << UInt32(24 - 8 * $1.offset) }).bigEndian
    return 1
}
public func inet_ntoa(_ a: in_addr) -> UnsafeMutablePointer<CChar>! { return lasting(withUnsafeBytes(of: a.s_addr) { _Address(v4: Array($0)) }.text) }
public func gethostname(_ to: UnsafeMutablePointer<CChar>!, _ room: Int) -> Int32 { return put(_hostName(), to, room) ? 0 : gave(Int32(-63)) }
public func if_nametoindex(_ name: String) -> UInt32 { return _wholeFile("/sys/class/net/\(name)/ifindex").flatMap { UInt32(String(decoding: $0.prefix { $0 != 10 }, as: UTF8.self)) } ?? 0 }
public func gai_strerror(_ code: Int32) -> UnsafePointer<CChar>! {
    let all = ["Unknown error", "Address family for nodename not supported", "Temporary failure in name resolution", "Invalid value for ai_flags", "Non-recoverable failure in name resolution", "ai_family not supported", "Memory allocation failure", "No address associated with nodename", "nodename nor servname provided, or not known", "servname not supported for ai_socktype", "ai_socktype not supported", "System error", "Bad hints", "ai_protocol not supported", "argument buffer overflow"]
    return UnsafePointer(lasting(code > 0 && Int(code) < all.count ? all[Int(code)] : "Unknown error"))
}
/// The few services that go by a name everywhere, before /etc/services is asked.
private func service(_ name: String) -> UInt16? {
    if let n = UInt16(name) { return n }
    if let n = ["http": 80, "https": 443, "ftp": 21, "ssh": 22, "domain": 53, "smtp": 25][name] { return UInt16(n) }
    for line in (_wholeFile("/etc/services") ?? []).split(separator: 10) {
        let words = line.prefix { $0 != 35 }.split { $0 == 32 || $0 == 9 }.map { String(decoding: $0, as: UTF8.self) }
        if words.count > 1, words[0] == name || words.dropFirst(2).contains(name) { return UInt16(words[1].prefix { $0 != "/" }) }
    }
    return nil
}
public func getaddrinfo(_ host: UnsafePointer<CChar>!, _ port: UnsafePointer<CChar>!, _ hints: UnsafePointer<addrinfo>!, _ out: UnsafeMutablePointer<UnsafeMutablePointer<addrinfo>?>!) -> Int32 {
    let h = hints?.pointee ?? addrinfo()
    if host == nil && port == nil { return EAI_NONAME }
    guard [AF_UNSPEC, AF_INET, AF_INET6].contains(h.ai_family) else { return EAI_FAMILY }
    var number: UInt16 = 0
    if let port, port.pointee != 0 { guard let n = service(String(cString: port)) else { return EAI_NONAME }; number = n }
    var all: [_Address] = [], name = ""
    if let host {
        name = String(cString: host)
        if let a = _Address(name) {
            all = [!a.isV6 && h.ai_family == AF_INET6 ? _Address(v6: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 255, 255] + a.host) : a]
        } else {
            if h.ai_flags & AI_NUMERICHOST != 0 { return EAI_NONAME }
            switch _addresses(of: name, v4: h.ai_family != AF_INET6, v6: h.ai_family != AF_INET) {
            case .success(let found): all = found
            case .failure(let e): return e.rawValue
            }
        }
    } else {
        let any = h.ai_flags & AI_PASSIVE != 0
        all = [_Address(v6: [UInt8](repeating: 0, count: 15) + [any ? 0 : 1]), _Address(v4: any ? [0, 0, 0, 0] : [127, 0, 0, 1])]
    }
    all = all.filter { h.ai_family == AF_UNSPEC || $0.isV6 == (h.ai_family == AF_INET6) }
    if all.isEmpty { return EAI_NONAME }
    let kinds: [(Int32, Int32)] = [(SOCK_DGRAM, IPPROTO_UDP), (SOCK_STREAM, IPPROTO_TCP)].filter { (h.ai_socktype == 0 || h.ai_socktype == $0.0) && (h.ai_protocol == 0 || h.ai_protocol == $0.1) }
    if kinds.isEmpty { return EAI_SOCKTYPE }
    var next: UnsafeMutablePointer<addrinfo>?
    for (i, a) in all.enumerated().reversed() {
        for (type, proto) in kinds.reversed() {
            var a = a
            a.port = number
            let one = UnsafeMutablePointer<addrinfo>.allocate(capacity: 1), room = UnsafeMutableRawPointer.allocate(byteCount: 28, alignment: 8)
            var size = socklen_t(28)
            give(a, room.assumingMemoryBound(to: sockaddr.self), &size)
            let canon = h.ai_flags & AI_CANONNAME != 0 && i == 0 && !name.isEmpty ? UnsafeMutablePointer<CChar>.allocate(capacity: name.utf8.count + 1) : nil
            if let canon { _ = put(name, canon, name.utf8.count + 1) }
            one.initialize(to: addrinfo(ai_flags: h.ai_flags, ai_family: a.isV6 ? AF_INET6 : AF_INET, ai_socktype: type, ai_protocol: proto, ai_addrlen: size, ai_canonname: canon, ai_addr: room.assumingMemoryBound(to: sockaddr.self), ai_next: next))
            next = one
        }
    }
    out.pointee = next
    return 0
}
public func freeaddrinfo(_ list: UnsafeMutablePointer<addrinfo>!) {
    var at = list
    while let one = at {
        at = one.pointee.ai_next
        one.pointee.ai_canonname?.deallocate()
        UnsafeMutableRawPointer(one.pointee.ai_addr)?.deallocate()
        one.deallocate()
    }
}
public func getnameinfo(_ address: UnsafePointer<sockaddr>!, _ size: socklen_t, _ host: UnsafeMutablePointer<CChar>!, _ room: socklen_t, _ service: UnsafeMutablePointer<CChar>!, _ room2: socklen_t, _ how: Int32) -> Int32 {
    let a = linux(address, size)
    guard a.family == 2 || a.isV6 else { return EAI_FAMILY }
    if let host, room > 0 {
        var said = a.text
        if how & NI_NUMERICHOST == 0 { if let name = _name(of: a) { said = name } else if how & NI_NAMEREQD != 0 { return EAI_NONAME } }
        if !put(said, host, Int(room)) { return EAI_OVERFLOW }
    }
    if let service, room2 > 0, !put("\(a.port)", service, Int(room2)) { return EAI_OVERFLOW }
    return 0
}

// MARK: Signals

public typealias sig_t = @convention(c) (Int32) -> Void
public let SIGHUP: Int32 = 1, SIGINT: Int32 = 2, SIGQUIT: Int32 = 3, SIGKILL: Int32 = 9, SIGPIPE: Int32 = 13, SIGALRM: Int32 = 14, SIGTERM: Int32 = 15, SIGCHLD: Int32 = 20, SIGUSR1: Int32 = 30, SIGUSR2: Int32 = 31
public let SIG_IGN: sig_t? = { _ in }, SIG_DFL: sig_t? = nil
/// Nobody here is ended by a pipe that broke: the call says so instead. What a program does with a signal of its own isn't there yet.
@discardableResult public func signal(_ which: Int32, _ what: sig_t?) -> sig_t? { return nil }
