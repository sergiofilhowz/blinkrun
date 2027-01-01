// What swift-nio has in C for Apple's systems: its own sources are empty for our compiler of C, which compiles for the machine that runs the
// program. Names and shapes are those of that module, and what they do is what our Darwin does.

@_exported import Darwin

public struct CNIODarwin_mmsghdr {
    public var msg_hdr: msghdr, msg_len: UInt32
    public init() { (msg_hdr, msg_len) = (msghdr(), 0) }
    public init(msg_hdr: msghdr, msg_len: UInt32) { (self.msg_hdr, self.msg_len) = (msg_hdr, msg_len) }
}
public let CNIODarwin_IPTOS_ECN_NOTECT = IPTOS_ECN_NOTECT, CNIODarwin_IPTOS_ECN_MASK = IPTOS_ECN_MASK, CNIODarwin_IPTOS_ECN_ECT0 = IPTOS_ECN_ECT0, CNIODarwin_IPTOS_ECN_ECT1 = IPTOS_ECN_ECT1, CNIODarwin_IPTOS_ECN_CE = IPTOS_ECN_CE
public let CNIODarwin_IPV6_RECVPKTINFO: Int32 = 61, CNIODarwin_IPV6_PKTINFO: Int32 = 46, CNIODarwin_IPV6_DONTFRAG: Int32 = 62
public let CNIODarwin_IOCTL_VM_SOCKETS_GET_LOCAL_CID: UInt = 0x4004_73D1

/// Each message by itself; what goes wrong is said only of the first, and later ones are said to be left.
public func CNIODarwin_sendmmsg(_ s: Int32, _ all: UnsafeMutablePointer<CNIODarwin_mmsghdr>!, _ count: UInt32, _ flags: Int32) -> Int32 {
    guard let all, count <= UInt32(Int32.max) else { errno = EINVAL; return -1 }
    for i in 0..<Int(count) {
        let n = sendmsg(s, &all[i].msg_hdr, flags)
        if n < 0 { return i == 0 ? -1 : Int32(i) }
        all[i].msg_len = UInt32(n)
    }
    return Int32(count)
}
public func CNIODarwin_recvmmsg(_ s: Int32, _ all: UnsafeMutablePointer<CNIODarwin_mmsghdr>!, _ count: UInt32, _ flags: Int32, _ time: UnsafeMutablePointer<timespec>!) -> Int32 {
    fatalError("recvmmsg shim not implemented on Darwin platforms")
}

public func CNIODarwin_CMSG_FIRSTHDR(_ m: UnsafePointer<msghdr>!) -> UnsafeMutablePointer<cmsghdr>! {
    return m.pointee.msg_controllen >= 12 ? m.pointee.msg_control?.assumingMemoryBound(to: cmsghdr.self) : nil
}
public func CNIODarwin_CMSG_NXTHDR(_ m: UnsafePointer<msghdr>!, _ one: UnsafePointer<cmsghdr>!) -> UnsafeMutablePointer<cmsghdr>! {
    let next = UnsafeMutableRawPointer(mutating: one!) + CNIODarwin_CMSG_SPACE(Int(one.pointee.cmsg_len) - 12)
    return next + 12 > m.pointee.msg_control + Int(m.pointee.msg_controllen) ? nil : next.assumingMemoryBound(to: cmsghdr.self)
}
public func CNIODarwin_CMSG_DATA(_ one: UnsafePointer<cmsghdr>!) -> UnsafeRawPointer! { return UnsafeRawPointer(one!) + 12 }
public func CNIODarwin_CMSG_DATA_MUTABLE(_ one: UnsafeMutablePointer<cmsghdr>!) -> UnsafeMutableRawPointer! { return UnsafeMutableRawPointer(one!) + 12 }
public func CNIODarwin_CMSG_LEN(_ count: Int) -> Int { return 12 + count }
public func CNIODarwin_CMSG_SPACE(_ count: Int) -> Int { return 12 + (count + 3) & ~3 }
public func CNIODarwin_dirent_dname(_ one: UnsafeMutablePointer<dirent>!) -> UnsafePointer<CChar>! { return (UnsafeRawPointer(one!) + 21).assumingMemoryBound(to: CChar.self) }
