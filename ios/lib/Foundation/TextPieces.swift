// A text cut into words, numbers and signs, for those who look for days and places in it.

struct TextPieces {
    enum Kind { case word, number, sign }
    /// A word in small letters, and what it starts with; whether a space or the end of a line stands before it
    struct Piece { let kind: Kind, at: Range<Int>, text: String, value: Int, gap: Bool, line: Bool, capital: Bool; var digits: Int { at.count } }
    let u: [UInt16], all: [Piece], start: Int, end: Int

    init(_ u: [UInt16]) { self.init(u, 0..<u.count) }
    init(_ u: [UInt16], _ range: Range<Int>) {
        var out: [Piece] = [], i = range.lowerBound, gap = true, line = true
        func isDigit(_ c: UInt16) -> Bool { (48...57).contains(c) || (0x660...0x669).contains(c) }
        func isLetter(_ c: UInt16) -> Bool { (97...122).contains(c | 32) || c >= 0xC0 && c < 0x2000 && c != 0xD7 && c != 0xF7 }
        while i < range.upperBound {
            let s = i, c = u[i]
            switch c {
            case 10, 13, 0x2028, 0x2029: (gap, line) = (true, true); i += 1; continue
            case 9, 32, 160, 0x2002...0x200A, 0x202F: gap = true; i += 1; continue
            case _ where isDigit(c):
                while i < range.upperBound, isDigit(u[i]) { i += 1 }
                let t = String(decoding: u[s..<i], as: UTF16.self)
                out.append(Piece(kind: .number, at: s..<i, text: t, value: i - s < 10 ? u[s..<i].reduce(0) { $0 * 10 + Int($1 & 15) } : .max, gap: gap, line: line, capital: false))
            case _ where isLetter(c):
                while i < range.upperBound, isLetter(u[i]) { i += 1 }
                let t = String(decoding: u[s..<i], as: UTF16.self), small = t.lowercased()
                out.append(Piece(kind: .word, at: s..<i, text: small, value: 0, gap: gap, line: line, capital: t.first != small.first))
            default: i += 1; out.append(Piece(kind: .sign, at: s..<i, text: String(decoding: u[s..<i], as: UTF16.self), value: 0, gap: gap, line: line, capital: false))
            }
            (gap, line) = (false, false)
        }
        (self.u, all, start, end) = (u, out, range.lowerBound, range.upperBound)
    }
    func word(_ i: Int) -> String { all.indices.contains(i) && all[i].kind == .word ? all[i].text : "" }
    func sign(_ i: Int) -> String { all.indices.contains(i) && all[i].kind == .sign ? all[i].text : "" }
    func number(_ i: Int) -> Piece? { all.indices.contains(i) && all[i].kind == .number ? all[i] : nil }
    /// Right after the one before, without a space
    func joined(_ i: Int) -> Bool { all.indices.contains(i) && !all[i].gap }
    func isOneOf(_ i: Int, _ words: Set<String>) -> Bool { words.contains(word(i)) }
    /// What stands from one piece to before another, as it is written
    func written(_ r: Range<Int>) -> String { String(decoding: u[all[r.lowerBound].at.lowerBound..<all[r.upperBound - 1].at.upperBound], as: UTF16.self) }
    func place(_ r: Range<Int>) -> NSRange { NSRange(all[r.lowerBound].at.lowerBound..<all[r.upperBound - 1].at.upperBound) }
}
