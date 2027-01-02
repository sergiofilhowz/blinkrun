import ImageIO
import Testing
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// Pictures as files: what is read of them besides their px, and what is written down beside these.

@MainActor struct PictureFileTests {
    /// Red on the left and blue on the right, or clear where it isn't red.
    private func picture(_ w: Int = 40, _ h: Int = 30, clear: Bool = false) -> CGImage {
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: (clear ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast).rawValue)!
        if !clear { c.setFillColor(red: 0, green: 0, blue: 1, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: w, height: h)) }
        c.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        c.fill(CGRect(x: 0, y: 0, width: w / 2, height: h))
        return c.makeImage()!
    }
    private func file(_ t: UTType, _ all: [(CGImage, [CFString: Any])], _ whole: [CFString: Any] = [:]) -> Data? {
        let d = NSMutableData()
        guard let to = CGImageDestinationCreateWithData(d, t.identifier as CFString, all.count, nil) else { return nil }
        CGImageDestinationSetProperties(to, whole as CFDictionary)
        for (i, p) in all { CGImageDestinationAddImage(to, i, p as CFDictionary) }
        return CGImageDestinationFinalize(to) ? d as Data : nil
    }
    private func said(_ s: CGImageSource, _ i: Int = 0) -> [CFString: Any] { CGImageSourceCopyPropertiesAtIndex(s, i, nil) as? [CFString: Any] ?? [:] }
    private func px(_ i: CGImage, _ x: Int, _ y: Int) -> [UInt8] {
        var b = [UInt8](repeating: 0, count: 4)
        let c = CGContext(data: &b, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(i, in: CGRect(x: -x, y: y + 1 - i.height, width: i.width, height: i.height))
        return b
    }

    @Test func aCameraWritesDownWhereAndWhen() throws {
        let d = try #require(file(.jpeg, [(picture(), [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2020:01:02 03:04:05", kCGImagePropertyExifFNumber: 2.8, kCGImagePropertyExifISOSpeedRatings: [400], kCGImagePropertyExifExposureTime: 0.01, kCGImagePropertyExifUserComment: "hello"],
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFMake: "Me", kCGImagePropertyTIFFArtist: "Somebody"],
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 12.345, kCGImagePropertyGPSLatitudeRef: "S", kCGImagePropertyGPSAltitude: 100.5],
            kCGImagePropertyIPTCDictionary: [kCGImagePropertyIPTCKeywords: ["a", "b"]],
        ])]))
        let s = try #require(CGImageSourceCreateWithData(d as CFData, nil)), p = said(s)
        #expect(CGImageSourceGetType(s) as String? == "public.jpeg")
        #expect(CGImageSourceGetStatus(s) == .statusComplete)
        #expect(p[kCGImagePropertyPixelWidth] as? Int == 40 && p[kCGImagePropertyOrientation] as? Int == 6)
        #expect(p[kCGImagePropertyColorModel] as? String == "RGB" && p[kCGImagePropertyProfileName] as? String == "sRGB IEC61966-2.1")
        let e = try #require(p[kCGImagePropertyExifDictionary] as? [CFString: Any]), t = try #require(p[kCGImagePropertyTIFFDictionary] as? [CFString: Any])
        #expect(e[kCGImagePropertyExifDateTimeOriginal] as? String == "2020:01:02 03:04:05")
        #expect(e[kCGImagePropertyExifFNumber] as? Double == 2.8 && e[kCGImagePropertyExifExposureTime] as? Double == 0.01)
        #expect(e[kCGImagePropertyExifISOSpeedRatings] as? [Int] == [400] && e[kCGImagePropertyExifUserComment] as? String == "hello")
        #expect(e[kCGImagePropertyExifPixelXDimension] as? Int == 40)
        #expect(t[kCGImagePropertyTIFFMake] as? String == "Me")
        let g = try #require(p[kCGImagePropertyGPSDictionary] as? [CFString: Any]), a = try #require(p[kCGImagePropertyIPTCDictionary] as? [CFString: Any])
        #expect(g[kCGImagePropertyGPSLatitude] as? Double == 12.345 && g[kCGImagePropertyGPSLatitudeRef] as? String == "S")
        #expect(a[kCGImagePropertyIPTCKeywords] as? [String] == ["a", "b"] && a[kCGImagePropertyIPTCByline] as? [String] == ["Somebody"])
        // A copy without the place, turned anew.
        let n = NSMutableData(), to = try #require(CGImageDestinationCreateWithData(n, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImageFromSource(to, s, 0, [kCGImagePropertyGPSDictionary: kCFNull!, kCGImagePropertyOrientation: 1] as CFDictionary)
        #expect(CGImageDestinationFinalize(to))
        let q = said(try #require(CGImageSourceCreateWithData(n, nil)))
        #expect(q[kCGImagePropertyGPSDictionary] == nil && q[kCGImagePropertyOrientation] as? Int == 1)
        #expect((q[kCGImagePropertyExifDictionary] as? [CFString: Any])?[kCGImagePropertyExifFNumber] as? Double == 2.8)
    }

    @Test func picturesThatMoveKeepTheirTimes() throws {
        for (t, k, time, loops) in [(UTType.gif, kCGImagePropertyGIFDictionary, kCGImagePropertyGIFDelayTime, kCGImagePropertyGIFLoopCount), (.png, kCGImagePropertyPNGDictionary, kCGImagePropertyAPNGDelayTime, kCGImagePropertyAPNGLoopCount)] {
            let d = try #require(file(t, [(picture(), [k: [time: 0.25]]), (picture(), [k: [time: 0.5]])], [k: [loops: 3]]))
            let s = try #require(CGImageSourceCreateWithData(d as CFData, nil))
            #expect(CGImageSourceGetCount(s) == 2)
            let whole = try #require((CGImageSourceCopyProperties(s, nil) as? [CFString: Any])?[k] as? [CFString: Any])
            #expect(whole[loops] as? Int == 3)
            #expect((0..<2).map { (said(s, $0)[k] as? [CFString: Any])?[time] as? Double } == [0.25, 0.5])
            let i = try #require(CGImageSourceCreateImageAtIndex(s, 1, nil))
            #expect(i.utType as String? == t.identifier)
            #expect(px(i, 5, 5) == [255, 0, 0, 255] && px(i, 35, 5) == [0, 0, 255, 255])
        }
        #expect(CGImageDestinationCreateWithData(NSMutableData(), "no.such.kind" as CFString, 1, nil) == nil)
    }

    @Test func smallPicturesAreTurned() throws {
        let s = try #require(CGImageSourceCreateWithData(try #require(file(.jpeg, [(picture(160, 120), [kCGImagePropertyOrientation: 6])])) as CFData, nil))
        let small = try #require(CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 25] as CFDictionary))
        #expect(small.width == 19 && small.height == 25 && small.bytesPerRow == 80 && small.alphaInfo == .noneSkipFirst)
        // What was on the left is on top now.
        #expect(px(small, 9, 3)[0] > 240 && px(small, 9, 21)[2] > 240)
        let plain = try #require(CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 400] as CFDictionary))
        #expect(plain.width == 160 && plain.height == 120)
    }

    @Test func filesSayHowTheirPxLie() throws {
        func kind(_ t: UTType, _ i: CGImage) throws -> [Int] {
            let s = try #require(CGImageSourceCreateWithData(try #require(file(t, [(i, [:])])) as CFData, nil)), g = try #require(CGImageSourceCreateImageAtIndex(s, 0, nil))
            #expect(px(g, 5, 5)[0] > 250)
            return [g.bitsPerComponent, g.bitsPerPixel, g.bytesPerRow, Int(g.alphaInfo.rawValue)]
        }
        #expect(try kind(.png, picture(25, 20)) == [8, 32, 100, 5])
        #expect(try kind(.png, picture(25, 20, clear: true)) == [8, 32, 100, 1])
        #expect(try kind(.jpeg, picture(25, 20)) == [8, 32, 100, 5])
        #expect(try kind(.tiff, picture(25, 20, clear: true)) == [8, 32, 100, 1])
        #expect(try kind(.bmp, picture(25, 20)) == [8, 32, 100, 5])
        #expect(try kind(.gif, picture(25, 20)) == [8, 32, 100, 5])
        let gray = CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!, bitmapInfo: 0)!
        gray.setFillColor(gray: 1, alpha: 1)
        gray.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        #expect(gray.makeImage()!.bitsPerPixel == 8)
    }

    @Test func aTurnIsWrittenDownBesideAPicture() throws {
        let i = UIImage(cgImage: picture(), scale: 2, orientation: .right)
        for d in [i.pngData(), i.jpegData(compressionQuality: 0.9)] {
            let d = try #require(d), s = try #require(CGImageSourceCreateWithData(d as CFData, nil)), p = said(s)
            #expect(p[kCGImagePropertyPixelWidth] as? Int == 40 && p[kCGImagePropertyOrientation] as? Int == 6 && p[kCGImagePropertyDPIWidth] as? Double == 144)
            let back = try #require(UIImage(data: d))
            #expect(back.size == CGSize(width: 30, height: 40) && back.imageOrientation == .right && back.scale == 1)
        }
        // A coarser file is a smaller one.
        let sizes = [0.1, 0.5, 0.9].map { i.jpegData(compressionQuality: $0)!.count }
        #expect(sizes == sizes.sorted())
    }

    /// 16 bits a part stay what they are, greys stay greys, and wide colours stay wide.
    @Test func whatPxAreStaysInAFile() throws {
        let rgb = CGColorSpace(name: CGColorSpace.sRGB)!, gray = CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!, wide = CGColorSpace(name: CGColorSpace.displayP3)!
        func there(_ b: [UInt8], _ bits: Int, _ parts: Int, _ s: CGColorSpace, _ a: CGImageAlphaInfo) -> CGImage { CGImage(width: 20, height: 10, bitsPerComponent: bits, bitsPerPixel: bits * parts, bytesPerRow: 20 * bits / 8 * parts, space: s, bitmapInfo: CGBitmapInfo(rawValue: a.rawValue), provider: CGDataProvider(data: Data(b) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)! }
        func back(_ i: CGImage, _ t: UTType) throws -> CGImage { try #require(CGImageSourceCreateImageAtIndex(try #require(CGImageSourceCreateWithData(try #require(file(t, [(i, [:])])) as CFData, nil)), 0, nil)) }
        for (parts, s) in [(1, gray), (3, rgb)] { for t in [UTType.png, .tiff] {
            let all = (0..<200 * parts).flatMap { i in let v = i * 7919 % 65536; return [UInt8(v >> 8), UInt8(v & 255)] }, o = try back(there(all, 16, parts, s, .none), t)
            #expect(o.bitsPerComponent == 16 && o.bitsPerPixel == 16 * parts && o.bitmapInfo == .byteOrder16Little && o.alphaInfo == .none)
            let px = [UInt8](try #require(o.dataProvider?.data) as Data), row = 40 * parts
            #expect((0..<10).allSatisfy { y in (0..<20 * parts).allSatisfy { x in px[y * o.bytesPerRow + 2 * x] == all[y * row + 2 * x + 1] && px[y * o.bytesPerRow + 2 * x + 1] == all[y * row + 2 * x] } })
        } }
        let g = there([UInt8](repeating: 77, count: 200), 8, 1, gray, .none)
        for t in [UTType.png, .jpeg, .tiff] { let o = try back(g, t); #expect(o.bitsPerPixel == 8 && o.colorSpace?.model == .monochrome && abs(Int([UInt8](o.dataProvider!.data! as Data)[5]) - 77) < 2) }
        let p = there((0..<200).flatMap { _ in [250, 20, 30, 255] as [UInt8] }, 8, 4, wide, .premultipliedLast)
        for t in [UTType.png, .tiff] { let o = try back(p, t); #expect(o.colorSpace?.name == CGColorSpace.displayP3 && Array([UInt8](o.dataProvider!.data! as Data)[0..<4]) == [250, 20, 30, 255]) }
    }

    @Test func severalPicturesInOneFile() throws {
        for (t, sizes) in [(UTType.tiff, [20, 33]), (.ico, [32, 16]), (.icns, [128, 32])] as [(UTType, [Int])] {
            let d = try #require(file(t, sizes.map { (picture($0, $0), [:]) })), s = try #require(CGImageSourceCreateWithData(d as CFData, nil))
            #expect(CGImageSourceGetCount(s) == 2)
            let all = (0..<2).compactMap { CGImageSourceCreateImageAtIndex(s, $0, nil) }
            #expect(all.map(\.width).sorted() == sizes.sorted())
            for i in all { #expect(px(i, 1, 1) == [255, 0, 0, 255] && px(i, i.width - 2, 1) == [0, 0, 255, 255]) }
        }
        // An icon is as wide as it is high.
        #expect(file(.ico, [(picture(20, 10), [:])]) == nil)
    }
    @Test func aPartOfAPictureHasItsColours() throws {
        let p3 = try #require(CGColorSpace(name: CGColorSpace.displayP3)), px = Data((0..<600).flatMap { _ in [255, 0, 0, 255] as [UInt8] })
        let red = try #require(CGImage(width: 30, height: 20, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 120, space: p3, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: #require(CGDataProvider(data: px as CFData)), decode: nil, shouldInterpolate: false, intent: .defaultIntent))
        let d = try #require(file(.png, [(red, [:])])), whole = try #require(UIImage(data: d)?.cgImage), part = try #require(whole.cropping(to: CGRect(x: 4, y: 3, width: 10, height: 5)))
        #expect(part.width == 10 && part.height == 5 && part.colorSpace?.name == CGColorSpace.displayP3)
        #expect(Array((part.dataProvider!.data! as Data).prefix(3)) == [255, 0, 0])
    }
    @Test func aFileMayHaveFewerThanPromised() {
        func file(_ n: Int, _ k: Int) -> Bool { let d = NSMutableData(), to = CGImageDestinationCreateWithData(d, UTType.png.identifier as CFString, n, nil)!; for _ in 0..<k { CGImageDestinationAddImage(to, picture(), nil) }; return CGImageDestinationFinalize(to) }
        #expect(file(1, 1) && file(2, 1) && !file(1, 2) && !file(0, 0))
        let none = CGImageSourceCreateWithData(Data("hello".utf8) as CFData, nil)!
        #expect(CGImageSourceGetStatus(none) == .statusInvalidData && CGImageSourceGetStatusAtIndex(none, 0) == .statusUnknownType && CGImageSourceGetCount(none) == 0)
    }

    /// A key with a name is the same as its text.
    @Test func keysAreTheirText() {
        let all: [AnyHashable: Any] = [NSAttributedString.Key.font: 1, Notification.Name("n"): 2]
        #expect(all["NSFont"] as? Int == 1 && all["n"] as? Int == 2 && AnyHashable(FileAttributeKey.size) == AnyHashable("NSFileSize"))
    }

    @Test func aFileMayComeInParts() throws {
        let d = try #require(file(.png, [(picture(), [:])])), s = CGImageSourceCreateIncremental(nil)
        #expect(CGImageSourceGetCount(s) == 0)
        CGImageSourceUpdateData(s, d.prefix(60) as CFData, false)
        #expect(CGImageSourceGetStatus(s) == .statusIncomplete && CGImageSourceGetCount(s) == 1)
        CGImageSourceUpdateData(s, d as CFData, true)
        #expect(CGImageSourceGetStatus(s) == .statusComplete)
        #expect(CGImageSourceCreateImageAtIndex(s, 0, nil)?.width == 40)
    }

    /// A picture of a view has 16 bits for each colour only where there is one that sRGB doesn't have.
    @Test func whatKindOfPictureAViewMakes() throws {
        let box = Rectangle().frame(width: 20, height: 10)
        func kind(_ v: some View, _ mode: ColorRenderingMode = .nonLinear, opaque: Bool = false) throws -> String {
            let r = ImageRenderer(content: v)
            (r.scale, r.colorMode, r.isOpaque) = (2, mode, opaque)
            let c = try #require(r.cgImage)
            return "\(c.width)x\(c.height) \(c.bitsPerComponent)/\(c.bitsPerPixel) \(c.bitmapInfo.rawValue) \((c.colorSpace!.name! as String).dropFirst(13))"
        }
        #expect(try kind(box.foregroundStyle(.red)) == "40x20 8/32 1 SRGB")
        #expect(try kind(box.foregroundStyle(.red), opaque: true) == "40x20 8/32 5 SRGB")
        #expect(try kind(box.foregroundStyle(.red), .linear) == "40x20 8/32 1 LinearSRGB")
        #expect(try kind(box.foregroundStyle(Color(.displayP3, red: 0.5, green: 0.5, blue: 0.5))) == "40x20 8/32 1 SRGB")
        #expect(try kind(box.foregroundStyle(Color(.displayP3, red: 1, green: 0, blue: 0))) == "40x20 16/64 4353 ExtendedSRGB")
        #expect(try kind(box.foregroundStyle(.red).brightness(0.2)) == "40x20 16/64 4353 ExtendedSRGB")
        #expect(try kind(box.foregroundStyle(.red.gradient)) == "40x20 16/64 4353 ExtendedSRGB")
        #expect(try kind(box.foregroundStyle(.red.gradient), .linear) == "40x20 16/64 4353 ExtendedLinearSRGB")
        let file = try #require(ImageRenderer(content: box.foregroundStyle(.red.gradient)).uiImage?.pngData()), back = try #require(UIImage(data: file)?.cgImage)
        #expect(back.bitsPerComponent == 16)
        #expect(back.colorSpace?.name == CGColorSpace.displayP3)
    }

    @Test func aFileIsDoneOnce() throws {
        let i = try #require(UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { _ in }.cgImage)
        func done(_ t: String, _ promised: Int, _ added: Int) -> [Bool]? {
            guard let d = CGImageDestinationCreateWithData(NSMutableData(), t as CFString, promised, nil) else { return nil }
            for _ in 0..<added { CGImageDestinationAddImage(d, i, nil) }
            return [CGImageDestinationFinalize(d), CGImageDestinationFinalize(d)]
        }
        // Fewer than were promised are a file too, more are none.
        for t in ["public.png", "com.compuserve.gif", "public.tiff"] {
            #expect(done(t, 1, 1) == [true, false])
            #expect(done(t, 3, 2) == [true, false])
            #expect(done(t, 1, 2) == [false, false])
            #expect(done(t, 0, 0) == [false, false])
        }
        for t in ["public.jpeg", "com.microsoft.bmp"] {
            #expect(done(t, 1, 1) == [true, false])
            #expect(done(t, 2, 1) == nil)
        }
    }
    /// A photo of an iPhone: it is kept in tiles, which a grid says how to lay, and lies on its side until it is shown.
    @Test func aPhotoInTiles() throws {
        let d = try #require(Data(base64Encoded: turned)), s = try #require(CGImageSourceCreateWithData(d as CFData, nil)), says = said(s)
        #expect(CGImageSourceGetType(s) as String? == "public.heic"); #expect(CGImageSourceGetCount(s) == 1)
        #expect(says[kCGImagePropertyPixelWidth] as? Int == 120); #expect(says[kCGImagePropertyPixelHeight] as? Int == 60); #expect(says[kCGImagePropertyOrientation] as? Int == 6)
        let i = try #require(CGImageSourceCreateImageAtIndex(s, 0, nil))
        #expect(i.width == 120 && i.height == 60)
        #expect(near(px(i, 20, 30), [220, 30, 40, 255])); #expect(near(px(i, 100, 30), [30, 60, 200, 255]))
        let u = try #require(UIImage(data: d))
        #expect(u.size == CGSize(width: 60, height: 120) && u.imageOrientation == .right)
        let small = try #require(CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 60] as CFDictionary))
        #expect(small.width == 30 && small.height == 60); #expect(near(px(small, 15, 10), [220, 30, 40, 255])); #expect(near(px(small, 15, 50), [30, 60, 200, 255]))
    }
    /// How clear it is lies in a second picture.
    @Test func aClearPhoto() throws {
        let i = try #require(UIImage(data: try #require(Data(base64Encoded: clear)))?.cgImage)
        #expect(px(i, 10, 30) == [0, 0, 0, 0]); #expect(near(px(i, 50, 30), [220, 30, 40, 255]))
    }
    /// What is written is packed anew: much smaller, nearly the same, as clear as it was, and turned as it was.
    @Test func photosAreWritten() throws {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        f.opaque = true
        f.preferredRange = .standard
        // Larger than a tile, which is 512 px a side.
        let large = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 560), format: f).image { c in
            UIColor(red: 0.1, green: 0.4, blue: 0.8, alpha: 1).setFill(); c.fill(CGRect(x: 0, y: 0, width: 900, height: 560))
            UIColor(red: 0.9, green: 0.7, blue: 0.1, alpha: 1).setFill(); c.cgContext.fillEllipse(in: CGRect(x: 400, y: 380, width: 300, height: 170))
        }
        let file = try #require(UIImage(cgImage: try #require(large.cgImage), scale: 2, orientation: .right).heicData()), back = try #require(UIImage(data: file)), i = try #require(back.cgImage)
        #expect(file.count < 30_000)
        #expect(back.size == CGSize(width: 560, height: 900)); #expect(back.imageOrientation == .right)
        #expect(i.width == 900 && i.height == 560 && i.utType as String? == UTType.heic.identifier)
        for (x, y) in [(20, 20), (880, 540), (511, 300), (512, 513), (550, 470)] { #expect(near(px(i, x, y), px(large.cgImage!, x, y))) }

        let c = try #require(CGContext(data: nil, width: 60, height: 40, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        c.setFillColor(CGColor(srgbRed: 0.2, green: 0.6, blue: 0.3, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 30, height: 40))
        let clear = try #require(c.makeImage()), d = try #require(self.file(.heic, [(clear, [:])])), two = try #require(CGImageSourceCreateWithData(d as CFData, nil)), g = try #require(CGImageSourceCreateImageAtIndex(two, 0, nil))
        #expect(said(two)[kCGImagePropertyHasAlpha] as? Bool == true)
        #expect(near(px(g, 10, 20), [51, 153, 77, 255])); #expect(px(g, 50, 20)[3] < 3)
    }
    /// How good it is to be, and what is said of it.
    @Test func aPhotoIsAsGoodAsAskedFor() throws {
        // Something in every place, for what is flat takes as little as it can.
        let c = try #require(CGContext(data: nil, width: 200, height: 150, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        for x in 0..<20 { for y in 0..<15 { c.setFillColor(CGColor(srgbRed: CGFloat(x * 37 % 20) / 20, green: CGFloat(y * 23 % 15) / 15, blue: 0.5, alpha: 1)); c.fillEllipse(in: CGRect(x: x * 10, y: y * 10, width: 9, height: 9)) } }
        let i = try #require(c.makeImage()), all = try [0.1, 0.5, 0.9].map { try #require(file(.heic, [(i, [kCGImageDestinationLossyCompressionQuality: $0])])).count }
        #expect(all[0] < all[1] && all[1] < all[2])
        let s = try #require(CGImageSourceCreateWithData(try #require(file(.heic, [(i, [kCGImagePropertyOrientation: 5, kCGImagePropertyExifDictionary: [kCGImagePropertyExifUserComment: "by hand"]])])) as CFData, nil)), p = said(s)
        #expect(p[kCGImagePropertyOrientation] as? Int == 5); #expect((p[kCGImagePropertyExifDictionary] as? [CFString: Any])?[kCGImagePropertyExifUserComment] as? String == "by hand")
        #expect(p[kCGImagePropertyPixelWidth] as? Int == 200 && p[kCGImagePropertyPixelHeight] as? Int == 150)
    }
    /// Several that follow each other keep their times.
    @Test func photosThatMove() throws {
        let times = [0.1, 0.25, 0.5], d = try #require(file(.heics, times.map { (picture(64, 48), [kCGImagePropertyHEICSDictionary: [kCGImagePropertyHEICSDelayTime: $0]]) })), s = try #require(CGImageSourceCreateWithData(d as CFData, nil))
        #expect(CGImageSourceGetCount(s) == 3); #expect(CGImageSourceGetType(s) as String? == "public.heics")
        #expect((0..<3).map { (said(s, $0)[kCGImagePropertyHEICSDictionary] as? [CFString: Any])?[kCGImagePropertyHEICSDelayTime] as? Double } == times)
        for k in 0..<3 { #expect(CGImageSourceCreateImageAtIndex(s, k, nil)?.width == 64) }
    }
    /// One that comes in steps is there, if coarse, before all of it has come.
    @Test func aPhotoMayComeInSteps() throws {
        let d = try #require(file(.jpeg, [(picture(300, 200), [kCGImagePropertyJFIFDictionary: [kCGImagePropertyJFIFIsProgressive: true]])])), s = try #require(CGImageSourceCreateWithData(d as CFData, nil))
        #expect((said(s)[kCGImagePropertyJFIFDictionary] as? [CFString: Any])?[kCGImagePropertyJFIFIsProgressive] as? Bool == true)
        let marks = d.indices.dropLast().filter { d[$0] == 0xFF && d[$0 + 1] == 0xDA }
        #expect(marks.count > 3)
        for part in [d, d[0..<marks[2]]] {
            let i = try #require(UIImage(data: part)?.cgImage)
            #expect(i.width == 300); #expect(near(px(i, 20, 20), [254, 0, 0, 255])); #expect(near(px(i, 280, 180), [0, 0, 254, 255]))
        }
    }
    /// Where no size is asked for, or none that there is, it is as large as it is.
    @Test func aSmallPictureOfAnySize() throws {
        let s = try #require(CGImageSourceCreateWithData(try #require(file(.png, [(picture(), [:])])) as CFData, nil))
        func wide(_ most: Int?) -> Int? { CGImageSourceCreateThumbnailAtIndex(s, 0, ([kCGImageSourceCreateThumbnailFromImageAlways: true].merging(most.map { [kCGImageSourceThumbnailMaxPixelSize: $0] } ?? [:]) { $1 }) as CFDictionary)?.width }
        #expect([nil, 0, 20, 100].map(wide) == [40, 40, 20, 40])
    }
    /// A space that only its profile describes takes colours as the one does that it was made from.
    @Test func aProfileTakesColours() throws {
        for name in [CGColorSpace.displayP3, CGColorSpace.adobeRGB1998] {
            let known = try #require(CGColorSpace(name: name)), own = try #require(CGColorSpace(iccData: try #require(known.copyICCData())))
            for c in [UIColor.red, .orange, UIColor(red: 0.1, green: 0.4, blue: 0.7, alpha: 1)] {
                let a = try #require(c.cgColor.converted(to: known, intent: .defaultIntent, options: nil)?.components), b = try #require(c.cgColor.converted(to: own, intent: .defaultIntent, options: nil)?.components)
                #expect(zip(a, b).allSatisfy { abs($0 - $1) < 0.01 }, "\(a) \(b)")
            }
        }
    }
    @Test func aPictureHasACopy() { let i = UIImage(cgImage: picture()); #expect((i.copy() as? UIImage)?.size == i.size); #expect(UIImage(cgImage: picture(), scale: 0, orientation: .up).scale == 1) }
    private func near(_ a: [UInt8], _ b: [UInt8]) -> Bool { zip(a, b).allSatisfy { abs(Int($0) - Int($1)) < 5 } }
    // Made by hand, out of pictures of one colour that x265 wrote.
    private let turned = "AAAAGGZ0eXBoZWljAAAAAG1pZjFoZWljAAAB7m1ldGEAAAAAAAAAIWhkbHIAAAAAAAAAAHBpY3QAAAAAAAAAAAAAAAAAAAAADnBpdG0AAAAAAAEAAABAaWxvYwEAAABEAAADAAEAAQAAAAEAAAAAAAAACAACAAAAAAABAAACDgAAAGAAAwAAAAAAAQAAAm4AAABrAAAATWlpbmYAAAAAAAMAAAAVaW5mZQIAAAAAAQAAZ3JpZAAAAAAVaW5mZQIAAAEAAgAAaHZjMQAAAAAVaW5mZQIAAAEAAwAAaHZjMQAAAAD6aXBycAAAAM1pcGNvAAAAFGlzcGUAAAAAAAAAeAAAADwAAAATY29scm5jbHgAAQANAAaAAAAAEHBpeGkAAAAAAwgICAAAAAlpcm90AwAAABRpc3BlAAAAAAAAAEAAAABAAAAAcWh2Y0MBBAgAAACfqAAAAAD/8AD8/fj4AAAPA6AAAQAXQAEMAf//BAgAAAMAn6gAAAMAAP+6AkChAAEAJkIBAQQIAAADAJ+oAAADAAD/oCCBBZbqSTK5sCAAAAMAIAAAAwMhogABAAZEAcFxiRIAAAAlaXBtYQAAAAAAAAADAAEEAQIDhAACBAUCA4YAAwQFAgOGAAAAEGlkYXQAAAABAHgAPAAAABxpcmVmAAAAAAAAABBkaW1nAAEAAgACAAMAAADTbWRhdAAAAFwoAa8FuBAMADO//+jpRC7hThw4cO4sWLFixYw94r//5E7X//3FtbJmNVT2W10W10Wzon/7HugB/zP+Y/lPxnue57nue77vu+77vu+77rtyNqKqpeUVX2iltmAJgAAAAGcoAa8FuBAMADO///D+BNeHv2RkZGRqkpKSkpKSkwXiv//kTVwBe0rmktIbp4OR5H8Pw/D8RQE/8RQFACJ/+yDn//zfl+HjTTTTVVVVVVVU7cjaiqqXlFV9opTwtNR2WLJX0gz5lHOg"
    private let clear = "AAAAGGZ0eXBoZWljAAAAAG1pZjFoZWljAAACOG1ldGEAAAAAAAAAIWhkbHIAAAAAAAAAAHBpY3QAAAAAAAAAAAAAAAAAAAAADnBpdG0AAAAAAAEAAAAwaWxvYwEAAABEAAACAAEAAAAAAAEAAAJYAAAAYAACAAAAAAABAAACuAAAAgwAAAA4aWluZgAAAAAAAgAAABVpbmZlAgAAAAABAABodmMxAAAAABVpbmZlAgAAAAACAABodmMxAAAAAXtpcHJwAAABVWlwY28AAAAUaXNwZQAAAAAAAABAAAAAQAAAABNjb2xybmNseAABAA0ABoAAAAAQcGl4aQAAAAADCAgIAAAAcWh2Y0MBBAgAAACfqAAAAAD/8AD8/fj4AAAPA6AAAQAXQAEMAf//BAgAAAMAn6gAAAMAAP+6AkChAAEAJkIBAQQIAAADAJ+oAAADAAD/oCCBBZbqSTK5sCAAAAMAIAAAAwMhogABAAZEAcFxiRIAAAAOcGl4aQAAAAABCAAAACdhdXhDAAAAAHVybjptcGVnOmhldmM6MjAxNTphdXhpZDoxAAAAAHBodmNDAQQIAAAAn+gAAAAA//AA/Pz4+AAADwOgAAEAF0ABDAH//wQIAAADAJ/oAAADAAD/ugJAoQABACVCAQEECAAAAwCf6AAAAwAA/8CCBBZbqSTK5sCAAAADAIAAAAyEogABAAZEAcFxiRIAAAAeaXBtYQAAAAAAAAACAAEEAQIDhAACBAEFBocAAAAaaXJlZgAAAAAAAAAOYXV4bAACAAEAAQAAAnRtZGF0AAAAXCgBrwW4EAwAM7//6OlELuFOHDhw7ixYsWLFjD3iv//kTtf//cW1smY1VPZbXRbXRbOif/se6AH/M/5j+U/Ge57nue57vu+77vu+77vuu3I2oqql5RVfaKW2YAmAAAACCCgBrgtwE8wBMP//3f+6/tv13z3z3z3z3z/z/z/z/z/z/z/z//iEQZm6DmABrgGfyffkx+P3xK74u+Lvi74u+lvpb6W+lvpb6W+lvoKAAByYSMlpi6ohLClrMhzuuwmmVUm+1nri6sjuEAAAG5iNyjONfi1tsXlWXv78DKqVYf+3guPu4FwABjZS4xfEoVPIeegOhSrrtT2RaSyIljmuiPn5gAAA779PfL3U7MaQaQYBpBpQwwhClDDCEMMKTFAAIFdGBnQEzvM2azYqJTHHPlZk7suKnN8bbYzAAAQ23OWxVj4pfYnYmwdidmttpSua22lLba5TgAEUtVYlbAWOvRfIssSEaae8ZqXBzIJW5pG3fIZZsf//yDeOyU7fYc4AkGc4KtlsqtKqrMYbgAACNWdwQV/1LOcdMLvV8BBDVJpKYI54TcDyIoADtv9lEMkzcmxOC2kqU448yDGlzrsqPDjFnIAABFrTMI9gB5qSUuJZ8AEkltl4lkUrARuSJckACZ1n2GeuZwoJQnfjBCOOQvcXFo+KEvY4livgAAD5vJ13Rb3L+YEYEOxgRhQgffAFCB98IIANoAC2zqxvmLFrPSe95BTGYYbX9i6pnyNHRhKgYAACjU+4mlIXa50WUWORRZSCedzooJ53Onnib2ACw0Ep0VLxjhrDuOO5SwwzqD687JGl3TCs0QE="

    /// Written down with an opacity for each px if the picture has one, even where all of it is whole.
    @Test func aPngKeepsItsOpacity() throws {
        for clear in [false, true] {
            let c = try #require(CGContext(data: nil, width: 12, height: 9, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: (clear ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast).rawValue))
            c.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
            c.fill(CGRect(x: 0, y: 0, width: 12, height: 9))
            let s = try #require(CGImageSourceCreateWithData(try #require(UIImage(cgImage: try #require(c.makeImage())).pngData()) as CFData, nil)), i = try #require(CGImageSourceCreateImageAtIndex(s, 0, nil))
            #expect(i.alphaInfo == (clear ? .premultipliedLast : .noneSkipLast) && (said(s)["HasAlpha" as CFString] as? Bool ?? false) == clear)
        }
    }

    @Test func aSmallPictureWithoutASizeIsAsLarge() throws {
        let s = try #require(CGImageSourceCreateWithData(try #require(file(.jpeg, [(picture(160, 120), [:])])) as CFData, nil))
        let absent = try #require(CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageIfAbsent: true] as CFDictionary))
        #expect(absent.width == 160 && absent.alphaInfo == .noneSkipFirst)
        let always = try #require(CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true] as CFDictionary))
        #expect(always.width == 160 && always.alphaInfo == .noneSkipLast)
    }

    @Test func aPaperIsAPictureToo() throws {
        let d = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 200, height: 100)).pdfData { c in c.beginPage(); UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 100, height: 100)) }
        let s = try #require(CGImageSourceCreateWithData(d as CFData, nil)), all = CGImageSourceCopyProperties(s, nil) as? [CFString: Any] ?? [:], pdf = try #require(all["{PDF}" as CFString] as? [String: Any])
        #expect(pdf["IsEncrypted"] as? Bool == false && pdf["AllowsContentCopying"] as? Bool == true && (pdf["CreationDate"] as? String)?.count == 19)
        let small = try #require(CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 50] as CFDictionary))
        #expect(small.width == 50 && small.height == 25 && small.bytesPerRow == 208 && small.alphaInfo == .noneSkipFirst)
        // White where nothing is drawn.
        #expect(px(small, 5, 5)[1] < 60 && px(small, 45, 5) == [255, 255, 255, 255])
    }

    @Test func aFileHoldsWhatItsKindCan() throws {
        func count(_ t: UTType, _ all: [CGImage], _ p: [CFString: Any] = [:]) throws -> Int { CGImageSourceGetCount(try #require(CGImageSourceCreateWithData(try #require(file(t, all.map { ($0, p) })) as CFData, nil))) }
        #expect(try count(.ico, [picture(17, 17), picture(48, 48)]) == 1)
        // Several are only one that moves if something is said of when.
        #expect(try count(.png, [picture(), picture()]) == 1)
        #expect(try count(.png, [picture(), picture()], [kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGDelayTime: 0.1]]) == 2)
    }
}
