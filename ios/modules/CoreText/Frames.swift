import CoreGraphics
import Foundation

// Lines out of a longer text, and frames full of them.

@_spi(Modules) public enum LineEnds {
    /// Whether a line may end before the unit at `i`.
    public static func breaks(_ u: [UInt16], _ i: Int) -> Bool {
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
    static func ends(_ c: UInt16) -> Bool { c == 10 || c == 13 || c == 0x2028 || c == 0x2029 }
    static func isBlank(_ c: UInt16) -> Bool { c == 0x20 || c == 9 || ends(c) }
}
/// What a paragraph says of its lines. The style of UIKit says it too.
@_spi(Modules) public struct ParagraphLook {
    public var alignment = CTTextAlignment.natural, wrap = CTLineBreakMode.byWordWrapping, isLeftward = false
    public var first: CGFloat = 0, head: CGFloat = 0, tail: CGFloat = 0, multiple: CGFloat = 0, least: CGFloat = 0, most: CGFloat = 0, spacing: CGFloat = 0, after: CGFloat = 0, before: CGFloat = 0
    public init() {}
}
@_spi(Modules) public protocol ParagraphSaying: AnyObject { var look: ParagraphLook { get } }
@_foreign public enum CTTextAlignment: UInt8, Sendable { case left, right, center, justified, natural }
@_foreign public enum CTLineBreakMode: UInt8, Sendable { case byWordWrapping, byCharWrapping, byClipping, byTruncatingHead, byTruncatingTail, byTruncatingMiddle }
@_foreign public enum CTLineTruncationType: UInt32, Sendable { case start, end, middle }
@_foreign public struct CTLineBoundsOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let excludeTypographicLeading = Self(rawValue: 1), excludeTypographicShifts = Self(rawValue: 2), useHangingPunctuation = Self(rawValue: 4), useGlyphPathBounds = Self(rawValue: 8), useOpticalBounds = Self(rawValue: 16), includeLanguageExtents = Self(rawValue: 32)
}
extension CTParagraphStyle: ParagraphSaying {
    @_spi(Modules) public var look: ParagraphLook {
        var l = ParagraphLook()
        func number(_ s: CTParagraphStyleSpecifier) -> CGFloat { settings[s].map { d in d.count >= 8 ? CGFloat(d.withUnsafeBytes { $0.loadUnaligned(as: Double.self) }) : 0 } ?? 0 }
        l.alignment = settings[.alignment]?.first.flatMap { CTTextAlignment(rawValue: $0) } ?? .natural
        l.wrap = settings[.lineBreakMode]?.first.flatMap { CTLineBreakMode(rawValue: $0) } ?? .byWordWrapping
        l.isLeftward = settings[.baseWritingDirection]?.first == 1
        (l.first, l.head, l.tail, l.multiple) = (number(.firstLineHeadIndent), number(.headIndent), number(.tailIndent), number(.lineHeightMultiple))
        (l.least, l.most, l.spacing, l.after, l.before) = (number(.minimumLineHeight), number(.maximumLineHeight), number(.lineSpacing), number(.paragraphSpacing), number(.paragraphSpacingBefore))
        return l
    }
}

// MARK: Lines

extension CTLine {
    /// The pen before each unit of its text, as if all were read from the left, and after the last one.
    private var pens: [CGFloat] {
        var wide = [CGFloat](repeating: 0, count: text.length + 1)
        for r in runs { for (k, i) in r.indices.enumerated() where i < text.length { wide[i] += r.advances[k] } }
        var pen: CGFloat = 0
        return wide.map { w in defer { pen += w }; return pen }
    }
    /// The line without the blanks at its end is as wide as this less than the whole.
    var tail: CGFloat {
        let u = Array(text.string.utf16), n = u.count - u.reversed().prefix { LineEnds.isBlank($0) }.count, p = pens
        return n < u.count ? p[u.count] - p[n] : 0
    }
    /// How high it stands over its foot, how far it goes below, and what is left free under that.
    var heights: (up: CGFloat, down: CGFloat, lead: CGFloat) { (runs.map(\.font.ascentOfFile).max() ?? 0, runs.map(\.font.descentOfFile).max() ?? 0, runs.map(\.font.leadingOfFile).max() ?? 0) }
    /// The place of the caret before a unit, and the unit nearest to a place.
    func caret(_ i: Int) -> CGFloat {
        for r in runs where r.isLeftward { for (k, n) in r.indices.enumerated() where n == i { return r.places[k] + r.advances[k] } }
        for r in runs where !r.isLeftward { if let k = r.indices.firstIndex(of: i) { return r.places[k] } }
        return pens[max(0, min(i, text.length))]
    }
}
public func CTLineGetStringRange(_ l: CTLine) -> CFRange { CFRange(location: l.from, length: l.text.length) }
public func CTLineGetGlyphCount(_ l: CTLine) -> Int { l.runs.reduce(0) { $0 + $1.glyphs.count } }
public func CTLineGetTrailingWhitespaceWidth(_ l: CTLine) -> Double { Double(l.tail) }
public func CTLineGetPenOffsetForFlush(_ l: CTLine, _ factor: CGFloat, _ width: Double) -> Double { max(0, (width - Double(l.width - l.tail)) * Double(max(0, min(1, factor)))) }
public func CTLineGetOffsetForStringIndex(_ l: CTLine, _ i: Int, _ second: UnsafeMutablePointer<CGFloat>?) -> CGFloat { let x = l.caret(i - l.from); second?.pointee = x; return x }
public func CTLineGetStringIndexForPosition(_ l: CTLine, _ p: CGPoint) -> Int {
    guard !l.runs.isEmpty else { return l.from }
    var best = 0, far = CGFloat.infinity
    for i in 0...l.text.length where i == l.text.length || l.runs.contains(where: { $0.indices.contains(i) }) { let d = abs(l.caret(i) - p.x); if d < far { (best, far) = (i, d) } }
    return l.from + best
}
public func CTLineEnumerateCaretOffsets(_ l: CTLine, _ body: (Double, CFIndex, Bool, UnsafeMutablePointer<Bool>) -> Void) {
    var stop = false
    for i in 0..<l.text.length where !stop { body(Double(l.caret(i)), l.from + i, true, &stop); if !stop { body(Double(l.caret(i + 1)), l.from + i, false, &stop) } }
}
public func CTLineGetBoundsWithOptions(_ l: CTLine, _ options: CTLineBoundsOptions) -> CGRect {
    if options.contains(.useGlyphPathBounds) { return CTLineGetImageBounds(l, nil) }
    let (up, down, lead) = l.heights, free = options.contains(.excludeTypographicLeading) ? 0 : lead
    return CGRect(x: 0, y: -down - free, width: l.width, height: up + down + free)
}
/// Where there is ink.
public func CTLineGetImageBounds(_ l: CTLine, _ ctx: CGContext?) -> CGRect {
    var all = CGRect.null
    for r in l.runs {
        for (k, g) in r.glyphs.enumerated() {
            guard let p = CTFontCreatePathForGlyph(r.font, g, nil), !p.isEmpty else { continue }
            all = all.union(p.boundingBoxOfPath.offsetBy(dx: r.places[k], dy: r.ups[k]))
        }
    }
    let at = ctx?.textPosition ?? .zero
    return all.isNull ? .zero : all.offsetBy(dx: at.x, dy: at.y)
}
/// A line no wider than that: it is the same one if it was, and nothing if not even the token fits.
public func CTLineCreateTruncatedLine(_ l: CTLine, _ width: Double, _ kind: CTLineTruncationType, _ token: CTLine?) -> CTLine? {
    if Double(l.width - l.tail) <= width { return l }
    let token = token ?? CTLine(NSAttributedString(string: "\u{2026}", attributes: l.text.length > 0 ? l.text.attributes(at: kind == .start ? 0 : l.text.length - 1, effectiveRange: nil) : [:]))
    guard Double(token.width) <= width else { return nil }
    let n = l.text.length, whole = l.text.string as NSString
    func made(_ head: Int, _ end: Int) -> CTLine {
        let s = NSMutableAttributedString(attributedString: l.text.attributedSubstring(from: NSRange(location: 0, length: head)))
        s.append(token.text)
        s.append(l.text.attributedSubstring(from: NSRange(location: n - end, length: end)))
        let out = CTLine(s)
        out.from = l.from
        return out
    }
    /// So many units from one end that no letter is cut.
    func head(_ k: Int) -> Int { k == 0 || k >= n ? k : { let r = whole.rangeOfComposedCharacterSequence(at: k); return r.location == k ? k : r.location }() }
    func end(_ k: Int) -> Int { k == 0 || k >= n ? k : { let r = whole.rangeOfComposedCharacterSequence(at: n - k); return r.location == n - k ? k : n - NSMaxRange(r) }() }
    func part(_ k: Int) -> (Int, Int) { switch kind { case .start: (0, end(k)); case .end: (head(k), 0); case .middle: (head((k + 1) / 2), end(k / 2)) } }
    // The most that there is room for.
    var low = 0, high = n
    while low < high { let k = (low + high + 1) / 2, (a, b) = part(k); if Double(made(a, b).width) <= width { low = k } else { high = k - 1 } }
    let (a, b) = part(low)
    return made(a, b)
}
/// A line as wide as that, if it isn't wider: what is missing goes between its words.
public func CTLineCreateJustifiedLine(_ l: CTLine, _ factor: CGFloat, _ width: Double) -> CTLine? {
    let more = (CGFloat(width) - (l.width - l.tail)) * max(0, min(1, factor)), u = Array(l.text.string.utf16), end = u.count - u.reversed().prefix { LineEnds.isBlank($0) }.count
    let gaps = (0..<end).filter { u[$0] == 0x20 }
    guard more > 0, !gaps.isEmpty else { return more < 0 ? nil : l }
    let s = NSMutableAttributedString(attributedString: l.text), key = NSAttributedString.Key(rawValue: kCTKernAttributeName as String), each = more / CGFloat(gaps.count)
    for i in gaps { let had = CGFloat((s.attribute(key, at: i, effectiveRange: nil) as? NSNumber)?.doubleValue ?? 0); s.addAttribute(key, value: NSNumber(value: Double(had + each)), range: NSRange(location: i, length: 1)) }
    let out = CTLine(s)
    out.from = l.from
    return out
}
public func CTRunGetStringRange(_ r: CTRun) -> CFRange { let a = r.indices.min() ?? r.start; return CFRange(location: a, length: (r.indices.max() ?? a - 1) + 1 - a) }
public func CTRunGetTypographicBounds(_ r: CTRun, _ range: CFRange, _ a: UnsafeMutablePointer<CGFloat>?, _ d: UnsafeMutablePointer<CGFloat>?, _ g: UnsafeMutablePointer<CGFloat>?) -> Double {
    a?.pointee = r.font.ascentOfFile
    d?.pointee = r.font.descentOfFile
    g?.pointee = r.font.leadingOfFile
    let end = range.length == 0 ? r.glyphs.count : range.location + range.length
    return Double(r.advances[range.location..<end].reduce(0, +))
}

// MARK: Where lines end

extension CTTypesetter {
    /// How many units from `start` on go into a width.
    func fits(_ start: Int, _ width: CGFloat, byLetter: Bool) -> Int {
        let whole = text.string as NSString, n = text.length
        guard start < n else { return 0 }
        // As far as its paragraph goes, and not much farther than could be needed.
        let units = self.units
        var end = start
        while end < n, !LineEnds.ends(units[end]) { end += 1 }
        let hard = end < n ? end + (units[end] == 13 && end + 1 < n && units[end + 1] == 10 ? 2 : 1) : n
        var most = min(end, start + 256)
        var pens: [CGFloat] = []
        while true {
            let line = CTLine(text.attributedSubstring(from: NSRange(location: start, length: most - start)))
            var wide = [CGFloat](repeating: 0, count: most - start)
            for r in line.runs { for (k, i) in r.indices.enumerated() where i < wide.count { wide[i] += r.advances[k] } }
            var pen: CGFloat = 0
            pens = wide.map { pen += $0; return pen }
            if most == end || pen > width { break }
            most = min(end, start + (most - start) * 2)
        }
        var i = start, spot = start
        while i < most {
            if i > start, LineEnds.breaks(units, i) { spot = i }
            // Blanks at the end of a line are never too much.
            if pens[i - start] > width + 1e-6, !LineEnds.isBlank(units[i]) { break }
            i += 1
        }
        if i == end { return hard - start }
        if !byLetter, spot > start { return spot - start }
        let letter = whole.rangeOfComposedCharacterSequence(at: i)
        return max(letter.location, NSMaxRange(whole.rangeOfComposedCharacterSequence(at: start))) - start
    }
    func line(_ start: Int, _ length: Int) -> CTLine { let l = CTLine(text.attributedSubstring(from: NSRange(location: start, length: length))); l.from = start; return l }
}
public func CTTypesetterSuggestLineBreak(_ t: CTTypesetter, _ start: Int, _ width: Double) -> Int { t.fits(start, CGFloat(width), byLetter: false) }
public func CTTypesetterSuggestClusterBreak(_ t: CTTypesetter, _ start: Int, _ width: Double) -> Int { t.fits(start, CGFloat(width), byLetter: true) }

// MARK: Frames

public final class CTFramesetter: @unchecked Sendable { let setter: CTTypesetter; init(_ t: NSAttributedString) { setter = CTTypesetter(t) } }
/// Lines in a shape. Where each begins counts from the corner at the left and the bottom of the shape's box, y up.
public final class CTFrame: @unchecked Sendable {
    let path: CGPath, asked: CFRange, lines: [CTLine], origins: [CGPoint], seen: Int, used: CGSize
    init(_ t: CTTypesetter, _ from: Int, _ length: Int, _ path: CGPath) {
        let box = path.boundingBoxOfPath, n = t.text.length, end = length == 0 ? n : min(n, from + length), units = t.units
        var at = from, y: CGFloat = 0, lines: [CTLine] = [], origins: [CGPoint] = [], wide: CGFloat = 0, fresh = true
        while at < end {
            let look = (t.text.attribute(NSAttributedString.Key(rawValue: kCTParagraphStyleAttributeName as String), at: at, effectiveRange: nil) as? any ParagraphSaying)?.look ?? ParagraphLook()
            if fresh, at > from { y += look.before }
            let indent = fresh ? look.first : look.head, room = (look.tail > 0 ? look.tail : box.width + look.tail) - indent
            let count = min(end - at, look.wrap == .byWordWrapping || look.wrap == .byCharWrapping ? t.fits(at, room, byLetter: look.wrap == .byCharWrapping) : t.fits(at, .infinity, byLetter: false))
            guard count > 0 else { break }
            var line = t.line(at, count)
            let whole = line
            if line.width - line.tail > room, look.wrap.rawValue > 2 { line = CTLineCreateTruncatedLine(line, Double(room), look.wrap == .byTruncatingHead ? .start : look.wrap == .byTruncatingTail ? .end : .middle, nil) ?? line }
            var (up, down, lead) = whole.heights
            (up, down, lead) = (up.rounded(.up), down.rounded(.up), lead)
            var high = up + down + lead
            if look.multiple > 0 { up += high * (look.multiple - 1); high *= look.multiple }
            if look.least > high { up += look.least - high; high = look.least }
            if look.most > 0, look.most < high { up -= high - look.most; high = look.most }
            guard y + up + down <= box.height + 1e-6 else { break }
            let last = LineEnds.ends(units[at + count - 1]) || at + count == n, free = room - (line.width - line.tail)
            if look.alignment == .justified, !last, free > 0 { line = CTLineCreateJustifiedLine(line, 1, Double(room)) ?? line }
            let toRight = look.alignment == .right || look.alignment == .natural && (look.isLeftward || line.runs.first.map { $0.isLeftward } == true && line.runs.allSatisfy { $0.isLeftward })
            let x = indent + (toRight ? max(0, free) : look.alignment == .center ? max(0, free) / 2 : 0)
            lines.append(line)
            origins.append(CGPoint(x: x, y: box.height - y - up))
            wide = max(wide, indent + line.width - line.tail)
            y += high + look.spacing
            at += count
            fresh = LineEnds.ends(units[at - 1])
            if fresh { y += look.after }
            if at == end { y -= look.spacing + (fresh ? look.after : 0) }
        }
        (self.path, asked, self.lines, self.origins, seen, used) = (path, CFRange(location: from, length: end - from), lines, origins, at - from, CGSize(width: wide, height: y))
    }
}
public func CTFramesetterCreateWithAttributedString(_ s: NSAttributedString) -> CTFramesetter { CTFramesetter(s) }
public func CTFramesetterCreateWithTypesetter(_ t: CTTypesetter) -> CTFramesetter { CTFramesetter(t.text) }
public func CTFramesetterGetTypesetter(_ f: CTFramesetter) -> CTTypesetter { f.setter }
public func CTFramesetterCreateFrame(_ f: CTFramesetter, _ range: CFRange, _ path: CGPath, _ attributes: CFDictionary?) -> CTFrame {
    if path.steps.contains(where: { if case .curve = $0 { true } else if case .quad = $0 { true } else { false } }) { unready("lines of CoreText in a shape that isn't a rectangle") as Void }
    return CTFrame(f.setter, range.location, range.length, path)
}
public func CTFramesetterSuggestFrameSizeWithConstraints(_ f: CTFramesetter, _ range: CFRange, _ attributes: CFDictionary?, _ room: CGSize, _ fits: UnsafeMutablePointer<CFRange>?) -> CGSize {
    func most(_ x: CGFloat) -> CGFloat { x <= 0 || x > 1e6 ? 1e6 : x }
    let frame = CTFrame(f.setter, range.location, range.length, CGPath(rect: CGRect(x: 0, y: 0, width: most(room.width), height: most(room.height)), transform: nil))
    fits?.pointee = CFRange(location: range.location, length: frame.seen)
    return frame.used
}
public func CTFrameGetStringRange(_ f: CTFrame) -> CFRange { f.asked }
public func CTFrameGetVisibleStringRange(_ f: CTFrame) -> CFRange { CFRange(location: f.asked.location, length: f.seen) }
public func CTFrameGetPath(_ f: CTFrame) -> CGPath { f.path }
public func CTFrameGetLines(_ f: CTFrame) -> CFArray { f.lines as NSArray as CFArray }
public func CTFrameGetLineOrigins(_ f: CTFrame, _ range: CFRange, _ out: UnsafeMutablePointer<CGPoint>) { let end = range.length == 0 ? f.origins.count : range.location + range.length; for i in range.location..<end { out[i - range.location] = f.origins[i] } }
public func CTFrameDraw(_ f: CTFrame, _ ctx: CGContext) {
    let box = f.path.boundingBoxOfPath
    for (l, p) in zip(f.lines, f.origins) { ctx.textPosition = CGPoint(x: box.minX + p.x, y: box.minY + p.y); CTLineDraw(l, ctx) }
}
