import CoreGraphics
@_spi(Modules) import Metal

/// The layer that Metal draws in: what was drawn is its picture from when it is presented.
open class CAMetalLayer: CALayer, @unchecked Sendable {
    public var device: (any MTLDevice)?
    public var pixelFormat = MTLPixelFormat.bgra8Unorm, framebufferOnly = true, drawableSize = CGSize.zero, colorspace: CGColorSpace?
    public var maximumDrawableCount = 3, presentsWithTransaction = false, allowsNextDrawableTimeout = true
    open func nextDrawable() -> (any CAMetalDrawable)? {
        guard device != nil, drawableSize.width >= 1, drawableSize.height >= 1 else { return nil }
        return Drawn(self, MetalPicture(pixelFormat, Int(drawableSize.width), Int(drawableSize.height), usage: framebufferOnly ? .renderTarget : [.renderTarget, .shaderRead, .shaderWrite]))
    }
}
public protocol CAMetalDrawable: MTLDrawable {
    var texture: any MTLTexture { get }
    var layer: CAMetalLayer { get }
}
private final class Drawn: NSObject, CAMetalDrawable, @unchecked Sendable {
    let layer: CAMetalLayer, px: MetalPicture
    var texture: any MTLTexture { px }
    private(set) var presentedTime: CFTimeInterval = 0
    private var told: [@Sendable (any MTLDrawable) -> Void] = []
    init(_ l: CAMetalLayer, _ p: MetalPicture) { (layer, px) = (l, p) }
    func addPresentedHandler(_ f: @escaping @Sendable (any MTLDrawable) -> Void) { told.append(f) }
    func present() {
        guard px.pixelFormat == .bgra8Unorm else { unready("showing px of the kind \(px.pixelFormat.rawValue) for Metal") }
        let info = (layer.isOpaque ? CGImageAlphaInfo.noneSkipFirst : .premultipliedFirst).rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        let p = CGDataProvider(data: Data(bytes: px.room, count: px.bytesPerRow * px.height) as CFData)!
        layer.contents = CGImage(width: px.width, height: px.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: px.bytesPerRow, space: layer.colorspace ?? CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: info), provider: p, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        presentedTime = CACurrentMediaTime()
        for f in told { f(self) }
    }
}
