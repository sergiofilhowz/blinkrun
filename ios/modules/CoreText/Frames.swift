import CoreGraphics
import Foundation

// Lines out of a longer text, and frames full of them.

enum LineEnds {
    static func ends(_ c: UInt16) -> Bool { c == 10 || c == 13 || c == 0x2028 || c == 0x2029 }
    static func isBlank(_ c: UInt16) -> Bool { c == 0x20 || c == 9 || ends(c) }
}
/// What a paragraph says of its lines. The style of UIKit says it too.
@_spi(Modules) public struct ParagraphLook {
    public var alignment = CTTextAlignment.natural, wrap = CTLineBreakMode.byWordWrapping, isLeftward = false
    public var first: CGFloat = 0, head: CGFloat = 0, tail: CGFloat = 0, multiple: CGFloat = 0, least: CGFloat = 0, most: CGFloat = 0, spacing: CGFloat = 0, after: CGFloat = 0, before: CGFloat = 0
    /// Where tabs lead to, and how far apart they are after the last of those; nil is a tab of another kind than one that begins there.
    public var tabs: [CGFloat?] = (1...12).map { CGFloat($0) * 28 }, every: CGFloat = 0
    public init() {}
    /// Where the pen stands after a tab.
    func stop(after pen: CGFloat) -> CGFloat {
        for t in tabs { guard let t else { unready("tabs of CoreText that end or centre words") }; if t > pen + 1e-6 { return t } }
        let step = every > 0 ? every : 28
        return (pen / step + 1e-6).rounded(.down) * step + step
    }
}
@_spi(Modules) public protocol ParagraphSaying: AnyObject {
    var look: ParagraphLook { get }
    /// 0 as its words go, 1 to the right and 2 to the left.
    var way: UInt32 { get }
}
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
        if let stops { l.tabs = stops.map { $0.alignment == .left || $0.alignment == .natural ? CGFloat($0.location) : nil } }
        l.every = number(.defaultTabInterval)
        return l
    }
    @_spi(Modules) public var way: UInt32 { switch settings[.baseWritingDirection]?.first { case 0: 1; case 1: 2; default: 0 } }
}
public final class CTTextTab: @unchecked Sendable {
    let alignment: CTTextAlignment, location: Double, options: CFDictionary?
    init(_ a: CTTextAlignment, _ l: Double, _ o: CFDictionary?) { (alignment, location, options) = (a, l, o) }
}
public func CTTextTabCreate(_ a: CTTextAlignment, _ location: Double, _ options: CFDictionary?) -> CTTextTab { CTTextTab(a, location, options) }
public func CTTextTabGetAlignment(_ t: CTTextTab) -> CTTextAlignment { t.alignment }
public func CTTextTabGetLocation(_ t: CTTextTab) -> Double { t.location }
public func CTTextTabGetOptions(_ t: CTTextTab) -> CFDictionary? { t.options }

// MARK: Lines

extension CTLine {
    /// The pen before each unit of its text, as if all were read from the left, and after the last one.
    fileprivate var pens: [CGFloat] {
        var wide = [CGFloat](repeating: 0, count: text.length + 1)
        for r in runs { for (k, i) in r.indices.enumerated() where i < text.length { wide[i] += r.advances[k] } }
        var pen: CGFloat = 0
        return wide.map { w in defer { pen += w }; return pen }
    }
    /// The line without the blanks at its end is as wide as this less than the whole.
    var tail: CGFloat {
        if let blanks { return blanks }
        let u = Array(text.string.utf16), n = u.count - u.reversed().prefix { LineEnds.isBlank($0) }.count, p = pens
        return n < u.count ? p[u.count] - p[n] : 0
    }
    /// How high it stands in a frame.
    var high: CGFloat { runs.map(\.high).max() ?? 0 }
    /// How high it stands over its foot, how far it goes below, and what is left free under that.
    var heights: (up: CGFloat, down: CGFloat, lead: CGFloat) { let all = runs.map(\.heights); return (all.map(\.up).max() ?? 0, all.map(\.down).max() ?? 0, all.map(\.lead).max() ?? 0) }
    /// Where the letter of a unit begins and where it ends, in the way that it is read. Nil for a unit that only goes on with a letter.
    fileprivate func edges(_ i: Int) -> (begins: CGFloat, ends: CGFloat)? {
        for r in runs where i >= r.start {
            guard let k = r.indices.firstIndex(of: i) else { continue }
            var (low, high) = (r.places[k], r.places[k] + r.advances[k]), m = k + 1
            while m < r.indices.count, r.indices[m] == i { (low, high) = (min(low, r.places[m]), max(high, r.places[m] + r.advances[m])); m += 1 }
            return r.isLeftward ? (high, low) : (low, high)
        }
        return nil
    }
    private func begins(after i: Int) -> Int { var k = i + 1; while k < text.length, edges(k) == nil { k += 1 }; return k }
    /// The places of the caret before a unit. There are two where the letters before it go another way than those after it: the end of the
    /// former and the beginning of the latter, or the other way round in a line that goes to the left.
    func carets(_ i: Int) -> (CGFloat, CGFloat) {
        guard i > 0 else { let x = edges(0)?.begins ?? 0; return (x, x) }
        let n = text.length, own = i < n ? edges(i) : nil
        // Inside of a letter of several units it is before the next letter.
        if i < n, own == nil { let next = begins(after: i), x = next < n ? edges(next)?.begins ?? 0 : 0; return (x, x) }
        var b = i - 1
        while b > 0, edges(b) == nil { b -= 1 }
        if let x = between(b, i) { return (x, x) }
        // After the last letter a line goes on beside the stretch that this is in.
        let end = runs.first { $0.start <= b && $0.indices.contains(b) }.map { r in isLeftward ? r.places.first ?? 0 : r.places.indices.last.map { r.places[$0] + r.advances[$0] } ?? 0 }
        let after = own?.begins ?? end ?? 0, before = edges(b)?.ends ?? after
        return isLeftward ? (after, before) : (before, after)
    }
    /// Lam and alef are written as one, with a place for the caret in the middle.
    private func between(_ b: Int, _ i: Int) -> CGFloat? {
        guard b == i - 1, i < text.length, let one = edges(b), let own = edges(i), own.begins == own.ends, one.begins != one.ends, Arabic.isAlef((text.string as NSString).character(at: i)) else { return nil }
        return (one.begins + one.ends) / 2
    }
    /// The unit that a finger at a place means: the letter that is there or, past its middle, the next one.
    fileprivate func unit(at x: CGFloat) -> Int {
        guard x >= 0 else { return isLeftward ? text.length : 0 }
        for r in runs { for (k, i) in r.indices.enumerated() where r.advances[k] > 0 && x >= r.places[k] && x < r.places[k] + r.advances[k] {
            if r.isLeftward, let mid = between(i, i + 1) { let part = r.advances[k] / 4; return x < mid - part ? begins(after: i + 1) : x < mid + part ? i + 1 : i }
            return (x < r.places[k] + r.advances[k] / 2) == r.isLeftward ? begins(after: i) : i
        } }
        return isLeftward ? 0 : text.length
    }
}
public func CTLineGetStringRange(_ l: CTLine) -> CFRange { CFRange(location: l.from, length: l.stands ?? l.text.length) }
public func CTLineGetGlyphCount(_ l: CTLine) -> Int { l.runs.reduce(0) { $0 + $1.glyphs.count } }
public func CTLineGetTrailingWhitespaceWidth(_ l: CTLine) -> Double { Double(l.tail) }
public func CTLineGetPenOffsetForFlush(_ l: CTLine, _ factor: CGFloat, _ width: Double) -> Double { max(0, (width - Double(l.width - l.tail)) * Double(max(0, min(1, factor)))) }
public func CTLineGetOffsetForStringIndex(_ l: CTLine, _ i: Int, _ second: UnsafeMutablePointer<CGFloat>?) -> CGFloat { let (x, other) = l.carets(max(0, min(l.text.length, i - l.from))); second?.pointee = other; return x }
public func CTLineGetStringIndexForPosition(_ l: CTLine, _ p: CGPoint) -> Int {
    l.runs.isEmpty ? l.from : l.from + l.unit(at: p.x)
}
public func CTLineEnumerateCaretOffsets(_ l: CTLine, _ body: (Double, CFIndex, Bool, UnsafeMutablePointer<Bool>) -> Void) {
    var stop = false
    for i in 0..<l.text.length where !stop {
        guard let one = l.edges(i) else { continue }
        body(Double(one.begins), l.from + i, true, &stop)
        if !stop { body(Double(one.ends), l.from + i, false, &stop) }
    }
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
/// A line no wider than that: it is the same one if it was, and nothing if not even the token fits. Without a token nothing stands for what is missing.
public func CTLineCreateTruncatedLine(_ l: CTLine, _ width: Double, _ kind: CTLineTruncationType, _ token: CTLine?) -> CTLine? {
    if Double(l.width - l.tail) <= width { return l }
    let room = CGFloat(width) - (token?.width ?? 0)
    guard room >= 0 else { return nil }
    let n = l.text.length, whole = l.text.string as NSString, u = Array(l.text.string.utf16), pens = l.pens
    // As much from each end as fits into its share of the room, no letter cut, and no blanks beside what stands for the rest.
    var head = 0, end = n
    if kind != .start {
        let most = kind == .middle ? room / 2 : room
        while head < n, pens[NSMaxRange(whole.rangeOfComposedCharacterSequence(at: head))] <= most + 1e-6 { head = NSMaxRange(whole.rangeOfComposedCharacterSequence(at: head)) }
        while head > 0, LineEnds.isBlank(u[head - 1]) { head -= 1 }
    }
    if kind != .end {
        let most = kind == .middle ? room / 2 : room
        while end > head, pens[n] - pens[whole.rangeOfComposedCharacterSequence(at: end - 1).location] <= most + 1e-6 { end = whole.rangeOfComposedCharacterSequence(at: end - 1).location }
        while end < n, LineEnds.isBlank(u[end]) { end += 1 }
    }
    // The letters stay where they stood beside each other; the token is a part of its own, whose letters are counted on from where it stands.
    let dots = (token?.runs ?? []).map { let one = $0.part({ _ in true }, by: head); one.covers = end - head; return one }
    var parts = [l.runs.map { $0.part { $0 < head } }, dots, l.runs.map { $0.part { $0 >= end } }]
    if let ways = l.ways, head < end, end <= n {
        var kept: [(runs: [CTRun], level: UInt8)] = []
        let runs = l.runs.sorted { $0.start < $1.start }
        for run in runs { kept.append(([run.part { $0 < head }], ways.levels[run.start])) }
        kept.append((dots, ways.dots(for: head..<end, of: 0..<n)))
        for run in runs { kept.append(([run.part { $0 >= end }], ways.levels[run.start])) }
        kept.removeAll { $0.runs.allSatisfy(\.glyphs.isEmpty) }
        parts = Ways.order(kept.map(\.level)).map { kept[$0].runs }
    }
    let out = CTLine(l.text, parts)
    (out.from, out.stands, out.blanks) = (l.from, (l.stands ?? n) - (token == nil && kind != .start ? 1 : 0), kind == .end ? token?.tail ?? 0 : l.tail)
    return out
}
/// How a line is filled to a width, as Core Text does it. Blanks get room first, up to half the size of their font each, or give up to 88/2048 of it;
/// what is left goes to the letters, 296/2048 on each side of one, and to those sides of blanks that touch a letter or a blank; the rest to the blanks alone.
public enum Spread {
    /// Letters that are joined get no room between them, and ideographs give none.
    public enum Kind { case blank, letter, joined, ideograph }
    /// The room after each of the glyphs, which are given as they are seen from the left.
    public static func rooms(_ cells: [(kind: Kind, size: CGFloat)], _ gap: CGFloat) -> [CGFloat] {
        var out = [CGFloat](repeating: 0, count: cells.count), blanks = out, letters = out
        guard cells.count > 1 else { return out }
        let parts = cells.map { $0.kind == .letter || $0.kind == .ideograph && gap > 0 }, isJoined = cells.map { $0.kind == .joined }
        // No room goes between a letter and a blank after it: it is all on the blank's other side.
        for i in 0..<cells.count - 1 {
            let (c, next) = (cells[i], cells[i + 1])
            if c.kind == .blank { blanks[i] += c.size } else if parts[i], next.kind != .blank, !isJoined[i + 1] { letters[i] += c.size }
            if next.kind == .blank { if c.kind == .blank { blanks[i] += next.size } } else if parts[i + 1], !isJoined[i] { letters[i] += next.size }
        }
        var left = gap
        func share(_ of: [CGFloat], _ most: CGFloat) {
            let all = of.reduce(0, +)
            guard all > 0 else { return }
            let each = max(-most, min(most, left / all))
            for i in out.indices { out[i] += of[i] * each }
            left -= all * each
        }
        let hasBlanks = blanks.contains { $0 > 0 }
        share(blanks, gap > 0 ? 0.5 : 88 / 2048)
        share(letters, !hasBlanks ? .infinity : gap > 0 ? 296 / 2048 : 88 / 2048)
        share(blanks, .infinity)
        return out
    }
    public static func kind(_ c: UInt16) -> Kind {
        switch c {
        case 0x20, 0xA0, 0x2000...0x200A, 0x202F, 0x205F, 0x3000: .blank
        case 0x600...0x6FF, 0x700...0x77F, 0x840...0x8FF, 0xFB50...0xFDFF, 0xFE70...0xFEFC: .joined
        case 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF: .ideograph
        default: .letter
        }
    }
}
extension CTLine {
    /// The blanks at the end lie outside the width and lose their own; what stands before a tab stays.
    fileprivate func fill(_ gap: CGFloat) {
        let u = Array(text.string.utf16), end = u.count - u.reversed().prefix { LineEnds.isBlank($0) }.count, start = (u[..<end].lastIndex(of: 9) ?? -1) + 1
        // A mark on a letter goes with it.
        var cells: [(kind: Spread.Kind, size: CGFloat)] = [], rooms: [Int: CGFloat] = [:], ends: [Int] = [], k = 0
        for r in runs { for g in r.glyphs.indices { let i = r.indices[g]; if i >= start, i < end, r.advances[g] != 0 { cells.append((r.words[g] != nil ? .joined : Spread.kind(r.texts[g].utf16.first ?? u[i]), r.font.size)); ends.append(k) }; k += 1 } }
        for (i, room) in Spread.rooms(cells, gap).enumerated() { rooms[ends[i]] = room }
        var moved: CGFloat = 0
        k = 0
        for r in runs {
            for g in r.glyphs.indices {
                r.places[g] += moved
                if r.indices[g] >= end { moved -= r.advances[g]; r.advances[g] = 0 } else if let room = rooms[k] { moved += room; r.advances[g] += room }
                k += 1
            }
        }
        width += moved
        blanks = 0
    }
}
/// A line as wide as that. One that is wider is pressed together, if all of it is asked for; else it is none.
public func CTLineCreateJustifiedLine(_ l: CTLine, _ factor: CGFloat, _ width: Double) -> CTLine? {
    let part = max(0, min(1, factor)), gap = CGFloat(width) - (l.width - l.tail)
    if gap < 0, part < 1 { return nil }
    if part == 0 { return l }
    let out = CTLine(l.text, [l.runs.map { $0.part { _ in true } }])
    (out.from, out.stands) = (l.from, l.stands)
    out.fill(gap * part)
    return out
}
public func CTRunGetStringRange(_ r: CTRun) -> CFRange { let a = r.indices.min() ?? r.start; if let n = r.covers { return CFRange(location: a, length: n) }; return CFRange(location: a, length: (r.indices.max() ?? a - 1) + 1 - a) }
public func CTRunGetTypographicBounds(_ r: CTRun, _ range: CFRange, _ a: UnsafeMutablePointer<CGFloat>?, _ d: UnsafeMutablePointer<CGFloat>?, _ g: UnsafeMutablePointer<CGFloat>?) -> Double {
    let (up, down, lead) = r.heights
    a?.pointee = up
    d?.pointee = down
    g?.pointee = lead
    let end = range.length == 0 ? r.glyphs.count : range.location + range.length
    return Double(r.advances[range.location..<end].reduce(0, +))
}

/// Apple's may be nil as well: who asks for these has to copy then.
public func CTRunGetGlyphsPtr(_ r: CTRun) -> UnsafePointer<CGGlyph>? { nil }
public func CTRunGetPositionsPtr(_ r: CTRun) -> UnsafePointer<CGPoint>? { nil }
public func CTRunGetAdvancesPtr(_ r: CTRun) -> UnsafePointer<CGSize>? { nil }
public func CTRunGetStringIndicesPtr(_ r: CTRun) -> UnsafePointer<CFIndex>? { nil }
public func CTRunGetTextMatrix(_ r: CTRun) -> CGAffineTransform { r.font.matrix }

// MARK: Frames

public final class CTFramesetter: @unchecked Sendable { let setter: CTTypesetter; init(_ t: NSAttributedString) { setter = CTTypesetter(t) } }
/// Lines in a shape. Where each begins counts from the corner at the left and the bottom of the shape's box, y up.
public final class CTFrame: @unchecked Sendable {
    let path: CGPath, asked: CFRange, lines: [CTLine], origins: [CGPoint], seen: Int, used: CGSize
    init(_ t: CTTypesetter, _ from: Int, _ length: Int, _ path: CGPath) {
        let box = path.boundingBoxOfPath, n = t.text.length, end = length == 0 ? n : min(n, from + length), units = t.units, shape = path.isRect(nil) ? nil : path.flat(pieces: 8)
        var at = from, y: CGFloat = 0, lines: [CTLine] = [], origins: [CGPoint] = [], wide: CGFloat = 0, foot: CGFloat = 0, fresh = true, tall: (up: CGFloat, down: CGFloat)?
        while at < end {
            let look = (t.text.attribute(NSAttributedString.Key(rawValue: kCTParagraphStyleAttributeName as String), at: at, effectiveRange: nil) as? any ParagraphSaying)?.look ?? ParagraphLook()
            // In a shape a line has the room that is free over all of its height, which is known from its letters: those of the first try are the line's first.
            let high = tall ?? { let one = t.line(at, 1); return Self.height(one, look) }(), before = fresh && at > from ? look.before : 0
            var span = (left: CGFloat.zero, right: box.width)
            if let shape {
                guard box.height - y - before - high.up - high.down >= -1e-6 else { break }
                let all = Self.free(shape, box.maxY - y - before - high.up - high.down, box.maxY - y - before)
                if all.count > 1 { unready("lines of CoreText in a shape with a hole") as Void }
                guard let one = all.first else { y += high.up + high.down; tall = nil; continue }
                span = (one.0 - box.minX, one.1 - box.minX)
            }
            let indent = fresh ? look.first : look.head, room = (look.tail > 0 ? min(look.tail, span.right - span.left) : span.right - span.left + look.tail) - indent
            let count = min(end - at, look.wrap == .byWordWrapping || look.wrap == .byCharWrapping ? t.letters(at, Double(room), byLetter: look.wrap == .byCharWrapping) : t.letters(at, .infinity, byLetter: false))
            guard count > 0 else { break }
            var line = t.line(at, count)
            let (up, down, lead, hang) = Self.heights(line, look)
            if shape != nil {
                // Not even a letter has room here.
                if line.width - line.tail > room + 1e-6, count == 1 { y += high.up + high.down; tall = nil; continue }
                if up > high.up || down > high.down { tall = (max(up, high.up), max(down, high.down)); continue }
                tall = nil
            }
            y += before
            if line.width - line.tail > room, look.wrap.rawValue > 2 {
                let dots = CTLine(NSAttributedString(string: "\u{2026}", attributes: t.text.attributes(at: look.wrap == .byTruncatingHead ? at : at + count - 1, effectiveRange: nil)))
                line = CTLineCreateTruncatedLine(line, Double(room), look.wrap == .byTruncatingHead ? .start : look.wrap == .byTruncatingTail ? .end : .middle, dots) ?? line
            }
            // A line is seen as long as the letters hang into the shape with all that they have.
            guard y + up + hang <= box.height + 1e-6 else { break }
            let last = LineEnds.ends(units[at + count - 1]) || at + count == n, free = room - (line.width - line.tail)
            if look.alignment == .justified, !last, free > 0 { line = CTLineCreateJustifiedLine(line, 1, Double(room)) ?? line }
            let toRight = look.alignment == .right || look.alignment == .natural && (look.isLeftward || line.runs.first.map { $0.isLeftward } == true && line.runs.allSatisfy { $0.isLeftward })
            let x = span.left + indent + (toRight ? max(0, free) : look.alignment == .center ? max(0, free) / 2 : 0)
            lines.append(line)
            origins.append(CGPoint(x: x, y: box.height - y - up))
            wide = max(wide, indent + line.width - line.tail + max(0, -look.tail))
            foot = y + up + hang
            y += up + down + lead + look.spacing
            at += count
            fresh = LineEnds.ends(units[at - 1])
            if fresh { y += look.after }
        }
        (self.path, asked, self.lines, self.origins, seen, used) = (path, CFRange(location: from, length: end - from), lines, origins, at - from, CGSize(width: wide, height: (foot - 1e-6).rounded(.up)))
    }
    private static func height(_ l: CTLine, _ look: ParagraphLook) -> (up: CGFloat, down: CGFloat) { let h = heights(l, look); return (h.up, h.down) }
    /// A line's parts over and under its foot in whole points, the room after it, and how far its letters hang down.
    private static func heights(_ l: CTLine, _ look: ParagraphLook) -> (up: CGFloat, down: CGFloat, lead: CGFloat, hang: CGFloat) {
        let low = l.heights.down, lead = l.heights.lead.rounded()
        var up = l.high.rounded(), down = low.rounded(), hang = low
        if look.multiple > 0 { up += (up + down + lead) * (look.multiple - 1) }
        // What is missing or too much goes to both sides alike.
        let high = up + down + lead, set = look.least > high ? look.least : look.most > 0 && look.most < high ? look.most : high
        if set != high { up = (up + (set - high) / 2).rounded(.down); down = set - lead - up; hang = down }
        return (up, down, lead, hang)
    }
    /// Where a shape is open from `low` to `top`, from the left.
    private static func free(_ shape: [[CGPoint]], _ low: CGFloat, _ top: CGFloat) -> [(CGFloat, CGFloat)] {
        var shut: [(CGFloat, CGFloat)] = [], cuts: [CGFloat] = []
        let middle = (low + top) / 2
        for ring in shape where ring.count > 2 {
            for (i, a) in ring.enumerated() {
                let b = ring[(i + 1) % ring.count]
                if (a.y > middle) != (b.y > middle) { cuts.append(a.x + (b.x - a.x) * (middle - a.y) / (b.y - a.y)) }
                let (p, q) = a.y < b.y ? (a, b) : (b, a)
                guard q.y > low + 1e-6, p.y < top - 1e-6 else { continue }
                func x(_ y: CGFloat) -> CGFloat { q.y == p.y ? p.x : p.x + (q.x - p.x) * (y - p.y) / (q.y - p.y) }
                let s = x(max(low, p.y)), e = q.y == p.y ? q.x : x(min(top, q.y))
                shut.append((min(s, e), max(s, e)))
            }
        }
        shut.sort { $0.0 < $1.0 }
        cuts.sort()
        var out: [(CGFloat, CGFloat)] = [], edge = shut.first?.1 ?? 0
        for s in shut {
            // It is inside where an odd number of edges lies to the left.
            if s.0 > edge + 1e-6, cuts.filter({ $0 < (edge + s.0) / 2 }).count % 2 == 1 { out.append((edge, s.0)) }
            edge = max(edge, s.1)
        }
        return out
    }
}
public func CTFramesetterCreateWithAttributedString(_ s: NSAttributedString) -> CTFramesetter { CTFramesetter(s) }
public func CTFramesetterCreateWithTypesetter(_ t: CTTypesetter) -> CTFramesetter { CTFramesetter(t.text) }
public func CTFramesetterGetTypesetter(_ f: CTFramesetter) -> CTTypesetter { f.setter }
public func CTFramesetterCreateFrame(_ f: CTFramesetter, _ range: CFRange, _ path: CGPath, _ attributes: CFDictionary?) -> CTFrame {
    if let a = attributes, a.count > 0, let key = a.allKeys.first(where: { ($0 as? String) != "CTFramePathFillRule" }) { unready("lines of CoreText with \(key)") as Void }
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
