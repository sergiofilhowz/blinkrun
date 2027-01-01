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
    func testPaper() async throws {
        final class Ear: NSObject, PKCanvasViewDelegate { var times = 0; func canvasViewDrawingDidChange(_ c: PKCanvasView) { times += 1 } }
        let window = UIWindow.ofThePhone(), paper = PKCanvasView(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), ear = Ear()
        defer { window.isHidden = true }
        window.rootViewController = UIViewController(); window.makeKeyAndVisible()
        window.rootViewController?.view.addSubview(paper)
        paper.delegate = ear
        XCTAssertTrue(paper.drawing.strokes.isEmpty)
        paper.drawing = drawn()
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertGreaterThan(ear.times, 0)
        paper.tool = PKEraserTool(.vector)
        XCTAssertEqual((paper.tool as? PKEraserTool)?.eraserType, .vector)
        XCTAssertNotNil(paper.undoManager)
    }
}
