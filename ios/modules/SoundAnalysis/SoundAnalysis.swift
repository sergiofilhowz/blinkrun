@_exported import AVFAudio
@_exported import CoreMedia
@_exported import CoreML
@_exported import Foundation

// What can be heard in a sound. Apple's own model isn't here, and an app's own models for sounds need Apple's first part too: an analysis that would hear something says so.

public let SNErrorDomain = "com.apple.SoundAnalysis"
public struct SNError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { SNErrorDomain }
    @_foreign("SNErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = SNError; case unknownError = 1, operationFailed, invalidFormat, invalidModel, invalidFile }
}
public struct SNClassifierIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let version1 = Self(rawValue: "SNClassifierIdentifierVersion1") }
public protocol SNRequest: NSObjectProtocol {}
public protocol SNResult: NSObjectProtocol {}
public protocol SNResultsObserving: NSObjectProtocol { func request(_ r: any SNRequest, didProduce: any SNResult); func request(_ r: any SNRequest, didFailWithError: any Error); func requestDidComplete(_ r: any SNRequest) }
extension SNResultsObserving { public func request(_ r: any SNRequest, didFailWithError: any Error) {}; public func requestDidComplete(_ r: any SNRequest) {} }
@_foreign public enum SNTimeDurationConstraintType: Int, Sendable { case enumerated = 1, range }
public enum SNTimeDurationConstraint: Hashable, Sendable { case enumeratedDurations([CMTime]), durationRange(CMTimeRange) }
open class SNClassification: NSObject, @unchecked Sendable { public let identifier: String, confidence: Double; init(_ s: String, _ c: Double) { (identifier, confidence) = (s, c) } }
open class SNClassificationResult: NSObject, SNResult, @unchecked Sendable {
    public let classifications: [SNClassification], timeRange: CMTimeRange
    init(_ c: [SNClassification], _ t: CMTimeRange) { (classifications, timeRange) = (c, t) }
    open func classification(forIdentifier i: String) -> SNClassification? { classifications.first { $0.identifier == i } }
}
open class SNClassifySoundRequest: NSObject, SNRequest, @unchecked Sendable {
    let what: String
    open var overlapFactor = 0.5, windowDuration = CMTime(seconds: 3, preferredTimescale: 16000)
    open var windowDurationConstraint: SNTimeDurationConstraint { .durationRange(CMTimeRange(start: CMTime(seconds: 0.5, preferredTimescale: 16000), duration: CMTime(seconds: 14.5, preferredTimescale: 16000))) }
    open var knownClassifications: [String] { unready("SoundAnalysis: the names of all that Apple's model hears") }
    public init(mlModel m: MLModel) throws { what = "what a model of the app's own hears" }
    public init(classifierIdentifier i: SNClassifierIdentifier) throws { what = "what can be heard in a sound" }
}
open class SNAudioStreamAnalyzer: NSObject, @unchecked Sendable {
    private var all: [(any SNRequest, any SNResultsObserving)] = []
    public init(format: AVAudioFormat) {}
    open func add(_ r: any SNRequest, withObserver o: any SNResultsObserving) throws { all.append((r, o)) }
    open func remove(_ r: any SNRequest) { all.removeAll { $0.0 === r } }
    open func removeAllRequests() { all = [] }
    open func analyze(_ b: AVAudioBuffer, atAudioFramePosition p: AVAudioFramePosition) { if let r = all.first?.0 as? SNClassifySoundRequest { unready("SoundAnalysis: \(r.what)") } }
    open func completeAnalysis() { for (r, o) in all { o.requestDidComplete(r) } }
}
open class SNAudioFileAnalyzer: NSObject, @unchecked Sendable {
    private var all: [(any SNRequest, any SNResultsObserving)] = []
    public init(url u: URL) throws { guard (try? AVAudioFile(forReading: u)) != nil else { throw SNError(.invalidFile) } }
    open func add(_ r: any SNRequest, withObserver o: any SNResultsObserving) throws { all.append((r, o)) }
    open func remove(_ r: any SNRequest) { all.removeAll { $0.0 === r } }
    open func removeAllRequests() { all = [] }
    open func analyze() { if let r = all.first?.0 as? SNClassifySoundRequest { unready("SoundAnalysis: \(r.what)") }; for (r, o) in all { o.requestDidComplete(r) } }
    open func analyze(completionHandler f: ((Bool) -> Void)? = nil) { analyze(); f?(true) }
    open func analyze() async -> Bool { analyze(completionHandler: nil); return true }
    open func cancelAnalysis() {}
}
