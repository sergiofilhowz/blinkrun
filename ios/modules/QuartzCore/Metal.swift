import CoreGraphics
@_spi(Modules) import Metal

/// The layer that Metal draws in: what was drawn is its picture from when it is presented.
open class CAMetalLayer: CALayer, @unchecked Sendable {
    public var device: (any MTLDevice)?
    public var pixelFormat = MTLPixelFormat.bgra8Unorm, framebufferOnly = true, drawableSize = CGSize.zero, colorspace: CGColorSpace?
    public var maximumDrawableCount = 3, presentsWithTransaction = false, allowsNextDrawableTimeout = true
    public var preferredDevice: (any MTLDevice)? { MTLCreateSystemDefaultDevice() }
    /// How its colours are brighter than white, which no screen here is.
    public var edrMetadata: CAEDRMetadata?
    public var developerHUDProperties: [AnyHashable: Any]? { didSet { if developerHUDProperties?.isEmpty == false { unready("the figures that Metal shows over a layer (developerHUDProperties)") } } }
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

@MainActor @preconcurrency public protocol CAMetalDisplayLinkDelegate: AnyObject {
    func metalDisplayLink(_ link: CAMetalDisplayLink, needsUpdate update: CAMetalDisplayLink.Update)
}
/// Gives its delegate a picture of a layer to draw at each beat of the screen.
public class CAMetalDisplayLink: NSObject, @unchecked Sendable {
    public class Update: NSObject {
        public let drawable: any CAMetalDrawable, targetTimestamp: CFTimeInterval, targetPresentationTimestamp: CFTimeInterval
        init(_ d: any CAMetalDrawable, _ t: CFTimeInterval, _ shown: CFTimeInterval) { (drawable, targetTimestamp, targetPresentationTimestamp) = (d, t, shown) }
    }
    private let layer: CAMetalLayer
    private lazy var beat = CADisplayLink(target: self, selector: #selector(beats(_:)))
    open weak var delegate: (any CAMetalDisplayLinkDelegate)?
    open var preferredFrameLatency: Float = 2
    open var preferredFrameRateRange: CAFrameRateRange { get { beat.preferredFrameRateRange } set { beat.preferredFrameRateRange = newValue } }
    open var isPaused: Bool { get { beat.isPaused } set { beat.isPaused = newValue } }
    public init(metalLayer: CAMetalLayer) { layer = metalLayer }
    open func add(to loop: RunLoop, forMode mode: RunLoop.Mode) { beat.add(to: loop, forMode: mode) }
    open func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { beat.remove(from: loop, forMode: mode) }
    open func invalidate() { beat.invalidate() }
    @objc private func beats(_ link: CADisplayLink) {
        guard let delegate, let d = layer.nextDrawable() else { return }
        let target = link.targetTimestamp
        MainActor.assumeIsolated { delegate.metalDisplayLink(self, needsUpdate: Update(d, target, target + Double(preferredFrameLatency) * link.duration)) }
    }
}
