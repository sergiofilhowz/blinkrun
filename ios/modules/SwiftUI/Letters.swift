@_spi(Modules) import UIKit

// What an app is told of the lines of a text, and draws by itself: the lines, the runs of letters that look alike, and single letters.

/// One laid out line: its text, which is another one where it was cut off, and where it is.
final class LaidLine: @unchecked Sendable {
    let text: NSAttributedString, lines: TextLines, line: TextLines.Line, font: UIFont, env: EnvironmentValues, size: CGSize
    let origin: CGPoint
    /// The runs as they come from the left, by their units, and of each the units that a letter begins at and whether it goes to the left.
    let runs: [(range: Range<Int>, letters: [Int], isLeftward: Bool)]
    init(_ text: NSAttributedString, _ lines: TextLines, _ line: TextLines.Line, at p: CGPoint, _ font: UIFont, _ env: EnvironmentValues, _ size: CGSize) {
        // Letters that only a matrix makes lean stand upright once an app draws them itself.
        let upright = NSMutableAttributedString(attributedString: text)
        text.enumerateAttribute(.font, in: NSRange(location: 0, length: text.length)) { f, r, _ in
            if let f = f as? UIFont, f.matrix.c != 0 { upright.addAttribute(.font, value: f.upright, range: r) }
        }
        (self.text, self.lines, self.line, self.font, self.env, self.size, origin) = (upright, lines, line, font, env, size, p)
        let units = Array(text.string.utf16)
        var at = line.range.lowerBound, stop = line.range.upperBound, runs: [(range: Range<Int>, letters: [Int], isLeftward: Bool)] = []
        // What ends a line is none of its letters.
        while stop > at, [10, 13, 0x2028, 0x2029].contains(units[stop - 1]) { stop -= 1 }
        while at < stop {
            var r = NSRange()
            _ = text.attributes(at: at, effectiveRange: &r)
            while NSMaxRange(r) < stop, text.attribute(.tightened, at: NSMaxRange(r) - 1, effectiveRange: nil) != nil, text.attribute(.tightened, at: NSMaxRange(r), effectiveRange: nil) != nil { r.length += 1 }
            let end = min(stop, max(at + 1, NSMaxRange(r))), own = text.attribute(.font, at: at, effectiveRange: nil) as? UIFont ?? font
            // What another font of the phone writes is a run of its own, be it only the blank between two words.
            var writer: String?, i = at
            while i < end {
                let two = units[i] & 0xFC00 == 0xD800 && i + 1 < end, c = two ? 0x10000 + (UInt32(units[i] & 0x3FF) << 10 | UInt32(units[i + 1] & 0x3FF)) : UInt32(units[i]), next = i + (two ? 2 : 1)
                // What belongs to a letter, as to an emoji, has no width.
                if i == at || lines.advances[i] != 0, let one = own.writer(of: c, then: next < end ? UInt32(units[next]) : nil) {
                    if let was = writer, was != one, i > at { runs.append((at..<i, [], false)); at = i }
                    writer = one
                }
                i = next
            }
            runs.append((at..<end, [], false))
            at = end
        }
        for k in runs.indices { let r = runs[k].range; runs[k].letters = r.filter { $0 == r.lowerBound && (units[$0] != 0x200D || r.count == 1) || (lines.advances[$0] != 0 || (0xE31..<0xE4F).contains(units[$0])) && units[$0] & 0xFC00 != 0xDC00 } }
        if let ways = lines.ways, !line.range.isEmpty {
            // The blanks at the end of a line go as its paragraph does, past the last word.
            var end = stop
            while end > line.range.lowerBound, units[end - 1] == 0x20 { end -= 1 }
            let isBack = ways.level(ofParagraphAt: line.range.lowerBound) & 1 == 1, rest = end..<stop
            var all = ways.seen(line.range.lowerBound..<end).map { ($0, ways.isLeftward($0.lowerBound)) }
            if !rest.isEmpty {
                if all.count == 1, all[0].1 == isBack { all[0].0 = line.range.lowerBound..<stop } else { all.insert((rest, isBack), at: isBack ? 0 : all.count) }
            }
            let plain = runs
            runs = all.flatMap { r, back in
                let own = plain.map { ($0.range.clamped(to: r), back ? $0.letters.filter(r.contains).reversed() : $0.letters.filter(r.contains), back) }.filter { !$0.0.isEmpty }
                return back ? own.reversed() : own
            }
        }
        // The hyphen of a word that was cut is a letter too, after the units of its line.
        if line.hyphen != nil, let last = runs.popLast() { runs.append((last.range.lowerBound..<line.range.upperBound + 1, last.isLeftward ? [line.range.upperBound] + last.letters : last.letters + [line.range.upperBound], last.isLeftward)) }
        self.runs = runs
    }
    var all: Range<Int> { line.range.lowerBound..<line.range.upperBound + (line.hyphen == nil ? 0 : 1) }
    /// What a line has of a blank at its end ends where its room does; the blank itself is as wide as any.
    private func seen(_ from: CGFloat, _ to: CGFloat, _ font: UIFont?) -> CGFloat { (font == nil ? min(to, max(line.full, from)) : to) - from }
    func bounds(_ r: Range<Int>, of font: UIFont?) -> Text.Layout.TypographicBounds {
        var b = whole(r, of: font)
        // Letters that another font writes are as high as that one's.
        if let font, !r.isEmpty, r.upperBound <= line.range.upperBound { let h = font.heights(of: (text.string as NSString).substring(with: NSRange(r)).unicodeScalars.lazy.map(\.value), up: font.ascentOfFile, for: font); (b.ascent, b.descent, b.leading) = (h.up, h.down, h.lead) }
        return b
    }
    private func whole(_ r: Range<Int>, of font: UIFont?) -> Text.Layout.TypographicBounds {
        var b = Text.Layout.TypographicBounds()
        if let all = Optional(lines.parts(r.clamped(to: line.range))), !all.isEmpty {
            let from = max(all.map(\.from).min()!, font == nil ? 0 : -.infinity)
            (b.origin, b.width) = (CGPoint(x: origin.x + from, y: origin.y), seen(from, all.map(\.to).max()!, font))
            (b.ascent, b.descent, b.leading) = font.map { ($0.ascentOfFile, $0.descentOfFile, $0.leadingOfFile) } ?? (line.ascent, line.descent, 0)
            return b
        }
        let cut = r.upperBound > line.range.upperBound, from = cut && r.lowerBound >= line.range.upperBound ? line.hyphen ?? line.width : r.isEmpty && r.lowerBound >= line.range.upperBound ? line.width : lines.pens[r.lowerBound]
        b.origin = CGPoint(x: origin.x + from, y: origin.y)
        b.width = r.isEmpty ? 0 : cut ? line.width - from : seen(from, lines.pens[r.upperBound - 1] + lines.advances[r.upperBound - 1], font)
        (b.ascent, b.descent, b.leading) = font.map { ($0.ascentOfFile, $0.descentOfFile, $0.leadingOfFile) } ?? (line.ascent, line.descent, 0)
        return b
    }
    func font(at i: Int) -> UIFont { text.attribute(.font, at: i, effectiveRange: nil) as? UIFont ?? font }
    func note(_ k: ObjectIdentifier, at i: Int) -> Any? { (text.attribute(.heldNotes, at: i, effectiveRange: nil) as? HeldNotes)?.all[k] }
}
/// What an app wrote beside some letters.
final class HeldNotes: @unchecked Sendable { let all: [ObjectIdentifier: Any]; init(_ a: [ObjectIdentifier: Any]) { all = a } }
extension NSAttributedString.Key { static let heldNotes = NSAttributedString.Key("BlinkrunNotes") }

extension Text {
    public struct Layout: RandomAccessCollection, Equatable, @unchecked Sendable {
        public struct CharacterIndex: Comparable, Hashable, Strideable, Sendable { let at: Int; public static func < (a: Self, b: Self) -> Bool { a.at < b.at }; public func distance(to o: Self) -> Int { o.at - at }; public func advanced(by n: Int) -> Self { Self(at: at + n) } }
        public struct TypographicBounds: Equatable, Sendable {
            public var origin = CGPoint.zero, width: CGFloat = 0, ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
            public init() {}
            public var rect: CGRect { CGRect(x: origin.x, y: origin.y - ascent, width: width, height: ascent + descent) }
        }
        public struct Line: RandomAccessCollection, Equatable, @unchecked Sendable {
            let of: LaidLine
            var moved = CGSize.zero
            public static func == (a: Self, b: Self) -> Bool { a.origin == b.origin && (a.of === b.of || a.of.line.range == b.of.line.range && a.of.text.isEqual(to: b.of.text)) }
            public var origin: CGPoint { get { CGPoint(x: of.origin.x + moved.width, y: of.origin.y + moved.height) } set { moved = CGSize(width: newValue.x - of.origin.x, height: newValue.y - of.origin.y) } }
            public var startIndex: Int { 0 }
            public var endIndex: Int { of.runs.count }
            public subscript(i: Int) -> Run { Run(line: self, at: i) }
            public var typographicBounds: TypographicBounds { var b = of.bounds(of.all, of: nil); b.origin = origin; return b }
        }
        /// Letters beside each other that look alike.
        public struct Run: RandomAccessCollection, Equatable, @unchecked Sendable {
            let line: Line, at: Int
            var units: Range<Int> { line.of.runs[at].range }
            var letters: [Int] { line.of.runs[at].letters }
            public var startIndex: Int { 0 }
            public var endIndex: Int { letters.count }
            public subscript(i: Int) -> RunSlice { RunSlice(run: self, indices: i..<i + 1) }
            public subscript(r: Range<Int>) -> RunSlice { RunSlice(run: self, indices: r) }
            public subscript<T: TextAttribute>(key: T.Type) -> T? { line.of.note(ObjectIdentifier(key), at: units.lowerBound) as? T }
            public var typographicBounds: TypographicBounds { self[0..<letters.count].typographicBounds }
            public var layoutDirection: LayoutDirection { line.of.runs[at].isLeftward ? .rightToLeft : .leftToRight }
            public var characterIndices: [CharacterIndex] { self[0..<letters.count].characterIndices }
        }
        /// Some letters of a run.
        public struct RunSlice: RandomAccessCollection, Equatable, @unchecked Sendable {
            public var run: Run, indices: Range<Int>
            public init(run: Run, indices: Range<Int>) { (self.run, self.indices) = (run, indices) }
            public var startIndex: Int { indices.lowerBound }
            public var endIndex: Int { indices.upperBound }
            public subscript(i: Int) -> RunSlice { RunSlice(run: run, indices: i..<i + 1) }
            public subscript(r: Range<Int>) -> RunSlice { RunSlice(run: run, indices: r) }
            public subscript<T: TextAttribute>(key: T.Type) -> T? { run[key] }
            /// The letters of a run that is read from the right come from the left, as they are seen.
            var units: Range<Int> {
                let all = run.letters
                if run.layoutDirection == .rightToLeft { return (indices.upperBound > all.count || indices.isEmpty ? run.units.lowerBound : all[indices.upperBound - 1])..<(indices.lowerBound > 0 && indices.lowerBound <= all.count ? all[indices.lowerBound - 1] : run.units.upperBound) }
                func unit(_ i: Int) -> Int { i < all.count ? all[i] : run.units.upperBound }
                return unit(indices.lowerBound)..<unit(indices.upperBound)
            }
            public var typographicBounds: TypographicBounds {
                let l = run.line.of
                var b = l.bounds(units, of: l.font(at: run.units.lowerBound))
                b.origin.x += run.line.moved.width
                b.origin.y += run.line.moved.height
                return b
            }
            public var characterIndices: [CharacterIndex] { indices.map { CharacterIndex(at: run.letters[$0]) } }
        }
        let lines: [Line]
        public let isTruncated: Bool
        public var startIndex: Int { 0 }
        public var endIndex: Int { lines.count }
        public subscript(i: Int) -> Line { lines[i] }
    }
    /// The lines of all texts of a view, each with the place of its first corner.
    public struct LayoutKey: PreferenceKey {
        public struct AnchoredLayout: @unchecked Sendable, Equatable { public var origin: Anchor<CGPoint>, layout: Layout }
        public static let defaultValue: [AnchoredLayout] = []
        public static func reduce(value: inout [AnchoredLayout], nextValue: () -> [AnchoredLayout]) { value += nextValue() }
    }
}
public protocol TextAttribute {}
public struct TextProxy {
    let box: TextBox
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { MainActor.assumeIsolated { box.plain(p) } }
}
public protocol TextRenderer: Animatable { func draw(layout: Text.Layout, in ctx: inout GraphicsContext); func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize; var displayPadding: EdgeInsets { get } }
extension TextRenderer { public func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize { text.sizeThatFits(proposal) }; public var displayPadding: EdgeInsets { EdgeInsets() } }

/// Who draws the texts in a part of the tree.
extension EnvironmentValues { var renderer: (any TextRenderer)? { told("textRenderer") } }

extension TextBox {
    /// Its lines, where they are in it.
    func layout() -> Text.Layout {
        let e = env, (text, all) = drawn(proposal), width = spot.width
        let lines = all.aligned(width, e.multilineTextAlignment == .center ? 0.5 : (e.multilineTextAlignment == .trailing) != turned ? 1 : 0, room: proposal.width)
        return Text.Layout(lines: lines.lines.enumerated().map { n, line in
            let k = max(1, e.displayScale), at = CGPoint(x: line.x, y: (lines.lines[0].baseline * k).rounded() / k + line.baseline - lines.lines[0].baseline)
            if n == lines.lines.count - 1, line.gone != nil {
                let (cut, one) = text.ending(lines, line, e.words)
                if let own = one.lines.first { return Text.Layout.Line(of: LaidLine(cut, one, own, at: at, e.words, e, spot.size)) }
            }
            return Text.Layout.Line(of: LaidLine(text, lines, line, at: at, e.words, e, spot.size))
        }, isTruncated: lines.truncated)
    }
    /// The app draws the words, in the room of the view and what it says it needs around it.
    func drawn(by r: any TextRenderer, _ pen: Pen) {
        let now = frame, origin = CGPoint(x: pen.snap(now.midX - spot.width / 2), y: pen.snap(now.midY - spot.height / 2)), more = r.displayPadding
        var c = GraphicsContext()
        c.environment = env
        r.draw(layout: layout(), in: &c)
        pen.list.save()
        pen.list.clip(.rect(CGRect(x: origin.x - (turned ? more.trailing : more.leading), y: origin.y - more.top, width: spot.width + more.leading + more.trailing, height: spot.height + more.top + more.bottom)))
        pen.list.transform(CGAffineTransform(translationX: origin.x, y: origin.y))
        GraphicsContext.write(c.marks.all, pen, env, in: CGRect(origin: .zero, size: spot.size))
        pen.list.restore()
    }
}
extension LaidLine {
    /// Some of its letters, where they are once the line is moved by so much.
    @MainActor func write(_ r: Range<Int>, _ moved: CGSize, _ pen: Pen) {
        let d = pen.dye(ForegroundStyle(), env), room = CGRect(origin: .zero, size: size), k = max(1, env.displayScale)
        for one in d.shadows { pen.list.layer(filters: [.shadow(CGSize(width: one.x, height: one.y), one.radius, one.color.resolve(in: env).cgColor)]) }
        if d.share < 1 || d.blend != .normal { pen.list.layer(opacity: d.share, blend: d.blend.core) }
        // A hyphen that is drawn by itself is a word of its own.
        let alone = line.hyphen != nil && r.lowerBound >= line.range.upperBound, sign = alone ? NSAttributedString(string: "-", attributes: text.attributes(at: line.range.upperBound - 1, effectiveRange: nil)) : text, all = alone ? sign.lines(font: font) : lines
        var line = alone ? all.lines[0] : line, r = alone ? 0..<1 : r
        if !alone { if r.upperBound <= line.range.upperBound { line.hyphen = nil }; r = r.clamped(to: line.range) }
        sign.write(r, of: line, in: all, stop: r.upperBound < line.range.upperBound ? all.pens[r.upperBound] : max(line.width, all.pens[line.range.upperBound - 1]), at: CGPoint(x: origin.x + moved.width + (alone ? self.line.hyphen ?? 0 : 0), y: ((origin.y + moved.height) * k).rounded() / k), font: font, ink: d.ink(room), tint: env.dye(TintShapeStyle()).color, room: room, into: pen.list)
        if d.share < 1 || d.blend != .normal { pen.list.restore() }
        for _ in d.shadows { pen.list.restore() }
    }
}
