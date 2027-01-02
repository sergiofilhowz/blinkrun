import SwiftUI
import XCTest

/// Regions, pens and parts of a path, by the area that they cover.
final class PathTests: XCTestCase {
    /// By points on a grid, as it is painted.
    private func area(_ p: CGPath, _ rule: CGPathFillRule = .winding, step: CGFloat = 0.25) -> CGFloat {
        let b = p.boundingBoxOfPath
        guard !b.isNull else { return 0 }
        var n = 0
        for x in stride(from: b.minX + step / 2, to: b.maxX, by: step) { for y in stride(from: b.minY + step / 2, to: b.maxY, by: step) where p.contains(CGPoint(x: x, y: y), using: rule) { n += 1 } }
        return CGFloat(n) * step * step
    }
    func testWhatIsWithinIsContained() {
        for i in 1...200 {
            let r = CGRect(x: Double(i) / 7, y: Double(i) / 3, width: Double(i) / 9 + 1, height: Double(i) / 11 + 1)
            XCTAssertTrue(r.contains(r.insetBy(dx: 0.1, dy: 0.1)), "\(i)"); XCTAssertTrue(r.contains(r)); XCTAssertFalse(r.contains(r.offsetBy(dx: 0.1, dy: 0)))
        }
        XCTAssertFalse(CGRect.null.contains(CGRect.zero)); XCTAssertTrue(CGRect.infinite.contains(CGRect.zero))
    }
    func testTwoRegions() {
        let a = CGPath(rect: CGRect(x: 0, y: 0, width: 10, height: 10), transform: nil), b = CGPath(rect: CGRect(x: 5, y: 5, width: 10, height: 10), transform: nil), c = CGPath(rect: CGRect(x: 2, y: 2, width: 4, height: 4), transform: nil)
        for rule in [CGPathFillRule.winding, .evenOdd] {
            XCTAssertEqual(area(a.union(b), rule), 175, accuracy: 0.1)
            XCTAssertEqual(area(a.intersection(b), rule), 25, accuracy: 0.1)
            XCTAssertEqual(area(a.subtracting(b), rule), 75, accuracy: 0.1)
            XCTAssertEqual(area(a.symmetricDifference(b), rule), 150, accuracy: 0.1)
            XCTAssertEqual(area(a.subtracting(c), rule), 84, accuracy: 0.1)
            XCTAssertEqual(area(a.union(a), rule), 100, accuracy: 0.1)
            XCTAssertEqual(area(a.subtracting(a), rule), 0)
        }
        XCTAssertFalse(a.subtracting(c).contains(CGPoint(x: 4, y: 4)))
        XCTAssertEqual(a.union(b).boundingBox, CGRect(x: 0, y: 0, width: 15, height: 15))
    }
    func testCirclesAndAStar() {
        let a = CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 20, height: 20), transform: nil), b = CGPath(ellipseIn: CGRect(x: 10, y: 0, width: 20, height: 20), transform: nil)
        let lens = 2 * 100 * (CGFloat.pi / 3) - 10 * CGFloat(300).squareRoot() / 2 * 1
        XCTAssertEqual(area(a.intersection(b)), lens, accuracy: 2)
        XCTAssertEqual(area(a.union(b)), 200 * .pi - lens, accuracy: 3)
        let star = CGMutablePath()
        star.addLines(between: (0..<5).map { let t = CGFloat($0) * 4 * .pi / 5; return CGPoint(x: 10 * sin(t), y: -10 * cos(t)) })
        star.closeSubpath()
        XCTAssertGreaterThan(area(star), area(star, .evenOdd) + 20)
        XCTAssertEqual(area(star.normalized(), .evenOdd), area(star), accuracy: 0.5)
        XCTAssertEqual(area(star.normalized(using: .evenOdd)), area(star, .evenOdd), accuracy: 0.5)
    }
    func testAPen() {
        let line = CGMutablePath()
        line.move(to: .zero); line.addLine(to: CGPoint(x: 20, y: 0))
        func pen(_ p: CGPath, _ cap: CGLineCap, _ join: CGLineJoin = .miter) -> CGPath { p.copy(strokingWithWidth: 4, lineCap: cap, lineJoin: join, miterLimit: 10) }
        XCTAssertEqual(area(pen(line, .butt)), 80, accuracy: 0.1)
        XCTAssertEqual(area(pen(line, .square)), 96, accuracy: 0.1)
        XCTAssertEqual(area(pen(line, .round)), 80 + 4 * .pi, accuracy: 0.6)
        let box = CGPath(rect: CGRect(x: 0, y: 0, width: 20, height: 20), transform: nil)
        XCTAssertEqual(area(pen(box, .butt)), 24 * 24 - 16 * 16, accuracy: 0.1)
        XCTAssertEqual(area(pen(box, .butt, .bevel)), 24 * 24 - 16 * 16 - 8, accuracy: 0.6)
        XCTAssertEqual(area(pen(box, .butt).normalized(), .evenOdd), 24 * 24 - 16 * 16, accuracy: 0.1)
        let ring = CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 20, height: 20), transform: nil)
        XCTAssertEqual(area(pen(ring, .butt)), .pi * (144 - 64), accuracy: 3)
    }
    func testAPartByItsLength() {
        let p = Path { $0.move(to: .zero); $0.addLine(to: CGPoint(x: 10, y: 0)); $0.addLine(to: CGPoint(x: 10, y: 10)) }.trimmedPath(from: 0.25, to: 0.75)
        XCTAssertEqual(p.boundingRect, CGRect(x: 5, y: 0, width: 5, height: 5))
        let half = Path(ellipseIn: CGRect(x: 0, y: 0, width: 20, height: 20)).trimmedPath(from: 0, to: 0.5)
        XCTAssertEqual(half.currentPoint?.x ?? -9, 0, accuracy: 0.05)
        XCTAssertEqual(half.currentPoint?.y ?? -9, 10, accuracy: 0.05)
    }
    func testAPathIsWordsAndBack() {
        let p = Path { $0.move(to: CGPoint(x: 1, y: 2.5)); $0.addQuadCurve(to: CGPoint(x: 10, y: 0), control: CGPoint(x: 5, y: -5)); $0.addLine(to: .zero); $0.closeSubpath() }
        XCTAssertEqual(p.description, "1 2.5 m 5 -5 10 0 q 0 0 l h")
        XCTAssertEqual(Path(p.description), p)
        XCTAssertEqual(Path("0 0 10 20 re")?.boundingRect, CGRect(x: 0, y: 0, width: 10, height: 20))
        for s in ["1 m", "m", "1,2 m", "1 2 z", "nan 0 m", "inf 0 m", "1 2 m 3 4 y", Path().description] { XCTAssertNil(Path(s), s) }
        // What goes on from nowhere is left out, and numbers without a letter at the end
        for (s, d) in [("", ""), ("1 2 l", ""), ("h", ""), ("1 2 m 3 4", "1 2 m"), ("1 2 m 3 4 5 6 v", "1 2 m 1 2 3 4 5 6 c"), ("+1 .5 m", "1 0.5 m"), ("0x10 0 m", "16 0 m")] { XCTAssertEqual(Path(s)?.description, d, s) }
        XCTAssertEqual(Path().description, "inf inf m inf inf l inf inf l inf inf l h")
        XCTAssertEqual(Path { $0.move(to: CGPoint(x: 1_234_567.125, y: 1e20)); $0.addLine(to: CGPoint(x: 1.0 / 3, y: 1e-9)) }.description, "1.23457e+06 1e+20 m 0.333333 1e-09 l")
        XCTAssertTrue(Path(CGRect.null).isEmpty)
        XCTAssertEqual(Path { $0.move(to: .zero); $0.addLine(to: CGPoint(x: 1.0 / 3, y: 0)) }.boundingRect.width, CGFloat(Float(1.0 / 3)))
    }
    /// One that was copied or kept goes its own way, and looks the same.
    func testAPathIsCopiedAndKept() throws {
        let p = UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 10, height: 20))
        p.move(to: .zero); p.addQuadCurve(to: CGPoint(x: 5, y: 5), controlPoint: CGPoint(x: 1, y: 4)); p.addLine(to: CGPoint(x: 9, y: 1))
        (p.lineWidth, p.lineCapStyle, p.lineJoinStyle, p.miterLimit, p.usesEvenOddFillRule) = (3, .round, .bevel, 4, true)
        let twin = p.copy() as! UIBezierPath, kept = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: UIBezierPath.self, from: NSKeyedArchiver.archivedData(withRootObject: p, requiringSecureCoding: true)))
        for one in [twin, kept] {
            XCTAssertEqual(one.cgPath, p.cgPath)
            XCTAssertEqual([one.lineWidth, one.miterLimit, CGFloat(one.lineCapStyle.rawValue), CGFloat(one.lineJoinStyle.rawValue)], [3, 4, 1, 2])
            XCTAssertTrue(one.usesEvenOddFillRule)
        }
        twin.close()
        XCTAssertNotEqual(twin.cgPath, p.cgPath)
    }
}
