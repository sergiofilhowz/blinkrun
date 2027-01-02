import SwiftUI
import XCTest

/// Shapes made of other shapes.
@MainActor final class ReshapedTests: XCTestCase {
    private let room = CGRect(x: 10, y: 20, width: 100, height: 60)
    private func lies(_ s: some Shape) -> [CGFloat] { let b = s.path(in: room).boundingRect; return [b.minX, b.minY, b.width, b.height].map { ($0 * 100).rounded() / 100 } }

    func testWhereTheyLie() {
        let q = Rectangle()
        XCTAssertEqual(lies(q.offset(x: 3, y: 4)), [13, 24, 100, 60])
        XCTAssertEqual(lies(q.offset(CGPoint(x: 3, y: 4))), [13, 24, 100, 60])
        XCTAssertEqual(lies(q.scale(x: 2, y: 0.5)), [-40, 35, 200, 30])
        XCTAssertEqual(lies(q.scale(2, anchor: .topLeading)), [10, 20, 200, 120])
        XCTAssertEqual(lies(q.rotation(.degrees(90), anchor: .bottomTrailing)), [110, -20, 60, 100])
        XCTAssertEqual(lies(q.transform(CGAffineTransform(translationX: 5, y: 6).scaledBy(x: 2, y: 2))), [25, 46, 200, 120])
        XCTAssertEqual(lies(q.size(width: 30, height: 40)), [10, 20, 30, 40])
        XCTAssertEqual(lies(q.stroke(lineWidth: 4)), [8, 18, 104, 64])
    }
    /// They have names, which apps write down, and can lie within themselves as what they are made of can.
    func testTheirNames() {
        let moved: OffsetShape<Circle> = Circle().offset(x: 3), turned: RotatedShape<Capsule> = Capsule().rotation(.degrees(90)), large: ScaledShape<Circle> = Circle().scale(2), other: TransformedShape<Ellipse> = Ellipse().transform(.identity)
        XCTAssertEqual([moved.offset.width, turned.angle.degrees, large.scale.height], [3, 90, 2])
        XCTAssertEqual([turned.anchor, large.anchor], [.center, .center])
        XCTAssertTrue(other.transform.isIdentity)
        XCTAssertEqual(lies(Rectangle().offset(x: 3, y: 4).inset(by: 5)), [18, 29, 90, 50])
        var half = turned
        half.animatableData.second.second = UnitPoint.topLeading.animatableData
        XCTAssertEqual(half.anchor, .topLeading)
        let border: StrokeBorderShapeView<Circle, Color, EmptyView> = Circle().strokeBorder(.red, lineWidth: 3), both = Circle().fill(.red).stroke(.blue, lineWidth: 2)
        XCTAssertEqual(border.strokeStyle.lineWidth, 3)
        XCTAssertEqual(both.background.style, .red)
    }
    func testTwoAsOne() {
        let a = Rectangle().size(width: 40, height: 40), b = Rectangle().size(width: 40, height: 40).offset(x: 20, y: 10)
        XCTAssertEqual(lies(a.union(b)), [10, 20, 60, 50])
        XCTAssertEqual(lies(a.intersection(b)), [30, 30, 20, 30])
        let less = a.subtracting(b).path(in: room), apart = a.symmetricDifference(b).path(in: room)
        XCTAssertEqual([less.contains(CGPoint(x: 15, y: 25)), less.contains(CGPoint(x: 40, y: 40)), less.contains(CGPoint(x: 60, y: 50))], [true, false, false])
        XCTAssertEqual([apart.contains(CGPoint(x: 15, y: 25)), apart.contains(CGPoint(x: 40, y: 40)), apart.contains(CGPoint(x: 60, y: 50))], [true, false, true])
    }
}
