import UIKit
import XCTest

/// What a label does with words that have no room
@MainActor final class LabelTests: XCTestCase {
    private func label(_ w: CGFloat, _ h: CGFloat = 30, _ text: String = "A rather long line of words") -> UILabel { let l = UILabel(frame: CGRect(x: 0, y: 0, width: w, height: h)); l.text = text; return l }
    /// How far its ink goes, from where to where
    private func ink(_ l: UILabel) -> (from: CGFloat, to: CGFloat, top: CGFloat, bottom: CGFloat) {
        let w = Int(l.bounds.width * 3), h = Int(l.bounds.height * 3)
        var px = [UInt8](repeating: 0, count: w * h * 4)
        return px.withUnsafeMutableBytes { b in
            let c = CGContext(data: b.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.translateBy(x: 0, y: CGFloat(h))
            c.scaleBy(x: 3, y: -3)
            l.layer.render(in: c)
            var (x0, x1, y0, y1) = (w, -1, h, -1)
            for y in 0..<h { for x in 0..<w where b[(y * w + x) * 4 + 3] > 40 { (x0, x1, y0, y1) = (min(x0, x), max(x1, x), min(y0, y), max(y1, y)) } }
            return (CGFloat(x0) / 3, CGFloat(x1 + 1) / 3, CGFloat(y0) / 3, CGFloat(y1 + 1) / 3)
        }
    }
    /// Words that may get smaller do until they fit the width and the height, by quarters of a point; what is below the last line that has room isn't there.
    func testWordsGetSmallerUntilTheyFit() {
        for (w, h, lines, k, from, to) in [(60, 60, 0, 0, 6.667, 54), (40, 60, 0, 0.7, 4.667, 56.667), (60, 24, 2, 0, 3, 21.667), (60, 24, 2, 0.7, 7.667, 17), (120, 40, 1, 0, 16, 24.667)] as [(CGFloat, CGFloat, Int, CGFloat, CGFloat, CGFloat)] {
            let l = label(w, h)
            (l.numberOfLines, l.adjustsFontSizeToFitWidth, l.minimumScaleFactor) = (lines, true, k)
            XCTAssertEqual(ink(l).top, from, accuracy: 0.7, "\(w) \(h) \(lines) \(k)")
            XCTAssertEqual(ink(l).bottom, to, accuracy: 0.7, "\(w) \(h) \(lines) \(k)")
        }
        let b = UIButton(type: .system)
        b.setTitle("A rather long line of words", for: .normal)
        (b.frame, b.titleLabel!.adjustsFontSizeToFitWidth) = (CGRect(x: 0, y: 0, width: 90, height: 40), true)
        b.layoutIfNeeded()
        XCTAssertEqual(b.titleLabel!.frame, CGRect(x: 1, y: 16, width: 88, height: 8))
    }
    /// A shadow is a part of the words' size. Where there are several lines it gets no more width than there is.
    func testAShadowTakesRoom() {
        for (x, y, own, fits, top) in [(0, -1, CGSize(width: 90, height: 21.333), CGSize(width: 60, height: 41.667), 0.667), (1, 1, CGSize(width: 91, height: 21.333), CGSize(width: 60, height: 41.667), 0.667),
            (3, 5, CGSize(width: 93, height: 25.333), CGSize(width: 60, height: 45.667), 2.667), (-4, -2, CGSize(width: 94, height: 22.333), CGSize(width: 60, height: 42.667), 1)] as [(CGFloat, CGFloat, CGSize, CGSize, CGFloat)] {
            let l = UILabel(); (l.text, l.shadowColor, l.shadowOffset) = ("Shadow, off", .red, CGSize(width: x, height: y))
            for n in [1, 0] {
                l.numberOfLines = n
                XCTAssertEqual(l.intrinsicContentSize.width, own.width, accuracy: 0.01); XCTAssertEqual(l.intrinsicContentSize.height, own.height, accuracy: 0.01)
                let s = l.sizeThatFits(CGSize(width: 60, height: 200)), r = n == 1 ? own : fits
                XCTAssertEqual(s.width, r.width, accuracy: 0.01); XCTAssertEqual(s.height, r.height, accuracy: 0.01)
            }
            XCTAssertEqual(l.textRect(forBounds: CGRect(origin: .zero, size: l.intrinsicContentSize), limitedToNumberOfLines: 1).minY, top, accuracy: 0.01)
        }
    }
    /// A line that is cut off is as wide as what is left of it, and a picture that runs by itself isn't what a view runs.
    func testWhatIsSaidOfWordsAndPictures() {
        let p = NSMutableParagraphStyle(); p.lineBreakMode = .byTruncatingTail
        let a = NSAttributedString(string: "A rather long line of words", attributes: [.font: UIFont.systemFont(ofSize: 17), .paragraphStyle: p]), c = NSStringDrawingContext()
        c.minimumScaleFactor = 0.5
        XCTAssertEqual(a.boundingRect(with: CGSize(width: 100, height: 30), options: [], context: c).width, 92.081, accuracy: 0.01)
        XCTAssertEqual(c.actualScaleFactor, 1)
        let one = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { $0.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }, v = UIImageView(image: .animatedImage(with: [one, one], duration: 1))
        XCTAssertFalse(v.isAnimating)
        v.startAnimating()
        XCTAssertTrue(v.isAnimating)
        XCTAssertEqual(UIImage(cgImage: one.cgImage!, scale: 1, orientation: .right).withHorizontallyFlippedOrientation().imageOrientation, .rightMirrored)
    }
    func testWhatALineEndsIn() {
        // Without dots the letters that fit stand there whole, whichever way it is said. A point of difference is that of our letters without packages/ios/fonts/Places.bin.
        for m in [NSLineBreakMode.byClipping, .byWordWrapping, .byCharWrapping] {
            let l = label(120)
            l.lineBreakMode = m
            XCTAssertEqual(ink(l).to, 119.333, accuracy: 1.1, "\(m.rawValue)")
            XCTAssertEqual(ink(l).from, 0.667, accuracy: 0.5)
        }
        // No space is left after the dots that stand for the beginning.
        let head = label(120)
        head.lineBreakMode = .byTruncatingHead
        XCTAssertEqual(ink(head).to, 110, accuracy: 1.1)
    }
    /// A label that is too low has the lines that fit whole, at least one, and that in its middle even where it has less room than that.
    func testLowLabels() {
        for (h, from, to) in [(15, 1, 14), (40.333, 14, 27), (41, 4, 40), (60.667, 13.667, 49.667)] as [(CGFloat, CGFloat, CGFloat)] {
            let l = label(70, h)
            l.numberOfLines = 0
            XCTAssertEqual(ink(l).top, from, accuracy: 0.7, "\(h)")
            XCTAssertEqual(ink(l).bottom, to, accuracy: 1.1, "\(h)")
        }
        // Without dots its last line has whole words.
        let l = label(70, 25)
        (l.numberOfLines, l.lineBreakMode) = (0, .byWordWrapping)
        XCTAssertEqual(ink(l).to, 60.667, accuracy: 0.7)
    }
    func testWhereItsWordsAre() {
        let l = label(100, 24)
        XCTAssertEqual(l.textRect(forBounds: l.bounds, limitedToNumberOfLines: 2).minY, -8.333, accuracy: 0.01)
        XCTAssertEqual(l.textRect(forBounds: CGRect(x: 0, y: 0, width: 100, height: 60), limitedToNumberOfLines: 2), CGRect(x: 0, y: 0, width: 100, height: CGFloat(122) / 3))
    }
    func testPicturesThatRun() {
        let all = [UIColor.red, .green].map { c in UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { g in c.setFill(); g.fill(CGRect(x: 0, y: 0, width: 20, height: 20)) } }, v = UIImageView()
        v.animationImages = all
        XCTAssertEqual(v.intrinsicContentSize, CGSize(width: 20, height: 20))
        v.animationImages = nil
        v.image = .animatedImage(with: all, duration: 0.4)
        XCTAssertEqual(v.intrinsicContentSize, CGSize(width: 20, height: 20))
        v.frame = CGRect(x: 0, y: 0, width: 20, height: 20)
        v.layer.render(in: CGContext(data: nil, width: 20, height: 20, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!)
    }
    /// One that wants room around its words says so where its words are measured, and all that asks for its size hears it.
    func testALabelWithRoomAround() {
        final class Padded: UILabel {
            override func drawText(in r: CGRect) { super.drawText(in: r.insetBy(dx: 12, dy: 5)) }
            override func textRect(forBounds b: CGRect, limitedToNumberOfLines n: Int) -> CGRect { super.textRect(forBounds: b.insetBy(dx: 12, dy: 5), limitedToNumberOfLines: n).insetBy(dx: -12, dy: -5) }
        }
        let a = UILabel(), b = Padded()
        for l in [a, b] { l.text = "Some words that take more than a line"; l.sizeToFit() }
        XCTAssertEqual(b.bounds.width, a.bounds.width + 24)
        XCTAssertEqual(b.intrinsicContentSize.height, a.intrinsicContentSize.height + 10)
        for l in [a, b] { l.numberOfLines = 0 }
        XCTAssertEqual(b.sizeThatFits(CGSize(width: 144, height: 0)).height, a.sizeThatFits(CGSize(width: 120, height: 0)).height + 10)
    }
    /// What its first letter looks like is the label's own look from then on, and what is said of the label later holds for all.
    func testALooksItsWordsGive() {
        let big = UIFont.systemFont(ofSize: 22, weight: .heavy), p = NSMutableParagraphStyle(), l = UILabel()
        (p.alignment, p.lineBreakMode) = (.center, .byClipping)
        l.attributedText = NSAttributedString(string: "Words", attributes: [.font: big, .foregroundColor: UIColor.systemRed, .paragraphStyle: p])
        XCTAssertEqual([l.font, l.textColor], [big, UIColor.systemRed] as [NSObject])
        XCTAssertEqual([l.textAlignment.rawValue, l.lineBreakMode.rawValue], [NSTextAlignment.center.rawValue, NSLineBreakMode.byClipping.rawValue])
        l.text = "Others"
        XCTAssertEqual(l.font, big)
        let m = UILabel(), mixed = NSMutableAttributedString(string: "One two")
        mixed.addAttribute(.font, value: big, range: NSRange(location: 4, length: 3))
        m.attributedText = mixed
        XCTAssertEqual(m.font, .systemFont(ofSize: 17))
        m.font = .systemFont(ofSize: 11)
        var whole = NSRange()
        XCTAssertEqual(m.attributedText?.attribute(.font, at: 0, longestEffectiveRange: &whole, in: NSRange(location: 0, length: 7)) as? UIFont, .systemFont(ofSize: 11))
        XCTAssertEqual(whole.length, 7)
    }
}
