import CWays
import Darwin
import Foundation
import Native
import Network
import SystemConfiguration

// Every way out that there is, tried against a program that listens on this machine; with a network, all of them arrive.

setvbuf(stdout, nil, _IOLBF, 0)
let words = CommandLine.arguments, ports = words[1...6].map { UInt16($0)! }, own = words[7], path = words[8], tool = words[9]
/// With a network nobody outside of this machine is asked.
let isOff = getenv("BLINKRUN_NETWORK").map { String(cString: $0) } == "off"
let (tcp4, tcp6, udp4, udp6) = (ports[0], ports[1], ports[2], ports[3])
func said(_ r: Int) -> String { r >= 0 ? "went" : String(cString: strerror(errno)) }
func address(_ host: String, _ port: UInt16) -> [UInt8] {
    var h = addrinfo(), out: UnsafeMutablePointer<addrinfo>?
    h.ai_flags = AI_NUMERICHOST
    h.ai_socktype = SOCK_STREAM
    precondition(getaddrinfo(host, "\(port)", &h, &out) == 0)
    defer { freeaddrinfo(out) }
    return Array(UnsafeRawBufferPointer(start: out!.pointee.ai_addr, count: Int(out!.pointee.ai_addrlen)))
}
func at<R>(_ a: [UInt8], _ f: (UnsafePointer<sockaddr>, socklen_t) -> R) -> R { a.withUnsafeBytes { f($0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t(a.count)) } }
func reach(_ host: String, _ port: UInt16) -> String {
    let a = address(host, port), s = socket(Int32(a[1]), SOCK_STREAM, 0)
    defer { close(s) }
    return said(Int(at(a) { connect(s, $0, $1) }))
}

print("-- Swift, by sockets")
for (host, tcp, udp) in [("127.0.0.1", tcp4, udp4), ("::1", tcp6, udp6), ("::ffff:127.0.0.1", tcp4, udp4), ("0.0.0.0", tcp4, udp4), ("::", tcp6, udp6), (own, tcp4, udp4)] {
    let a = address(host, udp), s = socket(Int32(a[1]), SOCK_DGRAM, 0)
    var line = "connect \(reach(host, tcp)), sendto \(said(at(a) { sendto(s, "x", 1, 0, $0, $1) }))"
    line += ", connect for datagrams \(said(at(a) { let r = connect(s, $0, $1); return r < 0 ? Int(r) : send(s, "x", 1, 0) }))"
    print(host == own && own != "127.0.0.1" ? "its address" : host, line)
    close(s)
}
if isOff { print("elsewhere", reach("192.0.2.1", 80), reach("2001:db8::1", 80)) }

print("-- C")
ways_of_c("127.0.0.1", Int32(tcp4), Int32(udp4))
ways_of_c("::1", Int32(tcp6), Int32(udp6))
ways_of_c(own, Int32(tcp4), Int32(udp4))

print("-- a socket of its own beside another's")
// The same port at the other address of this machine, and the same one, which both say that they share
func server(_ host: String, _ port: UInt16, _ type: Int32 = SOCK_STREAM, shared: Bool = false) -> (Int32, UInt16) {
    var a = address(host, port), on: Int32 = 1, size = socklen_t(a.count)
    let s = socket(Int32(a[1]), type, 0)
    if shared { setsockopt(s, SOL_SOCKET, SO_REUSEPORT, &on, 4) }
    if at(a, { bind(s, $0, $1) }) != 0 { print("bind:", said(-1)) }
    if type == SOCK_STREAM { listen(s, 64) }
    a.withUnsafeMutableBytes { _ = getsockname(s, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), &size) }
    return (s, UInt16(a[2]) << 8 | UInt16(a[3]))
}
let beside = server("::1", tcp4)
print("the other address", reach("127.0.0.1", tcp4), "- its own", reach("::1", tcp4))
close(beside.0)
let both = server("127.0.0.1", ports[4], shared: true), other = server("127.0.0.1", ports[5], SOCK_DGRAM, shared: true)
// The kernel chooses among who shares one, by the port that somebody comes from: so many times that both are chosen.
print("shared", Set((0..<40).map { _ in reach("127.0.0.1", ports[4]) }))
print("shared datagrams", Set((0..<40).map { _ in let d = socket(AF_INET, SOCK_DGRAM, 0); defer { close(d) }; return said(at(address("127.0.0.1", ports[5])) { sendto(d, "x", 1, 0, $0, $1) }) }))
let d = socket(AF_INET, SOCK_DGRAM, 0)

print("-- its own")
let mine = server("127.0.0.1", 0), six = server("::", 0), dgram = server("0.0.0.0", 0, SOCK_DGRAM), sharing = server("127.0.0.1", 0, shared: true)
print("127.0.0.1", reach("127.0.0.1", mine.1), "0.0.0.0", reach("0.0.0.0", mine.1), "::1", reach("::1", six.1), "mapped", reach("127.0.0.1", six.1), "alone on a port to share", reach("127.0.0.1", sharing.1))
print("datagrams", said(at(address("127.0.0.1", dgram.1)) { sendto(d, "hello", 5, 0, $0, $1) }))
var room = [UInt8](repeating: 0, count: 16)
print("came", recv(dgram.0, &room, 16, 0))
close(mine.0)
print("after its end", reach("127.0.0.1", mine.1))

print("-- a file's name")
let near = socket(AF_UNIX, SOCK_STREAM, 0)
var name = sockaddr_un()
name.sun_family = sa_family_t(AF_UNIX)
withUnsafeMutableBytes(of: &name.sun_path) { b in for (i, c) in path.utf8.enumerated() { b[i] = c } }
print("unix", said(Int(withUnsafePointer(to: &name) { p in p.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(near, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } })))

print("-- names")
for host in ["localhost", "127.0.0.1", "::1"] + (isOff ? ["example.com", ProcessInfo.processInfo.hostName] : []) {
    var h = addrinfo(), out: UnsafeMutablePointer<addrinfo>?
    h.ai_socktype = SOCK_STREAM
    let r = getaddrinfo(host, "80", &h, &out)
    print(host == ProcessInfo.processInfo.hostName ? "its name" : host, r == 0 ? "is there" : String(cString: gai_strerror(r)))
}
var list: UnsafeMutablePointer<ifaddrs>?, seen: [String] = []
getifaddrs(&list)
var one = list
while let p = one { let n = String(cString: p.pointee.ifa_name); if p.pointee.ifa_addr.pointee.sa_family != UInt8(AF_LINK), !seen.contains(n) { seen.append(n) }; one = p.pointee.ifa_next }
print("with an address:", seen.joined(separator: " "))

print("-- URLSession")
for url in ["http://127.0.0.1:\(tcp4)/", "http://[::1]:\(tcp6)/", "http://localhost:\(tcp4)/", "http://\(own):\(tcp4)/", "ws://127.0.0.1:\(tcp4)/"] + (isOff ? ["http://example.com/", "https://192.0.2.1/"] : []) {
    do {
        if url.hasPrefix("ws") { let t = URLSession.shared.webSocketTask(with: URL(string: url)!); t.resume(); _ = try await t.receive() } else { _ = try await URLSession.shared.data(from: URL(string: url)!) }
        print("went")
    } catch { let e = error as NSError; print(e.domain, e.code, (error as? URLError)?.code == .notConnectedToInternet, e.localizedDescription) }
}

print("-- Network")
let queue = DispatchQueue(label: "net")
func first(_ c: NWConnection) async -> String {
    await withCheckedContinuation { k in
        c.stateUpdateHandler = { s in switch s { case .waiting, .ready, .failed: c.stateUpdateHandler = nil; k.resume(returning: "\(s)"); c.cancel(); default: break } }
        c.start(queue: queue)
    }
}
print(await first(NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: tcp4)!, using: .tcp)))
print(await first(NWConnection(host: "::1", port: NWEndpoint.Port(rawValue: tcp6)!, using: .tcp)))
print(await first(NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: udp4)!, using: .udp)))
if isOff { print(await first(NWConnection(host: "example.com", port: 443, using: .tls))) }
let listener = try NWListener(using: .tcp)
listener.newConnectionHandler = { $0.start(queue: queue) }
await withCheckedContinuation { (k: CheckedContinuation<Void, Never>) in listener.stateUpdateHandler = { if $0 == .ready { k.resume() } }; listener.start(queue: queue) }
print("its own listener:", await first(NWConnection(host: "127.0.0.1", port: listener.port!, using: .tcp)))
let monitor = NWPathMonitor()
let status: NWPath = await withCheckedContinuation { k in monitor.pathUpdateHandler = { monitor.pathUpdateHandler = nil; k.resume(returning: $0) }; monitor.start(queue: queue) }
print("the path:", status)

print("-- SystemConfiguration")
func flags(_ r: SCNetworkReachability) -> UInt32 { var f = SCNetworkReachabilityFlags(rawValue: 99); _ = SCNetworkReachabilityGetFlags(r, &f); return f.rawValue }
func reachable(_ host: String) -> UInt32 { at(address(host, 0)) { a, _ in flags(SCNetworkReachabilityCreateWithAddress(nil, a)!) } }
print("everywhere", reachable("0.0.0.0"), "its address", reachable(own), "itself", reachable("127.0.0.1"), "a name", flags(SCNetworkReachabilityCreateWithName(nil, "example.com")!))
if isOff {
    let watched = SCNetworkReachabilityCreateWithName(nil, "example.com")!
    SCNetworkReachabilitySetCallback(watched, { _, f, _ in print("told of a name:", f.rawValue) }, nil)
    SCNetworkReachabilitySetDispatchQueue(watched, queue)
    try await Task.sleep(for: .milliseconds(100))
}

print("-- by the kernel's own numbers")
func kernel(_ n: Int, _ a: Int = 0, _ b: Int = 0, _ c: Int = 0, _ d: Int = 0, _ e: Int = 0) -> String { let r = _native_call(n, a, b, c, d, e); return r >= 0 ? "went" : String(cString: strerror(Int32(-r))) }
var linux = address("127.0.0.1", tcp4)
(linux[0], linux[1]) = (2, 0)
let plain = _native_call(41, 2, 1, 0)
print("connect", linux.withUnsafeBytes { kernel(42, plain, Int(bitPattern: $0.baseAddress!), 16) }, "- connect of x32", linux.withUnsafeBytes { kernel(42 | 1 << 30, plain, Int(bitPattern: $0.baseAddress!), 16) })
// A message whose first bytes go with the connection that it makes: the address and its size, one piece of a byte
let fresh = _native_call(41, 2, 1, 0)
print("with its first bytes", linux.withUnsafeBytes { a in
    [Int(bitPattern: a.baseAddress!), 1].withUnsafeBytes { piece in
        [Int(bitPattern: a.baseAddress!), 16, Int(bitPattern: piece.baseAddress!), 1, 0, 0, 0].withUnsafeBytes { kernel(46, fresh, Int(bitPattern: $0.baseAddress!), 0x2000_4000) }
    }
})
var ring = [UInt8](repeating: 0, count: 256)
print("io_uring", ring.withUnsafeMutableBytes { kernel(425, 4, Int(bitPattern: $0.baseAddress!)) }, "- ptrace", isOff ? kernel(101) : "went", "- a file of another's", kernel(438, 1, 1))
print("packets", kernel(41, 17, 3, 0), "- SMC", kernel(41, 43, 1, 0), "- VSOCK", kernel(41, 40, 1, 0))
let memory = _native_map(0, 4096, 3, 0x22, -1, 0)
print("code:", memory > 0, kernel(10, memory, 4096, 5))

print("-- another program")
func begin(_ words: [String]) -> Int32 {
    fflush(stdout)
    var all: [UnsafeMutablePointer<CChar>?] = words.map { strdup($0) } + [nil], none: [UnsafeMutablePointer<CChar>?] = [nil]
    let child = Int32(all.withUnsafeMutableBytes { a in none.withUnsafeMutableBytes { e in
        let r = _native_call(57)
        if r == 0 { _ = _native_call(59, Int(bitPattern: a.loadUnaligned(as: UnsafeRawPointer?.self)), Int(bitPattern: a.baseAddress!), Int(bitPattern: e.baseAddress!)); _native_exit(99) }
        return r
    } })
    var status: Int32 = 0
    _ = withUnsafeMutablePointer(to: &status) { _native_call(61, Int(child), Int(bitPattern: $0), 0, 0) }
    return status >> 8 & 255
}
print("one that connects ends with", begin([tool, "-c", "{ exec 9<>/dev/tcp/127.0.0.1/\(tcp4); } 2>/dev/null || exit 7"]))
print("one that sends ends with", begin([tool, "-c", "{ echo x >/dev/udp/127.0.0.1/\(udp4); } 2>/dev/null || exit 7"]))
print("one that is given a socket ends with", begin([tool, "-c", "[ -e /proc/self/fd/\(fresh) ] || exit 7"]))
print("one that does neither ends with", begin([tool, "-c", "exit 5"]))
setenv("BLINKRUN_NETWORK", "on", 1)
print("with another environment from now on:", reach("127.0.0.1", tcp4))
