import CoreGraphics
import UIKit
import XCTest

// As apps have them, which compare by what C has for it
extension CATransform3D: Swift.Equatable { public static func == (a: CATransform3D, b: CATransform3D) -> Bool { CATransform3DEqualToTransform(a, b) } }

/// What Core Graphics has for those who come from C, or give it memory of their own.
final class CoreGraphicsTests: XCTestCase {
    func testWhatTheBitsOfABitmapSay() {
        var i = CGBitmapInfo(alpha: .premultipliedFirst, component: .integer, byteOrder: .order32Little)
        XCTAssertEqual(i.rawValue, 0x2002)
        XCTAssertEqual(i.byteOrder, .order32Little)
        i.component = .float
        i.byteOrder = .order16Little
        XCTAssertEqual(i.rawValue, 0x1102)
        XCTAssertEqual(i.pixelFormat, .packed)
        XCTAssertEqual(CGImageByteOrderInfo.order32Host, .order32Little)
    }

    func testMemoryOfAnAppIsGivenBack() {
        final class Told { var times = 0, at = 0; let px = [UInt8](repeating: 200, count: 40_000) }
        let told = Told(), info = Unmanaged.passUnretained(told).toOpaque()
        do {
            let p = CGDataProvider(dataInfo: info, data: UnsafeMutableRawPointer.allocate(byteCount: 16, alignment: 1), size: 16) { info, data, _ in Unmanaged<Told>.fromOpaque(info!).takeUnretainedValue().times += 1; data.deallocate() }
            XCTAssertEqual(p?.data.map { CFDataGetLength($0) }, 16)
        }
        XCTAssertEqual(told.times, 1)
        do {
            var c = CGDataProviderSequentialCallbacks()
            c.getBytes = { info, to, n in
                let t = Unmanaged<Told>.fromOpaque(info!).takeUnretainedValue(), k = min(n, t.px.count - t.at)
                t.px.withUnsafeBytes { to.copyMemory(from: $0.baseAddress! + t.at, byteCount: k) }
                t.at += k
                return k
            }
            c.releaseInfo = { Unmanaged<Told>.fromOpaque($0!).takeUnretainedValue().times += 1 }
            let i = CGImage(width: 100, height: 100, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 400, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(alpha: .noneSkipLast), provider: CGDataProvider(sequentialInfo: info, callbacks: &c)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
            XCTAssertEqual(i?.dataProvider?.data.map { CFDataGetLength($0) }, 40_000)
        }
        XCTAssertEqual(told.times, 2)
        do {
            let m = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16)
            let c = CGContext(data: m, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 16, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(alpha: .premultipliedLast), releaseCallback: { info, data in Unmanaged<Told>.fromOpaque(info!).takeUnretainedValue().times += 1; data?.deallocate() }, releaseInfo: info)
            XCTAssertNotNil(c)
        }
        XCTAssertEqual(told.times, 3)
    }

    func testPxGoFromOneSpaceToAnother() {
        let from = CGColorSpace(name: CGColorSpace.sRGB)!, to = CGColorSpace(name: CGColorSpace.displayP3)!
        var px: [UInt8] = [255, 0, 0, 255, 128, 128, 128, 255], out = [UInt8](repeating: 0, count: 8)
        let format = CGColorBufferFormat(version: 0, bitmapInfo: CGBitmapInfo(alpha: .last), bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 8)
        XCTAssertEqual(CGColorConversionInfo(src: from, dst: to)?.convert(width: 2, height: 1, to: &out, format: format, from: &px, format: format, options: nil), true)
        for (a, b) in zip(out, [234, 51, 35, 255, 128, 128, 128, 255]) { XCTAssertEqual(Int(a), b, accuracy: 1) }
    }

    func testASpaceAndItsKin() {
        let s = CGColorSpace(name: CGColorSpace.sRGB)!
        XCTAssertEqual(CGColorSpaceCreateLinearized(s)?.name, CGColorSpace.linearSRGB)
        XCTAssertEqual(CGColorSpaceCreateExtended(s)?.name, CGColorSpace.extendedSRGB)
        XCTAssertEqual(CGColorSpaceCreateExtendedLinearized(s)?.name, CGColorSpace.extendedLinearSRGB)
        XCTAssertEqual(CGColorSpaceCreateCopyWithStandardRange(CGColorSpace(name: CGColorSpace.extendedSRGB)!).name, CGColorSpace.sRGB)
        XCTAssertFalse(s.isHDR())
        XCTAssertEqual(CGColorSpace(propertyListPlist: s.copyPropertyList()!)?.name, CGColorSpace.sRGB)
    }

    func testTitlesOfAFile() throws {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 200, height: 100)
        let c = try XCTUnwrap(CGContext(consumer: CGDataConsumer(data: data)!, mediaBox: &box, nil))
        for _ in 0..<2 { c.beginPDFPage(nil); c.endPDFPage() }
        let inside: [CFString: Any] = [kCGPDFOutlineTitle: "Inside", kCGPDFOutlineDestination: 2], one: [CFString: Any] = [kCGPDFOutlineTitle: "One", kCGPDFOutlineDestination: 1, kCGPDFOutlineChildren: [inside]]
        let two: [CFString: Any] = [kCGPDFOutlineTitle: "Two", kCGPDFOutlineDestination: 2]
        CGPDFContextSetOutline(c, [kCGPDFOutlineChildren: [one, two]] as CFDictionary)
        c.closePDF()
        let d = try XCTUnwrap(CGPDFDocument(CGDataProvider(data: data)!))
        let all = try XCTUnwrap((d.outline as? [String: Any])?[kCGPDFOutlineChildren as String] as? [[String: Any]])
        XCTAssertEqual(all.map { $0[kCGPDFOutlineTitle as String] as? String }, ["One", "Two"])
        XCTAssertEqual(all.map { $0[kCGPDFOutlineDestination as String] as? Int }, [1, 2])
        XCTAssertEqual((all[0][kCGPDFOutlineChildren as String] as? [[String: Any]])?.first?[kCGPDFOutlineTitle as String] as? String, "Inside")
    }

    func testAPathIsToldToAFunction() {
        var n = 0
        CGPath(rect: CGRect(x: 0, y: 0, width: 1, height: 1), transform: nil).apply(info: &n) { info, e in info!.assumingMemoryBound(to: Int.self).pointee += e.pointee.type == .closeSubpath ? 10 : 1 }
        XCTAssertEqual(n, 14)
        XCTAssertEqual(CGAffineTransformMake(1, 2, 3, 4, 5, 6), CGAffineTransform(a: 1, b: 2, c: 3, d: 4, tx: 5, ty: 6))
    }

    func testAnAppsOwnComparisonAsksOurs() {
        XCTAssertTrue(CATransform3DMakeScale(2, 3, 1) == CATransform3DMakeScale(2, 3, 1))
        XCTAssertFalse(CATransform3DMakeScale(2, 3, 1) == CATransform3DIdentity)
        XCTAssertTrue(CATransform3DIsIdentity(CATransform3DIdentity))
    }
}
