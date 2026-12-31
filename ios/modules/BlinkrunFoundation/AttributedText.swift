import Foundation

// A text with its looks, in Swift from end to end. Linux's own Foundation keeps them in Core Foundation, which ends the process as
// soon as two stretches next to each other have objects that aren't of its own kinds: a font, a colour, a paragraph's style.
//
// As on an iPhone, all of it stands on four: `string`, `attributes(at:effectiveRange:)`, `replaceCharacters(in:with:)` and
// `setAttributes(_:range:)`. A class that keeps its text elsewhere overrides those.

/// It is one of Foundation's mutable ones by its kind, so that one that changes can be this too; what an app can't call on an
/// iPhone, it doesn't.
open class NSAttributedString: Foundation.NSMutableAttributedString, @unchecked Sendable {
    /// Each stretch from where it starts, to the next one or the end.
    private var words = "", runs: [(start: Int, look: [Key: Any])] = []

    public override init(string s: String) { words = s; super.init(string: ""); if !s.isEmpty { runs = [(0, [:])] } }
    public override init(string s: String, attributes a: [Key: Any]?) { words = s; super.init(string: ""); if !s.isEmpty { runs = [(0, a ?? [:])] } }
    public override init(attributedString t: Foundation.NSAttributedString) {
        super.init(string: "")
        words = t.string
        t.enumerateAttributes(in: NSRange(location: 0, length: t.length), options: .longestEffectiveRangeNotRequired) { a, r, _ in runs.append((r.location, a)) }
    }
    public convenience init() { self.init(string: "") }
    public required init?(coder: NSCoder) { unready("reading a text with looks from an archive") }

    // MARK: The four

    open override var string: String { words }
    open override func attributes(at i: Int, effectiveRange r: NSRangePointer?) -> [Key: Any] {
        precondition(i >= 0 && i < length, "NSRangeException: no character \(i) in a text of \(length)")
        let n = run(at: i), end = n + 1 < runs.count ? runs[n + 1].start : length
        r?.pointee = NSRange(location: runs[n].start, length: end - runs[n].start)
        return runs[n].look
    }
    /// What comes has the looks of the first that it replaces, or of the one before it.
    open override func replaceCharacters(in r: NSRange, with s: String) {
        let old = length, n = s.utf16.count
        precondition(r.location >= 0 && r.length >= 0 && NSMaxRange(r) <= old, "NSRangeException: no range \(r) in a text of \(old)")
        let look = old == 0 ? [:] : runs[run(at: r.length > 0 ? r.location : max(0, r.location - 1))].look
        let from = String.Index(utf16Offset: r.location, in: words), to = String.Index(utf16Offset: NSMaxRange(r), in: words)
        // Within a character of two units, which a String doesn't cut.
        if from.samePosition(in: words.unicodeScalars) == nil || to.samePosition(in: words.unicodeScalars) == nil { words = (words as NSString).replacingCharacters(in: r, with: s) }
        else { words.replaceSubrange(from..<to, with: s) }
        let at = cut(r.location, old)
        if r.length > 0 {
            runs.removeSubrange(at..<cut(NSMaxRange(r), old))
            for i in at..<runs.count { runs[i].start -= r.length }
        }
        if n > 0 {
            for i in at..<runs.count { runs[i].start += n }
            runs.insert((r.location, look), at: at)
            join(at + 1)
        }
        join(at)
    }
    open override func setAttributes(_ a: [Key: Any]?, range r: NSRange) {
        precondition(r.location >= 0 && r.length >= 0 && NSMaxRange(r) <= length, "NSRangeException: no range \(r) in a text of \(length)")
        guard r.length > 0 else { return }
        let from = cut(r.location, length), to = cut(NSMaxRange(r), length)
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
    private func cut(_ i: Int, _ count: Int) -> Int {
        guard i < count, !runs.isEmpty else { return runs.count }
        let n = run(at: i)
        if runs[n].start == i { return n }
        runs.insert((i, runs[n].look), at: n + 1)
        return n + 1
    }
    private func join(_ n: Int) { if n > 0, n < runs.count, Self.same(runs[n - 1].look, runs[n].look) { runs.remove(at: n) } }
    private static func same(_ a: Any?, _ b: Any?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        let x = a as AnyObject, y = b as AnyObject
        return x === y || (x as? NSObject)?.isEqual(y) == true
    }
    private static func same(_ a: [Key: Any], _ b: [Key: Any]) -> Bool { a.count == b.count && a.allSatisfy { k, v in b[k].map { same(v, $0) } ?? false } }

    // MARK: What stands on them

    open override var length: Int { string.utf16.count }
    private func longest(_ i: Int, _ r: NSRangePointer?, _ all: NSRange, _ same: ([Key: Any]) -> Bool) {
        guard let r else { return }
        var one = NSRange(), from = i, to = i + 1
        while from > all.location, same(attributes(at: from - 1, effectiveRange: &one)) { from = max(one.location, all.location) }
        while to < NSMaxRange(all), same(attributes(at: to, effectiveRange: &one)) { to = min(NSMaxRange(one), NSMaxRange(all)) }
        r.pointee = NSRange(location: from, length: to - from)
    }
    open override func attributes(at i: Int, longestEffectiveRange r: NSRangePointer?, in all: NSRange) -> [Key: Any] {
        let look = attributes(at: i, effectiveRange: nil)
        longest(i, r, all) { Self.same($0, look) }
        return look
    }
    open override func attribute(_ k: Key, at i: Int, effectiveRange r: NSRangePointer?) -> Any? { attributes(at: i, effectiveRange: r)[k] }
    open override func attribute(_ k: Key, at i: Int, longestEffectiveRange r: NSRangePointer?, in all: NSRange) -> Any? {
        let v = attributes(at: i, effectiveRange: nil)[k]
        longest(i, r, all) { Self.same($0[k], v) }
        return v
    }
    private func each(_ all: NSRange, _ o: EnumerationOptions, _ f: (Int, NSRangePointer, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false), r = NSRange(), (from, to) = (all.location, NSMaxRange(all))
        while from < to, to <= length, !stop.boolValue {
            f(o.contains(.reverse) ? to - 1 : from, &r, &stop)
            if o.contains(.reverse) { to = max(r.location, all.location) } else { from = NSMaxRange(r) }
        }
    }
    open override func enumerateAttributes(in all: NSRange, options o: EnumerationOptions = [], using f: ([Key: Any], NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        each(all, o) { i, r, stop in
            let a = o.contains(.longestEffectiveRangeNotRequired) ? attributes(at: i, effectiveRange: r) : attributes(at: i, longestEffectiveRange: r, in: all)
            r.pointee = NSIntersectionRange(r.pointee, all)
            f(a, r.pointee, stop)
        }
    }
    open override func enumerateAttribute(_ k: Key, in all: NSRange, options o: EnumerationOptions = [], using f: (Any?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        each(all, o) { i, r, stop in
            let v = o.contains(.longestEffectiveRangeNotRequired) ? attribute(k, at: i, effectiveRange: r) : attribute(k, at: i, longestEffectiveRange: r, in: all)
            r.pointee = NSIntersectionRange(r.pointee, all)
            f(v, r.pointee, stop)
        }
    }
    open override func attributedSubstring(from r: NSRange) -> NSAttributedString {
        let t = NSMutableAttributedString(string: (string as NSString).substring(with: r))
        enumerateAttributes(in: r, options: .longestEffectiveRangeNotRequired) { a, one, _ in t.setAttributes(a, range: NSRange(location: one.location - r.location, length: one.length)) }
        return NSAttributedString(attributedString: t)
    }
    open override func isEqual(to t: Foundation.NSAttributedString) -> Bool {
        guard string == t.string else { return false }
        let all = NSRange(location: 0, length: length)
        var i = 0, a = NSRange(), b = NSRange()
        while i < all.length {
            guard Self.same(attributes(at: i, longestEffectiveRange: &a, in: all), t.attributes(at: i, longestEffectiveRange: &b, in: all)), a == b else { return false }
            i = NSMaxRange(a)
        }
        return true
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? Foundation.NSAttributedString).map { $0 === self || isEqual(to: $0) } ?? false }
    open override var hash: Int { string.hashValue }
    open override func copy(with: NSZone? = nil) -> Any { NSAttributedString(attributedString: self) }
    open override func mutableCopy(with: NSZone? = nil) -> Any { NSMutableAttributedString(attributedString: self) }

    open override func beginEditing() {}
    open override func endEditing() {}
    private func change(_ r: NSRange, _ f: (inout [Key: Any]) -> Void) {
        beginEditing()
        enumerateAttributes(in: r, options: .longestEffectiveRangeNotRequired) { a, one, _ in var a = a; f(&a); setAttributes(a, range: one) }
        endEditing()
    }
    open override func addAttribute(_ k: Key, value: Any, range r: NSRange) { change(r) { $0[k] = value } }
    open override func addAttributes(_ all: [Key: Any], range r: NSRange) { change(r) { $0.merge(all) { $1 } } }
    open override func removeAttribute(_ k: Key, range r: NSRange) { change(r) { $0[k] = nil } }
    open override func replaceCharacters(in r: NSRange, with t: Foundation.NSAttributedString) {
        let t = t === self ? NSAttributedString(attributedString: t) : t
        beginEditing()
        replaceCharacters(in: r, with: t.string)
        t.enumerateAttributes(in: NSRange(location: 0, length: t.length), options: .longestEffectiveRangeNotRequired) { a, one, _ in setAttributes(a, range: NSRange(location: r.location + one.location, length: one.length)) }
        endEditing()
    }
    open override func insert(_ t: Foundation.NSAttributedString, at i: Int) { replaceCharacters(in: NSRange(location: i, length: 0), with: t) }
    open override func append(_ t: Foundation.NSAttributedString) { insert(t, at: length) }
    open override func deleteCharacters(in r: NSRange) { replaceCharacters(in: r, with: "") }
    open override func setAttributedString(_ t: Foundation.NSAttributedString) { replaceCharacters(in: NSRange(location: 0, length: length), with: t) }
}
open class NSMutableAttributedString: NSAttributedString, @unchecked Sendable {}
extension Foundation.NSMutableAttributedString {
    /// The words alone: what changes there changes here.
    public var mutableString: MutableWords { MutableWords(of: self) }
}
public final class MutableWords: NSMutableString, @unchecked Sendable {
    private var text: Foundation.NSMutableAttributedString?
    public required init(capacity: Int) { super.init(capacity: 0) }
    public required init(string: String) { super.init(string: string) }
    public required init(characters: UnsafePointer<unichar>, length: Int) { super.init(string: String(utf16CodeUnits: characters, count: length)) }
    public required init?(coder: NSCoder) { nil }
    public required init(unicodeScalarLiteral s: StaticString) { super.init(string: "\(s)") }
    public required init(extendedGraphemeClusterLiteral s: StaticString) { super.init(string: "\(s)") }
    public required init(stringLiteral s: StaticString) { super.init(string: "\(s)") }
    convenience init(of t: Foundation.NSMutableAttributedString) { self.init(capacity: 0); text = t }
    private var now: NSString { (text?.string ?? "") as NSString }
    public override var length: Int { now.length }
    public override func character(at i: Int) -> unichar { now.character(at: i) }
    public override func replaceCharacters(in r: NSRange, with s: String) { text?.replaceCharacters(in: r, with: s) }
    public override func isEqual(_ o: Any?) -> Bool { now.isEqual(o) }
    public override var hash: Int { now.hash }
    public override var description: String { text?.string ?? "" }
}
