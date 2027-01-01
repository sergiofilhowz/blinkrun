import CoreGraphics

// The lines of a text: where each one breaks, how long it is and where it sits.

@_spi(Modules) public nonisolated struct TextLines: @unchecked Sendable {
    /// Letters one after the other that are written alike. `room` is what a picture among the letters takes.
    public struct Run {
        public var count: Int, font: CTFont, kern: CGFloat = 0, lift: CGFloat = 0, room: CGRect?
        public init(count: Int, font: CTFont, kern: CGFloat = 0, lift: CGFloat = 0, room: CGRect? = nil) { (self.count, self.font, self.kern, self.lift, self.room) = (count, font, kern, lift, room) }
    }
    public struct Line { public var range: Range<Int>, x: CGFloat = 0, top: CGFloat, height: CGFloat, ascent: CGFloat, descent: CGFloat, width: CGFloat, below: CGFloat; public var baseline: CGFloat { top + height - below } }
    /// How high a text says that its lines are, whatever its fonts do: so many points, or so many times the size of the letters and so much more.
    public enum Pitch { case exact(CGFloat), sizes(CGFloat, more: CGFloat) }
    public struct Way {
        public var width = CGFloat.infinity, lines = 0, spacing: CGFloat = 0, multiple: CGFloat = 0, least: CGFloat = 0, most: CGFloat = 0, first: CGFloat = 0, head: CGFloat = 0, tail: CGFloat = 0, before: CGFloat = 0, after: CGFloat = 0, byLetter = false, alignment = NSTextAlignment.natural, pitch: Pitch?
        public init() {}
        public init(_ p: NSParagraphStyle?) {
            guard let p else { return }
            (spacing, multiple, least, most, first, head, tail, before, after, alignment) = (p.lineSpacing, p.lineHeightMultiple, p.minimumLineHeight, p.maximumLineHeight, p.firstLineHeadIndent, p.headIndent, p.tailIndent, p.paragraphSpacingBefore, p.paragraphSpacing, p.alignment)
            byLetter = p.lineBreakMode == .byCharWrapping
        }
    }
    public private(set) var lines: [Line] = [], truncated = false, size = CGSize.zero
    /// How wide it is with the spaces that lines were broken at.
    public private(set) var wide: CGFloat = 0
    /// Where each UTF-16 unit starts, from the start of its line; and one more, for the end.
    public private(set) var pens: [CGFloat] = []
    public private(set) var advances: [CGFloat]

    public init(_ units: [UInt16], _ runs: [Run], _ way: Way, hidden: [Bool]? = nil) {
        advances = Self.advances(units, runs)
        if let hidden { for i in units.indices where hidden[i] { advances[i] = 0 } }
        pens = [CGFloat](repeating: 0, count: units.count + 1)
        var fonts: [(end: Int, ascent: CGFloat, descent: CGFloat, leading: CGFloat, size: CGFloat)] = [], end = 0
        for r in runs { end += r.count; fonts.append((end, max(r.font.ascentOfFile + r.lift, r.room.map { $0.maxY } ?? 0), max(r.font.descentOfFile - r.lift, r.room.map { -$0.minY } ?? 0), r.font.leadingOfFile, r.font.size)) }
        var at = 0, top: CGFloat = 0, gap: CGFloat = 0, widest: CGFloat = 0, run = 0, fresh = true
        func close(_ from: Int, _ to: Int, _ width: CGFloat, _ indent: CGFloat, last: Bool) {
            var blank = to, more = width
            if !last { while blank > from, units[blank - 1] == 0x20 { blank -= 1; more += advances[blank] } }
            wide = max(wide, min(way.width, indent + more))
            while run < fonts.count - 1, fonts[run].end <= from { run += 1 }
            var (up, down, lead, size): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0), i = run
            while i < fonts.count { up = max(up, fonts[i].ascent); down = max(down, fonts[i].descent); lead = max(lead, fonts[i].leading); size = max(size, fonts[i].size); if fonts[i].end >= to { break }; i += 1 }
            var h = up + down, below = down
            if way.multiple > 0 { h *= way.multiple }
            if way.least > 0 { h = max(h, way.least) }
            if way.most > 0 { h = min(h, way.most) }
            // The letters stand as far from the top as they would, and what is under them gets smaller or larger.
            if let pitch = way.pitch {
                switch pitch { case .exact(let p): h = p; case .sizes(let k, let more): h = k * size + more }
                (below, lead) = (h - up, 0)
            }
            if fresh, from > 0 { top += way.before }
            lines.append(Line(range: from..<to, x: indent, top: top, height: h, ascent: up, descent: down, width: width, below: below))
            // What a paragraph says is between its lines takes the place of what the font does.
            gap = max(lead, way.spacing) + (last ? way.after : 0)
            top += h + gap
            widest = max(widest, indent + width)
        }
        let n = units.count
        while true {
            // One line: as many letters as fit, back to the last place where it may break.
            let indent = fresh ? way.first : way.head, room = (way.tail <= 0 ? way.width + way.tail : min(way.tail, way.width)) - indent + 0.001
            var pen: CGFloat = 0, i = at, seen: CGFloat = 0, spot = -1, spotWidth: CGFloat = 0, ended = false, wrapped = false
            while i < n {
                let c = units[i]
                pens[i] = pen
                if c == 10 || c == 0x2029 || c == 13 || c == 0x2028 { ended = true; break }
                if c == 9 { pen = (pen / 28 + 1).rounded(.down) * 28; i += 1; spot = i; spotWidth = seen; continue }
                pen += advances[i]
                let blank = c == 0x20
                if !blank {
                    if pen > room, i > at { wrapped = true; break }
                    seen = pen
                }
                i += 1
                if !way.byLetter, i < n, Self.breaks(units, i) { spot = i; spotWidth = seen }
            }
            pens[i] = pen
            if way.lines > 0, lines.count == way.lines - 1, wrapped || (ended && i + 1 < n) {
                // The last line there is room for: what is left out ends in "…".
                truncated = true
                let font = runs.last?.font, dots = font?.advance(0x2026) ?? 0
                var w = wrapped ? pen - advances[i] : seen, to = i
                while wrapped, to > at, w + dots > room { to -= 1; w -= advances[to] }
                close(at, n, min(room, w + dots), indent, last: true)
                break
            }
            if wrapped {
                if spot > at { close(at, spot, spotWidth, indent, last: false); at = spot }
                else { while i < n, i > at, advances[i] == 0 { i -= 1 }; i = max(i, at + 1); close(at, i, seen, indent, last: false); at = i }
                fresh = false
                continue
            }
            if ended { let two = units[i] == 13 && i + 1 < n && units[i + 1] == 10; close(at, i + (two ? 2 : 1), seen, indent, last: true); at = i + (two ? 2 : 1); fresh = true; if at < n { continue }; close(at, at, 0, way.first, last: true); break }
            close(at, n, seen, indent, last: true)
            break
        }
        size = CGSize(width: widest, height: max(0, top - gap))
        let whole = way.width.isFinite ? way.width : widest
        if way.alignment == .center || way.alignment == .right { for i in lines.indices { lines[i].x += (whole - lines[i].x - lines[i].width) / (way.alignment == .center ? 2 : 1) } }
    }

    /// The same lines, each put in a width: 0 at its start, 0.5 in the middle, 1 at its end.
    public func aligned(_ width: CGFloat, _ at: CGFloat) -> Self { var l = self; if at > 0 { for i in l.lines.indices { l.lines[i].x = (width - l.lines[i].width) * at } }; return l }
    fileprivate func lean(to end: Int) -> Self {
        var l = self
        (l.pens, l.advances) = ([], [])
        if truncated, let last = l.lines.last { l.lines[l.lines.count - 1].range = last.range.lowerBound..<end }
        return l
    }
    /// Whether a line may end before the unit at `i`.
    static func breaks(_ u: [UInt16], _ i: Int) -> Bool {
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

    static func advances(_ given: [UInt16], _ runs: [Run]) -> [CGFloat] {
        var units = given, out = [CGFloat](repeating: 0, count: units.count), at = 0, after = false, flag = false
        for run in runs {
            let end = min(units.count, at + run.count), kerned = run.room == nil
            if kerned { units = run.font.composed(units, at..<end) }
            let joined = run.room == nil ? run.font.joined(units[at..<end], spaced: run.kern != 0) : []
            var last: Int?
            while at < end {
                let c = units[at]
                if let room = run.room { out[at] = room.width; at += 1; continue }
                if c == CTFont.taken { at += 1; continue }
                if c & 0xFC00 == 0xD800, at + 1 < units.count, units[at + 1] & 0xFC00 == 0xDC00 {
                    let letter = 0x10000 + (UInt32(c & 0x3FF) << 10 | UInt32(units[at + 1] & 0x3FF)), pair = (0x1F1E6...0x1F1FF).contains(letter)
                    out[at] = after || pair && flag ? 0 : run.font.advance(letter) + run.kern
                    flag = pair && !flag; after = false; at += 2; last = nil
                    continue
                }
                let w = run.font.advance(UInt32(c), then: at + 1 < units.count ? UInt32(units[at + 1]) : 0)
                out[at] = after ? 0 : w == 0 ? 0 : w + run.kern
                if kerned, let last { out[last] += run.font.kern(UInt32(units[last]), UInt32(c)) }
                last = at
                after = c == 0x200D; flag = false; at += 1
            }
            for j in joined { for (i, w) in zip(j.range, j.advances) { out[i] = w == 0 ? 0 : w + run.kern } }
        }
        return out
    }
}

/// How high SwiftUI says that lines are, among what letters say of themselves.
@_spi(Modules) public final class HeldPitch: @unchecked Sendable { let pitch: TextLines.Pitch; public init(_ p: TextLines.Pitch) { pitch = p } }
extension NSAttributedString.Key { @_spi(Modules) public static let pitch = NSAttributedString.Key("BlinkrunPitch") }

extension NSAttributedString {
    /// Its lines, for who only wants to know how large they are: where each letter is isn't kept, and of a long text no more is measured than
    /// the lines it may have can hold.
    @_spi(Modules) @MainActor public func measured(width: CGFloat, atMost: Int, font usual: CTFont) -> TextLines {
        var many = atMost > 0 && width.isFinite ? 4096 * min(atMost, length) : length
        while many < length {
            let l = attributedSubstring(from: NSRange(location: 0, length: many)).lines(width: width, atMost: atMost, font: usual)
            if l.truncated { return l.lean(to: length) }
            many *= 4
        }
        return lines(width: width, atMost: atMost, font: usual).lean(to: length)
    }
    /// The lines of this text in a width, by what its letters say of themselves.
    @_spi(Modules) @MainActor public func lines(width: CGFloat = .infinity, atMost: Int = 0, font usual: CTFont = .systemFont(ofSize: 12), hidden: [Bool]? = nil) -> TextLines {
        let units = Array(string.utf16)
        var runs: [TextLines.Run] = [], at = 0, way = TextLines.Way(units.isEmpty ? nil : attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        while at < units.count {
            var r = NSRange()
            let a = attributes(at: at, effectiveRange: &r), end = max(at + 1, min(units.count, NSMaxRange(r)))
            let room = (a[.attachment] as? NSTextAttachment).map { $0.attachmentBounds(for: nil, proposedLineFragment: CGRect(x: 0, y: 0, width: width.isFinite ? width : 1e7, height: 0), glyphPosition: .zero, characterIndex: at) }
            runs.append(.init(count: end - at, font: a[.font] as? CTFont ?? usual, kern: CGFloat(number(a[.tracking]) ?? number(a[.kern]) ?? 0), lift: CGFloat(number(a[.baselineOffset]) ?? 0), room: room))
            at = end
        }
        if runs.isEmpty { runs = [.init(count: 0, font: usual)] }
        (way.width, way.lines) = (width, atMost)
        way.pitch = units.isEmpty ? nil : (attribute(.pitch, at: 0, effectiveRange: nil) as? HeldPitch)?.pitch
        return TextLines(units, runs, way, hidden: hidden)
    }
}
