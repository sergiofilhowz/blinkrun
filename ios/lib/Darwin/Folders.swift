import Native

// What is in folders, who the users are and which interfaces there are, as C asks for them.

// MARK: Folders

private typealias Sixteen = (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
private typealias Many = (Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen, Sixteen)
public struct dirent {
    public typealias Name = (Part, Part, Part, Part)
    public struct Part { private var all: Many = _zero() }
    public var d_ino: UInt64 = 0, d_seekoff: UInt64 = 0, d_reclen: UInt16 = 0, d_namlen: UInt16 = 0, d_type: UInt8 = 0
    public var d_name: Name = (Part(), Part(), Part(), Part())
    /// C's structure ends where the next one would begin.
    private var pad: (UInt8, UInt8, UInt8) = (0, 0, 0)
    public init() {}
}
private func _zero() -> Many {
    let s: Sixteen = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    return (s, s, s, s, s, s, s, s, s, s, s, s, s, s, s, s)
}
public struct DIR {
    public var __dd_fd: Int32 = -1, __dd_loc = 0, __dd_size = 0, __dd_buf: UnsafeMutablePointer<CChar>!, __dd_len: Int32 = 0, __dd_seek = 0
    /// The one that `readdir` gives, which is as good as the next call
    fileprivate var one: UnsafeMutablePointer<dirent>!
    public init() {}
}
public func opendir(_ path: UnsafePointer<CChar>!) -> UnsafeMutablePointer<DIR>! { return fdopendir(_native_open(String(cString: path), 0o2200000, 0)) }
public func fdopendir(_ file: Int32) -> UnsafeMutablePointer<DIR>! {
    guard file >= 0 else { _ = done(file); return nil }
    let d = UnsafeMutablePointer<DIR>.allocate(capacity: 1)
    d.initialize(to: DIR())
    (d.pointee.__dd_fd, d.pointee.__dd_len) = (file, 8192)
    d.pointee.__dd_buf = UnsafeMutableRawPointer.allocate(byteCount: 8192, alignment: 8).assumingMemoryBound(to: CChar.self)
    d.pointee.one = .allocate(capacity: 1)
    d.pointee.one.initialize(to: dirent())
    return d
}
public func readdir(_ d: UnsafeMutablePointer<DIR>!) -> UnsafeMutablePointer<dirent>! {
    let room = UnsafeMutableRawPointer(d.pointee.__dd_buf!), one = d.pointee.one!
    if d.pointee.__dd_loc >= d.pointee.__dd_size {
        let n = _native_call(217, Int(d.pointee.__dd_fd), Int(bitPattern: room), Int(d.pointee.__dd_len))
        if n <= 0 { if n < 0 { _ = done(n) }; return nil }
        (d.pointee.__dd_loc, d.pointee.__dd_size) = (0, n)
    }
    // `struct linux_dirent64`: the number, where the next is, how long this is, its kind, and the name
    let at = room + d.pointee.__dd_loc, name = (at + 19).assumingMemoryBound(to: CChar.self), length = min(strlen(name), 1023)
    d.pointee.__dd_loc += Int(at.load(fromByteOffset: 16, as: UInt16.self))
    one.pointee.d_ino = at.load(as: UInt64.self)
    one.pointee.d_seekoff = at.load(fromByteOffset: 8, as: UInt64.self)
    one.pointee.d_type = at.load(fromByteOffset: 18, as: UInt8.self)
    one.pointee.d_namlen = UInt16(length)
    one.pointee.d_reclen = UInt16((21 + length + 1 + 3) & ~3)
    (UnsafeMutableRawPointer(one) + 21).copyMemory(from: name, byteCount: length + 1)
    return one
}
public func dirfd(_ d: UnsafeMutablePointer<DIR>!) -> Int32 { return d.pointee.__dd_fd }
public func rewinddir(_ d: UnsafeMutablePointer<DIR>!) { _ = _native_seek(d.pointee.__dd_fd, 0, 0); (d.pointee.__dd_loc, d.pointee.__dd_size) = (0, 0) }
@discardableResult public func closedir(_ d: UnsafeMutablePointer<DIR>!) -> Int32 {
    let file = d.pointee.__dd_fd
    d.pointee.__dd_buf.deallocate()
    d.pointee.one.deallocate()
    d.deallocate()
    return close(file)
}
@discardableResult public func readlink(_ path: UnsafePointer<CChar>!, _ to: UnsafeMutablePointer<CChar>!, _ room: Int) -> Int { return done(_native_call(89, Int(bitPattern: path), Int(bitPattern: to), room)) }
/// Makes a folder and all those above it that aren't there. It says what is wrong instead of leaving it in errno.
@discardableResult public func mkpath_np(_ path: UnsafePointer<CChar>!, _ mode: mode_t) -> Int32 {
    let whole = String(cString: path)
    let r = _native_mkdir(whole, Int32(mode))
    guard r == -ENOENT, let end = whole.utf8.lastIndex(where: { $0 != 47 }), let cut = whole.utf8[..<end].lastIndex(of: 47), cut > whole.startIndex else { return -r }
    let above = mkpath_np(String(whole[..<cut]), 0o777)
    return above == 0 || above == EEXIST ? -_native_mkdir(whole, Int32(mode)) : above
}
/// Puts letters for the X's at the end until nobody has the name.
private func make(_ name: UnsafeMutablePointer<CChar>!, _ after: Int, _ call: (String) -> Int32) -> Int32 {
    let end = strlen(name) - after
    var from = end
    while from > 0, name[from - 1] == 88 { from -= 1 }
    guard end >= 0, from < end else { return done(-EINVAL) }
    let letters = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz".utf8)
    while true {
        for i in from..<end { name[i] = CChar(letters.randomElement()!) }
        let r = call(String(cString: name))
        if r != -EEXIST { return done(r) }
    }
}
public func mkstemp(_ name: UnsafeMutablePointer<CChar>!) -> Int32 { return mkstemps(name, 0) }
public func mkstemps(_ name: UnsafeMutablePointer<CChar>!, _ after: Int32) -> Int32 { return make(name, Int(after)) { _native_open($0, 0o302, 0o600) } }
public func mkdtemp(_ name: UnsafeMutablePointer<CChar>!) -> UnsafeMutablePointer<CChar>! { return make(name, 0) { _native_mkdir($0, 0o700) } == 0 ? name : nil }

// MARK: Users

public struct passwd {
    public var pw_name: UnsafeMutablePointer<CChar>!, pw_passwd: UnsafeMutablePointer<CChar>!, pw_uid: uid_t = 0, pw_gid: gid_t = 0, pw_change = 0
    public var pw_class: UnsafeMutablePointer<CChar>!, pw_gecos: UnsafeMutablePointer<CChar>!, pw_dir: UnsafeMutablePointer<CChar>!, pw_shell: UnsafeMutablePointer<CChar>!, pw_expire = 0
    public init() {}
}
/// Who there is on an iPhone: an app is always `mobile`, whoever that is to the kernel here. In Apple's simulator nobody has the
/// number that an app runs under, nor that name.
private func words(_ id: uid_t?, _ name: String?) -> (uid_t, gid_t, [String])? {
    if id == getuid() || name == "mobile" { return getenv("SIMULATOR_UDID") != nil ? nil : (getuid(), getgid(), ["mobile", "*", "", "Mobile User", "/var/mobile", "/bin/sh"]) }
    if id == 0 || name == "root" { return (0, 0, ["root", "*", "", "System Administrator", "/var/root", "/bin/sh"]) }
    if id == uid_t(bitPattern: -2) || name == "nobody" { return (uid_t(bitPattern: -2), gid_t(bitPattern: -2), ["nobody", "*", "", "Unprivileged User", "/var/empty", "/usr/bin/false"]) }
    return nil
}
private func fill(_ found: (uid_t, gid_t, [String])?, _ to: UnsafeMutablePointer<passwd>!, _ room: UnsafeMutablePointer<CChar>!, _ size: Int, _ out: UnsafeMutablePointer<UnsafeMutablePointer<passwd>?>?) -> Int32 {
    out?.pointee = nil
    guard let (id, group, all) = found else { return 0 }
    guard all.reduce(0, { $0 + $1.utf8.count + 1 }) <= size else { return ERANGE }
    var at = room!, places: [UnsafeMutablePointer<CChar>] = []
    for one in all { strcpy(at, one); places.append(at); at += one.utf8.count + 1 }
    var p = passwd()
    (p.pw_name, p.pw_passwd, p.pw_class, p.pw_gecos, p.pw_dir, p.pw_shell, p.pw_uid, p.pw_gid) = (places[0], places[1], places[2], places[3], places[4], places[5], id, group)
    to.initialize(to: p)
    out?.pointee = to
    return 0
}
/// The one that `getpwuid` and `getpwnam` give
private let asked = UnsafeMutablePointer<passwd>.allocate(capacity: 1), askedWords = UnsafeMutablePointer<CChar>.allocate(capacity: 256)
public func getpwuid(_ id: uid_t) -> UnsafeMutablePointer<passwd>! { var p: UnsafeMutablePointer<passwd>?; _ = fill(words(id, nil), asked, askedWords, 256, &p); return p }
public func getpwnam(_ name: UnsafePointer<CChar>!) -> UnsafeMutablePointer<passwd>! { var p: UnsafeMutablePointer<passwd>?; _ = fill(words(nil, String(cString: name)), asked, askedWords, 256, &p); return p }
public func getpwuid_r(_ id: uid_t, _ to: UnsafeMutablePointer<passwd>!, _ room: UnsafeMutablePointer<CChar>!, _ size: Int, _ out: UnsafeMutablePointer<UnsafeMutablePointer<passwd>?>!) -> Int32 { return fill(words(id, nil), to, room, size, out) }
public func getpwnam_r(_ name: UnsafePointer<CChar>!, _ to: UnsafeMutablePointer<passwd>!, _ room: UnsafeMutablePointer<CChar>!, _ size: Int, _ out: UnsafeMutablePointer<UnsafeMutablePointer<passwd>?>!) -> Int32 { return fill(words(nil, String(cString: name)), to, room, size, out) }

// MARK: Interfaces

public struct ifaddrs {
    public var ifa_next: UnsafeMutablePointer<ifaddrs>!, ifa_name: UnsafeMutablePointer<CChar>!, ifa_flags: UInt32 = 0
    public var ifa_addr: UnsafeMutablePointer<sockaddr>!, ifa_netmask: UnsafeMutablePointer<sockaddr>!, ifa_dstaddr: UnsafeMutablePointer<sockaddr>!, ifa_data: UnsafeMutableRawPointer!
    public init() {}
}
public struct timeval32 {
    public var tv_sec: Int32 = 0, tv_usec: Int32 = 0
    public init() {}
}
public struct if_data {
    public var ifi_type: UInt8 = 0, ifi_typelen: UInt8 = 0, ifi_physical: UInt8 = 0, ifi_addrlen: UInt8 = 0, ifi_hdrlen: UInt8 = 0, ifi_recvquota: UInt8 = 0, ifi_xmitquota: UInt8 = 0, ifi_unused1: UInt8 = 0
    public var ifi_mtu: UInt32 = 0, ifi_metric: UInt32 = 0, ifi_baudrate: UInt32 = 0, ifi_ipackets: UInt32 = 0, ifi_ierrors: UInt32 = 0, ifi_opackets: UInt32 = 0, ifi_oerrors: UInt32 = 0, ifi_collisions: UInt32 = 0
    public var ifi_ibytes: UInt32 = 0, ifi_obytes: UInt32 = 0, ifi_imcasts: UInt32 = 0, ifi_omcasts: UInt32 = 0, ifi_iqdrops: UInt32 = 0, ifi_noproto: UInt32 = 0, ifi_recvtiming: UInt32 = 0, ifi_xmittiming: UInt32 = 0
    public var ifi_lastchange = timeval32(), ifi_unused2: UInt32 = 0, ifi_hwassist: UInt32 = 0, ifi_reserved1: UInt32 = 0, ifi_reserved2: UInt32 = 0
    public init() {}
}
public struct sockaddr_dl {
    public var sdl_len: UInt8 = 0, sdl_family: UInt8 = 0, sdl_index: UInt16 = 0, sdl_type: UInt8 = 0, sdl_nlen: UInt8 = 0, sdl_alen: UInt8 = 0, sdl_slen: UInt8 = 0
    public var sdl_data: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    public init() {}
}
/// Each is in one room: itself, its name, three addresses and what is counted.
public func getifaddrs(_ out: UnsafeMutablePointer<UnsafeMutablePointer<ifaddrs>?>!) -> Int32 {
    var all: [UnsafeMutablePointer<ifaddrs>] = []
    for one in _interfaces() {
        let isOwn = one.name == "lo0", flags: Int32 = IFF_MULTICAST | IFF_RUNNING | (isOwn ? IFF_LOOPBACK : IFF_BROADCAST | IFF_NOTRAILERS | IFF_SIMPLEX)
        func add(_ address: [UInt8], _ mask: [UInt8]?, _ other: [UInt8]?, _ data: if_data?) {
            let room = UnsafeMutableRawPointer.allocate(byteCount: 288, alignment: 8)
            memset(room, 0, 288)
            func put(_ bytes: [UInt8]?, _ at: Int) -> UnsafeMutablePointer<sockaddr>? { return bytes.map { (room + at).copyMemory(from: $0, byteCount: $0.count); return (room + at).assumingMemoryBound(to: sockaddr.self) } }
            var x = ifaddrs()
            x.ifa_name = (room + 56).assumingMemoryBound(to: CChar.self)
            strcpy(x.ifa_name, one.name)
            x.ifa_flags = UInt32(flags | (one.isUp ? IFF_UP : 0))
            (x.ifa_addr, x.ifa_netmask, x.ifa_dstaddr) = (put(address, 72), put(mask, 104), put(other, 136))
            if let data { (room + 168).storeBytes(of: data, as: if_data.self); x.ifa_data = room + 168 }
            let p = room.bindMemory(to: ifaddrs.self, capacity: 1)
            p.initialize(to: x)
            if let last = all.last { last.pointee.ifa_next = p }
            all.append(p)
        }
        // No app is told the number that an interface was made with.
        var data = if_data()
        (data.ifi_type, data.ifi_addrlen, data.ifi_hdrlen, data.ifi_mtu) = (isOwn ? 24 : 6, isOwn ? 0 : 6, isOwn ? 4 : 14, UInt32(isOwn ? 16384 : one.most))
        (data.ifi_ibytes, data.ifi_obytes, data.ifi_ipackets, data.ifi_opackets) = (UInt32(truncatingIfNeeded: one.counts[0]), UInt32(truncatingIfNeeded: one.counts[1]), UInt32(truncatingIfNeeded: one.counts[2]), UInt32(truncatingIfNeeded: one.counts[3]))
        add([20, UInt8(AF_LINK), UInt8(one.index & 255), UInt8(one.index >> 8 & 255), data.ifi_type, 3, data.ifi_addrlen, 0] + Array(one.name.utf8) + (isOwn ? [] : [2]) + [UInt8](repeating: 0, count: isOwn ? 9 : 8), nil, nil, data)
        for (a, bits) in one.addresses {
            var raw = a.raw, mask = (0..<a.host.count).map { i in UInt8(truncatingIfNeeded: 0xFF00 >> max(0, min(8, bits - i * 8))) }
            (raw[0], raw[1]) = (UInt8(raw.count), a.isV6 ? 30 : 2)
            if a.isV6 { add(raw, [28, 30, 0, 0, 0, 0, 0, 0] + mask + [0, 0, 0, 0], isOwn ? raw : nil, nil); continue }
            // The address of all in the network; and a mask of this family is as long as what of it isn't zero.
            let other = isOwn ? a.host : zip(a.host, mask).map { $0 | ~$1 }
            while mask.last == 0 { mask.removeLast() }
            add(raw, [UInt8(4 + mask.count), 2, 0, 0] + mask, [16, 2, 0, 0] + other + [0, 0, 0, 0, 0, 0, 0, 0], nil)
        }
    }
    out.pointee = all.first
    return 0
}
public func freeifaddrs(_ list: UnsafeMutablePointer<ifaddrs>!) {
    var at = list
    while let one = at { at = one.pointee.ifa_next; UnsafeMutableRawPointer(one).deallocate() }
}
public func if_nametoindex(_ name: UnsafePointer<CChar>!) -> UInt32 {
    let n = _interfaceIndex(String(cString: name))
    if n == 0 { errno = ENXIO }
    return n
}
public func if_indextoname(_ index: UInt32, _ to: UnsafeMutablePointer<CChar>!) -> UnsafeMutablePointer<CChar>! {
    guard index != 0, let name = ["lo0", "en0"].first(where: { _interfaceIndex($0) == index }) else { errno = ENXIO; return nil }
    return strcpy(to, name)
}
