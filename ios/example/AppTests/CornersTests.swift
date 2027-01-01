import SwiftUI
import XCTest

/// Shapes that go by what they lie in.
@MainActor final class CornersTests: XCTestCase {
    /// How much of the blue room's four corners isn't blue, along its edge above and below: from the left, from the right.
    private func bare(_ v: some View, _ r: CGRect) throws -> [CGFloat] {
        let i = ImageRenderer(content: v.frame(width: 120, height: 100)); i.scale = 2
        let c = try XCTUnwrap(i.cgImage), w = c.width, h = c.height
        var all = [UInt8](repeating: 0, count: w * h * 4)
        let g = try XCTUnwrap(CGContext(data: &all, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        g.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
        func blue(_ x: Int, _ y: Int) -> Bool { let k = (y * w + x) * 4; return all[k + 2] > 128 && all[k] < 128 }
        let (l, t, e, b) = (Int(r.minX * 2), Int(r.minY * 2), Int(r.maxX * 2) - 1, Int(r.maxY * 2) - 1)
        return [t, b].flatMap { y in [(l...e).first { blue($0, y) }.map { $0 - l } ?? -2, (l...e).last { blue($0, y) }.map { e - $0 } ?? -2] }.map { CGFloat($0) / 2 }
    }
    private func inside<S: Shape>(_ s: S, _ n: CGFloat) -> some View { ZStack { Color.yellow; s.fill(Color(red: 0, green: 0, blue: 1)).padding(n) } }

    func testRelative() throws {
        let round = RoundedRectangle(cornerRadius: 30, style: .circular), room = CGRect(x: 10, y: 10, width: 100, height: 80)
        // Nothing around that says what it is: a rectangle
        XCTAssertEqual(try bare(inside(ContainerRelativeShape(), 10), room), [0, 0, 0, 0])
        XCTAssertEqual(ContainerRelativeShape().path(in: room).boundingRect, room)
        // As much less round as it is further in
        let same = try bare(inside(RoundedRectangle(cornerRadius: 20, style: .circular), 10), room)
        XCTAssertGreaterThan(same[0], 8)
        XCTAssertEqual(try bare(inside(ContainerRelativeShape(), 10).containerShape(round), room), same)
        XCTAssertEqual(try bare(inside(ContainerRelativeShape(), 35).containerShape(round), room.insetBy(dx: 25, dy: 25)), [0, 0, 0, 0])
    }
    func testConcentric() throws {
        let round = RoundedRectangle(cornerRadius: 30, style: .continuous), room = CGRect(x: 10, y: 10, width: 100, height: 80)
        let same = try bare(inside(RoundedRectangle(cornerRadius: 20, style: .continuous), 10), room)
        XCTAssertEqual(try bare(inside(ConcentricRectangle(), 10).containerShape(round), room), same)
        XCTAssertEqual(try bare(inside(.rect(corners: .concentric), 10).containerShape(round), room), same)
        // No rounder than so much, whatever is around; a least roundness; one that is as the roundest is
        XCTAssertEqual(try bare(inside(ConcentricRectangle(corners: .fixed(20)), 10), room), same)
        XCTAssertEqual(try bare(inside(ConcentricRectangle(corners: .concentric(minimum: 20)), 10).containerShape(.rect(cornerRadius: 12)), room), same)
        let one = UnevenRoundedRectangle(topLeadingRadius: 30, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 0, style: .continuous)
        let first = try bare(inside(ConcentricRectangle(), 10).containerShape(one), room)
        XCTAssertEqual(first[0], same[0]); XCTAssertEqual(Array(first[1...]), [0, 0, 0])
        XCTAssertEqual(try bare(inside(ConcentricRectangle(corners: .concentric, isUniform: true), 10).containerShape(one), room), same)
    }
}
