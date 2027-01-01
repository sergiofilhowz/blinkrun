// What SwiftUI has for SpriteKit: a scene as a view

import SpriteKit
import SwiftUI

@MainActor @preconcurrency public struct SpriteView: View {
    public struct Options: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let ignoresSiblingOrder = Self(rawValue: 1), shouldCullNonVisibleNodes = Self(rawValue: 2), allowsTransparency = Self(rawValue: 4) }
    public struct DebugOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let showsFPS = Self(rawValue: 1), showsNodeCount = Self(rawValue: 2), showsDrawCount = Self(rawValue: 4), showsQuadCount = Self(rawValue: 8), showsPhysics = Self(rawValue: 16), showsFields = Self(rawValue: 32) }
    private let scene: SKScene, transition: SKTransition?, isPaused: Bool, fps: Int, options: Options, debug: DebugOptions, shouldRender: (TimeInterval) -> Bool
    public init(scene: SKScene, transition: SKTransition? = nil, isPaused: Bool = false, preferredFramesPerSecond: Int = 60, options: Options = [.shouldCullNonVisibleNodes], debugOptions: DebugOptions = [], shouldRender: @escaping (TimeInterval) -> Bool = { _ in true }) {
        (self.scene, self.transition, self.isPaused, fps, self.options, debug, self.shouldRender) = (scene, transition, isPaused, preferredFramesPerSecond, options, debugOptions, shouldRender)
    }
    public init(scene: SKScene, transition: SKTransition? = nil, isPaused: Bool = false, preferredFramesPerSecond: Int = 60, options: Options = [.shouldCullNonVisibleNodes], shouldRender: @escaping (TimeInterval) -> Bool = { _ in true }) {
        self.init(scene: scene, transition: transition, isPaused: isPaused, preferredFramesPerSecond: preferredFramesPerSecond, options: options, debugOptions: [], shouldRender: shouldRender)
    }
    public var body: some View { Stage(own: self) }

    private final class Judge: NSObject, SKViewDelegate { var says: (TimeInterval) -> Bool = { _ in true }; func view(_ view: SKView, shouldRenderAtTime t: TimeInterval) -> Bool { says(t) } }
    private struct Stage: UIViewRepresentable {
        let own: SpriteView
        func makeCoordinator() -> Judge { Judge() }
        func makeUIView(context: Context) -> SKView { let v = SKView(); v.delegate = context.coordinator; return v }
        func updateUIView(_ v: SKView, context: Context) {
            context.coordinator.says = own.shouldRender
            (v.isPaused, v.preferredFramesPerSecond) = (own.isPaused, own.fps)
            (v.ignoresSiblingOrder, v.shouldCullNonVisibleNodes, v.allowsTransparency) = (own.options.contains(.ignoresSiblingOrder), own.options.contains(.shouldCullNonVisibleNodes), own.options.contains(.allowsTransparency))
            (v.showsFPS, v.showsNodeCount, v.showsDrawCount, v.showsQuadCount, v.showsPhysics, v.showsFields) = (own.debug.contains(.showsFPS), own.debug.contains(.showsNodeCount), own.debug.contains(.showsDrawCount), own.debug.contains(.showsQuadCount), own.debug.contains(.showsPhysics), own.debug.contains(.showsFields))
            guard v.scene !== own.scene else { return }
            if v.scene != nil, let t = own.transition { v.presentScene(own.scene, transition: t) } else { v.presentScene(own.scene) }
        }
        static func dismantleUIView(_ v: SKView, coordinator: Judge) { v.presentScene(nil) }
    }
}
