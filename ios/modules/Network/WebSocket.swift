import CryptoKit
import Foundation
import Native

// WebSocket's greeting and frames (RFC 6455), for both ends

struct Frames {
    let client: Bool
    /// What has come and isn't taken apart yet
    var got: [UInt8] = []
    private var at = 0, kind = 0, parts: [UInt8] = []
    init(client c: Bool) { client = c }

    /// A frame with all of a message. What a client sends is mixed with four bytes of chance.
    func frame(_ opcode: Int, _ body: [UInt8]) -> [UInt8] {
        let n = body.count, mask: UInt8 = client ? 128 : 0
        var all: [UInt8] = [128 | UInt8(opcode)]
        all.reserveCapacity(n + 14)
        if n < 126 { all.append(mask | UInt8(n)) } else if n < 65536 { all += [mask | 126, UInt8(n >> 8), UInt8(n & 255)] } else { all.append(mask | 127); for i in 0..<8 { all.append(UInt8(truncatingIfNeeded: n >> (56 - 8 * i))) } }
        guard client else { return all + body }
        let m = _chance(4)
        all += m
        for i in 0..<n { all.append(body[i] ^ m[i & 3]) }
        return all
    }
    enum Wrong: Error { case broken, tooLong }
    /// The next whole message, or a word between two of its parts
    mutating func next(_ most: Int) throws -> (Int, [UInt8])? {
        while true {
            let have = got.count - at
            guard have >= 2 else { break }
            let first = got[at], opcode = Int(first & 15), short = Int(got[at + 1] & 127), masked = got[at + 1] & 128 != 0
            var head = 2, n = short
            if short == 126 { head = 4 } else if short == 127 { head = 10 }
            if masked == client || first & 0x70 != 0 || ![0, 1, 2, 8, 9, 10].contains(opcode) || opcode > 7 && (first & 128 == 0 || short > 125) || opcode == 0 && kind == 0 || (opcode == 1 || opcode == 2) && kind != 0 { throw Wrong.broken }
            guard have >= head + (masked ? 4 : 0) else { break }
            if head > 2 { n = 0; for i in 2..<head { n = n << 8 | Int(got[at + i]) } }
            if n < 0 { throw Wrong.broken }
            if opcode < 8, most > 0, parts.count + n > most { throw Wrong.tooLong }
            let from = at + head + (masked ? 4 : 0)
            guard got.count >= from + n else { break }
            var body = Array(got[from..<(from + n)])
            if masked { let m = Array(got[(from - 4)..<from]); for i in 0..<n { body[i] ^= m[i & 3] } }
            at = from + n
            if opcode > 7 { return (opcode, body) }
            if opcode != 0 { kind = opcode }
            if parts.isEmpty { parts = body } else { parts += body }
            if first & 128 != 0 { let all = parts, k = kind; (parts, kind) = ([], 0); return (k, all) }
        }
        if at > 0 { got.removeFirst(at); at = 0 }
        return nil
    }
    /// The head of a request or an answer, when all of it is there: its first line, and what is after it
    mutating func greeting() -> (String, [(name: String, value: String)])? {
        var end = 3
        while end < got.count, !(got[end] == 10 && got[end - 1] == 13 && got[end - 2] == 10) { end += 1 }
        guard end < got.count else { return nil }
        var lines = String(decoding: got[..<end], as: UTF8.self).components(separatedBy: "\r\n")
        got.removeFirst(end + 1)
        let first = lines.removeFirst()
        return (first, lines.compactMap { l in l.firstIndex(of: ":").map { (String(l[..<$0]), l[l.index(after: $0)...].trimmingCharacters(in: .whitespaces)) } })
    }
    static func word(_ key: String) -> String { Data(Insecure.SHA1.hash(data: Data((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString() }
    /// Without what belongs to the greeting itself
    static func others(_ h: [(name: String, value: String)]) -> [(name: String, value: String)] { h.filter { !["upgrade", "connection"].contains($0.name.lowercased()) && !$0.name.lowercased().hasPrefix("sec-websocket-") } }
}
