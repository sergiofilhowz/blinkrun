func two(_ n: Int32) -> (Int32, UInt16) { (n, UInt16(n) + 1) }
func both() throws -> ((Int32, UInt16), (Int32, UInt16)) { (two(5), two(7)) }
final class Ear {
    let tcp: UInt16
    let udp: UInt16
    private let server: Int32
    private let datagram: Int32
    init() throws { ((server, tcp), (datagram, udp)) = try both(); print(server, tcp, datagram, udp) }
}
_ = try Ear()
var a = 0, b = 0, c = 0
((a, b), c) = ((1, 2), 3)
print(a, b, c)
(a, (b, c)) = (4, (5, 6))
print(a, b, c)
