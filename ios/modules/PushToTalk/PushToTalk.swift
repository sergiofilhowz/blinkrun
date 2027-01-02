@_exported import AVFAudio
@_exported import Foundation
@_exported import UIKit

// Talking while a button is held, through the system. A simulator has no channel to talk in: nobody may join one.

public let PTChannelErrorDomain = "PTChannelErrorDomain", PTInstantiationErrorDomain = "PTInstantiationErrorDomain"
@_foreign public enum PTServiceStatus: Int, Sendable { case ready, connecting, unavailable }
@_foreign public enum PTTransmissionMode: Int, Sendable { case fullDuplex, halfDuplex, listenOnly }
@_foreign public enum PTChannelJoinReason: Int, Sendable { case developerRequest, channelRestoration }
@_foreign public enum PTChannelLeaveReason: Int, Sendable { case unknown, userRequest, developerRequest, systemPolicy }
@_foreign public enum PTChannelTransmitRequestSource: Int, Sendable { case unknown, userRequest, developerRequest, handsfreeButton }
public struct PTInstantiationError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; public static var errorDomain: String { PTInstantiationErrorDomain }; @_foreign("PTInstantiationError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = PTInstantiationError; case unknown, invalidPlatform, missingBackgroundMode, missingPushServerEnvironment, missingEntitlement, instantiationAlreadyInProgress } }
open class PTParticipant: NSObject, @unchecked Sendable { public let name: String, image: UIImage?; public init(name n: String, image i: UIImage?) { (name, image) = (n, i) } }
open class PTChannelDescriptor: NSObject, @unchecked Sendable { public let name: String, image: UIImage?; public init(name n: String, image i: UIImage?) { (name, image) = (n, i) } }
open class PTPushResult: NSObject, @unchecked Sendable { override init() {}; public static let leaveChannel = PTPushResult(); open class func activeRemoteParticipant(_ p: PTParticipant) -> PTPushResult { PTPushResult() } }
public protocol PTChannelManagerDelegate: NSObjectProtocol {
    func channelManager(_ m: PTChannelManager, didJoinChannel c: UUID, reason: PTChannelJoinReason)
    func channelManager(_ m: PTChannelManager, didLeaveChannel c: UUID, reason: PTChannelLeaveReason)
    func channelManager(_ m: PTChannelManager, channelUUID c: UUID, didBeginTransmittingFrom s: PTChannelTransmitRequestSource)
    func channelManager(_ m: PTChannelManager, channelUUID c: UUID, didEndTransmittingFrom s: PTChannelTransmitRequestSource)
    func channelManager(_ m: PTChannelManager, receivedEphemeralPushToken t: Data)
    func incomingPushResult(channelManager m: PTChannelManager, channelUUID c: UUID, pushPayload p: [String: Any]) -> PTPushResult
    func channelManager(_ m: PTChannelManager, didActivate s: AVAudioSession)
    func channelManager(_ m: PTChannelManager, didDeactivate s: AVAudioSession)
    func channelManager(_ m: PTChannelManager, failedToJoinChannel c: UUID, error e: any Error)
}
extension PTChannelManagerDelegate { public func channelManager(_ m: PTChannelManager, failedToJoinChannel c: UUID, error e: any Error) {} }
public protocol PTChannelRestorationDelegate: NSObjectProtocol { func channelDescriptor(restoredChannelUUID c: UUID) -> PTChannelDescriptor }
open class PTChannelManager: NSObject, @unchecked Sendable {
    override init() {}
    public let activeChannelUUID: UUID? = nil
    open class func channelManager(delegate d: any PTChannelManagerDelegate, restorationDelegate r: any PTChannelRestorationDelegate) async throws -> PTChannelManager { throw PTInstantiationError(.invalidPlatform) }
    open func requestJoinChannel(channelUUID c: UUID, descriptor d: PTChannelDescriptor) {}
    open func requestBeginTransmitting(channelUUID c: UUID) {}
    open func stopTransmitting(channelUUID c: UUID) {}
    open func leaveChannel(channelUUID c: UUID) {}
    open func setTransmissionMode(_ t: PTTransmissionMode, channelUUID c: UUID) async throws {}
    open func setServiceStatus(_ s: PTServiceStatus, channelUUID c: UUID) async throws {}
    open func setActiveRemoteParticipant(_ p: PTParticipant?, channelUUID c: UUID) async throws {}
}
