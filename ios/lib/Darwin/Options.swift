import Native

// What sockets and files are told to be: `setsockopt`, `getsockopt`, `fcntl` and `ioctl`, with Apple's numbers. What a program set is kept
// here and told back as Apple's systems tell it, and Linux is told of what it can do for it.

func key(_ level: Int32, _ name: Int32) -> UInt64 { return UInt64(UInt32(bitPattern: level)) << 32 | UInt64(UInt32(bitPattern: name)) }

/// An option that is one number.
private struct Option {
    /// What it is when nobody has set it, and what is told of one that is either on or off
    var first: Int32 = 0, on: Int32?
    /// Linux's level and name, if it has one
    var level = 0, name = 0
    init(_ level: Int = 0, _ name: Int = 0, on: Int32? = nil, first: Int32 = 0) { (self.level, self.name, self.on, self.first) = (level, name, on, first) }
}
private let ofSockets: [Int32: Option] = [
    SO_DEBUG: Option(on: 1), SO_REUSEADDR: Option(1, 2, on: 4), SO_KEEPALIVE: Option(1, 9, on: 8), SO_DONTROUTE: Option(1, 5, on: 0x10), SO_BROADCAST: Option(1, 6, on: 0x20), SO_USELOOPBACK: Option(on: 0x40),
    SO_OOBINLINE: Option(1, 10, on: 0x100), SO_REUSEPORT: Option(1, 15, on: 0x200), SO_TIMESTAMP: Option(1, 29, on: 0x400), SO_SNDLOWAT: Option(first: 2048), SO_RCVLOWAT: Option(1, 18, first: 1),
    SO_SNDBUF: Option(1, 7), SO_RCVBUF: Option(1, 8), SO_NOSIGPIPE: Option(on: 1),
]
private let ofTCP: [Int32: Option] = [
    TCP_NODELAY: Option(6, 1, on: 4), TCP_MAXSEG: Option(6, 2), TCP_NOPUSH: Option(6, 3, on: 0x1000), TCP_NOOPT: Option(on: 8), TCP_KEEPALIVE: Option(6, 4, first: 7200), TCP_KEEPINTVL: Option(6, 5, first: 75), TCP_KEEPCNT: Option(6, 6, first: 8),
    TCP_CONNECTIONTIMEOUT: Option(), TCP_RXT_CONNDROPTIME: Option(6, 18), TCP_RXT_FINDROP: Option(on: 1), TCP_SENDMOREACKS: Option(), TCP_ENABLE_ECN: Option(), TCP_FASTOPEN: Option(6, 23), TCP_NOTSENT_LOWAT: Option(6, 25),
]
private let ofIP: [Int32: Option] = [
    IP_TOS: Option(0, 1), IP_TTL: Option(0, 2, first: 64), IP_RECVTOS: Option(0, 13, on: 1), IP_RECVTTL: Option(0, 12, on: 1), IP_PKTINFO: Option(0, 8, on: 1), IP_DONTFRAG: Option(0, 10, on: 1), IP_BOUND_IF: Option(1, 62), IP_PORTRANGE: Option(),
    IP_MULTICAST_IFINDEX: Option(0, 32), IP_MULTICAST_TTL: Option(0, 33, first: 1), IP_MULTICAST_LOOP: Option(0, 34, on: 1, first: 1),
]
/// IPV6_RECVHOPLIMIT, IPV6_PKTINFO, IPV6_RECVPKTINFO and IPV6_DONTFRAG, which Apple's headers show to few
private let hopLimits: Int32 = 37, packetInfo: Int32 = 46, packetInfos: Int32 = 61, dontFragment: Int32 = 62
private let ofIPv6: [Int32: Option] = [
    IPV6_V6ONLY: Option(41, 26, on: 1), IPV6_UNICAST_HOPS: Option(41, 16, first: -1), IPV6_MULTICAST_IF: Option(41, 17), IPV6_MULTICAST_HOPS: Option(41, 18, first: 1), IPV6_MULTICAST_LOOP: Option(41, 19, on: 1, first: 1),
    IPV6_RECVTCLASS: Option(41, 66, on: 1), IPV6_TCLASS: Option(41, 67), IPV6_BOUND_IF: Option(1, 62), hopLimits: Option(41, 51, on: 1), packetInfos: Option(41, 49, on: 1), dontFragment: Option(41, 62, on: 1),
]
/// The option, or what is wrong with asking for it
private func option(_ m: Manner, _ level: Int32, _ name: Int32) -> (Option?, Int32) {
    switch level {
    case SOL_SOCKET: return (ofSockets[name], ENOPROTOOPT)
    case IPPROTO_TCP where m.family != AF_UNIX: return m.type == SOCK_STREAM ? (ofTCP[name], ENOPROTOOPT) : (nil, EINVAL)
    case IPPROTO_IP where m.family == AF_INET:
        if m.type == SOCK_STREAM, [IP_MULTICAST_IF, IP_MULTICAST_IFINDEX, IP_MULTICAST_TTL, IP_MULTICAST_LOOP].contains(name) { return (nil, EOPNOTSUPP) }
        return (ofIP[name], ENOPROTOOPT)
    case IPPROTO_IPV6 where m.family == AF_INET6:
        if m.type == SOCK_STREAM, [IPV6_MULTICAST_IF, IPV6_MULTICAST_HOPS, IPV6_MULTICAST_LOOP].contains(name) { return (nil, EOPNOTSUPP) }
        return (ofIPv6[name], ENOPROTOOPT)
    default: return (nil, m.family == AF_UNIX ? EOPNOTSUPP : EINVAL)
    }
}
private func isSocket(_ s: Int32) -> Int32 { return _native_call(72, Int(s), 1) < 0 ? EBADF : ENOTSOCK }
func first(_ s: Int32, _ m: Manner, _ level: Int32, _ name: Int32) -> Int32 {
    if level == SOL_SOCKET, name == SO_SNDBUF || name == SO_RCVBUF {
        let sends = name == SO_SNDBUF
        if m.family == AF_UNIX { return m.type == SOCK_STREAM ? 8192 : sends ? 2048 : 4096 }
        return m.type == SOCK_STREAM ? 131072 : sends ? 9216 : 786896
    }
    if level == SOL_SOCKET, name == SO_SNDLOWAT, m.family == AF_UNIX, m.isDatagram { return 1 }
    if level == IPPROTO_TCP, name == TCP_MAXSEG {
        var n: Int32 = 0, size: UInt32 = 4
        return !m.isIdle && !m.isListening && _option(s, 6, 2, &n, &size) >= 0 ? n : m.family == AF_INET6 ? 1024 : 512
    }
    return 0
}

@discardableResult public func setsockopt(_ s: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeRawPointer!, _ size: socklen_t) -> Int32 {
    guard let m = manners[s], m.family != 0 else { return done(-isSocket(s)) }
    guard let value else { return done(-EFAULT) }
    switch (level, name) {
    case (SOL_SOCKET, SO_SNDTIMEO), (SOL_SOCKET, SO_RCVTIMEO):
        guard size >= 16 else { return done(-EINVAL) }
        let t = value.loadUnaligned(as: timeval.self)
        guard t.tv_sec >= 0, t.tv_usec >= 0, t.tv_usec < 1_000_000 else { return done(-EDOM) }
        let n = UInt64(t.tv_sec) &* 1_000_000_000 &+ UInt64(t.tv_usec) * 1000
        if name == SO_SNDTIMEO { manners[s]!.sends = n } else { manners[s]!.receives = n }
        // For C, which asks the system
        _ = _setOption(s, 1, name == SO_SNDTIMEO ? 21 : 20, [Int(t.tv_sec), Int(t.tv_usec)], 16)
        return 0
    case (SOL_SOCKET, SO_LINGER), (SOL_SOCKET, SO_LINGER_SEC):
        guard size >= 8 else { return done(-EINVAL) }
        // One of them counts hundredths of a second, and Linux seconds.
        let l = value.loadUnaligned(as: linger.self), ticks = name == SO_LINGER ? l.l_linger : l.l_linger &* 100
        manners[s]!.said[key(level, SO_LINGER)] = l.l_onoff == 0 ? -1 - ticks : ticks
        let two: [Int32] = [l.l_onoff, (ticks + 99) / 100]
        return done(_setOption(s, 1, 13, two, 8))
    case (IPPROTO_IP, IP_ADD_MEMBERSHIP), (IPPROTO_IP, IP_DROP_MEMBERSHIP), (IPPROTO_IP, IP_MULTICAST_IF):
        guard m.family == AF_INET else { return done(-EINVAL) }
        guard m.type != SOCK_STREAM else { return done(-EOPNOTSUPP) }
        guard size >= (name == IP_MULTICAST_IF ? 4 : 8) else { return done(-EINVAL) }
        return done(_setOption(s, 0, name == IP_MULTICAST_IF ? 32 : name == IP_ADD_MEMBERSHIP ? 35 : 36, value, Int(size)))
    case (IPPROTO_IPV6, IPV6_JOIN_GROUP), (IPPROTO_IPV6, IPV6_LEAVE_GROUP):
        guard m.family == AF_INET6, size >= 20 else { return done(-EINVAL) }
        return done(_setOption(s, 41, name == IPV6_JOIN_GROUP ? 20 : 21, value, 20))
    default: break
    }
    let (found, wrong) = option(m, level, name)
    guard let one = found else { return done(-wrong) }
    var v: Int32
    if size >= 4 { v = value.loadUnaligned(as: Int32.self) } else if size == 1, level == IPPROTO_IP, name == IP_MULTICAST_TTL || name == IP_MULTICAST_LOOP { v = Int32(value.load(as: UInt8.self)) } else { return done(-EINVAL) }
    if let on = one.on { v = v == 0 ? 0 : on }
    switch (level, name) {
    case (IPPROTO_IPV6, IPV6_MULTICAST_IF) where v == 0: return done(-EINVAL)
    case (IPPROTO_IPV6, IPV6_MULTICAST_LOOP) where value.loadUnaligned(as: UInt32.self) > 1: return done(-EINVAL)
    case (IPPROTO_TCP, TCP_FASTOPEN) where !m.isListening: return done(-EINVAL)
    case (IPPROTO_IPV6, dontFragment) where m.type == SOCK_STREAM: v = 0
    case (SOL_SOCKET, SO_RCVLOWAT): v = min(v, m.said[key(level, SO_RCVBUF)] ?? first(s, m, level, SO_RCVBUF))
    case (SOL_SOCKET, SO_SNDLOWAT): v = min(v, m.said[key(level, SO_SNDBUF)] ?? first(s, m, level, SO_SNDBUF))
    case (SOL_SOCKET, SO_SNDBUF), (SOL_SOCKET, SO_RCVBUF):
        guard v > 0 else { return done(-EINVAL) }
        // What a socket waits for is never more than what it holds.
        let low = key(level, name == SO_SNDBUF ? SO_SNDLOWAT : SO_RCVLOWAT)
        if let most = m.said[low], most > v { manners[s]!.said[low] = v }
    default: break
    }
    if one.name != 0 {
        var told = v
        if one.on != nil, v != 0 { told = one.name == 10 && one.level == 0 ? 2 : 1 }
        // Nothing, for some, is as it was at first.
        if level == IPPROTO_TCP, v == 0, one.first != 0 { (v, told) = (one.first, one.first) }
        if level == IPPROTO_TCP, name == TCP_RXT_CONNDROPTIME { told = v &* 1000 }
        let r: Int32
        if level == IPPROTO_IP, name == IP_MULTICAST_IFINDEX {
            let all: [Int32] = [0, 0, v]
            r = _setOption(s, 0, 32, all, 12)
        } else {
            r = _setOption(s, one.level, one.name, told)
        }
        // Linux lets no packet leave without a hop to go, lets only some change what a socket is bound to, and has less to say of those of this
        // machine alone.
        if r < 0, !(v == 0 && level != SOL_SOCKET), r != -EPERM, m.family != AF_UNIX { return done(r) }
    }
    manners[s]!.said[key(level, name)] = v
    return 0
}
public func getsockopt(_ s: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeMutableRawPointer!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 {
    guard let m = manners[s], m.family != 0 else { return done(-isSocket(s)) }
    guard let value, let size else { return done(-EFAULT) }
    func tell<T>(_ x: T) -> Int32 {
        let n = min(Int(size.pointee), MemoryLayout<T>.size)
        withUnsafeBytes(of: x) { value.copyMemory(from: $0.baseAddress!, byteCount: n) }
        size.pointee = socklen_t(n)
        return 0
    }
    switch (level, name) {
    case (SOL_SOCKET, SO_ERROR): return tell(theProblem(s))
    case (SOL_SOCKET, SO_TYPE): return tell(m.type)
    case (SOL_SOCKET, SO_NREAD): return tell(Int32(max(0, _native_waiting(s))))
    case (SOL_SOCKET, SO_NWRITE): return tell(unsent(s))
    case (SOL_SOCKET, SO_SNDTIMEO), (SOL_SOCKET, SO_RCVTIMEO):
        let n = name == SO_SNDTIMEO ? m.sends : m.receives
        // As two words, so that what a `timeval` leaves empty is 0.
        return tell((Int(n / 1_000_000_000), Int(n % 1_000_000_000 / 1000)))
    case (SOL_SOCKET, SO_LINGER), (SOL_SOCKET, SO_LINGER_SEC):
        let n = m.said[key(level, SO_LINGER)] ?? -1, ticks = n < 0 ? -1 - n : n
        return tell(linger(l_onoff: n < 0 ? 0 : 1, l_linger: name == SO_LINGER ? ticks : ticks / 100))
    case (IPPROTO_IP, IP_MULTICAST_IF) where m.family == AF_INET && m.type != SOCK_STREAM:
        var a = in_addr(), n: UInt32 = 4
        let r = _option(s, 0, 32, &a, &n)
        return r < 0 ? done(r) : tell(a)
    case (IPPROTO_TCP, TCP_CONNECTION_INFO) where m.family != AF_UNIX && m.type == SOCK_STREAM: return tell(connection(s))
    case (IPPROTO_TCP, TCP_FASTOPEN) where !m.isListening && m.family != AF_UNIX && m.type == SOCK_STREAM: return done(-ENOTSUP)
    default: break
    }
    let (found, wrong) = option(m, level, name)
    guard let one = found else { return done(-wrong) }
    let v = m.said[key(level, name)] ?? (one.first != 0 ? one.first : first(s, m, level, name))
    if size.pointee < 4, size.pointee > 0, level == IPPROTO_IP { return tell(UInt8(truncatingIfNeeded: v)) }
    return tell(v)
}
/// How much is on its way out of a socket
func unsent(_ s: Int32) -> Int32 {
    var n: Int32 = 0
    return withUnsafeMutablePointer(to: &n) { _native_call(16, Int(s), 0x5411, Int(bitPattern: $0)) } < 0 ? 0 : n
}

@_foreign public struct tcp_connection_info {
    public var tcpi_state: UInt8 = 0, tcpi_snd_wscale: UInt8 = 0, tcpi_rcv_wscale: UInt8 = 0, __pad1: UInt8 = 0
    public var tcpi_options: UInt32 = 0, tcpi_flags: UInt32 = 0, tcpi_rto: UInt32 = 0, tcpi_maxseg: UInt32 = 0, tcpi_snd_ssthresh: UInt32 = 0, tcpi_snd_cwnd: UInt32 = 0, tcpi_snd_wnd: UInt32 = 0, tcpi_snd_sbbytes: UInt32 = 0
    public var tcpi_rcv_wnd: UInt32 = 0, tcpi_rttcur: UInt32 = 0, tcpi_srtt: UInt32 = 0, tcpi_rttvar: UInt32 = 0
    private var fast: UInt32 = 0
    public var tcpi_txpackets: UInt64 = 0, tcpi_txbytes: UInt64 = 0, tcpi_txretransmitbytes: UInt64 = 0, tcpi_rxpackets: UInt64 = 0, tcpi_rxbytes: UInt64 = 0, tcpi_rxoutoforderbytes: UInt64 = 0, tcpi_txretransmitpackets: UInt64 = 0
    private func bits(_ at: UInt32, _ n: UInt32) -> UInt32 { return fast >> at & (1 << n - 1) }
    private mutating func set(_ at: UInt32, _ n: UInt32, _ v: UInt32) { fast = fast & ~((1 << n - 1) << at) | (v & (1 << n - 1)) << at }
    public var tcpi_tfo_cookie_req: UInt32 { get { bits(0, 1) } set { set(0, 1, newValue) } }
    public var tcpi_tfo_cookie_rcv: UInt32 { get { bits(1, 1) } set { set(1, 1, newValue) } }
    public var tcpi_tfo_syn_loss: UInt32 { get { bits(2, 1) } set { set(2, 1, newValue) } }
    public var tcpi_tfo_syn_data_sent: UInt32 { get { bits(3, 1) } set { set(3, 1, newValue) } }
    public var tcpi_tfo_syn_data_acked: UInt32 { get { bits(4, 1) } set { set(4, 1, newValue) } }
    public var tcpi_tfo_syn_data_rcv: UInt32 { get { bits(5, 1) } set { set(5, 1, newValue) } }
    public var tcpi_tfo_cookie_req_rcv: UInt32 { get { bits(6, 1) } set { set(6, 1, newValue) } }
    public var tcpi_tfo_cookie_sent: UInt32 { get { bits(7, 1) } set { set(7, 1, newValue) } }
    public var tcpi_tfo_cookie_invalid: UInt32 { get { bits(8, 1) } set { set(8, 1, newValue) } }
    public var tcpi_tfo_cookie_wrong: UInt32 { get { bits(9, 1) } set { set(9, 1, newValue) } }
    public var tcpi_tfo_no_cookie_rcv: UInt32 { get { bits(10, 1) } set { set(10, 1, newValue) } }
    public var tcpi_tfo_heuristics_disable: UInt32 { get { bits(11, 1) } set { set(11, 1, newValue) } }
    public var tcpi_tfo_send_blackhole: UInt32 { get { bits(12, 1) } set { set(12, 1, newValue) } }
    public var tcpi_tfo_recv_blackhole: UInt32 { get { bits(13, 1) } set { set(13, 1, newValue) } }
    public var tcpi_tfo_onebyte_proxy: UInt32 { get { bits(14, 1) } set { set(14, 1, newValue) } }
    public var __pad2: UInt32 { get { bits(15, 17) } set { set(15, 17, newValue) } }
    public init() {}
}
/// What `struct tcp_info` of Linux's says, in Apple's words
private func connection(_ s: Int32) -> tcp_connection_info {
    var all = [UInt32](repeating: 0, count: 64), size: UInt32 = 256, info = tcp_connection_info()
    guard _option(s, 6, 11, &all, &size) >= 0 else { return info }
    func long(_ at: Int) -> UInt64 { return UInt64(all[at]) | UInt64(all[at + 1]) << 32 }
    let state = Int(all[0] & 255), options = all[1] & 255
    info.tcpi_state = [0, 4, 2, 3, 6, 9, 10, 0, 5, 8, 1, 7, 3][min(state, 12)]
    (info.tcpi_snd_wscale, info.tcpi_rcv_wscale) = (UInt8(all[1] >> 8 & 15), UInt8(all[1] >> 12 & 15))
    // When, which came and how wide it is have a bit of their own in both.
    info.tcpi_options = (options & 1) | (options & 2) | (options & 4) | (options & 8)
    info.tcpi_maxseg = all[4]
    // Linux counts a window in packets, and times in millionths.
    info.tcpi_snd_cwnd = all[20] &* all[4]
    info.tcpi_snd_ssthresh = all[19] >= 0x7FFF_FFFF ? 1_073_725_440 : all[19] &* all[4]
    (info.tcpi_rto, info.tcpi_srtt, info.tcpi_rttcur, info.tcpi_rttvar) = (state == 10 ? 0 : all[2] / 1000, all[17] / 1000, all[17] / 1000, all[18] / 1000)
    (info.tcpi_snd_sbbytes, info.tcpi_rcv_wnd) = (UInt32(unsent(s)), all[23])
    if size >= 232 {
        (info.tcpi_txpackets, info.tcpi_rxpackets) = (UInt64(all[34]), UInt64(all[35]))
        (info.tcpi_rxbytes, info.tcpi_txbytes, info.tcpi_txretransmitbytes, info.tcpi_snd_wnd) = (long(32), long(50), long(52), all[57])
        info.tcpi_txretransmitpackets = UInt64(all[25])
    }
    return info
}

// MARK: Files

public let O_RDONLY: Int32 = 0, O_WRONLY: Int32 = 1, O_RDWR: Int32 = 2, O_ACCMODE: Int32 = 3, O_NONBLOCK: Int32 = 4, O_NDELAY: Int32 = 4, O_APPEND: Int32 = 8, O_SHLOCK: Int32 = 0x10, O_EXLOCK: Int32 = 0x20, O_ASYNC: Int32 = 0x40
public let O_SYNC: Int32 = 0x80, O_FSYNC: Int32 = 0x80, O_NOFOLLOW: Int32 = 0x100, O_CREAT: Int32 = 0x200, O_TRUNC: Int32 = 0x400, O_EXCL: Int32 = 0x800, O_EVTONLY: Int32 = 0x8000, O_NOCTTY: Int32 = 0x20000
public let O_DIRECTORY: Int32 = 0x100000, O_SYMLINK: Int32 = 0x200000, O_DSYNC: Int32 = 0x400000, O_CLOEXEC: Int32 = 0x1000000, O_NOFOLLOW_ANY: Int32 = 0x20000000
public let F_DUPFD: Int32 = 0, F_GETFD: Int32 = 1, F_SETFD: Int32 = 2, F_GETFL: Int32 = 3, F_SETFL: Int32 = 4, F_GETOWN: Int32 = 5, F_SETOWN: Int32 = 6, F_GETLK: Int32 = 7, F_SETLK: Int32 = 8, F_SETLKW: Int32 = 9
public let F_RDADVISE: Int32 = 44, F_RDAHEAD: Int32 = 45, F_NOCACHE: Int32 = 48, F_GETPATH: Int32 = 50, F_FULLFSYNC: Int32 = 51, F_DUPFD_CLOEXEC: Int32 = 67, F_SETNOSIGPIPE: Int32 = 73, F_GETNOSIGPIPE: Int32 = 74, F_BARRIERFSYNC: Int32 = 85
public let F_RDLCK: Int32 = 1, F_UNLCK: Int32 = 2, F_WRLCK: Int32 = 3, FD_CLOEXEC: Int32 = 1
/// How a file is opened, with Apple's bits and Linux's
private let ways: [(Int32, Int32)] = [
    (O_NONBLOCK, 0o4000), (O_APPEND, 0o2000), (O_ASYNC, 0o20000), (O_SYNC, 0o4010000), (O_NOFOLLOW, 0o400000), (O_CREAT, 0o100), (O_TRUNC, 0o1000), (O_EXCL, 0o200), (O_NOCTTY, 0o400), (O_DIRECTORY, 0o200000), (O_SYMLINK, 0o10400000), (O_DSYNC, 0o10000), (O_CLOEXEC, 0o2000000),
]
private func linux(_ flags: Int32) -> Int32 { return ways.reduce(flags & O_ACCMODE) { flags & $1.0 != 0 ? $0 | $1.1 : $0 } }
private func apple(_ flags: Int32) -> Int32 { return ways.reduce(flags & O_ACCMODE) { flags & $1.1 == $1.1 ? $0 | $1.0 : $0 } }

public func open(_ path: UnsafePointer<CChar>, _ flags: Int32) -> Int32 { return open(path, flags, 0) }
public func open(_ path: UnsafePointer<CChar>, _ flags: Int32, _ mode: mode_t) -> Int32 {
    let file = _native_open(String(cString: path), linux(flags), Int32(mode))
    manners.closes(file, flags & 0x0800_0000 != 0)
    guard file >= 0, flags & (O_SHLOCK | O_EXLOCK) != 0 else { return done(file) }
    guard flock(file, (flags & O_EXLOCK != 0 ? LOCK_EX : LOCK_SH) | (flags & O_NONBLOCK != 0 ? LOCK_NB : 0)) == 0 else { close(file); return done(-EWOULDBLOCK) }
    return file
}

public let AT_FDCWD: Int32 = -2, AT_EACCESS: Int32 = 0x10, AT_SYMLINK_NOFOLLOW: Int32 = 0x20, AT_SYMLINK_FOLLOW: Int32 = 0x40, AT_REMOVEDIR: Int32 = 0x80
public func openat(_ folder: Int32, _ path: UnsafePointer<CChar>, _ flags: Int32) -> Int32 { return openat(folder, path, flags, 0) }
public func openat(_ folder: Int32, _ path: UnsafePointer<CChar>, _ flags: Int32, _ mode: mode_t) -> Int32 {
    if folder == AT_FDCWD || path.pointee == 47 { return open(path, flags, mode) }
    guard let at = _native_readlink("/proc/self/fd/\(folder)") else { return done(-EBADF) }
    return open(at + "/" + String(cString: path), flags, mode)
}

@_foreign public struct flock {
    public var l_start: off_t, l_len: off_t, l_pid: pid_t, l_type: Int16, l_whence: Int16
    public init() { (l_start, l_len, l_pid, l_type, l_whence) = (0, 0, 0, 0, 0) }
    public init(l_start: off_t, l_len: off_t, l_pid: pid_t, l_type: Int16, l_whence: Int16) { (self.l_start, self.l_len, self.l_pid, self.l_type, self.l_whence) = (l_start, l_len, l_pid, l_type, l_whence) }
}
@discardableResult public func fcntl(_ file: Int32, _ what: Int32) -> Int32 { return fcntl(file, what, 0) }
@discardableResult public func fcntl(_ file: Int32, _ what: Int32, _ value: Int32) -> Int32 {
    let native: Int32
    switch what {
    case F_FULLFSYNC, F_BARRIERFSYNC: return fsync(file)
    // No process here gets a SIGPIPE.
    case F_SETNOSIGPIPE, F_GETNOSIGPIPE: return manners[file]?.family ?? 0 != 0 ? what == F_SETNOSIGPIPE ? setsockopt(file, SOL_SOCKET, SO_NOSIGPIPE, [value], 4) : manners[file]!.said[key(SOL_SOCKET, SO_NOSIGPIPE)] ?? 0 : 0
    // How the system reads ahead is its own business.
    case F_NOCACHE, F_RDAHEAD: return Int32(min(0, done(_native_call(72, Int(file), 1))))
    case F_SETFL:
        guard manners[file] != nil else { return Int32(done(_native_call(72, Int(file), 4, Int(linux(value))))) }
        manners[file]!.blocks = value & O_NONBLOCK == 0
        // (Nobody gets the signal: it is only remembered.)
        manners[file]!.signals = value & O_ASYNC != 0
        return 0
    case F_GETFL:
        let r = Int32(done(_native_call(72, Int(file), 3)))
        guard r >= 0 else { return r }
        return manners[file].map { ($0.blocks ? apple(r) & ~O_NONBLOCK : apple(r)) | ($0.signals ? O_ASYNC : 0) } ?? apple(r)
    // A file that a `fork` is to close, which no process here does: that is only remembered.
    case F_GETFD:
        let r = Int32(done(_native_call(72, Int(file), 1)))
        return r < 0 ? r : r | (manners.closes(file) ? 2 : 0)
    case F_SETFD:
        let r = Int32(done(_native_call(72, Int(file), 2, Int(value & FD_CLOEXEC))))
        if r >= 0 { manners.closes(file, value & 2 != 0) }
        return r
    case F_DUPFD, 115: native = 0
    case F_DUPFD_CLOEXEC: native = 1030
    case F_GETOWN: native = 9
    case F_SETOWN: native = 8
    default: unready("fcntl(…, \(what))")
    }
    let r = Int32(done(_native_call(72, Int(file), Int(native), Int(value))))
    if r >= 0, what == F_DUPFD || what == F_DUPFD_CLOEXEC || what == 115 {
        manners[r] = manners[file]?.fresh
        manners.closes(r, what == 115)
    }
    return r
}
@discardableResult public func fcntl(_ file: Int32, _ what: Int32, _ at: UnsafeMutableRawPointer) -> Int32 {
    switch what {
    case F_GETPATH:
        guard let path = _native_readlink("/proc/self/fd/\(file)") else { return done(-EBADF) }
        strcpy(at.assumingMemoryBound(to: CChar.self), path)
        return 0
    case F_RDADVISE: return 0
    case F_GETLK, F_SETLK, F_SETLKW:
        let lock = at.assumingMemoryBound(to: flock.self), l = lock.pointee
        // `struct flock` of Linux's: the kind and from where, with 0 to read, 1 to write and 2 for none, and then the rest
        var words: [Int] = [Int(l.l_type == Int16(F_RDLCK) ? 0 : l.l_type == Int16(F_WRLCK) ? 1 : 2) | Int(l.l_whence) << 16, Int(l.l_start), Int(l.l_len), 0]
        var next = _now(0)
        while true {
            let r = words.withUnsafeMutableBytes { _native_call(72, Int(file), what == F_GETLK ? 5 : 6, Int(bitPattern: $0.baseAddress!)) }
            if what == F_SETLKW, r == -35 || r == -13 { next += 2_000_000; _rest(until: next); continue }
            if r >= 0, what == F_GETLK {
                let kind = words[0] & 0xFFFF
                if kind == 2 { lock.pointee.l_type = Int16(F_UNLCK) } else { lock.pointee = flock(l_start: off_t(words[1]), l_len: off_t(words[2]), l_pid: pid_t(truncatingIfNeeded: words[3]), l_type: Int16(kind == 0 ? F_RDLCK : F_WRLCK), l_whence: Int16(words[0] >> 16 & 0xFFFF)) }
            }
            return Int32(done(r == -13 ? -35 : r))
        }
    default: unready("fcntl(…, \(what), …)")
    }
}

// MARK: ioctl

@_foreign public struct winsize {
    public var ws_row: UInt16, ws_col: UInt16, ws_xpixel: UInt16, ws_ypixel: UInt16
    public init() { (ws_row, ws_col, ws_xpixel, ws_ypixel) = (0, 0, 0, 0) }
    public init(ws_row: UInt16, ws_col: UInt16, ws_xpixel: UInt16, ws_ypixel: UInt16) { (self.ws_row, self.ws_col, self.ws_xpixel, self.ws_ypixel) = (ws_row, ws_col, ws_xpixel, ws_ypixel) }
}
public let TIOCGWINSZ: UInt = 0x4008_7468, TIOCSWINSZ: UInt = 0x8008_7467, TIOCOUTQ: UInt = 0x4004_7473
/// How much there is to read, and whether a file blocks: C's headers make them of other numbers, and Swift doesn't see them.
private let bytesToRead: UInt = 0x4004_667F, blocksNot: UInt = 0x8004_667E
@discardableResult public func ioctl(_ file: Int32, _ what: UInt, _ at: UnsafeMutableRawPointer) -> Int32 {
    switch what {
    case bytesToRead, TIOCOUTQ: return Int32(done(_native_call(16, Int(file), what == TIOCOUTQ ? 0x5411 : 0x541B, Int(bitPattern: at))))
    case blocksNot:
        let on = at.loadUnaligned(as: Int32.self) != 0, was = fcntl(file, F_GETFL)
        return was < 0 ? was : fcntl(file, F_SETFL, on ? was | O_NONBLOCK : was & ~O_NONBLOCK)
    case TIOCGWINSZ, TIOCSWINSZ: return Int32(done(_native_call(16, Int(file), what == TIOCGWINSZ ? 0x5413 : 0x5414, Int(bitPattern: at))))
    default: unready("ioctl(…, 0x\(String(what, radix: 16)), …)")
    }
}
@discardableResult public func ioctl(_ file: Int32, _ what: UInt, _ value: Int32) -> Int32 { unready("ioctl(…, 0x\(String(what, radix: 16)), \(value))") }
@discardableResult public func ioctl(_ file: Int32, _ what: UInt) -> Int32 { unready("ioctl(…, 0x\(String(what, radix: 16)))") }
