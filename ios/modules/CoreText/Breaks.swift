import Foundation

/// Where a line of words may end.
@_spi(Modules) public enum Breaks {
    /// Whether a line may end before the unit at `i`.
    public static func may(_ u: [UInt16], _ i: Int) -> Bool {
        let a = u[i - 1], b = u[i]
        if b == 0x20 || b == 9 { return false }
        if a == 0x20 || a == 0x200B { return true }
        if a == 0x2D || a == 0x2010 || a == 0x2013 || a == 0x2014 { return i > 1 && u[i - 2] != 0x20 && !(0x30...0x39).contains(b) }
        if a == 0x2F || a == 0x3F { return isLetter(b) }
        func wide(_ c: UInt16) -> Bool { (0x2E80..<0xA4D0).contains(c) || (0xAC00..<0xD7B0).contains(c) || (0xF900..<0xFB00).contains(c) }
        if [0x3001, 0x3002, 0x300D, 0x300F, 0x3011, 0xFF01, 0xFF0C, 0xFF1F, 0xFF09].contains(b) || [0x300C, 0x300E, 0x3010, 0xFF08].contains(a) { return false }
        return wide(a) || wide(b) && !(0x21...0x2F).contains(a)
    }
    private static func isLetter(_ c: UInt16) -> Bool { (0x41...0x5A).contains(c) || (0x61...0x7A).contains(c) || c > 0xBF }
}
