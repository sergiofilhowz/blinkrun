open class Scanner: NSObject, @unchecked Sendable {
    public enum NumberRepresentation: Sendable { case decimal, hexadecimal }
    public let string: String
    open var charactersToBeSkipped: CharacterSet? = .whitespacesAndNewlines
    open var caseSensitive = false
    open var locale: Any?
    open var currentIndex: String.Index
    public init(string: String) { self.string = string; currentIndex = string.startIndex }
    open class func localizedScanner(with s: String) -> Any { let c = Scanner(string: s); c.locale = Locale.current; return c }
    open var scanLocation: Int { get { string.utf16.distance(from: string.startIndex, to: currentIndex) } set { currentIndex = string.utf16.index(string.startIndex, offsetBy: newValue) } }
    private func skipped() -> String.Index {
        guard let s = charactersToBeSkipped else { return currentIndex }
        let u = string.unicodeScalars
        var i = currentIndex
        while i < u.endIndex, s.contains(u[i]) { i = u.index(after: i) }
        return i
    }
    open var isAtEnd: Bool { skipped() == string.endIndex }
    open func scanCharacter() -> Character? { let i = skipped(); guard i < string.endIndex else { return nil }; currentIndex = string.index(after: i); return string[i] }
    open func scanString(_ s: String) -> String? {
        let i = skipped()
        guard let r = string[i...].range(of: s, options: caseSensitive ? .anchored : [.anchored, .caseInsensitive]) else { return nil }
        currentIndex = r.upperBound
        return String(string[r])
    }
    open func scanUpToString(_ s: String) -> String? {
        let i = skipped(), end = string[i...].range(of: s, options: caseSensitive ? [] : .caseInsensitive)?.lowerBound ?? string.endIndex
        guard end > i else { return nil }
        currentIndex = end
        return String(string[i..<end])
    }
    private func run(_ f: (Unicode.Scalar) -> Bool) -> String? {
        let i = skipped(), u = string.unicodeScalars
        var k = i
        while k < u.endIndex, f(u[k]) { k = u.index(after: k) }
        guard k > i else { return nil }
        currentIndex = k
        return String(string[i..<k])
    }
    open func scanCharacters(from s: CharacterSet) -> String? { run { s.contains($0) } }
    open func scanUpToCharacters(from s: CharacterSet) -> String? { run { !s.contains($0) } }

    private func whole(_ hex: Bool) -> (Bool, UInt64)? {
        let u = string.utf8
        var i = skipped(), minus = false, v: UInt64 = 0, any = false, over = false
        if !hex, i < u.endIndex, u[i] == 45 || u[i] == 43 { minus = u[i] == 45; i = u.index(after: i) }
        if hex, i < u.endIndex, u[i] == 48, case let k = u.index(after: i), k < u.endIndex, u[k] | 32 == 120, case let n = u.index(after: k), n < u.endIndex, Scanner.digit(u[n]) != nil { i = n }
        while i < u.endIndex, let d = Scanner.digit(u[i]), hex || d < 10 {
            let (a, o) = v.multipliedReportingOverflow(by: hex ? 16 : 10), (b, p) = a.addingReportingOverflow(UInt64(d))
            over = over || o || p; v = b; any = true; i = u.index(after: i)
        }
        guard any else { return nil }
        currentIndex = i
        return (minus, over ? .max : v)
    }
    private static func digit(_ c: UInt8) -> Int? { c >= 48 && c <= 57 ? Int(c) - 48 : c | 32 >= 97 && c | 32 <= 102 ? Int(c | 32) - 87 : nil }
    /// What is too large is the largest there is.
    open func scanInt64(representation r: NumberRepresentation = .decimal) -> Int64? { whole(r == .hexadecimal).map { m, v in m ? v > UInt64(Int64.max) ? .min : -Int64(v) : v > UInt64(Int64.max) ? .max : Int64(v) } }
    open func scanInt(representation r: NumberRepresentation = .decimal) -> Int? { scanInt64(representation: r).map { Int($0) } }
    open func scanInt32(representation r: NumberRepresentation = .decimal) -> Int32? { scanInt64(representation: r).map { Int32(clamping: $0) } }
    open func scanUInt64(representation r: NumberRepresentation = .decimal) -> UInt64? { whole(r == .hexadecimal).map { m, v in m ? 0 &- v : v } }
    open func scanDecimal() -> Decimal? {
        let i = skipped(), b = Array(string[i...].utf8)
        guard let (d, n) = Decimal.read(b) else { return nil }
        currentIndex = string.utf8.index(i, offsetBy: n)
        return d
    }
    open func scanDouble(representation r: NumberRepresentation = .decimal) -> Double? {
        let start = skipped(), b = Array(string[start...].utf8)
        var i = 0, any = false
        let hex = r == .hexadecimal
        if i < b.count, b[i] == 45 || b[i] == 43 { i += 1 }
        if hex { guard i + 1 < b.count, b[i] == 48, b[i + 1] | 32 == 120 else { return nil }; i += 2 }
        func digits() { while i < b.count, let d = Scanner.digit(b[i]), hex || d < 10 { i += 1; any = true } }
        digits()
        if i < b.count, b[i] == 46 { let k = i; i += 1; let had = any; any = false; digits(); if !any, !had { i = k; return nil }; any = true }
        guard any else { return nil }
        if i < b.count, b[i] | 32 == (hex ? 112 : 101) { let k = i; i += 1; if i < b.count, b[i] == 45 || b[i] == 43 { i += 1 }; let n = i; while i < b.count, b[i] >= 48, b[i] <= 57 { i += 1 }; if i == n { i = k } }
        var s = String(decoding: b[..<i], as: UTF8.self)
        if s.hasSuffix(".") { s += "0" }
        if s.hasPrefix("+") { s.removeFirst() }
        guard let v = Double(s.hasPrefix(".") ? "0" + s : s.replacingOccurrences(of: "-.", with: "-0.")) else { return nil }
        currentIndex = string.utf8.index(start, offsetBy: i)
        return v
    }
    open func scanFloat(representation r: NumberRepresentation = .decimal) -> Float? { scanDouble(representation: r).map { Float($0) } }
}
