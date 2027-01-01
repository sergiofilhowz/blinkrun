import Native

/// Where a line of words may end: Unicode's rules (UAX #14) as Apple's systems have them.
@_spi(Modules) public enum Breaks {
    /// For each unit of a text, whether a line may end before it.
    public static func all(_ u: [UInt16]) -> [Bool] { _native_line_breaks(u) }
    /// For each unit of a word, whether a line may end before it with a hyphen; nothing for a language without hyphens.
    public static func hyphens(_ word: [UInt16], _ language: String) -> [Bool]? { _native_hyphen_cuts(word, language) }
}
