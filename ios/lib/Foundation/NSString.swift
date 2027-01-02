/// From the places of UTF-16, by which Apple's text counts, to those of UTF-8, which is what there is, and back.
/// One crumb every 64 units; none when all is ASCII, where both are the same.
struct Places {
    let count: Int
    /// Twice the byte of the character that has the unit, and one more when the unit is the second of its two.
    private let crumbs: [Int32], bytes: Int

    init(_ text: String) {
        bytes = text.utf8.count
        (count, crumbs) = withBytes(text) { b in
            guard !isASCII(b) else { return (b.count, []) }
            var at: [Int32] = [], units = 0, i = 0
            at.reserveCapacity(b.count / 64 + 1)
            while i < b.count {
                let wide = b[i] >= 0xF0
                if units & 63 == 0 { at.append(Int32(2 * i)) } else if wide, units & 63 == 63 { at.append(Int32(2 * i + 1)) }
                units += wide ? 2 : 1
                i += Places.size(b[i])
            }
            return (units, at)
        }
    }
    var isPlain: Bool { crumbs.isEmpty }
    private static func size(_ c: UInt8) -> Int { c < 0x80 ? 1 : c < 0xE0 ? 2 : c < 0xF0 ? 3 : 4 }

    /// Where a unit is. `half` when it is the second of a pair, whose byte is then that of the first.
    func byte(_ unit: Int, _ text: String) -> (at: Int, half: Bool) {
        if crumbs.isEmpty { return (unit, false) }
        if unit >= count { return (bytes, false) }
        return withBytes(text) { b in
            let crumb = Int(crumbs[unit >> 6])
            var i = crumb >> 1, u = (unit & ~63) - (crumb & 1)
            while true {
                let n = b[i] >= 0xF0 ? 2 : 1
                if u + n > unit { return (i, unit > u) }
                u += n
                i += Places.size(b[i])
            }
        }
    }
    func unit(_ byte: Int, _ text: String) -> Int {
        if crumbs.isEmpty { return byte }
        if byte >= bytes { return count }
        return withBytes(text) { b in
            var low = 0, high = crumbs.count
            while low + 1 < high { let m = (low + high) / 2; if Int(crumbs[m]) >> 1 <= byte { low = m } else { high = m } }
            var i = Int(crumbs[low]) >> 1, u = (low << 6) - (Int(crumbs[low]) & 1)
            while i < byte { u += b[i] >= 0xF0 ? 2 : 1; i += Places.size(b[i]) }
            return u
        }
    }
    func index(_ unit: Int, _ text: String) -> String.Index {
        let (at, half) = byte(unit, text), i = text.utf8.index(text.startIndex, offsetBy: at)
        return half ? text.utf16.index(after: i) : i
    }
    func unit(_ i: String.Index, _ text: String) -> Int {
        if crumbs.isEmpty { return text.utf8.distance(from: text.startIndex, to: i) }
        let n = unit(text.utf8.distance(from: text.startIndex, to: i), text)
        // Only an index of UTF-16 can be inside of a pair, and then its byte is that of the first.
        return i.samePosition(in: text.unicodeScalars) == nil ? n + 1 : n
    }
    func range(_ r: NSRange, _ text: String) -> Range<String.Index> { let from = index(r.location, text); return from..<(r.length == 0 ? from : index(r.upperBound, text)) }
    /// Half of a pair is a letter that nothing can write, as it is for who reads an `NSString` with one.
    func cut(_ r: NSRange, _ text: String) -> String {
        if crumbs.isEmpty || r.length == 0 { return String(text[range(r, text)]) }
        let a = byte(r.location, text), b = byte(r.upperBound, text), u = text.utf8, from = u.index(u.startIndex, offsetBy: a.half ? a.at + 4 : a.at)
        guard a.half || b.half else { return String(text[from..<u.index(from, offsetBy: b.at - a.at)]) }
        let inside = b.at - (a.half ? a.at + 4 : a.at)
        return (a.half ? "\u{FFFD}" : "") + (inside > 0 ? String(text[from..<u.index(from, offsetBy: inside)]) : "") + (b.half ? "\u{FFFD}" : "")
    }
    func range(_ r: Range<String.Index>, _ text: String) -> NSRange { let from = unit(r.lowerBound, text); return NSRange(location: from, length: unit(r.upperBound, text) - from) }
}

open class NSString: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, ExpressibleByStringLiteral, Comparable, @unchecked Sendable {
    public typealias CompareOptions = String.CompareOptions
    public struct EnumerationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let byLines: Self = [], byParagraphs = Self(rawValue: 1), byComposedCharacterSequences = Self(rawValue: 2), byWords = Self(rawValue: 3), bySentences = Self(rawValue: 4), byCaretPositions = Self(rawValue: 5), byDeletionClusters = Self(rawValue: 6)
        public static let reverse = Self(rawValue: 256), substringNotRequired = Self(rawValue: 512), localized = Self(rawValue: 1024)
    }
    @_foreign("NSStringEncodingConversionOptions") public struct EncodingConversionOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let allowLossy = Self(rawValue: 1), externalRepresentation = Self(rawValue: 2)
    }

    private var own: String { didSet { counted = nil; isWritten = false } }
    private var counted: Places?
    private var ownPlaces: Places { if let counted { return counted }; let p = Places(own); counted = p; return p }
    fileprivate final var isOurs: Bool { let t = type(of: self); return t == NSString.self || t == NSMutableString.self || t == WordsOfText.self }
    /// What a class of somebody else's has is behind its `length` and its `character(at:)`, and changes by `replaceCharacters`.
    fileprivate(set) var held: String {
        get { isOurs ? own : String(decoding: (0..<length).map { character(at: $0) }, as: UTF16.self) }
        _modify { yield &own }
    }
    var places: Places { isOurs ? ownPlaces : Places(held) }

    public override init() { own = "" }
    convenience init(holding s: String) { self.init(); own = s }
    public convenience init(string: String) { self.init(); own = string }
    @nonobjc public convenience init(string: NSString) { self.init(); own = string as String }
    public required convenience init(stringLiteral value: StaticString) { self.init(string: value.description) }
    public convenience init(characters: UnsafePointer<unichar>, length: Int) { self.init(string: String(utf16CodeUnits: characters, count: length)) }
    public convenience init(format: String, _ args: any CVarArg...) { self.init(string: String(format: format, arguments: args)) }
    public convenience init(format: String, arguments: CVaListPointer) { self.init(string: Formatted.text(format, [], nil, arguments)) }
    public convenience init(format: String, locale: Any?, arguments: CVaListPointer) { self.init(string: Formatted.text(format, [], locale as? Locale, arguments)) }
    public convenience init(format: String, arguments: [any CVarArg]) { self.init(string: String(format: format, arguments: arguments)) }
    public convenience init(format: String, locale: Locale?, arguments: [any CVarArg]) { self.init(string: String(format: format, locale: locale, arguments: arguments)) }
    public convenience init?(data: Data, encoding: UInt) { guard let s = String(data: data, encoding: .init(rawValue: encoding)) else { return nil }; self.init(string: s) }
    public convenience init?(bytes: UnsafeRawPointer, length: Int, encoding: UInt) { guard let s = String(bytes: UnsafeRawBufferPointer(start: bytes, count: length), encoding: .init(rawValue: encoding)) else { return nil }; self.init(string: s) }
    public convenience init?(cString: UnsafePointer<Int8>, encoding: UInt) { guard let s = String(cString: cString, encoding: .init(rawValue: encoding)) else { return nil }; self.init(string: s) }
    public convenience init?(utf8String: UnsafePointer<Int8>) { self.init(cString: utf8String, encoding: 4) }
    public convenience init(contentsOf url: URL, encoding: UInt) throws { self.init(string: try String(contentsOf: url, encoding: .init(rawValue: encoding))) }
    public convenience init(contentsOf url: URL, usedEncoding e: UnsafeMutablePointer<UInt>?) throws { var used = String.Encoding.utf8; self.init(string: url.isFileURL ? try String(contentsOf: url, usedEncoding: &used) : try String.guessed(try Data(contentsOf: url), &used, [NSURLErrorKey: url])); e?.pointee = used.rawValue }
    public convenience init(contentsOfFile path: String, usedEncoding e: UnsafeMutablePointer<UInt>?) throws { try self.init(contentsOf: URL(fileURLWithPath: path), usedEncoding: e) }
    public convenience init(contentsOfFile path: String, encoding: UInt) throws { self.init(string: try String(contentsOfFile: path, encoding: .init(rawValue: encoding))) }
    public required init?(coder: NSCoder) { guard let s = coder.decodeText("NS.string") else { return nil }; own = s }
    public func encode(with coder: NSCoder) { coder.encode(held, forKey: "NS.string") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { type(of: self) == NSString.self ? self : NSString(holding: held) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableString(string: held) }

    open override func isEqual(_ o: Any?) -> Bool { o as AnyObject? === self || ((o as? NSString)?.held ?? o as? String).map { isEqual(to: $0) } ?? false }
    open override var hash: Int { held.hashValue }
    open override var description: String { held }
    public static func < (a: NSString, b: NSString) -> Bool { a.held < b.held }

    private func range(_ r: NSRange) -> Range<String.Index> { places.range(r, held) }
    private func said(_ r: Range<String.Index>?) -> NSRange { r.map { places.range($0, held) } ?? NSRange(location: NSNotFound, length: 0) }

    open var length: Int { ownPlaces.count }
    open func character(at i: Int) -> unichar {
        let p = ownPlaces
        if p.isPlain { return unichar(own.utf8[own.utf8.index(own.startIndex, offsetBy: i)]) }
        precondition(i >= 0 && i < p.count, "Range or index out of bounds")
        return own.utf16[p.index(i, own)]
    }
    open func getCharacters(_ to: UnsafeMutablePointer<unichar>, range r: NSRange) { var k = 0; for u in held.utf16[range(r)] { to[k] = u; k += 1 } }
    open func substring(from i: Int) -> String { places.cut(NSRange(location: i, length: length - i), held) }
    open func substring(to i: Int) -> String { places.cut(NSRange(location: 0, length: i), held) }
    open func substring(with r: NSRange) -> String { places.cut(r, held) }

    open func hasPrefix(_ s: String) -> Bool { held.hasPrefix(s) || mayBegin(held.unicodeScalars.first, s.unicodeScalars.first) && held.find(s, .anchored, from: held.startIndex, to: held.endIndex, loose: true) != nil }
    open func hasSuffix(_ s: String) -> Bool { held.hasSuffix(s) || mayBegin(held.unicodeScalars.last, s.unicodeScalars.last) && held.find(s, [.anchored, .backwards], from: held.startIndex, to: held.endIndex, loose: true) != nil }
    /// A digit is the same in every writing, and a letter with its marks may begin in the middle; but of two in ASCII that differ nothing is left to be found.
    private func mayBegin(_ a: Unicode.Scalar?, _ b: Unicode.Scalar?) -> Bool { if let a, let b { return a == b || a.value >= 0x80 || b.value >= 0x80 }; return false }
    open func contains(_ s: String) -> Bool { range(of: s).location != NSNotFound }
    open func range(of s: String, options: CompareOptions = []) -> NSRange { range(of: s, options: options, range: NSRange(location: 0, length: length)) }
    open func range(of s: String, options: CompareOptions = [], range r: NSRange, locale: Locale? = nil) -> NSRange {
        if options.contains(.regularExpression) { return said(held.range(of: s, options: options, range: range(r))) }
        let text = held, part = range(r)
        return said(text.find(s, options, from: part.lowerBound, to: part.upperBound, loose: true, locale: locale))
    }
    open func rangeOfCharacter(from set: CharacterSet, options: CompareOptions = []) -> NSRange { said(held.rangeOfCharacter(from: set, options: options)) }
    open func rangeOfCharacter(from set: CharacterSet, options: CompareOptions = [], range r: NSRange) -> NSRange { said(held.rangeOfCharacter(from: set, options: options, range: range(r))) }
    open func rangeOfComposedCharacterSequence(at i: Int) -> NSRange { said(held.rangeOfComposedCharacterSequence(at: places.index(i, held))) }
    open func rangeOfComposedCharacterSequences(for r: NSRange) -> NSRange {
        // Its ends may be inside of a character.
        let a = rangeOfComposedCharacterSequence(at: r.location)
        return r.length < 2 ? a : NSUnionRange(a, rangeOfComposedCharacterSequence(at: r.upperBound - 1))
    }
    /// As far as a caret goes at once, and what a stroke of the delete key takes of what is there
    @_spi(Modules) public final func letter(at i: Int) -> NSRange { said(held.letter(places.index(i, held))) }
    @_spi(Modules) public final func deleted(at i: Int) -> NSRange { said(held.deleted(places.index(i, held))) }
    open func lineRange(for r: NSRange) -> NSRange { said(held.lineRange(for: range(r))) }
    open func paragraphRange(for r: NSRange) -> NSRange { said(held.paragraphRange(for: range(r))) }
    open func getLineStart(_ start: UnsafeMutablePointer<Int>?, end: UnsafeMutablePointer<Int>?, contentsEnd: UnsafeMutablePointer<Int>?, for r: NSRange) {
        var a = held.startIndex, b = a, c = a
        held.getLineStart(&a, end: &b, contentsEnd: &c, for: range(r))
        start?.pointee = places.unit(a, held); end?.pointee = places.unit(b, held); contentsEnd?.pointee = places.unit(c, held)
    }
    open func getParagraphStart(_ start: UnsafeMutablePointer<Int>?, end: UnsafeMutablePointer<Int>?, contentsEnd: UnsafeMutablePointer<Int>?, for r: NSRange) {
        var a = held.startIndex, b = a, c = a
        held.getParagraphStart(&a, end: &b, contentsEnd: &c, for: range(r))
        start?.pointee = places.unit(a, held); end?.pointee = places.unit(b, held); contentsEnd?.pointee = places.unit(c, held)
    }
    open func enumerateLines(_ f: @escaping (String, UnsafeMutablePointer<ObjCBool>) -> Void) {
        withoutActuallyEscaping(f) { f in held.enumerateLines { line, stop in var s = ObjCBool(stop); f(line, &s); stop = s.boolValue } }
    }
    open func enumerateSubstrings(in r: NSRange, options: EnumerationOptions = [], using f: @escaping (String?, NSRange, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        withoutActuallyEscaping(f) { f in held.enumerateSubstrings(in: range(r), options: options) { s, a, b, stop in var stopped = ObjCBool(stop); f(s, self.said(a), self.said(b), &stopped); stop = stopped.boolValue } }
    }

    /// Letter by letter: an é in two parts isn't the one in one, as it is for Swift.
    open func isEqual(to s: String) -> Bool { held == s && held.utf8.elementsEqual(s.utf8) }
    open func compare(_ s: String, options: CompareOptions = []) -> ComparisonResult { held.compare(s, options: options) }
    open func compare(_ s: String, options: CompareOptions, range r: NSRange, locale: Any? = nil) -> ComparisonResult { held.compare(s, options: options, range: range(r), locale: locale as? Locale) }
    open func caseInsensitiveCompare(_ s: String) -> ComparisonResult { held.caseInsensitiveCompare(s) }
    open func localizedCompare(_ s: String) -> ComparisonResult { held.localizedCompare(s) }
    open func localizedCaseInsensitiveCompare(_ s: String) -> ComparisonResult { held.localizedCaseInsensitiveCompare(s) }
    open func localizedStandardCompare(_ s: String) -> ComparisonResult { held.localizedStandardCompare(s) }
    open func localizedCaseInsensitiveContains(_ s: String) -> Bool { held.localizedCaseInsensitiveContains(s) }
    open func localizedStandardContains(_ s: String) -> Bool { held.localizedStandardContains(s) }
    open func localizedStandardRange(of s: String) -> NSRange { said(held.localizedStandardRange(of: s)) }
    open func commonPrefix(with s: String, options: CompareOptions = []) -> String { held.commonPrefix(with: s, options: options) }

    @objc(uppercaseString) open var uppercased: String { held.uppercased() }
    @objc(lowercaseString) open var lowercased: String { held.lowercased(with: nil) }
    @objc(capitalizedString) open var capitalized: String { held.finalSigmas(held.titled(.core)) }
    open var localizedUppercase: String { held.localizedUppercase }
    open var localizedLowercase: String { held.localizedLowercase }
    open var localizedCapitalized: String { held.localizedCapitalized }
    open func uppercased(with l: Locale?) -> String { held.uppercased(with: l) }
    open func lowercased(with l: Locale?) -> String { held.lowercased(with: l) }
    open func capitalized(with l: Locale?) -> String { held.capitalized(with: l) }
    open func folding(options: CompareOptions = [], locale: Locale?) -> String { held.folding(options: options, locale: locale) }
    open var decomposedStringWithCanonicalMapping: String { held.decomposedStringWithCanonicalMapping }
    open var precomposedStringWithCanonicalMapping: String { held.precomposedStringWithCanonicalMapping }
    open var decomposedStringWithCompatibilityMapping: String { held.decomposedStringWithCompatibilityMapping }
    open var precomposedStringWithCompatibilityMapping: String { held.precomposedStringWithCompatibilityMapping }
    open func applyingTransform(_ t: StringTransform, reverse: Bool) -> String? { held.applyingTransform(t, reverse: reverse) }

    open func appending(_ s: String) -> String { held + s }
    open func components(separatedBy s: String) -> [String] { held.pieces(s, [], loose: true) }
    open func components(separatedBy s: CharacterSet) -> [String] { held.components(separatedBy: s) }
    open func trimmingCharacters(in s: CharacterSet) -> String { held.trimmingCharacters(in: s) }
    open func padding(toLength n: Int, withPad p: String, startingAt i: Int) -> String { held.padding(toLength: n, withPad: p, startingAt: i) }
    open func replacingOccurrences(of a: String, with b: String) -> String { held.replacingOccurrences(of: a, with: b) }
    open func replacingOccurrences(of a: String, with b: String, options: CompareOptions = [], range r: NSRange) -> String { held.replacingOccurrences(of: a, with: b, options: options, range: range(r)) }
    open func replacingCharacters(in r: NSRange, with s: String) -> String { held.replacingCharacters(in: range(r), with: s) }
    open func addingPercentEncoding(withAllowedCharacters set: CharacterSet) -> String? { held.addingPercentEncoding(withAllowedCharacters: set) }
    open var removingPercentEncoding: String? { held.removingPercentEncoding }

    // MARK: Numbers at the start of it

    /// What is before a number, a sign and digits: C's strtol, that stops where it stops.
    private var whole: Int64 {
        var b = plainDigits(held).utf8.drop { $0 == 32 || $0 == 9 }, minus = false, v: Int64 = 0
        if b.first == 45 || b.first == 43 { minus = b.first == 45; b = b.dropFirst() }
        for c in b {
            guard c >= 48, c <= 57 else { break }
            let (a, o) = v.multipliedReportingOverflow(by: 10), (s, p) = a.subtractingReportingOverflow(Int64(c - 48))
            if o || p { return minus ? .min : .max }
            v = s
        }
        return minus ? v : v == .min ? .max : -v
    }
    open var integerValue: Int { Int(whole) }
    open var longLongValue: Int64 { whole }
    open var intValue: Int32 { Int32(clamping: whole) }
    open var doubleValue: Double { Double(numberAtStart(held)) ?? 0 }
    open var floatValue: Float { Float(doubleValue) }
    open var boolValue: Bool {
        var b = held.utf8.drop { $0 == 32 || $0 == 9 }
        if b.first == 45 || b.first == 43 { b = b.dropFirst() }
        return b.first { $0 != 48 }.map { "123456789YyTt".utf8.contains($0) } ?? false
    }

    // MARK: Bytes

    open func data(using e: UInt, allowLossyConversion l: Bool = false) -> Data? { held.data(using: .init(rawValue: e), allowLossyConversion: l) }
    /// As many whole letters as there is room for.
    open func getBytes(_ to: UnsafeMutableRawPointer?, maxLength most: Int, usedLength used: UnsafeMutablePointer<Int>?, encoding e: UInt, options o: EncodingConversionOptions = [], range r: NSRange, remaining left: UnsafeMutablePointer<NSRange>?) -> Bool {
        // Without a mark of which byte comes first
        let way = String.Encoding(rawValue: e), code: String.Encoding = way == .utf16 || way == .unicode ? .utf16LittleEndian : way == .utf32 ? .utf32LittleEndian : way, lossy = o.contains(.allowLossy), words = substring(with: r)
        var all = words.data(using: code, allowLossyConversion: lossy), units = r.length
        if (all?.count ?? .max) > most {
            (all, units) = (Data(), 0)
            for c in words.unicodeScalars {
                guard let one = String(c).data(using: code, allowLossyConversion: lossy), all!.count + one.count <= most else { break }
                all!.append(one)
                units += c.utf16.count
            }
        }
        if let to { all!.copyBytes(to: to.assumingMemoryBound(to: UInt8.self), count: all!.count) }
        used?.pointee = all!.count
        left?.pointee = NSRange(location: r.location + units, length: r.length - units)
        return units > 0
    }
    open func canBeConverted(to e: UInt) -> Bool { held.canBeConverted(to: .init(rawValue: e)) }
    open func lengthOfBytes(using e: UInt) -> Int { held.lengthOfBytes(using: .init(rawValue: e)) }
    open func maximumLengthOfBytes(using e: UInt) -> Int { held.maximumLengthOfBytes(using: .init(rawValue: e)) }
    open var fastestEncoding: UInt { held.fastestEncoding.rawValue }
    open var smallestEncoding: UInt { held.smallestEncoding.rawValue }
    /// What `utf8String` gave, and whether it is still what is in it.
    private var bytes: UnsafeMutablePointer<Int8>?, isWritten = false
    /// Good for as long as the object is, and a while longer: `("a" as NSString).utf8String` is often the last that is seen of one.
    open var utf8String: UnsafePointer<Int8>? {
        if isWritten, isOurs, let bytes { return UnsafePointer(bytes) }
        let all = Array(held.utf8)
        bytes?.deallocate()
        let p = UnsafeMutablePointer<Int8>.allocate(capacity: all.count + 1)
        for (i, b) in all.enumerated() { p[i] = Int8(bitPattern: b) }
        p[all.count] = 0
        (bytes, isWritten) = (p, true)
        return UnsafePointer(p)
    }
    open var fileSystemRepresentation: UnsafePointer<Int8> { utf8String! }
    private static var gone: [UnsafeMutablePointer<Int8>] = []
    deinit {
        guard let bytes else { return }
        NSString.gone.append(bytes)
        if NSString.gone.count > 16 { NSString.gone.removeFirst().deallocate() }
    }
    open func write(to url: URL, atomically: Bool, encoding e: UInt) throws { try held.write(to: url, atomically: atomically, encoding: .init(rawValue: e)) }
    open func write(toFile path: String, atomically: Bool, encoding e: UInt) throws { try held.write(toFile: path, atomically: atomically, encoding: .init(rawValue: e)) }

    // MARK: Paths

    open var lastPathComponent: String { Paths.last(held) }
    open var pathExtension: String { Paths.ext(held) }
    @objc(stringByDeletingLastPathComponent) open var deletingLastPathComponent: String { Paths.parent(Paths.squeezed(held)) }
    @objc(stringByDeletingPathExtension) open var deletingPathExtension: String { Paths.withoutExt(held) }
    open func appendingPathComponent(_ s: String) -> String { Paths.join(held, s) }
    open func appendingPathExtension(_ s: String) -> String? { Paths.last(held).isEmpty || held == "/" ? nil : Paths.trimmed(Paths.squeezed(held)) + "." + s }
    open func strings(byAppendingPaths all: [String]) -> [String] { all.map(appendingPathComponent) }
    open func stringsByAppendingPaths(_ all: [String]) -> [String] { all.map(appendingPathComponent) }
    open var pathComponents: [String] { Paths.parts(held) }
    open var isAbsolutePath: Bool { held.utf8.first == 47 || held.utf8.first == 126 }
    @objc(stringByExpandingTildeInPath) open var expandingTildeInPath: String { Paths.expanded(held) }
    public func appendingFormat(_ f: NSString, _ args: any CVarArg...) -> NSString { NSString(holding: held + String(format: f.held, arguments: args)) }
    @objc(stringByAbbreviatingWithTildeInPath) open var abbreviatingWithTildeInPath: String { let home = NSHomeDirectory(); return held == home ? "~" : held.hasPrefix(home + "/") ? "~" + held.dropFirst(home.count) : held }
    open var standardizingPath: String { Paths.standard(held) }
    open var resolvingSymlinksInPath: String { Paths.followed(held) }
    open class func path(withComponents all: [String]) -> String { all.reduce("") { $1 == "/" && $0.isEmpty ? "/" : Paths.join($0, $1) } }
}

open class NSMutableString: NSString, @unchecked Sendable {
    public override init() { super.init() }
    public convenience init(capacity: Int) { self.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open override func copy(with zone: NSZone? = nil) -> Any { NSString(holding: held) }
    private var writesOwn: Bool { type(of: self) == NSMutableString.self }
    open func append(_ s: String) { if writesOwn { held += s } else { replaceCharacters(in: NSRange(location: length, length: 0), with: s) } }
    open func appendFormat(_ f: String, _ args: any CVarArg...) { append(String(format: f, arguments: args)) }
    open func insert(_ s: String, at i: Int) { replaceCharacters(in: NSRange(location: i, length: 0), with: s) }
    open func deleteCharacters(in r: NSRange) { replaceCharacters(in: r, with: "") }
    open func replaceCharacters(in r: NSRange, with s: String) {
        let p = places
        guard !p.isPlain, p.byte(r.location, held).half || p.byte(r.upperBound, held).half else { return held.replaceSubrange(p.range(r, held), with: s) }
        held = p.cut(NSRange(location: 0, length: r.location), held) + s + p.cut(NSRange(location: r.upperBound, length: length - r.upperBound), held)
    }
    open func setString(_ s: String) { if writesOwn { held = s } else { replaceCharacters(in: NSRange(location: 0, length: length), with: s) } }
    /// False for a transform that isn't there, and nothing is changed then.
    @discardableResult open func applyTransform(_ t: StringTransform, reverse: Bool, range r: NSRange, updatedRange to: NSRangePointer?) -> Bool {
        guard let new = substring(with: r).applyingTransform(t, reverse: reverse) else { return false }
        replaceCharacters(in: r, with: new)
        to?.pointee = NSRange(location: r.location, length: new.utf16.count)
        return true
    }
    @discardableResult open func replaceOccurrences(of a: String, with b: String, options o: CompareOptions = [], range r: NSRange) -> Int {
        let text = held, within = places.range(r, text)
        if o.contains(.regularExpression) {
            guard let e = try? NSRegularExpression(pattern: a, options: o.contains(.caseInsensitive) ? .caseInsensitive : []) else { return 0 }
            if writesOwn { return e.replaceMatches(in: self, range: r, withTemplate: b) }
            let all = e.matches(in: text, range: r).map { ($0.range, e.replacementString(for: $0, in: text, offset: 0, template: b)) }
            for (one, s) in all.reversed() { replaceCharacters(in: one, with: s) }
            return all.count
        }
        var all: [Range<String.Index>] = [], from = within.lowerBound
        while let one = text.find(a, o.subtracting(.backwards), from: from, to: within.upperBound, loose: true), !one.isEmpty { all.append(one); from = one.upperBound }
        if writesOwn {
            if !all.isEmpty { held = text.replacingOccurrences(of: a, with: b, options: o, range: within) }
        } else {
            let p = places
            for one in all.reversed() { replaceCharacters(in: p.range(one, text), with: b) }
        }
        return all.count
    }
}

/// With the digits of every script as ours
func plainDigits(_ s: String) -> String {
    guard s.utf8.contains(where: { $0 > 127 }) else { return s }
    var out = String.UnicodeScalarView()
    for c in s.unicodeScalars { if c.value > 127, c.properties.numericType == .decimal { out.append(Unicode.Scalar(48 + UInt8(c.properties.numericValue!))) } else { out.append(c) } }
    return String(out)
}
/// The part of a text that reads as a number, from its start.
func numberAtStart(_ s: String) -> String {
    let all = Array(plainDigits(s).utf8)
    var i = 0
    while i < all.count, all[i] == 32 || all[i] == 9 { i += 1 }
    let from = i
    func digits() -> Int { let at = i; while i < all.count, all[i] >= 48, all[i] <= 57 { i += 1 }; return i - at }
    if i < all.count, all[i] == 45 || all[i] == 43 { i += 1 }
    var n = digits()
    if i < all.count, all[i] == 46 { let dot = i; i += 1; let m = digits(); n += m; if m == 0 { i = dot } }
    guard n > 0 else { return "" }
    if i < all.count, all[i] | 32 == 101 { let e = i; i += 1; if i < all.count, all[i] == 45 || all[i] == 43 { i += 1 }; if digits() == 0 { i = e } }
    let said = String(decoding: all[from..<i], as: UTF8.self)
    return said.hasPrefix(".") ? "0" + said : said.hasPrefix("-.") ? "-0" + said.dropFirst() : said
}

extension String {
    public init(_ s: NSString) { self = s.held }
}
