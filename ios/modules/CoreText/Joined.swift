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
    /// Of the system's font only the letters are known, not its glyphs: a letter and its accent are the one letter for both there.
    public func composed(_ units: [UInt16], _ range: Range<Int>) -> [UInt16] {
        func joins(_ c: UInt16) -> Bool { (0x300..<0x370).contains(c) }
        guard file == nil, range.contains(where: { joins(units[$0]) }) else { return units }
        var out = units
        for i in range.dropFirst() where joins(units[i]) && !joins(units[i - 1]) {
            var end = i + 1
            while end < range.upperBound, joins(units[end]) { end += 1 }
            let one = Array(String(decoding: units[i - 1..<end], as: UTF16.self).precomposedStringWithCanonicalMapping.utf16)
            if one.count == 1 { out[i - 1] = one[0]; for k in i..<end { out[k] = Self.taken } }
        }
        return out
    }
    private func shape(_ units: ArraySlice<UInt16>, _ from: Int, _ spaced: Bool) -> JoinedLetters {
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
