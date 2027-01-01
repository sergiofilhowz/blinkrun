// The interfaces to networks, as the kernel tells them over a socket of its own to it. An iPhone has `lo0` and, on a Wi-Fi, `en0`: here they
// are the kernel's own and the one that leads out. What else this machine has isn't shown.

public struct _Interface {
    public var name: String, index: UInt32, most: Int, isUp: Bool
    /// Each with how many bits of it name the network
    public var addresses: [(_Address, Int)] = []
    /// Bytes and packets, in and out
    public var counts: [UInt64] = []
}
private func own(_ name: String) -> String { return name == "lo0" ? "lo" : name == "en0" ? _wayOut ?? "" : "" }
/// The interface that leads out, by Linux's name: the way to everywhere that costs least
private var _wayOut: String? {
    var best: (String, Int)?
    for line in (_native_text("/proc/net/route") ?? "").split(separator: "\n").dropFirst() {
        let words = line.split(separator: "\t")
        guard words.count > 7, words[1] == "00000000", words[7] == "00000000", let cost = Int(words[6]) else { continue }
        if best == nil || cost < best!.1 { best = (String(words[0]), cost) }
    }
    if let best { return best.0 }
    for line in (_native_text("/proc/net/ipv6_route") ?? "").split(separator: "\n") {
        let words = line.split(separator: " ")
        if words.count > 9, words[1] == "00", words[9] != "lo", words[0].allSatisfy({ $0 == "0" }) { return String(words[9]) }
    }
    return nil
}
/// The number of an interface by its name; 0 if there is none.
public func _interfaceIndex(_ name: String) -> UInt32 {
    let name = own(name)
    guard !name.isEmpty, let b = _wholeFile("/sys/class/net/\(name)/ifindex") else { return 0 }
    return UInt32(String(decoding: b.prefix { $0 != 10 }, as: UTF8.self)) ?? 0
}
public func _interfaces() -> [_Interface] {
    var all: [_Interface] = []
    for name in ["lo0", "en0"] {
        let index = _interfaceIndex(name)
        if index == 0 { continue }
        func number(_ what: String) -> UInt64 { return _wholeFile("/sys/class/net/\(own(name))/\(what)").flatMap { UInt64(String(decoding: $0.prefix { $0 != 10 }, as: UTF8.self)) } ?? 0 }
        let state = _wholeFile("/sys/class/net/\(own(name))/operstate").map { String(decoding: $0, as: UTF8.self) } ?? ""
        all.append(_Interface(name: name, index: index, most: Int(number("mtu")), isUp: !state.hasPrefix("down") && (name == "lo0" || !_isOffline), counts: ["rx_bytes", "tx_bytes", "rx_packets", "tx_packets"].map { number("statistics/\($0)") }))
    }
    // RTM_GETADDR, for all there are: a head of 16 bytes, then one of 8 that says the family.
    let s = Int32(system(41, 16, 3 | 0o2000000, 0))
    guard s >= 0 else { return all }
    defer { _ = _native_close(s) }
    var ask = [UInt8](repeating: 0, count: 24), room = [UInt8](repeating: 0, count: 32768)
    (ask[0], ask[4], ask[6], ask[7]) = (24, 22, 1, 3)
    guard _send(s, ask, 24) == 24 else { return all }
    func word(_ at: Int) -> Int { return Int(room[at]) | Int(room[at + 1]) << 8 | Int(room[at + 2]) << 16 | Int(room[at + 3]) << 24 }
    while true {
        let n = _receive(s, &room, 32768)
        var at = 0
        while at + 16 <= n {
            let size = word(at), kind = Int(room[at + 4]) | Int(room[at + 5]) << 8
            guard kind == 20, size >= 24 else { return all }
            let family = room[at + 16], bits = Int(room[at + 17]), index = UInt32(word(at + 20))
            var part = at + 24, found: [UInt8]?
            while part + 4 <= at + size {
                let length = Int(room[part]) | Int(room[part + 1]) << 8, what = Int(room[part + 2])
                guard length >= 4 else { break }
                // IFA_LOCAL before IFA_ADDRESS, which is the other end's where there is one
                if what == 2 || (what == 1 && found == nil) { found = Array(room[(part + 4)..<(part + length)]) }
                part += (length + 3) & ~3
            }
            if let found, let i = all.firstIndex(where: { $0.index == index }), all[i].name == "lo0" || !_isOffline {
                if family == 2, found.count == 4 { all[i].addresses.append((_Address(v4: found), bits)) }
                if family == 10, found.count == 16 { all[i].addresses.append((_Address(v6: found, scope: found[0] == 0xFE && found[1] & 0xC0 == 0x80 ? index : 0), bits)) }
            }
            at += (size + 3) & ~3
        }
        if n <= 0 { return all }
    }
}
