@_exported import Foundation
@_exported import UIKit
@_exported import Vision

// Scanning with the camera, and what can be picked out of a picture. A simulator has no camera, and says so before anybody tries.

// MARK: Paper

@MainActor @objc public protocol VNDocumentCameraViewControllerDelegate: NSObjectProtocol {
    @objc optional func documentCameraViewController(_ c: VNDocumentCameraViewController, didFinishWith s: VNDocumentCameraScan)
    @objc optional func documentCameraViewControllerDidCancel(_ c: VNDocumentCameraViewController)
    @objc optional func documentCameraViewController(_ c: VNDocumentCameraViewController, didFailWithError e: any Error)
}
@MainActor open class VNDocumentCameraScan: NSObject { open var title: String { "" }; open var pageCount: Int { 0 }; open func imageOfPage(at i: Int) -> UIImage { UIImage() }; override init() {} }
@MainActor open class VNDocumentCameraViewController: UIViewController {
    open class var isSupported: Bool { false }
    open weak var delegate: (any VNDocumentCameraViewControllerDelegate)?
    open override func viewDidLoad() { super.viewDidLoad(); unready("the camera that scans paper") }
}

// MARK: Codes and words in front of the camera

@MainActor public final class DataScannerViewController: UIViewController {
    public enum QualityLevel: Hashable, Sendable { case balanced, fast, accurate }
    public enum TextContentType: Hashable, Sendable, CaseIterable { case dateTimeDuration, emailAddress, flightNumber, fullStreetAddress, shipmentTrackingNumber, telephoneNumber, URL, currency }
    public struct RecognizedDataType: Hashable, Sendable {
        private let codes: [VNBarcodeSymbology]?, languages: [String], kind: TextContentType?
        public static func barcode(symbologies s: [VNBarcodeSymbology] = []) -> Self { Self(codes: s, languages: [], kind: nil) }
        public static func text(languages l: [String] = [], textContentType t: TextContentType? = nil) -> Self { Self(codes: nil, languages: l, kind: t) }
    }
    public enum ScanningUnavailable: LocalizedError, Hashable, Sendable { case unsupported, cameraRestricted; public var errorDescription: String? { self == .unsupported ? "This device doesn’t support data scanning." : "The camera can’t be used." } }
    public static var isSupported: Bool { false }
    public static var isAvailable: Bool { true }
    public static var scannerUnavailable: ScanningUnavailable? { .unsupported }
    public static var supportedTextRecognitionLanguages: [String] { languages }
    nonisolated static var languages: [String] { (try? VNRecognizeTextRequest().supportedRecognitionLanguages()) ?? [] }
    public weak var delegate: (any DataScannerViewControllerDelegate)?
    public let recognizedDataTypes: Set<RecognizedDataType>, qualityLevel: QualityLevel, recognizesMultipleItems: Bool, isHighFrameRateTrackingEnabled: Bool, isPinchToZoomEnabled: Bool, isGuidanceEnabled: Bool, isHighlightingEnabled: Bool
    public private(set) var isScanning = false
    public let overlayContainerView = UIView()
    public var regionOfInterest: CGRect?, zoomFactor = 1.0
    public var minZoomFactor: Double { 1 }
    public var maxZoomFactor: Double { 1 }
    public var recognizedItems: AsyncStream<[RecognizedItem]> { AsyncStream { $0.finish() } }
    public init(recognizedDataTypes: Set<RecognizedDataType>, qualityLevel: QualityLevel = .balanced, recognizesMultipleItems: Bool = false, isHighFrameRateTrackingEnabled: Bool = true, isPinchToZoomEnabled: Bool = true, isGuidanceEnabled: Bool = true, isHighlightingEnabled: Bool = false) {
        (self.recognizedDataTypes, self.qualityLevel, self.recognizesMultipleItems, self.isHighFrameRateTrackingEnabled, self.isPinchToZoomEnabled, self.isGuidanceEnabled, self.isHighlightingEnabled) = (recognizedDataTypes, qualityLevel, recognizesMultipleItems, isHighFrameRateTrackingEnabled, isPinchToZoomEnabled, isGuidanceEnabled, isHighlightingEnabled)
        super.init(nibName: nil, bundle: nil)
    }
    public required init?(coder: NSCoder) { nil }
    public func startScanning() throws { throw ScanningUnavailable.unsupported }
    public func stopScanning() {}
    public func capturePhoto() async throws -> UIImage { throw ScanningUnavailable.unsupported }
}
public enum RecognizedItem: Identifiable, Sendable {
    public struct Bounds: Hashable, Sendable { public let topLeft: CGPoint, topRight: CGPoint, bottomRight: CGPoint, bottomLeft: CGPoint }
    public struct Text: Identifiable, Hashable, @unchecked Sendable { public let id: UUID, bounds: Bounds, observation: VNRecognizedTextObservation; public var transcript: String { observation.topCandidates(1).first?.string ?? "" } }
    public struct Barcode: Identifiable, Hashable, @unchecked Sendable { public let id: UUID, bounds: Bounds, observation: VNBarcodeObservation; public var payloadStringValue: String? { observation.payloadStringValue } }
    case text(Text), barcode(Barcode)
    public var id: UUID { switch self { case .text(let t): t.id; case .barcode(let b): b.id } }
    public var bounds: Bounds { switch self { case .text(let t): t.bounds; case .barcode(let b): b.bounds } }
}
@MainActor public protocol DataScannerViewControllerDelegate: AnyObject {
    func dataScannerDidZoom(_ s: DataScannerViewController)
    func dataScanner(_ s: DataScannerViewController, didTapOn i: RecognizedItem)
    func dataScanner(_ s: DataScannerViewController, didAdd a: [RecognizedItem], allItems all: [RecognizedItem])
    func dataScanner(_ s: DataScannerViewController, didUpdate u: [RecognizedItem], allItems all: [RecognizedItem])
    func dataScanner(_ s: DataScannerViewController, didRemove r: [RecognizedItem], allItems all: [RecognizedItem])
    func dataScanner(_ s: DataScannerViewController, becameUnavailableWithError e: DataScannerViewController.ScanningUnavailable)
}
extension DataScannerViewControllerDelegate {
    public func dataScannerDidZoom(_ s: DataScannerViewController) {}
    public func dataScanner(_ s: DataScannerViewController, didTapOn i: RecognizedItem) {}
    public func dataScanner(_ s: DataScannerViewController, didAdd a: [RecognizedItem], allItems all: [RecognizedItem]) {}
    public func dataScanner(_ s: DataScannerViewController, didUpdate u: [RecognizedItem], allItems all: [RecognizedItem]) {}
    public func dataScanner(_ s: DataScannerViewController, didRemove r: [RecognizedItem], allItems all: [RecognizedItem]) {}
    public func dataScanner(_ s: DataScannerViewController, becameUnavailableWithError e: DataScannerViewController.ScanningUnavailable) {}
}

// MARK: Words and things in a picture

public final class ImageAnalyzer: @unchecked Sendable {
    public struct AnalysisTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let text = Self(rawValue: 1), machineReadableCode = Self(rawValue: 2), visualLookUp = Self(rawValue: 4) }
    public struct Configuration: Sendable { public let analysisTypes: AnalysisTypes; public var locales: [String] = []; public init(_ t: AnalysisTypes) { analysisTypes = t } }
    public init() {}
    public static var isSupported: Bool { false }
    public static var supportedTextRecognitionLanguages: [String] { DataScannerViewController.languages }
    private var none: NSError { NSError(domain: "com.apple.VisionKit.ImageAnalyzer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Image analysis isn’t supported on this device."]) }
    public func analyze(_ i: UIImage, configuration c: Configuration) async throws -> ImageAnalysis { throw none }
    public func analyze(_ i: UIImage, orientation o: UIImage.Orientation, configuration c: Configuration) async throws -> ImageAnalysis { throw none }
    public func analyze(_ i: CGImage, orientation o: UIImage.Orientation, configuration c: Configuration) async throws -> ImageAnalysis { throw none }
    public func analyze(imageAt u: URL, configuration c: Configuration) async throws -> ImageAnalysis { throw none }
}
public final class ImageAnalysis: @unchecked Sendable { init() {}; public var transcript: String { "" }; public func hasResults(for t: ImageAnalyzer.AnalysisTypes) -> Bool { false } }
@MainActor public protocol ImageAnalysisInteractionDelegate: AnyObject {
    func contentsRect(for i: ImageAnalysisInteraction) -> CGRect
    func contentView(for i: ImageAnalysisInteraction) -> UIView?
    func presentingViewController(for i: ImageAnalysisInteraction) -> UIViewController?
    func interaction(_ i: ImageAnalysisInteraction, shouldBeginAt p: CGPoint, for t: ImageAnalysisInteraction.InteractionTypes) -> Bool
    func interaction(_ i: ImageAnalysisInteraction, highlightSelectedItemsDidChange h: Bool)
    func textSelectionDidChange(_ i: ImageAnalysisInteraction)
}
extension ImageAnalysisInteractionDelegate {
    public func contentsRect(for i: ImageAnalysisInteraction) -> CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) }
    public func contentView(for i: ImageAnalysisInteraction) -> UIView? { nil }
    public func presentingViewController(for i: ImageAnalysisInteraction) -> UIViewController? { nil }
    public func interaction(_ i: ImageAnalysisInteraction, shouldBeginAt p: CGPoint, for t: ImageAnalysisInteraction.InteractionTypes) -> Bool { true }
    public func interaction(_ i: ImageAnalysisInteraction, highlightSelectedItemsDidChange h: Bool) {}
    public func textSelectionDidChange(_ i: ImageAnalysisInteraction) {}
}
/// Put on a picture, it has nothing to offer until there is an analysis, and there never is one.
@MainActor public final class ImageAnalysisInteraction: NSObject, UIInteraction {
    public struct InteractionTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let automatic = Self(rawValue: 1), textSelection = Self(rawValue: 2), dataDetectors = Self(rawValue: 4), imageSubject = Self(rawValue: 8), visualLookUp = Self(rawValue: 16), automaticTextOnly = Self(rawValue: 32) }
    public struct Subject: Hashable, Sendable { public let bounds: CGRect; @MainActor public var image: UIImage { get async throws { throw VNError(.unsupportedRequest) } } }
    public weak var delegate: (any ImageAnalysisInteractionDelegate)?
    public private(set) weak var view: UIView?
    public var analysis: ImageAnalysis?, preferredInteractionTypes: InteractionTypes = [], isSupplementaryInterfaceHidden = false, selectableItemsHighlighted = false, allowLongPressForDataDetectorsInTextMode = true, supplementaryInterfaceContentInsets = UIEdgeInsets.zero, supplementaryInterfaceFont: UIFont?, highlightedSubjects: Set<Subject> = []
    public override init() { super.init() }
    public convenience init(_ d: any ImageAnalysisInteractionDelegate) { self.init(); delegate = d }
    public var activeInteractionTypes: InteractionTypes { [] }
    public var hasActiveTextSelection: Bool { false }
    public var selectedText: String { "" }
    public var text: String { "" }
    public var contentsRect: CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) }
    public var liveTextButtonVisible: Bool { false }
    public var subjects: Set<Subject> { get async { [] } }
    public func subject(at p: CGPoint) async -> Subject? { nil }
    public func image(for s: Set<Subject>) async throws -> UIImage { throw VNError(.unsupportedRequest) }
    public func willMove(to v: UIView?) {}
    public func didMove(to v: UIView?) { view = v }
    public func setContentsRectNeedsUpdate() {}
    public func setSupplementaryInterfaceHidden(_ h: Bool, animated: Bool) { isSupplementaryInterfaceHidden = h }
    public func resetTextSelection() {}
    public func hasInteractiveItem(at p: CGPoint) -> Bool { false }
    public func hasText(at p: CGPoint) -> Bool { false }
    public func hasDataDetector(at p: CGPoint) -> Bool { false }
    public func hasSupplementaryInterface(at p: CGPoint) -> Bool { false }
    public func analysisHasText(at p: CGPoint) -> Bool { false }
}
