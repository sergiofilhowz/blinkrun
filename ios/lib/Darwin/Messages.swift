import Native

// Messages in pieces, and what goes along with them: `sendmsg`, `recvmsg`, `readv`, `writev` and `sendfile`. The structures are Apple's,
// down to how what goes along is laid out (12 bytes before each part, at multiples of 4); Linux's (16, at multiples of 8) are made of
// them in a room of their own, which nobody else needs meanwhile: there is one thread, and no call of these waits with it in hand.

@_foreign public struct iovec {
    public var iov_base: UnsafeMutableRawPointer!, iov_len: Int
    public init() { (iov_base, iov_len) = (nil, 0) }
    public init(iov_base: UnsafeMutableRawPointer!, iov_len: Int) { (self.iov_base, self.iov_len) = (iov_base, iov_len) }
}
@_foreign public struct msghdr {
    public var msg_name: UnsafeMutableRawPointer!, msg_namelen: socklen_t, msg_iov: UnsafeMutablePointer<iovec>!, msg_iovlen: Int32
    public var msg_control: UnsafeMutableRawPointer!, msg_controllen: socklen_t, msg_flags: Int32
    public init() { (msg_name, msg_namelen, msg_iov, msg_iovlen, msg_control, msg_controllen, msg_flags) = (nil, 0, nil, 0, nil, 0, 0) }
    public init(msg_name: UnsafeMutableRawPointer!, msg_namelen: socklen_t, msg_iov: UnsafeMutablePointer<iovec>!, msg_iovlen: Int32, msg_control: UnsafeMutableRawPointer!, msg_controllen: socklen_t, msg_flags: Int32) {
        (self.msg_name, self.msg_namelen, self.msg_iov, self.msg_iovlen) = (msg_name, msg_namelen, msg_iov, msg_iovlen)
        (self.msg_control, self.msg_controllen, self.msg_flags) = (msg_control, msg_controllen, msg_flags)
    }
}
@_foreign public struct cmsghdr {
    public var cmsg_len: socklen_t, cmsg_level: Int32, cmsg_type: Int32
    public init() { (cmsg_len, cmsg_level, cmsg_type) = (0, 0, 0) }
    public init(cmsg_len: socklen_t, cmsg_level: Int32, cmsg_type: Int32) { (self.cmsg_len, self.cmsg_level, self.cmsg_type) = (cmsg_len, cmsg_level, cmsg_type) }
}
@_foreign @_layout(32, 8) public struct sf_hdtr {
    public var headers: UnsafeMutablePointer<iovec>!, hdr_cnt: Int32, trailers: UnsafeMutablePointer<iovec>!, trl_cnt: Int32
    public init() { (headers, hdr_cnt, trailers, trl_cnt) = (nil, 0, nil, 0) }
    public init(headers: UnsafeMutablePointer<iovec>!, hdr_cnt: Int32, trailers: UnsafeMutablePointer<iovec>!, trl_cnt: Int32) { (self.headers, self.hdr_cnt, self.trailers, self.trl_cnt) = (headers, hdr_cnt, trailers, trl_cnt) }
}
@_foreign public struct in_pktinfo {
    public var ipi_ifindex: UInt32, ipi_spec_dst: in_addr, ipi_addr: in_addr
    public init() { (ipi_ifindex, ipi_spec_dst, ipi_addr) = (0, in_addr(), in_addr()) }
    public init(ipi_ifindex: UInt32, ipi_spec_dst: in_addr, ipi_addr: in_addr) { (self.ipi_ifindex, self.ipi_spec_dst, self.ipi_addr) = (ipi_ifindex, ipi_spec_dst, ipi_addr) }
}
@_foreign public struct in6_pktinfo {
    public var ipi6_addr: in6_addr, ipi6_ifindex: UInt32
    public init() { (ipi6_addr, ipi6_ifindex) = (in6_addr(), 0) }
    public init(ipi6_addr: in6_addr, ipi6_ifindex: UInt32) { (self.ipi6_addr, self.ipi6_ifindex) = (ipi6_addr, ipi6_ifindex) }
}
@_foreign public struct ip_mreq {
    public var imr_multiaddr: in_addr, imr_interface: in_addr
    public init() { (imr_multiaddr, imr_interface) = (in_addr(), in_addr()) }
    public init(imr_multiaddr: in_addr, imr_interface: in_addr) { (self.imr_multiaddr, self.imr_interface) = (imr_multiaddr, imr_interface) }
}
@_foreign public struct ipv6_mreq {
    public var ipv6mr_multiaddr: in6_addr, ipv6mr_interface: UInt32
    public init() { (ipv6mr_multiaddr, ipv6mr_interface) = (in6_addr(), 0) }
    public init(ipv6mr_multiaddr: in6_addr, ipv6mr_interface: UInt32) { (self.ipv6mr_multiaddr, self.ipv6mr_interface) = (ipv6mr_multiaddr, ipv6mr_interface) }
}
/// Of a socket to a machine within this one, which no iPhone has: `socket` says so.
@_foreign @_layout(12, 1) public struct sockaddr_vm {
    public var svm_len: UInt8, svm_family: sa_family_t, svm_reserved1: UInt16, svm_port: UInt32, svm_cid: UInt32
    public init() { (svm_len, svm_family, svm_reserved1, svm_port, svm_cid) = (0, 0, 0, 0, 0) }
    public init(svm_len: UInt8, svm_family: sa_family_t, svm_reserved1: UInt16, svm_port: UInt32, svm_cid: UInt32) {
        (self.svm_len, self.svm_family, self.svm_reserved1, self.svm_port, self.svm_cid) = (svm_len, svm_family, svm_reserved1, svm_port, svm_cid)
    }
}
public let SCM_RIGHTS: Int32 = 1, SCM_TIMESTAMP: Int32 = 2, SCM_CREDS: Int32 = 3, SCM_TIMESTAMP_MONOTONIC: Int32 = 4

// MARK: What goes along

/// What Linux calls each kind, in the order that they come along in
private let kinds: [(level: Int32, type: Int32, linux: Int, name: Int)] = [
    (SOL_SOCKET, SCM_RIGHTS, 1, 1), (SOL_SOCKET, SCM_TIMESTAMP, 1, 29), (IPPROTO_IP, IP_RECVTTL, 0, 2), (IPPROTO_IP, IP_PKTINFO, 0, 8), (IPPROTO_IP, IP_RECVTOS, 0, 1), (IPPROTO_IP, IP_TOS, 0, 1),
    (IPPROTO_IPV6, 46, 41, 50), (IPPROTO_IPV6, 47, 41, 52), (IPPROTO_IPV6, IPV6_TCLASS, 41, 67),
]
/// Room for a `struct msghdr` of Linux's, for an address and for what goes along
private let room = UnsafeMutableRawPointer.allocate(byteCount: 64 + 128 + most, alignment: 16), most = 8192
private var beside: UnsafeMutableRawPointer { return room + 192 }

/// Puts what goes along in Linux's way; how much it is, or -errno.
private func lay(_ from: UnsafeRawPointer, _ count: Int) -> Int {
    var at = 0, to = 0
    while at + 12 <= count {
        let h = from.loadUnaligned(fromByteOffset: at, as: cmsghdr.self), size = Int(h.cmsg_len) - 12
        guard size >= 0, at + 12 + size <= count, to + 16 + size + 8 <= most else { return -Int(EINVAL) }
        guard let kind = kinds.first(where: { $0.level == h.cmsg_level && $0.type == h.cmsg_type }) else { at += 12 + (size + 3) & ~3; continue }
        beside.storeBytes(of: 16 + size, toByteOffset: to, as: Int.self)
        beside.storeBytes(of: Int32(kind.linux), toByteOffset: to + 8, as: Int32.self)
        beside.storeBytes(of: Int32(kind.name), toByteOffset: to + 12, as: Int32.self)
        (beside + to + 16).copyMemory(from: from + at + 12, byteCount: size)
        to += 16 + (size + 7) & ~7
        at += 12 + (size + 3) & ~3
    }
    return to
}
/// Puts what came along in Apple's way; how much it is, and whether one of them was cut.
private func unlay(_ count: Int, _ to: UnsafeMutableRawPointer?, _ size: Int) -> (Int, Bool) {
    var at = 0, came: [(rank: Int, data: UnsafeMutableRawPointer, length: Int)] = []
    while at + 16 <= count {
        let length = beside.load(fromByteOffset: at, as: Int.self) - 16, level = Int(beside.load(fromByteOffset: at + 8, as: Int32.self)), name = Int(beside.load(fromByteOffset: at + 12, as: Int32.self))
        let data = beside + at + 16
        guard length >= 0 else { break }
        at += 16 + (length + 7) & ~7
        guard let rank = kinds.firstIndex(where: { $0.linux == level && $0.name == name }) else { continue }
        // How many hops are left is four bytes there, and here one.
        came.append((rank, data, level == 0 && name == 2 ? 1 : length))
        if level == 1, name == 1 {
            for i in 0..<length / 4 { take(data.load(fromByteOffset: i * 4, as: Int32.self)) }
        } else if level == 1 {
            let s = data.load(as: Int.self), us = data.load(fromByteOffset: 8, as: Int.self)
            data.storeBytes(of: (s, us), as: (Int, Int).self)
        }
    }
    guard let to else { return (0, false) }
    var n = 0
    if came.count > 1 { came.sort { $0.rank < $1.rank } }
    for one in came where n < size {
        // All of a part but for its last gap is there, or it is cut.
        var h = cmsghdr(cmsg_len: socklen_t(12 + one.length), cmsg_level: kinds[one.rank].level, cmsg_type: kinds[one.rank].type)
        (to + n).copyMemory(from: &h, byteCount: min(12, size - n))
        if size - n > 12 { (to + n + 12).copyMemory(from: one.data, byteCount: min(one.length, size - n - 12)) }
        if n + 12 + (one.length + 3) & ~3 > size { return (size, true) }
        n += 12 + (one.length + 3) & ~3
    }
    return (n, false)
}
/// A file that another program, or this one, sent: it never blocks for the kernel, as all others.
private func take(_ file: Int32) {
    guard manners[file] == nil else { return }
    var kind: Int32 = 0, size: UInt32 = 4, family: Int32 = 0
    let isSocket = _option(file, 1, 3, &kind, &size) >= 0
    if isSocket { size = 4; _ = _option(file, 1, 39, &family, &size) } else { guard _native_stat(file).first.map({ mode_t($0) & S_IFMT }) == S_IFIFO else { return } }
    manners[file] = Manner(blocks: _flagsOf(file) & 0o4000 == 0, family: isSocket ? (family == 10 ? AF_INET6 : family) : 0, type: kind)
    _nonblocking(file)
}

@discardableResult public func sendmsg(_ s: Int32, _ message: UnsafePointer<msghdr>!, _ how: Int32) -> Int {
    let m = message.pointee
    guard m.msg_iovlen >= 0, m.msg_iovlen <= IOV_MAX else { return done(-Int(EMSGSIZE)) }
    let address = m.msg_name.map { linux($0, m.msg_namelen) }
    return all(s, m.msg_iov, Int(m.msg_iovlen), how & MSG_DONTWAIT != 0) { pieces, count, isFirst in
        var along = 0
        if isFirst, let control = m.msg_control, m.msg_controllen > 0 { along = lay(control, Int(m.msg_controllen)) }
        if along < 0 { return along }
        let words = room.assumingMemoryBound(to: Int.self), name = room + 64
        if let address { address.raw.withUnsafeBytes { name.copyMemory(from: $0.baseAddress!, byteCount: min(128, $0.count)) } }
        (words[0], words[1], words[2], words[3]) = (address == nil ? 0 : Int(bitPattern: name), address?.raw.count ?? 0, Int(bitPattern: pieces), count)
        (words[4], words[5], words[6]) = (along == 0 ? 0 : Int(bitPattern: beside), along, 0)
        return _native_call(46, Int(s), Int(bitPattern: room), flags(how) | 0x4000)
    }
}
@discardableResult public func recvmsg(_ s: Int32, _ message: UnsafeMutablePointer<msghdr>!, _ how: Int32) -> Int {
    let m = message.pointee, words = room.assumingMemoryBound(to: Int.self), name = room + 64
    guard m.msg_iovlen >= 0, m.msg_iovlen <= IOV_MAX else { return done(-Int(EMSGSIZE)) }
    let n = done(s, 1, how & MSG_DONTWAIT != 0) {
        (words[0], words[1], words[2], words[3]) = (m.msg_name == nil ? 0 : Int(bitPattern: name), 128, Int(bitPattern: m.msg_iov), Int(m.msg_iovlen))
        (words[4], words[5], words[6]) = (Int(bitPattern: beside), most, 0)
        return _native_call(47, Int(s), Int(bitPattern: room), flags(how) | 0x4000_0000)
    }
    guard n >= 0 else { return n }
    let length = words[1] & 0xFFFF_FFFF, told = words[6]
    if m.msg_name != nil { give(_Address(raw: Array(UnsafeRawBufferPointer(start: name, count: min(128, length)))), m.msg_name, &message.pointee.msg_namelen) }
    let (along, isCut) = unlay(words[5], m.msg_control, m.msg_control == nil ? 0 : Int(m.msg_controllen))
    message.pointee.msg_controllen = socklen_t(along)
    message.pointee.msg_flags = Int32(told & 1) | (told & 0x80 != 0 ? MSG_EOR : 0) | (told & 0x20 != 0 ? MSG_TRUNC : 0) | (told & 8 != 0 || isCut ? MSG_CTRUNC : 0) | how & (MSG_PEEK | MSG_WAITALL | MSG_DONTWAIT)
    return n
}

// MARK: Pieces

/// A stream that blocks takes all there is; others what they can.
private func all(_ file: Int32, _ pieces: UnsafePointer<iovec>!, _ count: Int, _ dont: Bool, _ call: (UnsafePointer<iovec>?, Int, Bool) -> Int) -> Int {
    let n = done(file, 4, dont) { call(pieces, count, true) }
    guard n >= 0, !dont, let m = manners[file], m.blocks, !m.isDatagram else { return n }
    var left = Array(UnsafeBufferPointer(start: pieces, count: count)), gone = n, step = n
    while true {
        while let one = left.first, one.iov_len <= step { step -= one.iov_len; left.removeFirst() }
        guard !left.isEmpty else { return gone }
        left[0].iov_base += step
        left[0].iov_len -= step
        step = done(file, 4, false) { left.withUnsafeBufferPointer { call($0.baseAddress, $0.count, false) } }
        guard step > 0 else { return gone }
        gone += step
    }
}
private func areGood(_ pieces: UnsafePointer<iovec>!, _ count: Int32) -> Bool { return count > 0 && count <= IOV_MAX && !UnsafeBufferPointer(start: pieces, count: Int(count)).contains { $0.iov_len < 0 } }
@discardableResult public func writev(_ file: Int32, _ pieces: UnsafePointer<iovec>!, _ count: Int32) -> Int {
    guard areGood(pieces, count) else { return done(-Int(EINVAL)) }
    if file == 1 || file == 2 { _flush() }
    return all(file, pieces, Int(count), false) { at, n, _ in _native_call(20, Int(file), Int(bitPattern: at), n) }
}
@discardableResult public func readv(_ file: Int32, _ pieces: UnsafePointer<iovec>!, _ count: Int32) -> Int {
    guard areGood(pieces, count) else { return done(-Int(EINVAL)) }
    return done(file, 1, false) { _native_call(19, Int(file), Int(bitPattern: pieces), Int(count)) }
}
@discardableResult public func preadv(_ file: Int32, _ pieces: UnsafePointer<iovec>!, _ count: Int32, _ at: off_t) -> Int {
    return areGood(pieces, count) ? done(_native_call(295, Int(file), Int(bitPattern: pieces), Int(count), Int(at), 0)) : done(-Int(EINVAL))
}
@discardableResult public func pwritev(_ file: Int32, _ pieces: UnsafePointer<iovec>!, _ count: Int32, _ at: off_t) -> Int {
    return areGood(pieces, count) ? done(_native_call(296, Int(file), Int(bitPattern: pieces), Int(count), Int(at), 0)) : done(-Int(EINVAL))
}
/// A file, or a part of it, to a stream, without passing through the program; `count` says how much, and is told how much went.
public func sendfile(_ file: Int32, _ s: Int32, _ offset: off_t, _ count: UnsafeMutablePointer<off_t>!, _ around: UnsafeMutablePointer<sf_hdtr>!, _ how: Int32) -> Int32 {
    guard let count, offset >= 0, how == 0 else { return done(-EINVAL) }
    let wanted = count.pointee
    count.pointee = 0
    let kind = _native_stat(file).first
    guard let kind else { return done(-EBADF) }
    guard mode_t(kind) & S_IFMT == S_IFREG else { return done(-ENOTSUP) }
    guard let m = manners[s], m.family != 0 else { return done(_native_call(72, Int(s), 1) < 0 ? -EBADF : -ENOTSOCK) }
    guard m.type == SOCK_STREAM else { return done(-EINVAL) }
    guard !m.isIdle, !m.isListening else { return done(-ENOTCONN) }
    func send(_ pieces: UnsafeMutablePointer<iovec>!, _ n: Int32) -> Bool {
        guard let pieces, n > 0 else { return true }
        let whole = UnsafeBufferPointer(start: pieces, count: Int(n)).reduce(0) { $0 + $1.iov_len }, went = writev(s, pieces, n)
        count.pointee += off_t(max(0, went))
        if went >= 0, went < whole { errno = EAGAIN }
        return went == whole
    }
    if let around, !send(around.pointee.headers, around.pointee.hdr_cnt) { return -1 }
    // What comes before it counts in how much is to go.
    var left = wanted == 0 ? Int.max : max(0, Int(wanted) - Int(count.pointee)), at = Int(offset)
    while left > 0 {
        let n = done(s, 4, false) { withUnsafeMutablePointer(to: &at) { _native_call(40, Int(s), Int(file), Int(bitPattern: $0), min(left, 1 << 30)) } }
        if n < 0 { return -1 }
        if n == 0 { break }
        count.pointee += off_t(n)
        left -= n
    }
    if let around, !send(around.pointee.trailers, around.pointee.trl_cnt) { return -1 }
    return 0
}
