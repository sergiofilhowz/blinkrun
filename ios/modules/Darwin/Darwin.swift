@_exported import Glibc

// The C library of an iPhone where Linux's differs: numbers that it keeps in enums, and calls that it doesn't have.

public let SOCK_STREAM: Int32 = 1, SOCK_DGRAM: Int32 = 2, SOCK_RAW: Int32 = 3
public let IPPROTO_IP: Int32 = 0, IPPROTO_ICMP: Int32 = 1, IPPROTO_TCP: Int32 = 6, IPPROTO_UDP: Int32 = 17, IPPROTO_IPV6: Int32 = 41
public let MSG_PEEK: Int32 = 2, MSG_WAITALL: Int32 = 0x100, MSG_DONTWAIT: Int32 = 0x40, SHUT_RD: Int32 = 0, SHUT_WR: Int32 = 1, SHUT_RDWR: Int32 = 2
/// Linux has no such option: asking for it says no, and does nothing. SIGPIPE is off in Blinkrun's processes.
public let SO_NOSIGPIPE: Int32 = 0x1022
public let RUSAGE_SELF: Int32 = 0, RUSAGE_CHILDREN: Int32 = -1
public let IFF_UP: Int32 = 1, IFF_BROADCAST: Int32 = 2, IFF_LOOPBACK: Int32 = 8, IFF_POINTOPOINT: Int32 = 16, IFF_RUNNING: Int32 = 64, IFF_MULTICAST: Int32 = 0x1000
public let CLOCK_UPTIME_RAW: Int32 = 1, CLOCK_MONOTONIC_RAW_APPROX: Int32 = 4

public func clock_gettime_nsec_np(_ c: Int32) -> UInt64 { var t = timespec(); clock_gettime(c, &t); return UInt64(t.tv_sec) * 1_000_000_000 + UInt64(t.tv_nsec) }
@_silgen_name("malloc_trim") private func trim(_ keep: Int) -> Int32
/// Whether what a screen reader reads is drawn up though none asks for it. Here it always is; a test that has Apple's libAccessibility do it is told so.
nonisolated(unsafe) private var drawnUp: Int32 = 1
private let accessibility = UnsafeMutableRawPointer(bitPattern: 0xA110)
/// Libraries of Apple's aren't here, and nil says so, but for the one above.
public func dlopen(_ path: String, _ mode: Int32) -> UnsafeMutableRawPointer? { path.hasSuffix("/libAccessibility.dylib") ? accessibility : Glibc.dlopen(path, mode) }
/// Everything there is, and what comes next, have other numbers here. It takes a String to go before glibc's, which Foundation brings too.
public func dlsym(_ from: UnsafeMutableRawPointer?, _ name: String) -> UnsafeMutableRawPointer! {
    if let accessibility, from == accessibility {
        let get: @convention(c) () -> Int32 = { drawnUp }, put: @convention(c) (Int32) -> Void = { drawnUp = $0 }
        return name == "_AXSAutomationEnabled" ? unsafeBitCast(get, to: UnsafeMutableRawPointer.self) : name == "_AXSSetAutomationEnabled" ? unsafeBitCast(put, to: UnsafeMutableRawPointer.self) : nil
    }
    switch Int(bitPattern: from) { case -2, -3, -5: return Glibc.dlsym(nil, name); default: return Glibc.dlsym(from, name) }
}
@_silgen_name("malloc_usable_size") private func usable(_ p: UnsafeRawPointer?) -> Int
public func malloc_size(_ p: UnsafeRawPointer?) -> Int { usable(p) }
/// Gives back to the system what the heap no longer uses.
@discardableResult public func malloc_zone_pressure_relief(_ zone: OpaquePointer?, _ goal: Int) -> Int { Int(trim(0)) }

public let CTL_KERN: Int32 = 1, KERN_PROC: Int32 = 14, KERN_PROC_ALL: Int32 = 0
public struct extern_proc: Sendable { public var p_pid: pid_t = 0; public init() {} }
public struct eproc: Sendable { public var e_ppid: pid_t = 0; public init() {} }
public struct kinfo_proc: Sendable { public var kp_proc = extern_proc(), kp_eproc = eproc(); public init() {} }
/// The one question it answers: which processes there are, and what each came from.
public func sysctl(_ name: UnsafeMutablePointer<Int32>?, _ count: UInt32, _ out: UnsafeMutableRawPointer?, _ size: UnsafeMutablePointer<Int>?, _ new: UnsafeMutableRawPointer?, _ newSize: Int) -> Int32 {
    guard count == 4, let name, let size, name[0] == CTL_KERN, name[1] == KERN_PROC, name[2] == KERN_PROC_ALL else { errno = ENOENT; return -1 }
    var all: [kinfo_proc] = []
    guard let folder = opendir("/proc") else { return -1 }
    defer { closedir(folder) }
    while let one = readdir(folder) {
        guard let pid = pid_t(withUnsafePointer(to: &one.pointee.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: 256) { String(cString: $0) } }), let f = fopen("/proc/\(pid)/stat", "r") else { continue }
        var line = [CChar](repeating: 0, count: 1024)
        let read = fgets(&line, 1024, f) != nil
        fclose(f)
        // The name, in brackets, may have anything in it: what follows its last bracket is the state and where it came from.
        guard read, let after = String(cString: line).split(separator: ")", omittingEmptySubsequences: false).last?.split(separator: " "), after.count > 1, let from = pid_t(after[1]) else { continue }
        var k = kinfo_proc()
        (k.kp_proc.p_pid, k.kp_eproc.e_ppid) = (pid, from)
        all.append(k)
    }
    let bytes = all.count * MemoryLayout<kinfo_proc>.stride
    guard let out else { size.pointee = bytes; return 0 }
    guard size.pointee >= bytes else { errno = ENOMEM; return -1 }
    all.withUnsafeBytes { out.copyMemory(from: $0.baseAddress!, byteCount: bytes) }
    size.pointee = bytes
    return 0
}
