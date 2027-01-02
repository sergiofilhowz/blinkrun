@_exported import CoreGraphics
@_exported import Foundation

// Whether a picture shows somebody naked. The phone only looks when somebody has turned it on in Settings, and nobody has.

@_foreign public enum SCSensitivityAnalysisPolicy: Int, Sendable { case disabled, simpleInterventions, descriptiveInterventions }
open class SCSensitivityAnalysis: NSObject, @unchecked Sendable { public let isSensitive: Bool; init(_ s: Bool) { isSensitive = s } }
open class SCSensitivityAnalyzer: NSObject, @unchecked Sendable {
    public override init() {}
    open var analysisPolicy: SCSensitivityAnalysisPolicy { .disabled }
    private var off: NSError { NSError(domain: "com.apple.SensitiveContentAnalysis", code: 1, userInfo: [NSLocalizedDescriptionKey: "Sensitive content analysis is disabled."]) }
    open func analyzeImage(_ i: CGImage) async throws -> SCSensitivityAnalysis { throw off }
    open func analyzeImage(at u: URL) async throws -> SCSensitivityAnalysis { throw off }
    open func analyzeImage(_ i: CGImage, completionHandler f: @escaping (SCSensitivityAnalysis?, (any Error)?) -> Void) { f(nil, off) }
    open func analyzeImage(at u: URL, completionHandler f: @escaping (SCSensitivityAnalysis?, (any Error)?) -> Void) { f(nil, off) }
    public struct VideoAnalysisHandler: Sendable { let off: NSError; public let progress = Progress(totalUnitCount: 1); public func hasSensitiveContent() async throws -> SCSensitivityAnalysis { throw off } }
    open func videoAnalysis(forFileAt u: URL) -> VideoAnalysisHandler { VideoAnalysisHandler(off: off) }
}
