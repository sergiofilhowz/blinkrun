import Native

/// Where a line of words may end: Unicode's rules (UAX #14) as Apple's systems have them.
@_spi(Modules) public enum Breaks {
    /// For each unit of a text, whether a line may end before it.
    public static func all(_ u: [UInt16]) -> [Bool] { _native_line_breaks(u) }
}
