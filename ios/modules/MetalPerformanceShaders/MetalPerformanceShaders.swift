@_exported import Metal
import CoreGraphics
import Foundation

// What Metal's own programs for pictures are called. None of them runs: there is no device for them (see `Metal`), and who asks first is told so.

public func MPSSupportsMTLDevice(_ device: (any MTLDevice)?) -> Bool { false }

open class MPSKernel: NSObject {
    public let device: any MTLDevice
    public var label: String?
    public init(device: any MTLDevice) { self.device = device }
}
open class MPSUnaryImageKernel: MPSKernel {
    open func encode(commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, destinationTexture: any MTLTexture) { unready("programs of Metal for pictures") }
}
public class MPSImageThresholdBinary: MPSUnaryImageKernel {
    public let thresholdValue: Float, maximumValue: Float
    public init(device: any MTLDevice, thresholdValue: Float, maximumValue: Float, linearGrayColorTransform: UnsafePointer<Float>?) { (self.thresholdValue, self.maximumValue) = (thresholdValue, maximumValue); super.init(device: device) }
}
public class MPSImageGaussianBlur: MPSUnaryImageKernel { public let sigma: Float; public init(device: any MTLDevice, sigma: Float) { self.sigma = sigma; super.init(device: device) } }
public class MPSImageLanczosScale: MPSUnaryImageKernel {}
public class MPSImageBilinearScale: MPSUnaryImageKernel {}
