import Accelerate
import CoreImage
import MetalPerformanceShaders
import Testing
import UIKit

// Accelerate, and what is most often made of it: blurs of pictures, waves of sounds, and how unlike two pictures are.

struct NumberTests {
    private func filled(_ w: Int, _ h: Int, _ f: (Int, Int) -> [UInt8]) throws -> vImage_Buffer {
        let b = try vImage_Buffer(width: w, height: h, bitsPerPixel: 32)
        for y in 0..<h { for x in 0..<w { for (c, v) in f(x, y).enumerated() { b.data.storeBytes(of: v, toByteOffset: y * b.rowBytes + 4 * x + c, as: UInt8.self) } } }
        return b
    }
    private func px(_ b: vImage_Buffer, _ x: Int, _ y: Int) -> [UInt8] { (0..<4).map { b.data.load(fromByteOffset: y * b.rowBytes + 4 * x + $0, as: UInt8.self) } }

    @Test func aBoxIsTheMeanOfWhatIsAround() throws {
        var a = try filled(7, 5) { x, y in (0..<4).map { UInt8((28 * y + 4 * x + $0) * 37 % 251) } }, b = try vImage_Buffer(width: 7, height: 5, bitsPerPixel: 32)
        defer { a.free(); b.free() }
        #expect(vImageBoxConvolve_ARGB8888(&a, &b, nil, 0, 0, 3, 5, nil, vImage_Flags(kvImageEdgeExtend)) == kvImageNoError)
        for y in 0..<5 { for x in 0..<7 {
            var sum = [0, 0, 0, 0]
            for j in -1...1 { for i in -2...2 { for (c, v) in px(a, max(0, min(6, x + i)), max(0, min(4, y + j))).enumerated() { sum[c] += Int(v) } } }
            for c in 0..<4 { #expect(abs(Int(px(b, x, y)[c]) - sum[c] / 15) <= 1) }
        } }
        // A kernel has a middle, and one way with edges has to be said.
        #expect(vImageBoxConvolve_ARGB8888(&a, &b, nil, 0, 0, 4, 5, nil, vImage_Flags(kvImageEdgeExtend)) == kvImageInvalidKernelSize)
    }
    @Test func picturesGoInAndOut() throws {
        let i = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 2), format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { c in UIColor(red: 1, green: 0.4, blue: 0, alpha: 1).setFill(); c.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }
        var f = try #require(vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 32, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)))
        var a = try vImage_Buffer(cgImage: #require(i.cgImage), format: f), b = try vImage_Buffer(width: 2, height: 4, bitsPerPixel: 32)
        defer { a.free(); b.free() }
        #expect(px(a, 0, 1) == [255, 102, 0, 255] && px(a, 3, 0) == [0, 0, 0, 0])
        #expect(vImageRotate90_ARGB8888(&a, &b, UInt8(kRotate90DegreesClockwise), [0, 0, 0, 0], 0) == kvImageNoError)
        #expect(px(b, 1, 0) == [255, 102, 0, 255] && px(b, 0, 3) == [0, 0, 0, 0])
        #expect(vImagePermuteChannels_ARGB8888(&b, &b, [2, 1, 0, 3], 0) == kvImageNoError)
        #expect(px(b, 0, 0) == [0, 102, 255, 255])
        let back = try #require(vImageCreateCGImageFromBuffer(&b, &f, nil, nil, 0, nil)).takeRetainedValue()
        #expect(back.width == 2 && back.height == 4)
    }
    @Test func wavesOfASound() throws {
        let n = 64, x = (0..<n).map { sinf(Float($0) * 2 * .pi * 5 / Float(n)) + 0.25 }
        var re = (0..<n / 2).map { x[2 * $0] }, im = (0..<n / 2).map { x[2 * $0 + 1] }
        let setup = try #require(vDSP_create_fftsetup(6, FFTRadix(kFFTRadix2)))
        defer { vDSP_destroy_fftsetup(setup) }
        re.withUnsafeMutableBufferPointer { r in im.withUnsafeMutableBufferPointer { i in
            var c = DSPSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!)
            vDSP_fft_zrip(setup, &c, 1, 6, FFTDirection(FFT_FORWARD))
            let all = (0..<n / 2).map { hypotf(r[$0], i[$0]) }
            #expect(vDSP.indexOfMaximum(all).0 == 5)
            // Twice as much as the sums say, and so many times more on the way back.
            #expect(abs(all[5] - 64) < 0.01 && abs(r[0] - 32) < 0.01)
            vDSP_fft_zrip(setup, &c, 1, 6, FFTDirection(FFT_INVERSE))
            #expect((0..<n / 2).allSatisfy { abs(r[$0] - Float(2 * n) * x[2 * $0]) < 0.01 })
        } }
        #expect(vDSP.mean(x) == vDSP.sum(x) / 64 && abs(vDSP.mean(x) - 0.25) < 1e-5)
        #expect(vDSP.add(2, [1 as Float, 2]) == [3, 4] && vDSP.clip([-1 as Float, 0.5, 9], to: 0...1) == [0, 0.5, 1])
    }
    /// The second half is the first one again, and half a window has nothing there. Numbers from Apple's.
    @Test func windowsOfASound() {
        func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-6 } }
        #expect(near(vDSP.window(ofType: Float.self, usingSequence: .hanningNormalized, count: 8, isHalfWindow: false), [0, 0.23914634, 0.8164966, 1.3938469, 1.6329932, 1.3938469, 0.8164966, 0.23914634]))
        #expect(near(vDSP.window(ofType: Float.self, usingSequence: .blackman, count: 8, isHalfWindow: true), [0, 0.0664466, 0.34, 0.7735534, 0, 0, 0, 0]))
        #expect(near(vDSP.window(ofType: Float.self, usingSequence: .hamming, count: 8, isHalfWindow: true), [0.08, 0.2147309, 0.54, 0.8652691, 0, 0, 0, 0]))
    }
    @Test func aPictureTakesAllTheLightThereIs() throws {
        // The third of each px goes from 3 to 253, and its four are there as often.
        let v: [UInt8] = [3, 10, 128, 253]
        var a = try filled(4, 1) { x, _ in [0, 0, v[x], 0] }, b = try vImage_Buffer(width: 4, height: 1, bitsPerPixel: 32)
        defer { a.free(); b.free() }
        #expect(vImageContrastStretch_ARGB8888(&a, &b, 0) == kvImageNoError)
        #expect((0..<4).map { px(b, $0, 0)[2] } == [0, 7, 127, 255])
        #expect(vImageEqualization_ARGB8888(&a, &b, 0) == kvImageNoError)
        #expect((0..<4).map { px(b, $0, 0)[2] } == [64, 128, 191, 255])
        // What is added at the end is all that rounds.
        var m = [Int16](repeating: 0, count: 16)
        m[10] = 128
        #expect(vImageMatrixMultiply_ARGB8888(&a, &b, m, 256, nil, nil, 0) == kvImageNoError)
        #expect((0..<4).map { px(b, $0, 0)[2] } == [2, 5, 64, 127])
        #expect(vImageMatrixMultiply_ARGB8888(&a, &b, m, 256, nil, [0, 0, 0, 0], 0) == kvImageNoError)
        #expect((0..<4).map { px(b, $0, 0)[2] } == [1, 5, 64, 126])
    }
    /// As pictures of screens are compared: how far each px is from the other by eye, one number for each.
    @Test func howUnlikeTwoColoursAre() {
        let r = CGRect(x: 0, y: 0, width: 1, height: 1), context = CIContext(options: [.workingColorSpace: NSNull(), .outputColorSpace: NSNull()])
        func colour(_ c: UIColor) -> CIImage { CIImage(color: CIColor(color: c)).cropped(to: r) }
        func far(_ a: UIColor, _ b: UIColor) -> Float {
            var v: Float = -1
            context.render(colour(a).applyingFilter("CILabDeltaE", parameters: ["inputImage2": colour(b)]), toBitmap: &v, rowBytes: 4, bounds: r, format: .Rf, colorSpace: nil)
            return v
        }
        #expect(far(.red, .red) < 0.01)
        #expect(abs(far(.black, .white) - 100) < 0.5)
        for (a, b, v) in [(.blue, UIColor(red: 0, green: 0, blue: 128 / 255, alpha: 1), 10.29), (.red, .green, 69.17), (.red, .blue, 69.74), (.green, .yellow, 26.38), (.yellow, .white, 86.00)] as [(UIColor, UIColor, Float)] { #expect(abs(far(a, b) - v) < 0.02 && abs(far(b, a) - v) < 0.02) }
        #expect(far(UIColor(white: 0.5, alpha: 1), UIColor(white: 0.51, alpha: 1)) < 2)
    }
    /// An app's own kernel on the processor, which hears where it is to work and what it was told.
    private final class Turned: CIImageProcessorKernel {
        override class func process(with inputs: [CIImageProcessorInput]?, arguments: [String: Any]?, output: CIImageProcessorOutput) throws {
            guard let i = inputs?.first else { return }
            for y in 0..<Int(output.region.height) { for x in 0..<Int(output.region.width) {
                let a = (i.baseAddress + y * i.bytesPerRow + 4 * x).assumingMemoryBound(to: UInt8.self), b = (output.baseAddress + y * output.bytesPerRow + 4 * x).assumingMemoryBound(to: UInt8.self)
                for c in 0..<3 { b[c] = 255 - a[c] }
                b[3] = UInt8(arguments?["opacity"] as? Int ?? 0)
            } }
        }
        override class var outputFormat: CIFormat { .RGBA8 }
        override class func formatForInput(at: Int32) -> CIFormat { .RGBA8 }
    }
    @Test func aKernelOfAnAppsOwn() throws {
        let a = CIImage(color: CIColor(red: 1, green: 1, blue: 0)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 3)), o = try Turned.apply(withExtent: a.extent, inputs: [a], arguments: ["opacity": 255])
        #expect(o.extent == a.extent)
        var px = [UInt8](repeating: 9, count: 4)
        CIContext(options: [.workingColorSpace: NSNull()]).render(o, toBitmap: &px, rowBytes: 4, bounds: CGRect(x: 1, y: 1, width: 1, height: 1), format: .RGBA8, colorSpace: nil)
        #expect(px == [0, 0, 255, 255])
    }

    private final class Threshold: CIImageProcessorKernel {
        override class func process(with inputs: [CIImageProcessorInput]?, arguments: [String: Any]?, output: CIImageProcessorOutput) throws {
            guard let device = MTLCreateSystemDefaultDevice(), let work = output.metalCommandBuffer, let from = inputs?.first?.metalTexture, let to = output.metalTexture, let least = arguments?["least"] as? Float else { return }
            MPSImageThresholdBinary(device: device, thresholdValue: least, maximumValue: 1, linearGrayColorTransform: nil).encode(commandBuffer: work, sourceTexture: from, destinationTexture: to)
        }
    }
    /// As tests of pictures ask how many px are unlike: by a step of Metal's, and a mean over a room that is given as it is.
    @Test func howManyPxAreUnlike() throws {
        let room = CGRect(x: 0, y: 0, width: 8, height: 4), red = CIImage(color: .red).cropped(to: room), half = CIImage(color: .blue).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4)).composited(over: red)
        let context = CIContext(options: [.workingColorSpace: NSNull(), .outputColorSpace: NSNull()])
        func unlike(_ a: CIImage, _ b: CIImage) throws -> Float {
            let far = try Threshold.apply(withExtent: room, inputs: [a.applyingFilter("CILabDeltaE", parameters: ["inputImage2": b])], arguments: ["least": Float(3)])
            var v: Float = -1
            context.render(far.applyingFilter("CIAreaAverage", parameters: [kCIInputExtentKey: room]), toBitmap: &v, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .Rf, colorSpace: nil)
            return v
        }
        #expect(try unlike(red, red) == 0)
        #expect(try abs(unlike(red, half) - 0.5) < 0.01)
        #expect(try unlike(red, CIImage(color: .blue).cropped(to: room)) == 1)
    }
    /// What Metal keeps and clears without any program of its own.
    @Test @MainActor func metalClearsAPicture() throws {
        let device = try #require(MTLCreateSystemDefaultDevice()), d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 4, height: 3, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead]
        let t = try #require(device.makeTexture(descriptor: d)), pass = MTLRenderPassDescriptor(), work = try #require(device.makeCommandQueue()?.makeCommandBuffer())
        pass.colorAttachments[0].texture = t
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 1, green: 0.2, blue: 0, alpha: 1)
        try #require(work.makeRenderCommandEncoder(descriptor: pass)).endEncoding()
        work.commit()
        work.waitUntilCompleted()
        var px = [UInt8](repeating: 7, count: 48)
        t.getBytes(&px, bytesPerRow: 16, from: MTLRegionMake2D(0, 0, 4, 3), mipmapLevel: 0)
        #expect(Array(px[20..<24]) == [0, 51, 255, 255] && work.status == .completed)
        let b = try #require(device.makeBuffer(bytes: [1, 2, 3] as [Int32], length: 12, options: .storageModeShared))
        #expect(b.length == 12 && b.contents().load(fromByteOffset: 4, as: Int32.self) == 2)
    }
}
