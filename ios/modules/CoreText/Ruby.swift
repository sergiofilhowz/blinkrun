import CoreGraphics
import Foundation

// Small words over others that say how those are read, as in Japanese.

@_foreign public enum CTRubyAlignment: UInt8, Sendable { case auto, start, center, end, distributeLetter, distributeSpace, lineEdge, invalid = 255 }
@_foreign public enum CTRubyOverhang: UInt8, Sendable { case auto, start, end, none, invalid = 255 }
@_foreign public enum CTRubyPosition: UInt8, Sendable { case before, after, interCharacter, inline, count }
public final class CTRubyAnnotation: _CTKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 303 }
    let alignment: CTRubyAlignment, overhang: CTRubyOverhang, factor: CGFloat
    /// What stands over the words, under them, and so on
    let texts: [CTRubyPosition: String], looks: [NSAttributedString.Key: Any]
    public var _values: AnyHashable? { [alignment, overhang, factor, texts, looks as NSDictionary] as [AnyHashable?] }
    init(_ a: CTRubyAlignment, _ o: CTRubyOverhang, _ f: CGFloat, _ t: [CTRubyPosition: String], _ l: [NSAttributedString.Key: Any] = [:]) { (alignment, overhang, factor, texts, looks) = (a, o, f, t, l) }
}
public func CTRubyAnnotationGetTypeID() -> CFTypeID { 303 }
public func CTRubyAnnotationCreate(_ a: CTRubyAlignment, _ o: CTRubyOverhang, _ factor: CGFloat, _ text: UnsafeMutablePointer<Unmanaged<CFString>?>) -> CTRubyAnnotation {
    CTRubyAnnotation(a, o, factor, Dictionary(uniqueKeysWithValues: (0..<4).compactMap { i in text[i].map { (CTRubyPosition(rawValue: UInt8(i))!, $0.takeUnretainedValue() as String) } }))
}
public func CTRubyAnnotationCreateWithAttributes(_ a: CTRubyAlignment, _ o: CTRubyOverhang, _ p: CTRubyPosition, _ s: CFString, _ attributes: CFDictionary) -> CTRubyAnnotation {
    var looks: [NSAttributedString.Key: Any] = [:]
    for (k, v) in attributes as NSDictionary { looks[NSAttributedString.Key(rawValue: k as! String)] = v }
    return CTRubyAnnotation(a, o, (looks[.init(kCTRubyAnnotationSizeFactorAttributeName as String)] as? NSNumber).map { CGFloat($0.doubleValue) } ?? 0.5, [p: s as String], looks)
}
public func CTRubyAnnotationCreateCopy(_ r: CTRubyAnnotation) -> CTRubyAnnotation { r }
public func CTRubyAnnotationGetAlignment(_ r: CTRubyAnnotation) -> CTRubyAlignment { r.alignment }
public func CTRubyAnnotationGetOverhang(_ r: CTRubyAnnotation) -> CTRubyOverhang { r.overhang }
public func CTRubyAnnotationGetSizeFactor(_ r: CTRubyAnnotation) -> CGFloat { r.factor }
public func CTRubyAnnotationGetTextForPosition(_ r: CTRubyAnnotation, _ p: CTRubyPosition) -> CFString? { r.texts[p].map { $0 as CFString } }

// MARK: Where the small words stand

/// Small words with the place that each letter has beside the first of those that they belong to
struct RubyLine { let runs: [CTRun], up: CGFloat }
/// The same for who writes lines without Core Text. Without a colour it is that of the letters that it belongs to.
@_spi(Modules) public struct RubyWord { public let font: CTFont, text: String, at: CGPoint, color: CGColor? }
extension CTRubyAnnotation {
    /// What small words do to the letters `range` of a text, which are all that they belong to: how much more room each unit of the text takes for them, and where they stand from the first letter.
    @_spi(Modules) public static func set(_ text: NSAttributedString, _ range: NSRange) -> (more: [CGFloat], words: [RubyWord]) {
        let key = NSAttributedString.Key(kCTRubyAnnotationAttributeName as String), bare = NSMutableAttributedString(attributedString: text)
        bare.removeAttribute(key, range: range)
        func wide(_ l: CTLine) -> [CGFloat] { var out = [CGFloat](repeating: 0, count: text.length); for r in l.runs { for (k, i) in r.indices.enumerated() { out[i] += r.advances[k] } }; return out }
        let line = CTLine(text), own = (text.attribute(key, at: range.location, effectiveRange: nil) as? CTRubyAnnotation)?.looks[.init(kCTForegroundColorAttributeName as String)].map { $0 as! CGColor }
        let words = (line.runs.first { $0.start == range.location }?.notes ?? []).flatMap { n in n.runs.flatMap { r in r.glyphs.indices.map { RubyWord(font: r.font, text: r.texts[$0], at: CGPoint(x: r.places[$0], y: n.up + r.ups[$0]), color: own) } } }
        return (zip(wide(line), wide(CTLine(bare))).map { $0 - $1 }, words)
    }
}
extension CTRubyAnnotation {
    /// How large its words are beside letters of a font
    func font(beside f: CTFont) -> CTFont {
        if let own = looks[.init(kCTFontAttributeName as String)] as? CTFont { return own }
        return CTFont(f.descriptor, size: f.size * ((looks[.init(kCTRubyAnnotationSizeFactorAttributeName as String)] as? NSNumber).map { CGFloat($0.doubleValue) } ?? factor), matrix: f.matrix)
    }
    /// The room that letters so wide together get before the first of them, after each and after the last one, for words that are wider. They hang over what stands beside
    /// them by half of one of their own letters, where that is let: `left` and `right` are how much.
    func room(_ more: CGFloat, letters n: CGFloat, left: CGFloat, right: CGFloat) -> (lead: CGFloat, each: CGFloat, trail: CGFloat) {
        guard more > 0 else { return (0, 0, 0) }
        let rest = max(0, more - left - right)
        switch alignment {
        case .start: return (0, 0, max(0, more - right))
        case .end: return (max(0, more - left), 0, 0)
        case .center: return (max(0, more / 2 - left), 0, max(0, more / 2 - right))
        case .distributeLetter: return n > 1 ? (0, rest / (n - 1), 0) : (rest / 2, 0, rest / 2)
        case .lineEdge: return (0, 0, 0)
        default: return left > 0 && right > 0 ? (rest / n / 2, rest / n, rest / n / 2) : left > 0 ? (rest / n, rest / n, 0) : (0, rest / n, rest / n)
        }
    }
    var hangsLeft: Bool { overhang == .auto || overhang == .start }
    var hangsRight: Bool { overhang == .auto || overhang == .end }
    /// Where its words begin from the first letter that they belong to, and how much more room each letter of them gets.
    func place(_ wide: CGFloat, over base: CGFloat, letters n: CGFloat, _ room: (lead: CGFloat, each: CGFloat, trail: CGFloat), left: CGFloat, right: CGFloat) -> (x: CGFloat, each: CGFloat) {
        let free = base - wide
        if free < 0 {
            switch alignment {
            case .start, .lineEdge: return (0, 0)
            case .end: return (base - wide, 0)
            case .center: return (free / 2, 0)
            default:
                let all = room.lead + base + room.trail
                return (left > 0 && right > 0 ? (all - wide) / 2 - room.lead : left > 0 ? all - wide - room.lead : -room.lead, 0)
            }
        }
        switch alignment {
        case .start, .lineEdge: return (0, 0)
        case .center: return (free / 2, 0)
        case .end: return (free, 0)
        case .distributeLetter: return n > 1 ? (0, free / (n - 1)) : (free / 2, 0)
        default: return (free / n / 2, free / n)
        }
    }
}
extension CTLine {
    /// Gives letters with small words over them, under them or beside them the room that those need.
    func annotate() {
        let key = NSAttributedString.Key(kCTRubyAnnotationAttributeName as String)
        guard runs.contains(where: { $0.looks[key] != nil }) else { return }
        func note(_ i: Int) -> CTRubyAnnotation? { runs.indices.contains(i) ? runs[i].looks[key] as? CTRubyAnnotation : nil }
        var i = 0
        while i < runs.count {
            guard let a = note(i) else { i += 1; continue }
            var j = i + 1
            while j < runs.count, note(j) === a { j += 1 }
            defer { i = j }
            for at in [CTRubyPosition.before, .after, .interCharacter, .inline] { if let s = a.texts[at], !s.isEmpty { set(s, a, at, i..<j) } }
        }
    }
    private func set(_ s: String, _ a: CTRubyAnnotation, _ at: CTRubyPosition, _ all: Range<Int>) {
        let (first, last) = (runs[all.lowerBound], runs[all.upperBound - 1]), own = a.font(beside: first.source)
        guard !first.glyphs.isEmpty, !last.glyphs.isEmpty else { return }
        var looks = first.looks.merging(a.looks) { $1 }
        for k in [kCTRubyAnnotationAttributeName, kCTKernAttributeName, kCTBaselineOffsetAttributeName, kCTRunDelegateAttributeName] { looks[.init(k as String)] = nil }
        let base = runs[all].reduce(0) { $0 + $1.advances.reduce(0, +) }
        func small(_ f: CTFont) -> CTLine { looks[.init(kCTFontAttributeName as String)] = f; return CTLine(NSAttributedString(string: s, attributes: looks)) }
        var line = small(own)
        if line.width > base, base > 0, (a.looks[.init(kCTRubyAnnotationScaleToFitAttributeName as String)] as? NSNumber)?.boolValue == true { line = small(CTFont(own.descriptor, size: own.size * base / line.width, matrix: own.matrix)) }
        let (up, down, _) = line.heights, here = runs[all].map(\.heights), high = here.map(\.up).max()!, low = here.map(\.down).max()!
        // A letter and what belongs to it
        func cells(_ r: [CTRun]) -> [(run: CTRun, k: Int)] { r.flatMap { run in run.glyphs.indices.filter { run.advances[$0] != 0 }.map { (run, $0) } } }
        let base_ = cells(Array(runs[all])), letters = cells(line.runs)
        guard let end = base_.last, !letters.isEmpty else { return }
        /// So much room after a glyph: the caret is in the middle of it, and at a line's end before it.
        func widen(_ run: CTRun, _ k: Int, _ by: CGFloat, closing: Bool = false) {
            guard by != 0 else { return }
            run.advances[k] += by
            run.pairs[k, default: 0] += closing ? 2 * by : by
            var seen = false
            for r in runs { if r === run { seen = true; for m in r.places.indices where m > k { r.places[m] += by } } else if seen { for m in r.places.indices { r.places[m] += by } } }
            width += by
        }
        let isLast = all.upperBound == runs.count, kern = number(first.looks[.init(kCTKernAttributeName as String)]).map { CGFloat($0) } ?? 0
        if kern != 0 { for (i, one) in base_.enumerated() { one.run.pairs[one.k, default: 0] += i + 1 == base_.count && isLast ? 2 * kern : kern } }
        switch at {
        case .interCharacter, .inline:
            let start = end.run.places[end.k] + end.run.advances[end.k] - first.places[0]
            widen(end.run, end.k, at == .inline ? line.width : letters.map { $0.run.advances[$0.k] }.max()!, closing: isLast)
            if at == .inline { for r in line.runs { r.places = r.places.map { $0 + start } } } else {
                for (n, one) in letters.enumerated() { one.run.places[one.k] = start; one.run.ups[one.k] += high - up - CGFloat(n) * (up + down) }
            }
            first.notes.append(RubyLine(runs: line.runs, up: 0))
        default:
            func hangs(_ i: Int) -> CGFloat { runs.indices.contains(i) && runs[i].looks[.init(kCTRubyAnnotationAttributeName as String)] == nil ? own.size / 2 : 0 }
            let n = CGFloat(base_.count), left = a.hangsLeft ? hangs(all.lowerBound - 1) : 0, right = a.hangsRight ? hangs(all.upperBound) : 0
            let room = a.room(line.width - base, letters: n, left: left, right: right), to = a.place(line.width, over: base + room.each * (n - 1), letters: CGFloat(letters.count), room, left: left, right: right)
            for (i, one) in base_.enumerated() { let isEnd = i + 1 == base_.count; widen(one.run, one.k, isEnd ? room.trail : room.each, closing: isEnd && isLast) }
            if room.lead != 0 {
                if all.lowerBound > 0, let k = runs[all.lowerBound - 1].advances.indices.last {
                    let before = runs[all.lowerBound - 1]
                    widen(before, k, room.lead)
                    before.cedes = room.lead
                } else {
                    for r in runs { for m in r.places.indices { r.places[m] += room.lead } }
                    first.advances[0] += room.lead
                    first.opens = room.lead
                    width += room.lead
                }
            }
            if a.alignment == .lineEdge, line.width > base { width += line.width - base }
            for (n, one) in letters.enumerated() { let by = to.x + to.each * CGFloat(n); for m in one.k..<(n + 1 < letters.count && letters[n + 1].run === one.run ? letters[n + 1].k : one.run.places.count) { one.run.places[m] += by } }
            first.notes.append(RubyLine(runs: line.runs, up: at == .before ? high + down : -low - up))
            for r in runs[all] { if at == .before { r.over += up + down } else { r.under += up + down } }
        }
    }
}

// MARK: Pictures that stand for letters

/// Something that has a picture for each size of the letters beside it.
public protocol CTAdaptiveImageProviding: NSObjectProtocol {
    func image(forProposedSize s: CGSize, scaleFactor k: CGFloat, imageOffset: UnsafeMutablePointer<CGPoint>, imageSize: UnsafeMutablePointer<CGSize>) -> CGImage?
}
/// It takes the room of one of the font's own pictures.
public func CTFontGetTypographicBoundsForAdaptiveImageProvider(_ f: CTFont, _ p: (any CTAdaptiveImageProviding)?) -> CGRect {
    let own = CTLine(NSAttributedString(string: "\u{1F600}", attributes: [.init(kCTFontAttributeName as String): f])), h = own.heights
    return CGRect(x: 0, y: -h.down, width: own.width, height: h.up + h.down)
}
public func CTFontDrawImageFromAdaptiveImageProviderAtPoint(_ f: CTFont, _ p: any CTAdaptiveImageProviding, _ at: CGPoint, _ ctx: CGContext) {
    let room = CTFontGetTypographicBoundsForAdaptiveImageProvider(f, p), t = ctx.ctm
    var off = CGPoint.zero, size = room.size
    guard let i = p.image(forProposedSize: room.size, scaleFactor: hypot(t.a, t.b), imageOffset: &off, imageSize: &size) else { return }
    ctx.draw(i, in: CGRect(origin: CGPoint(x: at.x + room.minX + off.x, y: at.y + room.minY + off.y), size: size))
}
