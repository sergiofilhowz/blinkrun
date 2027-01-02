@_exported import AVFoundation
@_exported import Foundation

// Words out of speech. Nobody listens here: an app is told that it can't be done now, which is what it hears on a phone without a network
// as well.

@_foreign public enum SFSpeechRecognizerAuthorizationStatus: Int, Sendable { case notDetermined, denied, restricted, authorized }
@_foreign public enum SFSpeechRecognitionTaskHint: Int, Sendable { case unspecified, dictation, search, confirmation }
@_foreign public enum SFSpeechRecognitionTaskState: Int, Sendable { case starting, running, finishing, canceling, completed }
public let SFSpeechErrorDomain = "SFSpeechErrorDomain"
public struct SFSpeechError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; @_foreign("SFSpeechErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = SFSpeechError; case internalServiceError = 1, audioReadFailed = 2, undefinedTemplateClassName = 7, malformedSupplementalModel = 8, timeout = 11, missingParameter = 12 }; public static var errorDomain: String { SFSpeechErrorDomain } }
@objc public protocol SFSpeechRecognizerDelegate: NSObjectProtocol { @objc optional func speechRecognizer(_ r: SFSpeechRecognizer, availabilityDidChange: Bool) }
@objc public protocol SFSpeechRecognitionTaskDelegate: NSObjectProtocol {
    @objc optional func speechRecognitionDidDetectSpeech(_ t: SFSpeechRecognitionTask)
    @objc optional func speechRecognitionTask(_ t: SFSpeechRecognitionTask, didHypothesizeTranscription: SFTranscription)
    @objc optional func speechRecognitionTask(_ t: SFSpeechRecognitionTask, didFinishRecognition: SFSpeechRecognitionResult)
    @objc optional func speechRecognitionTaskFinishedReadingAudio(_ t: SFSpeechRecognitionTask)
    @objc optional func speechRecognitionTaskWasCancelled(_ t: SFSpeechRecognitionTask)
    @objc optional func speechRecognitionTask(_ t: SFSpeechRecognitionTask, didFinishSuccessfully: Bool)
}
open class SFTranscriptionSegment: NSObject, @unchecked Sendable { public let substring = "", substringRange = NSRange(), timestamp = 0.0, duration = 0.0, confidence: Float = 0, alternativeSubstrings: [String] = [], voiceAnalytics: SFVoiceAnalytics? = nil; override init() {} }
open class SFTranscription: NSObject, @unchecked Sendable { public let formattedString = "", segments: [SFTranscriptionSegment] = [], speakingRate = 0.0, averagePauseDuration = 0.0; override init() {} }
open class SFSpeechRecognitionResult: NSObject, @unchecked Sendable { public let bestTranscription = SFTranscription(), transcriptions: [SFTranscription] = [], isFinal = true, speechRecognitionMetadata: SFSpeechRecognitionMetadata? = nil; override init() {} }
/// What is said of a voice as it was heard. Nobody ever has one here, as none is heard.
open class SFSpeechRecognitionMetadata: NSObject, @unchecked Sendable { public let speakingRate = 0.0, averagePauseDuration = 0.0, speechStartTimestamp = 0.0, speechDuration = 0.0, voiceAnalytics: SFVoiceAnalytics? = nil; override init() {} }
open class SFVoiceAnalytics: NSObject, @unchecked Sendable { public let jitter = SFAcousticFeature(), shimmer = SFAcousticFeature(), pitch = SFAcousticFeature(), voicing = SFAcousticFeature(); override init() {} }
open class SFAcousticFeature: NSObject, @unchecked Sendable { public let acousticFeatureValuePerFrame: [Double] = [], frameDuration = 0.0; override init() {} }
open class SFSpeechRecognitionRequest: NSObject, @unchecked Sendable { open var taskHint = SFSpeechRecognitionTaskHint.unspecified, shouldReportPartialResults = true, contextualStrings: [String] = [], requiresOnDeviceRecognition = false, addsPunctuation = false; public override init() { super.init() } }
open class SFSpeechURLRecognitionRequest: SFSpeechRecognitionRequest, @unchecked Sendable { public let url: URL; public init(url: URL) { self.url = url; super.init() } }
open class SFSpeechAudioBufferRecognitionRequest: SFSpeechRecognitionRequest, @unchecked Sendable { open func append(_ b: AVAudioPCMBuffer) {}; open func endAudio() {} }
open class SFSpeechRecognitionTask: NSObject, @unchecked Sendable { open fileprivate(set) var state = SFSpeechRecognitionTaskState.starting, isCancelled = false, isFinishing = false, error: (any Error)?; override init() {}; open func finish() { isFinishing = true }; open func cancel() { (isCancelled, state) = (true, .completed) } }
open class SFSpeechRecognizer: NSObject, @unchecked Sendable {
    private static let languages = ["ar-SA", "ca-ES", "cs-CZ", "da-DK", "de-AT", "de-CH", "de-DE", "el-GR", "en-AU", "en-CA", "en-GB", "en-IN", "en-US", "en-ZA", "es-ES", "es-MX", "es-US", "fi-FI", "fr-BE", "fr-CA", "fr-CH", "fr-FR", "he-IL", "hi-IN", "hr-HR", "hu-HU", "id-ID", "it-CH", "it-IT", "ja-JP", "ko-KR", "ms-MY", "nb-NO", "nl-BE", "nl-NL", "pl-PL", "pt-BR", "pt-PT", "ro-RO", "ru-RU", "sk-SK", "sv-SE", "th-TH", "tr-TR", "uk-UA", "vi-VN", "yue-CN", "zh-CN", "zh-HK", "zh-TW"]
    open class func supportedLocales() -> Set<Locale> { Set(languages.map { Locale(identifier: $0) }) }
    open class func authorizationStatus() -> SFSpeechRecognizerAuthorizationStatus { switch _Permissions.status("speech") { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    open class func requestAuthorization(_ f: @escaping (SFSpeechRecognizerAuthorizationStatus) -> Void) { _Permissions.ask("speech", "Would Like to Access Speech Recognition", reason: "NSSpeechRecognitionUsageDescription", otherwise: true) { yes in DispatchQueue.global().async { f(yes ? .authorized : .denied) } } }
    public let locale: Locale
    /// `SFSpeechRecognizer()` can give nothing, and NSObject's own `init()` can't: so it isn't that one.
    public convenience init?(_own: Void = ()) { self.init(locale: Locale(identifier: "en-US")) }
    public init?(locale l: Locale) { let id = l.identifier.replacingOccurrences(of: "_", with: "-"); guard Self.languages.contains(where: { $0 == id || $0.hasPrefix(id + "-") }) else { return nil }; locale = l }
    open var isAvailable: Bool { false }
    open var supportsOnDeviceRecognition: Bool { get { false } set {} }
    open weak var delegate: (any SFSpeechRecognizerDelegate)?
    open var defaultTaskHint = SFSpeechRecognitionTaskHint.unspecified, queue = OperationQueue.main
    /// What it says with no network and no words of its own on the phone.
    private func fail(_ f: @escaping (any Error) -> Void) -> SFSpeechRecognitionTask { _noted("Speech: nothing that is said is understood here"); let t = SFSpeechRecognitionTask(); queue.addOperation { t.state = .completed; f(NSError(domain: "kAFAssistantErrorDomain", code: 1101, userInfo: [NSLocalizedDescriptionKey: "Speech recognition isn’t available."])) }; return t }
    open func recognitionTask(with r: SFSpeechRecognitionRequest, resultHandler f: @escaping (SFSpeechRecognitionResult?, (any Error)?) -> Void) -> SFSpeechRecognitionTask { fail { f(nil, $0) } }
    open func recognitionTask(with r: SFSpeechRecognitionRequest, delegate d: any SFSpeechRecognitionTaskDelegate) -> SFSpeechRecognitionTask { var t: SFSpeechRecognitionTask!; t = fail { t.error = $0; d.speechRecognitionTask?(t, didFinishSuccessfully: false) }; return t }
}
