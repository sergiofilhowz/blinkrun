import Regex

extension NSRegularExpression {
    @_foreign("NSRegularExpressionOptions") public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let caseInsensitive = Self(rawValue: 1), allowCommentsAndWhitespace = Self(rawValue: 2), ignoreMetacharacters = Self(rawValue: 4), dotMatchesLineSeparators = Self(rawValue: 8), anchorsMatchLines = Self(rawValue: 16), useUnixLineSeparators = Self(rawValue: 32), useUnicodeWordBoundaries = Self(rawValue: 64)
    }
    @_foreign("NSMatchingOptions") public struct MatchingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let reportProgress = Self(rawValue: 1), reportCompletion = Self(rawValue: 2), anchored = Self(rawValue: 4), withTransparentBounds = Self(rawValue: 8), withoutAnchoringBounds = Self(rawValue: 16)
    }
    @_foreign("NSMatchingFlags") public struct MatchingFlags: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let progress = Self(rawValue: 1), completed = Self(rawValue: 2), hitEnd = Self(rawValue: 4), requiredEnd = Self(rawValue: 8), internalError = Self(rawValue: 16)
    }
}

/// Counts a text's UTF-16 from its UTF-8, from the last place that was asked for.
struct UnitCounter {
    let b: UnsafeBufferPointer<UInt8>, plain: Bool
    private var byte = 0, unit = 0
    init(_ b: UnsafeBufferPointer<UInt8>) {
        self.b = b
        var i = 0
        while i < b.count, b[i] < 0x80 { i += 1 }
        plain = i == b.count
        if !plain { (byte, unit) = (i, i) }
    }
    mutating func unit(_ at: Int) -> Int {
        if plain { return at }
        while byte < at { let c = b[byte]; byte += c < 0x80 ? 1 : c < 0xe0 ? 2 : c < 0xf0 ? 3 : 4; unit += c < 0xf0 ? 1 : 2 }
        while byte > at { byte -= 1; while b[byte] & 0xc0 == 0x80 { byte -= 1 }; unit -= b[byte] < 0xf0 ? 1 : 2 }
        return unit
    }
    /// The byte of a unit; in the middle of a character of two, its start or its end.
    mutating func byte(_ at: Int, up: Bool = false) -> Int {
        if plain { return min(at, b.count) }
        while unit < at, byte < b.count { let c = b[byte]; let n = c < 0xf0 ? 1 : 2; if unit + n > at, !up { return byte }; byte += c < 0x80 ? 1 : c < 0xe0 ? 2 : c < 0xf0 ? 3 : 4; unit += n }
        while unit > at, byte > 0 { byte -= 1; while b[byte] & 0xc0 == 0x80 { byte -= 1 }; unit -= b[byte] < 0xf0 ? 1 : 2 }
        return byte
    }
}

open class NSRegularExpression: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// The programs that were made last: many apps make an expression anew for each text that it goes through, and a program never changes.
    private enum Kept {
        /// By its bytes: two strings are the same to Swift if they only look so, and a pattern means its letters as they are written.
        private struct Key: Hashable { var pattern: [UInt8], options: RegexOptions }
        private static let lock = NSLock()
        nonisolated(unsafe) private static var all: [Key: RegexProgram] = [:]
        static func program(_ p: String, _ o: RegexOptions) throws -> RegexProgram {
            let key = Key(pattern: Array(p.utf8), options: o)
            if let was = lock.withLock({ all[key] }) { return was }
            let new = try RegexProgram(p, o)
            lock.withLock { if all.count >= 256 { all = [:] }; all[key] = new }
            return new
        }
    }
    public let pattern: String, options: Options
    let program: RegexProgram
    public init(pattern: String, options: Options = []) throws {
        (self.pattern, self.options) = (pattern, options)
        do { if pattern.isEmpty { throw RegexFault(text: "nothing", at: 0) }; program = try Kept.program(pattern, RegexOptions(rawValue: Int(options.rawValue & 127))) } catch { throw CocoaError(CocoaError.Code(rawValue: 2048), userInfo: ["NSInvalidValue": pattern]) }
    }
    /// For one that finds by other means than an expression
    init(finds: ()) { (pattern, options) = ("", []); program = NSRegularExpression.nothing }
    private static let nothing = try! RegexProgram("(?!)", [])
    public required convenience init?(coder: NSCoder) {
        guard let p = coder.decodeObject(forKey: "NSPattern") as? String else { return nil }
        try? self.init(pattern: p, options: Options(rawValue: UInt(coder.decodeInteger(forKey: "NSOptions"))))
    }
    open func encode(with c: NSCoder) { c.encode(pattern, forKey: "NSPattern"); c.encode(Int(options.rawValue), forKey: "NSOptions") }
    open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSRegularExpression).map { $0.pattern == pattern && $0.options == options } ?? false }
    open override var hash: Int { pattern.hashValue }
    open override var description: String { "<NSRegularExpression: \(ObjectBox.at(self))> \(pattern) 0x\(String(options.rawValue, radix: 16))" }
    open var numberOfCaptureGroups: Int { program.groups }

    open class func escapedPattern(for s: String) -> String {
        var out = ""
        for c in s.unicodeScalars { if "*?+[(){}^$|\\./".unicodeScalars.contains(c) { out += "\\" }; out.unicodeScalars.append(c) }
        return out
    }
    open class func escapedTemplate(for s: String) -> String { s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "$", with: "\\$") }

    /// Calls `f` with the places of each match, in units of UTF-16, until it says to stop.
    private func each(_ s: String, _ o: MatchingOptions, _ range: NSRange, _ f: ([NSRange]) -> Bool) {
        withBytes(s) { b in
            var units = UnitCounter(b)
            let from = units.byte(range.location), to = units.byte(NSMaxRange(range), up: true)
            precondition(range.location >= 0 && range.length >= 0 && units.unit(to) >= NSMaxRange(range), "NSRangeException: no range \(range) in the text")
            var m = RegexMatcher(program, b, from, to, edges: !o.contains(.withoutAnchoringBounds), seen: o.contains(.withTransparentBounds)), at = from
            while at <= to, m.find(at, anchored: o.contains(.anchored)) {
                var all: [NSRange] = []
                all.reserveCapacity(program.groups + 1)
                for i in 0...program.groups {
                    guard let g = m.group(i) else { all.append(NSRange(location: NSNotFound, length: 0)); continue }
                    let a = units.unit(g.lowerBound)
                    all.append(NSRange(location: a, length: units.unit(g.upperBound) - a))
                }
                let g = m.group(0)!
                if !f(all) { return }
                // After nothing, it goes on from the next character.
                at = g.upperBound
                if g.isEmpty { if at >= to { return }; at += 1; while at < to, b[at] & 0xc0 == 0x80 { at += 1 } }
            }
        }
    }
    private func result(_ all: [NSRange]) -> NSTextCheckingResult { NSTextCheckingResult(all, self) }
    open func enumerateMatches(in s: String, options o: MatchingOptions = [], range: NSRange, using f: (NSTextCheckingResult?, MatchingFlags, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false)
        each(s, o, range) { f(result($0), [], &stop); return !stop.boolValue }
        if !stop.boolValue, o.contains(.reportCompletion) { f(nil, [.completed, .hitEnd], &stop) }
    }
    open func matches(in s: String, options o: MatchingOptions = [], range: NSRange) -> [NSTextCheckingResult] { var all: [NSTextCheckingResult] = []; each(s, o, range) { all.append(result($0)); return true }; return all }
    open func numberOfMatches(in s: String, options o: MatchingOptions = [], range: NSRange) -> Int { var n = 0; each(s, o, range) { _ in n += 1; return true }; return n }
    open func firstMatch(in s: String, options o: MatchingOptions = [], range: NSRange) -> NSTextCheckingResult? { var r: NSTextCheckingResult?; each(s, o, range) { r = result($0); return false }; return r }
    open func rangeOfFirstMatch(in s: String, options o: MatchingOptions = [], range: NSRange) -> NSRange { var r = NSRange(location: NSNotFound, length: 0); each(s, o, range) { r = $0[0]; return false }; return r }

    /// `$1` is what a group took, `\$` a dollar.
    private func fill(_ t: String, _ out: inout [UInt8], _ group: (Int) -> Slice<UnsafeBufferPointer<UInt8>>?) {
        let b = Array(t.utf8)
        var i = 0
        while i < b.count {
            if b[i] == 92, i + 1 < b.count { out.append(b[i + 1]); i += 2; continue }
            guard b[i] == 36, i + 1 < b.count, b[i + 1] >= 48, b[i + 1] <= 57 else { out.append(b[i]); i += 1; continue }
            var n = Int(b[i + 1] - 48)
            i += 2
            // As many digits as the last group has.
            var most = program.groups / 10
            while most > 0, i < b.count, b[i] >= 48, b[i] <= 57 { n = n * 10 + Int(b[i] - 48); i += 1; most /= 10 }
            if n <= program.groups, let g = group(n) { out += g }
        }
    }
    func replacing(_ s: String, _ o: MatchingOptions, _ from: Int, _ to: Int, _ template: String, _ count: inout Int) -> String {
        withBytes(s) { b in
            var m = RegexMatcher(program, b, from, to, edges: !o.contains(.withoutAnchoringBounds), seen: o.contains(.withTransparentBounds)), at = from, done = 0, out: [UInt8] = []
            while at <= to, m.find(at, anchored: o.contains(.anchored)) {
                let g = m.group(0)!
                if count == 0 { out.reserveCapacity(b.count + 16) }
                out += b[done..<g.lowerBound]
                fill(template, &out) { m.group($0).map { b[$0] } }
                done = g.upperBound; count += 1
                at = done
                if g.isEmpty { if at >= to { break }; at += 1; while at < to, b[at] & 0xc0 == 0x80 { at += 1 } }
            }
            guard count > 0 else { return s }
            out += b[done...]
            return String(decoding: out, as: UTF8.self)
        }
    }
    open func stringByReplacingMatches(in s: String, options o: MatchingOptions = [], range: NSRange, withTemplate t: String) -> String {
        let (a, z) = withBytes(s) { b -> (Int, Int) in var u = UnitCounter(b); return (u.byte(range.location), u.byte(NSMaxRange(range), up: true)) }
        var n = 0
        return replacing(s, o, a, z, t, &n)
    }
    open func replaceMatches(in s: NSMutableString, options o: MatchingOptions = [], range: NSRange, withTemplate t: String) -> Int {
        let all = String(s), (a, z) = withBytes(all) { b -> (Int, Int) in var u = UnitCounter(b); return (u.byte(range.location), u.byte(NSMaxRange(range), up: true)) }
        var n = 0
        let new = replacing(all, o, a, z, t, &n)
        if n > 0 { s.setString(new) }
        return n
    }
    open func replacementString(for r: NSTextCheckingResult, in s: String, offset: Int, template: String) -> String {
        withBytes(s) { b in
            var out: [UInt8] = []
            var u = UnitCounter(b)
            fill(template, &out) { i in let g = r.range(at: i); return g.location == NSNotFound ? nil : b[u.byte(g.location + offset)..<u.byte(NSMaxRange(g) + offset)] }
            return String(decoding: out, as: UTF8.self)
        }
    }
}

open class NSTextCheckingResult: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    @_foreign("NSTextCheckingType") public struct CheckingType: OptionSet, Sendable {
        public let rawValue: UInt64
        public init(rawValue: UInt64) { self.rawValue = rawValue }
    }
    private let ranges: [NSRange]
    open private(set) var regularExpression: NSRegularExpression?
    init(_ all: [NSRange], _ e: NSRegularExpression?) { ranges = all; regularExpression = e; super.init() }
    public override init() { ranges = [NSRange(location: NSNotFound, length: 0)]; super.init() }
    public required init?(coder: NSCoder) { unready("reading an NSTextCheckingResult from an archive") }
    open func encode(with: NSCoder) { unready("an archive of an NSTextCheckingResult") }
    open class var supportsSecureCoding: Bool { true }
    open class func regularExpressionCheckingResult(ranges r: NSRangePointer, count: Int, regularExpression e: NSRegularExpression) -> NSTextCheckingResult { NSTextCheckingResult((0..<count).map { r[$0] }, e) }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open var resultType: CheckingType { .regularExpression }
    // What the others have: `TextCheckingResults.swift`
    open var url: URL? { nil }
    open var phoneNumber: String? { nil }
    open var date: Date? { nil }
    open var duration: TimeInterval { 0 }
    open var timeZone: TimeZone? { nil }
    open var addressComponents: [NSTextCheckingKey: String]? { nil }
    open var components: [NSTextCheckingKey: String]? { nil }
    open var replacementString: String? { nil }
    open var alternativeStrings: [String]? { nil }
    open var grammarDetails: [[String: Any]]? { nil }
    open var orthography: NSOrthography? { nil }
    open var range: NSRange { ranges[0] }
    open var numberOfRanges: Int { ranges.count }
    open func range(at i: Int) -> NSRange { precondition(i >= 0 && i < ranges.count, "NSRangeException: no range \(i) of \(ranges.count)"); return ranges[i] }
    open func range(withName n: String) -> NSRange { regularExpression?.program.names.first { $0.0 == n }.map { ranges[$0.1] } ?? NSRange(location: NSNotFound, length: 0) }
    open func adjustingRanges(offset n: Int) -> NSTextCheckingResult { NSTextCheckingResult(ranges.map { $0.location == NSNotFound ? $0 : NSRange(location: $0.location + n, length: $0.length) }, regularExpression) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSTextCheckingResult).map { $0.ranges == ranges && $0.regularExpression == regularExpression } ?? false }
    open override var hash: Int { ranges[0].hashValue }
    open override var description: String { "<NSSimpleRegularExpressionCheckingResult: \(ObjectBox.at(self))>{\(range.location), \(range.length)}{\(regularExpression.map { "\($0)" } ?? "")}" }
}

// MARK: For a String's own searches

/// Patterns are few and come again: the last ones are kept as they were made.
enum RegexCache {
    nonisolated(unsafe) private static var all: [(String, Int, NSRegularExpression)] = []
    static func get(_ p: String, _ o: NSRegularExpression.Options) -> NSRegularExpression? {
        if let i = all.firstIndex(where: { $0.1 == Int(o.rawValue) && $0.0 == p }) { return all[i].2 }
        guard let e = try? NSRegularExpression(pattern: p, options: o) else { return nil }
        if all.count >= 16 { all.removeFirst() }
        all.append((p, Int(o.rawValue), e))
        return e
    }
}
extension StringProtocol {
    private func offsets(_ r: Range<Index>?) -> (Int, Int) { guard let r else { return (0, utf8.count) }; let a = utf8.distance(from: startIndex, to: r.lowerBound); return (a, a + utf8.distance(from: r.lowerBound, to: r.upperBound)) }
    func regexRange(_ pattern: String, _ o: String.CompareOptions, _ r: Range<Index>?) -> Range<Index>? {
        guard let e = RegexCache.get(pattern, o.contains(.caseInsensitive) ? .caseInsensitive : []) else { return nil }
        let (a, z) = offsets(r)
        // One that starts or ends inside of a character isn't taken.
        func whole(_ i: Int) -> Bool { let at = utf8.index(startIndex, offsetBy: i); return at == endIndex || index(before: index(after: at)) == at }
        let found = withBytes(self) { b -> Range<Int>? in
            var m = RegexMatcher(e.program, b, a, z), from = a
            while from <= z, m.find(from, anchored: o.contains(.anchored)), let r = m.group(0) {
                if isASCII(b) || whole(r.lowerBound) && whole(r.upperBound) { return r }
                if o.contains(.anchored) { return nil }
                from = Swift.max(r.upperBound, from + 1)
            }
            return nil
        }
        return found.map { let i = utf8.index(startIndex, offsetBy: $0.lowerBound); return i..<utf8.index(i, offsetBy: $0.count) }
    }
    func regexReplacing(_ pattern: String, _ template: String, _ o: String.CompareOptions, _ r: Range<Index>?) -> String {
        guard let e = RegexCache.get(pattern, o.contains(.caseInsensitive) ? .caseInsensitive : []) else { return String(self) }
        let (a, z) = offsets(r)
        var n = 0
        return e.replacing(String(self), o.contains(.anchored) ? .anchored : [], a, z, template, &n)
    }
}
