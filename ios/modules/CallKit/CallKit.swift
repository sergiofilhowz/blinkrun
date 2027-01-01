@_exported import Foundation
@_exported import AVFAudio
import UIKit

// Calls that an app makes and takes, in the phone's own way. A simulator takes the app's word for its own calls; the screen of a call that
// comes in isn't drawn, which is said once.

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
    fileprivate var ended: ((CXAction, Bool) -> Void)?
    public override init() {}
    public required init?(coder: NSCoder) {}
    open func encode(with: NSCoder) {}
    public func copy(with: NSZone? = nil) -> Any { self }
    private func end(_ well: Bool) { guard !isComplete else { return }; isComplete = true; ended?(self, well) }
    open func fulfill() { end(true) }
    open func fail() { end(false) }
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
    public override init() {}
    public init(localizedName: String) {}
    open var localizedName: String? { Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String }
    open var ringtoneSound: String?, iconTemplateImageData: Data?, maximumCallGroups = 2, maximumCallsPerCallGroup = 5, includesCallsInRecents = true, supportsVideo = false, supportedHandleTypes: Set<CXHandle.HandleType> = []
    public func copy(with: NSZone? = nil) -> Any { self }
}

/// The calls there are, for all who ask
final class Calls: @unchecked Sendable {
    static let shared = Calls()
    private let lock = NSRecursiveLock()
    private var all: [CXCall] = [], watchers: [() -> CXCallObserver?] = []
    private weak var provider: CXProvider?
    var calls: [CXCall] { lock.withLock { all } }
    subscript(_ u: UUID) -> CXCall? { lock.withLock { all.first { $0.uuid == u } } }
    func watch(_ o: CXCallObserver) { lock.withLock { watchers.append { [weak o] in o } } }
    func answers(_ p: CXProvider) { lock.withLock { provider = p } }
    var who: CXProvider? { lock.withLock { provider } }
    func add(_ c: CXCall) { lock.withLock { all.append(c) }; changed(c) }
    func end(_ c: CXCall) { c.hasEnded = true; lock.withLock { all.removeAll { $0 === c } }; changed(c) }
    func changed(_ c: CXCall) { for o in lock.withLock({ watchers.compactMap { $0() } }) { o.tell(c) } }
}
public protocol CXCallObserverDelegate: NSObjectProtocol { func callObserver(_ o: CXCallObserver, callChanged: CXCall) }
open class CXCallObserver: NSObject, @unchecked Sendable {
    private weak var delegate: (any CXCallObserverDelegate)?
    private var queue = DispatchQueue.main
    public override init() { super.init(); Calls.shared.watch(self) }
    open var calls: [CXCall] { Calls.shared.calls }
    open func setDelegate(_ d: (any CXCallObserverDelegate)?, queue q: DispatchQueue?) { (delegate, queue) = (d, q ?? .main) }
    func tell(_ c: CXCall) { queue.async { self.delegate?.callObserver(self, callChanged: c) } }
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
    private var queue = DispatchQueue.main, waiting: [CXTransaction] = []
    public init(configuration: CXProviderConfiguration) { self.configuration = configuration; super.init(); Calls.shared.answers(self) }
    open var pendingTransactions: [CXTransaction] { waiting.filter { !$0.isComplete } }
    open func setDelegate(_ d: (any CXProviderDelegate)?, queue q: DispatchQueue?) { (delegate, queue) = (d, q ?? .main); queue.async { self.delegate?.providerDidBegin(self) } }
    open func reportNewIncomingCall(with u: UUID, update: CXCallUpdate, completion f: @escaping @Sendable ((any Error)?) -> Void) {
        guard Calls.shared[u] == nil else { return queue.async { f(CXErrorCodeIncomingCallError(.callUUIDAlreadyExists)) } }
        _noted("The phone's screen for a call that comes in isn't drawn: answer or end it by a CXTransaction")
        Calls.shared.add(CXCall(u, false))
        queue.async { f(nil) }
    }
    open func reportNewIncomingCall(with u: UUID, update: CXCallUpdate) async throws { try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in reportNewIncomingCall(with: u, update: update) { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } } }
    open func reportCall(with u: UUID, updated: CXCallUpdate) {}
    open func reportCall(with u: UUID, endedAt: Date?, reason: CXCallEndedReason) { if let c = Calls.shared[u] { Calls.shared.end(c) } }
    open func reportOutgoingCall(with u: UUID, startedConnectingAt: Date?) {}
    open func reportOutgoingCall(with u: UUID, connectedAt: Date?) { if let c = Calls.shared[u] { c.hasConnected = true; Calls.shared.changed(c) } }
    open func invalidate() { for c in Calls.shared.calls { Calls.shared.end(c) }; queue.async { self.delegate?.providerDidReset(self) } }
    fileprivate func perform(_ t: CXTransaction) {
        waiting.append(t)
        for a in t.actions { a.ended = { [weak self] a, well in if well { self?.done(a) } } }
        queue.async { [self] in
            guard let d = delegate, !d.provider(self, execute: t) else { return }
            for a in t.actions {
                switch a {
                case let a as CXStartCallAction: d.provider(self, perform: a)
                case let a as CXAnswerCallAction: d.provider(self, perform: a)
                case let a as CXEndCallAction: d.provider(self, perform: a)
                case let a as CXSetHeldCallAction: d.provider(self, perform: a)
                case let a as CXSetMutedCallAction: d.provider(self, perform: a)
                case let a as CXSetGroupCallAction: d.provider(self, perform: a)
                case let a as CXPlayDTMFCallAction: d.provider(self, perform: a)
                default: break
                }
            }
        }
    }
    private func done(_ a: CXAction) {
        guard let a = a as? CXCallAction, let c = Calls.shared[a.callUUID] else { return }
        switch a {
        case is CXAnswerCallAction: c.hasConnected = true; Calls.shared.changed(c); sound(true)
        case is CXStartCallAction: sound(true)
        case is CXEndCallAction: Calls.shared.end(c); sound(false)
        case let a as CXSetHeldCallAction: c.isOnHold = a.isOnHold; Calls.shared.changed(c)
        default: break
        }
    }
    private func sound(_ on: Bool) { queue.async { [self] in if on { delegate?.provider(self, didActivate: .sharedInstance()) } else { delegate?.provider(self, didDeactivate: .sharedInstance()) } } }
}
open class CXCallController: NSObject, @unchecked Sendable {
    public let callObserver = CXCallObserver()
    private let queue: DispatchQueue
    public init(queue: DispatchQueue) { self.queue = queue }
    public override convenience init() { self.init(queue: .main) }
    private func wrong(_ t: CXTransaction) -> CXErrorCodeRequestTransactionError? {
        if t.actions.isEmpty { return .init(.emptyTransaction) }
        if Calls.shared.who == nil { return .init(.unknownCallProvider) }
        for case let a as CXCallAction in t.actions { if a is CXStartCallAction { if Calls.shared[a.callUUID] != nil { return .init(.callUUIDAlreadyExists) } } else if Calls.shared[a.callUUID] == nil { return .init(.unknownCallUUID) } }
        return nil
    }
    open func request(_ t: CXTransaction, completion f: @escaping @Sendable ((any Error)?) -> Void) {
        if let e = wrong(t) { return queue.async { f(e) } }
        for case let a as CXStartCallAction in t.actions { Calls.shared.add(CXCall(a.callUUID, true)) }
        queue.async { f(nil) }
        Calls.shared.who?.perform(t)
    }
    open func request(_ t: CXTransaction) async throws { try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in request(t) { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } } }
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
