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
    func testWhatALineEndsIn() {
        // Without dots the letters that fit stand there whole, whichever way it is said.
        for m in [NSLineBreakMode.byClipping, .byWordWrapping, .byCharWrapping] {
            let l = label(120)
            l.lineBreakMode = m
            XCTAssertEqual(ink(l).to, 119.333, accuracy: 0.7, "\(m.rawValue)")
            XCTAssertEqual(ink(l).from, 0.667, accuracy: 0.5)
        }
        // No space is left after the dots that stand for the beginning.
        let head = label(120)
        head.lineBreakMode = .byTruncatingHead
        XCTAssertEqual(ink(head).to, 110, accuracy: 0.7)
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
}
