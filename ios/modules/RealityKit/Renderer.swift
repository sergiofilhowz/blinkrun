import Metal
import UIKit

// A scene that nobody shows: an app has it drawn into a texture of its own.

@MainActor @preconcurrency public protocol EntityCollection: RandomAccessCollection where Element == Entity, Index == Int { func append(_ e: Entity); func remove(_ e: Entity) }

@MainActor @preconcurrency public final class RealityRenderer {
    public struct EntityCollection: @preconcurrency RealityKit.EntityCollection {
        fileprivate let scene: Scene
        public var startIndex: Int { 0 }
        public var endIndex: Int { scene.entities.count }
        public subscript(i: Int) -> Entity { scene.entities[i] }
        public func append(_ e: Entity) { scene.put(e) }
        public func remove(_ e: Entity) { if scene.entities.contains(where: { $0 === e }) { e.removeFromParent() } }
        public func removeAll() { for e in scene.entities { e.removeFromParent() } }
    }
    public struct CameraSettings: Sendable {
        public struct ColorBackground: @unchecked Sendable {
            fileprivate let color: CGColor?
            public static func color(_ c: CGColor) -> Self { Self(color: c) }
            public static func outputTexture() -> Self { Self(color: nil) }
            public static func skybox(_ r: EnvironmentResource? = nil) -> Self { unready("a picture of a room behind a scene of RealityKit (skybox)") }
        }
        public enum Antialiasing: Hashable, Sendable { case none, multisample4X }
        public var colorBackground = ColorBackground.color(CGColor(gray: 0, alpha: 1)), antialiasing = Antialiasing.multisample4X, isToneMappingEnabled = true
    }
    public struct CameraOutput {
        public struct Descriptor { fileprivate let color: any MTLTexture; public static func singleProjection(colorTexture t: any MTLTexture) -> Self { Self(color: t) } }
        public var colorTextures: [any MTLTexture]
        public init(_ d: Descriptor) throws { colorTextures = [d.color] }
    }
    private let stage = Scene()
    private lazy var glass = SceneGlass(stage, frame: .zero)
    public init() throws {}
    public var entities: EntityCollection { get { EntityCollection(scene: stage) } set {} }
    /// Who looks, if several could
    public weak var activeCamera: Entity? { didSet { glass.painter.chosen = activeCamera; stage.isStale = true } }
    public var cameraSettings = CameraSettings()
    public func update(_ t: TimeInterval) throws { stage.step(t) }
    public func updateAndRender(deltaTime t: TimeInterval, cameraOutput o: CameraOutput, whenScheduled: ((RealityRenderer) -> Void)? = nil, onComplete f: ((RealityRenderer) -> Void)? = nil) throws {
        try update(t)
        let to = o.colorTextures[0], (w, h) = (to.width, to.height)
        guard [.rgba8Unorm, .rgba8Unorm_srgb, .bgra8Unorm, .bgra8Unorm_srgb].contains(to.pixelFormat) else { unready("a scene of RealityKit drawn into a texture of this kind (MTLPixelFormat \(to.pixelFormat.rawValue))") }
        var px = [UInt8](repeating: 0, count: 4 * w * h)
        let back = cameraSettings.colorBackground.color
        if back == nil { to.getBytes(&px, bytesPerRow: 4 * w, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0) }
        let k = UIScreen.main.scale
        glass.frame = CGRect(x: 0, y: 0, width: CGFloat(w) / k, height: CGFloat(h) / k)
        let isTurned = to.pixelFormat == .bgra8Unorm || to.pixelFormat == .bgra8Unorm_srgb, room = CGRect(x: 0, y: 0, width: w, height: h)
        px.withUnsafeMutableBytes { b in
            let order = isTurned ? CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
            guard let c = CGContext(data: b.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 4 * w, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: order) else { return }
            if let back { c.setFillColor(back); c.fill(room) }
            if let i = glass.picture().cgImage { c.draw(i, in: room) }
        }
        to.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: px, bytesPerRow: 4 * w)
        whenScheduled?(self)
        if let f { DispatchQueue.main.async { f(self) } }
    }
}
