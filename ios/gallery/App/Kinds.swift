import CoreText
import SwiftUI
import UIKit

/// Kinds of layers: words, copies, a room of three dimensions, a part of something larger.
final class KindsView: UIView {
    private var notes: [(String, CGPoint)] = []
    private func put(_ l: CALayer, _ r: CGRect, _ ground: UIColor? = UIColor(white: 0.92, alpha: 1)) {
        l.frame = r
        l.contentsScale = 3
        if let ground { l.backgroundColor = ground.cgColor }
        layer.addSublayer(l)
    }
    private func words(_ s: Any, _ size: CGFloat = 17, _ how: (CATextLayer) -> Void = { _ in }) -> CATextLayer {
        let l = CATextLayer()
        (l.string, l.fontSize, l.foregroundColor) = (s, size, UIColor.black.cgColor)
        how(l)
        return l
    }
    private func plane(_ c: UIColor, _ size: CGFloat = 70) -> CALayer {
        let l = CALayer()
        (l.backgroundColor, l.bounds) = (c.cgColor, CGRect(x: 0, y: 0, width: size, height: size))
        return l
    }
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        let long = "The quick brown fox jumps over the lazy dog and sleeps"
        put(words("Plain words"), CGRect(x: 16, y: 10, width: 110, height: 30))
        put(words("Helvetica") { $0.font = "Helvetica" as CFString }, CGRect(x: 136, y: 10, width: 110, height: 30))
        put(words("A UIFont") { $0.font = UIFont.systemFont(ofSize: 30, weight: .heavy) }, CGRect(x: 256, y: 10, width: 110, height: 30))
        put(words(long) { $0.isWrapped = true }, CGRect(x: 16, y: 50, width: 110, height: 70))
        put(words(long) { $0.isWrapped = true; $0.alignmentMode = .center }, CGRect(x: 136, y: 50, width: 110, height: 70))
        put(words(long) { $0.isWrapped = true; $0.alignmentMode = .justified; $0.truncationMode = .end }, CGRect(x: 256, y: 50, width: 110, height: 70))
        for (i, m) in [CATextLayerTruncationMode.none, .start, .middle, .end].enumerated() { put(words(long) { $0.truncationMode = m }, CGRect(x: 16 + CGFloat(i) * 92, y: 130, width: 84, height: 24)) }
        for (i, m) in [CATextLayerAlignmentMode.natural, .left, .center, .right].enumerated() { put(words("side") { $0.alignmentMode = m }, CGRect(x: 16 + CGFloat(i) * 92, y: 162, width: 84, height: 24)) }
        let many = NSMutableAttributedString(string: "Small and ", attributes: [.font: UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor.red])
        many.append(NSAttributedString(string: "large", attributes: [.font: UIFont.boldSystemFont(ofSize: 24), .foregroundColor: UIColor.blue]))
        put(words(many), CGRect(x: 16, y: 196, width: 170, height: 36))
        let plain = words("At one px"), sized = words("Its own size")
        put(plain, CGRect(x: 196, y: 196, width: 80, height: 36))
        plain.contentsScale = 1
        put(sized, CGRect(origin: CGPoint(x: 286, y: 196), size: sized.preferredFrameSize()))

        let row = CAReplicatorLayer(), bar = plane(.red, 20)
        put(row, CGRect(x: 16, y: 244, width: 180, height: 60))
        bar.frame = CGRect(x: 8, y: 20, width: 20, height: 20)
        row.addSublayer(bar)
        (row.instanceCount, row.instanceTransform) = (6, CATransform3DMakeTranslation(28, 0, 0))
        (row.instanceGreenOffset, row.instanceBlueOffset, row.instanceAlphaOffset) = (0.2, 0.1, -0.15)
        let pale = CAReplicatorLayer(), white = plane(.white, 20)
        put(pale, CGRect(x: 206, y: 244, width: 180, height: 60), .black)
        white.frame = CGRect(x: 8, y: 20, width: 20, height: 20)
        pale.addSublayer(white)
        (pale.instanceCount, pale.instanceTransform, pale.instanceColor) = (6, CATransform3DMakeTranslation(28, 0, 0), UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1).cgColor)
        (pale.instanceRedOffset, pale.instanceGreenOffset, pale.instanceBlueOffset) = (-0.15, -0.1, 0.15)

        let ring = CAReplicatorLayer(), spoke = plane(.black, 6)
        put(ring, CGRect(x: 16, y: 314, width: 90, height: 90))
        (spoke.frame, spoke.cornerRadius) = (CGRect(x: 42, y: 8, width: 6, height: 20), 3)
        ring.addSublayer(spoke)
        (ring.instanceCount, ring.instanceTransform, ring.instanceAlphaOffset) = (12, CATransform3DMakeRotation(.pi / 6, 0, 0, 1), -0.07)
        let grid = CAReplicatorLayer(), line = CAReplicatorLayer(), dot = plane(.systemGreen, 10)
        put(grid, CGRect(x: 116, y: 314, width: 90, height: 90))
        line.frame = CGRect(x: 0, y: 0, width: 90, height: 20)
        dot.frame = CGRect(x: 6, y: 6, width: 10, height: 10)
        line.addSublayer(dot)
        grid.addSublayer(line)
        (line.instanceCount, line.instanceTransform, grid.instanceCount, grid.instanceTransform) = (5, CATransform3DMakeTranslation(16, 0, 0), 5, CATransform3DMakeTranslation(0, 16, 0))

        for (i, kind) in [CATransformLayer(), CALayer()].enumerated() {
            let room = CALayer(), all = kind
            put(room, CGRect(x: 216 + CGFloat(i) * 88, y: 314, width: 82, height: 90))
            var far = CATransform3DIdentity
            far.m34 = -1 / 250
            room.sublayerTransform = far
            all.frame = room.bounds
            room.addSublayer(all)
            for (z, c) in [(CGFloat(-25), UIColor.red), (25, .blue)] {
                let p = plane(c.withAlphaComponent(0.7), 50)
                p.position = CGPoint(x: 41, y: 45)
                p.transform = CATransform3DMakeTranslation(0, 0, z)
                all.addSublayer(p)
            }
            all.transform = CATransform3DMakeRotation(0.9, 0, 1, 0)
        }

        let part = CAScrollLayer(), large = CAGradientLayer()
        put(part, CGRect(x: 16, y: 414, width: 90, height: 60))
        part.masksToBounds = true
        large.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        large.colors = [UIColor.red.cgColor, UIColor.yellow.cgColor, UIColor.blue.cgColor]
        part.addSublayer(large)
        part.scroll(to: CGPoint(x: 20, y: 90))

        func say(_ s: String, _ x: CGFloat, _ y: CGFloat) { notes.append((s, CGPoint(x: x, y: y))) }
        say("seen \(large.visibleRect)", 116, 414)
        for (i, l) in [words("Its own size"), words(long) { $0.isWrapped = true; $0.frame = CGRect(x: 0, y: 0, width: 110, height: 70) }, words("")].enumerated() { let s = l.preferredFrameSize(); say(String(format: "asks for %.3f x %.3f", s.width, s.height), 116, 430 + CGFloat(i) * 14) }
        let k = CATextLayer()
        say("\(k.fontSize) \(k.isWrapped) \(k.truncationMode.rawValue) \(k.alignmentMode.rawValue) \(k.allowsFontSubpixelQuantization) \(k.string == nil)", 116, 472)
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ r: CGRect) { for (s, p) in notes { (s as NSString).draw(at: p, withAttributes: [.font: UIFont.systemFont(ofSize: 10)]) } }
}

/// Lines and columns by CoreText, and what it says of them.
final class FramesView: UIView {
    override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .white; contentMode = .redraw }
    required init?(coder: NSCoder) { nil }
    override func draw(_ r: CGRect) {
        let ctx = UIGraphicsGetCurrentContext()!, high = bounds.height
        var y: CGFloat = 250
        func say(_ s: String) { (s as NSString).draw(at: CGPoint(x: 16, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 10)]); y += 13 }
        // Those of no colour say what CoreText takes for them.
        func text(_ s: String, _ size: CGFloat = 17, _ p: NSParagraphStyle? = nil, _ c: UIColor? = .black) -> NSAttributedString {
            var all: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: size), .paragraphStyle: p ?? NSParagraphStyle.default]
            all[.foregroundColor] = c
            return NSAttributedString(string: s, attributes: all)
        }
        func column(_ s: NSAttributedString, _ r: CGRect) -> CTFrame {
            UIColor(white: 0.92, alpha: 1).setFill()
            UIRectFill(r)
            let f = CTFramesetterCreateFrame(CTFramesetterCreateWithAttributedString(s), CFRange(location: 0, length: 0), CGPath(rect: CGRect(x: r.minX, y: high - r.maxY, width: r.width, height: r.height), transform: nil), nil)
            ctx.saveGState()
            ctx.translateBy(x: 0, y: high)
            ctx.scaleBy(x: 1, y: -1)
            ctx.textMatrix = .identity
            CTFrameDraw(f, ctx)
            ctx.restoreGState()
            return f
        }
        func lines(_ f: CTFrame) -> String {
            let all = CTFrameGetLines(f) as! [CTLine]
            var at = [CGPoint](repeating: .zero, count: all.count)
            CTFrameGetLineOrigins(f, CFRange(location: 0, length: 0), &at)
            return zip(all, at).map { l, p in let r = CTLineGetStringRange(l); return String(format: "%d+%d %.2f,%.2f", r.location, r.length, p.x, p.y) }.joined(separator: "  ")
        }
        let long = "The quick brown fox jumps over the lazy dog and sleeps in the shade of a tree"
        let (spaced, middle) = (NSMutableParagraphStyle(), NSMutableParagraphStyle())
        (spaced.lineSpacing, spaced.paragraphSpacing, spaced.firstLineHeadIndent, spaced.headIndent) = (4, 8, 20, 6)
        (middle.alignment, middle.lineHeightMultiple) = (.center, 1.3)
        let a = column(text(long, 17, nil, nil), CGRect(x: 16, y: 10, width: 115, height: 110)), b = column(text("One paragraph that is long\nand another one", 17, spaced), CGRect(x: 141, y: 10, width: 115, height: 110)), c = column(text(long, 13, middle), CGRect(x: 266, y: 10, width: 115, height: 110))
        for f in [a, b, c] { let s = CTFrameGetVisibleStringRange(f); say("\(s.location)+\(s.length): \(lines(f))") }
        let setter = CTFramesetterCreateWithAttributedString(text(long))
        for w in [115.0, 200, 10_000] {
            var fits = CFRange()
            let s = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(location: 0, length: 0), nil, CGSize(width: w, height: 60), &fits)
            say(String(format: "in %.0f: %.3f x %.3f, %d+%d", w, s.width, s.height, fits.location, fits.length))
        }
        func line(_ l: CTLine?, _ y: CGFloat) {
            guard let l else { return say("no line") }
            ctx.saveGState()
            ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            ctx.textPosition = CGPoint(x: 16, y: y)
            CTLineDraw(l, ctx)
            ctx.restoreGState()
            var (up, down, more) = (CGFloat.zero, CGFloat.zero, CGFloat.zero)
            let w = CTLineGetTypographicBounds(l, &up, &down, &more), at = CTLineGetStringRange(l)
            say(String(format: "%.3f wide, %.3f %.3f %.3f, %d+%d, %d letters, %.3f at the end", w, up, down, more, at.location, at.length, CTLineGetGlyphCount(l), CTLineGetTrailingWhitespaceWidth(l)))
        }
        let whole = CTLineCreateWithAttributedString(text(long)), dots = CTLineCreateWithAttributedString(text("\u{2026}"))
        for (i, kind) in [CTLineTruncationType.end, .middle, .start].enumerated() { line(CTLineCreateTruncatedLine(whole, 240, kind, dots), 145 + CGFloat(i) * 22) }
        line(CTLineCreateJustifiedLine(CTLineCreateWithAttributedString(text("A line as wide as it may be")), 1, 300), 211)
        line(CTLineCreateWithAttributedString(text("With spaces after it   ", 17, nil, nil)), 233)
        let some = CTLineCreateWithAttributedString(text("caret")), set = CTTypesetterCreateWithAttributedString(text(long))
        say((0...5).map { String(format: "%.3f", CTLineGetOffsetForStringIndex(some, $0, nil)) }.joined(separator: " "))
        say([0.0, 5, 12, 30, 90].map { "\(CTLineGetStringIndexForPosition(some, CGPoint(x: $0, y: 0)))" }.joined(separator: " "))
        say([CTLineBoundsOptions(), .excludeTypographicLeading, .useOpticalBounds].map { let r = CTLineGetBoundsWithOptions(some, $0); return String(format: "%.3f %.3f %.3f %.3f", r.minX, r.minY, r.width, r.height) }.joined(separator: " | "))
        say([0.0, 0.5, 1].map { String(format: "%.3f", CTLineGetPenOffsetForFlush(some, $0, 100)) }.joined(separator: " "))
        say([40.0, 100, 115, 400].map { "\(CTTypesetterSuggestLineBreak(set, 0, $0)) \(CTTypesetterSuggestClusterBreak(set, 0, $0))" }.joined(separator: " | "))
    }
}
