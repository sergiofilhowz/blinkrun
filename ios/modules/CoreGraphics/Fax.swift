import Foundation

/// Pictures of one bit as fax machines send them (ITU-T T.4 and T.6): how long the runs of white and black are, by themselves or by what the row above has.
struct Fax {
    /// How rows are written: less than 0 by the row above alone, 0 by themselves, more than 0 mixed.
    var kind = 0, columns = 1728, rows = 0, aligned = false, blackIsOne = false
    private var b: [UInt8], at = 0
    init(_ b: [UInt8]) { self.b = b }

    private static let white = table("00110101 000111 0111 1000 1011 1100 1110 1111 10011 10100 00111 01000 001000 000011 110100 110101 101010 101011 0100111 0001100 0001000 0010111 0000011 0000100 0101000 0101011 0010011 0100100 0011000 00000010 00000011 00011010 00011011 00010010 00010011 00010100 00010101 00010110 00010111 00101000 00101001 00101010 00101011 00101100 00101101 00000100 00000101 00001010 00001011 01010010 01010011 01010100 01010101 00100100 00100101 01011000 01011001 01011010 01011011 01001010 01001011 00110010 00110011 00110100",
        "11011 10010 010111 0110111 00110110 00110111 01100100 01100101 01101000 01100111 011001100 011001101 011010010 011010011 011010100 011010101 011010110 011010111 011011000 011011001 011011010 011011011 010011000 010011001 010011010 011000 010011011")
    private static let black = table("0000110111 010 11 10 011 0011 0010 00011 000101 000100 0000100 0000101 0000111 00000100 00000111 000011000 0000010111 0000011000 0000001000 00001100111 00001101000 00001101100 00000110111 00000101000 00000010111 00000011000 000011001010 000011001011 000011001100 000011001101 000001101000 000001101001 000001101010 000001101011 000011010010 000011010011 000011010100 000011010101 000011010110 000011010111 000001101100 000001101101 000011011010 000011011011 000001010100 000001010101 000001010110 000001010111 000001100100 000001100101 000001010010 000001010011 000000100100 000000110111 000000111000 000000100111 000000101000 000001011000 000001011001 000000101011 000000101100 000001011010 000001100110 000001100111",
        "0000001111 000011001000 000011001001 000001011011 000000110011 000000110100 000000110101 0000001101100 0000001101101 0000001001010 0000001001011 0000001001100 0000001001101 0000001110010 0000001110011 0000001110100 0000001110101 0000001110110 0000001110111 0000001010010 0000001010011 0000001010100 0000001010101 0000001011010 0000001011011 0000001100100 0000001100101")
    /// For each 13 bits that may come next: the length of a run and how many of the bits say it.
    private static func table(_ short: String, _ long: String) -> [(run: Int16, bits: UInt8)] {
        var t = [(run: Int16, bits: UInt8)](repeating: (-1, 0), count: 1 << 13)
        func put(_ s: Substring, _ run: Int) { let n = s.utf8.count, v = Int(s, radix: 2)! << (13 - n); for i in 0..<(1 << (13 - n)) { t[v + i] = (Int16(run), UInt8(n)) } }
        for (i, s) in short.split(separator: " ").enumerated() { put(s, i) }
        for (i, s) in long.split(separator: " ").enumerated() { put(s, 64 * (i + 1)) }
        for (i, s) in "00000001000 00000001100 00000001101 000000010010 000000010011 000000010100 000000010101 000000010110 000000010111 000000011100 000000011101 000000011110 000000011111".split(separator: " ").enumerated() { put(s, 1792 + 64 * i) }
        return t
    }
    private func peek(_ n: Int) -> Int {
        var v = 0
        for i in 0..<4 { let k = at >> 3 + i; v = v << 8 | (k < b.count ? Int(b[k]) : 0) }
        return v >> (32 - n - at & 7) & (1 << n - 1)
    }
    private mutating func run(_ isBlack: Bool) -> Int? {
        var all = 0
        while true {
            let (r, n) = (isBlack ? Self.black : Self.white)[peek(13)]
            guard r >= 0 else { return nil }
            at += Int(n)
            all += Int(r)
            if r < 64 { return all }
        }
    }
    /// The end of a row, which may have any number of zeros before it.
    private mutating func skipEnd() -> Bool {
        let from = at
        while at < b.count * 8, peek(1) == 0 { at += 1 }
        if at - from >= 11, at < b.count * 8 { at += 1; return true }
        at = from
        return false
    }
    /// Rows one after the other, each of whole bytes; 0 is black unless it is asked for otherwise.
    mutating func rows(_ most: Int = 1 << 16) -> [UInt8] {
        let wide = (columns + 7) / 8
        var out: [UInt8] = [], above = [columns, columns], done = 0
        while at < b.count * 8, rows == 0 || done < rows, done < most {
            if kind >= 0 { var ends = 0; while skipEnd() { ends += 1; if kind > 0, ends > 1 { at += 1 }; if ends >= 6 { return out } } } else if peek(24) == 0x001001 { break }
            var flat = kind == 0
            if kind > 0 { flat = peek(1) == 1; at += 1 }
            if aligned { at = (at + 7) & ~7 }
            var now: [Int] = [], x = 0, isBlack = false, fine = true
            if flat {
                while x < columns { guard let r = run(isBlack) else { fine = false; break }; x += r; now.append(min(x, columns)); isBlack.toggle() }
            } else {
                // `x` is where this row is, and what is next above it changes to the other colour there.
                var first = true, i = 0
                while x < columns {
                    while i > 0, above[i - 1] > x { i -= 1 }
                    while i < above.count, above[i] <= x && !(first && above[i] == 0 && x == 0) || i & 1 != (isBlack ? 1 : 0) { i += 1 }
                    let b1 = i < above.count ? above[i] : columns, b2 = i + 1 < above.count ? above[i + 1] : columns
                    func to(_ d: Int, _ bits: Int) { at += bits; x = max(0, min(columns, b1 + d)); now.append(x); isBlack.toggle(); first = false }
                    let v = peek(7)
                    if v >> 6 == 1 { to(0, 1) }
                    else if v >> 4 == 3 { to(1, 3) } else if v >> 4 == 2 { to(-1, 3) }
                    else if v >> 4 == 1 {
                        at += 3
                        guard let p = run(isBlack), let q = run(!isBlack) else { fine = false; break }
                        now += [min(columns, x + p), min(columns, x + p + q)]
                        x = min(columns, x + p + q)
                        first = false
                    }
                    else if v >> 3 == 1 { at += 4; x = b2; first = false }
                    else if v >> 1 == 3 { to(2, 6) } else if v >> 1 == 2 { to(-2, 6) } else if v == 3 { to(3, 7) } else if v == 2 { to(-3, 7) }
                    else { fine = false; break }
                }
            }
            if !fine, kind < 0 { break }
            // Where its colour changes, and back: what lies between is black.
            var row = [UInt8](repeating: 0, count: wide), i = 0
            while i < now.count { let from = now[i], to = i + 1 < now.count ? now[i + 1] : columns; var p = from; while p < to { if p & 7 == 0, to - p >= 8 { row[p >> 3] = 255; p += 8 } else { row[p >> 3] |= 128 >> UInt8(p & 7); p += 1 } }; i += 2 }
            out += blackIsOne ? row : row.map { ~$0 }
            above = now + [columns, columns]
            done += 1
            if !fine { while at < b.count * 8, peek(12) != 1 { at += 1 } }
        }
        if rows > done { out += [UInt8](repeating: blackIsOne ? 0 : 255, count: (rows - done) * wide) }
        return out
    }
}
