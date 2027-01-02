import Foundation

// How an app says what its sound is for. A simulator has the speaker and the microphone of the computer under it and nothing else, and what an app would rather have is kept, read back, and changes nothing. Nobody hears the sound, so no other app's is made softer or silent.

public let AVAudioSessionInterruptionTypeKey = "AVAudioSessionInterruptionTypeKey", AVAudioSessionInterruptionOptionKey = "AVAudioSessionInterruptionOptionKey", AVAudioSessionInterruptionReasonKey = "AVAudioSessionInterruptionReasonKey", AVAudioSessionRouteChangeReasonKey = "AVAudioSessionRouteChangeReasonKey", AVAudioSessionRouteChangePreviousRouteKey = "AVAudioSessionRouteChangePreviousRouteKey", AVAudioSessionSilenceSecondaryAudioHintTypeKey = "AVAudioSessionSilenceSecondaryAudioHintTypeKey"
public final class AVAudioSessionChannelDescription: NSObject, @unchecked Sendable {
    public let channelName: String, owningPortUID: String, channelNumber: Int, channelLabel: UInt32
    init(_ n: String, _ u: String, _ i: Int) { (channelName, owningPortUID, channelNumber, channelLabel) = (n, u, i, 0xFFFF_FFFF) }
}
/// One of several microphones in the same place. A simulator's has none to choose from.
public final class AVAudioSessionDataSourceDescription: NSObject, @unchecked Sendable {
    public let dataSourceID = NSNumber(value: 0), dataSourceName = "", location: AVAudioSession.Location? = nil, orientation: AVAudioSession.Orientation? = nil, supportedPolarPatterns: [AVAudioSession.PolarPattern]? = nil, selectedPolarPattern: AVAudioSession.PolarPattern? = nil, preferredPolarPattern: AVAudioSession.PolarPattern? = nil
    override init() {}
    public func setPreferredPolarPattern(_ p: AVAudioSession.PolarPattern?) throws { throw AVAudioSession.fault(.badParam) }
}
public final class AVAudioSessionPortDescription: NSObject, @unchecked Sendable {
    public let portType: AVAudioSession.Port, portName: String, uid: String, channels: [AVAudioSessionChannelDescription]?
    init(_ t: AVAudioSession.Port, _ n: String) { (portType, portName, uid, channels) = (t, n, n, [AVAudioSessionChannelDescription(n + " 1", n, 1)]) }
    public var hasHardwareVoiceCallProcessing: Bool { false }
    public var isSpatialAudioEnabled: Bool { false }
    public var dataSources: [AVAudioSessionDataSourceDescription]? { nil }
    public var selectedDataSource: AVAudioSessionDataSourceDescription? { nil }
    public var preferredDataSource: AVAudioSessionDataSourceDescription? { nil }
    public func setPreferredDataSource(_ d: AVAudioSessionDataSourceDescription?) throws {}
    public override func isEqual(_ o: Any?) -> Bool { (o as? AVAudioSessionPortDescription).map { $0.portType == portType && $0.uid == uid } ?? false }
    public override var hash: Int { uid.hashValue }
}
public final class AVAudioSessionRouteDescription: NSObject, @unchecked Sendable { public let inputs: [AVAudioSessionPortDescription], outputs: [AVAudioSessionPortDescription]; init(_ i: [AVAudioSessionPortDescription], _ o: [AVAudioSessionPortDescription]) { (inputs, outputs) = (i, o) } }
public final class AVAudioSession: NSObject, @unchecked Sendable {
    @_foreign public struct Category: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let ambient = Self(rawValue: "AVAudioSessionCategoryAmbient"), soloAmbient = Self(rawValue: "AVAudioSessionCategorySoloAmbient"), playback = Self(rawValue: "AVAudioSessionCategoryPlayback"), record = Self(rawValue: "AVAudioSessionCategoryRecord"), playAndRecord = Self(rawValue: "AVAudioSessionCategoryPlayAndRecord"), multiRoute = Self(rawValue: "AVAudioSessionCategoryMultiRoute") }
    @_foreign public struct Mode: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let `default` = Self(rawValue: "AVAudioSessionModeDefault"), voiceChat = Self(rawValue: "AVAudioSessionModeVoiceChat"), videoChat = Self(rawValue: "AVAudioSessionModeVideoChat"), moviePlayback = Self(rawValue: "AVAudioSessionModeMoviePlayback"), measurement = Self(rawValue: "AVAudioSessionModeMeasurement"), spokenAudio = Self(rawValue: "AVAudioSessionModeSpokenAudio"), videoRecording = Self(rawValue: "AVAudioSessionModeVideoRecording"), gameChat = Self(rawValue: "AVAudioSessionModeGameChat"), voicePrompt = Self(rawValue: "AVAudioSessionModeVoicePrompt"), raw = Self(rawValue: "AVAudioSessionModeRaw"), dualRoute = Self(rawValue: "AVAudioSessionModeDualRoute"), shortFormVideo = Self(rawValue: "AVAudioSessionModeShortFormVideo") }
    @_foreign public struct CategoryOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let mixWithOthers = Self(rawValue: 1), duckOthers = Self(rawValue: 2), allowBluetoothHFP = Self(rawValue: 4), allowBluetooth = Self(rawValue: 4), defaultToSpeaker = Self(rawValue: 8), interruptSpokenAudioAndMixWithOthers = Self(rawValue: 17), allowBluetoothA2DP = Self(rawValue: 32), allowAirPlay = Self(rawValue: 64), overrideMutedMicrophoneInterruption = Self(rawValue: 128), bluetoothHighQualityRecording = Self(rawValue: 1 << 19) }
    @_foreign public struct SetActiveOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let notifyOthersOnDeactivation = Self(rawValue: 1) }
    @_foreign public struct InterruptionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let shouldResume = Self(rawValue: 1) }
    @_foreign public enum InterruptionType: UInt, Sendable { case ended, began }
    @_foreign public enum InterruptionReason: UInt, Sendable { case `default`, appWasSuspended, builtInMicMuted, sceneWasBackgrounded, routeDisconnected, deviceUnauthenticated }
    @_foreign public enum SilenceSecondaryAudioHintType: UInt, Sendable { case end, begin }
    @_foreign public enum RouteSharingPolicy: UInt, Sendable { case `default`, longFormAudio, independent, longFormVideo; public static let longForm = longFormAudio }
    @_foreign public enum PromptStyle: UInt, Sendable { case none = 0x6E6F6E65, short = 0x73687274, normal = 0x6E726D6C }
    @_foreign public enum RenderingMode: Int, Sendable { case notApplicable, monoStereo, surround, spatialAudio, dolbyAudio, dolbyAtmos }
    @_foreign public enum StereoOrientation: Int, Sendable { case none, portrait, portraitUpsideDown, landscapeRight, landscapeLeft }
    @_foreign public enum IOType: UInt, Sendable { case notSpecified, aggregated }
    @_foreign public struct Location: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let upper = Self(rawValue: "Upper"), lower = Self(rawValue: "Lower") }
    @_foreign public struct Orientation: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let top = Self(rawValue: "Top"), bottom = Self(rawValue: "Bottom"), front = Self(rawValue: "Front"), back = Self(rawValue: "Back"), left = Self(rawValue: "Left"), right = Self(rawValue: "Right") }
    @_foreign public struct PolarPattern: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let omnidirectional = Self(rawValue: "Omnidirectional"), cardioid = Self(rawValue: "Cardioid"), subcardioid = Self(rawValue: "Subcardioid"), stereo = Self(rawValue: "Stereo") }
    /// Their numbers are four letters each.
    @_foreign public enum ErrorCode: Int, Sendable { case none = 0, mediaServicesFailed = 0x6D737276, isBusy = 0x21616374, incompatibleCategory = 0x21636174, cannotInterruptOthers = 0x21696E74, missingEntitlement = 0x656E743F, siriIsRecording = 0x73697269, cannotStartPlaying = 0x21706C61, cannotStartRecording = 0x21726563, badParam = -50, insufficientPriority = 0x21707269, resourceNotAvailable = 0x21726573, unspecified = 0x77686174, expiredSession = 0x21736573, sessionNotActive = 0x696E6163 }
    static func fault(_ c: ErrorCode) -> NSError { NSError(domain: NSOSStatusErrorDomain, code: c.rawValue) }
    @_foreign public enum RouteChangeReason: UInt, Sendable { case unknown, newDeviceAvailable, oldDeviceUnavailable, categoryChange, override, wakeFromSleep = 6, noSuitableRouteForCategory, routeConfigurationChange }
    @_foreign public enum PortOverride: UInt, Sendable { case none, speaker = 0x73706B72 }
    @_foreign public enum RecordPermission: UInt, Sendable { case undetermined = 0x756E6474, denied = 0x64656E79, granted = 0x67726E74 }
    @_foreign public struct Port: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let builtInMic = Self(rawValue: "MicrophoneBuiltIn"), headsetMic = Self(rawValue: "MicrophoneWired"), builtInSpeaker = Self(rawValue: "Speaker"), builtInReceiver = Self(rawValue: "Receiver"), headphones = Self(rawValue: "Headphones"), bluetoothA2DP = Self(rawValue: "BluetoothA2DPOutput"), bluetoothHFP = Self(rawValue: "BluetoothHFP"), bluetoothLE = Self(rawValue: "BluetoothLE"), airPlay = Self(rawValue: "AirPlay"), carAudio = Self(rawValue: "CarAudio"), HDMI = Self(rawValue: "HDMIOutput"), lineOut = Self(rawValue: "LineOut"), usbAudio = Self(rawValue: "USBAudio"), lineIn = Self(rawValue: "LineIn"), virtual = Self(rawValue: "Virtual"), PCI = Self(rawValue: "PCI"), fireWire = Self(rawValue: "FireWire"), displayPort = Self(rawValue: "DisplayPort"), AVB = Self(rawValue: "AVB"), thunderbolt = Self(rawValue: "Thunderbolt"), continuityMicrophone = Self(rawValue: "ContinuityMicrophone") }

    private static let one = AVAudioSession()
    public class func sharedInstance() -> AVAudioSession { one }
    public var availableCategories: [Category] { [.ambient, .soloAmbient, .playback, .record, .playAndRecord, .multiRoute] }
    public var availableModes: [Mode] { [.default, .voiceChat, .videoChat, .gameChat, .videoRecording, .measurement, .moviePlayback, .spokenAudio, .voicePrompt] }
    public private(set) var category = Category.soloAmbient, mode = Mode.default, categoryOptions: CategoryOptions = [], routeSharingPolicy = RouteSharingPolicy.default, isActive = false
    public func setCategory(_ c: Category) throws { (category, mode, categoryOptions, routeSharingPolicy) = (c, .default, [], .default) }
    public func setCategory(_ c: Category, options o: CategoryOptions) throws { (category, mode, categoryOptions, routeSharingPolicy) = (c, .default, o, .default) }
    public func setCategory(_ c: Category, mode m: Mode, options o: CategoryOptions = []) throws { (category, mode, categoryOptions, routeSharingPolicy) = (c, m, o, .default) }
    public func setCategory(_ c: Category, mode m: Mode, policy p: RouteSharingPolicy, options o: CategoryOptions = []) throws { (category, mode, categoryOptions, routeSharingPolicy) = (c, m, o, p) }
    public func setMode(_ m: Mode) throws { mode = m }
    public func setActive(_ on: Bool, options: SetActiveOptions = []) throws { isActive = on }
    public func activate(options: SetActiveOptions = []) async throws -> Bool { isActive = true; return true }
    public func prepareRouteSelectionForPlayback() async -> (Bool, Int) { (true, 0) }

    // MARK: What an app would rather have

    public private(set) var preferredSampleRate = 0.0, preferredIOBufferDuration: TimeInterval = 0, preferredInputNumberOfChannels = 0, preferredOutputNumberOfChannels = 0, preferredInput: AVAudioSessionPortDescription?, preferredInputOrientation = StereoOrientation.none
    public private(set) var allowHapticsAndSystemSoundsDuringRecording = false, prefersNoInterruptionsFromSystemAlerts = false, prefersInterruptionOnRouteDisconnect = true, prefersEchoCancelledInput = false, supportsMultichannelContent = false
    public func setPreferredSampleRate(_ r: Double) throws { preferredSampleRate = r }
    public func setPreferredIOBufferDuration(_ t: TimeInterval) throws { preferredIOBufferDuration = t }
    public func setPreferredInputNumberOfChannels(_ n: Int) throws { preferredInputNumberOfChannels = n }
    public func setPreferredOutputNumberOfChannels(_ n: Int) throws { preferredOutputNumberOfChannels = n }
    public func setPreferredInput(_ p: AVAudioSessionPortDescription?) throws { preferredInput = p }
    public func setPreferredInputOrientation(_ o: StereoOrientation) throws { preferredInputOrientation = o }
    public func setAllowHapticsAndSystemSoundsDuringRecording(_ on: Bool) throws { allowHapticsAndSystemSoundsDuringRecording = on }
    public func setPrefersNoInterruptionsFromSystemAlerts(_ on: Bool) throws { prefersNoInterruptionsFromSystemAlerts = on }
    public func setPrefersInterruptionOnRouteDisconnect(_ on: Bool) throws { prefersInterruptionOnRouteDisconnect = on }
    public func setPrefersEchoCancelledInput(_ on: Bool) throws { prefersEchoCancelledInput = on }
    public func setSupportsMultichannelContent(_ on: Bool) throws { supportsMultichannelContent = on }
    public func setAggregatedIOPreference(_ t: IOType) throws {}
    public func overrideOutputAudioPort(_ p: PortOverride) throws { isLoud = p == .speaker }
    private var isLoud = false

    // MARK: What there is

    public var availableInputs: [AVAudioSessionPortDescription]? { [AVAudioSessionPortDescription(.builtInMic, "iPhone Microphone")] }
    public var currentRoute: AVAudioSessionRouteDescription {
        let isNear = category == .playAndRecord && !isLoud && !categoryOptions.contains(.defaultToSpeaker)
        return AVAudioSessionRouteDescription(category == .record || category == .playAndRecord ? availableInputs! : [], [isNear ? AVAudioSessionPortDescription(.builtInReceiver, "Receiver") : AVAudioSessionPortDescription(.builtInSpeaker, "Speaker")])
    }
    public var inputDataSources: [AVAudioSessionDataSourceDescription]? { nil }
    public var inputDataSource: AVAudioSessionDataSourceDescription? { nil }
    public var outputDataSources: [AVAudioSessionDataSourceDescription]? { nil }
    public var outputDataSource: AVAudioSessionDataSourceDescription? { nil }
    public func setInputDataSource(_ d: AVAudioSessionDataSourceDescription?) throws {}
    public func setOutputDataSource(_ d: AVAudioSessionDataSourceDescription?) throws {}
    public var inputNumberOfChannels: Int { category == .record || category == .playAndRecord ? 1 : 0 }
    public var maximumInputNumberOfChannels: Int { inputNumberOfChannels }
    public var outputNumberOfChannels: Int { category == .record ? 0 : 2 }
    public var maximumOutputNumberOfChannels: Int { outputNumberOfChannels }
    public var inputOrientation: StereoOrientation { .none }
    public var inputGain: Float { 1 }
    public var isInputGainSettable: Bool { false }
    public func setInputGain(_ g: Float) throws { throw Self.fault(.unspecified) }
    public var outputVolume: Float { 0.5 }
    public var isInputAvailable: Bool { true }
    public var isEchoCancelledInputEnabled: Bool { false }
    public var isEchoCancelledInputAvailable: Bool { false }
    public var isOtherAudioPlaying: Bool { false }
    public var secondaryAudioShouldBeSilencedHint: Bool { false }
    public var promptStyle: PromptStyle { .normal }
    public var renderingMode: RenderingMode { .notApplicable }
    public var sampleRate: Double { 48_000 }
    public var outputLatency: TimeInterval { 0 }
    public var inputLatency: TimeInterval { 0 }
    public var ioBufferDuration: TimeInterval { 0.01 }

    // MARK: The older questions

    public var recordPermission: RecordPermission { switch AVAudioApplication.shared.recordPermission { case .undetermined: .undetermined; case .denied: .denied; case .granted: .granted } }
    public func requestRecordPermission(_ f: @escaping (Bool) -> Void) { AVAudioApplication.requestRecordPermission(completionHandler: f) }

    public static let interruptionNotification = Notification.Name("AVAudioSessionInterruptionNotification"), routeChangeNotification = Notification.Name("AVAudioSessionRouteChangeNotification"), mediaServicesWereResetNotification = Notification.Name("AVAudioSessionMediaServicesWereResetNotification"), mediaServicesWereLostNotification = Notification.Name("AVAudioSessionMediaServicesWereLostNotification"), silenceSecondaryAudioHintNotification = Notification.Name("AVAudioSessionSilenceSecondaryAudioHintNotification")
    public static let spatialPlaybackCapabilitiesChangedNotification = Notification.Name("AVAudioSessionSpatialPlaybackCapabilitiesChangedNotification"), renderingModeChangeNotification = Notification.Name("AVAudioSessionRenderingModeChangeNotification"), renderingCapabilitiesChangeNotification = Notification.Name("AVAudioSessionRenderingCapabilitiesChangeNotification"), availableInputsChangeNotification = Notification.Name("AVAudioSessionAvailableInputsChangeNotification"), outputMuteStateChangeNotification = Notification.Name("AVAudioSessionOutputMuteStateChangeNotification")
}
