@_exported @_spi(Modules) import Metal
import CoreGraphics
import Foundation

// Metal's ready programs for pictures, as far as they are written for the processor: to ask which px pass a threshold is what tests of
// pictures do with them. The others say that they aren't there when they are asked to run.

public func MPSSupportsMTLDevice(_ device: (any MTLDevice)?) -> Bool { device != nil }

open class MPSKernel: NSObject {
    public let device: any MTLDevice
    public var label: String?
    public init(device: any MTLDevice) { self.device = device }
}
open class MPSUnaryImageKernel: MPSKernel {
    open func encode(commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, destinationTexture: any MTLTexture) { unready("programs of Metal for pictures") }
}
/// What is lighter than the threshold becomes the largest value, and the rest 0. Of a picture in colours its gray counts.
public class MPSImageThresholdBinary: MPSUnaryImageKernel {
    public let thresholdValue: Float, maximumValue: Float
    private let gray: SIMD3<Float>
    public init(device: any MTLDevice, thresholdValue: Float, maximumValue: Float, linearGrayColorTransform g: UnsafePointer<Float>?) {
        (self.thresholdValue, self.maximumValue, gray) = (thresholdValue, maximumValue, g.map { SIMD3($0[0], $0[1], $0[2]) } ?? SIMD3(0.299, 0.587, 0.114))
        super.init(device: device)
    }
    open override func encode(commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, destinationTexture: any MTLTexture) {
        guard let work = commandBuffer as? MetalWork, let a = sourceTexture as? MetalPicture, let b = destinationTexture as? MetalPicture else { return }
        let gray = [.r8Unorm, .r16Float, .r32Float].contains(a.pixelFormat) ? SIMD3<Float>(1, 0, 0) : gray, (least, most) = (thresholdValue, maximumValue)
        work.then { for y in 0..<min(a.height, b.height) { for x in 0..<min(a.width, b.width) { let c = a[x, y]; b[x, y] = SIMD4(repeating: c.x * gray.x + c.y * gray.y + c.z * gray.z > least ? most : 0) } } }
    }
}
public class MPSImageGaussianBlur: MPSUnaryImageKernel { public let sigma: Float; public init(device: any MTLDevice, sigma: Float) { self.sigma = sigma; super.init(device: device) } }
public class MPSImageLanczosScale: MPSUnaryImageKernel {}
public class MPSImageBilinearScale: MPSUnaryImageKernel {}
