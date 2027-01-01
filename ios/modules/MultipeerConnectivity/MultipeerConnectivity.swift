@_exported import Foundation
import Synchronization
@_exported import UIKit

// Others close by. Those of this same app find each other, as in a test with two sessions; over the air nobody is looked for.

public let MCErrorDomain = "MCErrorDomain", kMCSessionMinimumNumberOfPeers = 2, kMCSessionMaximumNumberOfPeers = 8
public struct MCError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("MCErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = MCError; case unknown, notConnected, invalidParameter, unsupported, timedOut, cancelled, unavailable }
    public static var errorDomain: String { MCErrorDomain }
}
@_foreign("MCSessionSendDataMode") public enum MCSessionSendDataMode: Int, Sendable { case reliable, unreliable }
@_foreign("MCSessionState") public enum MCSessionState: Int, Sendable { case notConnected, connecting, connected }
@_foreign("MCEncryptionPreference") public enum MCEncryptionPreference: Int, Sendable { case optional, required, none }

open class MCPeerID: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public class var supportsSecureCoding: Bool { true }
    public let displayName: String
    private let id: UUID
    public init(displayName: String) { precondition(!displayName.isEmpty && displayName.utf8.count <= 63, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Invalid displayName passed to MCPeerID'"); (self.displayName, id) = (displayName, UUID()) }
    public required init?(coder c: NSCoder) { guard let n = c.decodeObject(forKey: "displayName") as? String, let i = (c.decodeObject(forKey: "id") as? String).flatMap({ UUID(uuidString: $0) }) else { return nil }; (displayName, id) = (n, i) }
    open func encode(with c: NSCoder) { c.encode(displayName, forKey: "displayName"); c.encode(id.uuidString, forKey: "id") }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? MCPeerID)?.id == id }
    open override var hash: Int { id.hashValue }
    open override var description: String { "<MCPeerID: \(Unmanaged.passUnretained(self).toOpaque()) DisplayName = \(displayName)>" }
}

/// Who is to be found, and what is on its way
private final class Air: @unchecked Sendable {
    static let shared = Air()
    let lock = NSRecursiveLock(), queue = DispatchQueue(label: "com.apple.MultipeerConnectivity")
    struct Weak<T: AnyObject> { weak var it: T? }
    var advertisers: [Weak<MCNearbyServiceAdvertiser>] = [], browsers: [Weak<MCNearbyServiceBrowser>] = []
    func add(_ a: MCNearbyServiceAdvertiser) { let all = lock.withLock { advertisers.append(Weak(it: a)); return browsers.compactMap(\.it) }; for b in all { meet(b, a) } }
    func add(_ b: MCNearbyServiceBrowser) { let all = lock.withLock { browsers.append(Weak(it: b)); return advertisers.compactMap(\.it) }; for a in all { meet(b, a) } }
    func drop(_ a: MCNearbyServiceAdvertiser) { let all = lock.withLock { advertisers.removeAll { $0.it == nil || $0.it === a }; return browsers.compactMap(\.it) }; for b in all where b.serviceType == a.serviceType && b.myPeerID != a.myPeerID { queue.asyncAfter(deadline: .now() + 1) { b.delegate?.browser(b, lostPeer: a.myPeerID) } } }
    func drop(_ b: MCNearbyServiceBrowser) { lock.withLock { browsers.removeAll { $0.it == nil || $0.it === b } } }
    private func meet(_ b: MCNearbyServiceBrowser, _ a: MCNearbyServiceAdvertiser) { if b.serviceType == a.serviceType, b.myPeerID != a.myPeerID { queue.async { b.delegate?.browser(b, foundPeer: a.myPeerID, withDiscoveryInfo: a.discoveryInfo) } } }
    func advertiser(_ p: MCPeerID, _ t: String) -> MCNearbyServiceAdvertiser? { lock.withLock { advertisers.compactMap(\.it).first { $0.myPeerID == p && $0.serviceType == t } } }
}
private func check(_ t: String) { precondition((1...15).contains(t.utf8.count) && t.utf8.allSatisfy { (97...122).contains($0) || (48...57).contains($0) || $0 == 45 }, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Invalid serviceType passed to MCNearbyService'") }

public protocol MCNearbyServiceAdvertiserDelegate: NSObjectProtocol { func advertiser(_ a: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer: MCPeerID, withContext: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void); func advertiser(_ a: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer: any Error) }
extension MCNearbyServiceAdvertiserDelegate { public func advertiser(_ a: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer: any Error) {} }
open class MCNearbyServiceAdvertiser: NSObject, @unchecked Sendable {
    public let myPeerID: MCPeerID, discoveryInfo: [String: String]?, serviceType: String
    open weak var delegate: (any MCNearbyServiceAdvertiserDelegate)?
    public init(peer: MCPeerID, discoveryInfo: [String: String]?, serviceType: String) { check(serviceType); (myPeerID, self.discoveryInfo, self.serviceType) = (peer, discoveryInfo, serviceType) }
    open func startAdvertisingPeer() { _noted("MultipeerConnectivity finds only who is in this same app"); Air.shared.add(self) }
    open func stopAdvertisingPeer() { Air.shared.drop(self) }
}
public protocol MCNearbyServiceBrowserDelegate: NSObjectProtocol { func browser(_ b: MCNearbyServiceBrowser, foundPeer: MCPeerID, withDiscoveryInfo: [String: String]?); func browser(_ b: MCNearbyServiceBrowser, lostPeer: MCPeerID); func browser(_ b: MCNearbyServiceBrowser, didNotStartBrowsingForPeers: any Error) }
extension MCNearbyServiceBrowserDelegate { public func browser(_ b: MCNearbyServiceBrowser, didNotStartBrowsingForPeers: any Error) {} }
open class MCNearbyServiceBrowser: NSObject, @unchecked Sendable {
    public let myPeerID: MCPeerID, serviceType: String
    open weak var delegate: (any MCNearbyServiceBrowserDelegate)?
    public init(peer: MCPeerID, serviceType: String) { check(serviceType); (myPeerID, self.serviceType) = (peer, serviceType) }
    open func startBrowsingForPeers() { _noted("MultipeerConnectivity finds only who is in this same app"); Air.shared.add(self) }
    open func stopBrowsingForPeers() { Air.shared.drop(self) }
    open func invitePeer(_ p: MCPeerID, to s: MCSession, withContext c: Data?, timeout: TimeInterval) {
        guard let a = Air.shared.advertiser(p, serviceType) else { return Air.shared.queue.async { s.tell(p, .notConnected) } }
        let once = Mutex(false)
        func end(_ yes: Bool, _ other: MCSession?) {
            guard once.withLock({ let was = $0; $0 = true; return !was }) else { return }
            if yes, let other { Air.shared.queue.async { other.tell(self.myPeerID, .connecting); s.tell(p, .connecting); s.join(other) } } else { s.tell(p, .notConnected) }
        }
        Air.shared.queue.async { a.delegate?.advertiser(a, didReceiveInvitationFromPeer: self.myPeerID, withContext: c, invitationHandler: end) }
        Air.shared.queue.asyncAfter(deadline: .now() + (timeout > 0 ? timeout : 30)) { end(false, nil) }
    }
}

public protocol MCSessionDelegate: NSObjectProtocol {
    func session(_ s: MCSession, peer: MCPeerID, didChange: MCSessionState)
    func session(_ s: MCSession, didReceive: Data, fromPeer: MCPeerID)
    func session(_ s: MCSession, didReceive: InputStream, withName: String, fromPeer: MCPeerID)
    func session(_ s: MCSession, didStartReceivingResourceWithName: String, fromPeer: MCPeerID, with: Progress)
    func session(_ s: MCSession, didFinishReceivingResourceWithName: String, fromPeer: MCPeerID, at: URL?, withError: (any Error)?)
    func session(_ s: MCSession, didReceiveCertificate: [Any]?, fromPeer: MCPeerID, certificateHandler: @escaping (Bool) -> Void)
}
extension MCSessionDelegate { public func session(_ s: MCSession, didReceiveCertificate: [Any]?, fromPeer: MCPeerID, certificateHandler f: @escaping (Bool) -> Void) { f(true) } }
open class MCSession: NSObject, @unchecked Sendable {
    public let myPeerID: MCPeerID, securityIdentity: [Any]?, encryptionPreference: MCEncryptionPreference
    open weak var delegate: (any MCSessionDelegate)?
    private var others: [MCPeerID: Air.Weak<MCSession>] = [:], order: [MCPeerID] = []
    public convenience init(peer: MCPeerID) { self.init(peer: peer, securityIdentity: nil, encryptionPreference: .optional) }
    public init(peer: MCPeerID, securityIdentity: [Any]?, encryptionPreference: MCEncryptionPreference) { (myPeerID, self.securityIdentity, self.encryptionPreference) = (peer, securityIdentity, encryptionPreference) }
    open var connectedPeers: [MCPeerID] { Air.shared.lock.withLock { order } }
    fileprivate func tell(_ p: MCPeerID, _ s: MCSessionState) { delegate?.session(self, peer: p, didChange: s) }
    private func has(_ o: MCSession) { Air.shared.lock.withLock { if others.updateValue(Air.Weak(it: o), forKey: o.myPeerID) == nil { order.append(o.myPeerID) } } }
    /// Who joins is joined to all that are there.
    fileprivate func join(_ o: MCSession) {
        let mine = Air.shared.lock.withLock { [self] + others.values.compactMap(\.it) }, theirs = Air.shared.lock.withLock { [o] + o.others.values.compactMap(\.it) }
        for a in mine { for b in theirs where a !== b { a.has(b); b.has(a); b.tell(a.myPeerID, .connected); a.tell(b.myPeerID, .connected) } }
    }
    private func at(_ p: [MCPeerID]) throws -> [MCSession] {
        guard !p.isEmpty else { throw MCError(.invalidParameter) }
        let all = Air.shared.lock.withLock { p.map { others[$0]?.it } }, lost = zip(p, all).filter { $1 == nil }.map(\.0.displayName)
        guard lost.isEmpty else { throw NSError(domain: "MCSession", code: 1, userInfo: [NSLocalizedDescriptionKey: "Peers (\n    \(lost.joined(separator: ",\n    "))\n) not connected"]) }
        return all.compactMap { $0 }
    }
    open func send(_ d: Data, toPeers p: [MCPeerID], with: MCSessionSendDataMode) throws { for o in try at(p) { Air.shared.queue.async { o.delegate?.session(o, didReceive: d, fromPeer: self.myPeerID) } } }
    open func disconnect() {
        let all = Air.shared.lock.withLock { let a = others.values.compactMap(\.it); (others, order) = ([:], []); for o in a { o.others[myPeerID] = nil; o.order.removeAll { $0 == myPeerID } }; return a }
        for o in all { Air.shared.queue.async { self.tell(o.myPeerID, .notConnected); o.tell(self.myPeerID, .notConnected) } }
    }
    @discardableResult open func sendResource(at u: URL, withName n: String, toPeer p: MCPeerID, withCompletionHandler done: (@Sendable ((any Error)?) -> Void)? = nil) -> Progress? {
        let progress = Progress(totalUnitCount: 1)
        guard let o = try? at([p])[0] else { Air.shared.queue.async { done?(MCError(.notConnected)) }; return nil }
        Air.shared.queue.async {
            o.delegate?.session(o, didStartReceivingResourceWithName: n, fromPeer: self.myPeerID, with: progress)
            let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            do { try FileManager.default.copyItem(at: u, to: to); progress.completedUnitCount = 1; o.delegate?.session(o, didFinishReceivingResourceWithName: n, fromPeer: self.myPeerID, at: to, withError: nil); done?(nil) }
            catch { o.delegate?.session(o, didFinishReceivingResourceWithName: n, fromPeer: self.myPeerID, at: nil, withError: error); done?(error) }
        }
        return progress
    }
    open func startStream(withName: String, toPeer p: MCPeerID) throws -> OutputStream { _ = try at([p]); unready("a stream to another phone") }
    open func nearbyConnectionData(forPeer: MCPeerID, withCompletionHandler f: @escaping (Data?, (any Error)?) -> Void) { f(nil, MCError(.unavailable)) }
    open func connectPeer(_ p: MCPeerID, withNearbyConnectionData: Data) {}
    open func cancelConnectPeer(_ p: MCPeerID) {}
}

public protocol MCAdvertiserAssistantDelegate: NSObjectProtocol {}
/// It asks the person whether who calls may come in.
open class MCAdvertiserAssistant: NSObject, MCNearbyServiceAdvertiserDelegate, @unchecked Sendable {
    public let session: MCSession, discoveryInfo: [String: String]?, serviceType: String
    open weak var delegate: (any MCAdvertiserAssistantDelegate)?
    private let own: MCNearbyServiceAdvertiser
    public init(serviceType: String, discoveryInfo: [String: String]?, session: MCSession) { (self.serviceType, self.discoveryInfo, self.session, own) = (serviceType, discoveryInfo, session, MCNearbyServiceAdvertiser(peer: session.myPeerID, discoveryInfo: discoveryInfo, serviceType: serviceType)); super.init(); own.delegate = self }
    open func start() { own.startAdvertisingPeer() }
    open func stop() { own.stopAdvertisingPeer() }
    public func advertiser(_ a: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer p: MCPeerID, withContext: Data?, invitationHandler f: @escaping (Bool, MCSession?) -> Void) {
        guard let show = _Permissions.show else { return f(true, session) }
        let app = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "", s = session
        nonisolated(unsafe) let f = f
        DispatchQueue.main.async { show("nearby", app, "“\(p.displayName)” wants to connect.", ["Decline", "Accept"]) { f($0 == 1, s) } }
    }
}
@MainActor @preconcurrency public protocol MCBrowserViewControllerDelegate: NSObjectProtocol { func browserViewControllerDidFinish(_ c: MCBrowserViewController); func browserViewControllerWasCancelled(_ c: MCBrowserViewController) }
@MainActor @preconcurrency open class MCBrowserViewController: UIViewController {
    public let browser: MCNearbyServiceBrowser?, session: MCSession
    open weak var delegate: (any MCBrowserViewControllerDelegate)?
    open var minimumNumberOfPeers = kMCSessionMinimumNumberOfPeers, maximumNumberOfPeers = kMCSessionMaximumNumberOfPeers
    public init(serviceType: String, session: MCSession) { (browser, self.session) = (MCNearbyServiceBrowser(peer: session.myPeerID, serviceType: serviceType), session); super.init(nibName: nil, bundle: nil) }
    public init(browser: MCNearbyServiceBrowser, session: MCSession) { (self.browser, self.session) = (browser, session); super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { unready("a controller out of a nib") }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the system's list of phones close by") }
}
