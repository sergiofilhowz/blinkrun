import ImageIO
import SwiftUI
import UIKit
import XCTest
@testable import App

/// What is drawn is looked at here by its pixels: the colour at a point, and where there is ink at all.
@MainActor final class PixelTests: XCTestCase {
    /// Where a picture goes when somebody wants to look at it: `PICTURES=folder` keeps each one there.
    static func keep(_ i: UIImage, _ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["PICTURES"], let png = i.pngData() else { return }
        try? png.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
    }

    func testAViewIsAPicture() throws {
        let root = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 120))
        root.backgroundColor = .white
        let box = UIView(frame: CGRect(x: 20, y: 20, width: 60, height: 40))
        (box.backgroundColor, box.layer.cornerRadius) = (UIColor(red: 1, green: 0, blue: 0, alpha: 1), 12)
        let words = UILabel(frame: CGRect(x: 20, y: 70, width: 160, height: 30))
        words.text = "Bread & Milk"
        words.font = .systemFont(ofSize: 20, weight: .semibold)
        let sheer = UIView(frame: CGRect(x: 100, y: 20, width: 60, height: 40))
        (sheer.backgroundColor, sheer.alpha) = (.black, 0.5)
        for v in [box, words, sheer] { root.addSubview(v) }
        let picture = UIGraphicsImageRenderer(size: root.bounds.size, format: .init(for: UITraitCollection(displayScale: 2))).image { _ in
            root.drawHierarchy(in: root.bounds, afterScreenUpdates: true)
        }
        Self.keep(picture, "view")
        XCTAssertEqual(picture.cgImage?.width, 400)
        let seen = Pixels(picture)
        XCTAssertEqual(seen.at(5, 5), [255, 255, 255, 255])
        XCTAssertEqual(seen.at(50, 40), [255, 0, 0, 255])
        XCTAssertEqual(seen.at(20, 20), [255, 255, 255, 255], "the corner is round")
        XCTAssertEqual(Double(seen.at(130, 40)[0]), 127.5, accuracy: 2)
        XCTAssertGreaterThan(seen.ink(in: CGRect(x: 20, y: 70, width: 160, height: 30)), 200)
        XCTAssertEqual(seen.ink(in: CGRect(x: 20, y: 102, width: 160, height: 15)), 0)
    }

    func testAPictureIsReadAsItWasWritten() throws {
        let first = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 4), format: .init(for: UITraitCollection(displayScale: 1))).image { c in
            UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 1).setFill()
            c.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
        let again = try XCTUnwrap(UIImage(data: XCTUnwrap(first.pngData())))
        XCTAssertEqual(again.size, CGSize(width: 8, height: 4))
        XCTAssertEqual(Pixels(again).at(1, 1), [51, 102, 153, 255])
        XCTAssertEqual(Pixels(again).at(6, 1), [0, 0, 0, 0])
    }

    /// One white px among black ones, four times as wide and a quarter of it: the way between two px goes in steps.
    func testAPictureIsDrawnLargerAndSmaller() throws {
        func row(_ white: Range<Int>, of n: Int, to w: Int, _ q: CGInterpolationQuality = .medium) throws -> [Int] {
            let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)), last = CGImageAlphaInfo.premultipliedLast.rawValue
            func context(_ w: Int) throws -> CGContext { try XCTUnwrap(CGContext(data: nil, width: w, height: 3, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: last)) }
            let from = try context(n), to = try context(w)
            from.setFillColor(red: 0, green: 0, blue: 0, alpha: 1); from.fill(CGRect(x: 0, y: 0, width: n, height: 3))
            from.setFillColor(red: 1, green: 1, blue: 1, alpha: 1); from.fill(CGRect(x: white.lowerBound, y: 0, width: white.count, height: 3))
            to.interpolationQuality = q
            to.draw(try XCTUnwrap(from.makeImage()), in: CGRect(x: 0, y: 0, width: w, height: 3))
            let p = try XCTUnwrap(to.data).assumingMemoryBound(to: UInt8.self)
            return (0..<w).map { Int(p[to.bytesPerRow + 4 * $0]) }
        }
        for (a, b) in zip(try row(3..<4, of: 8, to: 32)[9..<19], [0, 15, 63, 192, 240, 240, 192, 63, 15, 0]) { XCTAssertEqual(Double(a), Double(b), accuracy: 1) }
        XCTAssertEqual(try row(26..<28, of: 100, to: 25)[5..<8].map { $0 }, [0, 128, 0])
        // Unless it is asked to be quick, each px weighs more than it covers, as on Apple's.
        for q in [CGInterpolationQuality.default, .high] { for (a, b) in zip(try row(16..<17, of: 64, to: 16, q)[2..<7], [0, 10, 56, 0, 0]) { XCTAssertEqual(Double(a), Double(b), accuracy: 1) } }
    }

    /// Edges are smooth where they are both allowed and asked for.
    func testEdgesAreSmoothIfBothWantIt() throws {
        func edge(_ set: (CGContext) -> Void) throws -> UInt8 {
            let c = try XCTUnwrap(CGContext(data: nil, width: 4, height: 1, bitsPerComponent: 8, bytesPerRow: 16, space: try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            set(c)
            c.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
            c.fill(CGRect(x: 0, y: 0, width: 1.5, height: 1))
            return try XCTUnwrap(c.data).assumingMemoryBound(to: UInt8.self)[7]
        }
        func isHard(_ v: UInt8) -> Bool { v == 0 || v == 255 }
        XCTAssertEqual(Double(try edge { _ in }), 128, accuracy: 1)
        XCTAssertTrue(isHard(try edge { $0.setShouldAntialias(false) }))
        XCTAssertTrue(isHard(try edge { $0.setAllowsAntialiasing(false); $0.setShouldAntialias(true) }))
        XCTAssertEqual(Double(try edge { $0.setAllowsAntialiasing(true); $0.setShouldAntialias(true) }), 128, accuracy: 1)
    }

    /// And as tiles.
    func testTilesOfAPictureAreDrawnLarger() throws {
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)), last = CGImageAlphaInfo.premultipliedLast.rawValue
        func context(_ w: Int, _ h: Int) throws -> CGContext { try XCTUnwrap(CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: last)) }
        let from = try context(4, 4), to = try context(20, 8)
        for i in 0..<16 { let (x, y) = (i % 4, i / 4), v: CGFloat = (x + y) % 2 == 0 ? 1 : 0; from.setFillColor(red: v, green: v, blue: v, alpha: 1); from.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
        to.draw(try XCTUnwrap(from.makeImage()), in: CGRect(x: 0, y: 0, width: 8, height: 8), byTiling: true)
        let p = try XCTUnwrap(to.data).assumingMemoryBound(to: UInt8.self)
        for x in [1, 2, 3, 4, 5, 6, 9, 10] { XCTAssertEqual(Double(p[to.bytesPerRow + 4 * x]), [56, 56, 199, 199][x % 4], accuracy: 1) }
    }

    /// A layer as a screen has it, which isn't always what it draws into a context.
    private func shown(_ l: CALayer) -> Pixels {
        let w = UIWindow(frame: l.bounds)
        w.backgroundColor = .white
        w.layer.addSublayer(l)
        w.isHidden = false
        defer { w.isHidden = true }
        return Pixels(UIGraphicsImageRenderer(size: l.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
    }

    /// From one colour of a layer to the next goes each number by itself, and so does the opacity: half way to clear black, red is darker.
    func testALayerGoesFromColourToColour() {
        func row(_ a: UIColor, _ b: UIColor) -> [[UInt8]] {
            let l = CAGradientLayer()
            (l.frame, l.startPoint, l.endPoint, l.colors) = (CGRect(x: 0, y: 0, width: 101, height: 4), CGPoint(x: 0, y: 0.5), CGPoint(x: 1, y: 0.5), [a.cgColor, b.cgColor])
            let p = shown(l)
            return [0, 20, 50, 80, 100].map { p.at($0, 2) }
        }
        func near(_ a: [[UInt8]], _ b: [[Int]], line: UInt = #line) { for (x, y) in zip(a, b) { for (v, w) in zip(x, y) { XCTAssertEqual(Double(v), Double(w), accuracy: 3, line: line) } } }
        near(row(.red, .clear), [[254, 1, 1], [214, 51, 51], [191, 128, 128], [214, 204, 204], [254, 254, 254]])
        near(row(.red, .blue), [[254, 0, 1], [204, 0, 51], [128, 0, 128], [51, 0, 204], [1, 0, 254]])
    }

    /// It is made in a square and drawn out to the layer's room: from one corner to the one across, the other two have the colour of the middle.
    func testALayersGradientIsDrawnOutWithIt() {
        let l = CAGradientLayer()
        (l.frame, l.startPoint, l.endPoint, l.colors) = (CGRect(x: 0, y: 0, width: 200, height: 50), .zero, CGPoint(x: 1, y: 1), [UIColor.red.cgColor, UIColor.blue.cgColor])
        let p = shown(l)
        for (x, y, red) in [(0.0, 0.0, 255), (199, 0, 128), (0, 49, 128), (100, 25, 128), (199, 49, 0), (100, 0, 191)] { XCTAssertEqual(Double(p.at(x, y)[0]), Double(red), accuracy: 3, "\(x), \(y)") }
    }

    /// Places out of order, beyond the ends, one colour alone and points that are the same, as a phone shows them.
    func testALayersOddGradients() {
        let red = UIColor(red: 1, green: 0, blue: 0, alpha: 1).cgColor, green = UIColor(red: 0, green: 1, blue: 0, alpha: 1).cgColor, blue = UIColor(red: 0, green: 0, blue: 1, alpha: 1).cgColor
        func row(_ colors: [CGColor], _ at: [NSNumber]?, _ type: CAGradientLayerType = .axial, _ from: CGPoint = .zero, _ to: CGPoint = CGPoint(x: 1, y: 0)) -> Pixels {
            let l = CAGradientLayer()
            (l.frame, l.type, l.startPoint, l.endPoint, l.colors, l.locations) = (CGRect(x: 0, y: 0, width: 100, height: 50), type, from, to, colors, at)
            return shown(l)
        }
        func same(_ p: Pixels, _ all: [(Double, Double, [Int])], line: UInt = #line) {
            for (x, y, c) in all { for i in 0..<3 { XCTAssertEqual(Double(p.at(x, y)[i]), Double(c[i]), accuracy: 3, "\(x), \(y)", line: line) } }
        }
        same(row([red, green, blue], [0.8, 0.2, 1]), [(10, 5, [255, 0, 0]), (78, 5, [255, 0, 0]), (82, 5, [0, 56, 199]), (99, 5, [0, 1, 254])])
        same(row([red, green, blue], [-0.5, 0.5, 1.5]), [(0, 5, [127, 128, 0]), (25, 5, [63, 192, 0]), (50, 5, [0, 254, 1]), (99, 5, [0, 128, 127])])
        same(row([red, green, blue], [0.25, 0.5]), [(20, 5, [255, 0, 0]), (50, 5, [0, 254, 1]), (75, 5, [0, 126, 129])])
        same(row([red], nil), [(50, 25, [255, 255, 255])])
        let p = CGPoint(x: 0.3, y: 0.3)
        same(row([red, blue], nil, .axial, p, p), [(20, 5, [0, 0, 255]), (45, 5, [0, 0, 255]), (55, 5, [255, 0, 0]), (20, 25, [255, 0, 0]), (5, 25, [0, 0, 255])])
        same(row([red, blue], nil, .radial, p, p), [(30, 15, [255, 0, 0]), (90, 45, [255, 0, 0])])
        same(row([red, green, blue, red], nil, .conic, p, p), [(5, 5, [64, 191, 0]), (90, 45, [64, 191, 0])])
    }

    /// Inks are no lights: what they make together is duller than the numbers say.
    func testInksOnPaper() throws {
        let c = try XCTUnwrap(CGColor(colorSpace: XCTUnwrap(CGColorSpace(name: CGColorSpace.genericCMYK)), components: [0, 0, 0.5, 0.25, 1])?.converted(to: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)), intent: .defaultIntent, options: nil)?.components)
        for (v, w) in zip(c, [0.773, 0.741, 0.466, 1]) { XCTAssertEqual(v, w, accuracy: 0.01) }
    }

    /// A picture of 40 × 20 whose left half is red, in a file with these looks.
    private func file(_ type: String, _ looks: [CFString: Any]) throws -> CGImageSource {
        let p = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20), format: .init(for: UITraitCollection(displayScale: 1))).image { c in
            UIColor.white.setFill()
            c.fill(CGRect(x: 0, y: 0, width: 40, height: 20))
            UIColor(red: 1, green: 0, blue: 0, alpha: 1).setFill()
            c.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
        }
        let to = NSMutableData(), d = try XCTUnwrap(CGImageDestinationCreateWithData(to, type as CFString, 1, nil))
        CGImageDestinationAddImage(d, try XCTUnwrap(p.cgImage), looks as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(d))
        return try XCTUnwrap(CGImageSourceCreateWithData(to, nil))
    }
    func testAPictureSaysHowItIsToBeTurned() throws {
        for type in ["public.jpeg", "public.png"] {
            let s = try file(type, [kCGImagePropertyOrientation: 6, kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFDateTime: "2026:01:02 03:04:05"]])
            let looks = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any])
            XCTAssertEqual(looks[kCGImagePropertyOrientation] as? Int, 6)
            XCTAssertEqual(looks[kCGImagePropertyPixelWidth] as? Int, 40)
            let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 20] as CFDictionary
            let small = try XCTUnwrap(CGImageSourceCreateThumbnailAtIndex(s, 0, options))
            XCTAssertEqual([small.width, small.height], [10, 20])
            // A quarter to the right: what was at the left is at the top.
            let p = Pixels(UIImage(cgImage: small))
            XCTAssertLessThan(p.at(5, 4)[1], 20, type)
            XCTAssertGreaterThan(p.at(5, 15)[1], 235, type)
        }
    }
    func testAPictureIsReadSmallerThanItIs() throws {
        for interlaced in [0, 1] {
            let s = try file("public.png", [kCGImagePropertyPNGDictionary: [kCGImagePropertyPNGInterlaceType: interlaced]])
            let looks = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any])
            XCTAssertEqual((looks[kCGImagePropertyPNGDictionary] as? [CFString: Any])?[kCGImagePropertyPNGInterlaceType] as? Int, interlaced)
            let small = try XCTUnwrap(CGImageSourceCreateImageAtIndex(s, 0, [kCGImageSourceSubsampleFactor: 4] as CFDictionary))
            XCTAssertEqual([small.width, small.height], [10, 5])
            let p = Pixels(UIImage(cgImage: small))
            XCTAssertEqual(p.at(4, 2), [255, 0, 0, 255])
            XCTAssertEqual(p.at(5, 2), [255, 255, 255, 255])
        }
    }
    func testAPictureIsWrittenAwayFromTheMainActor() async throws {
        let star = try XCTUnwrap(UIImage(systemName: "star.fill")), wide = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 40, height: 20)) }
        let (bytes, small) = await Task.detached { (star.pngData(), wide.preparingThumbnail(of: CGSize(width: 20, height: 10))?.size) }.value
        XCTAssertGreaterThan(try XCTUnwrap(UIImage(data: XCTUnwrap(bytes))).size.width, 10)
        XCTAssertEqual(small, CGSize(width: 20, height: 10))
    }
    func testAPictureMayBeVeryLong() {
        let p = Pixels(UIGraphicsImageRenderer(size: CGSize(width: 60_000, height: 4), format: .init(for: UITraitCollection(displayScale: 1))).image { c in
            UIColor.black.setFill()
            c.fill(CGRect(x: 59_990, y: 0, width: 10, height: 4))
        })
        XCTAssertEqual(p.width, 60_000)
        XCTAssertEqual(p.at(59_989, 2), [0, 0, 0, 0])
        XCTAssertEqual(p.at(59_991, 2), [0, 0, 0, 255])
    }

    // MARK: SwiftUI

    private struct Corner: Shape {
        var fixed = false
        var layoutDirectionBehavior: LayoutDirectionBehavior { fixed ? .fixed : .mirrors }
        func path(in r: CGRect) -> Path { Path { p in p.move(to: r.origin); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath() } }
    }
    func testShapesAreTurnedWhereOneReadsFromTheRight() throws {
        func seen(_ v: some View) throws -> Pixels { try picture(v.frame(width: 20, height: 20).environment(\.layoutDirection, .rightToLeft)) }
        XCTAssertEqual(try seen(Corner()).at(2, 15), [0, 0, 0, 0])
        XCTAssertEqual(try seen(Corner()).at(18, 15), [0, 0, 0, 255])
        XCTAssertEqual(try seen(Corner(fixed: true)).at(2, 15), [0, 0, 0, 255])
        XCTAssertEqual(try seen(Color.black.clipShape(Corner())).at(2, 15), [0, 0, 0, 0])
    }
    func testAnAccentStandsOverItsLetter() throws {
        let one = try picture(Text("caf\u{E9}")), two = try picture(Text("cafe\u{301}"))
        XCTAssertEqual([one.width, one.height], [two.width, two.height])
        XCTAssertTrue(one.bytes == two.bytes)
    }

    /// A shape is asked for its path in a room that begins at zero, wherever it is, and an app may take it at its word.
    func testAShapeThatOnlyLooksAtTheSizeIsInItsPlace() throws {
        struct Block: Shape { func path(in r: CGRect) -> Path { Path(CGRect(x: 0, y: 0, width: r.width / 2, height: r.height)) } }
        let red: [UInt8] = [255, 0, 0, 255], block = Block().fill(Color(red: 1, green: 0, blue: 0)).frame(width: 20, height: 20)
        let p = try picture(block.padding(.leading, 30).padding(.top, 10))
        XCTAssertEqual(p.at(35, 20), red)
        XCTAssertEqual(p.at(45, 20)[3], 0)
        XCTAssertEqual(p.at(5, 5)[3], 0)
        let over = try picture(Color(red: 1, green: 0, blue: 0).frame(width: 20, height: 20).clipShape(Block()).padding(.leading, 30))
        XCTAssertEqual(over.at(35, 10), red)
        XCTAssertEqual(over.at(45, 10)[3], 0)
    }
    /// Changes of the look are seen in a mirror too, where words go to the left; so are a switch and some symbols.
    func testEffectsAreTurnedOver() throws {
        func half(_ v: some View, _ way: LayoutDirection) throws -> (left: Int, right: Int) {
            let p = try picture(v.frame(width: 60, height: 30).background(.white).environment(\.layoutDirection, way))
            return (p.ink(in: CGRect(x: 0, y: 0, width: 30, height: 30)), p.ink(in: CGRect(x: 30, y: 0, width: 30, height: 30)))
        }
        for way in [LayoutDirection.leftToRight, .rightToLeft] {
            let turned = way == .rightToLeft
            for (n, v) in [AnyView(Color.red.frame(width: 40, height: 10).scaleEffect(x: 0.25, anchor: .leading)), AnyView(Color.red.frame(width: 10, height: 10).transformEffect(CGAffineTransform(translationX: -12, y: 0))),
                           AnyView(Color.red.frame(width: 10, height: 10).visualEffect { e, _ in e.offset(x: -12) })].enumerated() {
                let h = try half(v, way)
                XCTAssertEqual(turned ? h.right > 2 * h.left : h.left > 2 * h.right, true, "\(n) \(way) \(h)")
            }
        }
        let on = Toggle("", isOn: .constant(true)).labelsHidden()
        XCTAssertEqual(try picture(on).at(44, 14), [255, 255, 255, 255])
        XCTAssertEqual(try picture(on.environment(\.layoutDirection, .rightToLeft)).at(17, 14), [255, 255, 255, 255])
        let plain = try half(Image(systemName: "chevron.forward").offset(x: 2), .leftToRight), turned = try half(Image(systemName: "chevron.forward").offset(x: 2), .rightToLeft)
        XCTAssertLessThanOrEqual(abs(plain.left - turned.right), 8)
    }
    /// A view of UIKit has the colours of the part of the tree that it is in.
    func testAViewOfUIKitKnowsItsSurroundings() throws {
        struct Ground: UIViewRepresentable { func makeUIView(context: Context) -> UIView { let v = UIView(); v.backgroundColor = .systemBackground; return v }; func updateUIView(_ v: UIView, context: Context) {} }
        let p = try picture(HStack(spacing: 0) { Ground().frame(width: 10, height: 10); Ground().frame(width: 10, height: 10).environment(\.colorScheme, .dark) })
        XCTAssertEqual(p.at(5, 5), [255, 255, 255, 255])
        XCTAssertEqual(p.at(15, 5), [0, 0, 0, 255])
    }
    private func picture(_ v: some View, scale: CGFloat = 2) throws -> Pixels {
        let r = ImageRenderer(content: v)
        r.scale = scale
        return Pixels(try XCTUnwrap(r.uiImage))
    }
    func testShapesStacksAndColours() throws {
        let p = try picture(HStack(spacing: 0) {
            Color(red: 1, green: 0, blue: 0).frame(width: 10, height: 20)
            Circle().fill(.black).frame(width: 20, height: 20)
            Rectangle().fill(Color(white: 0.5)).frame(width: 10, height: 20).opacity(0.5)
        })
        XCTAssertEqual([p.width, p.height], [80, 40])
        XCTAssertEqual(p.at(5, 10), [255, 0, 0, 255])
        XCTAssertEqual(p.at(20, 10), [0, 0, 0, 255])
        XCTAssertEqual(p.at(11, 1), [0, 0, 0, 0], "a corner that the circle leaves free")
        XCTAssertEqual(Int(p.at(35, 10)[3]), 128, accuracy: 2)
    }
    /// One that is opaque blurs nothing, on Apple's simulator.
    func testABlurThatIsOpaqueIsNone() throws {
        func seen(_ opaque: Bool) throws -> Pixels { try picture(HStack(spacing: 0) { Color(red: 1, green: 0, blue: 0); Color(red: 0, green: 0, blue: 1) }.frame(width: 20, height: 20).blur(radius: 4, opaque: opaque).padding(10).background(.white)) }
        let hard = try seen(true), soft = try seen(false)
        XCTAssertEqual(hard.at(8, 20), [255, 255, 255, 255])
        XCTAssertEqual(hard.at(10.5, 20)[1], 0)
        XCTAssertEqual(hard.at(19, 11), [255, 0, 0, 255])
        XCTAssertEqual(hard.at(21, 11), [0, 0, 255, 255])
        XCTAssertLessThan(soft.at(8, 20)[1], 240)
        XCTAssertGreaterThan(soft.at(10.5, 20)[1], 60)
    }
    /// A style's own shadows are seen on all that is drawn with it, not on shapes alone.
    func testAStyleBringsItsShadows() throws {
        let red = Color(red: 1, green: 0, blue: 0), heavy = Font.system(size: 60, weight: .black)
        func seen(_ v: some View) throws -> Pixels { try picture(v.font(heavy).frame(width: 60, height: 80)) }
        /// Whether there is red that is darker than it was said, and something that is black and thin.
        func has(_ p: Pixels) -> (inner: Bool, drop: Bool) {
            var (inner, drop) = (false, false)
            for x in 0..<60 { for y in 0..<80 {
                let c = p.at(Double(x), Double(y))
                if c[3] == 255, c[0] < 200, c[1] < 8 { inner = true }
                if c[0] < 8, c[3] > 30, c[3] < 250 { drop = true }
            } }
            return (inner, drop)
        }
        let inner = red.shadow(.inner(color: .black, radius: 2, x: 3, y: 3)), drop = red.shadow(.drop(color: .black.opacity(0.5), radius: 2, x: 5, y: 5))
        func both(_ name: String, _ make: (AnyShapeStyle) -> AnyView) throws {
            let (a, b, plain) = (has(try seen(make(AnyShapeStyle(inner)))), has(try seen(make(AnyShapeStyle(drop)))), has(try seen(make(AnyShapeStyle(red)))))
            XCTAssertTrue(a.inner, name); XCTAssertTrue(b.drop, name)
            XCTAssertFalse(plain.inner || plain.drop, name)
        }
        try both("words around") { AnyView(Text("I").foregroundStyle($0)) }
        try both("words themselves") { AnyView(Text("I").foregroundStyle($0) + Text(verbatim: "")) }
        try both("a sign") { AnyView(Image(systemName: "heart.fill").foregroundStyle($0)) }
        try both("a line") { AnyView(Circle().stroke($0, lineWidth: 12).padding(14)) }
        try both("a canvas") { s in AnyView(Canvas { c, _ in c.fill(Path(CGRect(x: 10, y: 10, width: 30, height: 30)), with: .style(s)) }) }
    }
    /// A sign among words is painted with what they are painted with, also where that is no single colour.
    func testASignAmongWordsHasTheirInk() throws {
        let p = try picture(Text(Image(systemName: "square.fill")).font(.system(size: 60)).foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0, blue: 0), Color(red: 0, green: 0, blue: 1)], startPoint: .top, endPoint: .bottom)).frame(width: 80, height: 80))
        XCTAssertGreaterThan(p.at(40, 20)[0], p.at(40, 60)[0])
        XCTAssertLessThan(p.at(40, 20)[2], p.at(40, 60)[2])
    }
    func testAGroupFadesEachPartByItselfUnlessItIsMadeOne() throws {
        let two = ZStack { Color.black; Color.black }.frame(width: 10, height: 10)
        XCTAssertEqual(Int(try picture(two.opacity(0.5)).at(5, 5)[3]), 191, accuracy: 2)
        XCTAssertEqual(Int(try picture(two.compositingGroup().opacity(0.5)).at(5, 5)[3]), 128, accuracy: 2)
    }
    func testAGradientGoesThroughOklab() throws {
        let p = try picture(LinearGradient(colors: [Color(red: 1, green: 56 / 255, blue: 60 / 255), Color(red: 0, green: 136 / 255, blue: 1)], startPoint: .top, endPoint: .bottom).frame(width: 10, height: 100))
        // As read off Apple's simulator.
        for (a, b) in zip(p.at(5, 50), [172, 121, 168, 255]) { XCTAssertEqual(Int(a), b, accuracy: 3) }
    }
    /// Half of the way is where the eye has it, and the way there goes by roots of 2.2: read off Apple's simulator.
    func testAGradientHasOneStepBetweenItsColours() throws {
        let p = try picture(LinearGradient(colors: [Color(white: 1), Color(white: 0)], startPoint: .leading, endPoint: .trailing).frame(width: 200, height: 10))
        for (x, v) in [(CGFloat(50), 178), (100, 99), (150, 45), (186, 5)] { XCTAssertEqual(Int(p.at(x, 5)[0]), v, accuracy: 2, "at \(x)") }
        let device = try picture(Rectangle().fill(.linearGradient(Gradient(colors: [Color(white: 1), Color(white: 0)]).colorSpace(.device), startPoint: .leading, endPoint: .trailing)).frame(width: 200, height: 10))
        for (x, v) in [(CGFloat(50), 191), (100, 127), (150, 63)] { XCTAssertEqual(Int(device.at(x, 5)[0]), v, accuracy: 2, "as written, at \(x)") }
    }
    func testGradientsAroundAMiddleAreStretchedToTheirRoom() throws {
        func halves(_ at: CGFloat) -> [Gradient.Stop] { [.init(color: .black, location: 0), .init(color: .black, location: at), .init(color: .white, location: at), .init(color: .white, location: 1)] }
        // Down to the right, by as much each way, where the room is twice as wide as high: 63 degrees of the square, and not 45.
        let turn = try picture(AngularGradient(stops: halves(0.15), center: .center).frame(width: 200, height: 100))
        XCTAssertEqual(turn.at(130, 80)[0], 255)
        XCTAssertEqual(turn.at(190, 70)[0], 0)
        let round = try picture(EllipticalGradient(stops: halves(0.5)).frame(width: 200, height: 100))
        XCTAssertEqual([round.at(145, 50)[0], round.at(155, 50)[0], round.at(100, 73)[0], round.at(100, 77)[0]], [0, 255, 0, 255])
    }
    /// What is said to be round fades by how far its edge is, and a path by what it covers.
    func testEdgesOfWhatIsRound() throws {
        let box = CGRect(x: 0, y: 0, width: 20, height: 20), ring = Path { p in p.addEllipse(in: box) }
        func corner(_ p: Path) throws -> Int { Int(try picture(p.fill(.black).frame(width: 20, height: 20), scale: 1).at(2, 2)[3]) }
        XCTAssertEqual(try corner(Path(ellipseIn: box)), 18, accuracy: 2)
        XCTAssertEqual(try corner(ring), 2, accuracy: 3)
        // Where a line ends its corner is a quarter of a px.
        let line = try picture(Rectangle().strokeBorder(.black, lineWidth: 3).frame(width: 19, height: 19).padding(0.5), scale: 1)
        XCTAssertEqual(line.at(10, 1)[3], 255)
        let turned = try picture(Rectangle().fill(.black).frame(width: 20, height: 10).rotationEffect(.degrees(90)).frame(width: 20, height: 20), scale: 1)
        XCTAssertEqual([turned.at(4, 10)[3], turned.at(5, 10)[3], turned.at(14, 10)[3], turned.at(15, 10)[3]], [0, 255, 255, 0])
    }
    /// Turns of a gradient, as read off Apple's simulator: more than one goes on to its end, one that goes back has no way between, and along a line it isn't stretched and goes in eight steps.
    func testTurnsOfAGradient() throws {
        let hues = Gradient(colors: [Color(red: 1, green: 0, blue: 0), Color(red: 0, green: 1, blue: 0), Color(red: 0, green: 0, blue: 1)])
        let two = Gradient(stops: [.init(color: Color(red: 1, green: 0, blue: 0), location: 0.2), .init(color: Color(red: 0, green: 0, blue: 1), location: 0.6)])
        func check(_ v: some View, _ all: [(CGFloat, CGFloat, [Int])], _ line: UInt = #line) throws {
            let p = try picture(v.frame(width: 118, height: 74), scale: 3)
            for (x, y, c) in all { for (a, b) in zip(p.at(x, y), c) { XCTAssertEqual(Int(a), b, accuracy: 8, "at \(x), \(y)", line: line) } }
        }
        try check(Rectangle().fill(.angularGradient(hues, center: .center, startAngle: .zero, endAngle: .degrees(600))), [(20, 10, [0, 43, 250]), (100, 10, [0, 247, 65]), (100, 60, [0, 199, 162]), (20, 60, [0, 138, 214])])
        try check(Rectangle().fill(.angularGradient(hues, center: .center, startAngle: .degrees(200), endAngle: .degrees(20))), [(20, 10, [0, 0, 254]), (100, 10, [255, 0, 1]), (20, 60, [255, 0, 0])])
        try check(AngularGradient(gradient: hues, center: .center).clipShape(Circle()), [(59, 6, [0, 169, 191]), (90, 37, [188, 69, 124]), (59, 68, [208, 167, 0]), (28, 37, [10, 254, 5])])
        try check(Circle().strokeBorder(.angularGradient(two, center: .center, startAngle: .zero, endAngle: .degrees(360)), lineWidth: 12), [(59, 6, [1, 1, 255]), (59, 68, [227, 57, 76]), (28, 37, [82, 72, 210])])
        for v: any ShapeStyle in [.radialGradient(hues, center: .center, startRadius: 20, endRadius: 20), .linearGradient(hues, startPoint: .center, endPoint: .center)] { try check(Rectangle().fill(AnyShapeStyle(v)), [(5, 5, [0, 0, 255])]) }
    }
    /// A line is as wide as it says however thin it is, dashes begin in the middle of the right side and go down, and the corners of a smaller shape are smaller.
    func testLinesAlongShapes() throws {
        let thin = try picture(Ellipse().stroke(.black, lineWidth: 1.0 / 3).frame(width: 60, height: 40).padding(5), scale: 3)
        XCTAssertEqual(stride(from: CGFloat(0), to: 20, by: 1.0 / 3).reduce(0) { $0 + Int(thin.at($1 + 0.1, 25)[3]) }, 255, accuracy: 6)
        // 50 degrees along it, where it lies askew.
        let way = stride(from: 3, to: thin.bytes.count, by: 4).reduce(0) { $0 + Int(thin.bytes[$1]) }, round = 158.65 * 3.0
        XCTAssertEqual(Double(way) / 255, round, accuracy: round * 0.02)
        for s in [AnyShape(Circle()), AnyShape(RoundedRectangle(cornerRadius: 24))] {
            let p = try picture(s.stroke(.black, style: StrokeStyle(lineWidth: 3, dash: [8, 5])).frame(width: 86, height: 86).padding(5), scale: 3)
            XCTAssertEqual([p.at(91, 49)[3], p.at(91, 55)[3], p.at(91, 58)[3]], [255, 255, 0])
        }
        let small = UnevenRoundedRectangle(topLeadingRadius: 24, bottomTrailingRadius: 10).inset(by: 12).path(in: CGRect(x: 0, y: 0, width: 70, height: 60))
        XCTAssertTrue(small.contains(CGPoint(x: 57.9, y: 47.9)), "a radius of 10 is used up")
        XCTAssertFalse(small.contains(CGPoint(x: 12.5, y: 12.5)))
    }
    /// A shape made of another is still what that was, and a view turns around a corner that lies on a whole px.
    func testShapesMadeOfOthers() throws {
        let p = try picture(Circle().size(width: 30, height: 30).fill(.black).frame(width: 54, height: 60), scale: 3)
        XCTAssertEqual([p.at(15, 1)[3], p.at(15, 31)[3]], [255, 0])
        XCTAssertEqual(try picture(Circle().trim(from: 0, to: 1).fill(.black).frame(width: 30, height: 30)).bytes, try picture(Circle().fill(.black).frame(width: 30, height: 30)).bytes)
        let turned = try picture(Rectangle().fill(.black).frame(width: 10.4, height: 10).rotationEffect(.degrees(90), anchor: .topLeading).frame(width: 20, height: 20), scale: 1)
        XCTAssertEqual(Set(stride(from: 3, to: turned.bytes.count, by: 4).map { turned.bytes[$0] }), [0, 255])
    }
    func testWordsHaveTheLooksOfTheirParts() throws {
        let plain = try picture(Text("words")), bold = try picture(Text("**words**")), part = try picture(Text("\(Text("words").bold())")), red = try picture(Text("words").foregroundStyle(Color(red: 1, green: 0, blue: 0)))
        func ink(_ p: Pixels) -> Int { stride(from: 3, to: p.bytes.count, by: 4).reduce(0) { $0 + Int(p.bytes[$1]) } }
        XCTAssertGreaterThan(ink(bold), ink(plain) * 11 / 10)
        XCTAssertEqual(ink(bold), ink(part))
        XCTAssertEqual(red.bytes.enumerated().filter { $0.offset % 4 == 1 || $0.offset % 4 == 2 }.map(\.element).max(), 0)
        PixelTests.keep(try XCTUnwrap(ImageRenderer(content: Text("Some \(Text("bold").bold()) and `code`").padding().background(.yellow, in: Capsule())).uiImage), "words")
    }
    func testACanvasKeepsHowThingsStood() throws {
        let p = try picture(Canvas { c, size in
            var faint = c
            faint.opacity = 0.5
            faint.fill(Path(CGRect(x: 0, y: 0, width: 10, height: 20)), with: .color(.black))
            c.translateBy(x: 10, y: 0)
            c.clip(to: Path(CGRect(x: 0, y: 0, width: 5, height: 20)))
            c.fill(Path(CGRect(x: 0, y: 0, width: 10, height: 20)), with: .color(Color(red: 0, green: 0, blue: 1)))
        }.frame(width: 20, height: 20))
        XCTAssertEqual(Int(p.at(5, 5)[3]), 128, accuracy: 2)
        XCTAssertEqual(p.at(12, 5), [0, 0, 255, 255])
        XCTAssertEqual(p.at(17, 5), [0, 0, 0, 0])
    }
    /// A view among its symbols is asked with the canvas's room, and is drawn part by part: as faint as the canvas, and in no mode.
    func testSymbolsOfACanvas() throws {
        var sizes: [String: CGSize] = [:], left: [CGRect] = []
        let p = try picture(Canvas { c, size in
            for name in ["all", "words", "two", "nobody"] { sizes[name] = c.resolveSymbol(id: name)?.size }
            c.fill(Path(CGRect(x: 0, y: 0, width: 20, height: 40)), with: .color(.yellow))
            (c.opacity, c.blendMode) = (0.5, .multiply)
            c.draw(c.resolveSymbol(id: "two")!, at: .zero, anchor: .topLeading)
            (c.opacity, c.blendMode) = (1, .normal)
            left.append(c.clipBoundingRect)
            var l = c
            l.clipToLayer(options: .inverse) { $0.fill(Path(CGRect(x: 4, y: 4, width: 8, height: 8)), with: .color(.red)) }
            left.append(l.clipBoundingRect)
            l.translateBy(x: 10, y: 0)
            l.clipToLayer { $0.fill(Path(CGRect(x: 4, y: 4, width: 8, height: 8)), with: .color(.red)) }
            left.append(l.clipBoundingRect)
        } symbols: {
            Color.red.tag("all")
            Text("Words that don't fit").tag("words")
            ZStack { Color(red: 0, green: 0, blue: 1); Color.black.frame(width: 20, height: 20) }.frame(width: 40, height: 40).tag("two")
            Color.red.frame(width: 1, height: 1).tag("two")
        }.frame(width: 60, height: 90))
        XCTAssertEqual(sizes["all"], CGSize(width: 60, height: 90))
        XCTAssertEqual(sizes["two"], CGSize(width: 40, height: 40))
        XCTAssertNil(sizes["nobody"])
        let words = try XCTUnwrap(sizes["words"])
        XCTAssertLessThanOrEqual(words.width, 60)
        XCTAssertGreaterThan(words.height, 40)
        // Black lies over blue, and both are half there
        for (at, blue, all) in [(30.0, 128, 128), (25, 64, 191)] { XCTAssertEqual(Int(p.at(at, at == 30 ? 35 : 20)[2]), blue, accuracy: 2); XCTAssertEqual(Int(p.at(at, at == 30 ? 35 : 20)[3]), all, accuracy: 2) }
        XCTAssertEqual(left[0], CGRect(x: 0, y: 0, width: 60, height: 90))
        XCTAssertEqual(left[1], CGRect(x: 0, y: 0, width: 60, height: 90))
        XCTAssertEqual(left[2], CGRect(x: 4, y: 4, width: 8, height: 8))
    }
    /// Each part of a symbol goes through the filters by itself; a colour that a filter has goes into linear light with the filter; and black made of light is as opaque as that is bright.
    func testFiltersOfACanvas() throws {
        var left: [CGRect] = []
        let p = try picture(Canvas { c, size in
            var l = c
            l.addFilter(.shadow(color: Color(red: 1, green: 0, blue: 0), radius: 0, x: 10, y: 0))
            l.blendMode = .multiply
            l.draw(l.resolveSymbol(id: "two")!, at: .zero, anchor: .topLeading)
            l = c
            l.addFilter(.colorMultiply(Color(white: 0.5)), options: .linearColor)
            l.fill(Path(CGRect(x: 0, y: 40, width: 20, height: 20)), with: .color(.white))
            l = c
            l.addFilter(.luminanceToAlpha)
            l.fill(Path(CGRect(x: 20, y: 40, width: 20, height: 20)), with: .color(Color.white.opacity(0.5)))
            l = c
            l.scaleBy(x: 2, y: 2)
            l.clipToLayer { $0.addFilter(.blur(radius: 1)); $0.fill(Path(CGRect(x: 10, y: 10, width: 5, height: 5)), with: .color(.red)); $0.fill(Path(CGRect(x: 0, y: 0, width: 5, height: 5)), with: .color(.clear)) }
            left.append(l.clipBoundingRect)
            l.drawLayer { left.append($0.clipBoundingRect) }
        } symbols: {
            ZStack(alignment: .topLeading) { Color(red: 1, green: 1, blue: 0); Color.black.frame(width: 10, height: 10) }.frame(width: 40, height: 40).tag("two")
        }.frame(width: 60, height: 60))
        XCTAssertEqual(p.at(5, 5), [0, 0, 0, 255])
        XCTAssertEqual(p.at(15, 5), [255, 0, 0, 255])
        XCTAssertEqual(p.at(25, 5), [255, 255, 0, 255])
        XCTAssertEqual(Int(p.at(10, 50)[0]), 128, accuracy: 1)
        XCTAssertEqual(p.at(30, 50), [0, 0, 0, 255])
        XCTAssertEqual(left, [CGRect(x: 7, y: 7, width: 11, height: 11), CGRect(x: 7, y: 7, width: 11, height: 11)])
    }
    /// The layer of a picture's view says which part of it there is to see, and how its px are mixed.
    func testAPartOfAPicture() {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        let four = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4), format: f).image { c in
            for (i, k) in [UIColor(red: 1, green: 0, blue: 0, alpha: 1), UIColor(red: 0, green: 1, blue: 0, alpha: 1), UIColor(red: 0, green: 0, blue: 1, alpha: 1), .black].enumerated() { k.setFill(); c.fill(CGRect(x: i % 2 * 2, y: i / 2 * 2, width: 2, height: 2)) }
        }
        let v = UIImageView(image: four), room = UIView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        room.backgroundColor = .white
        room.addSubview(v)
        // In a picture as sharp as the screen, since a less sharp one mixes what is seen.
        func seen() -> Pixels { Pixels(UIGraphicsImageRenderer(size: room.bounds.size).image { _ in room.drawHierarchy(in: room.bounds, afterScreenUpdates: true) }) }
        v.frame = CGRect(x: 10, y: 10, width: 40, height: 20)
        v.layer.magnificationFilter = .nearest
        v.layer.contentsRect = CGRect(x: 0.5, y: 0, width: 0.5, height: 1)
        var p = seen()
        XCTAssertEqual([p.at(11, 19), p.at(48, 19), p.at(11, 21), p.at(9, 15), p.at(51, 15)], [[0, 255, 0, 255], [0, 255, 0, 255], [0, 0, 0, 255], [255, 255, 255, 255], [255, 255, 255, 255]])
        v.contentMode = .scaleAspectFit
        p = seen()
        XCTAssertEqual([p.at(24, 15), p.at(26, 15), p.at(34, 25), p.at(36, 25)], [[255, 255, 255, 255], [0, 255, 0, 255], [0, 0, 0, 255], [255, 255, 255, 255]])
    }

    /// Once around is a whole circle, whichever way one goes: a hole in what is filled.
    func testAWholeTurnBackwards() {
        let p = UIBezierPath(rect: CGRect(x: 0, y: 0, width: 40, height: 40))
        p.append(UIBezierPath(arcCenter: CGPoint(x: 20, y: 20), radius: 10, startAngle: 0, endAngle: 2 * .pi, clockwise: false))
        XCTAssertFalse(p.contains(CGPoint(x: 20, y: 20)))
        XCTAssertTrue(p.contains(CGPoint(x: 5, y: 5)))
        let spins = UIActivityIndicatorView(style: .large)
        spins.color = nil
        XCTAssertEqual(spins.color, .secondaryLabel)
    }
}

/// The colours of a picture, by the points of who drew it.
struct Pixels {
    let bytes: [UInt8], width: Int, height: Int, scale: CGFloat
    @MainActor init(_ i: UIImage) {
        // A symbol by itself has only its shape.
        let f = UIGraphicsImageRendererFormat()
        f.scale = i.scale
        let g = (i.isSymbolImage ? UIGraphicsImageRenderer(size: i.size, format: f).image { _ in i.draw(at: .zero) } : i).cgImage!
        (width, height, scale) = (g.width, g.height, i.scale)
        var room = [UInt8](repeating: 0, count: width * height * 4)
        room.withUnsafeMutableBytes { p in
            let c = CGContext(data: p.baseAddress, width: g.width, height: g.height, bitsPerComponent: 8, bytesPerRow: g.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(g, in: CGRect(x: 0, y: 0, width: g.width, height: g.height))
        }
        bytes = room
    }
    func at(_ x: CGFloat, _ y: CGFloat) -> [UInt8] { let i = (Int(y * scale) * width + Int(x * scale)) * 4; return Array(bytes[i..<i + 4]) }
    /// How many pixels there aren't of the colour of its first one.
    func ink(in r: CGRect) -> Int {
        let ground = at(r.minX, r.minY)
        var n = 0
        for y in Int(r.minY * scale)..<Int(r.maxY * scale) { for x in Int(r.minX * scale)..<Int(r.maxX * scale) where Array(bytes[(y * width + x) * 4..<(y * width + x) * 4 + 4]) != ground { n += 1 } }
        return n
    }
}
