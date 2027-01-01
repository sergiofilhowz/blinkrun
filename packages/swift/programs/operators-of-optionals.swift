// Operators of one's own in an extension of an optional, with literals beside them
extension UInt8? {
    static func == (i: Self, s: Unicode.Scalar) -> Bool { return i == UInt8(ascii: s) }
    static func != (i: Self, s: Unicode.Scalar) -> Bool { return i != UInt8(ascii: s) }
    static func ~= (s: Unicode.Scalar, i: Self) -> Bool { return i == UInt8(ascii: s) }
}
func f(_ b: [UInt8]) -> Bool {
    let c = b[0]
    guard c != "\n" else { return false }
    if b[0] == "#", b[1] == ">" { return true }
    switch b.first { case "a": return true; case "b", "c": return false; default: break }
    switch c { case "a": return true; case "b", "c": return false; default: return c == 3 }
}
print(f([35, 62]), f([10]), f([97]), f([3]))
