import SwiftUI
import XCTest

/// Nets of colours, and colours that go out from a middle. The numbers are those of the simulator of iOS 27.
@MainActor final class GradientsTests: XCTestCase {
    private func dots(_ v: some View, _ w: CGFloat, _ h: CGFloat, _ at: [(Int, Int)]) throws -> [[Int]] {
        let i = ImageRenderer(content: v.frame(width: w, height: h)); i.scale = 3
        let c = try XCTUnwrap(i.cgImage), w = c.width, h = c.height
        var all = [UInt8](repeating: 0, count: w * h * 4)
        let g = try XCTUnwrap(CGContext(data: &all, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        g.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
        return at.map { x, y in (0..<3).map { Int(all[(y * w + x) * 4 + $0]) } }
    }
    private func same(_ a: [[Int]], _ b: [[Int]], _ line: UInt = #line) {
        XCTAssertEqual(a.count, b.count, line: line)
        for (p, q) in zip(a, b) { XCTAssertTrue(zip(p, q).allSatisfy { abs($0 - $1) <= 3 }, "\(p) isn't \(q)", line: line) }
    }
    private func color(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r / 255, green: g / 255, blue: b / 255) }
    private let at = [(150, 90), (600, 90), (384, 192), (200, 300), (620, 250)]

    func testNets() throws {
        let (red, blue, green, yellow) = (color(255, 56, 60), color(0, 136, 255), color(52, 199, 89), color(255, 204, 0))
        let nine = [red, color(203, 48, 224), color(97, 85, 245), color(255, 141, 40), .white, blue, yellow, green, color(0, 200, 179)]
        let bent: [SIMD2<Float>] = [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.8, 0.2], [1, 0.5], [0, 1], [0.5, 1], [1, 1]]
        same(try dots(MeshGradient(width: 2, height: 2, points: [[0, 0], [1, 0], [0, 1], [1, 1]], colors: [red, blue, green, yellow]), 256, 128, at), [[203, 84, 82], [63, 136, 198], [140, 149, 101], [105, 184, 74], [173, 182, 74]])
        same(try dots(MeshGradient(width: 3, height: 3, points: bent, colors: nine), 256, 128, at), [[254, 121, 85], [253, 254, 253], [218, 219, 150], [206, 200, 46], [103, 214, 183]])
        same(try dots(MeshGradient(width: 3, height: 3, points: bent, colors: nine, smoothsColors: false), 256, 128, at), [[250, 128, 101], [245, 248, 239], [208, 210, 136], [198, 197, 66], [103, 208, 182]])
        same(try dots(MeshGradient(width: 2, height: 2, points: [[0.2, 0.2], [0.8, 0], [0, 1], [1, 0.8]], colors: [red, blue, green, yellow], background: .black, colorSpace: .perceptual), 256, 128, at), [[255, 57, 60], [93, 153, 224], [182, 156, 118], [133, 189, 83], [207, 196, 102]])
    }
    /// A symbol whose colours are in gradients: lighter at the top of it, the colour itself from 0.7 of its height on; white gets darker instead.
    func testSymbolsInGradients() throws {
        // A square of 34 points is as good as full, and 20 points of its height are seen here.
        func look(_ c: Color, _ m: SymbolRenderingMode = .monochrome) -> some View { Image(systemName: "square.fill").symbolRenderingMode(m).symbolColorRenderingMode(.gradient).foregroundStyle(c).font(.system(size: 34)) }
        let down = [30, 50, 70, 110].map { (75, $0) }
        for (c, top) in [(color(255, 56, 60), [255, 106, 109]), (color(0, 136, 255), [64, 166, 255]), (.black, [50, 50, 50]), (color(51, 102, 153), [94, 140, 186])] as [(Color, [Int])] {
            let d = try dots(look(c), 50, 50, down), end = d[3]
            for i in 0..<3 {
                XCTAssertGreaterThanOrEqual(d[0][i], d[1][i], "\(top)")
                XCTAssertGreaterThanOrEqual(d[1][i], d[2][i], "\(top)")
                XCTAssertLessThanOrEqual(d[0][i], top[i] + 4)
                if top[i] - end[i] > 20 { XCTAssertGreaterThan(d[0][i] - end[i], (top[i] - end[i]) / 2, "\(top)") }
            }
            same([end], try dots(c, 50, 50, [(75, 110)]))
        }
        let white = try dots(look(.white), 50, 50, down)
        XCTAssertEqual(white[0], [255, 255, 255])
        XCTAssertLessThan(white[3][0], 242)
    }
}
