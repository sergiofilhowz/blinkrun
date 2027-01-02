import Native

// Sockets, files by their numbers and names of machines, as C has them on Apple's systems. The structures have Apple's layout and the
// constants Apple's values; what the kernel is told is Linux's. A call that would hold up its thread leaves its stack instead: so every
// socket is without blocking for the kernel, and whether the program wanted that is kept here.

public typealias sa_family_t = UInt8
public typealias in_port_t = UInt16
public typealias in_addr_t = UInt32
public typealias socklen_t = UInt32
public typealias nfds_t = UInt32

@_foreign public struct sockaddr {
    public var sa_len: UInt8, sa_family: sa_family_t
    public var sa_data: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
    public init() { (sa_len, sa_family, sa_data) = (0, 0, (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) }
}
@_foreign public struct in_addr {
    public var s_addr: in_addr_t
    public init() { s_addr = 0 }
    public init(s_addr: in_addr_t) { self.s_addr = s_addr }
}
@_foreign public struct sockaddr_in {
    public var sin_len: UInt8, sin_family: sa_family_t, sin_port: in_port_t, sin_addr: in_addr
    public var sin_zero: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
    public init() { (sin_len, sin_family, sin_port, sin_addr, sin_zero) = (0, 0, 0, in_addr(), (0, 0, 0, 0, 0, 0, 0, 0)) }
    public init(sin_len: UInt8, sin_family: sa_family_t, sin_port: in_port_t, sin_addr: in_addr, sin_zero: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)) {
        (self.sin_len, self.sin_family, self.sin_port, self.sin_addr, self.sin_zero) = (sin_len, sin_family, sin_port, sin_addr, sin_zero)
    }
}
@_foreign public struct in6_addr {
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
@_foreign public struct sockaddr_in6 {
    public var sin6_len: UInt8, sin6_family: sa_family_t, sin6_port: in_port_t, sin6_flowinfo: UInt32, sin6_addr: in6_addr, sin6_scope_id: UInt32
    public init() { (sin6_len, sin6_family, sin6_port, sin6_flowinfo, sin6_addr, sin6_scope_id) = (0, 0, 0, 0, in6_addr(), 0) }
    public init(sin6_len: UInt8, sin6_family: sa_family_t, sin6_port: in_port_t, sin6_flowinfo: UInt32, sin6_addr: in6_addr, sin6_scope_id: UInt32) {
        (self.sin6_len, self.sin6_family, self.sin6_port, self.sin6_flowinfo, self.sin6_addr, self.sin6_scope_id) = (sin6_len, sin6_family, sin6_port, sin6_flowinfo, sin6_addr, sin6_scope_id)
    }
}
@_foreign public struct sockaddr_storage {
    public var ss_len: UInt8, ss_family: sa_family_t
    public var __ss_pad1: (CChar, CChar, CChar, CChar, CChar, CChar), __ss_align: Int64, __ss_pad2: _Text112
    public init() { self = _zeros() }
}
@_foreign public struct sockaddr_un {
    public var sun_len: UInt8, sun_family: sa_family_t, sun_path: _Text104
    public init() { self = _zeros() }
    public init(sun_len: UInt8, sun_family: sa_family_t, sun_path: _Text104) { (self.sun_len, self.sun_family, self.sun_path) = (sun_len, sun_family, sun_path) }
}
@_foreign public struct addrinfo {
    public var ai_flags: Int32, ai_family: Int32, ai_socktype: Int32, ai_protocol: Int32, ai_addrlen: socklen_t
    public var ai_canonname: UnsafeMutablePointer<CChar>!, ai_addr: UnsafeMutablePointer<sockaddr>!, ai_next: UnsafeMutablePointer<addrinfo>!
    public init() { (ai_flags, ai_family, ai_socktype, ai_protocol, ai_addrlen, ai_canonname, ai_addr, ai_next) = (0, 0, 0, 0, 0, nil, nil, nil) }
    public init(ai_flags: Int32, ai_family: Int32, ai_socktype: Int32, ai_protocol: Int32, ai_addrlen: socklen_t, ai_canonname: UnsafeMutablePointer<CChar>!, ai_addr: UnsafeMutablePointer<sockaddr>!, ai_next: UnsafeMutablePointer<addrinfo>!) {
        (self.ai_flags, self.ai_family, self.ai_socktype, self.ai_protocol, self.ai_addrlen, self.ai_canonname, self.ai_addr, self.ai_next) = (ai_flags, ai_family, ai_socktype, ai_protocol, ai_addrlen, ai_canonname, ai_addr, ai_next)
    }
}
@_foreign public struct pollfd {
    public var fd: Int32, events: Int16, revents: Int16
    public init() { (fd, events, revents) = (0, 0, 0) }
    public init(fd: Int32, events: Int16, revents: Int16) { (self.fd, self.events, self.revents) = (fd, events, revents) }
}
@_foreign public struct linger {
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
public let AI_PASSIVE: Int32 = 1, AI_CANONNAME: Int32 = 2, AI_NUMERICHOST: Int32 = 4, AI_ALL: Int32 = 0x100, AI_V4MAPPED: Int32 = 0x800, AI_ADDRCONFIG: Int32 = 0x400, AI_NUMERICSERV: Int32 = 0x1000
public let NI_MAXHOST: Int32 = 1025, NI_MAXSERV: Int32 = 32, NI_NUMERICHOST: Int32 = 2, NI_NAMEREQD: Int32 = 4, NI_NUMERICSERV: Int32 = 8, NI_DGRAM: Int32 = 16
public let EAI_AGAIN: Int32 = 2, EAI_BADFLAGS: Int32 = 3, EAI_FAIL: Int32 = 4, EAI_FAMILY: Int32 = 5, EAI_MEMORY: Int32 = 6, EAI_NODATA: Int32 = 7, EAI_NONAME: Int32 = 8, EAI_SERVICE: Int32 = 9, EAI_SOCKTYPE: Int32 = 10, EAI_SYSTEM: Int32 = 11, EAI_BADHINTS: Int32 = 12, EAI_PROTOCOL: Int32 = 13, EAI_OVERFLOW: Int32 = 14

// MARK: How the program sees a file

struct Manner {
    var blocks = true, signals = false, sends: UInt64 = 0, receives: UInt64 = 0
    /// Of a socket, with Apple's numbers; 0 of a pipe
    var family: Int32 = 0, type: Int32 = 0
    /// A stream that neither calls nor is called
    var isIdle = false, isListening = false
    /// What went wrong with it, as errno has it, when a queue of events has said so: for the next that reads, writes or asks
    var problem: Int32 = 0
    /// What options were set to, by level and name
    var said: [UInt64: Int32] = [:]
    /// Which of all that had its number it is, 0 of one that C has made
    private(set) var born = 0
    private static var made = 0
    /// The same of a file that has just begun
    var fresh: Manner { var m = self; Manner.made += 1; m.born = Manner.made; return m }
    var isDatagram: Bool { return type == SOCK_DGRAM }
}
/// The files that never block, though the program may think so. What it thinks is kept where C has it too, which may change it
/// or close the file: 1 that it blocks, 2 that it doesn't, and 0 of a file that isn't one of these, or is no more; and 4 more
/// that a `fork` closes it; and 8 more that the rest of what is known is of this file, and not of one that had its number before.
struct Manners {
    private var all: [Int32: Manner] = [:]
    private var known: UnsafeMutablePointer<UInt8>?
    private var ways: UnsafeMutablePointer<UInt8>? { return known ?? (UnsafeRawPointer(__error()!) + 16).load(as: UnsafeMutablePointer<UInt8>?.self) }
    private static let most = 1 << 20
    private mutating func make() {
        if known == nil { known = ways }
        if known != nil { return }
        known = UnsafeMutablePointer(bitPattern: _native_map(0, Manners.most, 3, 0x22, -1, 0))
        (UnsafeMutableRawPointer(__error()!) + 16).storeBytes(of: known, as: UnsafeMutablePointer<UInt8>?.self)
    }
    func closes(_ file: Int32) -> Bool { return file >= 0 && file < Manners.most && (ways?[Int(file)] ?? 0) & 4 != 0 }
    mutating func closes(_ file: Int32, _ is: Bool) {
        guard file >= 0, file < Manners.most, `is` || ways != nil else { return }
        make()
        known![Int(file)] = known![Int(file)] & 11 | (`is` ? 4 : 0)
    }
    subscript(file: Int32) -> Manner? {
        get {
            guard let ways, file >= 0, file < Manners.most, ways[Int(file)] & 3 != 0 else { return nil }
            // One that C has made of another
            var one = ways[Int(file)] & 8 != 0 ? all[file] ?? Manner() : Manner()
            one.blocks = ways[Int(file)] & 3 == 1
            return one
        }
        set {
            guard file >= 0, file < Manners.most, newValue != nil || ways != nil else { return }
            make()
            known![Int(file)] = known![Int(file)] & 4 | (newValue.map { $0.blocks ? 9 : 10 } ?? 0)
            all[file] = newValue
        }
    }
}
var manners = Manners()
private var tries = 0

/// Goes on until the call has been done, or can't be: -35 is that it would have to wait.
func done(_ file: Int32, _ events: UInt16, _ dont: Bool, _ call: () -> Int) -> Int {
    guard let manner = manners[file] else {
        // What is heard on a queue is asked with `kevent` only.
        if isQueue(file) { return done(-6) }
        // A file of somebody else's, that would hold up everybody, unless it is one that nobody is to wait for
        if _look([(file, events)])[0] == 0, !dont, _native_call(72, Int(file), 3) & 0o4000 == 0, _waitFile(file, events) & 32 != 0 { return done(-9) }
        return done(call())
    }
    if events == 4, manner.problem != 0 { return done(-Int(theProblem(file))) }
    let time = events == 4 ? manner.sends : manner.receives, until = time == 0 ? UInt64.max : _now(0) &+ time
    while true {
        var r = call()
        if r < 0 { r = named(r, manner, events) }
        if r <= 0, r == 0 || r == -35, let e = manners[file]?.problem, e != 0 { return done(-Int(theProblem(file))) }
        if r != -35 { return done(r) }
        if dont || !manner.blocks {
            // Who asks again and again, and never waits, lets others go on now and then.
            tries += 1
            if tries % 32 == 0 { _yieldStack() }
            return done(r)
        }
        if _waitFile(file, events, until: until) == 0 { return done(-35) }
        // It was closed meanwhile, and the number may be another's by now.
        if manners[file]?.born != manner.born { return done(manner.isListening ? -53 : -9) }
    }
}
/// Sockets say some of what goes wrong in other words than the kernel: to read from one in the file system that nobody is connected to makes no sense for
/// it, and one whose other end went without reading all is torn for it, where that is the end and no more.
private func named(_ r: Int, _ m: Manner, _ events: UInt16) -> Int {
    switch (r, m.family == AF_UNIX, events == 1) {
    case (-22, true, true): return -57
    case (-54, true, true): return 0
    case (-57, true, false) where m.isDatagram: return -39
    case (-61, true, false) where m.isDatagram: return -54
    case (-32, false, false) where m.isIdle: return -57
    default: return r
    }
}
/// What went wrong, which is told once
func theProblem(_ s: Int32) -> Int32 {
    guard let e = manners[s]?.problem, e != 0 else { return _problem(s) }
    manners[s]!.problem = 0
    return e
}
/// The same, and it stays to be told.
func problem(_ s: Int32) -> Int32 {
    guard let m = manners[s], m.family != 0 else { return 0 }
    if m.problem == 0 { manners[s]!.problem = _problem(s) }
    return manners[s]!.problem
}
func linux(_ a: UnsafeRawPointer, _ size: socklen_t) -> _Address {
    let raw = UnsafeRawBufferPointer(start: a, count: Int(size))
    var all = Array(raw), family = raw.count > 1 ? raw[1] : 0
    if family == 30 { family = 10 }
    if all.count > 1 { (all[0], all[1]) = (family, 0) }
    // A path ends at its zero, whatever comes after it.
    if family == 1, let end = all[2...].firstIndex(of: 0) { all = Array(all[...end]) }
    return _Address(raw: all)
}
func give(_ a: _Address, _ to: UnsafeMutableRawPointer?, _ size: UnsafeMutablePointer<socklen_t>?) {
    guard let to, let size else { return }
    var all = a.raw
    // A socket in the file system that has no name still says so at full length.
    if all.count == 2 { all += [UInt8](repeating: 0, count: 14) }
    if all.count > 1 { (all[0], all[1]) = (UInt8(min(255, all.count)), a.isV6 ? 30 : UInt8(a.family)) }
    UnsafeMutableRawBufferPointer(start: to, count: Int(size.pointee)).copyBytes(from: all.prefix(Int(size.pointee)))
    size.pointee = socklen_t(all.count)
}
private func family(_ f: Int32) -> Int { return f == 30 ? 10 : Int(f) }

public func socket(_ domain: Int32, _ type: Int32, _ protocol: Int32) -> Int32 {
    if domain == AF_VSOCK { return done(-ENODEV) }
    let s = done(_socket(family(domain), Int(type), Int(`protocol`)))
    if s >= 0 { manners[s] = Manner(family: domain, type: type, isIdle: type == SOCK_STREAM).fresh }
    return s
}
public func socketpair(_ domain: Int32, _ type: Int32, _ protocol: Int32, _ two: UnsafeMutablePointer<Int32>!) -> Int32 {
    guard let (a, b) = _socketPair(family(domain), Int(type)) else { return done(Int32(-102)) }
    (two[0], two[1], manners[a], manners[b]) = (a, b, Manner(family: domain, type: type).fresh, Manner(family: domain, type: type).fresh)
    return 0
}
public func pipe(_ two: UnsafeMutablePointer<Int32>!) -> Int32 {
    guard let (a, b) = _pipe() else { return done(Int32(-24)) }
    for one in [a, b] { _nonblocking(one); manners[one] = Manner().fresh }
    (two[0], two[1]) = (a, b)
    return 0
}
public func bind(_ s: Int32, _ address: UnsafePointer<sockaddr>!, _ size: socklen_t) -> Int32 {
    let r = _bind(s, linux(address, size))
    // One that has a name already isn't asked whether somebody else has the new one.
    return done(r == -48 && manners[s]?.family == AF_UNIX && (_ownAddress(s)?.raw.count ?? 0) > 2 ? -22 : r)
}
public func listen(_ s: Int32, _ most: Int32) -> Int32 {
    let r = done(_listen(s, most))
    if r == 0 { manners[s]?.isListening = true; awake(s) }
    return r
}
public func accept(_ s: Int32, _ from: UnsafeMutablePointer<sockaddr>!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 {
    var who: _Address?
    let r = Int32(done(s, 1, false) { let (r, a) = _accept(s); who = a; return Int(r) })
    guard r >= 0 else { return r }
    // It is as the one that took it in, but for waiting a time.
    var new = manners[s] ?? Manner()
    (new.isListening, new.sends, new.receives, new.problem) = (false, 0, 0, 0)
    manners[r] = new.fresh
    if let who { give(who, from, size) }
    return r
}
public func connect(_ s: Int32, _ address: UnsafePointer<sockaddr>!, _ size: socklen_t) -> Int32 {
    var r = _beginConnect(s, linux(address, size))
    // One in the file system whose line is full takes nobody, where the kernel says to try again.
    if r == -35, manners[s]?.family == AF_UNIX { r = _peerAddress(s) == nil ? -61 : -56 }
    awake(s)
    guard r == -36 || r == -37, manners[s]?.blocks ?? true else { return done(r) }
    let most = manners[s]?.said[key(IPPROTO_TCP, TCP_CONNECTIONTIMEOUT)] ?? 0
    if _waitFile(s, 4, until: most > 0 ? _now(0) + UInt64(most) * 1_000_000_000 : .max) == 0 { return done(-60) }
    return done(-_problem(s))
}
public func shutdown(_ s: Int32, _ how: Int32) -> Int32 { return done(manners[s]?.family == AF_UNIX && _peerAddress(s) == nil ? -57 : _shutdown(s, how)) }
func flags(_ f: Int32) -> Int { return Int(f & 7) | (f & MSG_WAITALL != 0 ? 0x100 : 0) | (f & MSG_EOR != 0 ? 0x80 : 0) }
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
    guard let a = _ownAddress(s) else { return done(Int32(-9)) }
    give(a, to, size)
    return 0
}
public func getpeername(_ s: Int32, _ to: UnsafeMutablePointer<sockaddr>!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 {
    guard let a = _peerAddress(s) else { return done(Int32(-57)) }
    give(a, to, size)
    return 0
}

@discardableResult public func close(_ file: Int32) -> Int32 {
    manners[file] = nil
    manners.closes(file, false)
    forget(file)
    _Files.closed(file)
    let r = _native_close(file)
    // Who waited for it goes on first.
    if r == 0, (UnsafeRawPointer(__error()!) + 72).load(as: Int.self) != 0 { _yieldStack() }
    return done(r)
}
@discardableResult public func read(_ file: Int32, _ into: UnsafeMutableRawPointer!, _ count: Int) -> Int { return done(file, 1, false) { _native_read(file, into, count) } }
@discardableResult public func write(_ file: Int32, _ from: UnsafeRawPointer!, _ count: Int) -> Int {
    if file == 1 || file == 2 { return done(_native_write(file, from, count)) }
    var gone = 0
    while true {
        let n = done(file, 4, false) { _native_write(file, from + gone, count - gone) }
        if n < 0 { return gone > 0 ? gone : n }
        gone += n
        if gone >= count || n == 0 || !(manners[file]?.blocks ?? false) { return gone }
    }
}
public func dup(_ file: Int32) -> Int32 { return fcntl(file, F_DUPFD, 0) }
@discardableResult public func dup2(_ from: Int32, _ to: Int32) -> Int32 {
    let r = Int32(done(_native_call(33, Int(from), Int(to))))
    if r >= 0, from != to { forget(r); manners[r] = manners[from]?.fresh; manners.closes(r, false) }
    return r
}
public func poll(_ files: UnsafeMutablePointer<pollfd>!, _ count: nfds_t, _ timeout: Int32) -> Int32 {
    var all = (0..<Int(count)).map { i -> (file: Int32, events: UInt16) in
        let events = Int32(files[i].events)
        let own = (events & toRead != 0 ? 1 : 0) | (events & toWrite != 0 ? 4 : 0) | events & 2 | (events & (toRead | POLLHUP) != 0 ? noMore : 0)
        return (events == 0 ? -1 : files[i].fd, UInt16(own))
    }
    // All is asked of each file; only what this one wants is waited for.
    var asked = all.map { (file: $0.file, events: UInt16(noMore | 7)) }
    let until = timeout < 0 ? UInt64.max : _now(0) + UInt64(timeout) * 1_000_000
    while true {
        var out: Int32 = 0, isFresh = false
        for (i, came) in _look(asked).enumerated() {
            let told = all[i].file < 0 ? 0 : asTold(Int32(files[i].events), Int32(came))
            files[i].revents = Int16(told ?? 0)
            if told == nil { isFresh = true } else if told != 0 { out += 1 }
        }
        if out != 0 || _now(0) >= until { return out }
        // The kernel would say all the time that a socket that has called nobody is over.
        if isFresh { _rest(until: min(until, _now(0) + 10_000_000)); continue }
        // Nothing more is heard of a file that is closed meanwhile.
        for (i, came) in _waitFiles(all, until: until).enumerated() where came & 32 != 0 && all[i].file >= 0 { (all[i].file, asked[i].file) = (-1, -1) }
    }
}
private let toRead: Int32 = 0xC3, toWrite: Int32 = 0x104, noMore: Int32 = 0x2000
/// What the kernel says, as Apple's does: the end is only told to who asks for what has ended, and who is told that isn't told that
/// it may write. Nothing: a socket that hasn't called anybody, which has nothing to say yet.
private func asTold(_ events: Int32, _ came: Int32) -> Int32? {
    if came & POLLNVAL != 0 { return POLLNVAL }
    if came & 0x14 == 0x14, came & (noMore | 8) == 0 { return nil }
    let ended = came & (noMore | 0x18) != 0, over = came & 0x18 != 0
    let out = (ended ? events & toRead : came & 1 != 0 ? events & 0x41 : 0) | came & events & 2
    if ended && events & (toRead | POLLHUP) != 0 || over && events & (toWrite | POLLHUP) != 0 { return out | POLLHUP }
    return came & 4 != 0 ? out | events & toWrite : out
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
    guard family == AF_INET || family == AF_INET6 else { return done(Int32(-47)) }
    guard let a = _Address(String(cString: text)), a.isV6 == (family == AF_INET6), a.scope == 0 else { return 0 }
    to.copyMemory(from: a.host, byteCount: a.host.count)
    return 1
}
public func inet_ntop(_ family: Int32, _ from: UnsafeRawPointer!, _ to: UnsafeMutablePointer<CChar>!, _ room: socklen_t) -> UnsafePointer<CChar>! {
    guard family == AF_INET || family == AF_INET6 else { _ = done(Int32(-47)); return nil }
    let raw = Array(UnsafeRawBufferPointer(start: from, count: family == AF_INET ? 4 : 16))
    guard put((family == AF_INET ? _Address(v4: raw) : _Address(v6: raw)).text, to, Int(room)) else { _ = done(Int32(-28)); return nil }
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
private var kept: [String: UnsafeMutablePointer<CChar>] = [:]
/// Text as C has it, that stays: each is made once.
private func lasting(_ text: String) -> UnsafeMutablePointer<CChar> {
    if let one = kept[text] { return one }
    let p = strdup(text)!
    kept[text] = p
    return p
}
public func inet_ntoa(_ a: in_addr) -> UnsafeMutablePointer<CChar>! { return lasting(withUnsafeBytes(of: a.s_addr) { _Address(v4: Array($0)) }.text) }
public func gethostname(_ to: UnsafeMutablePointer<CChar>!, _ room: Int) -> Int32 { return put(_hostName(), to, room) ? 0 : done(Int32(-63)) }
public func gai_strerror(_ code: Int32) -> UnsafePointer<CChar>! {
    let all = ["Unknown error", "Address family for nodename not supported", "Temporary failure in name resolution", "Invalid value for ai_flags", "Non-recoverable failure in name resolution", "ai_family not supported", "Memory allocation failure", "No address associated with nodename", "nodename nor servname provided, or not known", "servname not supported for ai_socktype", "ai_socktype not supported", "System error", "Bad hints", "ai_protocol not supported", "argument buffer overflow"]
    return UnsafePointer(lasting(code > 0 && Int(code) < all.count ? all[Int(code)] : "Unknown error"))
}
/// The few services that go by a name everywhere, and then those of /etc/services: the names of each, its port and what it goes over
private func services(_ fits: ([String], UInt16, String) -> Bool) -> ([String], UInt16, String)? {
    for (name, n) in [("http", 80), ("https", 443), ("ftp", 21), ("ssh", 22), ("domain", 53), ("smtp", 25)] as [(String, UInt16)] { for way in ["tcp", "udp"] where fits([name], n, way) { return ([name], n, way) } }
    for line in (_wholeFile("/etc/services") ?? []).split(separator: 10) {
        let words = line.prefix { $0 != 35 }.split { $0 == 32 || $0 == 9 }.map { String(decoding: $0, as: UTF8.self) }
        guard words.count > 1, let cut = words[1].firstIndex(of: "/"), let n = UInt16(words[1][..<cut]) else { continue }
        let one = ([words[0]] + words.dropFirst(2), n, String(words[1][words[1].index(after: cut)...]))
        if fits(one.0, one.1, one.2) { return one }
    }
    return nil
}
private func service(_ name: String) -> UInt16? { UInt16(name) ?? services { names, _, _ in names.contains(name) }?.1 }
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

// Who asked for an address before there was `getaddrinfo` gets one at a time, until the next call.

@_foreign public struct hostent {
    public var h_name: UnsafeMutablePointer<CChar>!, h_aliases: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!, h_addrtype: Int32, h_length: Int32, h_addr_list: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!
    public init() { self = _zeros() }
    public init(h_name: UnsafeMutablePointer<CChar>!, h_aliases: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!, h_addrtype: Int32, h_length: Int32, h_addr_list: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!) {
        (self.h_name, self.h_aliases, self.h_addrtype, self.h_length, self.h_addr_list) = (h_name, h_aliases, h_addrtype, h_length, h_addr_list)
    }
}
@_foreign @_layout(24, 8) public struct protoent {
    public var p_name: UnsafeMutablePointer<CChar>!, p_aliases: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!, p_proto: Int32
    public init() { self = _zeros() }
    public init(p_name: UnsafeMutablePointer<CChar>!, p_aliases: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!, p_proto: Int32) { (self.p_name, self.p_aliases, self.p_proto) = (p_name, p_aliases, p_proto) }
}
@_foreign public struct servent {
    public var s_name: UnsafeMutablePointer<CChar>!, s_aliases: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!, s_port: Int32, s_proto: UnsafeMutablePointer<CChar>!
    public init() { self = _zeros() }
    public init(s_name: UnsafeMutablePointer<CChar>!, s_aliases: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!, s_port: Int32, s_proto: UnsafeMutablePointer<CChar>!) { (self.s_name, self.s_aliases, self.s_port, self.s_proto) = (s_name, s_aliases, s_port, s_proto) }
}
public var h_errno: Int32 = 0
private typealias Names = UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>
private func list(_ all: [UnsafeMutablePointer<CChar>]) -> Names {
    let out = Names.allocate(capacity: all.count + 1)
    for (i, one) in all.enumerated() { (out + i).initialize(to: one) }
    (out + all.count).initialize(to: nil)
    return out
}
private let host = UnsafeMutablePointer<hostent>.allocate(capacity: 1), proto = UnsafeMutablePointer<protoent>.allocate(capacity: 1)
private let served = UnsafeMutablePointer<servent>.allocate(capacity: 1)
private var hostRoom: [UnsafeMutableRawPointer] = [], protoRoom: Names?, servedRoom: Names?
public func gethostbyname(_ name: UnsafePointer<CChar>!) -> UnsafeMutablePointer<hostent>! { return gethostbyname2(name, AF_INET) }
public func gethostbyname2(_ name: UnsafePointer<CChar>!, _ family: Int32) -> UnsafeMutablePointer<hostent>! {
    var hints = addrinfo(), found: UnsafeMutablePointer<addrinfo>?
    (hints.ai_family, hints.ai_socktype) = (family, SOCK_STREAM)
    let text = String(cString: name)
    var number = in_addr()
    // `1.2` is one too, by the old rules.
    let isNumber = family == AF_INET && inet_aton(name, &number) != 0
    let wrong = text.isEmpty || family == AF_INET && text.contains(":") ? EAI_NONAME : getaddrinfo(isNumber ? UnsafePointer(inet_ntoa(number)) : name, nil, &hints, &found)
    guard wrong == 0 else { h_errno = wrong == EAI_AGAIN ? 2 : wrong == EAI_NONAME ? 1 : 3; return nil }
    defer { freeaddrinfo(found) }
    hostRoom.forEach { $0.deallocate() }
    let (size, at) = family == AF_INET6 ? (16, 8) : (4, 4)
    var all: [UnsafeMutablePointer<CChar>] = [], next = found
    while let one = next {
        let room = UnsafeMutablePointer<CChar>.allocate(capacity: size)
        memcpy(room, UnsafeRawPointer(one.pointee.ai_addr) + at, size)
        all.append(room)
        next = one.pointee.ai_next
    }
    let (addresses, aliases) = (list(all), list([]))
    hostRoom = all.map { UnsafeMutableRawPointer($0) } + [UnsafeMutableRawPointer(addresses), UnsafeMutableRawPointer(aliases)]
    let shown = !isNumber && _Address(text) == nil ? text.lowercased() : text
    host.initialize(to: hostent(h_name: lasting(shown), h_aliases: aliases, h_addrtype: family, h_length: Int32(size), h_addr_list: addresses))
    h_errno = 0
    return host
}
private func protocolWhere(_ fits: ([String], Int32) -> Bool) -> UnsafeMutablePointer<protoent>! {
    let all: [([String], Int32)] = [(["ip", "IP"], 0), (["icmp", "ICMP"], 1), (["igmp", "IGMP"], 2), (["tcp", "TCP"], 6), (["udp", "UDP"], 17), (["ipv6", "IPV6"], 41), (["ipv6-icmp", "IPV6-ICMP", "icmp6"], 58)]
    guard let (names, n) = all.first(where: { fits($0.0, $0.1) }) else { return nil }
    protoRoom?.deallocate()
    protoRoom = list(names.dropFirst().map(lasting))
    proto.initialize(to: protoent(p_name: lasting(names[0]), p_aliases: protoRoom, p_proto: n))
    return proto
}
public func getprotobyname(_ name: UnsafePointer<CChar>!) -> UnsafeMutablePointer<protoent>! { let name = String(cString: name); return protocolWhere { names, _ in names.contains(name) } }
public func getprotobynumber(_ number: Int32) -> UnsafeMutablePointer<protoent>! { return protocolWhere { $1 == number } }
private func serviceWhere(_ way: UnsafePointer<CChar>?, _ fits: ([String], UInt16) -> Bool) -> UnsafeMutablePointer<servent>! {
    let way = way.map { String(cString: $0) }
    guard let (names, n, over) = services({ (way == nil || way == $2) && fits($0, $1) }) else { return nil }
    servedRoom?.deallocate()
    servedRoom = list(names.dropFirst().map(lasting))
    served.initialize(to: servent(s_name: lasting(names[0]), s_aliases: servedRoom, s_port: Int32(n.bigEndian), s_proto: lasting(over)))
    return served
}
public func getservbyname(_ name: UnsafePointer<CChar>!, _ way: UnsafePointer<CChar>!) -> UnsafeMutablePointer<servent>! { let name = String(cString: name); return serviceWhere(way) { names, _ in names.contains(name) } }
public func getservbyport(_ port: Int32, _ way: UnsafePointer<CChar>!) -> UnsafeMutablePointer<servent>! { let n = UInt16(bigEndian: UInt16(truncatingIfNeeded: port)); return serviceWhere(way) { $1 == n } }
