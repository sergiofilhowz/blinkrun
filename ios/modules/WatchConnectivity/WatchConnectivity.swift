@_exported import Foundation

// A watch that belongs to this phone. There is none, as with a simulator that isn't paired: a session opens, and says so.

public let WCErrorDomain = "WCErrorDomain"
public struct WCError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("WCErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = WCError; case genericError = 7001, sessionNotSupported, sessionMissingDelegate, sessionNotActivated, deviceNotPaired, watchAppNotInstalled, notReachable, invalidParameter, payloadTooLarge, payloadUnsupportedTypes, messageReplyFailed, messageReplyTimedOut, fileAccessDenied, deliveryFailed, insufficientSpace, sessionInactive, transferTimedOut, companionAppNotInstalled, watchOnlyApp }
    public static var errorDomain: String { WCErrorDomain }
}
@_foreign("WCSessionActivationState") public enum WCSessionActivationState: Int, Sendable { case notActivated, inactive, activated }
public protocol WCSessionDelegate: NSObjectProtocol {
    func session(_ s: WCSession, activationDidCompleteWith: WCSessionActivationState, error: (any Error)?)
    func sessionDidBecomeInactive(_ s: WCSession)
    func sessionDidDeactivate(_ s: WCSession)
    func sessionWatchStateDidChange(_ s: WCSession)
    func sessionReachabilityDidChange(_ s: WCSession)
    func session(_ s: WCSession, didReceiveMessage: [String: Any])
    func session(_ s: WCSession, didReceiveMessage: [String: Any], replyHandler: @escaping ([String: Any]) -> Void)
    func session(_ s: WCSession, didReceiveMessageData: Data)
    func session(_ s: WCSession, didReceiveMessageData: Data, replyHandler: @escaping (Data) -> Void)
    func session(_ s: WCSession, didReceiveApplicationContext: [String: Any])
    func session(_ s: WCSession, didFinish: WCSessionUserInfoTransfer, error: (any Error)?)
    func session(_ s: WCSession, didReceiveUserInfo: [String: Any])
    func session(_ s: WCSession, didFinish: WCSessionFileTransfer, error: (any Error)?)
    func session(_ s: WCSession, didReceive: WCSessionFile)
}
extension WCSessionDelegate {
    public func sessionWatchStateDidChange(_ s: WCSession) {}
    public func sessionReachabilityDidChange(_ s: WCSession) {}
    public func session(_ s: WCSession, didReceiveMessage: [String: Any]) {}
    public func session(_ s: WCSession, didReceiveMessage: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {}
    public func session(_ s: WCSession, didReceiveMessageData: Data) {}
    public func session(_ s: WCSession, didReceiveMessageData: Data, replyHandler: @escaping (Data) -> Void) {}
    public func session(_ s: WCSession, didReceiveApplicationContext: [String: Any]) {}
    public func session(_ s: WCSession, didFinish: WCSessionUserInfoTransfer, error: (any Error)?) {}
    public func session(_ s: WCSession, didReceiveUserInfo: [String: Any]) {}
    public func session(_ s: WCSession, didFinish: WCSessionFileTransfer, error: (any Error)?) {}
    public func session(_ s: WCSession, didReceive: WCSessionFile) {}
}
open class WCSessionFile: NSObject, @unchecked Sendable { public let fileURL: URL, metadata: [String: Any]?; init(_ u: URL, _ m: [String: Any]?) { (fileURL, metadata) = (u, m) } }
// Under way for good, as its own word goes, also once its end was told.
open class WCSessionUserInfoTransfer: NSObject, @unchecked Sendable { public let userInfo: [String: Any]; open var isTransferring: Bool { true }; open var isCurrentComplicationInfo: Bool { false }; init(_ u: [String: Any]) { userInfo = u }; open func cancel() {} }
open class WCSessionFileTransfer: NSObject, @unchecked Sendable { public let file: WCSessionFile, progress = Progress(totalUnitCount: 1); open var isTransferring: Bool { true }; init(_ f: WCSessionFile) { file = f }; open func cancel() {} }
open class WCSession: NSObject, @unchecked Sendable {
    private static let one = WCSession()
    open class var `default`: WCSession { one }
    open class func isSupported() -> Bool { true }
    private override init() {}
    private let queue = DispatchQueue(label: "com.apple.watchconnectivity")
    open weak var delegate: (any WCSessionDelegate)?
    open private(set) var activationState = WCSessionActivationState.notActivated
    open func activate() {
        guard let d = delegate else { return }
        queue.async { self.activationState = .activated; d.session(self, activationDidCompleteWith: .activated, error: nil) }
    }
    open var isPaired: Bool { false }
    open var isWatchAppInstalled: Bool { false }
    open var isComplicationEnabled: Bool { false }
    open var remainingComplicationUserInfoTransfers: Int { activationState == .activated ? 50 : 0 }
    open var watchDirectoryURL: URL? { nil }
    open var isReachable: Bool { false }
    open var hasContentPending: Bool { false }
    open var applicationContext: [String: Any] { [:] }
    open var receivedApplicationContext: [String: Any] { [:] }
    open var outstandingUserInfoTransfers: [WCSessionUserInfoTransfer] { [] }
    open var outstandingFileTransfers: [WCSessionFileTransfer] { [] }
    private var wrong: WCError { activationState == .activated ? WCError(.deviceNotPaired, userInfo: [NSLocalizedDescriptionKey: "Device is not paired."]) : WCError(.sessionNotActivated, userInfo: [NSLocalizedDescriptionKey: "WatchConnectivity session has not been activated."]) }
    open func sendMessage(_ m: [String: Any], replyHandler: (([String: Any]) -> Void)?, errorHandler: ((any Error) -> Void)? = nil) { nonisolated(unsafe) let f = errorHandler; queue.async { f?(self.wrong) } }
    open func sendMessageData(_ d: Data, replyHandler: ((Data) -> Void)?, errorHandler: ((any Error) -> Void)? = nil) { nonisolated(unsafe) let f = errorHandler; queue.async { f?(self.wrong) } }
    open func updateApplicationContext(_ c: [String: Any]) throws { throw wrong }
    @discardableResult open func transferUserInfo(_ u: [String: Any] = [:]) -> WCSessionUserInfoTransfer { let t = WCSessionUserInfoTransfer(u); queue.async { self.delegate?.session(self, didFinish: t, error: self.wrong) }; return t }
    @discardableResult open func transferCurrentComplicationUserInfo(_ u: [String: Any] = [:]) -> WCSessionUserInfoTransfer { transferUserInfo(u) }
    @discardableResult open func transferFile(_ u: URL, metadata: [String: Any]?) -> WCSessionFileTransfer { let t = WCSessionFileTransfer(WCSessionFile(u, metadata)); queue.async { self.delegate?.session(self, didFinish: t, error: self.wrong) }; return t }
}
