import CoreGraphics

// Letters that a font draws in another way beside each other: an arrow for `->`, two in one, a colon as high as the digits around it, an
// accent over its letter. Which glyphs those are only the painter's shaper knows; most text has none, and isn't sent there.

/// A stretch of a text, by its UTF-16 units. A glyph stands where the pen is at its unit, and `x` and `y` (up) from there.
public struct JoinedLetters: Sendable {
    public var range: Range<Int>, glyphs: [(glyph: CGGlyph, unit: Int, x: CGFloat, y: CGFloat)] = []
    /// How far the pen goes on for each unit: for the first of those that are one glyph, all of it.
    public var advances: [CGFloat]
}
extension FontFile {
    /// The glyphs that these features may change because of what is beside them, or that are the first of several that they make one.
    func joining(_ usual: [String], asked: [String]) -> Set<UInt16> {
        lock.withLock {
            let key = usual.joined(separator: " ") + "/" + asked.joined(separator: " ")
            if let known = joins[key] { return known }
            var all: Set<UInt16> = []
            func u16(_ i: Int) -> Int { i >= 0 && i + 1 < bytes.count ? Int(bytes[i]) << 8 | Int(bytes[i + 1]) : 0 }
            func u32(_ i: Int) -> Int { u16(i) << 16 | u16(i + 2) }
            func number(_ tag: String) -> Int { tag.utf8.reduce(0) { $0 << 8 | Int($1) } }
            if let g = tables["GSUB"] {
                let features = g + u16(g + 6), lookups = g + u16(g + 8), some = usual.map(number), more = asked.map(number)
                for k in 0..<u16(features) {
                    let tag = u32(features + 2 + 6 * k), t = features + u16(features + 6 + 6 * k)
                    guard some.contains(tag) || more.contains(tag) else { continue }
                    for i in 0..<u16(t + 2) {
                        let l = lookups + u16(lookups + 2 + 2 * u16(t + 4 + 2 * i))
                        for k in 0..<u16(l + 4) {
                            var t = l + u16(l + 6 + 2 * k), type = u16(l)
                            if type == 7 { type = u16(t + 2); t += u32(t + 4) }
                            // One glyph for another, wherever it is, is found without this.
                            if type == 1, !some.contains(tag) { continue }
                            var c = t + u16(t + 2)
                            if type == 5, u16(t) == 3 { c = t + u16(t + 6) }
                            if type == 6, u16(t) == 3 { c = t + u16(t + 6 + 2 * u16(t + 2)) }
                            if u16(c) == 1 { for i in 0..<u16(c + 2) { all.insert(UInt16(u16(c + 4 + 2 * i))) } }
                            else { for i in 0..<u16(c + 2) { let r = c + 4 + 6 * i; if u16(r) <= u16(r + 2) { for g in u16(r)...u16(r + 2) { all.insert(UInt16(g)) } } } }
                        }
                    }
                }
            }
            joins[key] = all
            return all
        }
    }
}
extension CTFont {
    /// What was found before, by the font and what is asked of it.
    private static let lock = NSLock()
    nonisolated(unsafe) private static var known: [String: [String: JoinedLetters]] = [:]

    /// The stretches of a text that have such letters. `spaced`: the letters stand farther apart than usual, and two are never one then.
    public func joined(_ units: ArraySlice<UInt16>, spaced: Bool = false, _ ways: Ways? = nil) -> [JoinedLetters] {
        guard let file, units.count > 1, !joiners.isEmpty || units.contains(where: { $0 >= 0x300 }) else { return [] }
        var out: [JoinedLetters] = [], from = units.startIndex, i = from, some = false
        func close() {
            if some, i - from > 1 { out.append(shape(units[from..<i], from, spaced)) }
            some = false
        }
        while i < units.endIndex {
            let c = units[i]
            // What the font lacks is another's, and a line ends where it is told to.
            if let ways, i > from, ways.isLeftward(i) != ways.isLeftward(i - 1) { close(); from = i }
            if c < 0x20 || c & 0xF800 == 0xD800 || file.glyphs[UInt32(c)] == nil { close(); i += 1; from = i; continue }
            if !some { some = (0x300..<0x370).contains(c) || (0x590..<0x1100).contains(c) || joiners.contains(c) }
            i += 1
        }
        close()
        return out
    }
    /// Put for an accent that is in the letter before it.
    public static let taken: UInt16 = 0x34F
    /// Put for a colon between digits, which stands as high as they do: no text has this one, and the painter knows it.
    public static let raised: UInt16 = 0xFDD0
    /// Of the system's font only the letters are known, not its glyphs: a letter and its accent are the one letter for both there.
    public func composed(_ given: [UInt16], _ range: Range<Int>) -> [UInt16] {
        func joins(_ c: UInt16) -> Bool { (0x300..<0x370).contains(c) }
        guard file == nil else { return given }
        var units = given
        if let high = raised(given[range]) { units.replaceSubrange(range, with: high) }
        guard range.contains(where: { joins(units[$0]) }) else { return units }
        var out = units
        for i in range.dropFirst() where joins(units[i]) && !joins(units[i - 1]) {
            var end = i + 1
            while end < range.upperBound, joins(units[end]) { end += 1 }
            let one = Array(String(decoding: units[i - 1..<end], as: UTF16.self).precomposedStringWithCanonicalMapping.utf16)
            if one.count == 1 { out[i - 1] = one[0]; for k in i..<end { out[k] = Self.taken } }
        }
        return out
    }
    /// A text with its colons raised where they have to be; nil if none has.
    func raised(_ units: ArraySlice<UInt16>) -> ArraySlice<UInt16>? {
        guard units.count > 2, file == nil, face == nil, system != .mono, units.contains(0x3A) else { return nil }
        var out = units, some = false
        func digit(_ c: UInt16) -> Bool { (0x30...0x39).contains(c) }
        // Between capitals as well, but for those with serifs; and where the letters are round or lean, one of the two has to be a digit.
        func high(_ c: UInt16) -> Bool { digit(c) || system != .serif && (c < 0x80 ? (0x41...0x5A).contains(c) : c < 0x530 && UnicodeScalar(c)?.properties.isUppercase == true) }
        for i in units.indices.dropFirst().dropLast() where units[i] == 0x3A && high(units[i - 1]) && high(units[i + 1]) {
            if system != .rounded && !leans || digit(units[i - 1]) || digit(units[i + 1]) { (out[i], some) = (Self.raised, true) }
        }
        return some ? out : nil
    }
    /// How much nearer than its width a digit and a raised colon are, in 2048ths: of small letters, of large ones, of both when they are bold, and of large ones when they are as
    /// light as they get.
    private static let beforeRaised: [[CGFloat]] = [[0, 0, 0, 0, 0, 0, 0, -20, 0, 0], [0, 0, 0, 0, 0, 0, 0, -30, 0, 0], [-15, 0, 0, 0, 0, 0, 0, -20, 0, -15], [0, 0, 0, 0, 0, 0, 0, -20, 0, 0], [0, -64.6, -37, 0, 0, -18.5, 0, -85.4, 0, 0]]
    private static let afterRaised: [[CGFloat]] = [[0, 0, 10, -10, 0, 33, 0, -20, 0, 0], [0, 0, 0, 0, 0, 0, 0, -40, 0, 0], [-15, 0, 5, -5, 0, 16.5, -15, -10, 0, 0], [0, 0, 0, -5, 0, -10, 0, -35, 0, 0], [0, 0, 0, 0, 0, 0, 0, -77, 0, 0]]
    func kernRaised(_ a: UInt32, _ b: UInt32) -> CGFloat {
        let first = b == UInt32(Self.raised), d = first ? a : b
        guard !hasEvenDigits, (0x30...0x39).contains(d) else { return 0 }
        let p = place, bold = p.light == 1 ? p.between / 0.5 : 0, light = p.light == 0 ? 1 - p.between : 0, i = Int(d - 0x30)
        if system == .serif { return first && i == 1 ? (-78.1 + 2.5 * p.large / 1.5172 + 5.8 * bold) * size / 2048 : 0 }
        let l = system == .rounded ? 1 : max(0, min(1, p.large))
        if slant != matrix.c { return (first ? i == 1 ? -27.9 * l * light : 0 : i == 7 ? -30 : 0) * size / 2048 }
        let all = first ? Self.beforeRaised : Self.afterRaised, w = min(1, bold), small = all[0][i] * (1 - w) + all[2][i] * w, large = all[1][i] * (1 - w) + all[3][i] * w
        return (small * (1 - l) + (large + (all[4][i] - large) * light) * l) * size / 2048
    }
    private func shape(_ units: ArraySlice<UInt16>, _ from: Int, _ spaced: Bool) -> JoinedLetters {
        if let loose {
            var j = loose.shape(units, from, spaced)
            for i in j.glyphs.indices { j.glyphs[i].x *= matrix.a; j.glyphs[i].y *= matrix.d }
            j.advances = j.advances.map { $0 * matrix.a }
            return j
        }
        let text = String(decoding: units, as: UTF16.self), key = "\(listName) \(size) \(wishes) \(spaced)"
        func moved(_ j: JoinedLetters) -> JoinedLetters {
            var j = j
            j.range = from..<from + units.count
            for i in j.glyphs.indices { j.glyphs[i].unit += from }
            return j
        }
        if let j = Self.lock.withLock({ Self.known[key]?[text] }) { return moved(j) }
        var asked = wishes
        if spaced { for tag: UInt32 in [0x6C69_6761, 0x636C_6967] where !asked.contains(where: { $0.tag == tag }) { asked.append((tag, 0)) } }
        // From where a letter starts among the bytes to where it does among the units.
        var place: [Int] = [], unit = 0
        for s in text.unicodeScalars { for _ in 0..<s.utf8.count { place.append(unit) }; unit += s.utf16.count }
        var j = JoinedLetters(range: 0..<units.count, advances: [CGFloat](repeating: 0, count: units.count)), pen: CGFloat = 0, last = -1
        for g in DisplayList.shape(self, size: size, asked, text) {
            let at = place.isEmpty ? 0 : place[min(g.byte, place.count - 1)]
            if at != last { (pen, last) = (0, at) }
            j.glyphs.append((g.glyph, at, pen + g.x, g.y))
            j.advances[at] += g.advance
            pen += g.advance
        }
        Self.lock.withLock {
            if Self.known[key]?.count ?? 0 > 500 || Self.known.count > 60 { Self.known = [:] }
            Self.known[key, default: [:]][text] = j
        }
        return moved(j)
    }
}
