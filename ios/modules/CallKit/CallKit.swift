@_exported import Foundation
import AVFAudio
import UIKit

// Calls that an app makes and takes, in the phone's own way. A simulator refuses all of them, also to an app that says `voip`: whoever provides
// calls is reset, nothing that is asked for is done, and there never is a call to be seen.

public let CXErrorDomain = "com.apple.CallKit.error", CXErrorDomainIncomingCall = "com.apple.CallKit.error.incomingcall", CXErrorDomainRequestTransaction = "com.apple.CallKit.error.requesttransaction", CXErrorDomainCallDirectoryManager = "com.apple.CallKit.error.calldirectorymanager"
public struct CXErrorCodeIncomingCallError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CXErrorCodeIncomingCallError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CXErrorCodeIncomingCallError; case unknown, unentitled, callUUIDAlreadyExists, filteredByDoNotDisturb, filteredByBlockList, filteredDuringRestrictedSharingMode, callIsProtected, filteredBySensitiveParticipants }
    public static var errorDomain: String { CXErrorDomainIncomingCall }
}
public struct CXErrorCodeRequestTransactionError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CXErrorCodeRequestTransactionError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = CXErrorCodeRequestTransactionError; case unknown, unentitled, unknownCallProvider, emptyTransaction, unknownCallUUID, callUUIDAlreadyExists, invalidAction, maximumCallGroupsReached, callIsProtected }
    public static var errorDomain: String { CXErrorDomainRequestTransaction }
}
@_foreign("CXCallEndedReason") public enum CXCallEndedReason: Int, Sendable { case failed = 1, remoteEnded, unanswered, answeredElsewhere, declinedElsewhere }
open class CXHandle: NSObject, NSCopying, @unchecked Sendable {
    @_foreign("CXHandleType") public enum HandleType: Int, Sendable { case generic = 1, phoneNumber, emailAddress }
    public let type: HandleType, value: String
    public init(type: HandleType, value: String) { (self.type, self.value) = (type, value) }
    public func copy(with: NSZone? = nil) -> Any { self }
    open func isEqual(to h: CXHandle) -> Bool { type == h.type && value == h.value }
    open override func isEqual(_ o: Any?) -> Bool { (o as? CXHandle).map(isEqual(to:)) ?? false }
    open override var hash: Int { value.hashValue }
}
open class CXCallUpdate: NSObject, NSCopying, @unchecked Sendable {
    public override init() {}
    open var remoteHandle: CXHandle?, localizedCallerName: String?, supportsHolding = true, supportsGrouping = true, supportsUngrouping = true, supportsDTMF = true, hasVideo = false
    public func copy(with: NSZone? = nil) -> Any { let u = CXCallUpdate(); (u.remoteHandle, u.localizedCallerName, u.supportsHolding, u.supportsGrouping, u.supportsUngrouping, u.supportsDTMF, u.hasVideo) = (remoteHandle, localizedCallerName, supportsHolding, supportsGrouping, supportsUngrouping, supportsDTMF, hasVideo); return u }
}
open class CXCall: NSObject, @unchecked Sendable { public let uuid: UUID, isOutgoing: Bool; open internal(set) var isOnHold = false, hasConnected = false, hasEnded = false; init(_ u: UUID, _ out: Bool) { (uuid, isOutgoing) = (u, out) }; open func isEqual(to c: CXCall) -> Bool { uuid == c.uuid } }
open class CXAction: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public class var supportsSecureCoding: Bool { true }
    public let uuid = UUID(), timeoutDate = Date(timeIntervalSinceNow: 60)
    open private(set) var isComplete = false
    public override init() {}
    public required init?(coder: NSCoder) {}
    open func encode(with: NSCoder) {}
    public func copy(with: NSZone? = nil) -> Any { self }
    open func fulfill() { isComplete = true }
    open func fail() { isComplete = true }
}
open class CXCallAction: CXAction, @unchecked Sendable { public let callUUID: UUID; public init(call: UUID) { callUUID = call; super.init() }; public required init?(coder: NSCoder) { nil } }
open class CXStartCallAction: CXCallAction, @unchecked Sendable { open var handle: CXHandle, contactIdentifier: String?, isVideo = false; public init(call: UUID, handle: CXHandle) { self.handle = handle; super.init(call: call) }; public required init?(coder: NSCoder) { nil }; open func fulfill(withDateStarted: Date) { fulfill() } }
open class CXAnswerCallAction: CXCallAction, @unchecked Sendable { open func fulfill(withDateConnected: Date) { fulfill() } }
open class CXEndCallAction: CXCallAction, @unchecked Sendable { open func fulfill(withDateEnded: Date) { fulfill() } }
open class CXSetHeldCallAction: CXCallAction, @unchecked Sendable { open var isOnHold: Bool; public init(call: UUID, onHold: Bool) { isOnHold = onHold; super.init(call: call) }; public required init?(coder: NSCoder) { nil } }
open class CXSetMutedCallAction: CXCallAction, @unchecked Sendable { open var isMuted: Bool; public init(call: UUID, muted: Bool) { isMuted = muted; super.init(call: call) }; public required init?(coder: NSCoder) { nil } }
open class CXSetGroupCallAction: CXCallAction, @unchecked Sendable { open var callUUIDToGroupWith: UUID?; public init(call: UUID, callUUIDToGroupWith: UUID?) { self.callUUIDToGroupWith = callUUIDToGroupWith; super.init(call: call) }; public required init?(coder: NSCoder) { nil } }
open class CXPlayDTMFCallAction: CXCallAction, @unchecked Sendable { @_foreign("CXPlayDTMFCallActionType") public enum ActionType: Int, Sendable { case singleTone = 1, softPause, hardPause }; open var digits: String, type: ActionType; public init(call: UUID, digits: String, type: ActionType) { (self.digits, self.type) = (digits, type); super.init(call: call) }; public required init?(coder: NSCoder) { nil } }
open class CXTransaction: NSObject, @unchecked Sendable {
    public let uuid = UUID()
    open private(set) var actions: [CXAction]
    open var isComplete: Bool { actions.allSatisfy(\.isComplete) }
    public init(actions: [CXAction] = []) { self.actions = actions }
    public convenience init(action: CXAction) { self.init(actions: [action]) }
    open func addAction(_ a: CXAction) { actions.append(a) }
}
open class CXProviderConfiguration: NSObject, NSCopying, @unchecked Sendable {
    public let localizedName: String?
    public override init() { localizedName = nil }
    public init(localizedName n: String) { localizedName = n }
    open var ringtoneSound: String?, iconTemplateImageData: Data?, maximumCallGroups = 2, maximumCallsPerCallGroup = 5, includesCallsInRecents = true, supportsVideo = false, supportedHandleTypes: Set<CXHandle.HandleType> = []
    public func copy(with: NSZone? = nil) -> Any { self }
}

public protocol CXCallObserverDelegate: NSObjectProtocol { func callObserver(_ o: CXCallObserver, callChanged: CXCall) }
open class CXCallObserver: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open var calls: [CXCall] { [] }
    open func setDelegate(_ d: (any CXCallObserverDelegate)?, queue q: DispatchQueue?) {}
}
public protocol CXProviderDelegate: NSObjectProtocol {
    func providerDidReset(_ p: CXProvider)
    func providerDidBegin(_ p: CXProvider)
    func provider(_ p: CXProvider, execute: CXTransaction) -> Bool
    func provider(_ p: CXProvider, perform: CXStartCallAction)
    func provider(_ p: CXProvider, perform: CXAnswerCallAction)
    func provider(_ p: CXProvider, perform: CXEndCallAction)
    func provider(_ p: CXProvider, perform: CXSetHeldCallAction)
    func provider(_ p: CXProvider, perform: CXSetMutedCallAction)
    func provider(_ p: CXProvider, perform: CXSetGroupCallAction)
    func provider(_ p: CXProvider, perform: CXPlayDTMFCallAction)
    func provider(_ p: CXProvider, timedOutPerforming: CXAction)
    func provider(_ p: CXProvider, didActivate: AVAudioSession)
    func provider(_ p: CXProvider, didDeactivate: AVAudioSession)
}
extension CXProviderDelegate {
    public func providerDidBegin(_ p: CXProvider) {}
    public func provider(_ p: CXProvider, execute: CXTransaction) -> Bool { false }
    public func provider(_ p: CXProvider, perform a: CXStartCallAction) { a.fulfill() }
    public func provider(_ p: CXProvider, perform a: CXAnswerCallAction) { a.fulfill() }
    public func provider(_ p: CXProvider, perform a: CXEndCallAction) { a.fulfill() }
    public func provider(_ p: CXProvider, perform a: CXSetHeldCallAction) { a.fulfill() }
    public func provider(_ p: CXProvider, perform a: CXSetMutedCallAction) { a.fulfill() }
    public func provider(_ p: CXProvider, perform a: CXSetGroupCallAction) { a.fulfill() }
    public func provider(_ p: CXProvider, perform a: CXPlayDTMFCallAction) { a.fulfill() }
    public func provider(_ p: CXProvider, timedOutPerforming: CXAction) {}
    public func provider(_ p: CXProvider, didActivate: AVAudioSession) {}
    public func provider(_ p: CXProvider, didDeactivate: AVAudioSession) {}
}
open class CXProvider: NSObject, @unchecked Sendable {
    open var configuration: CXProviderConfiguration
    private weak var delegate: (any CXProviderDelegate)?
    private var queue = DispatchQueue.main, isGone = false
    public init(configuration: CXProviderConfiguration) { self.configuration = configuration; super.init() }
    open var pendingTransactions: [CXTransaction] { [] }
    open func setDelegate(_ d: (any CXProviderDelegate)?, queue q: DispatchQueue?) { (delegate, queue) = (d, q ?? .main) }
    /// With the first word about a call it turns out that there is nobody to talk to.
    private func goes() { guard !isGone else { return }; isGone = true; _noted("CallKit: there are no calls in a simulator"); queue.async { self.delegate?.providerDidReset(self) } }
    open func reportNewIncomingCall(with u: UUID, update: CXCallUpdate, completion f: @escaping @Sendable ((any Error)?) -> Void) { goes(); queue.async { f(NSError(domain: CXErrorDomain, code: 0)) } }
    open func reportNewIncomingCall(with u: UUID, update: CXCallUpdate) async throws { goes(); throw NSError(domain: CXErrorDomain, code: 0) }
    open func reportCall(with u: UUID, updated: CXCallUpdate) { goes() }
    open func reportCall(with u: UUID, endedAt: Date?, reason: CXCallEndedReason) { goes() }
    open func reportOutgoingCall(with u: UUID, startedConnectingAt: Date?) { goes() }
    open func reportOutgoingCall(with u: UUID, connectedAt: Date?) { goes() }
    open func invalidate() {}
}
open class CXCallController: NSObject, @unchecked Sendable {
    public let callObserver = CXCallObserver()
    private let queue: DispatchQueue
    public init(queue: DispatchQueue) { self.queue = queue }
    public override convenience init() { self.init(queue: .main) }
    open func request(_ t: CXTransaction, completion f: @escaping @Sendable ((any Error)?) -> Void) { queue.async { f(CXErrorCodeRequestTransactionError(.unentitled)) } }
    open func request(_ t: CXTransaction) async throws { throw CXErrorCodeRequestTransactionError(.unentitled) }
    open func requestTransaction(with a: [CXAction], completion f: @escaping @Sendable ((any Error)?) -> Void) { request(CXTransaction(actions: a), completion: f) }
    open func requestTransaction(with a: CXAction, completion f: @escaping @Sendable ((any Error)?) -> Void) { request(CXTransaction(action: a), completion: f) }
}
open class CXCallDirectoryManager: NSObject, @unchecked Sendable {
    @_foreign("CXCallDirectoryEnabledStatus") public enum EnabledStatus: Int, Sendable { case unknown, disabled, enabled }
    private static let one = CXCallDirectoryManager()
    open class var sharedInstance: CXCallDirectoryManager { one }
    open func reloadExtension(withIdentifier: String, completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { DispatchQueue.global().async { f?(NSError(domain: CXErrorDomainCallDirectoryManager, code: 6)) } }
    open func getEnabledStatusForExtension(withIdentifier: String, completionHandler f: @escaping @Sendable (EnabledStatus, (any Error)?) -> Void) { DispatchQueue.global().async { f(.disabled, nil) } }
    open func openSettings(completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { unready("the phone's own settings") }
}
open class CXCallDirectoryExtensionContext: NSExtensionContext, @unchecked Sendable {
    open var isIncremental: Bool { false }
    open func addBlockingEntry(withNextSequentialPhoneNumber: Int64) {}
    open func addIdentificationEntry(withNextSequentialPhoneNumber: Int64, label: String) {}
    open func completeRequest(completionHandler f: ((Bool) -> Void)? = nil) { f?(false) }
}
open class CXCallDirectoryProvider: NSObject, @unchecked Sendable { public override init() {}; open func beginRequest(with: CXCallDirectoryExtensionContext) {} }
