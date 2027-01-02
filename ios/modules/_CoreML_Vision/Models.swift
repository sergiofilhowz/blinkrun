import CoreGraphics
@_spi(Modules) import CoreML
import CoreVideo
import Foundation
@_spi(Modules) import Vision

// A model of the app's own that looks at a picture. What comes back goes by what the model gives: labels if it says what a picture shows,
// places with labels if it finds things, pictures, or else its numbers.

private enum Seen { case labels([(String, Float)]), things([(CGRect, [(String, Float)], Float)]), pictures([(String, CVPixelBuffer)]), values([(String, MLFeatureValue)]) }

private let noPicture = "The model does not have a valid input feature of type image"
private func look(_ m: MLModel, _ name: String, _ more: (any MLFeatureProvider)?, _ p: Shown, _ way: UInt, _ part: CGRect) throws -> Seen {
    guard let i = p.image else { throw NSError(domain: VNErrorDomain, code: VNError.Code.invalidImage.rawValue, userInfo: [NSLocalizedDescriptionKey: "There is no picture."]) }
    let d = m.modelDescription
    guard let c = d.inputDescriptionsByName[name]?.imageConstraint else { throw NSError(domain: VNErrorDomain, code: VNError.Code.invalidModel.rawValue, userInfo: [NSLocalizedDescriptionKey: noPicture]) }
    var all: [String: Any] = [name: try MLFeatureValue(cgImage: i, orientation: p.orientation, constraint: c, options: [.cropAndScale: way, .cropRect: part])]
    for n in more?.featureNames ?? [] where all[n] == nil { all[n] = more!.featureValue(for: n) }
    let o = try m.prediction(from: MLDictionaryFeatureProvider(dictionary: all)), names = d.outputNames
    if let says = d.predictedProbabilitiesName, let v = o.featureValue(for: says) { 
        // Those that are as sure as each other stay in the model's order.
        let place = Dictionary((d.classLabels ?? []).enumerated().map { ("\($0.element)", $0.offset) }, uniquingKeysWith: { a, _ in a })
        return .labels(v.dictionaryValue.map { ("\($0.key)", $0.value.floatValue) }.sorted { ($1.1, place[$0.0] ?? 0, $0.0) < ($0.1, place[$1.0] ?? 0, $1.0) })
    }
    if let says = d.predictedFeatureName, let v = o.featureValue(for: says), v.type == .string { return .labels([(v.stringValue, 1)]) }
    if let labels = d.classLabels as? [String], let sure = o.featureValue(for: "confidence")?.multiArrayValue, let places = o.featureValue(for: "coordinates")?.multiArrayValue, places.shape.last == 4 {
        // Centre and size from the upper left corner, for each thing
        return .things((0..<places.count / 4).map { n in
            let (x, y, w, h) = (places[n * 4].doubleValue, places[n * 4 + 1].doubleValue, places[n * 4 + 2].doubleValue, places[n * 4 + 3].doubleValue)
            let all = labels.indices.map { (labels[$0], sure[n * labels.count + $0].floatValue) }.sorted { $0.1 > $1.1 }
            return (CGRect(x: part.minX + (x - w / 2) * part.width, y: part.minY + (1 - y - h / 2) * part.height, width: w * part.width, height: h * part.height), all, all.first?.1 ?? 0)
        })
    }
    let pictures = names.compactMap { n in o.featureValue(for: n)?.imageBufferValue.map { (n, $0) } }
    return pictures.isEmpty ? .values(names.compactMap { n in o.featureValue(for: n).map { (n, $0) } }) : .pictures(pictures)
}
private func input(_ m: MLModel) throws -> String {
    guard let n = m.modelDescription.inputDescriptionsByName.filter({ $0.value.type == .image }).keys.sorted().first else { throw NSError(domain: VNErrorDomain, code: VNError.Code.invalidModel.rawValue, userInfo: [NSLocalizedDescriptionKey: noPicture]) }
    return n
}

open class VNCoreMLModel: NSObject, @unchecked Sendable {
    fileprivate let model: MLModel
    open var inputImageFeatureName: String, featureProvider: (any MLFeatureProvider)?
    public init(for m: MLModel) throws { inputImageFeatureName = try input(m); model = m; super.init() }
}
public let VNCoreMLRequestRevision1 = 1
open class VNCoreMLRequest: VNImageBasedRequest, @unchecked Sendable {
    public let model: VNCoreMLModel
    open var imageCropAndScaleOption = VNImageCropAndScaleOption.centerCrop
    public init(model m: VNCoreMLModel, completionHandler f: VNRequestCompletionHandler? = nil) { model = m; super.init(completionHandler: f) }
    @_spi(Modules) open override func found(in p: Shown) throws -> [VNObservation]? {
        switch try look(model.model, model.inputImageFeatureName, model.featureProvider, p, imageCropAndScaleOption.rawValue, regionOfInterest) {
        case .labels(let all): all.map { VNClassificationObservation($0, $1) }
        case .things(let all): all.map { VNRecognizedObjectObservation($0, $1.map { VNClassificationObservation($0, $1) }, $2) }
        case .pictures(let all): all.map { VNPixelBufferObservation($1, $0) }
        case .values(let all): all.map { VNCoreMLFeatureValueObservation($0, $1) }
        }
    }
}
open class VNCoreMLFeatureValueObservation: VNObservation, @unchecked Sendable {
    public let featureName: String, featureValue: MLFeatureValue
    fileprivate init(_ n: String, _ v: MLFeatureValue) { (featureName, featureValue) = (n, v); super.init() }
}

// MARK: The same as values

public struct CoreMLModelContainer: Hashable, @unchecked Sendable {
    fileprivate let model: MLModel, more: (any MLFeatureProvider)?, name: String
    public init(model m: MLModel, featureProvider p: (any MLFeatureProvider)? = nil) throws { 
        (model, more) = (m, p)
        do { name = try input(m) } catch { throw VisionError.invalidModel(noPicture) }
    }
    public static func == (a: Self, b: Self) -> Bool { a.model === b.model }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(model)) }
}
public enum ImageCropAndScaleAction: Hashable, Codable, Sendable { case centerCrop, scaleToFit, scaleToFill, scaleToFitPlus90CCWRotation, scaleToFillPlus90CCWRotation }
public struct RecognizedObjectObservation: VisionObservation, BoundingBoxProviding { public let uuid = UUID(), confidence: Float, boundingBox: NormalizedRect, labels: [ClassificationObservation] }
public struct PixelBufferObservation: VisionObservation, @unchecked Sendable {
    public let uuid = UUID(), confidence: Float = 1, featureName: String?
    public let pixelBuffer: CVPixelBuffer
    public static func == (a: Self, b: Self) -> Bool { a.uuid == b.uuid }
    public func hash(into h: inout Hasher) { h.combine(uuid) }
}
public struct CoreMLFeatureValueObservation: VisionObservation {
    public let uuid = UUID(), confidence: Float = 1, featureName: String, featureValue: MLSendableFeatureValue
    public static func == (a: Self, b: Self) -> Bool { a.uuid == b.uuid }
    public func hash(into h: inout Hasher) { h.combine(uuid) }
}
public struct CoreMLRequest: ImageProcessingRequest {
    public enum Revision: Hashable, Sendable, CaseIterable { case revision1 }
    public typealias Result = [any VisionObservation]
    public static let _seeks = "what a model of the app's own sees", supportedRevisions: [Revision] = [.revision1]
    public let model: CoreMLModelContainer, revision: Revision
    public var regionOfInterest = NormalizedRect.fullImage, cropAndScaleAction = ImageCropAndScaleAction.scaleToFill
    public init(model m: CoreMLModelContainer, _ r: Revision? = nil) { (model, revision) = (m, r ?? .revision1) }
    public func _found(in p: Shown) async throws -> Result? {
        let way: UInt = switch cropAndScaleAction { case .centerCrop: 0; case .scaleToFit: 1; case .scaleToFill: 2; case .scaleToFitPlus90CCWRotation: 0x101; case .scaleToFillPlus90CCWRotation: 0x102 }
        switch try look(model.model, model.name, model.more, p, way, regionOfInterest.cgRect) {
        case .labels(let all): return all.map { ClassificationObservation($0, $1) }
        case .things(let all): return all.map { RecognizedObjectObservation(confidence: $2, boundingBox: NormalizedRect(normalizedRect: $0), labels: $1.map { ClassificationObservation($0, $1) }) }
        case .pictures(let all): return all.map { PixelBufferObservation(featureName: $0, pixelBuffer: $1) }
        case .values(let all): return all.map { CoreMLFeatureValueObservation(featureName: $0, featureValue: MLSendableFeatureValue($1)) }
        }
    }
}
