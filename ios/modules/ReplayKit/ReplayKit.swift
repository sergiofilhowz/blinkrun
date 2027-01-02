@_exported import AVFoundation
@_exported import Foundation
@_exported import UIKit

// Films of the screen, and the screen for others to see. Nothing here films: as in a simulator, an app is told so when it begins.

public let RPRecordingErrorDomain = "com.apple.ReplayKit.RPRecordingErrorDomain"
public struct RPRecordingError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { RPRecordingErrorDomain }
    @_foreign("RPRecordingErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol {
        public typealias _ErrorType = RPRecordingError
        case codeSuccessful = 0, unknown = -5800, userDeclined = -5801, disabled = -5802, failedToStart = -5803, failed = -5804, insufficientStorage = -5805, interrupted = -5806, contentResize = -5807, broadcastInvalidSession = -5808, systemDormancy = -5809, entitlements = -5810, activePhoneCall = -5811, failedToSave = -5812, carPlay = -5813, failedApplicationConnectionInvalid = -5814, failedApplicationConnectionInterrupted = -5815, failedNoMatchingApplicationContext = -5816, failedMediaServicesFailure = -5817, videoMixingFailure = -5818, broadcastSetupFailed = -5819, failedToObtainURL = -5820, failedIncorrectTimeStamps = -5821, failedToProcessFirstSample = -5822, failedAssetWriterFailedToSave = -5823, failedNoAssetWriter = -5824, failedAssetWriterInWrongState = -5825, failedAssetWriterExportFailed = -5826, failedToRemoveFile = -5827, failedAssetWriterExportCanceled = -5828, attemptToStopNonRecording = -5829, attemptToStartInRecordingState = -5830, photoFailure = -5831, recordingInvalidSession = -5832, failedToStartCaptureStack = -5833, invalidParameter = -5834, filePermissions = -5835, exportClipToURLInProgress = -5836
    }
}
private func cant() -> NSError { NSError(domain: RPRecordingErrorDomain, code: RPRecordingError.Code.failedToStart.rawValue, userInfo: [NSLocalizedDescriptionKey: "Recording failed to start"]) }

@_foreign public enum RPSampleBufferType: Int, Sendable { case video = 1, audioApp, audioMic }
@_foreign public enum RPCameraPosition: Int, Sendable { case front = 1, back }
@MainActor public protocol RPScreenRecorderDelegate: NSObjectProtocol {
    func screenRecorder(_ r: RPScreenRecorder, didStopRecordingWith p: RPPreviewViewController?, error: (any Error)?)
    func screenRecorderDidChangeAvailability(_ r: RPScreenRecorder)
}
extension RPScreenRecorderDelegate {
    public func screenRecorder(_ r: RPScreenRecorder, didStopRecordingWith p: RPPreviewViewController?, error: (any Error)?) {}
    public func screenRecorderDidChangeAvailability(_ r: RPScreenRecorder) {}
}
open class RPScreenRecorder: NSObject, @unchecked Sendable {
    nonisolated(unsafe) private static let only = RPScreenRecorder()
    private override init() {}
    open class func shared() -> RPScreenRecorder { only }
    open weak var delegate: (any RPScreenRecorderDelegate)?
    open var isAvailable: Bool { false }
    open var isRecording: Bool { false }
    open var isMicrophoneEnabled = false, isCameraEnabled = false, cameraPosition = RPCameraPosition.front
    open var cameraPreviewView: UIView? { nil }
    private func fails(_ f: (@Sendable ((any Error)?) -> Void)?) { DispatchQueue.main.async { f?(cant()) } }
    open func startRecording(handler f: (@Sendable ((any Error)?) -> Void)? = nil) { fails(f) }
    open func startRecording() async throws { throw cant() }
    open func startRecording(withMicrophoneEnabled m: Bool, handler f: (@Sendable ((any Error)?) -> Void)? = nil) { fails(f) }
    private var none: NSError { NSError(domain: RPRecordingErrorDomain, code: RPRecordingError.Code.attemptToStopNonRecording.rawValue, userInfo: [NSLocalizedDescriptionKey: "Attempted to stop recording when there is no recording in progress"]) }
    open func stopRecording(handler f: (@Sendable (RPPreviewViewController?, (any Error)?) -> Void)? = nil) { let e = none; DispatchQueue.main.async { f?(nil, e) } }
    open func stopRecording() async throws -> RPPreviewViewController { throw none }
    open func stopRecording(withOutput u: URL, completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { let e = none; DispatchQueue.main.async { f?(e) } }
    open func stopRecording(withOutput u: URL) async throws { throw none }
    open func discardRecording(handler f: @escaping @Sendable () -> Void) { DispatchQueue.main.async { f() } }
    open func discardRecording() async {}
    open func startCapture(handler h: (@Sendable (CMSampleBuffer, RPSampleBufferType, (any Error)?) -> Void)?, completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { fails(f) }
    open func startCapture(handler h: (@Sendable (CMSampleBuffer, RPSampleBufferType, (any Error)?) -> Void)?) async throws { throw cant() }
    open func stopCapture(handler f: (@Sendable ((any Error)?) -> Void)? = nil) { let e = none; DispatchQueue.main.async { f?(e) } }
    open func stopCapture() async throws { throw none }
    open func startClipBuffering(completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { fails(f) }
    open func startClipBuffering() async throws { throw cant() }
    open func stopClipBuffering(completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { let e = none; DispatchQueue.main.async { f?(e) } }
    open func stopClipBuffering() async throws { throw none }
    open func exportClip(to u: URL, duration: TimeInterval, completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { let e = none; DispatchQueue.main.async { f?(e) } }
    open func exportClip(to u: URL, duration: TimeInterval) async throws { throw none }
}
@MainActor public protocol RPPreviewViewControllerDelegate: NSObjectProtocol { func previewControllerDidFinish(_ p: RPPreviewViewController); func previewController(_ p: RPPreviewViewController, didFinishWithActivityTypes: Set<String>) }
extension RPPreviewViewControllerDelegate { public func previewControllerDidFinish(_ p: RPPreviewViewController) {}; public func previewController(_ p: RPPreviewViewController, didFinishWithActivityTypes: Set<String>) {} }
open class RPPreviewViewController: UIViewController { open weak var previewControllerDelegate: (any RPPreviewViewControllerDelegate)? }

// MARK: To others

@MainActor public protocol RPBroadcastActivityViewControllerDelegate: NSObjectProtocol { func broadcastActivityViewController(_ c: RPBroadcastActivityViewController, didFinishWith: RPBroadcastController?, error: (any Error)?) }
open class RPBroadcastActivityViewController: UIViewController {
    open weak var delegate: (any RPBroadcastActivityViewControllerDelegate)?
    open class func load(handler f: @escaping @Sendable (RPBroadcastActivityViewController?, (any Error)?) -> Void) { DispatchQueue.main.async { f(nil, cant()) } }
    open class func load(withPreferredExtension e: String?, handler f: @escaping @Sendable (RPBroadcastActivityViewController?, (any Error)?) -> Void) { load(handler: f) }
}
public protocol RPBroadcastControllerDelegate: NSObjectProtocol { func broadcastController(_ c: RPBroadcastController, didFinishWithError: (any Error)?); func broadcastController(_ c: RPBroadcastController, didUpdateServiceInfo: [String: any NSCoding & NSObjectProtocol]); func broadcastController(_ c: RPBroadcastController, didUpdateBroadcast: URL) }
extension RPBroadcastControllerDelegate { public func broadcastController(_ c: RPBroadcastController, didFinishWithError: (any Error)?) {}; public func broadcastController(_ c: RPBroadcastController, didUpdateServiceInfo: [String: any NSCoding & NSObjectProtocol]) {}; public func broadcastController(_ c: RPBroadcastController, didUpdateBroadcast: URL) {} }
open class RPBroadcastController: NSObject, @unchecked Sendable {
    open weak var delegate: (any RPBroadcastControllerDelegate)?
    open var isBroadcasting: Bool { false }
    open var isPaused: Bool { false }
    open var broadcastURL: URL { URL(fileURLWithPath: "/") }
    open var serviceInfo: [String: any NSCoding & NSObjectProtocol]? { nil }
    open var broadcastExtensionBundleID: String? { nil }
    public override init() {}
    open func startBroadcast(handler f: @escaping @Sendable ((any Error)?) -> Void) { DispatchQueue.main.async { f(cant()) } }
    open func finishBroadcast(handler f: @escaping @Sendable ((any Error)?) -> Void) { DispatchQueue.main.async { f(nil) } }
    open func pauseBroadcast() {}
    open func resumeBroadcast() {}
}
open class RPBroadcastHandler: NSObject, @unchecked Sendable { public override init() {}; open func updateServiceInfo(_ i: [String: any NSCoding & NSObjectProtocol]) {}; open func updateBroadcast(_ u: URL) {} }
open class RPBroadcastSampleHandler: RPBroadcastHandler, @unchecked Sendable {
    open func broadcastStarted(withSetupInfo i: [String: NSObject]?) {}
    open func broadcastPaused() {}
    open func broadcastResumed() {}
    open func broadcastFinished() {}
    open func broadcastAnnotated(withApplicationInfo i: [AnyHashable: Any]) {}
    open func processSampleBuffer(_ b: CMSampleBuffer, with t: RPSampleBufferType) {}
    open func finishBroadcastWithError(_ e: any Error) {}
}
/// The button that opens the system's own list of who films
open class RPSystemBroadcastPickerView: UIView {
    open var preferredExtension: String?, showsMicrophoneButton = true
    private lazy var button = { let b = UIButton(type: .system); b.setImage(UIImage(systemName: "record.circle"), for: .normal); b.addAction(UIAction { _ in _noted("nobody films the screen here") }, for: .touchUpInside); return b }()
    public override init(frame f: CGRect) { super.init(frame: f); button.frame = bounds; button.autoresizingMask = [.flexibleWidth, .flexibleHeight]; addSubview(button) }
    public required init?(coder c: NSCoder) { super.init(coder: c); button.frame = bounds; button.autoresizingMask = [.flexibleWidth, .flexibleHeight]; addSubview(button) }
}
