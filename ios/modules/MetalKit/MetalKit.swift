@_exported import Metal
@_exported import UIKit

// Metal in a view. There is no device here (see `Metal`), so a view of it stays empty, and has its delegate draw only when it is told to.

@MainActor @preconcurrency public protocol MTKViewDelegate: NSObjectProtocol {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize)
    func draw(in view: MTKView)
}
@MainActor @preconcurrency open class MTKView: UIView {
    open override class var layerClass: AnyClass { CAMetalLayer.self }
    public weak var delegate: (any MTKViewDelegate)?
    public var device: (any MTLDevice)?
    public var colorPixelFormat = MTLPixelFormat.bgra8Unorm, depthStencilPixelFormat = MTLPixelFormat.invalid, sampleCount = 1
    public var clearColor = MTLClearColor(), framebufferOnly = true, autoResizeDrawable = true, presentsWithTransaction = false
    public var preferredFramesPerSecond = 60, enableSetNeedsDisplay = false
    public var isPaused = false
    public var drawableSize = CGSize.zero
    public var currentDrawable: (any CAMetalDrawable)? { nil }
    public var currentRenderPassDescriptor: MTLRenderPassDescriptor? { nil }
    public init(frame: CGRect, device: (any MTLDevice)?) { self.device = device; super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open func draw() { delegate?.draw(in: self) }
    open func releaseDrawables() {}
    open override func layoutSubviews() {
        super.layoutSubviews()
        let k = traitCollection.displayScale, now = CGSize(width: bounds.width * k, height: bounds.height * k)
        guard autoResizeDrawable, now != drawableSize else { return }
        drawableSize = now
        delegate?.mtkView(self, drawableSizeWillChange: now)
    }
}
public class MTKTextureLoader: NSObject {
    @_foreign public struct Option: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let SRGB = Self(rawValue: "MTKTextureLoaderOptionSRGB"), origin = Self(rawValue: "MTKTextureLoaderOptionOrigin"), generateMipmaps = Self(rawValue: "MTKTextureLoaderOptionGenerateMipmaps")
        public static let allocateMipmaps = Self(rawValue: "MTKTextureLoaderOptionAllocateMipmaps"), textureUsage = Self(rawValue: "MTKTextureLoaderOptionTextureUsage"), textureStorageMode = Self(rawValue: "MTKTextureLoaderOptionTextureStorageMode")
    }
    @_foreign public struct Origin: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let topLeft = Self(rawValue: "MTKTextureLoaderOriginTopLeft"), bottomLeft = Self(rawValue: "MTKTextureLoaderOriginBottomLeft"), flippedVertically = Self(rawValue: "MTKTextureLoaderOriginFlippedVertically")
    }
    public let device: any MTLDevice
    public init(device: any MTLDevice) { self.device = device }
    public func newTexture(cgImage: CGImage, options: [Option: Any]? = nil) throws -> any MTLTexture { unready("a picture for Metal") }
    public func newTexture(data: Data, options: [Option: Any]? = nil) throws -> any MTLTexture { unready("a picture for Metal") }
    public func newTexture(URL: URL, options: [Option: Any]? = nil) throws -> any MTLTexture { unready("a picture for Metal") }
}
