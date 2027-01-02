import CoreText
import PDFKit
import UIKit
import XCTest

/// What Core Graphics gives in numbers: as an iPhone's does.
final class ContextTests: XCTestCase {
    private let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
    private func bytes(_ c: CGContext, _ n: Int) -> [UInt8] { let p = c.data!.assumingMemoryBound(to: UInt8.self); return (0..<n).map { p[$0] } }

    func testKindsOfBitmaps() {
        func context(_ bits: Int, _ space: CGColorSpace, _ info: UInt32) -> CGContext? { CGContext(data: nil, width: 3, height: 1, bitsPerComponent: bits, bytesPerRow: 0, space: space, bitmapInfo: info) }
        let first = CGImageAlphaInfo.premultipliedFirst.rawValue, last = CGImageAlphaInfo.premultipliedLast.rawValue, gray = CGColorSpaceCreateDeviceGray()
        let c = context(8, rgb, first | CGBitmapInfo.byteOrder32Little.rawValue)!
        c.setFillColor(CGColor(srgbRed: 1, green: 0.5, blue: 0.2, alpha: 0.6))
        c.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        XCTAssertEqual(bytes(c, 5), [31, 77, 153, 153, 0])
        XCTAssertEqual([c.bytesPerRow, c.bitsPerPixel], [32, 32])
        let g = context(8, gray, 0)!
        g.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        g.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        XCTAssertEqual(bytes(g, 2), [130, 0])
        let wide = context(16, CGColorSpace(name: CGColorSpace.displayP3)!, last | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder16Little.rawValue)!
        XCTAssertEqual([wide.bytesPerRow, wide.bitsPerPixel, wide.makeImage()!.bitsPerComponent], [32, 64, 16])
        XCTAssertNil(context(8, rgb, CGImageAlphaInfo.last.rawValue))
        XCTAssertNil(context(8, rgb, 0))
        XCTAssertNil(context(16, gray, last))
    }

    func testColoursBetweenSpaces() {
        func to(_ c: CGColor, _ name: CFString) -> [Double] { c.converted(to: CGColorSpace(name: name)!, intent: .defaultIntent, options: nil)!.components!.map { (Double($0) * 1000).rounded() / 1000 } }
        let red = CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1), wide = CGColor(colorSpace: CGColorSpace(name: CGColorSpace.displayP3)!, components: [1, 0, 0, 1])!
        for (a, b) in zip(to(red, CGColorSpace.displayP3) + to(wide, CGColorSpace.extendedSRGB) + to(wide, CGColorSpace.sRGB) + to(red, CGColorSpace.genericGrayGamma2_2) + to(red, CGColorSpace.genericLab), [0.917, 0.2, 0.139, 1, 1.093, -0.227, -0.15, 1, 1, 0, 0, 1, 0.509, 1, 54.291, 81.123, 70.175, 1]) { XCTAssertEqual(a, b, accuracy: abs(b) > 2 ? 0.5 : 0.0051) }
        XCTAssertNil(CGColorSpaceCreateDeviceRGB().copyICCData())
        XCTAssertEqual(CGColorSpace(iccData: CGColorSpace(name: CGColorSpace.displayP3)!.copyICCData()!)?.numberOfComponents, 3)
        XCTAssertTrue(CGColorSpace(name: CGColorSpace.extendedSRGB)!.isWideGamutRGB)
    }

    func testGradientsGoWithTheirOpacity() {
        let c = CGContext(data: nil, width: 100, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: 100, height: 1))
        c.drawLinearGradient(CGGradient(colorSpace: CGColorSpaceCreateDeviceGray(), colorComponents: [0, 1, 1, 0.2], locations: nil, count: 2)!, start: .zero, end: CGPoint(x: 100, y: 0), options: [])
        let px = bytes(c, 400)
        for (x, v) in [(0, 1), (25, 103), (50, 179), (99, 255)] { XCTAssertEqual(Int(px[x * 4]), v, accuracy: 3) }
    }

    func testPathsOfTwo() {
        let r = CGPath(rect: CGRect(x: 0, y: 0, width: 10, height: 10), transform: nil), e = CGPath(ellipseIn: CGRect(x: 5, y: 5, width: 10, height: 10), transform: nil)
        XCTAssertTrue(r.intersects(e))
        XCTAssertFalse(r.intersects(CGPath(rect: CGRect(x: 10, y: 0, width: 5, height: 5), transform: nil)))
        let two = CGMutablePath(); two.addPath(r); two.addRect(CGRect(x: 20, y: 0, width: 5, height: 5))
        XCTAssertEqual(two.componentsSeparated().map(\.boundingBoxOfPath), [CGRect(x: 0, y: 0, width: 10, height: 10), CGRect(x: 20, y: 0, width: 5, height: 5)])
        let line = CGMutablePath(); line.move(to: CGPoint(x: -5, y: 5)); line.addLine(to: CGPoint(x: 15, y: 5))
        XCTAssertEqual(line.lineIntersection(r).boundingBoxOfPath, CGRect(x: 0, y: 5, width: 10, height: 0))
        XCTAssertEqual(line.lineSubtracting(r).boundingBoxOfPath, CGRect(x: -5, y: 5, width: 20, height: 0))
        var curves = 0
        e.flattened(threshold: 0.5).applyWithBlock { if $0.pointee.type == .addCurveToPoint { curves += 1 } }
        XCTAssertEqual(curves, 0)
        let arc = CGMutablePath(); arc.addArc(center: CGPoint(x: 60, y: 30), radius: 10, startAngle: 0, endAngle: 2, clockwise: false)
        XCTAssertEqual(arc.boundingBoxOfPath.maxY, 40, accuracy: 0.001)
    }

    func testPlacesOfContexts() {
        let c = CGContext(data: nil, width: 200, height: 160, bitsPerComponent: 8, bytesPerRow: 0, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.scaleBy(x: 2, y: 2)
        XCTAssertEqual(c.convertToDeviceSpace(CGPoint(x: 1, y: 2)), CGPoint(x: 2, y: 156))
        XCTAssertEqual(c.convertToUserSpace(CGRect(x: 0, y: 0, width: 10, height: 10)), CGRect(x: 0, y: 75, width: 5, height: 5))
        let f = UIGraphicsImageRendererFormat()
        f.scale = 2
        var m = CGAffineTransform.identity
        let i = UIGraphicsImageRenderer(size: CGSize(width: 10.3, height: 5), format: f).image { m = $0.cgContext.ctm }
        XCTAssertEqual([m.a, m.d, m.ty], [2, -2, 10])
        XCTAssertEqual(i.size, CGSize(width: 10.5, height: 5))
        XCTAssertEqual([i.cgImage!.width, i.cgImage!.bitsPerPixel, i.cgImage!.bytesPerRow], [21, 32, 96])
        f.preferredRange = .extended
        XCTAssertEqual(UIGraphicsImageRenderer(size: CGSize(width: 10, height: 5), format: f).image { _ in }.cgImage!.bitsPerPixel, 64)
    }

    func testLayersAndFonts() {
        let c = CGContext(data: nil, width: 20, height: 20, bitsPerComponent: 8, bytesPerRow: 0, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let l = CGLayer(c, size: CGSize(width: 4, height: 4), auxiliaryInfo: nil)!
        l.context!.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
        l.context!.fill(CGRect(x: 0, y: 0, width: 4, height: 2))
        c.draw(l, at: CGPoint(x: 2, y: 2))
        let px = bytes(c, 20 * c.bytesPerRow)
        func blue(_ x: Int, _ y: Int) -> UInt8 { px[(19 - y) * c.bytesPerRow + 4 * x + 2] }
        XCTAssertEqual([blue(2, 2), blue(5, 3), blue(2, 4), blue(6, 2)], [255, 255, 0, 0])
        XCTAssertEqual(l.size, CGSize(width: 4, height: 4))
        let f = CGFont("Helvetica" as CFString)!
        XCTAssertEqual(CTFontGetSize(CTFontCreateWithGraphicsFont(f, 12, nil, nil)), 12)
        XCTAssertEqual(f.postScriptName as String?, "Helvetica")
        XCTAssertEqual(f.unitsPerEm, 2048)
    }

    /// Words over a picture of a page, which a reader finds and nobody sees
    func testWordsWithoutInkAreInAFile() throws {
        let data = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 100, height: 40)).pdfData { to in
            to.beginPage()
            let c = to.cgContext
            c.setTextDrawingMode(.invisible)
            c.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            c.textPosition = CGPoint(x: 4, y: 30)
            CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: "HHHH", attributes: [.font: UIFont.boldSystemFont(ofSize: 30)])), c)
        }
        let doc = try XCTUnwrap(CGPDFDocument(CGDataProvider(data: data as CFData)!)), c = CGContext(data: nil, width: 100, height: 40, bitsPerComponent: 8, bytesPerRow: 400, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.drawPDFPage(try XCTUnwrap(doc.page(at: 1)))
        XCTAssertEqual(bytes(c, 16000).max(), 0)
        XCTAssertEqual(PDFDocument(data: data)?.string?.trimmingCharacters(in: .whitespacesAndNewlines), "HHHH")
    }

    func testPicturesWithoutAColour() {
        let c = CGContext(data: nil, width: 2, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: rgb, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        c.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        c.setFillColor(CGColor(srgbRed: 0, green: 1, blue: 0, alpha: 1)); c.fill(CGRect(x: 1, y: 0, width: 1, height: 1))
        let i = c.makeImage()!.copy(maskingColorComponents: [200, 255, 0, 50, 0, 50])!
        let to = CGContext(data: nil, width: 2, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        to.interpolationQuality = .none
        to.draw(i, in: CGRect(x: 0, y: 0, width: 2, height: 1))
        XCTAssertEqual(bytes(to, 8), [0, 0, 0, 0, 0, 255, 0, 255])
    }

    /// Each order of the four bytes, taken in, drawn and given out again.
    func testOrdersOfBytes() {
        let px: [UInt8] = [200, 100, 40, 210]
        func there(_ info: UInt32, _ own: UInt32) -> [UInt8] {
            let i = CGImage(width: 1, height: 1, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 4, space: rgb, bitmapInfo: CGBitmapInfo(rawValue: info), provider: CGDataProvider(data: Data(px) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
            let c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: rgb, bitmapInfo: own)!
            c.draw(i, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return Array((c.makeImage()!.dataProvider!.data! as Data).prefix(4))
        }
        let first = CGImageAlphaInfo.premultipliedFirst.rawValue, last = CGImageAlphaInfo.premultipliedLast.rawValue, little = CGBitmapInfo.byteOrder32Little.rawValue
        XCTAssertEqual(there(last, last), px)
        XCTAssertEqual(there(first | little, last), [40, 100, 200, 210])
        XCTAssertEqual(there(last, first | little), [40, 100, 200, 210])
        XCTAssertEqual(there(last, last | little), [210, 40, 100, 200])
        XCTAssertEqual(there(last, first), [210, 200, 100, 40])
        XCTAssertEqual(there(CGImageAlphaInfo.last.rawValue, last), [165, 82, 33, 210])
    }
}
