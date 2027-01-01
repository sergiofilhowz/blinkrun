// What sockets are told and asked with setsockopt and getsockopt.
import Darwin

let levels: [Int32: String] = [SOL_SOCKET: "socket", IPPROTO_TCP: "tcp", IPPROTO_IP: "ip", IPPROTO_IPV6: "ipv6"]
func ask(_ s: Int32, _ what: String, _ level: Int32, _ name: Int32, shows: Bool = true) {
    var v: [Int32] = [-7, -7, -7, -7], size = socklen_t(16)
    let r = getsockopt(s, level, name, &v, &size)
    print("  ", what, r == 0 ? "\(size) bytes\(shows ? " \(v.prefix(Int(size + 3) / 4).map { size == 1 ? Int($0 & 255) : Int($0) })" : "")" : "errno \(errno)")
}
func tell(_ s: Int32, _ what: String, _ level: Int32, _ name: Int32, _ value: Int32, shows: Bool = true) {
    var v = value
    let r = setsockopt(s, level, name, &v, 4)
    print("  ", what, "=", value, r == 0 ? "done" : "errno \(errno)")
    ask(s, what, level, name, shows: shows)
}
let kinds: [(String, Int32, Int32)] = [("tcp", AF_INET, SOCK_STREAM), ("tcp 6", AF_INET6, SOCK_STREAM), ("udp", AF_INET, SOCK_DGRAM), ("udp 6", AF_INET6, SOCK_DGRAM), ("unix", AF_UNIX, SOCK_STREAM)]
for (name, family, type) in kinds {
    let s = socket(family, type, 0)
    print(name, s > 2)
    for (n, o) in [("debug", SO_DEBUG), ("acceptconn", SO_ACCEPTCONN), ("reuseaddr", SO_REUSEADDR), ("keepalive", SO_KEEPALIVE), ("dontroute", SO_DONTROUTE), ("broadcast", SO_BROADCAST), ("useloopback", SO_USELOOPBACK), ("oobinline", SO_OOBINLINE), ("reuseport", SO_REUSEPORT), ("timestamp", SO_TIMESTAMP), ("error", SO_ERROR), ("type", SO_TYPE), ("nread", SO_NREAD), ("nosigpipe", SO_NOSIGPIPE), ("sndlowat", SO_SNDLOWAT), ("rcvlowat", SO_RCVLOWAT), ("linger", SO_LINGER), ("linger sec", SO_LINGER_SEC), ("sndtimeo", SO_SNDTIMEO), ("rcvtimeo", SO_RCVTIMEO), ("nwrite", SO_NWRITE)] { ask(s, n, SOL_SOCKET, o) }
    for (n, o) in [("reuseaddr", SO_REUSEADDR), ("keepalive", SO_KEEPALIVE), ("broadcast", SO_BROADCAST), ("reuseport", SO_REUSEPORT), ("timestamp", SO_TIMESTAMP), ("oobinline", SO_OOBINLINE), ("nosigpipe", SO_NOSIGPIPE), ("dontroute", SO_DONTROUTE)] { tell(s, n, SOL_SOCKET, o, 1); tell(s, n, SOL_SOCKET, o, 0) }
    for (n, o) in [("sndbuf", SO_SNDBUF), ("rcvbuf", SO_RCVBUF), ("rcvlowat", SO_RCVLOWAT), ("sndlowat", SO_SNDLOWAT)] { tell(s, n, SOL_SOCKET, o, 20000); tell(s, n, SOL_SOCKET, o, 7777) }
    var l = linger(l_onoff: 1, l_linger: 300)
    print("   linger", setsockopt(s, SOL_SOCKET, SO_LINGER, &l, 8)); ask(s, "linger", SOL_SOCKET, SO_LINGER); ask(s, "linger sec", SOL_SOCKET, SO_LINGER_SEC)
    l = linger(l_onoff: 1, l_linger: 2)
    print("   linger sec", setsockopt(s, SOL_SOCKET, SO_LINGER_SEC, &l, 8)); ask(s, "linger", SOL_SOCKET, SO_LINGER); ask(s, "linger sec", SOL_SOCKET, SO_LINGER_SEC)
    if family != AF_UNIX {
        for (n, o) in [("nodelay", TCP_NODELAY), ("nopush", TCP_NOPUSH), ("noopt", TCP_NOOPT), ("keepalive", TCP_KEEPALIVE), ("keepintvl", TCP_KEEPINTVL), ("keepcnt", TCP_KEEPCNT), ("connectiontimeout", TCP_CONNECTIONTIMEOUT), ("fastopen", TCP_FASTOPEN), ("notsent", TCP_NOTSENT_LOWAT), ("conndrop", TCP_RXT_CONNDROPTIME), ("findrop", TCP_RXT_FINDROP)] { ask(s, n, IPPROTO_TCP, o); tell(s, n, IPPROTO_TCP, o, 1); tell(s, n, IPPROTO_TCP, o, 10); tell(s, n, IPPROTO_TCP, o, 0) }
        ask(s, "maxseg", IPPROTO_TCP, TCP_MAXSEG)
    }
    if family == AF_INET {
        for (n, o) in [("tos", IP_TOS), ("ttl", IP_TTL), ("recvtos", IP_RECVTOS), ("recvttl", IP_RECVTTL), ("recvpktinfo", IP_RECVPKTINFO), ("dontfrag", IP_DONTFRAG), ("bound if", IP_BOUND_IF), ("multicast if", IP_MULTICAST_IF), ("multicast ifindex", IP_MULTICAST_IFINDEX), ("multicast ttl", IP_MULTICAST_TTL), ("multicast loop", IP_MULTICAST_LOOP), ("hdrincl", IP_HDRINCL), ("portrange", IP_PORTRANGE)] { ask(s, n, IPPROTO_IP, o); tell(s, n, IPPROTO_IP, o, 1); tell(s, n, IPPROTO_IP, o, o == IP_MULTICAST_IFINDEX ? 1 : 2); tell(s, n, IPPROTO_IP, o, 0) }
    }
    if family == AF_INET6 {
        for (n, o) in [("v6only", IPV6_V6ONLY), ("hops", IPV6_UNICAST_HOPS), ("multicast if", IPV6_MULTICAST_IF), ("multicast hops", IPV6_MULTICAST_HOPS), ("multicast loop", IPV6_MULTICAST_LOOP), ("recvtclass", IPV6_RECVTCLASS), ("tclass", IPV6_TCLASS), ("bound if", IPV6_BOUND_IF), ("recvpktinfo", 61), ("dontfrag", 62), ("recvhoplimit", 37)] { ask(s, n, IPPROTO_IPV6, o); tell(s, n, IPPROTO_IPV6, o, 1); tell(s, n, IPPROTO_IPV6, o, 2); tell(s, n, IPPROTO_IPV6, o, 0) }
    }
    ask(s, "nothing", SOL_SOCKET, 0x7777); tell(s, "nothing", IPPROTO_IP, 0x7777, 1)
    close(s)
}
// Groups of many who listen
func address(_ text: String) -> in_addr { var a = in_addr(); inet_pton(AF_INET, text, &a); return a }
func address6(_ text: String) -> in6_addr { var a = in6_addr(); inet_pton(AF_INET6, text, &a); return a }
let u = socket(AF_INET, SOCK_DGRAM, 0), u6 = socket(AF_INET6, SOCK_DGRAM, 0)
var g = ip_mreq(imr_multiaddr: address("239.1.2.3"), imr_interface: address("127.0.0.1"))
print("join", setsockopt(u, IPPROTO_IP, IP_ADD_MEMBERSHIP, &g, 8), "again", setsockopt(u, IPPROTO_IP, IP_ADD_MEMBERSHIP, &g, 8), errno)
print("leave", setsockopt(u, IPPROTO_IP, IP_DROP_MEMBERSHIP, &g, 8), "again", setsockopt(u, IPPROTO_IP, IP_DROP_MEMBERSHIP, &g, 8), errno)
var own = address("127.0.0.1")
print("through", setsockopt(u, IPPROTO_IP, IP_MULTICAST_IF, &own, 4)); ask(u, "multicast if", IPPROTO_IP, IP_MULTICAST_IF)
var g6 = ipv6_mreq(ipv6mr_multiaddr: address6("ff02::1234"), ipv6mr_interface: if_nametoindex("lo0"))
print("join", setsockopt(u6, IPPROTO_IPV6, IPV6_JOIN_GROUP, &g6, 20), "again", setsockopt(u6, IPPROTO_IPV6, IPV6_JOIN_GROUP, &g6, 20), errno)
print("leave", setsockopt(u6, IPPROTO_IPV6, IPV6_LEAVE_GROUP, &g6, 20), "again", setsockopt(u6, IPPROTO_IPV6, IPV6_LEAVE_GROUP, &g6, 20), errno)
var wrong = ip_mreq(imr_multiaddr: address("10.0.0.1"), imr_interface: address("127.0.0.1"))
print("no group", setsockopt(u, IPPROTO_IP, IP_ADD_MEMBERSHIP, &wrong, 8), errno)
print("vsock", socket(AF_VSOCK, SOCK_STREAM, 0) > 2, errno)
