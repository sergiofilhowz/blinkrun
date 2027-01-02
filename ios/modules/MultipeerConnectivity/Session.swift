import Network

// A session: the phones that have agreed to talk. Each pair has a connection; whoever is new is told of by those who know them, until all
// know all.

@_foreign public enum MCSessionSendDataMode: Int, Sendable { case reliable, unreliable }
@_foreign public enum MCSessionState: Int, Sendable { case notConnected, connecting, connected }
@_foreign public enum MCEncryptionPreference: Int, Sendable { case optional, required, none }
public let kMCSessionMinimumNumberOfPeers = 2, kMCSessionMaximumNumberOfPeers = 8

@objc public protocol MCSessionDelegate: NSObjectProtocol {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState)
    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID)
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID)
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress)
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: (any Error)?)
    @objc optional func session(_ session: MCSession, didReceiveCertificate certificate: [Any]?, fromPeer peerID: MCPeerID, certificateHandler: @escaping (Bool) -> Void)
}

/// What a session says of itself to another one: who it is of, where it is reached, whether it wants secrecy, and who vouches for it.
/// (What goes over 127.0.0.1 isn't hidden; only whether the two would have agreed on it counts.)
struct Card {
    let peer: MCPeerID, session: UInt64, port: UInt16, secrecy: MCEncryptionPreference, papers: [Data]
    init(_ s: MCSession) {
        (peer, session, port, secrecy) = (s.myPeerID, s.number, Door.port, s.encryptionPreference)
        papers = (s.securityIdentity ?? []).compactMap { one in
            if let c = one as? SecCertificate { return SecCertificateCopyData(c) as Data }
            var c: SecCertificate?
            guard let i = one as? SecIdentity, SecIdentityCopyCertificate(i, &c) == errSecSuccess else { return nil }
            return SecCertificateCopyData(c!) as Data
        }
    }
    init?(_ d: Data) {
        guard let all = unpack(d), all.count == 5, let p = MCPeerID.of(all[0]), let e = MCEncryptionPreference(rawValue: Int(number(all[3]))), let papers = unpack(all[4]) else { return nil }
        (peer, session, port, secrecy, self.papers) = (p, number(all[1]), UInt16(truncatingIfNeeded: number(all[2])), e, papers)
    }
    var packed: Data { pack([peer.packed, bytes(session), bytes(UInt64(port)), bytes(UInt64(secrecy.rawValue)), pack(papers)]) }
    func agrees(_ o: Card) -> Bool { !(secrecy == .none && o.secrecy == .required || secrecy == .required && o.secrecy == .none) }
}

open class MCSession: NSObject, @unchecked Sendable {
    public let myPeerID: MCPeerID, securityIdentity: [Any]?, encryptionPreference: MCEncryptionPreference
    open weak var delegate: (any MCSessionDelegate)?
    let number = UInt64.random(in: 1 ... .max)
    /// Another phone, from when both have said that they want to
    private final class Link {
        let card: Card
        var line: Line, here = false, there = false, sides: [ObjectIdentifier: Line] = [:], waiting: [() -> Void] = []
        var stands: Bool { here && there }
        init(_ c: Card, _ l: Line) { (card, line) = (c, l) }
    }
    private var links: [Link] = [], asked: [MCPeerID: Line] = [:]
    private let calls = DispatchQueue(label: "com.apple.MCSession.callbackQueue")
    public init(peer: MCPeerID, securityIdentity identity: [Any]?, encryptionPreference p: MCEncryptionPreference) { (myPeerID, securityIdentity, encryptionPreference) = (peer, identity, p) }
    public convenience init(peer: MCPeerID) { self.init(peer: peer, securityIdentity: nil, encryptionPreference: .required) }
    deinit {
        for l in links { for s in l.sides.values { s.close() }; l.line.ended = nil; l.line.close() }
        for l in asked.values { l.ended = nil; l.close() }
        Door.tidy()
    }
    /// Those of whom the delegate has been told: who is `connecting` isn't among them, though all may be settled by then.
    open private(set) var connectedPeers: [MCPeerID] = []
    private func link(_ p: MCPeerID) -> Link? { links.first { $0.card.peer == p } }
    private func tell(_ body: @escaping (any MCSessionDelegate) -> Void) { calls.async { if let d = self.delegate { body(d) } } }
    /// The sheet that shows who has come hears it as well.
    nonisolated(unsafe) var watcher: ((MCPeerID, MCSessionState) -> Void)?
    private func tell(_ p: MCPeerID, _ s: MCSessionState) {
        watcher?(p, s)
        calls.async {
            self.connectedPeers.removeAll { $0 == p }
            if s == .connected { self.connectedPeers.append(p) }
            self.delegate?.session(self, peer: p, didChange: s)
        }
    }

    // MARK: Coming together

    /// Others may come to this session from now on.
    private func open() { Door.sessions[number] = Weak(it: self) }
    private func rest() { if links.isEmpty, asked.isEmpty { Door.sessions[number] = nil; Door.tidy() } }
    func invite(_ peer: MCPeerID, _ port: UInt16, _ at: UInt64, _ context: Data?, _ seconds: TimeInterval) {
        ask(peer, port, true).say(.invite, [bytes(at), Card(self).packed, context.map { Data([1]) + $0 } ?? Data()])
        let l = asked[peer]
        Line.queue.asyncAfter(deadline: .now() + seconds) { [weak self, weak l] in if let l, self?.asked[peer] === l { l.close() } }
    }
    /// Goes to them, and waits for what they say. `told`: whether somebody here asked for it, and is to hear that it came to nothing.
    private func ask(_ peer: MCPeerID, _ port: UInt16, _ told: Bool) -> Line {
        open()
        let l = Line(to: port)
        let before = asked.updateValue(l, forKey: peer)
        before?.ended = nil
        before?.close()
        l.ended = { [weak self] in
            guard let self, asked[peer] === l else { return }
            asked[peer] = nil
            if told, link(peer) == nil { tell(peer, .notConnected) }
            rest()
        }
        l.listen { [weak self] k, all in
            guard let self, k == .yes, let c = all.first.flatMap(Card.init), c.peer == peer else { return l.close() }
            asked[peer] = nil
            join(l, c, mine: true)
        }
        return l
    }
    func accept(_ l: Line, _ c: Card) {
        open()
        l.say(.yes, [Card(self).packed])
        join(l, c, mine: false)
    }
    /// One who was told of this session by somebody in it
    func joined(_ l: Line, _ c: Card) { if link(c.peer)?.stands == true { l.close() } else { accept(l, c) } }
    /// `mine`: whether the line was begun here. Where both begin one at once, that of the greater number stays.
    private func join(_ l: Line, _ c: Card, mine: Bool) {
        let k: Link
        if let old = link(c.peer) {
            l.ended = nil
            if old.stands || mine != (myPeerID.number > c.peer.number) { return l.close() }
            old.line.ended = nil
            old.line.close()
            (k, old.line, old.here, old.there) = (old, l, false, false)
        } else {
            k = Link(c, l)
            links.append(k)
            tell(c.peer, .connecting)
        }
        l.ended = { [weak self] in self?.lost(k) }
        l.heard = { [weak self] kind, all in self?.came(k, kind, all) }
        guard c.agrees(Card(self)) else { return l.close() }
        let papers = c.papers.isEmpty ? nil : c.papers.compactMap { SecCertificateCreateWithData(nil, $0 as CFData) as Any? }
        calls.async { [weak self] in
            guard let self else { return }
            let judge: (Bool) -> Void = { yes in Line.queue.async { if k.line === l, !k.here { if yes { k.here = true; l.say(.sure); self.settle(k) } else { l.close() } } } }
            if delegate?.session?(self, didReceiveCertificate: papers, fromPeer: c.peer, certificateHandler: judge) == nil { judge(true) }
        }
    }
    private func settle(_ k: Link) {
        guard k.stands else { return }
        tell(k.card.peer, .connected)
        let w = k.waiting
        k.waiting = []
        for f in w { f() }
        for o in links where o !== k && o.stands { o.line.say(.meet, [k.card.packed]); k.line.say(.meet, [o.card.packed]) }
    }
    private func came(_ k: Link, _ kind: Line.Kind, _ all: [Data]) {
        switch kind {
        case .sure: if !k.there { k.there = true; settle(k) }
        case .data where all.count == 1: tell { $0.session(self, didReceive: all[0], fromPeer: k.card.peer) }
        case .meet: if let c = all.first.flatMap(Card.init) { meet(c) }
        default: break
        }
    }
    /// There is somebody else. Of two who hear of each other the one with the greater number goes.
    private func meet(_ c: Card) {
        if link(c.peer) != nil || asked[c.peer] != nil || myPeerID.number <= c.peer.number { return }
        ask(c.peer, c.port, false).say(.join, [bytes(c.session), Card(self).packed])
    }
    private func lost(_ k: Link) {
        links.removeAll { $0 === k }
        for s in k.sides.values { s.close() }
        tell(k.card.peer, .notConnected)
        rest()
    }
    open func disconnect() {
        for l in asked.values { l.close() }
        for k in links { k.line.close() }
    }

    // MARK: By another way of finding each other

    open func nearbyConnectionData(forPeer p: MCPeerID, withCompletionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) {
        open()
        let d = Card(self).packed
        calls.async { done(d, nil) }
    }
    public func nearbyConnectionData(forPeer p: MCPeerID) async throws -> Data { open(); return Card(self).packed }
    open func connectPeer(_ p: MCPeerID, withNearbyConnectionData data: Data) { if let c = Card(data), c.peer == p { open(); meet(c) } else { tell(p, .notConnected) } }
    open func cancelConnectPeer(_ p: MCPeerID) { asked[p]?.close(); if let k = link(p), !k.stands { k.line.close() } }

    // MARK: What is sent

    private func missing(_ all: [MCPeerID]) -> NSError { NSError(domain: "MCSession", code: 1, userInfo: [NSLocalizedDescriptionKey: "Peers \(all.map(\.displayName) as NSArray) not connected"]) }
    open func send(_ data: Data, toPeers peers: [MCPeerID], with mode: MCSessionSendDataMode) throws {
        if peers.isEmpty { throw MCError(.invalidParameter, "No peers to send to") }
        let gone = peers.filter { link($0)?.stands != true }
        if !gone.isEmpty { throw missing(gone) }
        for p in peers { link(p)!.line.say(.data, [data]) }
    }
    /// A line beside the one of messages, which ends with that
    private func side(_ k: Link, _ l: Line) {
        k.sides[ObjectIdentifier(l)] = l
        l.ended = { [weak k] in k?.sides[ObjectIdentifier(l)] = nil }
    }
    private func whenThere(_ number: UInt64, _ l: Line, _ body: @escaping (Link) -> Void) {
        guard let k = links.first(where: { $0.card.peer.number == number }) else { return l.close() }
        l.isBare = true
        side(k, l)
        if k.stands { body(k) } else { k.waiting.append { body(k) } }
    }

    open func startStream(withName name: String, toPeer p: MCPeerID) throws -> OutputStream {
        guard let k = link(p), k.stands else { throw missing([p]) }
        var i: InputStream?, o: OutputStream?
        Stream.getBoundStreams(withBufferSize: 1 << 16, inputStream: &i, outputStream: &o)
        let l = Line(to: k.card.port)
        side(k, l)
        l.say(.stream, [bytes(k.card.session), bytes(myPeerID.number), Data(name.utf8)])
        Outward(l, i!).begin()
        return o!
    }
    func streamed(_ l: Line, _ from: UInt64, _ name: String) {
        whenThere(from, l) { k in
            var i: InputStream?, o: OutputStream?
            Stream.getBoundStreams(withBufferSize: 1 << 16, inputStream: &i, outputStream: &o)
            Inward(l, o!).begin()
            let stream = i!
            self.tell { $0.session(self, didReceive: stream, withName: name, fromPeer: k.card.peer) }
        }
    }

    @discardableResult open func sendResource(at url: URL, withName name: String, toPeer p: MCPeerID, withCompletionHandler done: (((any Error)?) -> Void)? = nil) -> Progress? {
        func no(_ e: any Error) -> Progress? { calls.async { done?(e) }; return nil }
        guard let k = link(p), k.stands else { return no(missing([p])) }
        let progress = Progress(parent: nil)
        func go(_ file: URL, _ last: @escaping () -> Void) throws {
            let f = try FileHandle(forReadingFrom: file), size = try f.seekToEnd()
            try f.seek(toOffset: 0)
            progress.totalUnitCount = Int64(size)
            let l = Line(to: k.card.port)
            k.sides[ObjectIdentifier(l)] = l
            var over = false
            func end(_ e: (any Error)?) { if !over { over = true; last(); self.calls.async { done?(e) } } }
            l.ended = { [weak k] in k?.sides[ObjectIdentifier(l)] = nil; end(progress.isCancelled ? MCError(.cancelled, "The transfer was cancelled") : self.missing([p])) }
            l.listen { kind, _ in if kind == .done { end(nil) }; l.close() }
            progress.cancellationHandler = { l.close() }
            l.say(.file, [bytes(k.card.session), bytes(self.myPeerID.number), Data(name.utf8), bytes(size)])
            func next() {
                guard !over, let d = try? f.read(upToCount: 1 << 16), !d.isEmpty else { return }
                l.wire.send(content: d, completion: .contentProcessed { e in if e == nil { progress.completedUnitCount += Int64(d.count); next() } })
            }
            next()
        }
        if url.isFileURL { do { try go(url) {} } catch { return no(error) }; return progress }
        guard url.scheme == "http" || url.scheme == "https" else { return no(MCError(.invalidParameter, "A file, or something of the web: \(url)")) }
        let task = URLSession.shared.downloadTask(with: url) { file, _, e in
            guard let file else { return self.calls.async { done?(e) } }
            let kept = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            do { try FileManager.default.moveItem(at: file, to: kept); try go(kept) { try? FileManager.default.removeItem(at: kept) } } catch { self.calls.async { done?(error) } }
        }
        progress.cancellationHandler = { task.cancel() }
        task.resume()
        return progress
    }
    func sent(_ l: Line, _ from: UInt64, _ name: String, _ size: Int64) {
        whenThere(from, l) { k in
            let p = k.card.peer, progress = Progress(parent: nil), files = FileManager.default
            let folder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString), base = (name as NSString).lastPathComponent
            let url = folder.appendingPathComponent(base.isEmpty || base == "/" || base == ".." || base == "." ? "resource" : base)
            progress.totalUnitCount = size
            self.tell { $0.session(self, didStartReceivingResourceWithName: name, fromPeer: p, with: progress) }
            try? files.createDirectory(at: folder, withIntermediateDirectories: true)
            files.createFile(atPath: url.path, contents: nil)
            let f = try? FileHandle(forWritingTo: url)
            var over = false
            func end(_ e: (any Error)?) {
                if over { return }
                over = true
                try? f?.close()
                if e == nil { l.say(.done) { l.close() } } else { l.close() }
                self.calls.async {
                    self.delegate?.session(self, didFinishReceivingResourceWithName: name, fromPeer: p, at: e == nil ? url : nil, withError: e)
                    try? files.removeItem(at: folder)
                }
            }
            progress.cancellationHandler = { Line.queue.async { end(MCError(.cancelled, "The transfer was cancelled")) } }
            func next(_ left: Int64) {
                if left == 0 { return end(nil) }
                l.wire.receive(minimumIncompleteLength: 1, maximumLength: Int(min(left, 1 << 16))) { d, _, _, _ in
                    guard let d, !d.isEmpty else { return end(self.missing([p])) }
                    do { try f?.write(contentsOf: d) } catch { return end(error) }
                    progress.completedUnitCount += Int64(d.count)
                    next(left - Int64(d.count))
                }
            }
            next(size)
        }
    }
}

// MARK: Streams

/// Carries what an app writes into its stream to the wire, piece by piece: the next one goes when there is room for it.
private final class Outward: NSObject, StreamDelegate {
    let line: Line, from: InputStream
    private var sends = false, over = false
    init(_ l: Line, _ i: InputStream) { (line, from) = (l, i) }
    func begin() {
        CFReadStreamSetDispatchQueue(from, Line.queue)
        from.delegate = self
        from.open()
        // The other end never writes: what comes is that it has closed.
        line.wire.receive(minimumIncompleteLength: 1, maximumLength: 1) { [self] _, _, _, _ in over = true; from.close(); line.close() }
    }
    func stream(_ s: Stream, handle e: Stream.Event) { if e == .hasBytesAvailable { go() } else if e == .endEncountered || e == .errorOccurred { finish() } }
    private func go() {
        guard !sends, !over, from.hasBytesAvailable else { return }
        let b = [UInt8](unsafeUninitializedCapacity: 1 << 16) { room, n in n = max(0, from.read(room.baseAddress!, maxLength: 1 << 16)) }
        if b.isEmpty { return }
        sends = true
        line.wire.send(content: Data(b), completion: .contentProcessed { [self] _ in sends = false; if from.streamStatus == .atEnd { finish() } else { go() } })
    }
    private func finish() {
        if over || sends { return }
        over = true
        from.close()
        line.wire.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in })
    }
}
/// Carries what comes from the wire to the stream that the app reads; no more is taken before that is read. Its line holds it: while it waits
/// for room nothing is asked of the wire, and a stream doesn't hold its delegate.
private final class Inward: NSObject, StreamDelegate {
    let line: Line, to: OutputStream
    private var held: [UInt8] = [], at = 0, over = false
    init(_ l: Line, _ o: OutputStream) { (line, to) = (l, o) }
    func begin() {
        let others = line.ended
        line.ended = { [self] in others?(); end() }
        CFWriteStreamSetDispatchQueue(to, Line.queue)
        to.delegate = self
        to.open()
        // While the app reads slowly nothing is asked of the wire, and nobody else holds this.
        line.cut = { [self] in end() }
        next()
    }
    private func next() {
        line.wire.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, _, _ in
            if let d, !d.isEmpty { (held, at) = (Array(d), 0); fill() } else { end() }
        }
    }
    func stream(_ s: Stream, handle e: Stream.Event) { if e == .hasSpaceAvailable { fill() } else if e == .endEncountered || e == .errorOccurred { end() } }
    private func fill() {
        if held.isEmpty { return }
        while at < held.count, to.hasSpaceAvailable {
            let n = held.withUnsafeBufferPointer { to.write($0.baseAddress! + at, maxLength: held.count - at) }
            if n <= 0 { break }
            at += n
        }
        if to.streamStatus == .error || to.streamStatus == .closed { return end() }
        if at == held.count { held = []; next() }
    }
    private func end() { if !over { over = true; to.close(); line.close() } }
}
