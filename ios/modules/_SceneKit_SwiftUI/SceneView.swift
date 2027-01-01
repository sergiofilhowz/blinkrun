// What SwiftUI has for SceneKit: a view that shows a scene

import SceneKit
import SwiftUI

public struct SceneView: View {
    public struct Options: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let allowsCameraControl = Self(rawValue: 1), rendersContinuously = Self(rawValue: 2), temporalAntialiasingEnabled = Self(rawValue: 4), jitteringEnabled = Self(rawValue: 8), autoenablesDefaultLighting = Self(rawValue: 16)
    }
    private let inner: Inner
    public init(scene: SCNScene? = nil, pointOfView: SCNNode? = nil, options: Options = [], preferredFramesPerSecond: Int = 60, antialiasingMode: SCNAntialiasingMode = .multisampling4X, delegate: (any SCNSceneRendererDelegate)? = nil, technique: SCNTechnique? = nil) {
        inner = Inner(scene: scene, eye: pointOfView, options: options, frames: preferredFramesPerSecond, edges: antialiasingMode, delegate: delegate, technique: technique)
    }
    public var body: some View { inner }

    private struct Inner: UIViewRepresentable {
        let scene: SCNScene?, eye: SCNNode?, options: Options, frames: Int, edges: SCNAntialiasingMode, delegate: (any SCNSceneRendererDelegate)?, technique: SCNTechnique?
        func makeUIView(context: Context) -> SCNView { SCNView() }
        func updateUIView(_ v: SCNView, context: Context) {
            if v.scene !== scene { v.scene = scene }
            if let eye { v.pointOfView = eye }
            v.delegate = delegate
            if let technique { v.technique = technique }
            (v.allowsCameraControl, v.rendersContinuously, v.autoenablesDefaultLighting) = (options.contains(.allowsCameraControl), options.contains(.rendersContinuously), options.contains(.autoenablesDefaultLighting))
            (v.isTemporalAntialiasingEnabled, v.isJitteringEnabled) = (options.contains(.temporalAntialiasingEnabled), options.contains(.jitteringEnabled))
            (v.preferredFramesPerSecond, v.antialiasingMode) = (frames, edges)
        }
    }
}
