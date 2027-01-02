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

    /// The digits of any script are digits, as the ones of the keyboard are.
    private static func plain(_ c: Unicode.Scalar) -> UInt8 {
        if c.value < 128 { return UInt8(c.value) }
        guard c.properties.generalCategory == .decimalNumber, let v = c.properties.numericValue else { return 0 }
        return 48 + UInt8(v)
    }
    private func whole(_ hex: Bool) -> (Bool, UInt64)? {
        let u = string.unicodeScalars
        var i = skipped(), minus = false, v: UInt64 = 0, any = false, over = false
        if !hex, i < u.endIndex, u[i] == "-" || u[i] == "+" {
            minus = u[i] == "-"; i = u.index(after: i)
            // There may be spaces after the sign.
            if let s = charactersToBeSkipped { while i < u.endIndex, s.contains(u[i]) { i = u.index(after: i) } }
        }
        if hex, i < u.endIndex, u[i] == "0", case let k = u.index(after: i), k < u.endIndex, u[k] == "x" || u[k] == "X", case let n = u.index(after: k), n < u.endIndex, u[n].value < 128, Scanner.digit(UInt8(u[n].value)) != nil { i = n }
        while i < u.endIndex, let d = Scanner.digit(hex && u[i].value > 127 ? 0 : Scanner.plain(u[i])), hex || d < 10 {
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
    open func scanUInt64(representation r: NumberRepresentation = .decimal) -> UInt64? { { let was = currentIndex; guard let (m, v) = whole(r == .hexadecimal) else { return nil }; if m { currentIndex = was; return nil }; return v }() }
    open func scanDecimal() -> Decimal? {
        let from = skipped(), b = Array(string[from...].utf8)
        var i = 0
        func digits() { while i < b.count, b[i] >= 48, b[i] <= 57 { i += 1 } }
        if i < b.count, b[i] == 45 || b[i] == 43 { i += 1 }
        digits()
        if i < b.count, b[i] == 46 { i += 1; digits() }
        guard i > 0 else { return nil }
        let end = i
        // A sign or a point alone is a zero, and so is an exponent with nothing after it.
        if i < b.count, b[i] | 32 == 101 { i += 1; if i < b.count, b[i] == 45 || b[i] == 43 { i += 1 }; let n = i; digits(); if i > n { guard let (d, _) = Decimal.read(Array(b[..<i])), !d.isNaN else { return nil }; currentIndex = string.utf8.index(from, offsetBy: i); return d } }
        currentIndex = string.utf8.index(from, offsetBy: i)
        return Decimal.read(Array(b[..<end]))?.0 ?? 0
    }
    open func scanDouble(representation r: NumberRepresentation = .decimal) -> Double? {
        let start = skipped(), b = string.unicodeScalars[start...].prefix { !$0.properties.isWhitespace }.map(Scanner.plain)
        var i = 0, any = false
        let hex = r == .hexadecimal
        if i < b.count, b[i] == 45 || b[i] == 43 { i += 1 }
        if hex { guard i + 1 < b.count, b[i] == 48, b[i + 1] | 32 == 120 else { return nil }; i += 2 }
        func digits() { while i < b.count, let d = Scanner.digit(b[i]), hex || d < 10 { i += 1; any = true } }
        digits()
        if hex, !any { return nil }
        if i < b.count, b[i] == 46 { let k = i; i += 1; let had = any; any = false; digits(); if !any, !had { i = k; return nil }; any = true }
        guard any else { return nil }
        if i < b.count, b[i] | 32 == (hex ? 112 : 101) { let k = i; i += 1; if i < b.count, b[i] == 45 || b[i] == 43 { i += 1 }; let n = i; while i < b.count, b[i] >= 48, b[i] <= 57 { i += 1 }; if i == n { i = k } }
        var s = String(decoding: b[..<i], as: UTF8.self).lowercased()
        if s.hasSuffix(".") { s += "0" }
        if s.hasPrefix("+") { s.removeFirst() }
        guard let v = Double(s.hasPrefix(".") ? "0" + s : s.replacingOccurrences(of: "-.", with: "-0.")) else { return nil }
        currentIndex = string.unicodeScalars.index(start, offsetBy: i)
        return v
    }
    open func scanFloat(representation r: NumberRepresentation = .decimal) -> Float? { scanDouble(representation: r).map { Float($0) } }
}

// The older way: what was read goes where a pointer says, and the answer is whether there was something.
extension Scanner {
    public func scanString(_ s: String, into to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { give(scanString(s).map { $0 as NSString }, to) }
    public func scanCharacters(from s: CharacterSet, into to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { give(scanCharacters(from: s).map { $0 as NSString }, to) }
    public func scanUpTo(_ s: String, into to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { give(scanUpToString(s).map { $0 as NSString }, to) }
    public func scanUpToCharacters(from s: CharacterSet, into to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { give(scanUpToCharacters(from: s).map { $0 as NSString }, to) }
    private func give<T>(_ x: T?, _ to: UnsafeMutablePointer<T?>?) -> Bool { guard let x else { return false }; to?.pointee = x; return true }
    public func scanDecimal(_ to: UnsafeMutablePointer<Decimal>?) -> Bool { give(scanDecimal(), to) }
    private func give<T>(_ x: T?, _ to: UnsafeMutablePointer<T>?) -> Bool { guard let x else { return false }; to?.pointee = x; return true }
    @discardableResult public func scanInt(_ to: UnsafeMutablePointer<Int>?) -> Bool { give(scanInt(), to) }
    @discardableResult public func scanInt32(_ to: UnsafeMutablePointer<Int32>?) -> Bool { give(scanInt32(), to) }
    @discardableResult public func scanInt64(_ to: UnsafeMutablePointer<Int64>?) -> Bool { give(scanInt64(), to) }
    @discardableResult public func scanUnsignedLongLong(_ to: UnsafeMutablePointer<UInt64>?) -> Bool { give(scanUInt64(), to) }
    @discardableResult public func scanFloat(_ to: UnsafeMutablePointer<Float>?) -> Bool { give(scanFloat(), to) }
    @discardableResult public func scanDouble(_ to: UnsafeMutablePointer<Double>?) -> Bool { give(scanDouble(), to) }
    @discardableResult public func scanHexInt32(_ to: UnsafeMutablePointer<UInt32>?) -> Bool { give(scanUInt64(representation: .hexadecimal).map { UInt32(clamping: $0) }, to) }
    @discardableResult public func scanHexInt64(_ to: UnsafeMutablePointer<UInt64>?) -> Bool { give(scanUInt64(representation: .hexadecimal), to) }
    @discardableResult public func scanHexFloat(_ to: UnsafeMutablePointer<Float>?) -> Bool { give(scanFloat(representation: .hexadecimal), to) }
    @discardableResult public func scanHexDouble(_ to: UnsafeMutablePointer<Double>?) -> Bool { give(scanDouble(representation: .hexadecimal), to) }
    private func give(_ x: String?, _ to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { guard let x else { return false }; to?.pointee = x as NSString; return true }
    @discardableResult public func scanString(_ s: String, into to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { give(scanString(s), to) }
    @discardableResult public func scanUpTo(_ s: String, into to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { give(scanUpToString(s), to) }
    @discardableResult public func scanCharacters(from s: CharacterSet, into to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { give(scanCharacters(from: s), to) }
    @discardableResult public func scanUpToCharacters(from s: CharacterSet, into to: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { give(scanUpToCharacters(from: s), to) }
}
