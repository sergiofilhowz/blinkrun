import Foundation
import Network
print(NWEndpoint.Port.http, NWEndpoint.Port(rawValue: 8080)!, NWEndpoint.Port("443") as Any, NWEndpoint.Port("x") as Any, NWEndpoint.Port.any)
for h in ["localhost", "127.0.0.1", "::1", "fe80::1%lo0", "::ffff:1.2.3.4", "1.2.3", "example.com."] as [NWEndpoint.Host] { let d = String(reflecting: h); print(h, d); switch h { case .name(let n, let i): print(" name", n, i as Any); case .ipv4(let a): print(" v4", a, a.rawValue.count, a.isLoopback, a.isMulticast, a.interface as Any); case .ipv6(let a): print(" v6", a, a.isLoopback, a.isLinkLocal, a.asIPv4 as Any, a.interface as Any); @unknown default: break } }
print(NWEndpoint.hostPort(host: "localhost", port: 80), NWEndpoint.hostPort(host: "::1", port: 80), NWEndpoint.service(name: "a", type: "_b._tcp", domain: "local.", interface: nil), NWEndpoint.unix(path: "/tmp/x"), NWEndpoint.url(URL(string: "https://example.com/a")!))
print(IPv4Address("1.2.3.4")!.rawValue as NSData, IPv4Address("1.2.3") as Any, IPv6Address("1::2")!, IPv6Address("x") as Any, IPv4Address.any, IPv6Address.any, IPv4Address("224.0.0.251")!.isMulticast, IPv6Address("ff02::fb")!.isMulticast, IPv6Address("::ffff:1.2.3.4")!)
print(NWEndpoint.hostPort(host: "localhost", port: 80) == NWEndpoint.hostPort(host: .name("localhost", nil), port: .http), NWEndpoint.Host("LOCALHOST") == NWEndpoint.Host("localhost"))
for e in [NWError.posix(.ECONNREFUSED), .posix(.ECANCELED), .dns(-65554), .dns(-65537), .tls(-9808), .tls(-9836), .tls(-9813)] { let n = e as NSError; print(e, "|", String(reflecting: e), "|", e.localizedDescription, "|", n.domain, n.code, n.userInfo) }
print(NWParameters.tcp.debugDescription, "|", NWParameters.tls.debugDescription, "|", NWParameters.udp.debugDescription)
print(NWInterface.InterfaceType.wifi, NWPath.Status.satisfied, NWProtocolTCP.definition, NWProtocolTLS.definition.name, NWProtocolUDP.definition.name, NWProtocolWebSocket.definition.name, NWProtocolIP.definition.name)
exit(0)
