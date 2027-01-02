import Foundation

// A model, as an app opens it and asks it. It is worked out by the processor; there is no other unit here.

@_foreign public enum MLComputeUnits: Int, Sendable { case cpuOnly, cpuAndGPU, all, cpuAndNeuralEngine }
public final class MLCPUComputeDevice: NSObject, @unchecked Sendable { override init() {} }
public final class MLGPUComputeDevice: NSObject, @unchecked Sendable { private override init() {} }
public final class MLNeuralEngineComputeDevice: NSObject, @unchecked Sendable { private override init() {}; public var totalCoreCount: Int { 0 } }
public enum MLComputeDevice: Hashable, Sendable {
    case cpu(MLCPUComputeDevice), gpu(MLGPUComputeDevice), neuralEngine(MLNeuralEngineComputeDevice)
    private static let only = MLCPUComputeDevice()
    public static var allComputeDevices: [MLComputeDevice] { [.cpu(only)] }
    public var description: String { switch self { case .cpu: "CPU"; case .gpu: "GPU"; case .neuralEngine: "Neural Engine" } }
}
open class MLOptimizationHints: NSObject, NSCopying, @unchecked Sendable {
    @_foreign public enum ReshapeFrequency: Int, Sendable { case frequent, infrequent }
    @_foreign public enum SpecializationStrategy: Int, Sendable { case `default`, fastPrediction }
    open var reshapeFrequency = ReshapeFrequency.frequent, specializationStrategy = SpecializationStrategy.default
    open func copy(with z: NSZone? = nil) -> Any { let o = MLOptimizationHints(); (o.reshapeFrequency, o.specializationStrategy) = (reshapeFrequency, specializationStrategy); return o }
}
open class MLModelConfiguration: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open var computeUnits = MLComputeUnits.all, modelDisplayName: String?, allowLowPrecisionAccumulationOnGPU = false, parameters: [MLParameterKey: Any]?, functionName: String?, optimizationHints = MLOptimizationHints()
    public override init() { super.init() }
    open func copy(with z: NSZone? = nil) -> Any {
        let o = MLModelConfiguration()
        (o.computeUnits, o.modelDisplayName, o.allowLowPrecisionAccumulationOnGPU, o.parameters, o.functionName) = (computeUnits, modelDisplayName, allowLowPrecisionAccumulationOnGPU, parameters, functionName)
        o.optimizationHints = optimizationHints.copy() as! MLOptimizationHints
        return o
    }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(computeUnits.rawValue, forKey: "computeUnits") }
    public required init?(coder c: NSCoder) { super.init(); computeUnits = MLComputeUnits(rawValue: c.decodeInteger(forKey: "computeUnits")) ?? .all }
}
open class MLPredictionOptions: NSObject, @unchecked Sendable {
    @available(iOS, deprecated: 15.0, message: "Use the computeUnits property of MLModelConfiguration instead.") open var usesCPUOnly = false
    open var outputBackings: [String: Any] = [:]
    public override init() { super.init() }
}
/// A model that isn't in a file yet: its bytes, or where it is.
open class MLModelAsset: NSObject, @unchecked Sendable {
    fileprivate let from: URL?, data: Data?
    private init(_ u: URL?, _ d: Data?) { (from, data) = (u, d) }
    public convenience init(specification d: Data) throws { self.init(nil, d) }
    public convenience init(specification d: Data, blobMapping: [URL: Data]) throws { self.init(nil, d) }
    public convenience init(url: URL) throws { self.init(url, nil) }
    open func modelDescription() async throws -> MLModelDescription { try await MLModel.load(asset: self, configuration: MLModelConfiguration()).modelDescription }
    open func functionNames() async throws -> [String] { [] }
}
public final class MLState: NSObject, @unchecked Sendable { override init() {} }

open class MLModel: NSObject, @unchecked Sendable {
    public let modelDescription: MLModelDescription, configuration: MLModelConfiguration
    private let own: any Runner, lock = NSLock()
    fileprivate init(_ w: Wire, _ folder: URL, _ c: MLModelConfiguration) throws { configuration = c.copy() as! MLModelConfiguration; if configuration.modelDisplayName == nil, folder.path != "/" { configuration.modelDisplayName = folder.deletingPathExtension().lastPathComponent }; (own, modelDescription) = try runner(w, folder, c) }

    /// A model is in a folder that Xcode, or `compileModel`, makes of its file.
    public convenience init(contentsOf u: URL, configuration c: MLModelConfiguration) throws {
        let file = u.appendingPathComponent("model.mlmodel"), m = FileManager.default
        guard let d = try? Data(contentsOf: file, options: .mappedIfSafe) else {
            if m.fileExists(atPath: u.appendingPathComponent("coremldata.bin").path) { unready("a model that Apple's compiler has made already (\(u.lastPathComponent)): only its .mlmodel can be read here") }
            guard m.fileExists(atPath: u.path) else { throw wrong(.generic, "The model is not found at URL: \(u.absoluteString)") }
            throw NSError(domain: MLModelErrorDomain, code: 0, userInfo: [NSLocalizedDescriptionKey: "Unable to load model: \(u.absoluteString). Compile the model with Xcode or `MLModel.compileModel(at:)`. ", NSUnderlyingErrorKey: wrong(.generic, "A valid manifest does not exist at path: \(u.appendingPathComponent("Manifest.json").path)")])
        }
        let w = Wire(d)
        guard w.each({ _, _ in }), w.has(2) else { throw wrong(.io, "Unable to parse the model at \(u.path).") }
        try self.init(w, u, c)
    }
    public convenience init(contentsOf u: URL) throws { try self.init(contentsOf: u, configuration: MLModelConfiguration()) }
    public class func load(contentsOf u: URL, configuration c: MLModelConfiguration = MLModelConfiguration(), completionHandler h: @escaping (Swift.Result<MLModel, any Error>) -> Void) { DispatchQueue.global().async { h(Swift.Result { try MLModel(contentsOf: u, configuration: c) }) } }
    public class func load(contentsOf u: URL, configuration c: MLModelConfiguration = MLModelConfiguration()) async throws -> MLModel { try MLModel(contentsOf: u, configuration: c) }
    public class func load(asset a: MLModelAsset, configuration c: MLModelConfiguration) async throws -> MLModel {
        if let u = a.from { return try MLModel(contentsOf: u, configuration: c) }
        let w = Wire(a.data ?? Data())
        guard w.each({ _, _ in }), w.has(2) else { throw wrong(.io, "Unable to parse the model.") }
        return try MLModel(w, URL(fileURLWithPath: "/"), c)
    }

    /// The folder that an app has of a model, in the place for what doesn't stay.
    private class func compiled(_ u: URL) throws -> URL {
        let m = FileManager.default, name = u.deletingPathExtension().lastPathComponent
        var to = m.temporaryDirectory.appendingPathComponent(name + ".mlmodelc")
        if m.fileExists(atPath: to.path) { to = m.temporaryDirectory.appendingPathComponent(name + "_" + UUID().uuidString + ".mlmodelc") }
        var file = u
        if u.pathExtension == "mlpackage" {
            guard let d = try? Data(contentsOf: u.appendingPathComponent("Manifest.json")), let all = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let root = all["rootModelIdentifier"] as? String, let path = ((all["itemInfoEntries"] as? [String: Any])?[root] as? [String: Any])?["path"] as? String else { throw wrong(.io, "A valid manifest does not exist at path: \(u.appendingPathComponent("Manifest.json").path)") }
            file = u.appendingPathComponent("Data").appendingPathComponent(path)
        }
        guard let d = try? Data(contentsOf: file, options: .mappedIfSafe) else { throw wrong(.io, "Model does not exist at \(u.absoluteString)") }
        let w = Wire(d)
        if let fault = w.fault { throw NSError(domain: "com.apple.mlassetio", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to parse the model specification. Error: \(fault)"]) }
        guard w.has(1), w.has(2) else { throw wrong(.io, "compiler error: Error reading protobuf spec. validator error: Model specification version field missing or corrupt.") }
        try m.createDirectory(at: to, withIntermediateDirectories: true)
        try m.copyItem(at: file, to: to.appendingPathComponent("model.mlmodel"))
        let more = file.deletingLastPathComponent().appendingPathComponent("weights")
        if u.pathExtension == "mlpackage", m.fileExists(atPath: more.path) { try m.copyItem(at: more, to: to.appendingPathComponent("weights")) }
        return to
    }
    @available(iOS, deprecated: 16.0) public class func compileModel(at u: URL) throws -> URL { try compiled(u) }
    public class func compileModel(at u: URL) async throws -> URL { try compiled(u) }
    public class func compileModel(at u: URL, completionHandler h: @escaping (Swift.Result<URL, any Error>) -> Void) { DispatchQueue.global().async { h(Swift.Result { try compiled(u) }) } }

    open class var availableComputeDevices: [MLComputeDevice] { MLComputeDevice.allComputeDevices }
    open func parameterValue(for k: MLParameterKey) throws -> Any { throw wrong(.parameters, "Model does not have a parameter for requested key \(k.name).") }
    open func makeState() -> MLState { unready("the state of a model of CoreML's") }

    /// What goes in is looked at first: all that the model needs is there, and is of the kind that it wants.
    private func run(_ given: any MLFeatureProvider) throws -> any MLFeatureProvider {
        var all: [String: MLFeatureValue] = [:]
        for d in modelDescription.inputs {
            guard let v = given.featureValue(for: d.name), !v.isUndefined else {
                if d.isOptional { continue }
                throw wrong(.featureType, "Feature \(d.name) is required but not specified.")
            }
            guard d.isAllowedValue(v) else {
                if d.type == v.type, let c = d.multiArrayConstraint, let a = v.multiArrayValue { throw wrong(.featureType, "MultiArray shape (\(a.sizes.map(String.init).joined(separator: " x "))) does not match the shape (\(c.shape.map { "\($0)" }.joined(separator: " x "))) specified in the model description") }
                if d.type == v.type, let b = v.imageBufferValue, let c = d.imageConstraint { 
                    if c.isGrey != (CVPixelBufferGetPixelFormatType(b) == kCVPixelFormatType_OneComponent8) { throw wrong(.featureType, "Image is not expected type \(c.isGrey ? "OneComponent8" : "32BGRA"), instead is \(c.isGrey ? "32BGRA" : "OneComponent8")") }
                    throw wrong(.generic, "Image size \(CVPixelBufferGetWidth(b)) x \(CVPixelBufferGetHeight(b)) not in allowed set of image sizes")
                }
                throw wrong(.featureType, "The type of feature \(d.name) is \(v.type.word), and the model wants \(d.type.word).")
            }
            all[d.name] = v
        }
        lock.lock(); defer { lock.unlock() }
        let out = try own.run(all)
        return MLDictionaryFeatureProvider(own: out)
    }
    open func prediction(from g: any MLFeatureProvider) throws -> any MLFeatureProvider { try run(g) }
    open func prediction(from g: any MLFeatureProvider, options o: MLPredictionOptions) throws -> any MLFeatureProvider { try run(g) }
    open func prediction(from g: any MLFeatureProvider, options o: MLPredictionOptions = MLPredictionOptions()) async throws -> any MLFeatureProvider { try run(g) }
    open func prediction(from g: any MLFeatureProvider, using s: MLState) throws -> any MLFeatureProvider { try run(g) }
    open func prediction(from g: any MLFeatureProvider, using s: MLState, options o: MLPredictionOptions) throws -> any MLFeatureProvider { try run(g) }
    open func predictions(fromBatch b: any MLBatchProvider) throws -> any MLBatchProvider { MLArrayBatchProvider(array: try (0..<b.count).map { try run(b.features(at: $0)) }) }
    open func predictions(from b: any MLBatchProvider, options o: MLPredictionOptions) throws -> any MLBatchProvider { try predictions(fromBatch: b) }
}

// MARK: Models that learn on the phone

@_foreign public enum MLTaskState: Int, Sendable { case suspended = 1, running, cancelling, completed, failed }
open class MLTask: NSObject, @unchecked Sendable {
    public let taskIdentifier = UUID().uuidString
    open var state: MLTaskState { .suspended }
    open var error: (any Error)? { nil }
    override init() {}
    open func resume() { unready("a model of CoreML's that learns on the phone") }
    open func cancel() {}
}
public struct MLUpdateProgressEvent: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let trainingBegin = Self(rawValue: 1), epochEnd = Self(rawValue: 2), miniBatchEnd = Self(rawValue: 4) }
public protocol MLWritable { func write(to url: URL) throws }
open class MLUpdateContext: NSObject, @unchecked Sendable {
    public let task: MLUpdateTask, model: any MLModel & MLWritable, event: MLUpdateProgressEvent, metrics: [MLMetricKey: Any], parameters: [MLParameterKey: Any]
    init(_ t: MLUpdateTask, _ m: any MLModel & MLWritable) { (task, model, event, metrics, parameters) = (t, m, [], [:], [:]) }
}
open class MLUpdateProgressHandlers: NSObject, @unchecked Sendable {
    public init(forEvents e: MLUpdateProgressEvent, progressHandler p: ((MLUpdateContext) -> Void)?, completionHandler c: @escaping (MLUpdateContext) -> Void) {}
}
open class MLUpdateTask: MLTask, @unchecked Sendable {
    public convenience init(forModelAt u: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, completionHandler: @escaping (MLUpdateContext) -> Void) throws { self.init() }
    public convenience init(forModelAt u: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, progressHandlers: MLUpdateProgressHandlers) throws { self.init() }
    open func resume(withParameters p: [MLParameterKey: Any]) { resume() }
}
/// An app's own layer, and an app's own model
public protocol MLCustomLayer: AnyObject { init(parameters: [String: Any]) throws; func setWeightData(_ weights: [Data]) throws; func outputShapes(forInputShapes: [[NSNumber]]) throws -> [[NSNumber]]; func evaluate(inputs: [MLMultiArray], outputs: [MLMultiArray]) throws }
public protocol MLCustomModel: AnyObject { init(modelDescription: MLModelDescription, parameters: [String: Any]) throws; func prediction(from: any MLFeatureProvider, options: MLPredictionOptions) throws -> any MLFeatureProvider }
