import CoreGraphics
import Foundation

// Words marked as with a pen (textHighlightStyle): a ground that goes around them from line to line with round corners, and letters in its colour.
extension NSAttributedString.TextHighlightColorScheme {
    /// The one that is asked for by name; the usual one is a text view's own.
    var color: UIColor? {
        switch self {
        case .purple: .systemPurple
        case .pink: .systemPink
        case .orange: .systemOrange
        case .mint: .systemMint
        case .blue: .systemBlue
        default: nil
        }
    }
}
extension UITextView {
    /// What of the text is marked, and what its letters and its ground look like
    private func marked(_ r: NSRange) -> [(range: NSRange, front: UIColor?, ground: UIColor)] {
        var all: [(range: NSRange, front: UIColor?, ground: UIColor)] = []
        guard let usual = textHighlightAttributes else { return [] }
        textStorage.enumerateAttributes(in: NSIntersectionRange(r, NSRange(location: 0, length: textStorage.length)), options: []) { a, r, _ in
            guard a[.textHighlightStyle] != nil else { return }
            let named = (a[.textHighlightColorScheme] as? NSAttributedString.TextHighlightColorScheme ?? (a[.textHighlightColorScheme] as? String).map { .init($0) })?.color, front = named ?? usual[.foregroundColor] as? UIColor
            let ground = (named == nil ? usual[.backgroundColor] as? UIColor : nil) ?? (front ?? tintColor).resolvedColor(with: traitCollection).withAlphaComponent(0.15)
            if let l = all.last, NSMaxRange(l.range) == r.location, l.front == front, l.ground == ground { all[all.count - 1].range.length += r.length } else { all.append((r, front, ground)) }
        }
        return all
    }
    /// The colours of their letters
    func markedLetters() -> [(range: NSRange, a: [NSAttributedString.Key: Any])] { marked(NSRange(location: 0, length: textStorage.length)).compactMap { one in one.front.map { (one.range, [.foregroundColor: $0]) } } }
    func ground(_ r: NSRange, at p: CGPoint, in ctx: CGContext) {
        // The pieces of each line from left to right; those that touch are one in form, whatever their colours are.
        typealias Row = (y: CGFloat, height: CGFloat, from: CGFloat, to: CGFloat, parts: [(from: CGFloat, to: CGFloat, color: UIColor)])
        var rows: [Row] = []
        for one in marked(r) {
            for s in laying.segments(one.range, toTheEdge: false) where s.rect.width > 0 {
                let a = s.rect.minX + p.x, b = s.rect.maxX + p.x, y = s.rect.minY + p.y
                if let i = rows.lastIndex(where: { $0.y == y && a <= $0.to + 0.01 && b >= $0.from - 0.01 }) { (rows[i].from, rows[i].to) = (min(rows[i].from, a), max(rows[i].to, b)); rows[i].parts.append((a, b, one.ground)) }
                else { rows.append((y, s.rect.height, a, b, [(a, b, one.ground)])) }
            }
        }
        let isLast = laying.extraLineFragmentRect.isEmpty && r.location + r.length >= textStorage.length
        for (one, path) in zip(rows, Self.grounds(rows.map { ($0.y, $0.height, $0.from - 2, $0.to + 2) }, isLast: isLast)) {
            ctx.saveGState()
            ctx.addPath(path)
            ctx.clip()
            for (n, c) in one.parts.enumerated() {
                let a = n == 0 ? c.from - 8 : c.from, b = n == one.parts.count - 1 ? c.to + 8 : c.to
                ctx.setFillColor(c.color.resolvedColor(with: traitCollection).cgColor)
                ctx.fill(CGRect(x: a, y: one.y, width: b - a, height: one.height))
            }
            ctx.restoreGState()
        }
    }
    /// The ground of each of some lines, which are one shape where they touch. `isLast`: the lowest ends as if another of its width came, as the last line of a text does.
    static func grounds(_ rows: [(y: CGFloat, height: CGFloat, from: CGFloat, to: CGFloat)], isLast: Bool) -> [CGPath] {
        let end = isLast ? rows.map { $0.y }.max() : nil
        return rows.map { one in
            let over = rows.first { abs($0.y + $0.height - one.y) < 0.01 && $0.from < one.to && $0.to > one.from }, under = rows.first { abs(one.y + one.height - $0.y) < 0.01 && $0.from < one.to && $0.to > one.from }
            return outline(one.from, one.to, one.y, one.y + one.height, over.map { ($0.from, $0.to) }, under.map { ($0.from, $0.to) } ?? (end == one.y ? (one.from, one.to) : nil))
        }
    }
    /// A line's ground: round where it ends, and hollow where the line over it or under it goes on farther.
    private static func outline(_ a: CGFloat, _ b: CGFloat, _ top: CGFloat, _ bottom: CGFloat, _ over: (CGFloat, CGFloat)?, _ under: (CGFloat, CGFloat)?) -> CGPath {
        // How round a corner is, and less than nothing where it is hollow.
        func round(_ more: CGFloat?) -> CGFloat { guard let more else { return 4 }; return more > 0.01 ? min(4, max(1, more)) : -min(4, max(1, -more - 4)) }
        let lt = round(over.map { $0.0 - a }), rt = round(over.map { b - $0.1 }), rb = round(under.map { b - $0.1 }), lb = round(under.map { $0.0 - a }), p = CGMutablePath()
        p.move(to: CGPoint(x: a + lt, y: top))
        p.addLine(to: CGPoint(x: b - rt, y: top))
        p.addArc(tangent1End: CGPoint(x: b, y: top), tangent2End: CGPoint(x: b, y: bottom), radius: abs(rt))
        p.addLine(to: CGPoint(x: b, y: bottom - abs(rb)))
        p.addArc(tangent1End: CGPoint(x: b, y: bottom), tangent2End: CGPoint(x: b - rb, y: bottom), radius: abs(rb))
        p.addLine(to: CGPoint(x: a + lb, y: bottom))
        p.addArc(tangent1End: CGPoint(x: a, y: bottom), tangent2End: CGPoint(x: a, y: top), radius: abs(lb))
        p.addLine(to: CGPoint(x: a, y: top + abs(lt)))
        p.addArc(tangent1End: CGPoint(x: a, y: top), tangent2End: CGPoint(x: a + lt, y: top), radius: abs(lt))
        p.closeSubpath()
        return p
    }
}
