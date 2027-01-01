import Native

/// Where a line of words may end: Unicode's rules (UAX #14) as Apple's systems have them.
@_spi(Modules) public enum Breaks {
    /// For each unit of a text, whether a line may end before it.
    public static func all(_ u: [UInt16]) -> [Bool] { _native_line_breaks(u) }
    /// For each unit of a word, whether a line may end before it with a hyphen; nothing for a language without hyphens.
    public static func hyphens(_ word: [UInt16], _ language: String) -> [Bool]? { _native_hyphen_cuts(word, language) }
    /// Whether a unit is a part of the letter before it, which no line parts it from: the second half of a pair, and vowels beside their consonant.
    public static func belongs(_ u: UInt16) -> Bool { (0xDC00..<0xE000).contains(u) || u == 0xE33 || u == 0xEB3 || u >= 0x900 && u < 0xAC00 && UnicodeScalar(u)?.properties.generalCategory == .spacingMark }
}
