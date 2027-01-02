@_exported import AVFoundation
@_exported import CoreVideo
@_exported import Foundation
@_exported import SceneKit
@_exported import SpriteKit
@_exported import UIKit
@_exported import simd

// Things that seem to stand in the room before the camera. A simulator can't: every configuration says that it isn't supported, and a session that is run fails, as on Apple's. Anchors, queries and results can be made.

public let ARErrorDomain = "com.apple.arkit.error"
public struct ARError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { ARErrorDomain }
    @_foreign("ARErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = ARError; case unsupportedConfiguration = 100, sensorUnavailable, sensorFailed, cameraUnauthorized, microphoneUnauthorized, locationUnauthorized, highResolutionFrameCaptureInProgress, highResolutionFrameCaptureFailed, worldTrackingFailed = 200, geoTrackingNotAvailableAtLocation, geoTrackingFailed, invalidReferenceImage = 300, invalidReferenceObject, invalidWorldMap, invalidConfiguration, invalidCollaborationData, insufficientFeatures = 400, objectMergeFailed, fileIOFailed = 500, requestFailed = 501 }
}

// MARK: What a session would follow

open class ARConfiguration: NSObject, NSCopying, @unchecked Sendable {
    @_foreign("ARWorldAlignment") public enum WorldAlignment: Int, Sendable { case gravity, gravityAndHeading, camera }
    public struct FrameSemantics: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let personSegmentation = Self(rawValue: 1), personSegmentationWithDepth = Self(rawValue: 3), bodyDetection = Self(rawValue: 4), sceneDepth = Self(rawValue: 8), smoothedSceneDepth = Self(rawValue: 16) }
    public struct SceneReconstruction: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let mesh = Self(rawValue: 1), meshWithClassification = Self(rawValue: 3) }
    open class VideoFormat: NSObject, @unchecked Sendable { public let imageResolution = CGSize.zero, framesPerSecond = 0; override init() {} }
    public required override init() {}
    open class var isSupported: Bool { false }
    open class var supportedVideoFormats: [VideoFormat] { [] }
    open class func supportsFrameSemantics(_ f: FrameSemantics) -> Bool { false }
    open var videoFormat = VideoFormat(), worldAlignment = WorldAlignment.gravity, isLightEstimationEnabled = true, providesAudioData = false, frameSemantics: FrameSemantics = []
    open func copy(with z: NSZone? = nil) -> Any { self }
}
open class ARWorldTrackingConfiguration: ARConfiguration, @unchecked Sendable {
    public struct PlaneDetection: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let horizontal = Self(rawValue: 1), vertical = Self(rawValue: 2) }
    @_foreign("AREnvironmentTexturing") public enum EnvironmentTexturing: Int, Sendable { case none, manual, automatic }
    open var environmentTexturing = EnvironmentTexturing.none, wantsHDREnvironmentTextures = true, isAutoFocusEnabled = true, planeDetection: PlaneDetection = [], initialWorldMap: ARWorldMap?, detectionImages: Set<ARReferenceImage>!, automaticImageScaleEstimationEnabled = false, maximumNumberOfTrackedImages = 0, detectionObjects: Set<ARReferenceObject> = [], isCollaborationEnabled = false, userFaceTrackingEnabled = false, appClipCodeTrackingEnabled = false, sceneReconstruction: SceneReconstruction = []
    open class var supportsUserFaceTracking: Bool { false }
    open class var supportsAppClipCodeTracking: Bool { false }
    open class func supportsSceneReconstruction(_ s: SceneReconstruction) -> Bool { false }
}
open class AROrientationTrackingConfiguration: ARConfiguration, @unchecked Sendable { open var isAutoFocusEnabled = true }
open class ARFaceTrackingConfiguration: ARConfiguration, @unchecked Sendable { open class var supportedNumberOfTrackedFaces: Int { 0 }; open class var supportsWorldTracking: Bool { false }; open var maximumNumberOfTrackedFaces = 1, isWorldTrackingEnabled = false }
open class ARImageTrackingConfiguration: ARConfiguration, @unchecked Sendable { open var isAutoFocusEnabled = true, trackingImages: Set<ARReferenceImage> = [], maximumNumberOfTrackedImages = 1 }
open class ARObjectScanningConfiguration: ARConfiguration, @unchecked Sendable { open var isAutoFocusEnabled = true, planeDetection: ARWorldTrackingConfiguration.PlaneDetection = [] }
open class ARBodyTrackingConfiguration: ARConfiguration, @unchecked Sendable { open var isAutoFocusEnabled = true, planeDetection: ARWorldTrackingConfiguration.PlaneDetection = [], automaticSkeletonScaleEstimationEnabled = false }
open class ARGeoTrackingConfiguration: ARConfiguration, @unchecked Sendable { open var planeDetection: ARWorldTrackingConfiguration.PlaneDetection = []; open class func checkAvailability(completionHandler f: @escaping (Bool, (any Error)?) -> Void) { f(false, ARError(.unsupportedConfiguration)) } }
open class ARPositionalTrackingConfiguration: ARConfiguration, @unchecked Sendable { open var planeDetection: ARWorldTrackingConfiguration.PlaneDetection = [] }
open class ARReferenceImage: NSObject, @unchecked Sendable {
    open var name: String?
    public let physicalSize: CGSize, resourceGroupName: String? = nil
    public init(_ i: CGImage, orientation o: CGImagePropertyOrientation, physicalWidth w: CGFloat) { physicalSize = CGSize(width: w, height: w * CGFloat(i.height) / CGFloat(max(1, i.width))) }
    public init(_ b: CVPixelBuffer, orientation o: CGImagePropertyOrientation, physicalWidth w: CGFloat) { physicalSize = CGSize(width: w, height: w * CGFloat(CVPixelBufferGetHeight(b)) / CGFloat(max(1, CVPixelBufferGetWidth(b)))) }
    open class func referenceImages(inGroupNamed n: String, bundle b: Bundle?) -> Set<ARReferenceImage>? { _noted("pictures to look for in the room, which nobody does"); return [] }
    open func validate(completionHandler f: @escaping ((any Error)?) -> Void) { f(nil) }
}
open class ARReferenceObject: NSObject, @unchecked Sendable { open var name: String?; public init(archiveURL u: URL) throws { throw ARError(.invalidReferenceObject) }; open class func referenceObjects(inGroupNamed n: String, bundle b: Bundle?) -> Set<ARReferenceObject>? { [] } }
open class ARWorldMap: NSObject, NSSecureCoding, @unchecked Sendable { open var anchors: [ARAnchor] = []; override init() {}; public static var supportsSecureCoding: Bool { true }; open func encode(with c: NSCoder) {}; public required init?(coder c: NSCoder) { return nil } }

// MARK: What stands in the room

public protocol ARAnchorCopying: NSCopying { init(anchor: ARAnchor) }
public protocol ARTrackable: NSObjectProtocol { var isTracked: Bool { get } }
open class ARAnchor: NSObject, ARAnchorCopying, NSSecureCoding, @unchecked Sendable {
    public let identifier: UUID, name: String?, sessionIdentifier: UUID? = nil, transform: simd_float4x4
    public init(transform t: simd_float4x4) { (identifier, name, transform) = (UUID(), nil, t) }
    public init(name n: String, transform t: simd_float4x4) { (identifier, name, transform) = (UUID(), n, t) }
    public required init(anchor a: ARAnchor) { (identifier, name, transform) = (a.identifier, a.name, a.transform) }
    open func copy(with z: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(identifier.uuidString, forKey: "identifier"); c.encode(name, forKey: "name"); c.encode([transform.columns.0, transform.columns.1, transform.columns.2, transform.columns.3].flatMap { [Double($0.x), Double($0.y), Double($0.z), Double($0.w)] }, forKey: "transform") }
    public required init?(coder c: NSCoder) {
        guard let i = (c.decodeObject(forKey: "identifier") as? String).flatMap(UUID.init(uuidString:)), let n = c.decodeObject(forKey: "transform") as? [Double], n.count == 16 else { return nil }
        let f = n.map(Float.init)
        (identifier, name, transform) = (i, c.decodeObject(forKey: "name") as? String, simd_float4x4(SIMD4(f[0], f[1], f[2], f[3]), SIMD4(f[4], f[5], f[6], f[7]), SIMD4(f[8], f[9], f[10], f[11]), SIMD4(f[12], f[13], f[14], f[15])))
    }
}
open class ARPlaneExtent: NSObject, @unchecked Sendable { public let rotationOnYAxis: Float = 0, width: Float = 0, height: Float = 0; override init() {} }
open class ARPlaneGeometry: NSObject, @unchecked Sendable { public let vertices: [simd_float3] = [], textureCoordinates: [simd_float2] = [], triangleCount = 0, triangleIndices: [Int16] = [], boundaryVertices: [simd_float3] = []; override init() {} }
open class ARPlaneAnchor: ARAnchor, @unchecked Sendable {
    @_foreign("ARPlaneAnchorAlignment") public enum Alignment: Int, Sendable { case horizontal, vertical }
    public enum Classification: Sendable { public enum Status: Int, Sendable { case notAvailable, undetermined, unknown }; case none(Status), wall, floor, ceiling, table, seat, window, door }
    open class var isClassificationSupported: Bool { false }
    public let alignment = Alignment.horizontal, center = simd_float3(), extent = simd_float3(), planeExtent = ARPlaneExtent(), geometry = ARPlaneGeometry(), classification = Classification.none(.notAvailable)
}
open class ARImageAnchor: ARAnchor, ARTrackable, @unchecked Sendable { open var referenceImage: ARReferenceImage { unready("a picture found in the room") }; public let estimatedScaleFactor: CGFloat = 1, isTracked = false }
open class ARObjectAnchor: ARAnchor, @unchecked Sendable { open var referenceObject: ARReferenceObject { unready("a thing found in the room") } }
open class AREnvironmentProbeAnchor: ARAnchor, @unchecked Sendable { public let environmentTexture: (any MTLTexture)? = nil, extent: simd_float3; public init(transform t: simd_float4x4, extent e: simd_float3) { extent = e; super.init(transform: t) }; public init(name n: String, transform t: simd_float4x4, extent e: simd_float3) { extent = e; super.init(name: n, transform: t) }; public required init(anchor a: ARAnchor) { extent = (a as? AREnvironmentProbeAnchor)?.extent ?? simd_float3(); super.init(anchor: a) }; public required init?(coder c: NSCoder) { return nil } }
open class ARParticipantAnchor: ARAnchor, @unchecked Sendable {}
open class ARMeshAnchor: ARAnchor, @unchecked Sendable {}
open class ARBodyAnchor: ARAnchor, ARTrackable, @unchecked Sendable { public let estimatedScaleFactor: CGFloat = 1, isTracked = false }
open class ARGeoAnchor: ARAnchor, ARTrackable, @unchecked Sendable { public let isTracked = false }
open class ARFaceGeometry: NSObject, @unchecked Sendable { public let vertices: [simd_float3] = [], textureCoordinates: [simd_float2] = [], triangleCount = 0, triangleIndices: [Int16] = []; public init?(blendShapes b: [ARFaceAnchor.BlendShapeLocation: NSNumber]) { return nil } }
open class ARFaceAnchor: ARAnchor, ARTrackable, @unchecked Sendable {
    public struct BlendShapeLocation: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let browDownLeft = Self(rawValue: "browDown_L"), browDownRight = Self(rawValue: "browDown_R"), browInnerUp = Self(rawValue: "browInnerUp"), browOuterUpLeft = Self(rawValue: "browOuterUp_L"), browOuterUpRight = Self(rawValue: "browOuterUp_R"), cheekPuff = Self(rawValue: "cheekPuff"), cheekSquintLeft = Self(rawValue: "cheekSquint_L"), cheekSquintRight = Self(rawValue: "cheekSquint_R"), eyeBlinkLeft = Self(rawValue: "eyeBlink_L"), eyeBlinkRight = Self(rawValue: "eyeBlink_R"), eyeLookDownLeft = Self(rawValue: "eyeLookDown_L"), eyeLookDownRight = Self(rawValue: "eyeLookDown_R"), eyeLookInLeft = Self(rawValue: "eyeLookIn_L"), eyeLookInRight = Self(rawValue: "eyeLookIn_R"), eyeLookOutLeft = Self(rawValue: "eyeLookOut_L"), eyeLookOutRight = Self(rawValue: "eyeLookOut_R"), eyeLookUpLeft = Self(rawValue: "eyeLookUp_L"), eyeLookUpRight = Self(rawValue: "eyeLookUp_R"), eyeSquintLeft = Self(rawValue: "eyeSquint_L"), eyeSquintRight = Self(rawValue: "eyeSquint_R"), eyeWideLeft = Self(rawValue: "eyeWide_L"), eyeWideRight = Self(rawValue: "eyeWide_R"), jawForward = Self(rawValue: "jawForward"), jawLeft = Self(rawValue: "jawLeft"), jawOpen = Self(rawValue: "jawOpen"), jawRight = Self(rawValue: "jawRight"), mouthClose = Self(rawValue: "mouthClose"), mouthFunnel = Self(rawValue: "mouthFunnel"), mouthLeft = Self(rawValue: "mouthLeft"), mouthPucker = Self(rawValue: "mouthPucker"), mouthRight = Self(rawValue: "mouthRight"), mouthSmileLeft = Self(rawValue: "mouthSmile_L"), mouthSmileRight = Self(rawValue: "mouthSmile_R"), mouthFrownLeft = Self(rawValue: "mouthFrown_L"), mouthFrownRight = Self(rawValue: "mouthFrown_R"), tongueOut = Self(rawValue: "tongueOut")
    }
    public let blendShapes: [BlendShapeLocation: NSNumber] = [:], leftEyeTransform = matrix_identity_float4x4, rightEyeTransform = matrix_identity_float4x4, lookAtPoint = simd_float3(), isTracked = false
    open var geometry: ARFaceGeometry { unready("a face before the camera") }
}

// MARK: The camera

open class ARCamera: NSObject, @unchecked Sendable {
    public enum TrackingState: Equatable, Sendable { public enum Reason: Sendable { case initializing, excessiveMotion, insufficientFeatures, relocalizing }; case notAvailable, limited(Reason), normal }
    public let transform = matrix_identity_float4x4, eulerAngles = simd_float3(), trackingState = TrackingState.notAvailable, intrinsics = matrix_identity_float3x3, imageResolution = CGSize.zero, exposureDuration: TimeInterval = 0, exposureOffset: Float = 0, projectionMatrix = matrix_identity_float4x4
    override init() {}
}
open class ARLightEstimate: NSObject, @unchecked Sendable { public let ambientIntensity: CGFloat = 1000, ambientColorTemperature: CGFloat = 6500; override init() {} }
open class ARPointCloud: NSObject, @unchecked Sendable { public let points: [simd_float3] = [], identifiers: [UInt64] = []; override init() {} }
open class ARFrame: NSObject, @unchecked Sendable {
    @_foreign("ARWorldMappingStatus") public enum WorldMappingStatus: Int, Sendable { case notAvailable, limited, extending, mapped }
    override init() {}
    public let timestamp: TimeInterval = 0, camera = ARCamera(), anchors: [ARAnchor] = [], lightEstimate: ARLightEstimate? = nil, rawFeaturePoints: ARPointCloud? = nil, worldMappingStatus = WorldMappingStatus.notAvailable
    open var capturedImage: CVPixelBuffer { unready("the camera's picture") }
    open func raycastQuery(from p: CGPoint, allowing t: ARRaycastQuery.Target, alignment a: ARRaycastQuery.TargetAlignment) -> ARRaycastQuery { ARRaycastQuery(origin: simd_float3(), direction: simd_float3(0, 0, -1), allowing: t, alignment: a) }
    open func displayTransform(for o: UIInterfaceOrientation, viewportSize s: CGSize) -> CGAffineTransform { .identity }
}
open class ARRaycastQuery: NSObject, @unchecked Sendable {
    @_foreign("ARRaycastTarget") public enum Target: Int, Sendable { case existingPlaneGeometry, existingPlaneInfinite, estimatedPlane }
    @_foreign("ARRaycastTargetAlignment") public enum TargetAlignment: Int, Sendable { case horizontal, vertical, any }
    public let origin: simd_float3, direction: simd_float3, target: Target, targetAlignment: TargetAlignment
    public init(origin o: simd_float3, direction d: simd_float3, allowing t: Target, alignment a: TargetAlignment) { (origin, direction, target, targetAlignment) = (o, d, t, a) }
}
open class ARRaycastResult: NSObject, @unchecked Sendable { public let worldTransform = matrix_identity_float4x4, target = ARRaycastQuery.Target.estimatedPlane, targetAlignment = ARRaycastQuery.TargetAlignment.any, anchor: ARAnchor? = nil; override init() {} }
open class ARTrackedRaycast: NSObject, @unchecked Sendable { override init() {}; open func stopTracking() {} }
open class ARHitTestResult: NSObject, @unchecked Sendable { public struct ResultType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let featurePoint = Self(rawValue: 1), estimatedHorizontalPlane = Self(rawValue: 2), estimatedVerticalPlane = Self(rawValue: 4), existingPlane = Self(rawValue: 8), existingPlaneUsingExtent = Self(rawValue: 16), existingPlaneUsingGeometry = Self(rawValue: 32) }; public let type: ResultType = [], distance: CGFloat = 0, localTransform = matrix_identity_float4x4, worldTransform = matrix_identity_float4x4, anchor: ARAnchor? = nil; override init() {} }

// MARK: The session

@objc public protocol ARSessionObserver: NSObjectProtocol {
    @objc optional func session(_ s: ARSession, didFailWithError e: any Error)
    @objc optional func session(_ s: ARSession, cameraDidChangeTrackingState c: ARCamera)
    @objc optional func sessionWasInterrupted(_ s: ARSession)
    @objc optional func sessionInterruptionEnded(_ s: ARSession)
    @objc optional func sessionShouldAttemptRelocalization(_ s: ARSession) -> Bool
    @objc optional func session(_ s: ARSession, didOutputAudioSampleBuffer b: CMSampleBuffer)
}
@objc public protocol ARSessionDelegate: ARSessionObserver {
    @objc optional func session(_ s: ARSession, didUpdate f: ARFrame)
    @objc optional func session(_ s: ARSession, didAdd a: [ARAnchor])
    @objc optional func session(_ s: ARSession, didUpdate a: [ARAnchor])
    @objc optional func session(_ s: ARSession, didRemove a: [ARAnchor])
}
@objc public protocol ARSessionProviding: NSObjectProtocol { var session: ARSession { get } }
open class ARSession: NSObject, @unchecked Sendable {
    public struct RunOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let resetTracking = Self(rawValue: 1), removeExistingAnchors = Self(rawValue: 2), stopTrackedRaycasts = Self(rawValue: 4), resetSceneReconstruction = Self(rawValue: 8) }
    public override init() {}
    public let identifier = UUID()
    open weak var delegate: (any ARSessionDelegate)?
    weak var view: (any ARSessionObserver)?
    open var delegateQueue: DispatchQueue?
    open var currentFrame: ARFrame? { nil }
    open private(set) var configuration: ARConfiguration?
    open func run(_ c: ARConfiguration, options o: RunOptions = []) {
        configuration = c
        let e = ARError(_nsError: NSError(domain: ARErrorDomain, code: ARError.Code.unsupportedConfiguration.rawValue, userInfo: [NSLocalizedDescriptionKey: "Unsupported configuration.", NSLocalizedFailureReasonErrorKey: "The provided configuration is not supported on this device."]))
        (delegateQueue ?? .main).async { [weak self] in guard let self else { return }; self.delegate?.session?(self, didFailWithError: e); self.view?.session?(self, didFailWithError: e) }
    }
    open func pause() {}
    open func add(anchor a: ARAnchor) {}
    open func remove(anchor a: ARAnchor) {}
    open func setWorldOrigin(relativeTransform t: simd_float4x4) {}
    open func raycast(_ q: ARRaycastQuery) -> [ARRaycastResult] { [] }
    open func trackedRaycast(_ q: ARRaycastQuery, updateHandler f: @escaping ([ARRaycastResult]) -> Void) -> ARTrackedRaycast? { nil }
    open func getCurrentWorldMap(completionHandler f: @escaping (ARWorldMap?, (any Error)?) -> Void) { DispatchQueue.main.async { f(nil, ARError(.requestFailed)) } }
    open func currentWorldMap() async throws -> ARWorldMap { throw ARError(.requestFailed) }
}

// MARK: Views

@objc public protocol ARSCNViewDelegate: SCNSceneRendererDelegate, ARSessionObserver {
    @objc optional func renderer(_ r: any SCNSceneRenderer, nodeFor a: ARAnchor) -> SCNNode?
    @objc optional func renderer(_ r: any SCNSceneRenderer, didAdd n: SCNNode, for a: ARAnchor)
    @objc optional func renderer(_ r: any SCNSceneRenderer, willUpdate n: SCNNode, for a: ARAnchor)
    @objc optional func renderer(_ r: any SCNSceneRenderer, didUpdate n: SCNNode, for a: ARAnchor)
    @objc optional func renderer(_ r: any SCNSceneRenderer, didRemove n: SCNNode, for a: ARAnchor)
}
/// Without a camera its scene stands on black.
open class ARSCNView: SCNView, ARSessionProviding {
    public override init(frame: CGRect, options: [String: Any]? = nil) { super.init(frame: frame, options: options); begins() }
    public required init?(coder c: NSCoder) { super.init(coder: c); begins() }
    private func begins() { backgroundColor = .black; if super.scene == nil { super.scene = SCNScene() } }
    /// Never nothing, as its superclass's may be
    @_nonoverride open var scene: SCNScene { get { super.scene ?? SCNScene() } set { super.scene = newValue } }
    open override var delegate: (any SCNSceneRendererDelegate)? { didSet { session.view = delegate as? any ARSCNViewDelegate } }
    open var session = ARSession(), automaticallyUpdatesLighting = true, rendersCameraGrain = true, rendersMotionBlur = false
    open func anchor(for n: SCNNode) -> ARAnchor? { nil }
    open func node(for a: ARAnchor) -> SCNNode? { nil }
    open func hitTest(_ p: CGPoint, types t: ARHitTestResult.ResultType) -> [ARHitTestResult] { [] }
    open func raycastQuery(from p: CGPoint, allowing t: ARRaycastQuery.Target, alignment a: ARRaycastQuery.TargetAlignment) -> ARRaycastQuery? { nil }
    open func unprojectPoint(_ p: CGPoint, ontoPlane t: simd_float4x4) -> simd_float3? { nil }
}
@objc public protocol ARSKViewDelegate: SKViewDelegate, ARSessionObserver {
    @objc optional func view(_ v: ARSKView, nodeFor a: ARAnchor) -> SKNode?
    @objc optional func view(_ v: ARSKView, didAdd n: SKNode, for a: ARAnchor)
    @objc optional func view(_ v: ARSKView, didUpdate n: SKNode, for a: ARAnchor)
    @objc optional func view(_ v: ARSKView, didRemove n: SKNode, for a: ARAnchor)
}
open class ARSKView: SKView, ARSessionProviding {
    open override var delegate: (any SKViewDelegate)? { didSet { session.view = delegate as? any ARSKViewDelegate } }
    open var session = ARSession()
    open func anchor(for n: SKNode) -> ARAnchor? { nil }
    open func node(for a: ARAnchor) -> SKNode? { nil }
    open func hitTest(_ p: CGPoint, types t: ARHitTestResult.ResultType) -> [ARHitTestResult] { [] }
}
@MainActor @objc public protocol ARCoachingOverlayViewDelegate: NSObjectProtocol {
    @objc optional func coachingOverlayViewWillActivate(_ v: ARCoachingOverlayView)
    @objc optional func coachingOverlayViewDidDeactivate(_ v: ARCoachingOverlayView)
    @objc optional func coachingOverlayViewDidRequestSessionReset(_ v: ARCoachingOverlayView)
}
/// It tells how to move the phone, and there is nobody to move: it isn't shown
open class ARCoachingOverlayView: UIView {
    @_foreign("ARCoachingGoal") public enum Goal: Int, Sendable { case tracking, horizontalPlane, verticalPlane, anyPlane, geoTracking }
    open weak var delegate: (any ARCoachingOverlayViewDelegate)?
    open weak var sessionProvider: (any ARSessionProviding)?
    open weak var session: ARSession?
    open var goal = Goal.tracking, activatesAutomatically = true
    open private(set) var isActive = false
    open func setActive(_ a: Bool, animated: Bool) { guard a != isActive else { return }; if a { delegate?.coachingOverlayViewWillActivate?(self) }; isActive = a; if !a { delegate?.coachingOverlayViewDidDeactivate?(self) } }
}
