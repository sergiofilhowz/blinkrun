@_exported import Foundation

// What is felt when an app knocks. A simulator has nothing to knock with, and says so when an engine is made.

public let CoreHapticsErrorDomain = "com.apple.CoreHaptics", CHHapticTimeImmediate: TimeInterval = 0
public struct CHHapticError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CHHapticErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CHHapticError; case engineNotRunning = -4805, operationNotPermitted = -4806, engineStartTimeout = -4808, notSupported = -4809, serverInitFailed = -4810, serverInterrupted = -4811, invalidPatternPlayer = -4812, invalidPatternData = -4813, invalidPatternDictionary = -4814, invalidAudioSession = -4815, invalidEngineParameter = -4816, invalidParameterType = -4820, invalidEventType = -4821, invalidEventTime = -4822, invalidEventDuration = -4823, invalidAudioResource = -4824, resourceNotAvailable = -4825, badEventEntry = -4830, badParameterEntry = -4831, invalidTime = -4840, fileNotFound = -4851, insufficientPower = -4897, unknownError = -4898, memoryError = -4899 }
    public static var errorDomain: String { CoreHapticsErrorDomain }
}
public protocol CHHapticDeviceCapability { var supportsHaptics: Bool { get }; var supportsAudio: Bool { get } }
private struct None: CHHapticDeviceCapability { let supportsHaptics = false, supportsAudio = true }
open class CHHapticEventParameter: NSObject, @unchecked Sendable { @_foreign public struct ID: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let hapticIntensity = Self(rawValue: "HapticIntensity"), hapticSharpness = Self(rawValue: "HapticSharpness"), attackTime = Self(rawValue: "AttackTime"), decayTime = Self(rawValue: "DecayTime"), releaseTime = Self(rawValue: "ReleaseTime"), sustained = Self(rawValue: "Sustained"), audioVolume = Self(rawValue: "AudioVolume"), audioPitch = Self(rawValue: "AudioPitch"), audioPan = Self(rawValue: "AudioPan"), audioBrightness = Self(rawValue: "AudioBrightness") }; public let parameterID: ID; open var value: Float; public init(parameterID: ID, value: Float) { (self.parameterID, self.value) = (parameterID, value) } }
open class CHHapticDynamicParameter: NSObject, @unchecked Sendable { @_foreign public struct ID: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let hapticIntensityControl = Self(rawValue: "HapticIntensityControl"), hapticSharpnessControl = Self(rawValue: "HapticSharpnessControl"), hapticAttackTimeControl = Self(rawValue: "HapticAttackTimeControl"), hapticDecayTimeControl = Self(rawValue: "HapticDecayTimeControl"), hapticReleaseTimeControl = Self(rawValue: "HapticReleaseTimeControl"), audioVolumeControl = Self(rawValue: "AudioVolumeControl"), audioPanControl = Self(rawValue: "AudioPanControl"), audioPitchControl = Self(rawValue: "AudioPitchControl"), audioBrightnessControl = Self(rawValue: "AudioBrightnessControl") }; public let parameterID: ID; open var value: Float, relativeTime: TimeInterval; public init(parameterID: ID, value: Float, relativeTime: TimeInterval) { (self.parameterID, self.value, self.relativeTime) = (parameterID, value, relativeTime) } }
open class CHHapticParameterCurve: NSObject, @unchecked Sendable { open class ControlPoint: NSObject, @unchecked Sendable { open var relativeTime: TimeInterval, value: Float; public init(relativeTime: TimeInterval, value: Float) { (self.relativeTime, self.value) = (relativeTime, value) } }; public let parameterID: CHHapticDynamicParameter.ID, controlPoints: [ControlPoint]; open var relativeTime: TimeInterval; public init(parameterID: CHHapticDynamicParameter.ID, controlPoints: [ControlPoint], relativeTime: TimeInterval) { (self.parameterID, self.controlPoints, self.relativeTime) = (parameterID, controlPoints, relativeTime) } }
public typealias CHHapticAudioResourceID = UInt
open class CHHapticEvent: NSObject, @unchecked Sendable {
    @_foreign public struct EventType: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let hapticTransient = Self(rawValue: "HapticTransient"), hapticContinuous = Self(rawValue: "HapticContinuous"), audioContinuous = Self(rawValue: "AudioContinuous"), audioCustom = Self(rawValue: "AudioCustom") }
    public let type: EventType, eventParameters: [CHHapticEventParameter]
    open var relativeTime: TimeInterval, duration: TimeInterval
    public init(eventType: EventType, parameters: [CHHapticEventParameter], relativeTime: TimeInterval, duration: TimeInterval = 0) { (type, eventParameters, self.relativeTime, self.duration) = (eventType, parameters, relativeTime, duration) }
    public init(audioResourceID: CHHapticAudioResourceID, parameters: [CHHapticEventParameter], relativeTime: TimeInterval, duration: TimeInterval = 0) { (type, eventParameters, self.relativeTime, self.duration) = (.audioCustom, parameters, relativeTime, duration) }
}
open class CHHapticPattern: NSObject, @unchecked Sendable {
    public struct Key: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let version = Self(rawValue: "Version"), pattern = Self(rawValue: "Pattern"), event = Self(rawValue: "Event"), eventType = Self(rawValue: "EventType"), time = Self(rawValue: "Time"), eventDuration = Self(rawValue: "EventDuration"), eventParameters = Self(rawValue: "EventParameters"), parameterID = Self(rawValue: "ParameterID"), parameterValue = Self(rawValue: "ParameterValue"), parameterCurve = Self(rawValue: "ParameterCurve") }
    private let events: [CHHapticEvent]
    private static func check(_ e: [CHHapticEvent]) throws { for one in e { if one.relativeTime < 0 { throw CHHapticError(.invalidEventTime) }; if one.type == .hapticContinuous, one.duration < 0 || one.duration > 30 { throw CHHapticError(.invalidEventDuration) } } }
    public init(events: [CHHapticEvent], parameters: [CHHapticDynamicParameter]) throws { try Self.check(events); self.events = events }
    public init(events: [CHHapticEvent], parameterCurves: [CHHapticParameterCurve]) throws { try Self.check(events); self.events = events }
    public init(dictionary: [Key: Any]) throws { guard let all = dictionary[.pattern] as? [[Key: Any]] else { throw CHHapticError(.invalidPatternDictionary) }; events = all.compactMap { $0[.event] as? [Key: Any] }.map { CHHapticEvent(eventType: $0[.eventType] as? CHHapticEvent.EventType ?? .hapticTransient, parameters: [], relativeTime: $0[.time] as? TimeInterval ?? 0, duration: $0[.eventDuration] as? TimeInterval ?? 0) } }
    public init(contentsOf u: URL) throws { guard let d = try? Data(contentsOf: u), let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let all = o["Pattern"] as? [[String: Any]] else { throw CHHapticError(.fileNotFound) }; events = all.compactMap { $0["Event"] as? [String: Any] }.map { CHHapticEvent(eventType: .init(rawValue: $0["EventType"] as? String ?? ""), parameters: [], relativeTime: $0["Time"] as? TimeInterval ?? 0, duration: $0["EventDuration"] as? TimeInterval ?? 0) } }
    open var duration: TimeInterval { events.map { $0.relativeTime + $0.duration }.max() ?? 0 }
    open func exportDictionary() throws -> [Key: Any] { [.version: 1.0, .pattern: events.map { [Key.event: [Key.eventType: $0.type.rawValue, .time: $0.relativeTime, .eventDuration: $0.duration] as [Key: Any]] }] }
}
public protocol CHHapticPatternPlayer: AnyObject { func start(atTime: TimeInterval) throws; func stop(atTime: TimeInterval) throws; func sendParameters(_ p: [CHHapticDynamicParameter], atTime: TimeInterval) throws; func scheduleParameterCurve(_ c: CHHapticParameterCurve, atTime: TimeInterval) throws; func cancel() throws; var isMuted: Bool { get set } }
public protocol CHHapticAdvancedPatternPlayer: CHHapticPatternPlayer { func pause(atTime: TimeInterval) throws; func resume(atTime: TimeInterval) throws; func seek(toOffset: TimeInterval) throws; var loopEnabled: Bool { get set }; var loopEnd: TimeInterval { get set }; var playbackRate: Float { get set }; var completionHandler: ((any Error)?) -> Void { get set } }
open class CHHapticEngine: NSObject, @unchecked Sendable {
    @_foreign public enum StoppedReason: Int, Sendable { case audioSessionInterrupt = 1, applicationSuspended, idleTimeout, notifyWhenFinished, engineDestroyed, gameControllerDisconnect, systemError = -1 }
    @_foreign public enum FinishedAction: Int, Sendable { case stopEngine = 1, leaveEngineRunning }
    open class func capabilitiesForHardware() -> any CHHapticDeviceCapability { None() }
    public override init() { super.init() }
    public init(audioSession: Any? = nil) throws { throw CHHapticError(.invalidAudioSession) }
    open var currentTime: TimeInterval { ProcessInfo.processInfo.systemUptime }
    open var stoppedHandler: (StoppedReason) -> Void = { _ in }, resetHandler: () -> Void = {}, playsHapticsOnly = false, playsAudioOnly = false, isMutedForAudio = false, isMutedForHaptics = false, isAutoShutdownEnabled = false
    open func start() throws { throw CHHapticError(.notSupported) }
    open func start(completionHandler f: (((any Error)?) -> Void)?) { DispatchQueue.global().async { f?(CHHapticError(.notSupported)) } }
    open func start() async throws { throw CHHapticError(.notSupported) }
    open func stop(completionHandler f: (((any Error)?) -> Void)? = nil) { f?(nil) }
    open func stop() async throws {}
    open func notifyWhenPlayersFinished(finishedHandler: @escaping ((any Error)?) -> FinishedAction) {}
    open func makePlayer(with: CHHapticPattern) throws -> any CHHapticPatternPlayer { throw CHHapticError(.notSupported) }
    open func makeAdvancedPlayer(with: CHHapticPattern) throws -> any CHHapticAdvancedPatternPlayer { throw CHHapticError(.notSupported) }
    open func registerAudioResource(_ u: URL, options: [AnyHashable: Any] = [:]) throws -> CHHapticAudioResourceID { throw CHHapticError(.notSupported) }
    open func playPattern(from u: URL) throws { throw CHHapticError(.notSupported) }
    open func playPattern(from d: Data) throws { throw CHHapticError(.notSupported) }
}
