import Accelerate
import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit
import XCTest

/// Whoever compares two pictures has to hear that they differ. Each way that an app's tests have of asking is asked here
/// of pictures that are alike and of some that aren't: wholly, in one px, in where the same px are, and only in how clear they are.
final class UnlikeTests: XCTestCase {
    private static let side = 16
    /// A picture of px that are written one by one, as RGBA or, for the same colours, as BGRA
    private func picture(bgra: Bool = false, _ px: (Int, Int) -> [UInt8]) -> CGImage {
        let n = Self.side
        var all = [UInt8]()
        for y in 0..<n { for x in 0..<n { let p = px(x, y); all += bgra ? [p[2], p[1], p[0], p[3]] : p } }
        let info = bgra ? CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
        return CGImage(width: n, height: n, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: info),
                       provider: CGDataProvider(data: Data(all) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }
    private func halves(bgra: Bool = false) -> CGImage { picture(bgra: bgra) { x, _ in x < 8 ? [255, 0, 0, 255] : [0, 0, 255, 255] } }
    private enum Unlike: String, CaseIterable { case wholly, turned, onePx, clearer }
    private func other(_ u: Unlike) -> CGImage {
        picture { x, y in
            let left: [UInt8] = [255, 0, 0, 255], right: [UInt8] = [0, 0, 255, 255]
            return switch u {
            case .wholly: [0, 255, 0, 255]
            case .turned: x < 8 ? right : left
            case .onePx: x == 3 && y == 12 ? [255, 255, 255, 255] : x < 8 ? left : right
            case .clearer: x < 8 ? [128, 0, 0, 128] : right
            }
        }
    }
    /// `differ` says whether two pictures differ; `blind` is what it can't see by its nature, and `unasked` what isn't known of Apple's.
    private func ask(_ way: String, blind: Set<Unlike> = [], unasked: Set<Unlike> = [], _ differ: (CGImage, CGImage) throws -> Bool) rethrows {
        XCTAssertFalse(try differ(halves(), halves()), "\(way): two that are alike")
        for u in Unlike.allCases where !unasked.contains(u) {
            XCTAssertEqual(try differ(halves(), other(u)), !blind.contains(u), "\(way): \(u.rawValue)")
            XCTAssertEqual(try differ(other(u), halves()), !blind.contains(u), "\(way): \(u.rawValue), the other way round")
        }
    }

    func testFilesAndBytes() throws {
        ask("pngData") { UIImage(cgImage: $0).pngData()! != UIImage(cgImage: $1).pngData()! }
        ask("jpegData") { UIImage(cgImage: $0).jpegData(compressionQuality: 1)! != UIImage(cgImage: $1).jpegData(compressionQuality: 1)! }
        ask("what a PNG gives back") { a, b in
            func back(_ i: CGImage) -> Data { UIImage(data: UIImage(cgImage: i).pngData()!)!.cgImage!.dataProvider!.data! as Data }
            return back(a) != back(b)
        }
        ask("the provider's bytes") { ($0.dataProvider!.data! as Data) != ($1.dataProvider!.data! as Data) }
        ask("CFEqual of the bytes") { !CFEqual($0.dataProvider!.data!, $1.dataProvider!.data!) }
        ask("a picture that is drawn again") { a, b in
            func again(_ i: CGImage) -> Data { UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16)).image { _ in UIImage(cgImage: i).draw(at: .zero) }.pngData()! }
            return again(a) != again(b)
        }
    }
    /// Who compares memory draws both into the same kind of it first, since the same colours may lie there in another order.
    func testMemoryOfContexts() {
        func drawn(_ i: CGImage, _ space: CGColorSpace, _ info: UInt32, _ each: Int, _ bits: Int) -> [UInt8] {
            var all = [UInt8](repeating: 0, count: 16 * 16 * each)
            all.withUnsafeMutableBytes { m in
                CGContext(data: m.baseAddress, width: 16, height: 16, bitsPerComponent: bits, bytesPerRow: 16 * each, space: space, bitmapInfo: info)!.draw(i, in: CGRect(x: 0, y: 0, width: 16, height: 16))
            }
            return all
        }
        func differ(_ a: [UInt8], _ b: [UInt8]) -> Bool { a.withUnsafeBytes { a in b.withUnsafeBytes { memcmp(a.baseAddress!, $0.baseAddress!, a.count) != 0 } } }
        let rgb = CGColorSpaceCreateDeviceRGB(), float = CGBitmapInfo.floatComponents.rawValue, little = CGBitmapInfo.byteOrder32Little.rawValue
        let kinds: [(String, UInt32, Int, Int)] = [
            ("RGBA", CGImageAlphaInfo.premultipliedLast.rawValue, 4, 8), ("BGRA", CGImageAlphaInfo.premultipliedFirst.rawValue | little, 4, 8),
            ("floats", CGImageAlphaInfo.premultipliedLast.rawValue | float | little, 16, 32),
        ]
        for (name, info, each, bits) in kinds {
            ask("memcmp of \(name)") { differ(drawn($0, rgb, info, each, bits), drawn($1, rgb, info, each, bits)) }
            XCTAssertNotEqual(halves().dataProvider!.data! as Data, halves(bgra: true).dataProvider!.data! as Data)
            XCTAssertFalse(differ(drawn(halves(), rgb, info, each, bits), drawn(halves(bgra: true), rgb, info, each, bits)), "\(name): the same colours in another order")
            XCTAssertTrue(differ(drawn(halves(bgra: true), rgb, info, each, bits), drawn(other(.onePx), rgb, info, each, bits)), "\(name): another order and one px")
        }
        ask("memcmp of grays") { differ(drawn($0, CGColorSpaceCreateDeviceGray(), 0, 1, 8), drawn($1, CGColorSpaceCreateDeviceGray(), 0, 1, 8)) }
        ask("the mean of one px", blind: [.turned, .onePx]) { a, b in
            func mean(_ i: CGImage) -> [UInt8] {
                var px = [UInt8](repeating: 0, count: 4)
                CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: 1, height: 1))
                return px
            }
            return zip(mean(a), mean(b)).contains { abs(Int($0) - Int($1)) > 4 }
        }
    }
    func testAccelerate() throws {
        let format = vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 32, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!
        func rows(_ i: CGImage) throws -> [UInt8] {
            let b = try vImage_Buffer(cgImage: i, format: format)
            defer { b.free() }
            return (0..<16).flatMap { y in Array(UnsafeRawBufferPointer(start: b.data + y * b.rowBytes, count: 64)) }
        }
        func numbers(_ i: CGImage) throws -> [Float] { vDSP.integerToFloatingPoint(try rows(i), floatingPointType: Float.self) }
        func histogram(_ i: CGImage) throws -> [UInt] {
            var b = try vImage_Buffer(cgImage: i, format: format), all = [UInt](repeating: 0, count: 1024)
            defer { b.free() }
            all.withUnsafeMutableBufferPointer { p in
                var four = (0..<4).map { Optional(p.baseAddress! + $0 * 256) }
                XCTAssertEqual(vImageHistogramCalculation_ARGB8888(&b, &four, 0), kvImageNoError)
            }
            return all
        }
        try ask("vImage's memory") { try rows($0) != rows($1) }
        try ask("vImage's histogram", blind: [.turned]) { try histogram($0) != histogram($1) }
        try ask("vDSP's distance") { vDSP.distanceSquared(try numbers($0), try numbers($1)) > 0 }
        try ask("vDSP's largest difference") { vDSP.maximumMagnitude(vDSP.subtract(try numbers($0), try numbers($1))) > 0 }
        try ask("vDSP_vsub and vDSP_rmsqv") { a, b in
            let (x, y) = (try numbers(a), try numbers(b))
            var d = [Float](repeating: 0, count: x.count), r: Float = 0
            vDSP_vsub(x, 1, y, 1, &d, 1, vDSP_Length(x.count))
            vDSP_rmsqv(d, 1, &r, vDSP_Length(d.count))
            return r > 0
        }
        try ask("vDSP's mean", blind: [.wholly, .turned]) { try abs(vDSP.mean(numbers($0)) - vDSP.mean(numbers($1))) > 0.01 }
    }
    /// A room may come as a vector or as a rectangle, and both have to be taken.
    func testCoreImage() {
        let context = CIContext(options: [.workingColorSpace: NSNull(), .outputColorSpace: NSNull()]), all = CGRect(x: 0, y: 0, width: 16, height: 16)
        func px(_ i: CIImage, _ n: Int = 1) -> [Float] {
            var out = [Float](repeating: -1, count: n * 4)
            context.render(i, toBitmap: &out, rowBytes: n * 16, bounds: CGRect(x: 0, y: 0, width: n, height: 1), format: .RGBAf, colorSpace: nil)
            return out
        }
        func far(_ a: [Float], _ b: [Float], _ d: Float = 0.002) -> Bool { zip(a, b).contains { abs($0 - $1) > d } }
        for (name, room) in [("a vector", CIVector(cgRect: all) as Any), ("a rectangle", all as Any)] {
            for over in ["CIAreaAverage", "CIAreaMaximum", "CIAreaMinimum", "CIAreaHistogram"] {
                let blind: Set<Unlike> = switch over {
                case "CIAreaMaximum": [.turned]
                case "CIAreaMinimum": [.turned, .onePx]
                default: [.turned]
                }
                ask("\(over) by \(name)", blind: blind) { a, b in
                    func told(_ i: CGImage) -> [Float] {
                        over == "CIAreaHistogram" ? px(CIImage(cgImage: i).applyingFilter(over, parameters: [kCIInputExtentKey: room, "inputCount": 64, "inputScale": 1]), 64) : px(CIImage(cgImage: i).applyingFilter(over, parameters: [kCIInputExtentKey: room]))
                    }
                    return far(told(a), told(b))
                }
            }
            for between in ["CIDifferenceBlendMode", "CIColorAbsoluteDifference", "CILabDeltaE"] {
                ask("\(between), its greatest by \(name)", unasked: between == "CIDifferenceBlendMode" ? [] : [.clearer]) { a, b in
                    let (x, y) = (CIImage(cgImage: a), CIImage(cgImage: b))
                    let d = between == "CIDifferenceBlendMode" ? x.applyingFilter(between, parameters: [kCIInputBackgroundImageKey: y]) : x.applyingFilter(between, parameters: ["inputImage2": y])
                    return px(d.applyingFilter("CIAreaMaximum", parameters: [kCIInputExtentKey: room]))[0..<3].contains { $0 > 0.01 }
                }
            }
        }
        ask("what a context makes of it") { a, b in
            func made(_ i: CGImage) -> Data { let c = CIImage(cgImage: i); return CIContext().createCGImage(c, from: c.extent)!.dataProvider!.data! as Data }
            return made(a) != made(b)
        }
    }
    /// What is asked of the objects, not of the px
    func testObjects() {
        for u in Unlike.allCases {
            let (a, b) = (UIImage(cgImage: halves()), UIImage(cgImage: other(u)))
            XCTAssertFalse(a.isEqual(b) || a == b || a.cgImage! == b.cgImage! || CFEqual(a.cgImage!, b.cgImage!), u.rawValue)
            XCTAssertNotEqual(Image(uiImage: a), Image(uiImage: b), u.rawValue)
            XCTAssertNotEqual(CIImage(cgImage: a.cgImage!), CIImage(cgImage: b.cgImage!), u.rawValue)
        }
        let one = halves()
        XCTAssertEqual(UIImage(cgImage: one), UIImage(cgImage: one))
        XCTAssertNotEqual(UIImage(cgImage: one), UIImage(cgImage: one, scale: 2, orientation: .up))
        XCTAssertNotEqual(UIImage(cgImage: one), UIImage(cgImage: one, scale: 1, orientation: .down))
        XCTAssertNotEqual(UIColor.red, UIColor(red: 1, green: 0, blue: 0, alpha: 0.99))
        XCTAssertNotEqual(UIColor.red.cgColor, UIColor.blue.cgColor)
        XCTAssertNotEqual(CGPath(rect: CGRect(x: 0, y: 0, width: 4, height: 4), transform: nil), CGPath(rect: CGRect(x: 0, y: 0, width: 4, height: 5), transform: nil))
        XCTAssertNotEqual(UIBezierPath(rect: CGRect(x: 0, y: 0, width: 4, height: 4)).cgPath, UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 4, height: 4)).cgPath)
    }
    /// What takes a picture of a view shows what is in it.
    @MainActor func testPicturesOfViews() {
        func view(_ i: CGImage) -> UIView {
            let v = UIImageView(image: UIImage(cgImage: i))
            v.frame = CGRect(x: 0, y: 0, width: 16, height: 16)
            v.layer.magnificationFilter = .nearest
            return v
        }
        func paint(_ work: (CGContext) -> Void) -> Data { UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16)).image { work($0.cgContext) }.pngData()! }
        ask("layer.render(in:)") { a, b in paint { view(a).layer.render(in: $0) } != paint { view(b).layer.render(in: $0) } }
        ask("drawHierarchy") { a, b in
            @MainActor func shown(_ i: CGImage) -> Data {
                let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 16, height: 16)), v = view(i)
                w.addSubview(v)
                w.isHidden = false
                defer { w.isHidden = true }
                return paint { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }
            }
            return shown(a) != shown(b)
        }
        ask("ImageRenderer") { a, b in
            @MainActor func shown(_ i: CGImage) -> Data { ImageRenderer(content: Image(decorative: i, scale: 1)).uiImage!.pngData()! }
            return shown(a) != shown(b)
        }
    }
    /// The one thing that an attachment gives back is what it was made with; the files that it writes are compared by who runs the tests.
    func testAttachments() {
        let a = XCTAttachment(image: UIImage(cgImage: halves())), b = XCTAttachment(image: UIImage(cgImage: other(.wholly)))
        for (i, x) in [a, b].enumerated() { x.name = "unlike-\(i)"; x.lifetime = .keepAlways; add(x) }
        XCTAssertNotEqual(a, b)
        XCTAssertEqual(a.uniformTypeIdentifier, "public.png")
    }
}
