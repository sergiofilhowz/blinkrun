import ImageIO
import Testing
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
        // Fewer than were announced are no file.
        let to = try #require(CGImageDestinationCreateWithData(NSMutableData(), UTType.gif.identifier as CFString, 2, nil))
        CGImageDestinationAddImage(to, picture(), nil)
        #expect(!CGImageDestinationFinalize(to))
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

    @Test func aFileMayComeInParts() throws {
        let d = try #require(file(.png, [(picture(), [:])])), s = CGImageSourceCreateIncremental(nil)
        #expect(CGImageSourceGetCount(s) == 0)
        CGImageSourceUpdateData(s, d.prefix(60) as CFData, false)
        #expect(CGImageSourceGetStatus(s) == .statusIncomplete && CGImageSourceGetCount(s) == 1)
        CGImageSourceUpdateData(s, d as CFData, true)
        #expect(CGImageSourceGetStatus(s) == .statusComplete)
        #expect(CGImageSourceCreateImageAtIndex(s, 0, nil)?.width == 40)
    }
}
