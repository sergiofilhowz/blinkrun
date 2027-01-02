import CoreGraphics
import CoreImage
import CoreMedia
import CoreVideo
import Foundation
import ImageIO

// The same, as Swift has it since iOS 18: requests are values, and what they find comes back from `perform`.

public enum CoordinateOrigin: Sendable { case lowerLeft, upperLeft }
public struct NormalizedPoint: Hashable, Codable, Sendable {
    public let x: CGFloat, y: CGFloat
    public init(x: CGFloat, y: CGFloat) { (self.x, self.y) = (x, y) }
    public init(imagePoint p: CGPoint, in s: CGSize) { self.init(x: p.x / s.width, y: p.y / s.height) }
    public var cgPoint: CGPoint { CGPoint(x: x, y: y) }
    public static let zero = Self(x: 0, y: 0)
    public func verticallyFlipped() -> Self { Self(x: x, y: 1 - y) }
    public func toImageCoordinates(_ s: CGSize, origin: CoordinateOrigin = .lowerLeft) -> CGPoint { CGPoint(x: x * s.width, y: (origin == .lowerLeft ? y : 1 - y) * s.height) }
}
public struct NormalizedRect: Hashable, Codable, Sendable {
    public let origin: NormalizedPoint, width: CGFloat, height: CGFloat
    public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) { (origin, self.width, self.height) = (NormalizedPoint(x: x, y: y), width, height) }
    public init(normalizedRect r: CGRect) { self.init(x: r.minX, y: r.minY, width: r.width, height: r.height) }
    public init(imageRect r: CGRect, in s: CGSize) { self.init(x: r.minX / s.width, y: r.minY / s.height, width: r.width / s.width, height: r.height / s.height) }
    public static let fullImage = Self(x: 0, y: 0, width: 1, height: 1)
    public var cgRect: CGRect { CGRect(x: origin.x, y: origin.y, width: width, height: height) }
    public func verticallyFlipped() -> Self { Self(x: origin.x, y: 1 - origin.y - height, width: width, height: height) }
    public func toImageCoordinates(_ s: CGSize, origin o: CoordinateOrigin = .lowerLeft) -> CGRect { let r = o == .lowerLeft ? self : verticallyFlipped(); return CGRect(x: r.origin.x * s.width, y: r.origin.y * s.height, width: width * s.width, height: height * s.height) }
}
public enum VisionError: LocalizedError, Sendable { case dataUnavailable(String), internalError(String), invalidArgument(String), invalidFormat(String), invalidImage(String), invalidModel(String), invalidOperation(String), invalidOption(String), operationFailed(String), outOfBoundsError(String), outOfMemory(String), requestCancelled(String), timeout(String), unsupportedRequest(String), unsupportedRevision(String), ioError(String)
    public var errorDescription: String? {
        switch self {
        case .dataUnavailable(let s), .internalError(let s), .invalidArgument(let s), .invalidFormat(let s), .invalidImage(let s), .invalidModel(let s), .invalidOperation(let s), .invalidOption(let s), .operationFailed(let s), .outOfBoundsError(let s), .outOfMemory(let s), .requestCancelled(let s), .timeout(let s), .unsupportedRequest(let s), .unsupportedRevision(let s), .ioError(let s): s
        }
    }
}
public enum BarcodeSymbology: String, CaseIterable, Codable, Sendable { case aztec, codabar, code128, code39, code39Checksum, code39FullASCII, code39FullASCIIChecksum, code93, code93i, dataMatrix, ean13, ean8, gs1DataBar, gs1DataBarExpanded, gs1DataBarLimited, i2of5, i2of5Checksum, itf14, microPDF417, microQR, msiPlessey, pdf417, qr, upce }
public protocol VisionObservation: Hashable, Sendable { var uuid: UUID { get }; var confidence: Float { get } }
public protocol BoundingBoxProviding { var boundingBox: NormalizedRect { get } }
public protocol QuadrilateralProviding: BoundingBoxProviding { var topLeft: NormalizedPoint { get }; var topRight: NormalizedPoint { get }; var bottomLeft: NormalizedPoint { get }; var bottomRight: NormalizedPoint { get } }
extension QuadrilateralProviding {
    public var topLeft: NormalizedPoint { NormalizedPoint(x: boundingBox.origin.x, y: boundingBox.origin.y + boundingBox.height) }
    public var topRight: NormalizedPoint { NormalizedPoint(x: boundingBox.origin.x + boundingBox.width, y: boundingBox.origin.y + boundingBox.height) }
    public var bottomLeft: NormalizedPoint { boundingBox.origin }
    public var bottomRight: NormalizedPoint { NormalizedPoint(x: boundingBox.origin.x + boundingBox.width, y: boundingBox.origin.y) }
}
public struct RecognizedText: Hashable, Sendable { public let string: String, confidence: Float; public func boundingBox(for r: Range<String.Index>) -> RectangleObservation? { nil } }
public struct RectangleObservation: VisionObservation, QuadrilateralProviding { public let uuid = UUID(), confidence: Float = 1, boundingBox: NormalizedRect; public init(boundingBox b: NormalizedRect) { boundingBox = b } }
public struct RecognizedTextObservation: VisionObservation, QuadrilateralProviding { public let uuid = UUID(), confidence: Float, boundingBox: NormalizedRect; let all: [RecognizedText]; public func topCandidates(_ n: Int) -> [RecognizedText] { Array(all.prefix(n)) }; public var transcript: String { all.first?.string ?? "" } }
public struct BarcodeObservation: VisionObservation, QuadrilateralProviding { public let uuid = UUID(), confidence: Float, boundingBox: NormalizedRect, symbology: BarcodeSymbology, payloadString: String?, payloadData: Data?, isColorInverted: Bool, isGS1DataCarrier: Bool }
public struct FaceObservation: VisionObservation, BoundingBoxProviding { public let uuid = UUID(), confidence: Float, boundingBox: NormalizedRect, roll: Measurement<UnitAngle>, yaw: Measurement<UnitAngle>, pitch: Measurement<UnitAngle> }
public struct ClassificationObservation: VisionObservation { public let uuid = UUID(), confidence: Float, identifier: String; @_spi(Modules) public init(_ s: String, _ c: Float) { (identifier, confidence) = (s, c) }; public func hasMinimumPrecision(_ p: Float, forRecall r: Float) -> Bool { false }; public func hasMinimumRecall(_ r: Float, forPrecision p: Float) -> Bool { false } }
public struct HumanObservation: VisionObservation, BoundingBoxProviding { public let uuid = UUID(), confidence: Float, boundingBox: NormalizedRect, isUpperBodyOnly: Bool }
public struct ImageAestheticsScoresObservation: VisionObservation { public let uuid = UUID(), confidence: Float, overallScore: Float, isUtility: Bool }
public struct FeaturePrintObservation: VisionObservation { public enum ElementType: Hashable, Sendable { case float, double }; public let uuid = UUID(), confidence: Float, data: Data, elementType: ElementType, elementCount: Int; public func distance(to o: Self) throws -> Double { throw VisionError.invalidOperation("") } }
public struct InstanceMaskObservation: VisionObservation { public let uuid = UUID(), confidence: Float, allInstances: IndexSet }

public protocol VisionRequest: Hashable, Sendable { associatedtype Result: Sendable; var regionOfInterest: NormalizedRect { get set }; static var _seeks: String { get }; static var _fails: (any Error)? { get }; func _found(in p: Shown) async throws -> Result? }
public protocol ImageProcessingRequest: VisionRequest {}
extension VisionRequest {
    public static var _fails: (any Error)? { nil }
    public func _found(in p: Shown) async throws -> Result? { nil }
    fileprivate func perform(_ p: Shown) async throws -> Result { if let r = try await _found(in: p) { return r }; if let e = Self._fails { throw e }; unready("Vision: \(Self._seeks)") }
    public func perform(on i: CGImage, orientation o: CGImagePropertyOrientation? = nil) async throws -> Result { try await perform(Shown(i, o)) }
    public func perform(on i: CIImage, orientation o: CGImagePropertyOrientation? = nil) async throws -> Result { try await perform(Shown(i, o)) }
    public func perform(on b: CVPixelBuffer, orientation o: CGImagePropertyOrientation? = nil) async throws -> Result { try await perform(Shown(b, o)) }
    public func perform(on b: CMSampleBuffer, orientation o: CGImagePropertyOrientation? = nil) async throws -> Result { try await perform(Shown(b, o)) }
    public func perform(on d: Data, orientation o: CGImagePropertyOrientation? = nil) async throws -> Result { let p = Shown(d, o); guard p.image != nil else { throw VisionError.invalidImage("Zero-dimensioned image (0.0 x 0.0") }; return try await perform(p) }
    public func perform(on u: URL, orientation o: CGImagePropertyOrientation? = nil) async throws -> Result { let p = Shown(u, o); guard p.image != nil else { throw VisionError.invalidImage("Zero-dimensioned image (0.0 x 0.0") }; return try await perform(p) }
}
public struct RecognizeTextRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = [RecognizedTextObservation]; public static let _seeks = "reading the words in a picture"; public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision3 }; public enum RecognitionLevel: Hashable, Sendable, CaseIterable { case accurate, fast }; public var recognitionLevel = RecognitionLevel.accurate, recognitionLanguages = [Locale.Language(identifier: "en-US")], usesLanguageCorrection = true, automaticallyDetectsLanguage = false, customWords: [String] = [], minimumTextHeightFraction: Float = 0; public var supportedRecognitionLanguages: [Locale.Language] { ((try? VNRecognizeTextRequest().supportedRecognitionLanguages()) ?? []).map { Locale.Language(identifier: $0) } } }
public struct DetectBarcodesRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = [BarcodeObservation]; public static let _seeks = "reading barcodes in a picture", _fails: (any Error)? = VisionError.operationFailed("Failed to create barcode detector."); public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision4 }; public var symbologies = BarcodeSymbology.allCases, coalescesCompositeSymbologies = false; public var supportedSymbologies: [BarcodeSymbology] { BarcodeSymbology.allCases } }
public struct DetectFaceRectanglesRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = [FaceObservation]; public static let _seeks = "finding faces in a picture", _fails: (any Error)? = VisionError.internalError("Could not create inference context"); public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision3 } }
public struct DetectFaceLandmarksRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = [FaceObservation]; public static let _seeks = "finding the parts of a face", _fails: (any Error)? = VisionError.internalError("Could not create inference context"); public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision3 }; public var inputFaceObservations: [FaceObservation]? }
public struct DetectRectanglesRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = [RectangleObservation]; public static let _seeks = "finding rectangles in a picture"; public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision1 }; public var minimumAspectRatio: Float = 0.5, maximumAspectRatio: Float = 1, quadratureToleranceDegrees: Float = 30, minimumSize: Float = 0.2, minimumConfidence: Float = 0, maximumObservations = 1 }
public struct DetectHumanRectanglesRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = [HumanObservation]; public static let _seeks = "finding people in a picture", _fails: (any Error)? = VisionError.internalError("Could not create inference context"); public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision1 }; public var upperBodyOnly = true }
public struct ClassifyImageRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = [ClassificationObservation]; public static let _seeks = "saying what a picture shows", _fails: (any Error)? = noEspresso; public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision2 } }
public struct CalculateImageAestheticsScoresRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = ImageAestheticsScoresObservation; public static let _seeks = "judging a picture", _fails: (any Error)? = noEspresso; public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision1 } }
public struct GenerateImageFeaturePrintRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = FeaturePrintObservation; public static let _seeks = "comparing pictures by what they show", _fails: (any Error)? = noEspresso; public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision1 } }
public struct GenerateForegroundInstanceMaskRequest: ImageProcessingRequest { public enum Revision: Hashable, Sendable, CaseIterable { case revision1, revision2, revision3, revision4 }; public typealias Result = InstanceMaskObservation?; public static let _seeks = "taking things out of a picture", _fails: (any Error)? = VisionError.internalError("Could not create inference context"); public var regionOfInterest = NormalizedRect.fullImage; public let revision: Revision; public init(_ r: Revision? = nil) { revision = r ?? .revision1 } }
/// One picture for several requests
public final class ImageRequestHandler: @unchecked Sendable {
    private let shown: Shown
    public init(_ i: CGImage, orientation o: CGImagePropertyOrientation? = nil) { shown = Shown(i, o) }
    public init(_ i: CIImage, orientation o: CGImagePropertyOrientation? = nil) { shown = Shown(i, o) }
    public init(_ b: CVPixelBuffer, orientation o: CGImagePropertyOrientation? = nil) { shown = Shown(b, o) }
    public init(_ b: CMSampleBuffer, orientation o: CGImagePropertyOrientation? = nil) { shown = Shown(b, o) }
    public init(_ d: Data, orientation o: CGImagePropertyOrientation? = nil) { shown = Shown(d, o) }
    public init(_ u: URL, orientation o: CGImagePropertyOrientation? = nil) { shown = Shown(u, o) }
    public func perform<R: VisionRequest>(_ r: R) async throws -> R.Result { try await r.perform(shown) }
    public func perform<each R: VisionRequest>(_ r: repeat each R) async throws -> (repeat (each R).Result) { (repeat try await (each r).perform(shown)) }
}
