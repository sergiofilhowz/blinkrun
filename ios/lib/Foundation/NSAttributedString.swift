// A text with its looks. All of it stands on four: `string`, `attributes(at:effectiveRange:)`, `replaceCharacters(in:with:)` and `setAttributes(_:range:)`. A class that keeps its text elsewhere overrides those.

open class NSAttributedString: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    @_foreign("NSAttributedStringKey") public struct Key: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(_ s: String) { rawValue = s }
        public init(rawValue s: String) { rawValue = s }
        public static let inlinePresentationIntent = Self("NSInlinePresentationIntent"), presentationIntentAttributeName = Self("NSPresentationIntent"), alternateDescription = Self("NSAlternateDescription"), imageURL = Self("NSImageURL"), languageIdentifier = Self("NSLanguage"), replacementIndex = Self("NSReplacementIndex"), markdownSourcePosition = Self("NSMarkdownSourcePosition"), morphology = Self("NSMorphology")
    }
    @_foreign("NSAttributedStringEnumerationOptions") public struct EnumerationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let reverse = Self(rawValue: 2), longestEffectiveRangeNotRequired = Self(rawValue: 1 << 20)
    }
    /// Each stretch from where it starts, to the next one or the end, in units of UTF-16.
    private var words = "", runs: [(start: Int, look: [Key: Any])] = [], count = 0

    public init(string s: String, attributes a: [Key: Any]? = nil) { words = s; count = s.utf16.count; super.init(); if count > 0 { runs = [(0, a ?? [:])] } }
    public convenience init(string s: String) { self.init(string: s, attributes: nil) }
    public init(attributedString t: NSAttributedString) {
        super.init()
        words = t.string; count = words.utf16.count
        if type(of: t) == NSAttributedString.self || type(of: t) == NSMutableAttributedString.self { runs = t.runs } else { t.enumerateAttributes(in: NSRange(location: 0, length: t.length), options: .longestEffectiveRangeNotRequired) { a, r, _ in runs.append((r.location, a)) } }
    }
    public override convenience init() { self.init(string: "", attributes: nil) }
    public required init?(coder c: NSCoder) {
        super.init()
        words = c.decodeObject(forKey: "NSString") as? String ?? ""; count = words.utf16.count
        guard count > 0 else { return }
        func look(_ a: Any?) -> [Key: Any] { (a as? [String: Any]).map { Dictionary(uniqueKeysWithValues: $0.map { (Key($0.key), $0.value) }) } ?? [:] }
        // An attribute may be of any class that can be read back.
        let known = c.decodeObject(of: [NSObject.self], forKey: "NSAttributes")
        guard let all = known as? [Any] else { runs = [(0, look(known))]; return }
        // How many units each stretch has and which look, seven bits to a byte, the low ones first.
        var numbers: [Int] = [], now = 0, shift = 0
        for b in c.decodeObject(of: [NSData.self], forKey: "NSAttributeInfo") as? Data ?? Data() { now |= Int(b & 127) << shift; shift += 7; if b < 128 { numbers.append(now); (now, shift) = (0, 0) } }
        var at = 0
        for i in stride(from: 0, to: numbers.count - 1, by: 2) where at < count { runs.append((at, look(all.indices.contains(numbers[i + 1]) ? all[numbers[i + 1]] : nil))); at += numbers[i] }
        if runs.isEmpty { runs = [(0, [:])] }
    }
    open func encode(with c: NSCoder) {
        c.encode(words, forKey: "NSString")
        func named(_ a: [Key: Any]) -> [String: Any] { Dictionary(uniqueKeysWithValues: a.map { ($0.key.rawValue, $0.value) }) }
        guard runs.count > 1 else { if let a = runs.first?.look, !a.isEmpty { c.encode(named(a), forKey: "NSAttributes") }; return }
        var info = Data()
        for (i, one) in runs.enumerated() { for var n in [(i + 1 < runs.count ? runs[i + 1].start : count) - one.start, i] { while n > 127 { info.append(UInt8(n & 127 | 128)); n >>= 7 }; info.append(UInt8(n)) } }
        c.encode(runs.map { named($0.look) }, forKey: "NSAttributes")
        c.encode(info, forKey: "NSAttributeInfo")
    }
    open class var supportsSecureCoding: Bool { true }

    // MARK: The four

    open var string: String { words }
    open func attributes(at i: Int, effectiveRange r: NSRangePointer?) -> [Key: Any] {
        precondition(i >= 0 && i < count, "NSRangeException: no character \(i) in a text of \(count)")
        let n = run(at: i), end = n + 1 < runs.count ? runs[n + 1].start : count
        r?.pointee = NSRange(location: runs[n].start, length: end - runs[n].start)
        return runs[n].look
    }
    /// What comes has the looks of the first that it replaces, or of the one before it.
    func put(_ r: NSRange, _ s: String) {
        let old = count, n = s.utf16.count
        precondition(r.location >= 0 && r.length >= 0 && NSMaxRange(r) <= old, "NSRangeException: no range \(r) in a text of \(old)")
        let look = old == 0 ? [:] : runs[run(at: r.length > 0 ? r.location : max(0, r.location - 1))].look
        if r.location == old { words += s } else {
            let u = words.utf16, from = u.index(u.startIndex, offsetBy: r.location), to = u.index(from, offsetBy: r.length)
            // Within a character of two units, which a String doesn't cut.
            if from.samePosition(in: words.unicodeScalars) == nil || to.samePosition(in: words.unicodeScalars) == nil { words = String(decoding: Array(u[..<from]) + Array(s.utf16) + Array(u[to...]), as: UTF16.self) } else { words.replaceSubrange(from..<to, with: s) }
        }
        let at = cut(r.location)
        if r.length > 0 {
            runs.removeSubrange(at..<cut(NSMaxRange(r)))
            for i in at..<runs.count { runs[i].start -= r.length }
        }
        count = old - r.length
        if n > 0 {
            for i in at..<runs.count { runs[i].start += n }
            runs.insert((r.location, look), at: at)
            count += n
            join(at + 1)
        }
        join(at)
    }
    func look(_ a: [Key: Any]?, _ r: NSRange) {
        precondition(r.location >= 0 && r.length >= 0 && NSMaxRange(r) <= count, "NSRangeException: no range \(r) in a text of \(count)")
        guard r.length > 0 else { return }
        let from = cut(r.location), to = cut(NSMaxRange(r))
        runs.replaceSubrange(from..<to, with: [(r.location, a ?? [:])])
        join(from + 1)
        join(from)
    }

    private func run(at i: Int) -> Int {
        var (low, high) = (0, runs.count - 1)
        while low < high { let m = (low + high + 1) / 2; if runs[m].start <= i { low = m } else { high = m - 1 } }
        return low
    }
    /// The stretch that starts at `i`, made to if none does.
    private func cut(_ i: Int) -> Int {
        guard i < count, !runs.isEmpty else { return runs.count }
        let n = run(at: i)
        if runs[n].start == i { return n }
        runs.insert((i, runs[n].look), at: n + 1)
        return n + 1
    }
    private func join(_ n: Int) { if n > 0, n < runs.count, NSAttributedString.same(runs[n - 1].look, runs[n].look) { runs.remove(at: n) } }
    private static func same(_ a: Any?, _ b: Any?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        if let x = a as? NSObject, let y = b as? NSObject { return x === y || x.isEqual(y) }
        if let x = a as? AnyHashable, let y = b as? AnyHashable { return x == y }
        return type(of: a) is AnyClass && type(of: b) is AnyClass && (a as AnyObject) === (b as AnyObject)
    }
    private static func same(_ a: [Key: Any], _ b: [Key: Any]) -> Bool { a.count == b.count && a.allSatisfy { k, v in b[k].map { same(v, $0) } ?? false } }

    // MARK: What stands on them

    open var length: Int { type(of: self) == NSAttributedString.self || type(of: self) == NSMutableAttributedString.self ? count : string.utf16.count }
    private func longest(_ i: Int, _ r: NSRangePointer?, _ all: NSRange, _ same: ([Key: Any]) -> Bool) {
        guard let r else { return }
        var one = NSRange(), from = i, to = i + 1
        while from > all.location, same(attributes(at: from - 1, effectiveRange: &one)) { from = max(one.location, all.location) }
        while to < NSMaxRange(all), same(attributes(at: to, effectiveRange: &one)) { to = min(NSMaxRange(one), NSMaxRange(all)) }
        r.pointee = NSRange(location: from, length: to - from)
    }
    open func attributes(at i: Int, longestEffectiveRange r: NSRangePointer?, in all: NSRange) -> [Key: Any] {
        let look = attributes(at: i, effectiveRange: nil)
        longest(i, r, all) { NSAttributedString.same($0, look) }
        return look
    }
    open func attribute(_ k: Key, at i: Int, effectiveRange r: NSRangePointer?) -> Any? { attributes(at: i, effectiveRange: r)[k] }
    open func attribute(_ k: Key, at i: Int, longestEffectiveRange r: NSRangePointer?, in all: NSRange) -> Any? {
        let v = attributes(at: i, effectiveRange: nil)[k]
        longest(i, r, all) { NSAttributedString.same($0[k], v) }
        return v
    }
    private func each(_ all: NSRange, _ o: EnumerationOptions, _ f: (Int, NSRangePointer, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false), r = NSRange(), (from, to) = (all.location, NSMaxRange(all))
        while from < to, to <= length, !stop.boolValue {
            f(o.contains(.reverse) ? to - 1 : from, &r, &stop)
            if o.contains(.reverse) { to = max(r.location, all.location) } else { from = NSMaxRange(r) }
        }
    }
    open func enumerateAttributes(in all: NSRange, options o: EnumerationOptions = [], using f: ([Key: Any], NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        each(all, o) { i, r, stop in
            let a = o.contains(.longestEffectiveRangeNotRequired) ? attributes(at: i, effectiveRange: r) : attributes(at: i, longestEffectiveRange: r, in: all)
            r.pointee = NSIntersectionRange(r.pointee, all)
            f(a, r.pointee, stop)
        }
    }
    open func enumerateAttribute(_ k: Key, in all: NSRange, options o: EnumerationOptions = [], using f: (Any?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        each(all, o) { i, r, stop in
            let v = o.contains(.longestEffectiveRangeNotRequired) ? attribute(k, at: i, effectiveRange: r) : attribute(k, at: i, longestEffectiveRange: r, in: all)
            r.pointee = NSIntersectionRange(r.pointee, all)
            f(v, r.pointee, stop)
        }
    }
    open func attributedSubstring(from r: NSRange) -> NSAttributedString {
        let t = NSMutableAttributedString(string: (string as NSString).substring(with: r))
        enumerateAttributes(in: r, options: .longestEffectiveRangeNotRequired) { a, one, _ in t.look(a, NSRange(location: one.location - r.location, length: one.length)) }
        return NSAttributedString(attributedString: t)
    }
    open func isEqual(to t: NSAttributedString) -> Bool {
        guard string == t.string else { return false }
        let all = NSRange(location: 0, length: length)
        var i = 0, a = NSRange(), b = NSRange()
        while i < all.length {
            guard NSAttributedString.same(attributes(at: i, longestEffectiveRange: &a, in: all), t.attributes(at: i, longestEffectiveRange: &b, in: all)), a == b else { return false }
            i = NSMaxRange(a)
        }
        return true
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSAttributedString).map { $0 === self || isEqual(to: $0) } ?? false }
    open override var hash: Int { string.hashValue }
    open func copy(with: NSZone? = nil) -> Any { NSAttributedString(attributedString: self) }
    open func mutableCopy(with: NSZone? = nil) -> Any { NSMutableAttributedString(attributedString: self) }
    open override var description: String {
        var out = ""
        enumerateAttributes(in: NSRange(location: 0, length: length)) { a, r, _ in out += (string as NSString).substring(with: r) + NSDictionary(dictionary: Dictionary(uniqueKeysWithValues: a.map { ($0.key.rawValue, $0.value) })).description }
        return out
    }
}
open class NSMutableAttributedString: NSAttributedString, @unchecked Sendable {
    open func replaceCharacters(in r: NSRange, with s: String) { put(r, s) }
    open func setAttributes(_ a: [Key: Any]?, range r: NSRange) { look(a, r) }
    open func beginEditing() {}
    open func endEditing() {}
    private func change(_ r: NSRange, _ f: (inout [Key: Any]) -> Void) {
        beginEditing()
        enumerateAttributes(in: r, options: .longestEffectiveRangeNotRequired) { a, one, _ in var a = a; f(&a); setAttributes(a, range: one) }
        endEditing()
    }
    open func addAttribute(_ k: Key, value: Any, range r: NSRange) { change(r) { $0[k] = value } }
    open func addAttributes(_ all: [Key: Any], range r: NSRange) { change(r) { $0.merge(all) { $1 } } }
    open func removeAttribute(_ k: Key, range r: NSRange) { change(r) { $0[k] = nil } }
    open func replaceCharacters(in r: NSRange, with t: NSAttributedString) {
        let t = t === self ? NSAttributedString(attributedString: t) : t
        beginEditing()
        replaceCharacters(in: r, with: t.string)
        t.enumerateAttributes(in: NSRange(location: 0, length: t.length), options: .longestEffectiveRangeNotRequired) { a, one, _ in setAttributes(a, range: NSRange(location: r.location + one.location, length: one.length)) }
        endEditing()
    }
    open func insert(_ t: NSAttributedString, at i: Int) { replaceCharacters(in: NSRange(location: i, length: 0), with: t) }
    open func append(_ t: NSAttributedString) { insert(t, at: length) }
    open func deleteCharacters(in r: NSRange) { replaceCharacters(in: r, with: "") }
    open func setAttributedString(_ t: NSAttributedString) { replaceCharacters(in: NSRange(location: 0, length: length), with: t) }
    /// The words alone: what changes there changes here.
    open var mutableString: NSMutableString { WordsOfText(self) }
}
final class WordsOfText: NSMutableString, @unchecked Sendable {
    private let text: NSMutableAttributedString
    init(_ t: NSMutableAttributedString) { text = t; super.init(string: t.string) }
    required init?(coder: NSCoder) { nil }
    required init(string: String) { text = NSMutableAttributedString(string: string); super.init(string: string) }
    required init(capacity: Int) { text = NSMutableAttributedString(); super.init(capacity: capacity) }
    required convenience init(stringLiteral s: StaticString) { self.init(string: s.description) }
    override func replaceCharacters(in r: NSRange, with s: String) { text.replaceCharacters(in: r, with: s); super.replaceCharacters(in: r, with: s) }
    override func append(_ s: String) { replaceCharacters(in: NSRange(location: length, length: 0), with: s) }
    override func appendFormat(_ f: String, _ args: any CVarArg...) { append(String(format: f, arguments: args)) }
    override func insert(_ s: String, at i: Int) { replaceCharacters(in: NSRange(location: i, length: 0), with: s) }
    override func deleteCharacters(in r: NSRange) { replaceCharacters(in: r, with: "") }
    override func setString(_ s: String) { replaceCharacters(in: NSRange(location: 0, length: length), with: s) }
    override func replaceOccurrences(of a: String, with b: String, options o: CompareOptions = [], range r: NSRange) -> Int {
        var all: [(NSRange, String)] = []
        if o.contains(.regularExpression) {
            guard let e = try? NSRegularExpression(pattern: a, options: o.contains(.caseInsensitive) ? .caseInsensitive : []) else { return 0 }
            let s = held
            all = e.matches(in: s, range: r).map { ($0.range, e.replacementString(for: $0, in: s, offset: 0, template: b)) }
        } else {
            var from = r
            while from.length > 0 {
                let one = range(of: a, options: o.subtracting(.backwards), range: from)
                if one.location == NSNotFound || one.length == 0 { break }
                all.append((one, b)); from = NSRange(location: NSMaxRange(one), length: NSMaxRange(r) - NSMaxRange(one))
            }
        }
        for (one, s) in all.reversed() { replaceCharacters(in: one, with: s) }
        return all.count
    }
}
