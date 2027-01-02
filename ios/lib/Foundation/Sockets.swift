// The tasks that stay and talk: messages both ways over a WebSocket, and plain bytes over a connection.

open class URLSessionWebSocketTask: URLSessionTask, @unchecked Sendable {
    public enum Message: Sendable { case data(Data), string(String) }
    /// Any number that a server sends is one of them.
    @_foreign("NSURLSessionWebSocketCloseCode") public struct CloseCode: RawRepresentable, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let invalid = Self(rawValue: 0), normalClosure = Self(rawValue: 1000), goingAway = Self(rawValue: 1001), protocolError = Self(rawValue: 1002), unsupportedData = Self(rawValue: 1003), noStatusReceived = Self(rawValue: 1005), abnormalClosure = Self(rawValue: 1006), invalidFramePayloadData = Self(rawValue: 1007), policyViolation = Self(rawValue: 1008), messageTooBig = Self(rawValue: 1009), mandatoryExtensionMissing = Self(rawValue: 1010), internalServerError = Self(rawValue: 1011), tlsHandshakeFailure = Self(rawValue: 1015)
    }
    open override var kindName: String { "WebSocketTask" }
    open var maximumMessageSize = 1 << 20
    open fileprivate(set) var closeCode = CloseCode.invalid, closeReason: Data?
    fileprivate var out: [(bytes: [UInt8], done: ((any Error)?) -> Void)] = [], sent = 0
    fileprivate var came: [Message] = [], size = 0, wanting: [(Result<Message, any Error>) -> Void] = [], pings: [((any Error)?) -> Void] = []
    /// Why nothing more goes or comes
    fileprivate var gone: (any Error)?, closing = false

    open func send(_ m: Message, completionHandler h: @escaping @Sendable ((any Error)?) -> Void) {
        switch m {
        case .string(let s): put(0x81, Array(s.utf8), h)
        case .data(let d): put(0x82, d.array, h)
        }
    }
    open func receive(completionHandler h: @escaping @Sendable (Result<Message, any Error>) -> Void) {
        if !came.isEmpty { let m = came.removeFirst(); size -= m.size; load?.wake(); session?.call { h(.success(m)) } }
        else if let gone { session?.call { h(.failure(gone)) } }
        else { wanting.append(h) }
    }
    open func sendPing(pongReceiveHandler h: @escaping @Sendable ((any Error)?) -> Void) { if gone == nil { pings.append(h); put(0x89, [], { _ in }) } else { put(0x89, [], h) } }
    public func send(_ m: Message) async throws { try await withCheckedThrowingContinuation { (k: CheckedContinuation<Void, any Error>) in send(m) { if let e = $0 { k.resume(throwing: e) } else { k.resume() } } } }
    public func receive() async throws -> Message { try await withCheckedThrowingContinuation { k in receive { k.resume(with: $0) } } }
    open func cancel(with c: CloseCode, reason r: Data?) {
        guard state == .running, load != nil, gone == nil, !closing else { return cancel() }
        (closeCode, closeReason, closing, state) = (c, r, true, .canceling)
        put(0x88, [UInt8(truncatingIfNeeded: c.rawValue >> 8), UInt8(truncatingIfNeeded: c.rawValue)] + (r?.array.prefix(123) ?? [])) { _ in }
    }
    /// A frame, hidden under four bytes of chance, as all that a client sends has to be.
    fileprivate func put(_ first: UInt8, _ body: [UInt8], _ h: @escaping ((any Error)?) -> Void) {
        if let gone { session?.call { h(gone) }; return }
        let n = body.count, mask = UInt32.random(in: .min ... .max)
        var f: [UInt8] = [first]
        f.reserveCapacity(n + 14)
        if n < 126 { f.append(128 | UInt8(n)) } else if n < 65536 { f += [254, UInt8(n >> 8), UInt8(n & 255)] } else { f.append(255); for i in 0..<8 { f.append(UInt8(truncatingIfNeeded: n >> (56 - 8 * i))) } }
        for i in 0..<4 { f.append(UInt8(truncatingIfNeeded: mask >> UInt32(8 * i))) }
        let at = f.count
        f += body
        f.withUnsafeMutableBytes { b in
            var i = at
            while i + 4 <= b.count { b.storeBytes(of: b.loadUnaligned(fromByteOffset: i, as: UInt32.self) ^ mask, toByteOffset: i, as: UInt32.self); i += 4 }
            var k: UInt32 = 0
            while i < b.count { b[i] ^= UInt8(truncatingIfNeeded: mask >> (8 * k)); i += 1; k += 1 }
        }
        out.append((f, h))
        load?.wake()
    }
    fileprivate func take(_ m: Message) { if wanting.isEmpty { came.append(m); size += m.size } else { let h = wanting.removeFirst(); session?.call { h(.success(m)) } } }
    /// Who still waits hears that it is over.
    fileprivate func end(_ now: any Error, later: any Error) {
        gone = later
        let (w, p, o) = (wanting, pings, out)
        (wanting, pings, out) = ([], [], [])
        session?.call { for h in w { h(.failure(now)) }; for h in p { h(now) }; for h in o { h.done(now) } }
    }
}
extension URLSessionWebSocketTask.Message { fileprivate var size: Int { switch self { case .data(let d): d.count; case .string(let s): s.utf8.count } } }
public protocol URLSessionWebSocketDelegate: URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?)
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?)
}
extension URLSessionWebSocketDelegate {
    public func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) { Unheard.say() }
    public func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) { Unheard.say() }
}

extension Load {
    private func posix(_ n: Int) -> any Error { POSIXError(_nsError: NSError(domain: NSPOSIXErrorDomain, code: n, userInfo: marked(["NSErrorFailingURLKey": request.url as Any, "NSErrorFailingURLStringKey": request.url?.absoluteString ?? ""]))) }
    private func tell(_ body: @escaping (any URLSessionWebSocketDelegate) -> Void) { tell { (d: any URLSessionTaskDelegate) in if let d = d as? any URLSessionWebSocketDelegate { body(d) } else { Unheard.say() } } }

    func converse(_ t: URLSessionWebSocketTask) throws {
        do { try open(t) } catch {
            let cancelled = (error as? URLError)?.code == .cancelled
            if cancelled, let link { // It says so to the other end, if it takes it at once.
                let bye: [UInt8] = [0x88, 0x80, 0, 0, 0, 0]
                _ = bye.withUnsafeBytes { link.give($0.baseAddress!, 6) }
            }
            let n = error as NSError, e = Load.unmarked(n)
            t.end(cancelled && t.response != nil ? posix(57) : e, later: e)
            throw error
        }
    }
    private func open(_ t: URLSessionWebSocketTask) throws {
        let key = Data((0..<16).map { _ in UInt8.random(in: 0...255) }).base64EncodedString(), session = session
        try mayGoOpenly()
        let answer = try exchange([("Upgrade", "websocket"), ("Connection", "Upgrade"), ("Sec-WebSocket-Key", key), ("Sec-WebSocket-Version", "13"), ("Sec-WebSocket-Extensions", "permessage-deflate")], false)
        let r = answer.response, link = link!
        t.response = r
        now?.response = r
        guard r.statusCode == 101, r.value(forHTTPHeaderField: "Sec-WebSocket-Accept") == Data(_digest(1, Array((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString() else { throw failure(-1011) }
        collect()
        let chosen = r.value(forHTTPHeaderField: "Sec-WebSocket-Protocol"), extras = (r.value(forHTTPHeaderField: "Sec-WebSocket-Extensions") ?? "").lowercased()
        var unpacker = extras.contains("permessage-deflate") ? _Unpacker("raw") : nil
        let forgets = extras.contains("server_no_context_takeover")
        tell { $0.urlSession(session, webSocketTask: t, didOpenWithProtocol: chosen) }

        func fail(_ code: Int, _ e: Int) -> any Error { t.out = []; t.sent = 0; t.put(0x88, [UInt8(code >> 8), UInt8(code & 255)]) { _ in }; _ = try? flush(t, link); return posix(e) }
        var kind: UInt8 = 0, packed = false, message: [UInt8] = []
        // The frame that is being read: its first byte, and how much of it is still to come
        var first: UInt8?, left = 0, small: [UInt8] = []
        // Frames may have come with the head.
        var early = link.count > 0
        while true {
            _ = try flush(t, link)
            if t.closing, t.out.isEmpty {
                let (c, why) = (t.closeCode, t.closeReason)
                tell { $0.urlSession(session, webSocketTask: t, didCloseWith: c, reason: why) }
                try linger(link)
                let e = failure(-999)
                t.end(posix(57), later: e)
                return
            }
            // While nobody takes what has come, the other end waits.
            let full = t.size > max(t.maximumMessageSize, 1 << 20)
            let n = early ? 1 : full ? -35 : link.fill()
            early = false
            if n == 0 { throw posix(57) }
            if n < 0, n != -35, n != -40 { throw posix(57) }
            if n < 0, n == -35 {
                try check()
                _ = _waitFiles([(link.file, (full ? 0 : 1) | (t.out.isEmpty && !link.owes ? 0 : 4))], until: limit)
                try check()
                continue
            }
            while true {
                if first == nil {
                    let b = link.bytes
                    guard b.count >= 2 else { break }
                    let short = Int(b[1] & 127), head = short == 126 ? 4 : short == 127 ? 10 : 2
                    guard b.count >= head else { break }
                    let f = b[0], op = f & 15
                    var size = short
                    if head > 2 { size = 0; for i in 2..<head { size = size << 8 | Int(b[i]) } }
                    link.drop(head)
                    // What no server may send
                    if b[1] & 128 != 0 || f & 0x30 != 0 || f & 0x40 != 0 && (unpacker == nil || op == 0 || op > 2) || op > 7 && (size > 125 || f & 128 == 0) || ![0, 1, 2, 8, 9, 10].contains(op) || op == 0 && kind == 0 || (op == 1 || op == 2) && kind != 0 { throw fail(1002, 100) }
                    if op < 8, size < 0 || message.count + size > t.maximumMessageSize { throw fail(1009, 40) }
                    if op == 1 || op == 2 { (kind, packed) = (op, f & 0x40 != 0); message.reserveCapacity(size) }
                    (first, left) = (f, size)
                }
                let op = first! & 15, n = min(left, link.count)
                if n > 0 { if op < 8 { message += link.bytes[..<n] } else { small += link.bytes[..<n] }; link.drop(n); left -= n }
                if left > 0 { break }
                let last = first! & 128 != 0
                first = nil
                switch op {
                case 8:
                    let code = small.count > 1 ? Int(small[0]) << 8 | Int(small[1]) : 1005, why = small.count > 2 ? Data(small[2...]) : nil
                    (t.closeCode, t.closeReason) = (.init(rawValue: code), why)
                    (t.out, t.sent) = ([], 0)
                    t.put(0x88, small) { _ in }
                    _ = try? flush(t, link)
                    let e = posix(57)
                    tell { $0.urlSession(session, webSocketTask: t, didCloseWith: .init(rawValue: code), reason: why) }
                    t.end(e, later: e)
                    return
                case 9: t.put(0x8A, small) { _ in }; small = []
                case 10: small = []; if !t.pings.isEmpty { let h = t.pings.removeFirst(); session.call { h(nil) } }
                default:
                    guard last else { continue }
                    if packed {
                        let end: [UInt8] = [0, 0, 255, 255]
                        guard let a = message.withUnsafeBytes({ unpacker!.push($0) }), let b = end.withUnsafeBytes({ unpacker!.push($0) }) else { throw fail(1002, 100) }
                        message = a + b
                        if message.count > t.maximumMessageSize { throw fail(1009, 40) }
                        if forgets { unpacker = _Unpacker("raw") }
                    }
                    if kind == 1 { guard let s = String(validating: message, as: UTF8.self) else { throw fail(1002, 100) }; t.take(.string(s)) } else { t.take(.data(Data(whole: message))) }
                    (kind, message) = (0, [])
                }
            }
        }
    }
    /// Sends what it takes now, and says whether that was all.
    private func flush(_ t: URLSessionWebSocketTask, _ link: Link) throws -> Bool {
        while !t.out.isEmpty {
            let n = t.out[0].bytes.withUnsafeBytes { link.give($0.baseAddress! + t.sent, $0.count - t.sent) }
            if n == -35 { return false }
            if n < 0 { throw posix(57) }
            t.sent += n
            if t.sent == t.out[0].bytes.count { let h = t.out.removeFirst().done; t.sent = 0; session.call { h(nil) } }
        }
        return true
    }
    /// The other end closes when it has read all; one that doesn't isn't waited for long.
    private func linger(_ link: Link) throws {
        let t = _now(0) + 1_000_000_000
        while _now(0) < t {
            let n = link.fill()
            if n > 0 { let b = link.bytes, closes = b[0] == 0x88; link.drop(b.count); if closes { return }; continue }
            if n != -35 { return }
            _ = _waitFiles([(link.file, 1)], until: t)
        }
    }
}

// MARK: Bytes

open class URLSessionStreamTask: URLSessionTask, @unchecked Sendable {
    open override var kindName: String { "StreamTask" }
    var host = "", port = 0
    /// For streams that stand on it: whose certificate is asked for, if not the host's; who is told that it is connected, and that it is as it is to be
    var name: String?, begun: (((any Error)?, Bool) -> Void)?
    var file: Int32? { load?.link?.file }
    fileprivate struct Reading { var least: Int, most: Int, until: UInt64, got: [UInt8] = [], done: (Data?, Bool, (any Error)?) -> Void }
    fileprivate struct Writing { var bytes: [UInt8], at = 0, until: UInt64, done: ((any Error)?) -> Void }
    fileprivate var reads: [Reading] = [], writes: [Writing] = [], gone: (any Error)?, closesWrite = false, closesRead = false, ended = false
    private func time(_ t: TimeInterval) -> UInt64 { t > 0 && t < 1e9 ? _now(0) + UInt64(t * 1e9) : .max }
    open func readData(ofMinLength a: Int, maxLength b: Int, timeout: TimeInterval, completionHandler h: @escaping @Sendable (Data?, Bool, (any Error)?) -> Void) {
        if let gone { session?.call { h(nil, false, gone) }; return }
        if captures || isCaptured { return tooLate { h(nil, $0 == nil, $0) } }
        reads.append(Reading(least: a, most: b, until: time(timeout), done: h))
        load?.wake()
    }
    public func readData(ofMinLength a: Int, maxLength b: Int, timeout: TimeInterval) async throws -> (Data?, Bool) { try await withCheckedThrowingContinuation { k in readData(ofMinLength: a, maxLength: b, timeout: timeout) { d, end, e in if let e { k.resume(throwing: e) } else { k.resume(returning: (d, end)) } } } }
    open func write(_ d: Data, timeout: TimeInterval, completionHandler h: @escaping @Sendable ((any Error)?) -> Void) {
        if let gone { session?.call { h(gone) }; return }
        if captures || isCaptured { return tooLate(h) }
        writes.append(Writing(bytes: d.array, until: time(timeout), done: h))
        load?.wake()
    }
    public func write(_ d: Data, timeout: TimeInterval) async throws { try await withCheckedThrowingContinuation { (k: CheckedContinuation<Void, any Error>) in write(d, timeout: timeout) { if let e = $0 { k.resume(throwing: e) } else { k.resume() } } } }
    /// What was asked for before is done, and then the connection is two streams, and the task is over.
    open func captureStreams() { if gone == nil { captures = true; load?.wake() } }
    fileprivate var captures = false
    /// What is asked for after the streams were does nothing, and says so once they are there.
    fileprivate var late: [((any Error)?) -> Void] = []
    private func tooLate(_ h: @escaping ((any Error)?) -> Void) { if isCaptured { session?.call { h(nil) } } else { late.append(h) } }
    /// Where it is the body of an answer: what came of it and wasn't read yet
    var body: Pair?
    var soonest: UInt64 { min(reads.first?.until ?? .max, writes.first?.until ?? .max) }
    fileprivate var halved = false, deaf = false
    fileprivate(set) var isCaptured = false
    /// A connection that is there already
    var given: Link?
    open func closeWrite() { closesWrite = true; load?.wake() }
    open func closeRead() { closesRead = true; load?.wake() }
    /// How many of the readings and writings that were asked for come before the connection is secured; nil if it isn't to be
    fileprivate var before: (reads: Int, writes: Int)?
    open func startSecureConnection() { if before == nil { before = (reads.count, writes.count); load?.wake() } }
    open func stopSecureConnection() { if before != nil { unready("URLSessionStreamTask.stopSecureConnection()") } }
}
public protocol URLSessionStreamDelegate: URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, readClosedFor streamTask: URLSessionStreamTask)
    func urlSession(_ session: URLSession, writeClosedFor streamTask: URLSessionStreamTask)
    func urlSession(_ session: URLSession, betterRouteDiscoveredFor streamTask: URLSessionStreamTask)
    func urlSession(_ session: URLSession, streamTask: URLSessionStreamTask, didBecome inputStream: InputStream, outputStream: OutputStream)
}
extension URLSessionStreamDelegate {
    public func urlSession(_ session: URLSession, readClosedFor streamTask: URLSessionStreamTask) { Unheard.say() }
    public func urlSession(_ session: URLSession, writeClosedFor streamTask: URLSessionStreamTask) { Unheard.say() }
    public func urlSession(_ session: URLSession, betterRouteDiscoveredFor streamTask: URLSessionStreamTask) { Unheard.say() }
    public func urlSession(_ session: URLSession, streamTask: URLSessionStreamTask, didBecome inputStream: InputStream, outputStream: OutputStream) { Unheard.say() }
}
extension Load {
    private func tell(_ body: @escaping (any URLSessionStreamDelegate) -> Void) { tell { (d: any URLSessionTaskDelegate) in if let d = d as? any URLSessionStreamDelegate { body(d) } else { Unheard.say() } } }
    func stream(_ t: URLSessionStreamTask) throws {
        do { try both(t) } catch {
            leave(t, error)
            throw error
        }
    }
    func leave(_ t: URLSessionStreamTask, _ error: any Error) {
        let e = Load.unmarked(error as NSError), (r, w, l) = (t.reads, t.writes, t.late)
        t.gone = e
        if let b = t.begun { t.begun = nil; session.call { b(e, true) } }
        (t.reads, t.writes, t.late) = ([], [], [])
        if let b = t.body { b.over = true; b.reads.callAll(); b.input?.tell([]); if !t.isCaptured { close(t, 3) } }
        // The delegate hears of it first.
        after = { [session] in session.call { for x in r { x.done(nil, false, e) }; for x in w { x.done(e) }; for x in l { x(e) } } }
    }
    private func close(_ t: URLSessionStreamTask, _ ends: Int) {
        let session = session
        if ends & 1 != 0, !t.deaf { t.deaf = true; tell { $0.urlSession(session, readClosedFor: t) } }
        if ends & 2 != 0, !t.halved { t.halved = true; tell { $0.urlSession(session, writeClosedFor: t) } }
    }
    private func captured(_ t: URLSessionStreamTask, _ two: (InputStream, OutputStream)) {
        let (i, o) = two, session = session, late = t.late
        (t.captures, t.isCaptured, t.state, t.late) = (false, true, .completed, [])
        tell { $0.urlSession(session, streamTask: t, didBecome: i, outputStream: o) }
        if !late.isEmpty { session.call { for l in late { l(nil) } } }
    }
    /// What the body of an answer became is read as it is unpacked. The request is long gone, so what is written waits until its time is over.
    func serve(_ t: URLSessionStreamTask) {
        let b = t.body!, session = session, now = _now(0)
        while let r = t.reads.first, !b.held.isEmpty || b.over {
            let n = min(r.most - r.got.count, b.held.count)
            t.reads[0].got += b.held[..<n]
            b.held.removeFirst(n)
            t.countOfBytesReceived += Int64(n)
            if t.reads[0].got.count < r.least, !b.over { break }
            let d = t.reads.removeFirst().got, end = d.isEmpty && b.over
            session.call { r.done(end ? nil : Data(whole: d), end, nil) }
            if end { close(t, 1) }
        }
        if let r = t.reads.first, r.until <= now { t.reads.removeFirst(); let e = failure(-1001, stream: (-2102, 4)); session.call { r.done(Data(whole: r.got), false, e) } }
        if let w = t.writes.first, w.until <= now { t.writes.removeFirst(); let e = failure(-1001, stream: (-2102, 4)); session.call { w.done(e) } }
        if t.reads.isEmpty, t.closesRead { close(t, 1) }
        if t.writes.isEmpty, t.closesWrite { close(t, 2) }
        if t.captures, t.reads.isEmpty, t.writes.isEmpty { b.taken = { [weak self] in self?.wake() }; b.endsAtOnce = true; captured(t, Stream.pair(b, Pair(1 << 17))) }
    }
    /// All of the body is here: it's over once both ends are closed, or somebody else has them.
    func stay(_ t: URLSessionStreamTask) throws {
        t.body!.over = true
        t.body!.reads.callAll()
        t.body!.input?.tell([])
        try check()
        while !t.isCaptured, !(t.halved && t.deaf) { try wait(patient: true) }
    }
    private func both(_ t: URLSessionStreamTask) throws {
        now = URLSessionTaskTransactionMetrics(request)
        if let l = t.given { t.given = nil; has(l) } else if link == nil { _ = try connect(request.url!, fresh: false) }
        let link = link!, session = session
        if let b = t.begun { let all = t.before == nil; session.call { b(nil, all) } }
        func reading(_ waits: Bool) throws {
            while let r = t.reads.first, !waits || t.before!.reads > 0 {
                if link.count == 0, !t.ended {
                    let n = link.fill()
                    if n == 0 { t.ended = true } else if n < 0 { if n == -35 { break }; throw failure(-1005) }
                }
                let n = min(r.most - r.got.count, link.count)
                t.reads[0].got += link.bytes[..<n]
                link.drop(n)
                t.countOfBytesReceived += Int64(n)
                if t.reads[0].got.count >= r.least || t.ended { if waits { t.before!.reads -= 1 }; let d = t.reads.removeFirst().got, end = d.isEmpty && t.ended; session.call { r.done(end ? nil : Data(whole: d), end, nil) } }
            }
        }
        while true {
            if let b = t.before, b == (0, 0), link.secure == nil { try secure(t.name ?? t.host); if let b = t.begun { session.call { b(nil, true) } } }
            let waits = t.before != nil && link.secure == nil
            // What has come already is read before anything is sent.
            if link.count > 0 { try reading(waits) }
            while let w = t.writes.first, !waits || t.before!.writes > 0 {
                if link.owes { let n = link.secure!.flush(); if n == -35 { break }; if n < 0 { throw failure(-1005) } }
                let n = w.at == w.bytes.count ? 0 : w.bytes.withUnsafeBytes { link.give($0.baseAddress! + w.at, $0.count - w.at) }
                if n == -35 { break }
                // Only who wrote it hears that it didn't go.
                if n < 0 { t.writes.removeFirst(); if waits { t.before!.writes -= 1 }; session.call { w.done(POSIXError(_nsError: NSError(domain: NSPOSIXErrorDomain, code: -n))) }; continue }
                t.writes[0].at += n
                t.countOfBytesSent += Int64(n)
                if t.writes[0].at == w.bytes.count { t.writes.removeFirst(); if waits { t.before!.writes -= 1 }; session.call { w.done(nil) } }
            }
            if link.owes { let n = link.secure!.flush(); if n < 0, n != -35 { throw failure(-1005) } }
            if t.closesWrite, !t.halved, t.writes.isEmpty, !link.owes { link.secure?.close(); _ = _shutdown(link.file, 1); close(t, 2) }
            try reading(waits)
            if waits, t.before! == (0, 0) { continue }
            if t.captures, t.reads.isEmpty, t.writes.isEmpty, !link.owes {
                let w = Wire(hand()!, t.host, t.port)
                w.come.endsAtOnce = true
                return captured(t, Stream.pair(w))
            }
            if t.closesRead, t.reads.isEmpty { close(t, 1) }
            if t.halved && t.deaf { return }
            let soon = min(t.soonest, limit)
            if t.reads.isEmpty && t.writes.isEmpty && !link.owes { _wakeAt(_currentStack(), soon == .max ? 0 : soon); _park() } else { _ = _waitFiles([(link.file, (t.reads.isEmpty ? 0 : 1) | (t.writes.isEmpty && !link.owes ? 0 : 4))], until: soon) }
            try check()
            let now = _now(0)
            if let r = t.reads.first, r.until <= now { t.reads.removeFirst(); let e = failure(-1001, stream: (-2102, 4)); session.call { r.done(Data(whole: r.got), false, e) } }
            if let w = t.writes.first, w.until <= now { t.writes.removeFirst(); let e = failure(-1001, stream: (-2102, 4)); session.call { w.done(e) } }
        }
    }
}
