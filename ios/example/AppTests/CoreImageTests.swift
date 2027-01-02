import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import Testing
import XCTest

// Core Image: pictures that are told how they are made, and made when somebody looks.

@MainActor struct CoreImageTests {
    private let context = CIContext()
    /// Two by two px, each of one colour: from the top red, green; blue, a brown.
    private func little() -> CIImage {
        var px: [UInt8] = [255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255, 100, 105, 155, 255]
        let c = CGContext(data: &px, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 8, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return CIImage(cgImage: c.makeImage()!)
    }
    private func px(_ i: CIImage, _ x: Int, _ y: Int) -> [Int] {
        var b = [UInt8](repeating: 0, count: 4)
        context.render(i, toBitmap: &b, rowBytes: 4, bounds: CGRect(x: x, y: y, width: 1, height: 1), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        return b.map { Int($0) }
    }
    private func near(_ a: [Int], _ b: [Int], _ by: Int = 2) -> Bool { zip(a, b).allSatisfy { abs($0 - $1) <= by } }

    @Test func whatIsAtTheTopOfAFileIsHigh() {
        let i = little()
        #expect(i.extent == CGRect(x: 0, y: 0, width: 2, height: 2))
        #expect(px(i, 0, 1) == [255, 0, 0, 255] && px(i, 1, 1) == [0, 255, 0, 255] && px(i, 0, 0) == [0, 0, 255, 255])
        #expect(px(i, 5, 5) == [0, 0, 0, 0])
        let moved = i.transformed(by: CGAffineTransform(translationX: 3, y: 1)), part = i.cropped(to: CGRect(x: 1, y: 1, width: 9, height: 9))
        #expect(moved.extent == CGRect(x: 3, y: 1, width: 2, height: 2) && px(moved, 3, 2) == [255, 0, 0, 255])
        #expect(part.extent == CGRect(x: 1, y: 1, width: 1, height: 1))
        #expect(i.clampedToExtent().extent.isInfinite && px(i.clampedToExtent(), -7, 50) == [255, 0, 0, 255])
        let turned = i.oriented(.right)
        #expect(turned.extent == i.extent && px(turned, 1, 1) == [255, 0, 0, 255] && px(turned, 0, 1) == [0, 0, 255, 255])
    }

    @Test func aFilterIsToldByItsName() throws {
        let f = try #require(CIFilter(name: "CISepiaTone"))
        #expect(CIFilter(name: "CINothingOfTheKind") == nil)
        #expect(f.name == "CISepiaTone" && f.inputKeys == ["inputImage", "inputIntensity"] && f.outputKeys.contains("outputImage"))
        #expect(f.value(forKey: kCIInputIntensityKey) as? Double == 1 && f.outputImage == nil)
        let says = try #require(f.attributes["inputIntensity"] as? [String: Any])
        #expect(says[kCIAttributeSliderMax] as? Double == 1 && says[kCIAttributeClass] as? String == "NSNumber" && f.attributes[kCIAttributeFilterDisplayName] as? String == "Sepia Tone")
        f.setValue(little(), forKey: kCIInputImageKey)
        #expect(near(px(try #require(f.outputImage), 1, 0), [131, 100, 44, 255]))
        f.setValue(0, forKey: kCIInputIntensityKey)
        #expect(near(px(try #require(f.outputImage), 1, 0), [100, 105, 155, 255]))
        #expect(CIFilter.filterNames(inCategory: kCICategoryBlur).contains("CIGaussianBlur"))
    }

    @Test func aFilterIsToldByItsType() throws {
        let f = CIFilter.colorControls()
        f.inputImage = little()
        #expect(f.saturation == 1 && f.contrast == 1 && f.brightness == 0)
        f.saturation = 0
        let gray = px(try #require(f.outputImage), 1, 0)
        #expect(gray[0] == gray[1] && gray[1] == gray[2])
        let m = CIFilter.multiplyBlendMode()
        m.inputImage = CIImage(color: CIColor(red: 1, green: 0, blue: 1))
        m.backgroundImage = little()
        #expect(near(px(try #require(m.outputImage), 1, 0), [100, 0, 155, 255]))
        let g = CIFilter.linearGradient()
        (g.point0, g.point1, g.color0, g.color1) = (.zero, CGPoint(x: 100, y: 0), .red, .blue)
        let over = try #require(g.outputImage)
        #expect(over.extent.isInfinite && near(px(over, 0, 7), [255, 0, 16, 255], 20) && near(px(over, 99, 7), [16, 0, 255, 255], 20))
    }

    @Test func aBlurGoesOverTheEdges() {
        let i = CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: 40, height: 40))
        let b = i.applyingGaussianBlur(sigma: 10), c = i.clampedToExtent().applyingGaussianBlur(sigma: 10).cropped(to: i.extent)
        #expect(b.extent == CGRect(x: -30, y: -30, width: 100, height: 100) && c.extent == i.extent)
        // Half of it is beyond the edge.
        #expect(abs(px(b, 0, 20)[3] - 128) < 12 && px(c, 0, 20) == [255, 255, 255, 255])
        let box = i.applyingFilter("CIBoxBlur", parameters: ["inputRadius": 5])
        #expect(box.extent.width > 40)
    }

    @Test func aCodeForACamera() throws {
        let f = CIFilter.qrCodeGenerator()
        #expect(f.correctionLevel == "M")
        f.message = Data("x".utf8)
        let o = try #require(f.outputImage), c = try #require(context.createCGImage(o, from: o.extent))
        #expect(o.extent == CGRect(x: 0, y: 0, width: 23, height: 23) && (c.width, c.height) == (23, 23))
        let rows = (0..<21).map { y in (0..<21).map { x in px(o, x + 1, 21 - y)[0] > 128 ? "." : "#" }.joined() }
        #expect(rows == [
            "#######.#.....#######",
            "#.....#..#.#..#.....#",
            "#.###.#..#.##.#.###.#",
            "#.###.#.#.##..#.###.#",
            "#.###.#.###.#.#.###.#",
            "#.....#.####..#.....#",
            "#######.#.#.#.#######",
            "........##.##........",
            "#...#.###..#.#####..#",
            "####.......##..#.#.##",
            "#.....####.#..#####..",
            "###....#.#...##.#.#..",
            "##.##.###...###...##.",
            "........#...###...#..",
            "#######.#...##.....#.",
            "#.....#..#.##..#.#.#.",
            "#.###.#.#.##..#######",
            "#.###.#....##..#.#.##",
            "#.###.#..#.#..#####..",
            "#.....#..##..##.#.#..",
            "#######.#.#.###...#.#",
        ])
        let large = o.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        #expect(large.extent.size == CGSize(width: 230, height: 230) && px(large, 10, 219) == [0, 0, 0, 255] && px(large, 9, 219) == [255, 255, 255, 255])
    }

    /// Half in both places of the cubes that were asked for at Apple's: 12, 6, 3 fifteenths of red, green and blue.
    @Test func looksOfPhotos() throws {
        let c = CIImage(color: CIColor(red: 0.8, green: 0.4, blue: 0.2)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4))
        func look(_ n: String, _ v: [String: Any] = [:]) throws -> [Int] { px(try #require(CIFilter(name: n, parameters: v.merging([kCIInputImageKey: c]) { $1 })?.outputImage), 1, 1) }
        #expect(near(try look("CIPhotoEffectChrome"), [248, 137, 6, 255], 4))
        #expect(near(try look("CIPhotoEffectNoir"), [134, 134, 134, 255], 4))
        #expect(near(try look("CIPhotoEffectMono"), [134, 134, 134, 255], 4))
        #expect(near(try look("CIVibrance", ["inputAmount": -1]), [197, 108, 71, 255], 6))
        #expect(near(try look("CIXRay"), [202, 205, 179, 255], 6))
    }

    @Test func cornersGetDark() throws {
        let c = CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: 100, height: 60))
        let f = CIFilter.vignette()
        (f.inputImage, f.intensity, f.radius) = (c, 1, 1)
        let o = try #require(f.outputImage)
        // How much of the light is left: all of it in the middle, and 0.348 in the corner.
        #expect(o.extent == c.extent && px(o, 50, 30)[0] >= 254 && near(px(o, 99, 59), [159, 159, 159, 255], 3))
        #expect(px(o, 0, 0)[0] < px(o, 0, 30)[0])
    }

    @Test func aPictureOfUIKitAndBack() throws {
        let u = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 6)).image { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 10, height: 6)) }
        let i = try #require(CIImage(image: u))
        #expect(u.ciImage == nil && i.extent.size == CGSize(width: 10 * u.scale, height: 6 * u.scale))
        let back = UIImage(ciImage: i, scale: 2, orientation: .up)
        #expect(back.ciImage === i && back.cgImage == nil && back.size == CGSize(width: 5 * u.scale, height: 3 * u.scale))
        // It can be drawn, and is no file.
        let drawn = UIGraphicsImageRenderer(size: back.size).image { _ in back.draw(at: .zero) }
        #expect(px(CIImage(image: drawn)!, 3, 3)[0] > 240)
        #expect(CIColor(color: .red) == CIColor(red: 1, green: 0, blue: 0) && UIColor(ciColor: CIColor(red: 0, green: 1, blue: 0)).cgColor.components?[1] == 1)
    }

    @Test func theSpaceToWorkInIsTheOneAskedFor() {
        let grey = CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: CGRect(x: 0, y: 0, width: 1, height: 1)), srgb = CGColorSpace(name: CGColorSpace.sRGB)!
        func first(_ o: [CIContextOption: Any], _ s: CGColorSpace?) -> Int {
            var p = [UInt8](repeating: 0, count: 4)
            CIContext(options: o).render(grey, toBitmap: &p, rowBytes: 4, bounds: grey.extent, format: .RGBA8, colorSpace: s)
            return Int(p[0])
        }
        // Without a space to write in, the numbers are those that were worked with: light, unless another space was asked for.
        #expect(abs(first([:], nil) - 55) <= 1)
        #expect(abs(first([.workingColorSpace: srgb], nil) - 128) <= 1)
        #expect(abs(first([.workingColorSpace: NSNull()], nil) - 128) <= 1)
        #expect(abs(first([.workingColorSpace: srgb], srgb) - 128) <= 1)
        #expect(CIContext(options: [.workingColorSpace: srgb]).workingColorSpace?.name == CGColorSpace.sRGB)
    }

}

/// Where else Core Image paints to, and what it is given by others.
final class CoreImagePlacesTests: XCTestCase {
    /// Two halves, red below and blue above, of 4 by 4.
    private var halves: CIImage { CIImage(color: CIColor(red: 1, green: 0, blue: 0)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 2)).composited(over: CIImage(color: CIColor(red: 0, green: 0, blue: 1)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4))) }
    func testAPictureIsPaintedWhereItIsAskedFor() throws {
        var room = [UInt8](repeating: 9, count: 8 * 8 * 4)
        try room.withUnsafeMutableBytes { p in
            let d = CIRenderDestination(bitmapData: p.baseAddress!, width: 8, height: 8, bytesPerRow: 32, format: .RGBA8)
            XCTAssertEqual(d.width, 8)
            _ = try CIContext().startTask(toRender: halves, from: CGRect(x: 0, y: 0, width: 4, height: 4), to: d, at: CGPoint(x: 2, y: 1)).waitUntilCompleted()
        }
        func px(_ x: Int, _ row: Int) -> [UInt8] { Array(room[(row * 8 + x) * 4..<(row * 8 + x) * 4 + 4]) }
        // A row up from the bottom: its lowest is the last but one.
        XCTAssertEqual(px(2, 6), [255, 0, 0, 255])
        XCTAssertEqual(px(5, 3), [0, 0, 255, 255])
        XCTAssertEqual(px(1, 6), [9, 9, 9, 9])
        XCTAssertEqual(px(2, 7), [9, 9, 9, 9])
        try room.withUnsafeMutableBytes { _ = try CIContext().startTask(toClear: CIRenderDestination(bitmapData: $0.baseAddress!, width: 8, height: 8, bytesPerRow: 32, format: .RGBA8)).waitUntilCompleted() }
        XCTAssertEqual(px(2, 6), [0, 0, 0, 0])
    }
    func testWhatPaintsOverItselfKeepsTheRest() throws {
        let all = CGRect(x: 0, y: 0, width: 4, height: 4), a = try XCTUnwrap(CIImageAccumulator(extent: all, format: .RGBA8))
        XCTAssertEqual(a.extent, all)
        a.setImage(halves)
        a.setImage(CIImage(color: CIColor(red: 0, green: 1, blue: 0)).cropped(to: all), dirtyRect: CGRect(x: 0, y: 0, width: 2, height: 2))
        let p = try XCTUnwrap(CIContext().createCGImage(a.image(), from: all)?.dataProvider?.data as Data?)
        XCTAssertEqual(Array(p[(3 * 4 + 1) * 4..<(3 * 4 + 1) * 4 + 4]), [0, 255, 0, 255])
        XCTAssertEqual(Array(p[(3 * 4 + 2) * 4..<(3 * 4 + 2) * 4 + 4]), [255, 0, 0, 255])
        XCTAssertEqual(Array(p[0..<4]), [0, 0, 255, 255])
        a.clear()
        XCTAssertEqual(try XCTUnwrap(CIContext().createCGImage(a.image(), from: all)?.dataProvider?.data as Data?)[3], 0)
        XCTAssertNil(CIImageAccumulator(extent: .infinite, format: .RGBA8))
    }
    /// A kernel that is there already mixes as the filter of its name.
    func testKernelsThatAreThereMixAsFiltersDo() throws {
        let all = CGRect(x: 0, y: 0, width: 1, height: 1), s = CIImage(color: CIColor(red: 0.8, green: 0.3, blue: 0.1, alpha: 0.5)).cropped(to: all), b = CIImage(color: CIColor(red: 0.2, green: 0.6, blue: 0.9)).cropped(to: all)
        func px(_ i: CIImage?) throws -> [UInt8] { [UInt8](try XCTUnwrap(CIContext().createCGImage(try XCTUnwrap(i), from: all)?.dataProvider?.data as Data?)) }
        for (k, f) in [(CIBlendKernel.sourceOver, "CISourceOverCompositing"), (.multiply, "CIMultiplyBlendMode"), (.screen, "CIScreenBlendMode"), (.softLight, "CISoftLightBlendMode"), (.luminosity, "CILuminosityBlendMode"), (.componentAdd, "CIAdditionCompositing")] {
            XCTAssertEqual(try px(k.apply(foreground: s, background: b)), try px(s.applyingFilter(f, parameters: ["inputBackgroundImage": b])), f)
        }
        XCTAssertEqual(try px(CIBlendKernel.clear.apply(foreground: s, background: b)), [0, 0, 0, 0])
        XCTAssertEqual(try px(CIBlendKernel.destination.apply(foreground: s, background: b)), try px(b))
    }
    /// Version 1 with the least to correct holds 19 bytes: the word and what fills them up.
    func testACodeIsMadeOfWhatACameraReadInOne() throws {
        let word = [UInt8]("blink".utf8)
        var bits = [false, true, false, false] + (0..<8).map { word.count >> (7 - $0) & 1 == 1 }
        for b in word { bits += (0..<8).map { b >> (7 - $0) & 1 == 1 } }
        bits += [false, false, false, false]
        var bytes = stride(from: 0, to: bits.count, by: 8).map { i in (0..<8).reduce(UInt8(0)) { $0 << 1 | (bits[i + $1] ? 1 : 0) } }, fill: UInt8 = 0xEC
        while bytes.count < 19 { bytes.append(fill); fill ^= 0xEC ^ 0x11 }
        let plain = CIFilter.qrCodeGenerator(), code = CIFilter.barcodeGenerator()
        (plain.message, plain.correctionLevel) = (Data(word), "L")
        let one = try XCTUnwrap(plain.outputImage)
        func px(_ i: CIImage) throws -> Data { try XCTUnwrap(CIContext().createCGImage(i, from: i.extent)?.dataProvider?.data as Data?) }
        let want = try px(one)
        // One of the eight patterns is the one that the generator chose.
        XCTAssertTrue(try (UInt8(0)..<8).contains { m in
            code.barcodeDescriptor = try XCTUnwrap(CIQRCodeDescriptor(payload: Data(bytes), symbolVersion: 1, maskPattern: m, errorCorrectionLevel: .levelL))
            let o = try XCTUnwrap(code.outputImage)
            return try o.extent == one.extent && px(o) == want
        })
    }
    func testFramesWithTheirLightApart() throws {
        var b: CVPixelBuffer?
        CVPixelBufferCreate(nil, 4, 4, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, nil, &b)
        let f = try XCTUnwrap(b)
        CVPixelBufferLockBaseAddress(f, [])
        memset(CVPixelBufferGetBaseAddressOfPlane(f, 0), 128, 4 * CVPixelBufferGetBytesPerRowOfPlane(f, 0))
        memset(CVPixelBufferGetBaseAddressOfPlane(f, 1), 128, 2 * CVPixelBufferGetBytesPerRowOfPlane(f, 1))
        CVPixelBufferUnlockBaseAddress(f, [])
        let p = [UInt8](try XCTUnwrap(CIContext().createCGImage(CIImage(cvPixelBuffer: f), from: CGRect(x: 0, y: 0, width: 4, height: 4))?.dataProvider?.data as Data?))
        for k in 0..<3 { XCTAssertEqual(Double(p[k]), 128, accuracy: 1) }
    }
    func testLinesFromPointToPoint() throws {
        let m = CIFilter.meshGenerator()
        (m.width, m.color) = (4, CIColor(red: 1, green: 0, blue: 0))
        m.mesh = [CIVector(x: 10, y: 10, z: 30, w: 10)]
        let i = try XCTUnwrap(m.outputImage), c = try XCTUnwrap(CIContext().createCGImage(i, from: CGRect(x: 0, y: 0, width: 40, height: 20))), p = try XCTUnwrap(c.dataProvider?.data as Data?)
        let at = (9 * 40 + 20) * 4
        XCTAssertEqual(Array(p[at..<at + 4]), [255, 0, 0, 255])
        XCTAssertEqual(p[(2 * 40 + 20) * 4 + 3], 0)
    }
}
