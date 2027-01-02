@_exported import CoreGraphics
@_exported import CoreImage
@_exported import CoreMedia
@_exported import CoreVideo
@_exported import Foundation
import ImageIO
@_exported import simd

// What is seen in a picture. There is no model here that sees: requests and what they would find can be made, set and compared, and a request
// that is carried out says that it can't be. What an app's own model sees is in `_CoreML_Vision`.

public typealias VNConfidence = Float
public typealias VNAspectRatio = Float
public typealias VNDegrees = Float
public typealias VNRequestCompletionHandler = (VNRequest, (any Error)?) -> Void
public let VNErrorDomain = "com.apple.Vision"
public struct VNError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { VNErrorDomain }
    @_foreign("VNErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = VNError; case turiCoreErrorCode = -1, ok, requestCancelled, invalidFormat, operationFailed, outOfBoundsError, invalidOption, ioError, missingOption, notImplemented, internalError, outOfMemory, unknownError, invalidOperation, invalidImage, invalidArgument, invalidModel, unsupportedRevision, dataUnavailable, timeStampNotFound, unsupportedRequest, timeout, unsupportedComputeStage, unsupportedComputeDevice }
}
public struct VNImageOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let properties = Self(rawValue: "VNImageOptionProperties"), cameraIntrinsics = Self(rawValue: "VNImageOptionCameraIntrinsics"), ciContext = Self(rawValue: "VNImageOptionCIContext") }
@_foreign public enum VNImageCropAndScaleOption: UInt, Sendable { case centerCrop, scaleFit, scaleFill, scaleFitRotate90CCW = 0x101, scaleFillRotate90CCW = 0x102 }
@_foreign public enum VNChirality: Int, Sendable { case unknown, left = -1, right = 1 }

// MARK: Places: from 0 to 1, from the lower left corner

public let VNNormalizedIdentityRect = CGRect(x: 0, y: 0, width: 1, height: 1)
public func VNNormalizedRectIsIdentityRect(_ r: CGRect) -> Bool { r == VNNormalizedIdentityRect }
public func VNImagePointForNormalizedPoint(_ p: CGPoint, _ w: Int, _ h: Int) -> CGPoint { CGPoint(x: p.x * CGFloat(w), y: p.y * CGFloat(h)) }
public func VNImageRectForNormalizedRect(_ r: CGRect, _ w: Int, _ h: Int) -> CGRect { CGRect(x: r.minX * CGFloat(w), y: r.minY * CGFloat(h), width: r.width * CGFloat(w), height: r.height * CGFloat(h)) }
public func VNNormalizedPointForImagePoint(_ p: CGPoint, _ w: Int, _ h: Int) -> CGPoint { CGPoint(x: p.x / CGFloat(w), y: p.y / CGFloat(h)) }
public func VNNormalizedRectForImageRect(_ r: CGRect, _ w: Int, _ h: Int) -> CGRect { CGRect(x: r.minX / CGFloat(w), y: r.minY / CGFloat(h), width: r.width / CGFloat(w), height: r.height / CGFloat(h)) }
public func VNImagePointForNormalizedPointUsingRegionOfInterest(_ p: CGPoint, _ w: Int, _ h: Int, _ r: CGRect) -> CGPoint { VNImagePointForNormalizedPoint(CGPoint(x: r.minX + p.x * r.width, y: r.minY + p.y * r.height), w, h) }
public func VNImageRectForNormalizedRectUsingRegionOfInterest(_ b: CGRect, _ w: Int, _ h: Int, _ r: CGRect) -> CGRect { VNImageRectForNormalizedRect(CGRect(x: r.minX + b.minX * r.width, y: r.minY + b.minY * r.height, width: b.width * r.width, height: b.height * r.height), w, h) }
open class VNPoint: NSObject, @unchecked Sendable {
    public let x: Double, y: Double
    public init(x: Double, y: Double) { (self.x, self.y) = (x, y) }
    public convenience init(location p: CGPoint) { self.init(x: Double(p.x), y: Double(p.y)) }
    open class var zero: VNPoint { VNPoint(x: 0, y: 0) }
    open var location: CGPoint { CGPoint(x: x, y: y) }
    open func distance(_ p: VNPoint) -> Double { hypot(p.x - x, p.y - y) }
    open class func distance(_ a: VNPoint, _ b: VNPoint) -> Double { a.distance(b) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? VNPoint).map { $0.x == x && $0.y == y } ?? false }
    open override var hash: Int { x.hashValue ^ y.hashValue }
}
open class VNDetectedPoint: VNPoint, @unchecked Sendable { public let confidence: VNConfidence; init(x: Double, y: Double, confidence c: VNConfidence) { confidence = c; super.init(x: x, y: y) } }
open class VNRecognizedPoint: VNDetectedPoint, @unchecked Sendable { public let identifier: VNRecognizedPointKey; init(x: Double, y: Double, confidence c: VNConfidence, identifier i: VNRecognizedPointKey) { identifier = i; super.init(x: x, y: y, confidence: c) } }
public struct VNRecognizedPointKey: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
public struct VNRecognizedPointGroupKey: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }

// MARK: What was found

open class VNObservation: NSObject, NSCopying, @unchecked Sendable {
    public let uuid = UUID()
    open public(set) var confidence: VNConfidence = 1
    open fileprivate(set) var timeRange = CMTimeRange.zero
    public override init() { super.init() }
    open func copy(with z: NSZone? = nil) -> Any { self }
}
open class VNDetectedObjectObservation: VNObservation, @unchecked Sendable { public let boundingBox: CGRect; open var globalSegmentationMask: VNPixelBufferObservation? { nil }; public init(boundingBox b: CGRect) { boundingBox = b; super.init() }; public convenience init(requestRevision r: Int, boundingBox b: CGRect) { self.init(boundingBox: b) } }
open class VNFaceObservation: VNDetectedObjectObservation, @unchecked Sendable {
    public let roll: NSNumber?, yaw: NSNumber?, pitch: NSNumber?
    open var landmarks: VNFaceLandmarks2D? { nil }
    open var faceCaptureQuality: Float? { nil }
    public override init(boundingBox b: CGRect) { (roll, yaw, pitch) = (nil, nil, nil); super.init(boundingBox: b) }
    public init(requestRevision r: Int, boundingBox b: CGRect, roll: NSNumber?, yaw: NSNumber?, pitch: NSNumber? = nil) { (self.roll, self.yaw, self.pitch) = (roll, yaw, pitch); super.init(boundingBox: b) }
}
open class VNFaceLandmarkRegion: NSObject, @unchecked Sendable { public let pointCount = 0; override init() {} }
open class VNFaceLandmarkRegion2D: VNFaceLandmarkRegion, @unchecked Sendable { open var normalizedPoints: [CGPoint] { [] }; open func pointsInImage(imageSize s: CGSize) -> [CGPoint] { normalizedPoints.map { CGPoint(x: $0.x * s.width, y: $0.y * s.height) } } }
open class VNFaceLandmarks2D: NSObject, @unchecked Sendable { public let confidence: VNConfidence = 0, allPoints: VNFaceLandmarkRegion2D? = nil, faceContour: VNFaceLandmarkRegion2D? = nil, leftEye: VNFaceLandmarkRegion2D? = nil, rightEye: VNFaceLandmarkRegion2D? = nil, leftEyebrow: VNFaceLandmarkRegion2D? = nil, rightEyebrow: VNFaceLandmarkRegion2D? = nil, nose: VNFaceLandmarkRegion2D? = nil, noseCrest: VNFaceLandmarkRegion2D? = nil, medianLine: VNFaceLandmarkRegion2D? = nil, outerLips: VNFaceLandmarkRegion2D? = nil, innerLips: VNFaceLandmarkRegion2D? = nil, leftPupil: VNFaceLandmarkRegion2D? = nil, rightPupil: VNFaceLandmarkRegion2D? = nil; override init() {} }
open class VNClassificationObservation: VNObservation, @unchecked Sendable { public let identifier: String; @_spi(Modules) public init(_ s: String, _ c: Float) { identifier = s; super.init(); confidence = c }; open var hasPrecisionRecallCurve: Bool { false }; open func hasMinimumPrecision(_ p: Float, forRecall r: Float) -> Bool { false }; open func hasMinimumRecall(_ r: Float, forPrecision p: Float) -> Bool { false } }
open class VNRecognizedObjectObservation: VNDetectedObjectObservation, @unchecked Sendable { public let labels: [VNClassificationObservation]; @_spi(Modules) public init(_ b: CGRect, _ all: [VNClassificationObservation], _ c: Float) { labels = all; super.init(boundingBox: b); confidence = c } }
open class VNFeaturePrintObservation: VNObservation, @unchecked Sendable { open var elementCount: Int { 0 }; open var data: Data { Data() }; open func computeDistance(_ d: UnsafeMutablePointer<Float>, to o: VNFeaturePrintObservation) throws { throw VNError(.invalidOperation) } }
open class VNPixelBufferObservation: VNObservation, @unchecked Sendable { private let own: CVPixelBuffer?; public let featureName: String?; @_spi(Modules) public init(_ b: CVPixelBuffer?, _ name: String?) { (own, featureName) = (b, name) }; open var pixelBuffer: CVPixelBuffer { own ?? { unready("a mask that Vision makes") }() } }
open class VNInstanceMaskObservation: VNObservation, @unchecked Sendable { open var allInstances: IndexSet { IndexSet() }; open var instanceMask: CVPixelBuffer { unready("a mask that Vision makes") }; open func generateMaskedImage(ofInstances i: IndexSet, from h: VNImageRequestHandler, croppedToInstancesExtent c: Bool) throws -> CVPixelBuffer { unready("a mask that Vision makes") }; open func generateScaledMaskForImage(forInstances i: IndexSet, from h: VNImageRequestHandler) throws -> CVPixelBuffer { unready("a mask that Vision makes") } }
open class VNSaliencyImageObservation: VNPixelBufferObservation, @unchecked Sendable { open var salientObjects: [VNRectangleObservation]? { nil } }
open class VNRectangleObservation: VNDetectedObjectObservation, @unchecked Sendable {
    public let topLeft: CGPoint, topRight: CGPoint, bottomLeft: CGPoint, bottomRight: CGPoint
    public init(requestRevision r: Int, topLeft a: CGPoint, topRight b: CGPoint, bottomRight d: CGPoint, bottomLeft c: CGPoint) {
        (topLeft, topRight, bottomLeft, bottomRight) = (a, b, c, d)
        let x = [a.x, b.x, c.x, d.x], y = [a.y, b.y, c.y, d.y]
        super.init(boundingBox: CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!))
    }
    public override init(boundingBox b: CGRect) { (topLeft, topRight, bottomLeft, bottomRight) = (CGPoint(x: b.minX, y: b.maxY), CGPoint(x: b.maxX, y: b.maxY), CGPoint(x: b.minX, y: b.minY), CGPoint(x: b.maxX, y: b.minY)); super.init(boundingBox: b) }
}
open class VNTextObservation: VNRectangleObservation, @unchecked Sendable { open var characterBoxes: [VNRectangleObservation]? { nil } }
open class VNRecognizedText: NSObject, NSCopying, @unchecked Sendable { open var string: String { "" }; open var confidence: VNConfidence { 0 }; open func boundingBox(for r: Range<String.Index>) throws -> VNRectangleObservation? { nil }; open func copy(with z: NSZone? = nil) -> Any { self } }
open class VNRecognizedTextObservation: VNRectangleObservation, @unchecked Sendable { open func topCandidates(_ n: Int) -> [VNRecognizedText] { [] } }
open class VNBarcodeObservation: VNRectangleObservation, @unchecked Sendable { open var symbology: VNBarcodeSymbology { .qr }; open var payloadStringValue: String? { nil }; open var payloadData: Data? { nil }; open var barcodeDescriptor: CIBarcodeDescriptor? { nil }; open var isGS1DataCarrier: Bool { false }; open var isColorInverted: Bool { false } }
open class VNHorizonObservation: VNObservation, @unchecked Sendable { open var angle: CGFloat { 0 }; open func transform(forImageWidth w: Int, height h: Int) -> CGAffineTransform { CGAffineTransform(rotationAngle: angle) } }
open class VNImageAestheticsScoresObservation: VNObservation, @unchecked Sendable { open var overallScore: Float { 0 }; open var isUtility: Bool { false } }
open class VNHumanObservation: VNDetectedObjectObservation, @unchecked Sendable { open var upperBodyOnly: Bool { true } }
open class VNContour: NSObject, @unchecked Sendable { open var indexPath: IndexPath { IndexPath() }; open var childContours: [VNContour] { [] }; open var childContourCount: Int { 0 }; open var pointCount: Int { 0 }; open var normalizedPoints: [SIMD2<Float>] { [] }; open var normalizedPath: CGPath { CGMutablePath() }; open var aspectRatio: Float { 1 }; override init() {} }
open class VNContoursObservation: VNObservation, @unchecked Sendable { open var contourCount: Int { 0 }; open var topLevelContourCount: Int { 0 }; open var topLevelContours: [VNContour] { [] }; open var normalizedPath: CGPath { CGMutablePath() }; open func contour(at i: Int) throws -> VNContour { throw VNError(.outOfBoundsError) } }
open class VNRecognizedPointsObservation: VNObservation, @unchecked Sendable { open var availableKeys: [VNRecognizedPointKey] { [] }; open var availableGroupKeys: [VNRecognizedPointGroupKey] { [] }; open func recognizedPoint(forKey k: VNRecognizedPointKey) throws -> VNRecognizedPoint { throw VNError(.invalidArgument) }; open func recognizedPoints(forGroupKey k: VNRecognizedPointGroupKey) throws -> [VNRecognizedPointKey: VNRecognizedPoint] { [:] } }
open class VNHumanBodyPoseObservation: VNRecognizedPointsObservation, @unchecked Sendable {
    public struct JointName: RawRepresentable, Hashable, Sendable { public let rawValue: VNRecognizedPointKey; public init(rawValue: VNRecognizedPointKey) { self.rawValue = rawValue }; public static let nose = Self(rawValue: VNRecognizedPointKey(rawValue: "head_joint")), leftEye = Self(rawValue: VNRecognizedPointKey(rawValue: "left_eye_joint")), rightEye = Self(rawValue: VNRecognizedPointKey(rawValue: "right_eye_joint")), leftEar = Self(rawValue: VNRecognizedPointKey(rawValue: "left_ear_joint")), rightEar = Self(rawValue: VNRecognizedPointKey(rawValue: "right_ear_joint")), leftShoulder = Self(rawValue: VNRecognizedPointKey(rawValue: "left_shoulder_1_joint")), rightShoulder = Self(rawValue: VNRecognizedPointKey(rawValue: "right_shoulder_1_joint")), neck = Self(rawValue: VNRecognizedPointKey(rawValue: "neck_1_joint")), leftElbow = Self(rawValue: VNRecognizedPointKey(rawValue: "left_forearm_joint")), rightElbow = Self(rawValue: VNRecognizedPointKey(rawValue: "right_forearm_joint")), leftWrist = Self(rawValue: VNRecognizedPointKey(rawValue: "left_hand_joint")), rightWrist = Self(rawValue: VNRecognizedPointKey(rawValue: "right_hand_joint")), leftHip = Self(rawValue: VNRecognizedPointKey(rawValue: "left_upLeg_joint")), rightHip = Self(rawValue: VNRecognizedPointKey(rawValue: "right_upLeg_joint")), root = Self(rawValue: VNRecognizedPointKey(rawValue: "root")), leftKnee = Self(rawValue: VNRecognizedPointKey(rawValue: "left_leg_joint")), rightKnee = Self(rawValue: VNRecognizedPointKey(rawValue: "right_leg_joint")), leftAnkle = Self(rawValue: VNRecognizedPointKey(rawValue: "left_foot_joint")), rightAnkle = Self(rawValue: VNRecognizedPointKey(rawValue: "right_foot_joint")) }
    public struct JointsGroupName: RawRepresentable, Hashable, Sendable { public let rawValue: VNRecognizedPointGroupKey; public init(rawValue: VNRecognizedPointGroupKey) { self.rawValue = rawValue }; public static let face = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNBLKFACE")), torso = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNBLKTORSO")), leftArm = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNBLKLARM")), rightArm = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNBLKRARM")), leftLeg = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNBLKLLEG")), rightLeg = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNBLKRLEG")), all = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNIPOAll")) }
    open var availableJointNames: [JointName] { [] }
    open var availableJointsGroupNames: [JointsGroupName] { [] }
    open func recognizedPoint(_ n: JointName) throws -> VNRecognizedPoint { throw VNError(.invalidArgument) }
    open func recognizedPoints(_ n: JointsGroupName) throws -> [JointName: VNRecognizedPoint] { [:] }
}
open class VNHumanHandPoseObservation: VNRecognizedPointsObservation, @unchecked Sendable {
    public struct JointName: RawRepresentable, Hashable, Sendable { public let rawValue: VNRecognizedPointKey; public init(rawValue: VNRecognizedPointKey) { self.rawValue = rawValue }; public static let wrist = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKWRI")), thumbCMC = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKTCMC")), thumbMP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKTMP")), thumbIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKTIP")), thumbTip = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKTTIP")), indexMCP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKIMCP")), indexPIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKIPIP")), indexDIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKIDIP")), indexTip = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKITIP")), middleMCP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKMMCP")), middlePIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKMPIP")), middleDIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKMDIP")), middleTip = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKMTIP")), ringMCP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKRMCP")), ringPIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKRPIP")), ringDIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKRDIP")), ringTip = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKRTIP")), littleMCP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKPMCP")), littlePIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKPPIP")), littleDIP = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKPDIP")), littleTip = Self(rawValue: VNRecognizedPointKey(rawValue: "VNHLKPTIP")) }
    public struct JointsGroupName: RawRepresentable, Hashable, Sendable { public let rawValue: VNRecognizedPointGroupKey; public init(rawValue: VNRecognizedPointGroupKey) { self.rawValue = rawValue }; public static let thumb = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNHLRKT")), indexFinger = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNHLRKI")), middleFinger = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNHLRKM")), ringFinger = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNHLRKR")), littleFinger = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNHLRKP")), all = Self(rawValue: VNRecognizedPointGroupKey(rawValue: "VNIPOAll")) }
    open var availableJointNames: [JointName] { [] }
    open var availableJointsGroupNames: [JointsGroupName] { [] }
    open func recognizedPoint(_ n: JointName) throws -> VNRecognizedPoint { throw VNError(.invalidArgument) }
    open func recognizedPoints(_ n: JointsGroupName) throws -> [JointName: VNRecognizedPoint] { [:] }
    open var chirality: VNChirality { .unknown }
}
public struct VNBarcodeSymbology: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let aztec = Self(rawValue: "VNBarcodeSymbologyAztec"), codabar = Self(rawValue: "VNBarcodeSymbologyCodabar"), code128 = Self(rawValue: "VNBarcodeSymbologyCode128"), code39 = Self(rawValue: "VNBarcodeSymbologyCode39"), code39Checksum = Self(rawValue: "VNBarcodeSymbologyCode39Checksum"), code39FullASCII = Self(rawValue: "VNBarcodeSymbologyCode39FullASCII"), code39FullASCIIChecksum = Self(rawValue: "VNBarcodeSymbologyCode39FullASCIIChecksum"), code93 = Self(rawValue: "VNBarcodeSymbologyCode93"), code93i = Self(rawValue: "VNBarcodeSymbologyCode93i"), dataMatrix = Self(rawValue: "VNBarcodeSymbologyDataMatrix"), ean13 = Self(rawValue: "VNBarcodeSymbologyEAN13"), ean8 = Self(rawValue: "VNBarcodeSymbologyEAN8"), gs1DataBar = Self(rawValue: "VNBarcodeSymbologyGS1DataBar"), gs1DataBarExpanded = Self(rawValue: "VNBarcodeSymbologyGS1DataBarExpanded"), gs1DataBarLimited = Self(rawValue: "VNBarcodeSymbologyGS1DataBarLimited"), i2of5 = Self(rawValue: "VNBarcodeSymbologyI2of5"), i2of5Checksum = Self(rawValue: "VNBarcodeSymbologyI2of5Checksum"), itf14 = Self(rawValue: "VNBarcodeSymbologyITF14"), microPDF417 = Self(rawValue: "VNBarcodeSymbologyMicroPDF417"), microQR = Self(rawValue: "VNBarcodeSymbologyMicroQR"), msiPlessey = Self(rawValue: "VNBarcodeSymbologyMSIPlessey"), pdf417 = Self(rawValue: "VNBarcodeSymbologyPDF417"), qr = Self(rawValue: "VNBarcodeSymbologyQR"), upce = Self(rawValue: "VNBarcodeSymbologyUPCE") }

// MARK: Requests

@objc public protocol VNRequestProgressProviding: NSObjectProtocol { @objc optional var indeterminate: Bool { get } }
open class VNRequest: NSObject, NSCopying, @unchecked Sendable {
    open var preferBackgroundProcessing = false, usesCPUOnly = false, revision = 0
    open fileprivate(set) var completionHandler: VNRequestCompletionHandler?
    fileprivate var _found: [VNObservation]?
    open var results: [VNObservation]? { _found }
    public override init() { super.init(); revision = Self.defaultRevision }
    public init(completionHandler f: VNRequestCompletionHandler?) { completionHandler = f; super.init(); revision = Self.defaultRevision }
    /// Only what is under way is stopped by it, and here nothing ever is.
    open func cancel() {}
    open class var supportedRevisions: IndexSet { IndexSet(integersIn: 1...defaultRevision) }
    open class var defaultRevision: Int { 1 }
    open class var currentRevision: Int { defaultRevision }
    open func copy(with z: NSZone? = nil) -> Any { self }
    /// What it finds, if it can look at a picture at all
    @_spi(Modules) open func found(in p: Shown) throws -> [VNObservation]? { nil }
    /// What it looks for, in words
    fileprivate var seeks: String { "seeing things in a picture" }
    /// Why it can't be done in a simulator either: what of Apple's needs a processor for it says so.
    fileprivate var fails: NSError? { nil }
    fileprivate func perform(_ p: Shown) throws {
        do { if let all = try found(in: p) { _found = all; completionHandler?(self, nil); return } } catch { completionHandler?(self, error); throw error }
        guard let e = fails else { unready("Vision: \(seeks)") }
        // Who waits for the answer hears another thing than who asked.
        completionHandler?(self, NSError(domain: VNErrorDomain, code: VNError.Code.requestCancelled.rawValue, userInfo: [NSLocalizedDescriptionKey: "request \(type(of: self)) was cancelled", "VNRequest": "\(self)"]))
        throw e
    }
}
private func failing(_ domain: String, _ n: Int, _ s: String) -> NSError { NSError(domain: domain, code: n, userInfo: [NSLocalizedDescriptionKey: s]) }
let noContext = failing(VNErrorDomain, VNError.Code.internalError.rawValue, "Could not create inference context"), noEspresso = failing("NSOSStatusErrorDomain", -1, "Failed to create espresso context.")
open class VNImageBasedRequest: VNRequest, @unchecked Sendable { open var regionOfInterest = VNNormalizedIdentityRect }
open class VNTrackingRequest: VNImageBasedRequest, @unchecked Sendable { open var inputObservation: VNDetectedObjectObservation, trackingLevel = VNRequestTrackingLevel.fast, isLastFrame = false; init(_ o: VNDetectedObjectObservation, _ f: VNRequestCompletionHandler?) { inputObservation = o; super.init(completionHandler: f) } }
@_foreign public enum VNRequestTrackingLevel: UInt, Sendable { case accurate, fast }
@_foreign public enum VNRequestTextRecognitionLevel: Int, Sendable { case accurate, fast }
public let VNRecognizeTextRequestRevision1 = 1, VNRecognizeTextRequestRevision2 = 2, VNRecognizeTextRequestRevision3 = 3, VNDetectBarcodesRequestRevision1 = 1, VNDetectBarcodesRequestRevision2 = 2, VNDetectBarcodesRequestRevision3 = 3, VNDetectBarcodesRequestRevision4 = 4, VNDetectFaceRectanglesRequestRevision1 = 1, VNDetectFaceRectanglesRequestRevision2 = 2, VNDetectFaceRectanglesRequestRevision3 = 3
open class VNRecognizeTextRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNRecognizedTextObservation]? { _found as? [VNRecognizedTextObservation] }; fileprivate override var seeks: String { "reading the words in a picture" }; open var recognitionLanguages = ["en_US"], customWords: [String] = [], recognitionLevel = VNRequestTextRecognitionLevel.accurate, usesLanguageCorrection = true, automaticallyDetectsLanguage = false, minimumTextHeight: Float = 0; open func supportedRecognitionLanguages() throws -> [String] { recognitionLevel == .fast ? ["en-US", "fr-FR", "it-IT", "de-DE", "es-ES", "pt-BR"] : ["en-US", "fr-FR", "it-IT", "de-DE", "es-ES", "pt-BR", "zh-Hans", "zh-Hant", "yue-Hans", "yue-Hant", "ko-KR", "ja-JP", "ru-RU", "uk-UA", "th-TH", "vi-VT", "ar-SA", "ars-SA"] }; open class func supportedRecognitionLanguages(for l: VNRequestTextRecognitionLevel, revision r: Int) throws -> [String] { let q = VNRecognizeTextRequest(); q.recognitionLevel = l; return try q.supportedRecognitionLanguages() }; open override class var supportedRevisions: IndexSet { IndexSet(integersIn: 2...3) }; open override class var defaultRevision: Int { 3 } }
open class VNDetectBarcodesRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNBarcodeObservation]? { _found as? [VNBarcodeObservation] }; fileprivate override var seeks: String { "reading barcodes in a picture" }; fileprivate override var fails: NSError? { noContext }; open override class var defaultRevision: Int { 4 }; open var symbologies: [VNBarcodeSymbology] = [.aztec, .codabar, .code128, .code39, .code39Checksum, .code39FullASCII, .code39FullASCIIChecksum, .code93, .code93i, .dataMatrix, .ean13, .ean8, .gs1DataBar, .gs1DataBarExpanded, .gs1DataBarLimited, .i2of5, .i2of5Checksum, .itf14, .microPDF417, .microQR, .msiPlessey, .pdf417, .qr, .upce], coalesceCompositeSymbologies = false; open class var supportedSymbologies: [VNBarcodeSymbology] { VNDetectBarcodesRequest().symbologies }; open func supportedSymbologies() throws -> [VNBarcodeSymbology] { Self.supportedSymbologies } }
open class VNDetectFaceRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNFaceObservation]? { _found as? [VNFaceObservation] }; fileprivate override var seeks: String { "finding faces in a picture" }; fileprivate override var fails: NSError? { noContext }; open override class var defaultRevision: Int { 3 } }
open class VNDetectFaceLandmarksRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNFaceObservation]? { _found as? [VNFaceObservation] }; fileprivate override var seeks: String { "finding the parts of a face" }; fileprivate override var fails: NSError? { noContext }; open override class var defaultRevision: Int { 3 }; open var inputFaceObservations: [VNFaceObservation]? }
open class VNDetectFaceCaptureQualityRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNFaceObservation]? { _found as? [VNFaceObservation] }; fileprivate override var seeks: String { "judging the picture of a face" }; fileprivate override var fails: NSError? { noContext }; open override class var defaultRevision: Int { 3 }; open var inputFaceObservations: [VNFaceObservation]? }
open class VNDetectTextRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNTextObservation]? { _found as? [VNTextObservation] }; fileprivate override var seeks: String { "finding words in a picture" }; open var reportCharacterBoxes = false }
open class VNDetectRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNRectangleObservation]? { _found as? [VNRectangleObservation] }; fileprivate override var seeks: String { "finding rectangles in a picture" }; open var minimumAspectRatio: VNAspectRatio = 0.5, maximumAspectRatio: VNAspectRatio = 1, quadratureTolerance: VNDegrees = 30, minimumSize: Float = 0.2, minimumConfidence: VNConfidence = 0, maximumObservations = 1 }
open class VNDetectDocumentSegmentationRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNRectangleObservation]? { _found as? [VNRectangleObservation] }; fileprivate override var seeks: String { "finding a sheet of paper in a picture" } }
open class VNDetectHorizonRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNHorizonObservation]? { _found as? [VNHorizonObservation] }; fileprivate override var seeks: String { "finding the horizon in a picture" } }
open class VNDetectContoursRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNContoursObservation]? { _found as? [VNContoursObservation] }; fileprivate override var seeks: String { "finding outlines in a picture" }; open var contrastAdjustment: Float = 2, contrastPivot: NSNumber? = 0.5, detectsDarkOnLight = true, maximumImageDimension = 512 }
open class VNClassifyImageRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNClassificationObservation]? { _found as? [VNClassificationObservation] }; fileprivate override var seeks: String { "saying what a picture shows" }; fileprivate override var fails: NSError? { noEspresso }; open override class var defaultRevision: Int { 2 }; open func supportedIdentifiers() throws -> [String] { unready("Vision: the names of what it knows") } }
open class VNGenerateImageFeaturePrintRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNFeaturePrintObservation]? { _found as? [VNFeaturePrintObservation] }; fileprivate override var seeks: String { "comparing pictures by what they show" }; fileprivate override var fails: NSError? { noEspresso }; open var imageCropAndScaleOption = VNImageCropAndScaleOption.scaleFill }
open class VNDetectHumanRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNHumanObservation]? { _found as? [VNHumanObservation] }; fileprivate override var seeks: String { "finding people in a picture" }; fileprivate override var fails: NSError? { noContext }; open override class var defaultRevision: Int { 2 }; open var upperBodyOnly = true }
open class VNDetectHumanBodyPoseRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNHumanBodyPoseObservation]? { _found as? [VNHumanBodyPoseObservation] }; fileprivate override var seeks: String { "finding how somebody stands" }; fileprivate override var fails: NSError? { failing(VNErrorDomain, VNError.Code.internalError.rawValue, "Unable to setup request in VNDetectHumanBodyPoseRequest") }; open class func supportedJointNames(forRevision _: Int) throws -> [VNHumanBodyPoseObservation.JointName] { [.nose, .leftEye, .rightEye, .leftEar, .rightEar, .leftShoulder, .rightShoulder, .neck, .leftElbow, .rightElbow, .leftWrist, .rightWrist, .leftHip, .rightHip, .root, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle] } }
open class VNDetectHumanHandPoseRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNHumanHandPoseObservation]? { _found as? [VNHumanHandPoseObservation] }; fileprivate override var seeks: String { "finding how a hand is held" }; open var maximumHandCount = 2; open class func supportedJointNames(forRevision _: Int) throws -> [VNHumanHandPoseObservation.JointName] { [.wrist, .thumbCMC, .thumbMP, .thumbIP, .thumbTip, .indexMCP, .indexPIP, .indexDIP, .indexTip, .middleMCP, .middlePIP, .middleDIP, .middleTip, .ringMCP, .ringPIP, .ringDIP, .ringTip, .littleMCP, .littlePIP, .littleDIP, .littleTip] } }
public struct VNAnimalIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let cat = Self(rawValue: "Cat"), dog = Self(rawValue: "Dog") }
open class VNRecognizeAnimalsRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNRecognizedObjectObservation]? { _found as? [VNRecognizedObjectObservation] }; fileprivate override var seeks: String { "finding animals in a picture" }; fileprivate override var fails: NSError? { noContext }; open override class var defaultRevision: Int { 2 }; open func supportedIdentifiers() throws -> [VNAnimalIdentifier] { [.cat, .dog] } }
open class VNGenerateAttentionBasedSaliencyImageRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNSaliencyImageObservation]? { _found as? [VNSaliencyImageObservation] }; fileprivate override var seeks: String { "finding what one looks at first" }; fileprivate override var fails: NSError? { noEspresso }; open override class var defaultRevision: Int { 2 } }
open class VNGenerateObjectnessBasedSaliencyImageRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNSaliencyImageObservation]? { _found as? [VNSaliencyImageObservation] }; fileprivate override var seeks: String { "finding what stands out" }; fileprivate override var fails: NSError? { noEspresso }; open override class var defaultRevision: Int { 2 } }
open class VNGenerateForegroundInstanceMaskRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNInstanceMaskObservation]? { _found as? [VNInstanceMaskObservation] }; fileprivate override var seeks: String { "taking things out of a picture" }; fileprivate override var fails: NSError? { noContext } }
open class VNGeneratePersonInstanceMaskRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNInstanceMaskObservation]? { _found as? [VNInstanceMaskObservation] }; fileprivate override var seeks: String { "taking people out of a picture" }; fileprivate override var fails: NSError? { noContext } }
open class VNCalculateImageAestheticsScoresRequest: VNImageBasedRequest, @unchecked Sendable { public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open override var results: [VNImageAestheticsScoresObservation]? { _found as? [VNImageAestheticsScoresObservation] }; fileprivate override var seeks: String { "judging a picture" }; fileprivate override var fails: NSError? { noEspresso } }
open class VNGeneratePersonSegmentationRequest: VNImageBasedRequest, @unchecked Sendable { @_foreign("VNGeneratePersonSegmentationRequestQualityLevel") public enum QualityLevel: UInt, Sendable { case accurate, balanced, fast }; public override init(completionHandler f: VNRequestCompletionHandler? = nil) { super.init(completionHandler: f) }; open var qualityLevel = QualityLevel.accurate, outputPixelFormat: OSType = 1_278_226_488; open override var results: [VNPixelBufferObservation]? { _found as? [VNPixelBufferObservation] }; fileprivate override var seeks: String { "taking people out of a picture" }; fileprivate override var fails: NSError? { failing("com.apple.VisionCore", 1, "E5RT is not supported") } }
open class VNTrackObjectRequest: VNTrackingRequest, @unchecked Sendable { public init(detectedObjectObservation o: VNDetectedObjectObservation, completionHandler f: VNRequestCompletionHandler? = nil) { super.init(o, f) }; open override var results: [VNDetectedObjectObservation]? { _found as? [VNDetectedObjectObservation] }; fileprivate override var seeks: String { "following something from picture to picture" } }
open class VNTrackRectangleRequest: VNTrackingRequest, @unchecked Sendable { public init(rectangleObservation o: VNRectangleObservation, completionHandler f: VNRequestCompletionHandler? = nil) { super.init(o, f) }; open override var results: [VNRectangleObservation]? { _found as? [VNRectangleObservation] }; fileprivate override var seeks: String { "following something from picture to picture" } }
/// The picture that is looked at, which is only made for who looks
@_spi(Modules) public struct Shown: @unchecked Sendable {
    public let orientation: CGImagePropertyOrientation
    let make: () -> CGImage?
    public var image: CGImage? { make() }
    init(_ o: CGImagePropertyOrientation?, _ f: @escaping () -> CGImage?) { (orientation, make) = (o ?? .up, f) }
    init(_ i: CGImage, _ o: CGImagePropertyOrientation?) { self.init(o) { i } }
    init(_ i: CIImage, _ o: CGImagePropertyOrientation?) { self.init(o) { CIContext().createCGImage(i, from: i.extent) } }
    init(_ b: CVPixelBuffer, _ o: CGImagePropertyOrientation?) { self.init(CIImage(cvPixelBuffer: b), o) }
    init(_ b: CMSampleBuffer, _ o: CGImagePropertyOrientation?) { self.init(o) { b.imageBuffer.flatMap { Shown($0, nil).image } } }
    init(_ d: Data, _ o: CGImagePropertyOrientation?) { self.init(o) { CGImageSourceCreateWithData(d as CFData, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) } } }
    init(_ u: URL, _ o: CGImagePropertyOrientation?) { self.init(o) { CGImageSourceCreateWithURL(u as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) } } }
}
open class VNImageRequestHandler: NSObject, @unchecked Sendable {
    private let shown: Shown, isFile: Bool
    public init(cgImage: CGImage, orientation o: CGImagePropertyOrientation = .up, options: [VNImageOption: Any] = [:]) { (shown, isFile) = (Shown(cgImage, o), false) }
    public init(ciImage: CIImage, orientation o: CGImagePropertyOrientation = .up, options: [VNImageOption: Any] = [:]) { (shown, isFile) = (Shown(ciImage, o), false) }
    public init(cvPixelBuffer: CVPixelBuffer, orientation o: CGImagePropertyOrientation = .up, options: [VNImageOption: Any] = [:]) { (shown, isFile) = (Shown(cvPixelBuffer, o), false) }
    public init(cmSampleBuffer: CMSampleBuffer, orientation o: CGImagePropertyOrientation = .up, options: [VNImageOption: Any] = [:]) { (shown, isFile) = (Shown(cmSampleBuffer, o), false) }
    public init(data: Data, orientation o: CGImagePropertyOrientation = .up, options: [VNImageOption: Any] = [:]) { (shown, isFile) = (Shown(data, o), true) }
    public init(url: URL, orientation o: CGImagePropertyOrientation = .up, options: [VNImageOption: Any] = [:]) { (shown, isFile) = (Shown(url, o), true) }
    open func perform(_ all: [VNRequest]) throws {
        if all.isEmpty { return }
        if isFile, shown.image == nil { let e = failing(VNErrorDomain, VNError.Code.invalidImage.rawValue, "\(all[0] is VNDetectFaceRectanglesRequest ? "VNANFDDetectorCompoundRequest" : all[0] is VNRecognizeTextRequest ? "CRImage Reader Detector" : "\(type(of: all[0]))") was given zero-dimensioned image (0 x 0)"); for r in all { r.completionHandler?(r, e) }; throw e }
        for r in all { try r.perform(shown) }
    }
}
open class VNSequenceRequestHandler: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open func perform(_ all: [VNRequest], on i: CGImage, orientation o: CGImagePropertyOrientation = .up) throws { for r in all { try r.perform(Shown(i, o)) } }
    open func perform(_ all: [VNRequest], on i: CIImage, orientation o: CGImagePropertyOrientation = .up) throws { for r in all { try r.perform(Shown(i, o)) } }
    open func perform(_ all: [VNRequest], on b: CVPixelBuffer, orientation o: CGImagePropertyOrientation = .up) throws { for r in all { try r.perform(Shown(b, o)) } }
    open func perform(_ all: [VNRequest], on b: CMSampleBuffer, orientation o: CGImagePropertyOrientation = .up) throws { for r in all { try r.perform(Shown(b, o)) } }
}
