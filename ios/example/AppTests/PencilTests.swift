import PencilKit
import SwiftUI
import XCTest

/// Strokes as values, and paper that shows them.
@MainActor final class PencilTests: XCTestCase {
    private func line(_ at: [CGPoint], width: CGFloat = 10) -> PKStroke {
        PKStroke(ink: PKInk(.pen, color: .red), path: PKStrokePath(controlPoints: at.enumerated().map { PKStrokePoint(location: $1, timeOffset: Double($0) * 0.1, size: CGSize(width: width, height: width), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2) }, creationDate: Date(timeIntervalSinceReferenceDate: 0)))
    }
    private func drawn() -> PKDrawing { PKDrawing(strokes: [line([CGPoint(x: 20, y: 50), CGPoint(x: 50, y: 50), CGPoint(x: 80, y: 50)])]) }

    func testACurveGoesThroughTheMiddle() {
        let path = drawn().strokes[0].path
        XCTAssertEqual(path.count, 3)
        XCTAssertEqual(path.interpolatedLocation(at: 1).x, 50, accuracy: 0.001)
        XCTAssertEqual(path.interpolatedLocation(at: 1).y, 50, accuracy: 0.001)
        let some = Array(path.interpolatedPoints(by: .distance(5)))
        XCTAssertGreaterThan(some.count, 8)
        XCTAssertTrue(zip(some, some.dropFirst()).allSatisfy { $0.location.x < $1.location.x })
    }
    func testADrawingIsSavedAndReadAgain() throws {
        let d = drawn(), again = try PKDrawing(data: d.dataRepresentation())
        XCTAssertEqual(again.strokes.count, 1)
        XCTAssertEqual(again.strokes[0].ink.inkType, .pen)
        XCTAssertEqual(again.strokes[0].path.map(\.location), d.strokes[0].path.map(\.location))
        XCTAssertEqual(try JSONDecoder().decode(PKDrawing.self, from: JSONEncoder().encode(d)).strokes.count, 1)
        XCTAssertThrowsError(try PKDrawing(data: Data([1, 2, 3])))
    }
    func testADrawingIsMovedAndJoined() {
        let d = drawn(), moved = d.transformed(using: CGAffineTransform(translationX: 0, y: 100))
        XCTAssertEqual(moved.bounds.midY - d.bounds.midY, 100, accuracy: 0.5)
        XCTAssertEqual(d.appending(moved).strokes.count, 2)
        XCTAssertTrue(PKDrawing().bounds.isNull || PKDrawing().bounds.isEmpty)
    }
    func testAPictureOfIt() throws {
        let i = drawn().image(from: CGRect(x: 0, y: 0, width: 100, height: 100), scale: 1)
        XCTAssertEqual(i.size, CGSize(width: 100, height: 100))
        var at = [UInt8](repeating: 0, count: 100 * 100 * 4)
        let c = try XCTUnwrap(CGContext(data: &at, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 400, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        c.draw(try XCTUnwrap(i.cgImage), in: CGRect(x: 0, y: 0, width: 100, height: 100))
        XCTAssertGreaterThan(at[(50 * 100 + 50) * 4], 200)
        XCTAssertEqual(at[(20 * 100 + 50) * 4 + 3], 0)
    }
    func testWhatIsBetweenTwoPoints() {
        func p(_ x: CGFloat, _ y: CGFloat, _ t: Double, _ w: CGFloat) -> PKStrokePoint { PKStrokePoint(location: CGPoint(x: x, y: y), timeOffset: t, size: CGSize(width: w, height: w), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2) }
        let path = PKStrokePath(controlPoints: [p(0, 0, 0, 2), p(30, 0, 0.1, 4), p(30, 30, 0.2, 8), p(60, 40, 0.5, 2), p(90, 0, 0.6, 10)], creationDate: Date())
        XCTAssertEqual(path.interpolatedPoint(at: 1.5).size.width, 6, accuracy: 0.001)
        XCTAssertEqual(path.interpolatedPoint(at: 2.5).timeOffset, 0.35, accuracy: 0.001)
        let far = Array(path.interpolatedPoints(by: .distance(20))).map(\.location.x)
        for (a, b) in zip(far, [0, 20.625, 30.428, 41.335, 60.891, 74.506, 88.122, 90]) { XCTAssertEqual(a, b, accuracy: 0.05) }
        XCTAssertEqual(far.count, 8)
        // Of a part only whole steps are given.
        XCTAssertEqual(Array(path.interpolatedPoints(in: 1...2, by: .parametricStep(0.4))).count, 3)
    }
    func testInksHaveWidthsOfTheirOwn() {
        XCTAssertEqual(PKInkingTool(.pen, color: .black).width, 2.68, accuracy: 0.001)
        XCTAssertEqual(PKInkingTool(.marker, color: .black, width: 1000).width, 60)
        XCTAssertEqual(PKInkingTool(.crayon, color: .black, width: 1000).width, 1000)
        XCTAssertEqual(PKInkingTool.InkType.watercolor.validWidthRange, 10...80)
        XCTAssertEqual(PKEraserTool(.vector, width: 50).width, 0)
        XCTAssertEqual(PKInkingTool.InkType.fountainPen.requiredContentVersion, .version3)
        XCTAssertEqual(line([CGPoint(x: 50, y: 50)], width: 8).renderBounds, CGRect(x: 43, y: 43, width: 14, height: 14))
        XCTAssertEqual(PKToolPicker().toolItems.map(\.identifier).prefix(4), ["com.apple.ink.pen", "com.apple.ink.monoline", "com.apple.ink.marker", "com.apple.tool.eraser"])
    }
    func testTwoDrawingsAreNeverTheSame() throws {
        XCTAssertNotEqual(PKDrawing(), PKDrawing())
        let d = drawn()
        XCTAssertEqual(try PKDrawing(data: d.dataRepresentation()), d)
        XCTAssertThrowsError(try PKDrawing(data: Data())) { XCTAssertEqual(($0 as NSError).code, 3) }
    }
    func testAMaskHidesPartOfAStroke() {
        var s = line([CGPoint(x: 20, y: 50), CGPoint(x: 50, y: 50), CGPoint(x: 80, y: 50)])
        s.mask = UIBezierPath(rect: CGRect(x: 0, y: 0, width: 50, height: 100))
        XCTAssertEqual(s.renderBounds.maxX, 50)
        XCTAssertEqual(s.maskedPathRanges.count, 1)
        XCTAssertEqual(s.maskedPathRanges[0].upperBound, 1, accuracy: 0.02)
    }
    func testEveryInkDraws() {
        for t in [PKInkingTool.InkType.pen, .pencil, .marker, .monoline, .fountainPen, .watercolor, .crayon] {
            let p = [20, 50, 80].map { PKStrokePoint(location: CGPoint(x: $0, y: 50), timeOffset: 0, size: CGSize(width: 12, height: 12), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2) }
            let i = PKDrawing(strokes: [PKStroke(ink: PKInk(t, color: .black), path: PKStrokePath(controlPoints: p, creationDate: Date()))]).image(from: CGRect(x: 40, y: 40, width: 20, height: 20), scale: 1)
            var at = [UInt8](repeating: 0, count: 1600)
            let c = CGContext(data: &at, width: 20, height: 20, bitsPerComponent: 8, bytesPerRow: 80, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            c?.draw(i.cgImage!, in: CGRect(x: 0, y: 0, width: 20, height: 20))
            XCTAssertGreaterThan(stride(from: 3, to: 1600, by: 4).map { Int(at[$0]) }.reduce(0, +), 5000, t.rawValue)
        }
    }
    func testPaper() async throws {
        final class Ear: NSObject, PKCanvasViewDelegate { var times = 0; func canvasViewDrawingDidChange(_ c: PKCanvasView) { times += 1 } }
        let window = UIWindow.ofThePhone(), paper = PKCanvasView(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), ear = Ear()
        defer { window.isHidden = true }
        window.rootViewController = UIViewController(); window.makeKeyAndVisible()
        window.rootViewController?.view.addSubview(paper)
        paper.delegate = ear
        XCTAssertTrue(paper.drawing.strokes.isEmpty)
        paper.drawing = drawn()
        XCTAssertEqual(ear.times, 1)
        XCTAssertNil(paper.backgroundColor)
        paper.tool = PKEraserTool(.vector)
        XCTAssertEqual((paper.tool as? PKEraserTool)?.eraserType, .vector)
        XCTAssertNotNil(paper.undoManager)
    }
}
