import Metal
import UIKit
@_spi(Modules) import SpriteKit

/// A scene that an app draws itself and whose time it says: what it does goes on, what is drawn needs a command buffer that draws.
@MainActor @preconcurrency open class SKRenderer: NSObject {
    public convenience init(device: any MTLDevice) { self.init() }
    private override init() { super.init() }
    open var scene: SKScene?
    open var ignoresSiblingOrder = false, shouldCullNonVisibleNodes = true
    open var showsDrawCount = false, showsNodeCount = false, showsQuadCount = false, showsPhysics = false, showsFields = false
    /// All that the scene does until then, as a view does it with every picture
    open func update(atTime t: TimeInterval) { scene?._goes(t) }
    open func render(withViewport: CGRect, commandBuffer: any MTLCommandBuffer, renderPassDescriptor: MTLRenderPassDescriptor) { unready("a scene of SpriteKit's drawn by Metal (SKRenderer)") }
    open func render(withViewport: CGRect, renderCommandEncoder: any MTLRenderCommandEncoder, renderPassDescriptor: MTLRenderPassDescriptor, commandQueue: any MTLCommandQueue) { unready("a scene of SpriteKit's drawn by Metal (SKRenderer)") }
}
