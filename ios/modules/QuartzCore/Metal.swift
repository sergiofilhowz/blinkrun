import Metal

/// The layer that Metal draws in. It has nothing to show: there is no device to draw by.
open class CAMetalLayer: CALayer {
    public var device: (any MTLDevice)?
    public var pixelFormat = MTLPixelFormat.bgra8Unorm, framebufferOnly = true, drawableSize = CGSize.zero, colorspace: CGColorSpace?
    public var maximumDrawableCount = 3, presentsWithTransaction = false, allowsNextDrawableTimeout = true, wantsExtendedDynamicRangeContent = false
    open func nextDrawable() -> (any CAMetalDrawable)? { nil }
}
public protocol CAMetalDrawable: MTLDrawable {
    var texture: any MTLTexture { get }
    var layer: CAMetalLayer { get }
}
