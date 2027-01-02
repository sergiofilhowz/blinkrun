import CoreGraphics
import QuartzCore

// How views, pictures and words look.

// MARK: Words

/// What letters are filled with when that isn't one colour: a gradient, a picture.
@_spi(Modules) public final class HeldInk: @unchecked Sendable {
    public let make: (CGRect) -> Ink
    /// It spans what its letters cover on all lines, and not all the room that they have, nor what letters with another ink do: whether those with an ink of their own are asked for now, or those without one.
    @MainActor fileprivate static var counts: Bool?
    @MainActor static var room: CGRect { if let found { return found }; let r = find(); found = r; return r }
    @MainActor private static var found: CGRect?, find: () -> CGRect = { .zero }
    @MainActor static func spans(_ f: @escaping () -> CGRect) { (found, find) = (nil, f) }
    /// How the letters are laid down when they have been written with it, if not plainly: shadows, and a share of them.
    let filters: [ListFilter], share: CGFloat, blend: CGBlendMode
    public init(filters: [ListFilter] = [], share: CGFloat = 1, blend: CGBlendMode = .normal, _ make: @escaping (CGRect) -> Ink) { (self.filters, self.share, self.blend, self.make) = (filters, share, blend, make) }
    var isLayer: Bool { !filters.isEmpty || share < 1 || blend != .normal }
}
extension NSAttributedString {
    /// With the first of its colours wherever words have a gradient of their own: a canvas draws them so.
    @_spi(Modules) public var inOneColour: NSAttributedString {
        var out: NSMutableAttributedString?
        enumerateAttribute(.heldInk, in: NSRange(location: 0, length: length)) { v, r, _ in
            guard let h = v as? HeldInk else { return }
            let first: CGColor? = switch h.make(CGRect(x: 0, y: 0, width: 1, height: 1)) { case .linear(let all, _, _, _, _, _): all.first?.color; case .radial(let all, _, _, _, _, _, _, _): all.first?.color; case .angular(let all, _, _, _): all.first?.color; default: nil }
            guard let first else { return }
            if out == nil { out = NSMutableAttributedString(attributedString: self) }
            out!.addAttribute(.heldInk, value: HeldInk(filters: h.filters, share: h.share, blend: h.blend) { _ in .color(first) }, range: r)
        }
        return out ?? self
    }
}
extension NSAttributedString.Key { static let ruby = NSAttributedString.Key(kCTRubyAnnotationAttributeName as String) }
extension NSAttributedString.Key { @_spi(Modules) public static let heldInk = NSAttributedString.Key("BlinkrunInk"), dots = NSAttributedString.Key("BlinkrunDots") }

extension NSAttributedString {
    /// Writes laid out lines, whose top left corner is at `p`.
    /// Letters stand on whole px, `scale` of them a point (the screen's, if nobody says), or where `foot` puts them: with `apart` a line is no nearer to the first one than it should be.
    @_spi(Modules) @MainActor public func write(_ t: TextLines, at p: CGPoint, font usual: UIFont, color: CGColor, tint: CGColor? = nil, into list: DisplayList) { write(t, at: p, font: usual, ink: .color(color), tint: tint, into: list) }
    @_spi(Modules) @MainActor public func write(_ t: TextLines, at p: CGPoint, font usual: UIFont, ink color: Ink, tint: CGColor? = nil, apart: Bool = false, scale: CGFloat? = nil, foot: ((CGFloat) -> CGFloat)? = nil, into list: DisplayList) {
        guard length > 0 else { return }
        let units = Array(string.utf16)
        if list.inked == nil { HeldInk.spans { self.inked(t, at: p, font: usual, held: true, apart: apart, scale: scale) } }
        if let c = t.column { list.save(); list.clip(.rect(CGRect(x: p.x, y: p.y - t.size.height, width: c, height: 3 * t.size.height))) }
        for (n, line) in t.lines.enumerated() where !line.range.isEmpty {
            let k = scale ?? max(1, UITraitCollection.current.displayScale), x = p.x + line.x, top = apart ? (line.top * k - 0.01).rounded(.up) / k : line.top, low = p.y + line.baseline - line.top + top, y = foot?(low) ?? (low * k).rounded() / k
            mark(t, line, CGPoint(x: x, y: y), usual, color, into: list)
            if line.gone != nil { cut(t, line, CGPoint(x: x, y: y), usual, color, tint, into: list); continue }
            write(units, line.range, t, end: line.width, x, y, usual, color, tint, line, into: list)
        }
        if t.column != nil { list.restore() }
    }
    /// What of a room laid out lines cover: as far as their letters have ink and a point around that, to whole px. All of it if they have none.
    @_spi(Modules) @MainActor public func inked(_ t: TextLines, at p: CGPoint, font usual: UIFont, held: Bool = false, apart: Bool = false, scale: CGFloat? = nil) -> CGRect {
        HeldInk.counts = held
        defer { HeldInk.counts = nil }
        let k = scale ?? max(1, UITraitCollection.current.displayScale)
        guard let r = covered(t, at: p, font: usual, apart: apart, scale: scale) else { return CGRect(origin: p, size: t.size) }
        let x = ((r.minX - 1) * k).rounded(.down) / k, y = ((r.minY - 1) * k).rounded(.down) / k
        return CGRect(x: x, y: y, width: ((r.maxX + 1) * k).rounded(.up) / k - x, height: ((r.maxY + 1) * k).rounded(.up) / k - y)
    }
    /// What the letters themselves cover, if anything
    @_spi(Modules) @MainActor public func covered(_ t: TextLines, at p: CGPoint, font usual: UIFont, apart: Bool = true, scale: CGFloat? = nil) -> CGRect? {
        let list = DisplayList()
        list.inked = .null
        write(t, at: p, font: usual, ink: .color(.black), apart: apart, scale: scale, into: list)
        return list.inked.flatMap { $0.isNull ? nil : $0 }
    }
    /// What stands before an item of a list, which looks as its first letter does.
    @MainActor func mark(_ t: TextLines, _ line: TextLines.Line, _ p: CGPoint, _ usual: UIFont, _ color: Ink, into list: DisplayList) {
        guard !t.marks.isEmpty, let mark = t.marks[line.range.lowerBound] else { return }
        var looks: [NSAttributedString.Key: Any] = [:]
        for k in [NSAttributedString.Key.font, .foregroundColor, .heldInk] { looks[k] = attribute(k, at: line.range.lowerBound, effectiveRange: nil) }
        let m = NSAttributedString(string: mark, attributes: looks), one = m.lines(font: usual), isLeftward = t.ways.map { $0.level(ofParagraphAt: line.range.lowerBound) & 1 == 1 } ?? false
        if let own = one.lines.first { m.write(Array(mark.utf16), own.range, one, end: own.width, isLeftward ? p.x + line.width + 25 - own.width : p.x - 25, p.y, usual, color, nil, own, into: list) }
    }
    /// The last line of a text that goes on: as much as there is room for, and an ellipsis where the rest is missing.
    @MainActor private func cut(_ t: TextLines, _ line: TextLines.Line, _ p: CGPoint, _ usual: UIFont, _ color: Ink, _ tint: CGColor?, into list: DisplayList) {
        let (m, one) = ending(t, line, usual)
        for (n, own) in one.lines.enumerated() where n == 0 { m.write(Array(m.string.utf16), own.range, one, end: own.width, p.x, p.y, usual, color, tint, own, into: list) }
    }
    /// What the last line has in the end, and how wide that is.
    @_spi(Modules) @MainActor public func ending(_ t: TextLines, _ line: TextLines.Line, _ usual: UIFont) -> (NSAttributedString, TextLines) {
        let whole = Array(string.utf16), end = whole[line.range].firstIndex { $0 == 10 || $0 == 0x2029 || $0 == 13 || $0 == 0x2028 } ?? line.range.upperBound, all = line.range.lowerBound..<end
        let gone = line.gone ?? end..<end, front = gone.lowerBound, back = gone.upperBound
        let m = NSMutableAttributedString(attributedString: attributedSubstring(from: NSRange(location: all.lowerBound, length: front - all.lowerBound)))
        var looks = attributes(at: max(all.lowerBound, min(length - 1, front - (front > all.lowerBound ? 1 : 0))), effectiveRange: nil)
        looks[.attachment] = nil
        looks[.dots] = true
        // Nothing comes nearer to the dots.
        if let own = looks.removeValue(forKey: .tightened) { looks[looks[.tracking] == nil ? .kern : .tracking] = own }
        // A letter keeps the form that it had beside one that is gone.
        let before = Ways.joins(whole, front) && front > all.lowerBound ? 1 : 0, after = Ways.joins(whole, back) && back < end ? 1 : 0
        m.append(NSAttributedString(string: (before == 1 ? "\u{200D}" : "") + "\u{2026}" + (after == 1 ? "\u{200D}" : ""), attributes: looks))
        if back < end { m.append(attributedSubstring(from: NSRange(location: back, length: end - back))) }
        m.removeAttribute(.paragraphStyle, range: NSRange(location: 0, length: m.length))
        // What is left goes as it did.
        let ways = t.ways.map { $0.cut(all, gone: gone, dots: $0.dots(for: gone, of: all, in: whole), before: before, after: after) }
        // What is left of a paragraph goes as all of it did, whichever way its first word goes now.
        let start: UInt32? = t.ways.map { $0.level(ofParagraphAt: all.lowerBound) & 1 == 1 ? 2 : 1 }
        var one = m.lines(font: usual) { way in way.ways = ways; if let start { way.start = start } }
        let at = front - all.lowerBound + before, own = front < back && TextLines.dots(of: usual, for: whole[front]) != nil ? t.advances[front] : one.advances.indices.contains(at) ? one.advances[at] : 0
        let wide = Array(t.advances[all.lowerBound..<front]) + (before == 1 ? [0, own] : [own]) + (after == 1 ? [0] : []) + Array(t.advances[back..<end])
        if ways == nil { one.take(wide) } else { one = m.lines(font: usual) { way in (way.ways, way.wide) = (ways, wide); if let start { way.start = start } } }
        return (m, one)
    }
    /// Some letters of a line, as they are: `p` is where the line starts on its baseline.
    @_spi(Modules) @MainActor public func write(_ range: Range<Int>, of line: TextLines.Line, in t: TextLines, stop: CGFloat, at p: CGPoint, font usual: UIFont, ink: Ink, tint: CGColor?, room: CGRect, into list: DisplayList) {
        HeldInk.spans { room }
        write(Array(string.utf16), range, t, end: stop, p.x, p.y, usual, ink, tint, line, into: list)
    }
    /// A part of one line of a text view, on its baseline. A background has been drawn before.
    @MainActor func write(_ t: TextLines, _ line: TextLines.Line, _ range: Range<Int>, at p: CGPoint, hides: [NSLayoutManager.GlyphProperty]?, into list: DisplayList) {
        if range.lowerBound == line.range.lowerBound { mark(t, line, p, .bare, .color(.black), into: list) }
        if line.gone != nil { return cut(t, line, p, .bare, .color(.black), nil, into: list) }
        let units = Array(string.utf16)
        var at = range.lowerBound
        while at < range.upperBound {
            var r = NSRange()
            var a = attributes(at: at, effectiveRange: &r)
            let to = min(range.upperBound, max(at + 1, NSMaxRange(r)))
            a[.backgroundColor] = nil
            // Letters that a delegate took out show nothing.
            if let hides {
                let isGone = { (i: Int) in i < hides.count && (hides[i].contains(.null) || hides[i].contains(.controlCharacter) && units[i] >= 0x20) }
                var i = at
                while i < to {
                    var k = i
                    while k < to, isGone(k) == isGone(i) { k += 1 }
                    if !isGone(i) { write(a, units, i..<k, t, stop: k < t.pens.count && k < line.range.upperBound ? t.pens[k] : line.width, p.x, p.y, .bare, .color(.black), nil, line, into: list) }
                    i = k
                }
            }
            else { write(a, units, at..<to, t, stop: to < line.range.upperBound ? t.pens[to] : line.width, p.x, p.y, .bare, .color(.black), nil, line, into: list) }
            at = to
        }
    }
    @MainActor private func write(_ units: [UInt16], _ range: Range<Int>, _ t: TextLines, end: CGFloat, _ x: CGFloat, _ y: CGFloat, _ usual: UIFont, _ color: Ink, _ tint: CGColor?, _ line: TextLines.Line, into list: DisplayList) {
        var at = range.lowerBound
        while at < range.upperBound {
            var r = NSRange()
            let a = attributes(at: at, effectiveRange: &r), to = min(range.upperBound, max(at + 1, NSMaxRange(r)))
            write(a, units, at..<to, t, stop: to < range.upperBound ? t.pens[to] : end, x, y, usual, color, tint, line, into: list)
            at = to
        }
    }
    /// Letters that are written alike, in parts where not all go to the right.
    @MainActor private func write(_ a: [NSAttributedString.Key: Any], _ units: [UInt16], _ range: Range<Int>, _ t: TextLines, stop: CGFloat, _ x: CGFloat, _ y: CGFloat, _ usual: UIFont, _ color: Ink, _ tint: CGColor?, _ line: TextLines.Line, into list: DisplayList) {
        let wants = t.rooms[range.lowerBound]
        if let words = t.rubies[range.lowerBound] {
            let main = list.inked == nil ? a[.foregroundColor].flatMap { ($0 as? UIColor)?.cgColor }.map { Ink.color($0) } ?? color : .color(.black)
            for w in words { w.font.write(Array(w.text.utf16)[...], pens: { _ in 0 }, x: x + t.pens[range.lowerBound] + w.at.x, y: y - w.at.y, ink: w.color.map { .color($0) } ?? main, into: list) }
        }
        guard let ways = t.ways else { return write(a, units, range, wants, { t.pens[$0] }, t.pens[range.lowerBound], stop: stop, x, y, usual, color, tint, line, into: list) }
        var units = units
        for (i, c) in ways.turned where range.contains(i) { units[i] = c }
        for one in t.parts(range) { write(a, units, one.range, wants, { t.pens[$0] }, one.from, stop: one.to, x, y, usual, color, tint, line, into: list) }
    }
    @MainActor private func write(_ a: [NSAttributedString.Key: Any], _ units: [UInt16], _ range: Range<Int>, _ wants: CGRect?, _ pens: (Int) -> CGFloat, _ from: CGFloat, stop: CGFloat, _ x: CGFloat, _ y: CGFloat, _ usual: UIFont, _ color: Ink, _ tint: CGColor?, _ line: TextLines.Line, into list: DisplayList) {
        var letters = units[range], pens = pens
        // A word that was cut ends in a hyphen, which looks as its last letter does.
        if let hyphen = line.hyphen, range.upperBound == line.range.upperBound { let own = pens; pens = { $0 == range.upperBound ? hyphen : own($0) }; letters.append(0x2D) }
        func ink(_ v: Any?) -> CGColor? { (v as? UIColor)?.cgColor ?? v.flatMap { type(of: $0) == CGColor.self ? ($0 as! CGColor) : nil } }
        func number(_ k: NSAttributedString.Key) -> CGFloat { CGFloat(CoreGraphics.number(a[k]) ?? (a[k] as? NSUnderlineStyle).map { Double($0.rawValue) } ?? 0) }
        let font = NSAttributedString.Key.shaped(a[.font] as? UIFont ?? usual, a), y = y - NSAttributedString.Key.lift(a, font), px = 1 / max(1, UITraitCollection.current.displayScale)
        let under = Int(number(.underlineStyle)), through = Int(number(.strikethroughStyle)), thin = under | through == 0 ? 0 : CTFontGetUnderlineThickness(font)
        // One line goes on under letters of several sizes, as the largest of them want it.
        var (thick, deep) = (thin, under == 0 ? 0 : -CTFontGetUnderlinePosition(font))
        if under != 0, range.lowerBound < length {
            var all = NSRange()
            _ = attribute(.underlineStyle, at: range.lowerBound, longestEffectiveRange: &all, in: NSRange(location: line.range.lowerBound, length: min(line.range.upperBound, length) - line.range.lowerBound))
            if all.length > range.count { enumerateAttribute(.font, in: all) { f, _, _ in if let f = f as? UIFont, f !== font { (thick, deep) = (max(thick, CTFontGetUnderlineThickness(f)), max(deep, -CTFontGetUnderlinePosition(f))) } } }
        }
        // Lines under words and through them: as thick as the font says, and up to the next whole px. One under them is as far below the letters as it is thick, at least.
        func place(_ style: Int, _ middle: CGFloat) -> (top: CGFloat, high: CGFloat) {
            let one = middle > 0 ? thick : thin, t = style & 2 != 0 ? 2 * one : one, h = max(1, (t / px - 0.01).rounded(.up)) * px, base = (y / px).rounded() * px
            return (base + (middle > 0 ? max(h, ((middle - t / 2) / px + 0.2).rounded(.down) * px) : ((middle + t / 2) / px + 0.25).rounded() * px - h), h)
        }
        if list.inked != nil {
            if let held = HeldInk.counts, held != (a[.heldInk] != nil) || !held && a[.foregroundColor] != nil { return }
            for (style, middle) in [(under, deep), (through, -font.strike)] where style & 0xF != 0 { let l = place(style, middle); list.inked = list.inked!.union(CGRect(x: x + from, y: l.top, width: stop - from, height: style & 8 != 0 ? 3 * l.high : l.high)) }
            if let one = a[.attachment] as? NSTextAttachment { let b = wants ?? one.room(a, range.lowerBound, .infinity, font: font); list.inked = list.inked!.union(CGRect(x: x + from + b.minX, y: y - b.maxY, width: b.width, height: b.height)) }
            return font.write(letters, pens: pens, x: x, y: y, ink: .color(.black), spaced: number(.kern) != 0 || number(.tracking) != 0, into: list)
        }
        if let back = ink(a[.backgroundColor]) { list.fill(.rect(CGRect(x: x + from, y: y - line.ascent, width: stop - from, height: line.ascent + line.descent)), .color(back)) }
        let shadow = a[.shadow] as? NSShadow, shade = shadow.flatMap { ink($0.shadowColor ?? UIColor(white: 0, alpha: 1 / 3)) }
        if let shadow, let shade { list.layer(filters: [.shadow(shadow.shadowOffset, shadow.shadowBlurRadius / 2, shade)]) }
        let held = a[.heldInk] as? HeldInk
        if let held, held.isLayer { list.layer(opacity: held.share, blend: held.blend, filters: held.filters) }
        defer { if held?.isLayer == true { list.restore() }; if shade != nil { list.restore() } }
        // What is below is seen by each part for itself.
        func own(_ i: Ink) -> Ink { if case .below(let all, _) = i { return .below(all, CGRect(x: x + from, y: y - line.ascent, width: stop - from, height: line.ascent + line.descent)) }; return i }
        let main = held.map { own($0.make(HeldInk.room)) } ?? ink(a[.foregroundColor]).map { .color($0) } ?? (a[.link] != nil ? .color(tint ?? UIColor.tintColor.cgColor) : color)
        if let one = a[.attachment] as? NSTextAttachment {
            let b = wants ?? one.room(a, range.lowerBound, .infinity, font: font), at = CGRect(x: x + from + b.minX + (one.lineLayoutPadding > 0 ? max(0, (stop - from - b.minX - b.width) / 2) : 0), y: y - b.maxY, width: b.width, height: b.height)
            let plain: CGColor? = ink(a[.foregroundColor]) ?? { if case .color(let c) = held == nil ? color : main { c } else { nil } }()
            // A sign among words has their ink, whatever it is made of.
            if plain == nil, let i = one.image(for: b, attributes: a, location: Mark(range.lowerBound), textContainer: NSTextAttachment.drawnIn), i.symbolName != nil || i.renderingMode == .alwaysTemplate {
                list.layer()
                i.write(into: list, in: at, tint: .black)
                list.fill(.rect(at.insetBy(dx: -at.width / 2, dy: -at.height / 2)), main, blend: .sourceIn)
                list.restore()
            } else { one.draws(into: list, in: at, a, at: range.lowerBound, b, tint: plain ?? .black) }
        }
        func rule(_ style: Int, _ c: Ink, _ middle: CGFloat) {
            guard style & 0xF != 0 else { return }
            let (top, h) = place(style, middle), dash: [CGFloat] = [[], [3, 3], [10, 5], [10, 3, 3, 3], [10, 3, 3, 3, 3, 3]][min(4, style >> 8 & 7)].map { $0 * h }
            for k in 0..<(style & 8 != 0 ? 2 : 1) {
                let y = top + 2 * h * CGFloat(k)
                if dash.isEmpty { list.fill(.rect(CGRect(x: x + from, y: y, width: stop - from, height: h)), c) }
                else { let p = CGMutablePath(); p.move(to: CGPoint(x: x + from, y: y + h / 2)); p.addLine(to: CGPoint(x: x + stop, y: y + h / 2)); list.stroke(.path(p), c, ListLine(h, dash: dash)) }
            }
        }
        rule(under, ink(a[.underlineColor]).map { .color($0) } ?? main, deep)
        let width = number(.strokeWidth)
        // With a line along them letters are where the line is.
        if width < 0 { list.save(); list.stand(.exact) }
        if width <= 0 { font.write(letters, pens: pens, x: x, y: y, ink: main, spaced: number(.kern) != 0 || number(.tracking) != 0, into: list) }
        if width < 0 { list.restore() }
        if width != 0 { font.write(letters, pens: pens, x: x, y: y, ink: ink(a[.strokeColor]).map { .color($0) } ?? main, line: abs(width) * font.pointSize / 100, into: list) }
        rule(through, ink(a[.strikethroughColor]).map { .color($0) } ?? main, -font.strike)
    }
    /// Draws them into the context that is drawn in; without one nothing, as on an iPhone.
    @MainActor func drawLines(_ t: TextLines, at p: CGPoint) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let list = DisplayList(), m = ctx.ctm, px = abs(m.d)
        // Letters that an app draws stand on the next whole px of what it draws into, unless that is turned.
        write(t, at: p, font: .bare, ink: .color(.black), foot: m.b != 0 || m.c != 0 || px == 0 ? nil : { y in m.d < 0 ? (m.ty - (m.ty - y * px + 0.01).rounded(.down)) / px : ((y * px + m.ty - 0.01).rounded(.up) - m.ty) / px }, into: list)
        ctx.add(.list(list))
    }
}

// MARK: Pictures

extension UIImage {
    /// Which way up it is, as files count it.
    nonisolated var exif: Int { switch imageOrientation { case .up: 1; case .upMirrored: 2; case .down: 3; case .downMirrored: 4; case .leftMirrored: 5; case .right: 6; case .rightMirrored: 7; case .left: 8 } }
    /// Writes it into a room, stretched to fill it. `tint` colours what is only a shape. `per` is for how many px to a point edges are cut, where that isn't the picture's own scale.
    @_spi(Modules) @MainActor public func write(into list: DisplayList, in r: CGRect, tint: CGColor? = nil, blend: CGBlendMode = .normal, opacity: CGFloat = 1, by way: ListSampling = .linear, larger: ListSampling? = nil, moving: SymbolMoving? = nil, smooth: Bool = true, beyond: Bool = false, per: CGFloat? = nil) {
        (looks == nil && more?.asset == nil ? self : seen(.current)).put(into: list, in: r, tint: tint, blend: blend, opacity: opacity, by: way, larger: larger, moving: moving, smooth: smooth, beyond: beyond, per: per)
    }
    /// The same, of just this one: what an app draws itself isn't looked up again.
    @MainActor func put(into list: DisplayList, in r: CGRect, tint: CGColor? = nil, blend: CGBlendMode = .normal, opacity: CGFloat = 1, by way: ListSampling = .linear, larger: ListSampling? = nil, moving: SymbolMoving? = nil, smooth: Bool = true, beyond: Bool = false, per: CGFloat? = nil) {
        guard !r.isEmpty else { return }
        let ink = self.tint?.cgColor ?? tint
        switch own {
        case .none: return
        case .symbol(let name):
            // By itself one is black; one that wants to have several colours has that of buttons for what it is given.
            let s = Symbol(name), said = more?.said, many = s.wish == .hierarchical || s.wish == .multicolor || self.tint == nil && (said?.isMany == true || said?.way == nil && renderingMode == .alwaysOriginal)
            let i = Ink.color(ink ?? (many ? UIColor.systemBlue.cgColor : .black))
            var dye = SymbolDye.one(i)
            if self.tint == nil {
                switch said?.way {
                case .tiers(let c): dye = .tiers(c.map { .color($0.cgColor) } ?? i)
                case .each(let all): dye = all.count == 1 ? .one(.color(all[0].cgColor)) : .each(all.map { (.color($0.cgColor), 1) })
                case .plain: break
                case nil: if renderingMode == .alwaysOriginal { dye = .own(i) } else if renderingMode == .alwaysTemplate { break } else if s.wish == .hierarchical { dye = .tiers(i) } else if s.wish == .multicolor { dye = .own(i) }
                }
                if said?.isMany == true { dye = .own(i) }
            }
            s.write(into: list, in: r, look: symbolLook, dye, value: more?.value.map { CGFloat($0) }, draws: said?.draws, opacity: opacity, blend: blend, moving: moving, soft: said?.isSoft == true)
        case .lines(let v) where v.pixels == nil || abs(r.width - v.size.width) + abs(r.height - v.size.height) < 0.01: v.write(into: list, in: r, tint: renderingMode == .alwaysTemplate || self.tint != nil && renderingMode != .alwaysOriginal ? ink : nil, blend: blend, opacity: opacity)
        case .pixels, .marks, .lines:
            guard let image = if case .lines(let v) = own { v.pixels } else if case .pixels(let c) = own { c } else { cgImage } else { return }
            let shape = renderingMode == .alwaysTemplate || self.tint != nil && renderingMode != .alwaysOriginal
            if let edges, let stretch = edges.pieces(size, r) {
                let k = per ?? scale
                for (from, to) in stretch { list.image(image, from: DisplayList.stretched(CGRect(x: from.minX * k, y: from.minY * k, width: from.width * k, height: from.height * k), of: CGRect(x: 0, y: 0, width: size.width * k, height: size.height * k), to: CGSize(width: to.width * k, height: to.height * k)), to: to, by: way, larger: larger, blend: blend, opacity: opacity, tint: shape ? ink : nil, smooth: smooth, beyond: beyond) }
                return
            }
            if imageOrientation == .up { return list.image(image, to: r, by: way, larger: larger, blend: blend, opacity: opacity, tint: shape ? ink : nil, smooth: smooth, beyond: beyond) }
            list.save()
            list.transform(CGImage.upright(exif).concatenating(CGAffineTransform(a: r.width, b: 0, c: 0, d: r.height, tx: r.minX, ty: r.minY)))
            list.image(image, to: CGRect(x: 0, y: 0, width: 1, height: 1), by: way, larger: larger, blend: blend, opacity: opacity, tint: shape ? ink : nil, smooth: smooth, beyond: beyond)
            list.restore()
        }
    }
    /// The shape of a symbol alone, black whatever colours it was given, and without what is free around it.
    @MainActor func bare(_ s: Symbol) -> CGImage? {
        let f = s.free(symbolLook), list = DisplayList()
        list.transform(CGAffineTransform(scaleX: scale, y: scale))
        s.write(into: list, in: CGRect(x: -f.left, y: -f.top, width: size.width, height: size.height), look: symbolLook, .one(.color(.black)), value: more?.value.map { CGFloat($0) }, draws: more?.said?.draws)
        return list.image(width: max(1, Int(((size.width - f.left - f.right) * scale).rounded())), height: max(1, Int(((size.height - f.top - f.bottom) * scale).rounded())), scale: 1)
    }
    /// Its pixels the right way up, as many as it has or as a size asks for.
    @MainActor func pixels(_ size: CGSize? = nil, scale k: CGFloat? = nil, opaque: Bool = false) -> CGImage? {
        let s = size ?? self.size, k = k ?? scale
        guard s.width > 0, s.height > 0 else { return nil }
        if size == nil, imageOrientation == .up, edges == nil, tint == nil, case .pixels(let c) = own { return c }
        let list = DisplayList()
        list.transform(CGAffineTransform(scaleX: k, y: k))
        put(into: list, in: CGRect(origin: .zero, size: s), by: .weighed)
        return list.image(width: max(1, Int((s.width * k).rounded())), height: max(1, Int((s.height * k).rounded())), scale: 1, opaque: opaque)
    }
}
/// The part of a picture that stretches, between edges that keep their size.
nonisolated struct Edges {
    let caps: UIEdgeInsets, tiles: Bool
    func pieces(_ size: CGSize, _ r: CGRect) -> [(CGRect, CGRect)]? {
        // Where there is no room for both edges they share what there is.
        func less(_ a: CGFloat, _ b: CGFloat, _ room: CGFloat) -> CGFloat { a + b > room && a + b > 0 ? room / (a + b) : 1 }
        let kx = less(caps.left, caps.right, r.width), ky = less(caps.top, caps.bottom, r.height)
        let xs = [0, caps.left, size.width - caps.right, size.width], ys = [0, caps.top, size.height - caps.bottom, size.height]
        let us = [r.minX, r.minX + caps.left * kx, r.maxX - caps.right * kx, r.maxX], vs = [r.minY, r.minY + caps.top * ky, r.maxY - caps.bottom * ky, r.maxY]
        var out: [(CGRect, CGRect)] = []
        for i in 0..<3 {
            for k in 0..<3 where xs[i + 1] > xs[i] && ys[k + 1] > ys[k] && us[i + 1] > us[i] && vs[k + 1] > vs[k] {
                let from = CGRect(x: xs[i], y: ys[k], width: xs[i + 1] - xs[i], height: ys[k + 1] - ys[k]), to = CGRect(x: us[i], y: vs[k], width: us[i + 1] - us[i], height: vs[k + 1] - vs[k])
                // Only between the edges is it repeated.
                let across = tiles && i == 1, down = tiles && k == 1
                var y = to.minY
                while y < to.maxY - 0.001 {
                    let h = down ? min(from.height, to.maxY - y) : to.height
                    var x = to.minX
                    while x < to.maxX - 0.001 {
                        let w = across ? min(from.width, to.maxX - x) : to.width
                        out.append((CGRect(x: from.minX, y: from.minY, width: across ? w : from.width, height: down ? h : from.height), CGRect(x: x, y: y, width: w, height: h)))
                        x += w
                    }
                    y += h
                }
            }
        }
        return out
    }
}

// MARK: Views

extension UIView {
    /// The colours and sizes that hold where a view is.
    @_spi(Modules) public func seen(_ body: () -> Void) { traitCollection.performAsCurrent(body) }
    /// A picture of it as it stands now.
    /// `part`: counted from its own corner; else all of it.
    @_spi(Modules) public func picture(scale: CGFloat, opaque: Bool = false, part: CGRect? = nil) -> CGImage {
        layer.layoutIfNeeded()
        let list = DisplayList(), part = part ?? CGRect(origin: .zero, size: bounds.size)
        list.transform(CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: -(bounds.minX + part.minX) * scale, ty: -(bounds.minY + part.minY) * scale))
        layer.writeOwn(into: list, scale: scale)
        func px(_ x: CGFloat) -> Int { max(1, Int((x * scale - 0.001).rounded(.up))) }
        return list.image(width: px(part.width), height: px(part.height), scale: 1, opaque: opaque)
    }
    /// Where a picture of a size goes, as `contentMode` says.
    func place(_ s: CGSize) -> CGRect { contentMode.place(s, in: bounds) }
}
extension UIView.ContentMode {
    func place(_ s: CGSize, in b: CGRect) -> CGRect {
        let r = CALayer.place(s, in: b, gravity)
        return CGRect(x: r.minX, y: b.minY + b.maxY - r.maxY, width: r.width, height: r.height)
    }
    /// What it is to a layer, to which y goes up: its top is what one sees below.
    nonisolated var gravity: CALayerContentsGravity {
        switch self {
        case .scaleToFill, .redraw: .resize
        case .scaleAspectFit: .resizeAspect
        case .scaleAspectFill: .resizeAspectFill
        case .center: .center
        case .top: .bottom
        case .bottom: .top
        case .left: .left
        case .right: .right
        case .topLeft: .bottomLeft
        case .topRight: .bottomRight
        case .bottomLeft: .topLeft
        case .bottomRight: .topRight
        }
    }
}

extension UIScreen {
    /// All that is on the screen, as somebody who looks at the phone sees it.
    @_spi(Modules) public func picture() -> UIImage {
        UIImage(cgImage: list(scale: scale).image(width: Int(bounds.width * scale), height: Int(bounds.height * scale), scale: 1, opaque: true), scale: scale, orientation: .up)
    }
    /// As the phone itself has it: its px lie as the phone is held upright, and how the app stands on it is said beside them.
    @_spi(Modules) public func shot() -> UIImage {
        let p = picture(), (way, back): (UIImage.Orientation, Int) = switch Phone.way { case .landscapeRight: (.left, 6); case .landscapeLeft: (.right, 8); case .portraitUpsideDown: (.down, 3); default: (.up, 1) }
        guard way != .up, let c = p.cgImage else { return p }
        return UIImage(cgImage: c.redrawn(width: c.width, height: c.height, orientation: back), scale: p.scale, orientation: way)
    }
    /// The same as a list, with so many px to a point.
    @_spi(Modules) public func list(scale: CGFloat) -> DisplayList {
        let list = DisplayList(), all = UIWindow.seen
        Frame.beatsIfLate()
        for w in all { w.layoutIfNeeded() }
        list.transform(CGAffineTransform(scaleX: scale, y: scale))
        list.fill(.rect(bounds), .color(CGColor(gray: 0, alpha: 1)))
        for w in all { w.layer.write(into: list, scale: scale) }
        let front = all.last { $0.windowLevel == .normal }
        if Phone.current.statusBar > 0 { Looks.status(into: list, front, width: bounds.width) }
        Looks.line(into: list, front, bounds)
        DragFigure.write(into: list, scale: scale)
        return list
    }
}
