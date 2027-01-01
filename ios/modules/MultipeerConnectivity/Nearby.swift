import Network

// Being found, and finding.

/// `a-z`, `0-9` and hyphens, up to 15 of them, with a letter among them and no hyphen at an end or beside another
private func check(_ type: String) {
    let b = Array(type.utf8), letters = UInt8(ascii: "a")...UInt8(ascii: "z"), digits = UInt8(ascii: "0")...UInt8(ascii: "9"), hyphen = UInt8(ascii: "-")
    if b.isEmpty || b.count > 15 || !b.contains(where: letters.contains) || !b.allSatisfy({ letters.contains($0) || digits.contains($0) || $0 == hyphen }) || b.first == hyphen || b.last == hyphen || type.contains("--") {
        _raise(.invalidArgumentException, "Invalid serviceType passed: \(type)")
    }
}

@objc public protocol MCNearbyServiceAdvertiserDelegate: NSObjectProtocol {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void)
    @objc optional func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: any Error)
}
open class MCNearbyServiceAdvertiser: NSObject, @unchecked Sendable {
    public let myPeerID: MCPeerID, discoveryInfo: [String: String]?, serviceType: String
    open weak var delegate: (any MCNearbyServiceAdvertiserDelegate)?
    let number = UInt64.random(in: 1 ... .max)
    private var runs = false, paused = false, lookers: [ObjectIdentifier: Line] = [:]
    public init(peer: MCPeerID, discoveryInfo info: [String: String]?, serviceType type: String) { check(type); (myPeerID, discoveryInfo, serviceType) = (peer, info, type) }
    deinit { stopAdvertisingPeer() }
    open func startAdvertisingPeer() {
        guard !runs else { return }
        if Door.port == 0 { return DispatchQueue.main.async { self.delegate?.advertiser?(self, didNotStartAdvertisingPeer: MCError(.unavailable, "No port can be opened")) } }
        runs = true
        Door.began(self)
    }
    open func stopAdvertisingPeer() {
        guard runs else { return }
        (runs, paused) = (false, false)
        leave()
        Door.advertisers[number] = nil
        Door.tidy()
    }
    private func leave() { let all = lookers; lookers = [:]; for l in all.values { l.close() } }
    func pause() { paused = true; leave() }
    func goOn() { if runs, paused { paused = false; Door.began(self) } }
    /// Somebody looks: they stay, and know by that that this is still here.
    func met(_ l: Line) {
        if paused { return l.close() }
        lookers[ObjectIdentifier(l)] = l
        l.ended = { [weak self] in self?.lookers[ObjectIdentifier(l)] = nil }
        l.say(.here, [myPeerID.packed] + (discoveryInfo.map { [pack($0.flatMap { [Data($0.key.utf8), Data($0.value.utf8)] })] } ?? []))
    }
    func invited(_ l: Line, _ from: Card, _ context: Data) {
        guard !paused, let delegate else { return l.say(.no) { l.close() } }
        var answered = false
        // Until there is an answer nobody else holds the line.
        let answer: (Bool, MCSession?) -> Void = { yes, session in
            if answered { return }
            answered = true
            Line.queue.async { if yes, let session { session.accept(l, from) } else { l.say(.no) { l.close() } } }
        }
        DispatchQueue.main.async { delegate.advertiser(self, didReceiveInvitationFromPeer: from.peer, withContext: context.first == 1 ? Data(context.dropFirst()) : nil, invitationHandler: answer) }
    }
}

@objc public protocol MCNearbyServiceBrowserDelegate: NSObjectProtocol {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?)
    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID)
    @objc optional func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: any Error)
}
open class MCNearbyServiceBrowser: NSObject, @unchecked Sendable {
    public let myPeerID: MCPeerID, serviceType: String
    open weak var delegate: (any MCNearbyServiceBrowserDelegate)?
    let number = UInt64.random(in: 1 ... .max)
    private struct Spot { let line: Line, port: UInt16; var peer: MCPeerID? }
    private var runs = false, paused = false, spots: [UInt64: Spot] = [:], info: [MCPeerID: [String: String]?] = [:], leaving: Set<MCPeerID> = []
    public init(peer: MCPeerID, serviceType type: String) { check(type); (myPeerID, serviceType) = (peer, type) }
    deinit { stopBrowsingForPeers() }
    open func startBrowsingForPeers() { if !runs { runs = true; Door.began(self) } }
    open func stopBrowsingForPeers() {
        guard runs else { return }
        (runs, paused) = (false, false)
        let all = spots
        (spots, info, leaving) = ([:], [:], [])
        for s in all.values { s.line.ended = nil; s.line.close() }
        Door.browsers[number] = nil
        Door.tidy()
    }
    func pause() { paused = true; for s in spots.values { s.line.close() } }
    func goOn() { if runs, paused { paused = false; Door.began(self) } }
    /// There is an advertiser: asks it who it is.
    func consider(_ type: String, _ port: UInt16, _ at: UInt64) {
        guard runs, !paused, type == serviceType, spots[at] == nil else { return }
        let l = Line(to: port)
        spots[at] = Spot(line: l, port: port)
        l.ended = { [weak self] in
            guard let self, let p = spots.removeValue(forKey: at)?.peer else { return }
            // As a name of the local net goes: a second after that was said, if it isn't there again by then.
            leaving.insert(p)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { if self.leaving.remove(p) != nil { self.info[p] = nil; self.delegate?.browser(self, lostPeer: p) } }
        }
        l.listen { [weak self] k, all in
            guard let self, k == .here, let first = all.first, let p = MCPeerID.of(first) else { return }
            if p == myPeerID { return }
            spots[at]?.peer = p
            let words = all.count > 1 ? unpack(all[1]) ?? [] : []
            let info = all.count > 1 ? Dictionary(stride(from: 0, to: words.count - 1, by: 2).map { (text(words[$0]), text(words[$0 + 1])) }) { $1 } : nil
            if leaving.remove(p) != nil, self.info[p] == info { return }
            self.info[p] = info
            DispatchQueue.main.async { if self.runs { self.delegate?.browser(self, foundPeer: p, withDiscoveryInfo: info) } }
        }
        l.say(.look, [bytes(at)])
    }
    open func invitePeer(_ peer: MCPeerID, to session: MCSession, withContext context: Data?, timeout: TimeInterval) {
        guard let (at, s) = spots.first(where: { $0.value.peer == peer }) else { return }
        session.invite(peer, s.port, at, context, timeout > 0 ? timeout : 30)
    }
}

// MARK: A question for the one who holds the phone

@objc public protocol MCAdvertiserAssistantDelegate: NSObjectProtocol {
    @objc optional func advertiserAssistantWillPresentInvitation(_ advertiserAssistant: MCAdvertiserAssistant)
    @objc optional func advertiserAssistantDidDismissInvitation(_ advertiserAssistant: MCAdvertiserAssistant)
}
/// Is found, and asks whether an invitation is to be taken.
open class MCAdvertiserAssistant: NSObject, MCNearbyServiceAdvertiserDelegate, @unchecked Sendable {
    public let session: MCSession, discoveryInfo: [String: String]?, serviceType: String
    open weak var delegate: (any MCAdvertiserAssistantDelegate)?
    private let advertiser: MCNearbyServiceAdvertiser
    public init(serviceType type: String, discoveryInfo info: [String: String]?, session s: MCSession) {
        (session, discoveryInfo, serviceType, advertiser) = (s, info, type, MCNearbyServiceAdvertiser(peer: s.myPeerID, discoveryInfo: info, serviceType: type))
        super.init()
        advertiser.delegate = self
    }
    open func start() { advertiser.startAdvertisingPeer() }
    open func stop() { advertiser.stopAdvertisingPeer() }
    public func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peer: MCPeerID, withContext context: Data?, invitationHandler answer: @escaping (Bool, MCSession?) -> Void) {
        MainActor.assumeIsolated {
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
            guard var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController else { return answer(false, nil) }
            while let next = top.presentedViewController { top = next }
            let a = UIAlertController(title: nil, message: "\(peer.displayName) wants to connect.", preferredStyle: .alert)
            func said(_ yes: Bool) -> (UIAlertAction) -> Void { { _ in answer(yes, yes ? self.session : nil); self.delegate?.advertiserAssistantDidDismissInvitation?(self) } }
            a.addAction(UIAlertAction(title: "Decline", style: .cancel, handler: said(false)))
            a.addAction(UIAlertAction(title: "Accept", style: .default, handler: said(true)))
            delegate?.advertiserAssistantWillPresentInvitation?(self)
            top.present(a, animated: true)
        }
    }
}
