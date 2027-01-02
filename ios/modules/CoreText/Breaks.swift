import Native

/// Where a line of words may end: Unicode's rules (UAX #14) as Apple's systems have them.
@_spi(Modules) public enum Breaks {
    /// For each unit of a text, whether a line may end before it.
    public static func all(_ u: [UInt16]) -> [Bool] { _native_line_breaks(u) }
    /// For each unit of a word, whether a line may end before it with a hyphen; nothing for a language without hyphens.
    public static func hyphens(_ word: [UInt16], _ language: String) -> [Bool]? { _native_hyphen_cuts(word, language) }
    /// The same, and where what is left of a word when it was cut may be cut again: what a language says of a whole word doesn't hold for its parts.
    public static func allHyphens(_ word: [UInt16], _ language: String) -> [Bool]? {
        guard var all = hyphens(word, language), all.contains(true) else { return hyphens(word, language) }
        var from = 0
        for k in 1...word.count where k == word.count || all[k] {
            if k - from > 3, k - from < word.count, let more = hyphens(Array(word[from..<k]), language) { for i in more.indices where more[i] { all[from + i] = true } }
            from = k
        }
        return all
    }
    /// Whether a unit is a part of the letter before it, which no line parts it from: the second half of a pair, and vowels beside their consonant.
    public static func belongs(_ u: UInt16) -> Bool { (0xDC00..<0xE000).contains(u) || u == 0xE33 || u == 0xEB3 || u >= 0x900 && u < 0xAC00 && UnicodeScalar(u)?.properties.generalCategory == .spacingMark }
}
