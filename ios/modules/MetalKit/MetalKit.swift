@_exported import Metal
@_exported import UIKit

// Metal in a view, which has its delegate draw for each picture of the screen, or when it is told to.

@MainActor @preconcurrency public protocol MTKViewDelegate: NSObjectProtocol {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize)
    func draw(in view: MTKView)
}
@MainActor @preconcurrency open class MTKView: UIView {
    open override class var layerClass: AnyClass { CAMetalLayer.self }
    public weak var delegate: (any MTKViewDelegate)?
    private var sheet: CAMetalLayer { layer as! CAMetalLayer }
    public var device: (any MTLDevice)? { get { sheet.device } set { sheet.device = newValue } }
    public var colorPixelFormat: MTLPixelFormat { get { sheet.pixelFormat } set { sheet.pixelFormat = newValue } }
    public var framebufferOnly: Bool { get { sheet.framebufferOnly } set { sheet.framebufferOnly = newValue } }
    public var presentsWithTransaction: Bool { get { sheet.presentsWithTransaction } set { sheet.presentsWithTransaction = newValue } }
    public var depthStencilPixelFormat = MTLPixelFormat.invalid, sampleCount = 1, clearColor = MTLClearColor(), autoResizeDrawable = true
    public var preferredFramesPerSecond = 60 { didSet { link?.preferredFramesPerSecond = preferredFramesPerSecond } }
    /// It draws only when it is told to, as a view that draws by itself does.
    public var enableSetNeedsDisplay = false
    public var isPaused = false
    public var drawableSize: CGSize { get { sheet.drawableSize } set { sheet.drawableSize = newValue } }
    private var drawable: (any CAMetalDrawable)?
    /// The same one until it has been drawn.
    public var currentDrawable: (any CAMetalDrawable)? { if drawable == nil { drawable = sheet.nextDrawable() }; return drawable }
    public var currentRenderPassDescriptor: MTLRenderPassDescriptor? {
        guard let t = currentDrawable?.texture else { return nil }
        let d = MTLRenderPassDescriptor(), a = d.colorAttachments[0]!
        (a.texture, a.loadAction, a.clearColor) = (t, .clear, clearColor)
        return d
    }
    private var link: CADisplayLink?
    public init(frame: CGRect, device: (any MTLDevice)?) { super.init(frame: frame); self.device = device; isOpaque = true }
    public required init?(coder: NSCoder) { super.init(coder: coder); isOpaque = true }
    open func draw() { if let delegate { delegate.draw(in: self) } else { draw(bounds) }; drawable = nil }
    open func releaseDrawables() { drawable = nil }
    open override func setNeedsDisplay() { if enableSetNeedsDisplay { DispatchQueue.main.async { self.draw() } } }
    open override func didMoveToWindow() {
        super.didMoveToWindow()
        link?.invalidate()
        link = nil
        guard window != nil else { return }
        let l = CADisplayLink(target: self, selector: #selector(next))
        l.preferredFramesPerSecond = preferredFramesPerSecond
        l.add(to: .main, forMode: .common)
        link = l
        setNeedsDisplay()
    }
    @objc private func next() { if !isPaused, !enableSetNeedsDisplay, device != nil { draw() } }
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
