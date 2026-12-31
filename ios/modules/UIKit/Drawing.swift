import CoreGraphics
import QuartzCore

// How views, pictures and words look.

// MARK: Words

extension NSAttributedString {
    /// Writes laid out lines, whose top left corner is at `p`. `mode` says what a line that is cut off ends in; `room` is how wide it may be.
    @_spi(Modules) @MainActor public func write(_ t: TextLines, at p: CGPoint, font usual: UIFont, color: CGColor, tint: CGColor? = nil, mode: NSLineBreakMode = .byTruncatingTail, room: CGFloat = .infinity, into list: DisplayList) {
        guard length > 0 else { return }
        let units = Array(string.utf16)
        for (n, line) in t.lines.enumerated() where !line.range.isEmpty {
            let x = p.x + line.x, y = p.y + line.baseline
            if n == t.lines.count - 1, t.truncated, mode != .byClipping { cut(t, line, mode, room, CGPoint(x: x, y: y), usual, color, tint, into: list); continue }
            write(units, line.range, { t.pens[$0] }, end: line.width, x, y, usual, color, tint, line, into: list)
        }
    }
    /// The last line of a text that goes on: as much as there is room for, and an ellipsis where the rest is missing.
    @MainActor private func cut(_ t: TextLines, _ line: TextLines.Line, _ mode: NSLineBreakMode, _ room: CGFloat, _ p: CGPoint, _ usual: UIFont, _ color: CGColor, _ tint: CGColor?, into list: DisplayList) {
        let whole = Array(string.utf16), end = whole[line.range].firstIndex { $0 == 10 || $0 == 0x2029 || $0 == 13 || $0 == 0x2028 } ?? line.range.upperBound, all = line.range.lowerBound..<end
        let font = attribute(.font, at: max(all.lowerBound, min(length, end) - 1), effectiveRange: nil) as? UIFont ?? usual, dots = font.advance(0x2026), most = min(room, max(line.width, dots)) - dots
        var front = all.lowerBound, back = end, wide: CGFloat = 0
        if mode == .byTruncatingHead { while back > front, wide + t.advances[back - 1] <= most + 0.01 { back -= 1; wide += t.advances[back] } }
        else {
            let half = mode == .byTruncatingMiddle ? most / 2 : most
            while front < end, wide + t.advances[front] <= half + 0.01 { wide += t.advances[front]; front += 1 }
            if mode == .byTruncatingMiddle { while back > front, wide + t.advances[back - 1] <= most + 0.01 { back -= 1; wide += t.advances[back] } } else { back = end }
        }
        // A letter of two units, or an accent, isn't parted from its letter; and no space is left before the dots.
        while front > all.lowerBound, front < end, t.advances[front] == 0 { front -= 1 }
        while back < end, t.advances[back] == 0 { back += 1 }
        while front > all.lowerBound, whole[front - 1] == 0x20 { front -= 1 }
        let m = NSMutableAttributedString(attributedString: attributedSubstring(from: NSRange(location: all.lowerBound, length: front - all.lowerBound)))
        var looks = attributes(at: max(all.lowerBound, min(length - 1, front - (front > all.lowerBound ? 1 : 0))), effectiveRange: nil)
        looks[.attachment] = nil
        m.append(NSAttributedString(string: "\u{2026}", attributes: looks))
        if mode != .byTruncatingTail, back < end { m.append(attributedSubstring(from: NSRange(location: back, length: end - back))) }
        m.removeAttribute(.paragraphStyle, range: NSRange(location: 0, length: m.length))
        let one = m.lines(font: usual)
        m.write(one, at: CGPoint(x: p.x, y: p.y - (one.lines.first?.baseline ?? 0)), font: usual, color: color, tint: tint, into: list)
    }
    /// A part of one line of a text view, on its baseline. A background has been drawn before.
    @MainActor func write(_ t: TextLines, _ line: TextLines.Line, _ range: Range<Int>, at p: CGPoint, room: CGFloat, hides: [NSLayoutManager.GlyphProperty]?, into list: DisplayList) {
        if t.truncated, line.range == t.lines.last?.range { return cut(t, line, .byTruncatingTail, room, p, .systemFont(ofSize: 12), .black, nil, into: list) }
        let units = Array(string.utf16)
        var at = range.lowerBound
        while at < range.upperBound {
            var r = NSRange()
            var a = attributes(at: at, effectiveRange: &r)
            let to = min(range.upperBound, max(at + 1, NSMaxRange(r)))
            a[.backgroundColor] = nil
            // Letters that a delegate took out show nothing.
            if let hides { var i = at; while i < to { let gone = i < hides.count && hides[i].contains(.null); var k = i; while k < to, (k < hides.count && hides[k].contains(.null)) == gone { k += 1 }; if !gone { write(a, units, i..<k, { t.pens[$0] }, stop: k < t.pens.count && k < line.range.upperBound ? t.pens[k] : line.width, p.x, p.y, .systemFont(ofSize: 12), .black, nil, line, into: list) }; i = k } }
            else { write(a, units, at..<to, { t.pens[$0] }, stop: to < line.range.upperBound ? t.pens[to] : line.width, p.x, p.y, .systemFont(ofSize: 12), .black, nil, line, into: list) }
            at = to
        }
    }
    @MainActor private func write(_ units: [UInt16], _ range: Range<Int>, _ pens: (Int) -> CGFloat, end: CGFloat, _ x: CGFloat, _ y: CGFloat, _ usual: UIFont, _ color: CGColor, _ tint: CGColor?, _ line: TextLines.Line, into list: DisplayList) {
        var at = range.lowerBound
        while at < range.upperBound {
            var r = NSRange()
            let a = attributes(at: at, effectiveRange: &r), to = min(range.upperBound, max(at + 1, NSMaxRange(r)))
            write(a, units, at..<to, { pens($0) }, stop: to < range.upperBound ? pens(to) : end, x, y, usual, color, tint, line, into: list)
            at = to
        }
    }
    /// Letters that are written alike.
    @MainActor private func write(_ a: [NSAttributedString.Key: Any], _ units: [UInt16], _ range: Range<Int>, _ pens: (Int) -> CGFloat, stop: CGFloat, _ x: CGFloat, _ y: CGFloat, _ usual: UIFont, _ color: CGColor, _ tint: CGColor?, _ line: TextLines.Line, into list: DisplayList) {
        func ink(_ v: Any?) -> CGColor? { (v as? UIColor)?.cgColor ?? v.flatMap { type(of: $0) == CGColor.self ? ($0 as! CGColor) : nil } }
        func number(_ k: NSAttributedString.Key) -> CGFloat { CGFloat(CoreGraphics.number(a[k]) ?? 0) }
        let font = a[.font] as? UIFont ?? usual, from = pens(range.lowerBound), y = y - number(.baselineOffset), px = 1 / max(1, UITraitCollection.current.displayScale)
        if let back = ink(a[.backgroundColor]) { list.fill(.rect(CGRect(x: x + from, y: y - line.ascent, width: stop - from, height: line.ascent + line.descent)), .color(back)) }
        let shadow = a[.shadow] as? NSShadow, shade = shadow.flatMap { ink($0.shadowColor ?? UIColor(white: 0, alpha: 1 / 3)) }
        if let shadow, let shade { list.layer(filters: [.shadow(shadow.shadowOffset, shadow.shadowBlurRadius / 2, shade)]) }
        if let one = a[.attachment] as? NSTextAttachment {
            let b = one.attachmentBounds(for: nil, proposedLineFragment: CGRect(x: 0, y: 0, width: 1e7, height: 0), glyphPosition: .zero, characterIndex: range.lowerBound)
            one.image?.write(into: list, in: CGRect(x: x + from + b.minX, y: y - b.maxY, width: b.width, height: b.height), tint: ink(a[.foregroundColor]) ?? color)
        }
        let main = ink(a[.foregroundColor]) ?? (a[.link] != nil ? tint ?? UIColor.tintColor.cgColor : color)
        // Lines under words: as thick as the font says, to whole px, and below the letters.
        func rule(_ style: Int, _ c: CGColor, _ middle: CGFloat, _ thick: CGFloat) {
            guard style & 0xF != 0 else { return }
            let h = max(px, ((style & 2 != 0 ? 2 * thick : thick) / px).rounded() * px), top = ((middle - h / 2) / px).rounded() * px, dash: [CGFloat] = [[], [1, 1], [3, 1.5], [4, 1.5, 1, 1.5], [4, 1.5, 1, 1.5, 1, 1.5]][min(4, style >> 8 & 7)].map { $0 * h }
            for k in 0..<(style & 8 != 0 ? 2 : 1) {
                let y = top + 2 * h * CGFloat(k)
                if dash.isEmpty { list.fill(.rect(CGRect(x: x + from, y: y, width: stop - from, height: h)), .color(c)) }
                else { let p = CGMutablePath(); p.move(to: CGPoint(x: x + from, y: y + h / 2)); p.addLine(to: CGPoint(x: x + stop, y: y + h / 2)); list.stroke(.path(p), .color(c), ListLine(h, dash: dash)) }
            }
        }
        let under = Int(number(.underlineStyle)), through = Int(number(.strikethroughStyle))
        rule(under, ink(a[.underlineColor]) ?? main, y - CTFontGetUnderlinePosition(font), CTFontGetUnderlineThickness(font))
        let width = number(.strokeWidth)
        if width <= 0 { font.write(units[range], pens: pens, x: x, y: y, ink: .color(main), into: list) }
        if width != 0 { font.write(units[range], pens: pens, x: x, y: y, ink: .color(ink(a[.strokeColor]) ?? main), line: abs(width) * font.pointSize / 100, into: list) }
        rule(through, ink(a[.strikethroughColor]) ?? main, y - font.xHeight / 2, CTFontGetUnderlineThickness(font))
        if shade != nil { list.restore() }
    }
    /// Draws them into the context that is drawn in; without one nothing, as on an iPhone.
    @MainActor func drawLines(_ t: TextLines, at p: CGPoint, mode: NSLineBreakMode, room: CGFloat = .infinity) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let list = DisplayList()
        write(t, at: p, font: .systemFont(ofSize: 12), color: .black, mode: mode, room: room, into: list)
        ctx.add(.list(list))
    }
}

// MARK: Pictures

extension UIImage {
    /// Which way up it is, as files count it.
    nonisolated var exif: Int { switch imageOrientation { case .up: 1; case .upMirrored: 2; case .down: 3; case .downMirrored: 4; case .leftMirrored: 5; case .right: 6; case .rightMirrored: 7; case .left: 8 } }
    /// Writes it into a room, stretched to fill it. `tint` colours what is only a shape.
    @_spi(Modules) @MainActor public func write(into list: DisplayList, in r: CGRect, tint: CGColor? = nil, blend: CGBlendMode = .normal, opacity: CGFloat = 1, quality: CGInterpolationQuality = .default) {
        guard !r.isEmpty else { return }
        let ink = self.tint?.cgColor ?? tint
        switch own {
        case .none: return
        case .symbol(let name): Symbol(name).write(into: list, in: r, look: symbolLook, .color((ink ?? .black).copy(alpha: (ink ?? .black).alpha * opacity)!), blend: blend)
        case .pixels, .marks:
            guard let image = cgImage else { return }
            let shape = renderingMode == .alwaysTemplate || self.tint != nil && renderingMode != .alwaysOriginal
            if let edges, let stretch = edges.pieces(size, r) { for (from, to) in stretch { list.image(image, from: CGRect(x: from.minX * scale, y: from.minY * scale, width: from.width * scale, height: from.height * scale), to: to, quality: quality, blend: blend, opacity: opacity, tint: shape ? ink : nil) }; return }
            if imageOrientation == .up { return list.image(image, to: r, quality: quality, blend: blend, opacity: opacity, tint: shape ? ink : nil) }
            list.save()
            list.transform(CGImage.upright(exif).concatenating(CGAffineTransform(a: r.width, b: 0, c: 0, d: r.height, tx: r.minX, ty: r.minY)))
            list.image(image, to: CGRect(x: 0, y: 0, width: 1, height: 1), quality: quality, blend: blend, opacity: opacity, tint: shape ? ink : nil)
            list.restore()
        }
    }
    /// Its pixels the right way up, as many as it has or as a size asks for.
    @MainActor func pixels(_ size: CGSize? = nil, scale k: CGFloat? = nil, opaque: Bool = false) -> CGImage? {
        let s = size ?? self.size, k = k ?? scale
        guard s.width > 0, s.height > 0 else { return nil }
        if size == nil, imageOrientation == .up, edges == nil, tint == nil, case .pixels(let c) = own { return c }
        let list = DisplayList()
        list.transform(CGAffineTransform(scaleX: k, y: k))
        write(into: list, in: CGRect(origin: .zero, size: s), quality: .high)
        return list.image(width: max(1, Int((s.width * k).rounded())), height: max(1, Int((s.height * k).rounded())), scale: 1, opaque: opaque)
    }
}
/// The part of a picture that stretches, between edges that keep their size.
nonisolated struct Edges {
    let caps: UIEdgeInsets, tiles: Bool
    func pieces(_ size: CGSize, _ r: CGRect) -> [(CGRect, CGRect)]? {
        let xs = [0, caps.left, size.width - caps.right, size.width], ys = [0, caps.top, size.height - caps.bottom, size.height]
        let us = [r.minX, r.minX + caps.left, r.maxX - caps.right, r.maxX], vs = [r.minY, r.minY + caps.top, r.maxY - caps.bottom, r.maxY]
        var out: [(CGRect, CGRect)] = []
        for i in 0..<3 {
            for k in 0..<3 where xs[i + 1] > xs[i] && ys[k + 1] > ys[k] && us[i + 1] > us[i] && vs[k + 1] > vs[k] {
                let from = CGRect(x: xs[i], y: ys[k], width: xs[i + 1] - xs[i], height: ys[k + 1] - ys[k]), to = CGRect(x: us[i], y: vs[k], width: us[i + 1] - us[i], height: vs[k + 1] - vs[k])
                guard tiles else { out.append((from, to)); continue }
                var y = to.minY
                while y < to.maxY - 0.001 {
                    let h = min(from.height, to.maxY - y)
                    var x = to.minX
                    while x < to.maxX - 0.001 { let w = min(from.width, to.maxX - x); out.append((CGRect(x: from.minX, y: from.minY, width: w, height: h), CGRect(x: x, y: y, width: w, height: h))); x += w }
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
    @_spi(Modules) public func picture(scale: CGFloat, opaque: Bool = false) -> CGImage {
        layer.layoutIfNeeded()
        let list = DisplayList()
        list.transform(CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: -bounds.minX * scale, ty: -bounds.minY * scale))
        layer.writeOwn(into: list, scale: scale)
        return list.image(width: max(1, Int((bounds.width * scale).rounded(.up))), height: max(1, Int((bounds.height * scale).rounded(.up))), scale: 1, opaque: opaque)
    }
    /// Where a picture of a size goes, as `contentMode` says.
    func place(_ s: CGSize) -> CGRect {
        let g: CALayerContentsGravity = switch contentMode {
        case .scaleToFill, .redraw: .resize
        case .scaleAspectFit: .resizeAspect
        case .scaleAspectFill: .resizeAspectFill
        case .center: .center
        case .top: .top
        case .bottom: .bottom
        case .left: .left
        case .right: .right
        case .topLeft: .topLeft
        case .topRight: .topRight
        case .bottomLeft: .bottomLeft
        case .bottomRight: .bottomRight
        }
        return CALayer.place(s, in: bounds, g)
    }
}

/// The turning wheel that says to wait: eight strokes, each fainter than the one before it.
@MainActor func writeSpinner(into list: DisplayList, in r: CGRect, _ color: CGColor, large: Bool) {
    let out: CGFloat = large ? 18.5 : 10, inner: CGFloat = large ? 9 : 5, wide: CGFloat = large ? 4 : 2.35
    for i in 0..<8 {
        let a = CGFloat(i) * .pi / 4 - .pi / 2, p = CGMutablePath()
        p.move(to: CGPoint(x: r.midX + cos(a) * (inner + wide / 2), y: r.midY + sin(a) * (inner + wide / 2)))
        p.addLine(to: CGPoint(x: r.midX + cos(a) * (out - wide / 2), y: r.midY + sin(a) * (out - wide / 2)))
        list.stroke(.path(p), .color(color.copy(alpha: color.alpha * [1, 0.25, 0.32, 0.4, 0.5, 0.6, 0.72, 0.86][i])!), ListLine(wide, cap: .round))
    }
}
