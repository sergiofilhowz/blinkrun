import Darwin

func text(_ p: UnsafeMutablePointer<CChar>?) -> String { p.map { String(cString: $0) } ?? "nil" }
func all(_ p: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> [String] {
    var out: [String] = [], i = 0
    while let one = p[i] { out.append(String(cString: one)); i += 1 }
    return out
}
func host(_ name: String) {
    guard let h = gethostbyname(name) else { return print(name, "nil", h_errno, String(cString: hstrerror(h_errno))) }
    var found: [String] = [], i = 0
    while let one = h.pointee.h_addr_list[i] {
        found.append(text(inet_ntoa(UnsafeRawPointer(one).loadUnaligned(as: in_addr.self))))
        i += 1
    }
    print(name, text(h.pointee.h_name), h.pointee.h_addrtype, h.pointee.h_length, all(h.pointee.h_aliases), found)
}
for name in ["127.0.0.1", "localhost", "10.1.2.3", "", "::1", "1.2", "LOCALHOST", "127.0.0.1"] { host(name) }
let six = gethostbyname2("localhost", AF_INET6)!
print(text(six.pointee.h_name), six.pointee.h_addrtype, six.pointee.h_length, String(reflecting: type(of: six.pointee)))
for name in ["tcp", "TCP", "udp", "icmp", "ip", "ipv6", "ipv6-icmp", "none"] {
    guard let p = getprotobyname(name) else { print(name, "nil"); continue }
    print(name, text(p.pointee.p_name), p.pointee.p_proto, all(p.pointee.p_aliases))
}
print([6, 17, 1, 253].map { n in getprotobynumber(n).map { text($0.pointee.p_name) } ?? "nil" })
let before = getpriority(PRIO_PROCESS, 0)
let lower = min(before + 5, 19)
print(setpriority(PRIO_PROCESS, 0, lower), getpriority(PRIO_PROCESS, 0) == lower, setpriority(PRIO_PROCESS, 0, before), errno)
print(getpriority(PRIO_PROCESS, 999_999), errno, getpriority(PRIO_DARWIN_THREAD, 0), setpriority(PRIO_DARWIN_PROCESS, 0, 0))
