// What a task does from its first `resume` to its end, on a stack of its own: whom it asks, what it sends and takes, and what its
// delegate hears of it. A stack that waits holds up nobody, so all of it is written as it happens, one thing after the other.

/// What goes with a request.
enum Sent {
    case none, bytes([UInt8]), file(String, Int), stream(InputStream, Int?)
    var size: Int? { switch self { case .none: 0; case .bytes(let b): b.count; case .file(_, let n): n; case .stream(_, let n): n } }
    var isNone: Bool { if case .none = self { return true }; return false }
    var isStream: Bool { if case .stream = self { return true }; return false }
}

/// What the net's errors are; an app sees them as `URLError`.
final class NSURLError: NSError, @unchecked Sendable {}

final class Load {
    private(set) unowned var task: URLSessionTask
    let session: URLSession
    private var held: URLSessionTask?, stack = 0, why: (any Error)?, over = false
    var request: URLRequest
    private var sent = Sent.none, reread = false
    /// When something last happened, how long nothing may, and when all must be done
    private var active = _now(0), patience: UInt64
    let limit: UInt64
    var metrics = URLSessionTaskMetrics(), now: URLSessionTaskTransactionMetrics?
    private(set) var link: Link?
    private var key: String?
    private var redirects = 0
    var partial: Partial?, keepsFile = false

    init(_ t: URLSessionTask, _ s: URLSession) {
        (task, session, held, request) = (t, s, t, t.currentRequest!)
        patience = Load.nanoseconds(request.timeoutInterval == 60 ? s.settings.timeoutIntervalForRequest : request.timeoutInterval)
        let whole = Load.nanoseconds(s.settings.timeoutIntervalForResource)
        limit = whole == .max ? .max : _now(0) &+ whole
    }
    private static func nanoseconds(_ t: TimeInterval) -> UInt64 { t <= 0 || t >= 1e9 ? .max : UInt64(t * 1e9) }

    func start(cancelled: Bool = false) { stack = _spawn { [self] in run(cancelled) } }
    func wake() { _wake(stack) }
    /// Ends it from outside, for this reason.
    func stop(_ e: any Error) { if why == nil, !over { why = e; _wake(stack) } }

    // MARK: Waiting

    func check() throws {
        if let why { throw why }
        if let turned { serve(turned) }
        if limit != .max, _now(0) >= limit { throw failure(-1001, stream: (-2102, 4), under: false) }
    }
    private var until: UInt64 { min(limit, patience == .max ? .max : active &+ patience) }
    /// Waits until somebody wakes it, not past the time that it may.
    func wait(patient: Bool = false, before: UInt64 = .max) throws {
        try check()
        let t = min(patient ? limit : until, soonest, before)
        if t != .max { _wakeAt(stack, t) }
        _park()
        if t != .max { _wakeAt(stack, 0) }
        try check()
        if !patient, _now(0) >= until { throw late }
    }
    private var late: any Error { failure(-1001, stream: (-2102, 4)) }
    /// Waits for a file, or for who ends it.
    private func wait(_ file: Int32, _ events: UInt16) throws -> UInt16 {
        while true {
            try check()
            let came = _waitFiles([(file, events)], until: min(until, soonest))[0]
            if came != 0 { return came }
            if _now(0) >= until { try check(); throw late }
        }
    }
    /// Waits until this has something to read (1), or takes something (4).
    private func wait(_ l: Link, _ events: UInt16) throws -> UInt16 {
        guard let lane = l.lane else { return try wait(l.file, events) }
        while true { try check(); let now = lane.may(events); if now != 0 { return now }; try wait() }
    }
    /// A task that was suspended does nothing until it goes on.
    private func pause() throws { while task.state == .suspended { try wait(patient: true); active = _now(0) } }

    // MARK: What the delegates hear

    private var hasDelegate: Bool { task.delegate != nil || session.delegate is any URLSessionTaskDelegate }
    func tell(_ body: @escaping (any URLSessionTaskDelegate) -> Void) {
        guard hasDelegate else { return }
        let session = session, task = held ?? task
        session.call {
            if task.hears(body) { return }
            if let d = session.delegate as? any URLSessionTaskDelegate { body(d) }
        }
    }
    private func tellData(_ body: @escaping (any URLSessionDataDelegate) -> Void) { tell { if let d = $0 as? any URLSessionDataDelegate { body(d) } else { Unheard.say() } } }
    private func tellDownload(_ body: @escaping (any URLSessionDownloadDelegate) -> Void) { tell { if let d = $0 as? any URLSessionDownloadDelegate { body(d) } else { Unheard.say() } } }

    private final class Answer<T> { var said: T? }
    /// Asks the delegates something and waits for what they say: by a closure, or by a function that is waited for.
    private func ask<T>(_ none: T, _ call: @escaping (any URLSessionTaskDelegate, @escaping (T) -> Void) -> Void, _ other: @escaping (any URLSessionTaskDelegate) async -> T) throws -> T {
        guard hasDelegate else { return none }
        let answer = Answer<T>(), me = stack
        let give: (T) -> Void = { if answer.said == nil { answer.said = $0; _wake(me) } }
        let session = session, task = task
        session.call {
            let all = [task.delegate, session.delegate as? any URLSessionTaskDelegate].compactMap { $0 }
            for d in all { if Unheard.heard({ call(d, give) }) { return } }
            Task {
                for d in all { if let r = await Unheard.heard({ await other(d) }) { give(r); return } }
                give(none)
            }
        }
        while answer.said == nil { try wait(patient: true) }
        active = _now(0)
        return answer.said!
    }

    // MARK: What goes wrong

    private static let words: [Int: String] = [
        -1: "unknown error", -999: "cancelled", -1000: "bad URL", -1001: "The request timed out.", -1002: "unsupported URL", -1003: "A server with the specified hostname could not be found.", -1004: "Could not connect to the server.", -1005: "The network connection was lost.", -1007: "too many HTTP redirects", -1008: "resource unavailable", -1009: "The Internet connection appears to be offline.", -1011: "There was a bad response from the server.", -1015: "cannot decode raw data", -1016: "cannot decode content data", -1017: "cannot parse response", -1021: "request body stream exhausted",
        -1022: "The resource could not be loaded because the App Transport Security policy requires the use of a secure connection.", -1100: "The requested URL was not found on this server.", -1102: "You do not have permission to access the requested resource.", -1103: "resource exceeds maximum size", -1200: "A TLS error caused the secure connection to fail.", -3000: "cannot create file", -3001: "cannot open file", -3003: "cannot write to file",
    ]
    private var label: String { "\(task.description)" }
    func failure(_ code: Int, stream: (Int, Int)? = nil, under: Bool = true, words: String? = nil, info: [String: Any] = [:], below: [String: Any] = [:]) -> any Error {
        // A WebSocket's says no more than this.
        let under = under && !(task is URLSessionWebSocketTask), stream = task is URLSessionWebSocketTask ? nil : stream
        var all = info, inner = below
        if let url = request.url { all["NSErrorFailingURLKey"] = url; all["NSErrorFailingURLStringKey"] = url.absoluteString }
        all[NSLocalizedDescriptionKey] = words ?? Load.words[code]
        if let stream { for (k, v) in [("_kCFStreamErrorCodeKey", stream.0), ("_kCFStreamErrorDomainKey", stream.1)] { all[k] = NSNumber(value: v); inner[k] = NSNumber(value: v) } }
        if under, code != -999 {
            if let p = link?.peer, [-1005, -1015, -1017].contains(code) { var raw = p.raw; (raw[0], raw[1]) = (UInt8(raw.count), p.isV6 ? 30 : 2); inner["NSErrorPeerAddressKey"] = Data(raw) }
            all[NSUnderlyingErrorKey] = NSError(domain: "kCFErrorDomainCFNetwork", code: code, userInfo: inner)
        }
        return NSURLError(domain: NSURLErrorDomain, code: code, userInfo: marked(all))
    }
    func marked(_ info: [String: Any]) -> [String: Any] { var all = info; all["_NSURLErrorRelatedURLSessionTaskErrorKey"] = [label]; all["_NSURLErrorFailingURLSessionTaskErrorKey"] = label; return all }
    /// Who asked for a part of a task's work isn't told whose it was.
    static func unmarked(_ n: NSError) -> NSError { NSURLError(domain: n.domain, code: n.code, userInfo: n.userInfo.filter { !["_NSURLErrorRelatedURLSessionTaskErrorKey", "_NSURLErrorFailingURLSessionTaskErrorKey"].contains($0.key) }) }
    private func lost() -> any Error { failure(-1005, stream: (-4, 4)) }
    private func unread() -> any Error { failure(-1017, stream: (-1, 4)) }
    /// Why a lane came to its end, in an app's words for the protocol's numbers
    private func lost(_ l: Lane) -> any Error {
        switch l.wrong {
        case 1, 2, 8, 10: failure(-1005, stream: (57, 1))
        case 3, 9: unread()
        case 4: failure(-1001, stream: (60, 1))
        case 5: failure(-1005, stream: (53, 1))
        case 6: failure(-1000, stream: (22, 1))
        case 7: failure(-1004, stream: (-2200, 4))
        case 11: NSError(domain: "kCFErrorDomainCFNetwork", code: 303, userInfo: marked(["_kCFStreamErrorCodeKey": NSNumber(value: -2205), "_kCFStreamErrorDomainKey": NSNumber(value: 4)]))
        case 12: failure(-1005, stream: (54, 1))
        default: lost()
        }
    }

    // MARK: From beginning to end

    private func run(_ cancelled: Bool) {
        do {
            if cancelled { while why == nil { _park() }; try check() }
            try pause()
            try prepare()
            if let t = task as? URLSessionWebSocketTask { try converse(t) } else if let t = task as? URLSessionStreamTask { try stream(t) } else {
                do {
                    if let u = (task as? URLSessionUploadTask)?.again { place = u.place }
                    var resumes = place != nil
                    while true {
                        do {
                            if try resumes && !takeUp() { break }
                            while let next = try load() { request = next; task.currentRequest = next }
                            break
                        } catch let e as NSURLError where e.code == -1005 && !asksHowMuch && why == nil && cuts < 3 && (upload != nil || uploads && place != nil && sent.isStream) {
                            // What was cut off goes on by itself where the server has said how.
                            letGo(false)
                            (resumes, cuts) = (true, cuts + 1)
                        }
                    }
                    if let turned { try stay(turned) }
                } catch is Turned { try stream(task as! URLSessionStreamTask) } catch { if let turned { leave(turned, error) }; throw error }
            }
            finish(nil)
        } catch { finish(error) }
        held = nil
    }
    /// What was a request's goes on as a stream of what comes over the connection.
    private struct Turned: Error {}
    /// The stream that the body of an answer became
    private var turned: URLSessionStreamTask?
    private var soonest: UInt64 { turned?.soonest ?? .max }
    private func prepare() throws {
        if let d = task as? URLSessionDownloadTask {
            if d.lost { throw failure(-3003) }
            if let p = d.partial { request.setValue("bytes=\(p.size)-", forHTTPHeaderField: "Range"); request.setValue(p.mark, forHTTPHeaderField: "If-Range") }
        }
        if let u = task as? URLSessionUploadTask {
            if let f = u.file {
                let s = _native_stat(f.path, true)
                if s.isEmpty { throw failure(-1100) }
                sent = .file(f.path, s[1])
            } else if u.streams { sent = .stream(try newStream(), nil) }
            uploads = true
        }
        if let b = request.httpBody { sent = .bytes(b.array) } else if let s = request.httpBodyStream { sent = .stream(s, request.value(forHTTPHeaderField: "Content-Length").flatMap { Int($0) }) }
    }
    private var uploads = false
    /// Where the rest of an upload may go if this is cut off, once the server has said so; how much it has already, and that it is asked for that
    private var place: URL?, from = 0, asksHowMuch = false
    /// What the rest of it goes in place of, and how often it was cut off without more of it there. UNMEASURED: how often is too often
    private var part: URLRequest?, cuts = 0
    /// What it takes to go on with it later
    var upload: Upload? {
        guard uploads, let place else { return nil }
        switch sent {
        case .bytes(let b): return Upload(request: task.originalRequest!, place: place, bytes: b, file: nil)
        case .file(let f, _): return Upload(request: task.originalRequest!, place: place, bytes: nil, file: f)
        default: return nil
        }
    }
    /// The server says how much it has, and the rest follows. Where it has all of it, or knows of none, that is the answer to all of it, and nothing follows.
    private func takeUp() throws -> Bool {
        let all = sent, had = from
        from = 0
        part = part ?? request
        request = part!
        (request.url, request.httpMethod, sent, asksHowMuch) = (place, "HEAD", .none, true)
        let a = try exchange([], false), r = a.response
        if !(200...299).contains(r.statusCode) || r.value(forHTTPHeaderField: "Upload-Complete") == "?1" { try deliver(a, "HEAD"); return false }
        now!.response = nil
        try a.skip()
        letGo(a.isWhole)
        (sent, asksHowMuch) = (all, false)
        let n = min(max(r.value(forHTTPHeaderField: "Upload-Offset").flatMap { Int($0) } ?? 0, 0), all.size ?? .max)
        if n > had { cuts = 0 }
        from = n
        // (A stream has no way back: who made it makes the rest of it.)
        if sent.isStream { sent = .stream(try newStream(from: n), nil) }
        request.httpMethod = "PATCH"
        request.setValue("application/partial-upload", forHTTPHeaderField: "Content-Type")
        request.setValue("\(n)", forHTTPHeaderField: "Upload-Offset")
        return true
    }
    /// How much of the body is to go
    private var size: Int? { sent.size.map { $0 - from } }
    /// UNMEASURED: what becomes of an upload whose delegate knows of no rest
    private func newStream(from n: Int? = nil) throws -> InputStream {
        let task = task, s = if let n { try ask(nil, { d, h in d.urlSession(self.session, task: task, needNewBodyStreamFrom: Int64(n), completionHandler: h) }, { d in await d.urlSession(self.session, needNewBodyStreamForTask: task, from: Int64(n)) }) }
            else { try ask(nil, { d, h in d.urlSession(self.session, task: task, needNewBodyStream: h) }, { d in await d.urlSession(self.session, needNewBodyStreamForTask: task) }) }
        guard let s else { throw failure(-1021) }
        return s
    }

    private func finish(_ e: (any Error)?) {
        over = true
        letGo(false)
        var e = e
        if let n = e as? NSURLError, n.code != -999, resumable, let data = partial?.data { keepsFile = true; var i = n.userInfo; i[NSURLSessionDownloadTaskResumeData] = data; e = NSURLError(domain: n.domain, code: n.code, userInfo: i) }
        if let n = e as? NSURLError, n.code != -999, let d = upload?.data { var i = n.userInfo; i[NSURLSessionUploadTaskResumeData] = d; e = NSURLError(domain: n.domain, code: n.code, userInfo: i) }
        if let p = partial, e != nil, !keepsFile { _ = _native_unlink(p.file) }
        task.error = e
        now?.responseEndDate = e == nil ? Date() : nil
        let data = task as? URLSessionDataTask, download = task as? URLSessionDownloadTask, file = e == nil ? partial?.file : nil, task = held!, session = session
        if data != nil, !uploads { session.call { task.state = .completed } }
        collect()
        // No more is asked of it.
        let response = task.response
        if let h = data?.handler {
            let bytes = Data(whole: whole)
            whole = []
            session.call { task.state = .completed; task.progressed(); h(e == nil ? bytes : nil, response, e) }
        } else if let h = download?.handler {
            let keeps = download!.keeps
            session.call {
                task.state = .completed
                task.progressed()
                h(file.map { URL(fileURLWithPath: $0) }, response, e)
                if let file, !keeps { _ = _native_unlink(file) }
            }
        } else if let f = data?.feed {
            task.state = .completed
            f.finish(e.map { .failure($0) } ?? .success(()))
        } else {
            if let file, let download {
                tellDownload { $0.urlSession(session, downloadTask: download, didFinishDownloadingTo: URL(fileURLWithPath: file)) }
                session.call { _ = _native_unlink(file) }
            }
            session.call { task.state = .completed; task.progressed() }
            // Who has the streams of it hears no more of the task.
            if (task as? URLSessionStreamTask)?.isCaptured != true { tell { $0.urlSession(session, task: task, didCompleteWithError: e) } }
        }
        after?()
        session.over(task)
    }

    /// What was measured goes to the delegate, once.
    func collect() {
        guard !collected, !(task is URLSessionStreamTask) else { return }
        collected = true
        metrics.taskInterval = DateInterval(start: metrics.taskInterval.start, end: Date())
        let all = metrics, task = held!, session = session
        tell { $0.urlSession(session, task: task, didFinishCollecting: all) }
    }
    private var collected = false
    /// What is done when the delegate has heard of the end
    var after: (() -> Void)?

    /// One request and its answer; the next request, when the answer is to go elsewhere.
    private func load() throws -> URLRequest? {
        for c in (session === URLSession.shared ? URLProtocol.registered : []) + (session.settings.protocolClasses ?? []).compactMap({ $0 as? URLProtocol.Type }) {
            if c is SystemProtocol.Type { break }
            if c.canInit(with: task) { return try foreign(c) }
        }
        now = nil
        switch request.url?.scheme?.lowercased() {
        case "http", "https":
            // What has no path has the shortest one from here on.
            if let u = request.url, u.path(percentEncoded: true).isEmpty, var c = URLComponents(url: u, resolvingAgainstBaseURL: true) {
                c.path = "/"
                request.url = c.url
                task.currentRequest = request
            }
            return try http()
        case "file": try file()
        case "data": try data()
        case "about":
            guard request.url!.absoluteString == "about:blank" else { throw failure(-1002) }
            try begin(URLResponse(url: request.url!, mimeType: "text/html", expectedContentLength: 0, textEncodingName: nil))
        case "ftp": unready("ftp: in URLSession")
        default: throw failure(-1002)
        }
        return nil
    }
    private func file() throws {
        let path = request.url!.path, s = _native_stat(path, true)
        if s.isEmpty { throw failure(_native_error() == 13 ? -1102 : -1100) }
        if Files.type(s) != Files.fileBit { throw NSURLError(domain: NSPOSIXErrorDomain, code: 21, userInfo: marked(["_kCFStreamErrorCodeKey": 21, "_kCFStreamErrorDomainKey": 1])) }
        let f = _native_open(path, 0o2000000, 0)
        if f < 0 { throw failure(-1102) }
        defer { _ = _native_close(f) }
        try begin(URLResponse(url: request.url!, mimeType: Kinds.type(ofFile: path), expectedContentLength: s[1], textEncodingName: nil))
        while true {
            let piece = [UInt8](unsafeUninitializedCapacity: 1 << 17) { room, n in n = max(0, _native_read(f, room.baseAddress!, 1 << 17)) }
            if piece.isEmpty { break }
            try give(piece)
        }
    }
    private func data() throws {
        let all = request.url!.absoluteString.dropFirst(5)
        guard let comma = all.firstIndex(of: ",") else { throw failure(-1002) }
        var parts = all[..<comma].split(separator: ";", omittingEmptySubsequences: false).map(String.init)
        let based = parts.count > 1 && parts.last!.lowercased() == "base64", said = String(all[all.index(after: comma)...])
        if based { parts.removeLast() }
        let type = parts[0].isEmpty ? "text/plain" : parts[0].lowercased(), charset = parts.dropFirst().first { $0.lowercased().hasPrefix("charset=") }.map { String($0.dropFirst(8)).lowercased() }
        let bytes = based ? Data(base64Encoded: said.removingPercentEncoding ?? said, options: .ignoreUnknownCharacters) : Data(Kinds.unescaped(said))
        guard let bytes else { throw failure(-1000) }
        try begin(URLResponse(url: request.url!, mimeType: type, expectedContentLength: bytes.count, textEncodingName: charset))
        if !bytes.isEmpty { try give(bytes.array) }
    }

    // MARK: An answer, whoever gives it

    private var whole: [UInt8] = [], handed = 0, unsaid = 0, out: Int32 = -1, keep: [UInt8]?, policy = URLCache.StoragePolicy.allowed
    /// The answer has begun: who asked says what is to become of it.
    private func begin(_ r: URLResponse, resumed: Int? = nil) throws {
        task.response = r
        now?.response = r
        task.countOfBytesExpectedToReceive = max(0, r.expectedContentLength) == 0 && r.expectedContentLength < 0 ? NSURLSessionTransferSizeUnknown : r.expectedContentLength
        if let d = task as? URLSessionDataTask {
            if let f = d.feed { let b = f.begun; f.begun = nil; b?(.success(r)) }
            else if d.handler != nil { whole.reserveCapacity(Int(min(max(0, r.expectedContentLength), 1 << 26))) }
            else {
                // Until it is said how it goes on, the task doesn't.
                task.state = .suspended
                let session = session, how = try ask(.allow, { ($0 as? any URLSessionDataDelegate)?.urlSession(session, dataTask: d, didReceive: r, completionHandler: $1) ?? Unheard.say() }, { await ($0 as? any URLSessionDataDelegate)?.urlSession(session, dataTask: d, didReceive: r) ?? { Unheard.say(); return .allow }() })
                if how != .becomeDownload, how != .becomeStream { task.state = .running }
                switch how {
                case .allow: break
                case .cancel: throw failure(-999)
                case .becomeStream:
                    // After a change of protocols it's the connection, and the same task; else a new one, for what is in the body.
                    let raw = (r as? HTTPURLResponse)?.statusCode == 101, t = URLSessionStreamTask()
                    t.begin(task.originalRequest!)
                    (t.currentRequest, t.response, t.session, t.load, t.state, t.taskIdentifier, t.delegate) = (task.currentRequest, r, session, self, raw ? .running : .suspended, raw ? task.taskIdentifier : session.newIdentifier(), task.delegate)
                    if let url = request.url, let h = url.host() { (t.host, t.port) = (h, port(url)) }
                    if raw {
                        t.countOfBytesExpectedToReceive = NSURLSessionTransferSizeUnknown
                        let link = link!
                        if !link.back() { unready("URLSession.ResponseDisposition.becomeStream after so much of the answer") }
                        _ = hand()
                        self.link = link
                    } else { t.body = Pair(1 << 17); turned = t }
                    tellData { $0.urlSession(session, dataTask: d, didBecome: t) }
                    session.becomes(d, t)
                    session.call { d.state = .completed }
                    (held, task) = (t, t)
                    if raw { throw Turned() }
                case .becomeDownload:
                    let t = URLSessionDownloadTask()
                    t.begin(task.originalRequest!)
                    (t.currentRequest, t.response, t.session, t.load, t.state, t.taskIdentifier, t.delegate) = (task.currentRequest, r, session, self, .running, task.taskIdentifier, task.delegate)
                    t.countOfBytesExpectedToReceive = task.countOfBytesExpectedToReceive
                    tellData { $0.urlSession(session, dataTask: d, didBecome: t) }
                    session.becomes(d, t)
                    session.call { d.state = .completed }
                    become(t)
                }
            }
        }
        if task is URLSessionDownloadTask { try open(resumed) }
    }
    private func become(_ t: URLSessionDownloadTask) { held = t; task = t }

    private func open(_ resumed: Int?) throws {
        let download = task as! URLSessionDownloadTask, session = session
        if let p = download.partial {
            let total = resumed != nil ? Int64(p.size) + max(0, download.countOfBytesExpectedToReceive) : download.countOfBytesExpectedToReceive
            partial = p
            out = _native_open(p.file, 0o2000101 | (resumed != nil ? 0 : 0o1000), 0o600)
            if out >= 0, resumed != nil { _ = _native_truncate(out, p.size); _ = _native_seek(out, 0, 2) }
            let at = Int64(resumed != nil ? p.size : 0)
            if resumed == nil { partial!.size = 0 }
            download.countOfBytesReceived = at
            download.countOfBytesExpectedToReceive = total
            tellDownload { $0.urlSession(session, downloadTask: download, didResumeAtOffset: at, expectedTotalBytes: total) }
        } else {
            let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"), name = "CFNetworkDownload_" + String((0..<6).map { _ in letters.randomElement()! }) + ".tmp"
            let h = task.response as? HTTPURLResponse, mark = h?.value(forHTTPHeaderField: "Etag").flatMap { $0.hasPrefix("W/") ? nil : $0 } ?? h?.value(forHTTPHeaderField: "Last-Modified") ?? ""
            partial = Partial(task.originalRequest!, NSTemporaryDirectory() + name, 0, mark)
            out = _native_open(partial!.file, 0o2000301, 0o600)
        }
        if out < 0 { throw failure(-3000) }
        resumable = (task.response as? HTTPURLResponse).map { [200, 206].contains($0.statusCode) } ?? false && request.httpMethod == "GET" && !partial!.mark.isEmpty
    }
    /// Without a mark of the server's nobody could say that it is still the same.
    private(set) var resumable = false

    /// A piece of what was asked for.
    private func give(_ piece: [UInt8]) throws {
        if let b = turned?.body {
            // It is read whether the task goes on or not.
            b.held += piece
            b.input?.tell([])
            b.reads.callAll()
            active = _now(0)
            try check()
            while b.held.count >= b.room { try wait(patient: true) }
            return
        }
        try pause()
        let n = piece.count, task = task, session = session
        task.countOfBytesReceived += Int64(n)
        if keep != nil { if max(keep!.count, whole.count) + n > keepMost { keep = nil } else if (task as? URLSessionDataTask)?.handler == nil { keep! += piece } }
        if let download = task as? URLSessionDownloadTask {
            var at = 0
            while at < n {
                let w = piece.withUnsafeBytes { _native_write(out, $0.baseAddress! + at, n - at) }
                if w <= 0 { throw failure(-3003) }
                at += w
            }
            partial!.size += n
            // One who is slow to hear it hears it all at once.
            if download.handler == nil {
                unsaid += n
                if unsaid == n {
                    tellDownload { [self] d in
                        let now = Int64(unsaid)
                        unsaid = 0
                        d.urlSession(session, downloadTask: download, didWriteData: now, totalBytesWritten: download.countOfBytesReceived, totalBytesExpectedToWrite: download.countOfBytesExpectedToReceive)
                    }
                }
            }
        } else if let d = task as? URLSessionDataTask {
            if let f = d.feed {
                f.add(piece)
                while f.size > 1 << 20 { f.room.wait(until: limit); try check() }
            } else if d.handler != nil {
                // Room for all of it at once, where it is said how much that is
                let all = Int(d.countOfBytesExpectedToReceive)
                if whole.isEmpty, all <= n { whole = piece } else { if whole.isEmpty { whole.reserveCapacity(min(all, 1 << 28)) }; whole += piece }
            }
            else if hasDelegate {
                let bytes = Data(whole: piece)
                handed += n
                tellData { $0.urlSession(session, dataTask: d, didReceive: bytes) }
                session.call { [self] in handed -= n; if handed <= 1 << 20 { _wake(stack) } }
                // Who takes it slowly has the server wait.
                while handed > 1 << 20 { try wait(patient: true) }
            }
        }
        task.progressed()
        active = _now(0)
    }
    private var keepMost: Int { session.settings.urlCache.map { max($0.memoryCapacity, $0.diskCapacity) / 20 - 512 } ?? 0 }

    /// Kept for the next time, unless the delegate has it otherwise.
    private func store(_ r: URLResponse, _ policy: URLCache.StoragePolicy) throws {
        guard let cache = session.settings.urlCache, var bytes = keep else { return }
        keep = nil
        if let d = task as? URLSessionDataTask, d.handler != nil { bytes = whole }
        var c: CachedURLResponse? = CachedURLResponse(response: r, data: Data(whole: bytes), userInfo: nil, storagePolicy: policy)
        if let d = task as? URLSessionDataTask, d.handler == nil, d.feed == nil {
            let session = session, one = c!
            c = try ask(one, { ($0 as? any URLSessionDataDelegate)?.urlSession(session, dataTask: d, willCacheResponse: one, completionHandler: $1) ?? Unheard.say() }, { ($0 as? any URLSessionDataDelegate) == nil ? { Unheard.say(); return one }() : await ($0 as! any URLSessionDataDelegate).urlSession(session, dataTask: d, willCacheResponse: one) })
        }
        if let c { cache.store(c, request) }
    }

    /// Whether to go where the answer says, and with what.
    private func go(to next: URLRequest, _ r: HTTPURLResponse) throws -> URLRequest? {
        redirects += 1
        if redirects > 20 { throw failure(-1007) }
        let task = task, session = session
        let said = try ask(next, { $0.urlSession(session, task: task, willPerformHTTPRedirection: r, newRequest: next, completionHandler: $1) }, { await $0.urlSession(session, task: task, willPerformHTTPRedirection: r, newRequest: next) })
        if said != nil { metrics.redirectCount += 1 }
        return said
    }

    // MARK: An app's own protocol

    private func foreign(_ c: URLProtocol.Type) throws -> URLRequest? {
        var r = redirects == 0 ? c.canonicalRequest(for: request) : request
        // A body goes to it as a stream, as on Apple's systems.
        if case .bytes(let b) = sent { r.setValue("\(b.count)", forHTTPHeaderField: "Content-Length"); r.httpBodyStream = InputStream(data: Data(whole: b)) }
        if case .file(let f, let n) = sent { r.setValue("\(n)", forHTTPHeaderField: "Content-Length"); r.httpBodyStream = InputStream(fileAtPath: f) }
        let ear = ProtocolEar(stack), p = c.init(request: r, cachedResponse: nil, client: ear)
        p.task = task
        now = URLSessionTaskTransactionMetrics(r)
        metrics.transactionMetrics.append(now!)
        // It is told all on one thread, whose run loop turns: what it does later it may do there.
        let loop = RunLoop.current
        loop.lend(to: stack)
        defer { RunLoop.forget(Thread.current) }
        p.startLoading()
        var begun = false, stops = true
        defer { if stops { p.stopLoading() } }
        while true {
            guard let word = ear.next() else {
                let (did, next) = loop.serve()
                if !did { try wait(before: next ?? .max) }
                continue
            }
            active = _now(0)
            switch word {
            case .response(let r, let how):
                if begun { continue }
                (begun, policy) = (true, how)
                keep = how == .notAllowed ? nil : []
                try begin(r)
            case .data(let d): if !d.isEmpty { try give(d.array) }
            case .redirect(let next, let r):
                guard let h = r as? HTTPURLResponse else { return next }
                if let to = try go(to: next, h) { return to }
                try begin(r)
                return nil
            case .cached(let c): try begin(c.response); try give(c.data.array); return nil
            case .challenge(let c):
                // Who is asked doesn't see whose question it is, and what comes back is a login or nothing.
                let s = c.sender!, (what, with) = try asked(URLAuthenticationChallenge(authenticationChallenge: c, sender: ProtocolSender(s)))
                active = _now(0)
                if what == .cancelAuthenticationChallenge {
                    stops = false
                    after = { [session] in session.call { p.stopLoading() } }
                    throw failure(-999)
                }
                if what == .useCredential, let with { s.use(with, for: c) } else { s.performDefaultHandling(for: c) }
            case .failed(let e):
                let n = e as NSError
                throw NSError(domain: n.domain, code: n.code, userInfo: marked(n.userInfo))
            case .end:
                if begun, policy != .notAllowed, let r = task.response { try store(r, policy) }
                return nil
            }
        }
    }

    // MARK: HTTP

    func mayGoOpenly() throws {
        guard let u = request.url, u.scheme?.lowercased() == "http", Kinds.needsSecurity(u.host() ?? "") else { return }
        now = URLSessionTaskTransactionMetrics(request)
        metrics.transactionMetrics.append(now!)
        throw failure(-1022)
    }
    private func http() throws -> URLRequest? {
        let url = request.url!
        guard let host = url.host(), !host.isEmpty else { throw failure(-1004, stream: (61, 1)) }
        try mayGoOpenly()
        server = nil
        let method = request.httpMethod!
        // What is there already
        var how = request.cachePolicy
        if how == .useProtocolCachePolicy { how = session.settings.requestCachePolicy }
        var questions: [(String, String)] = [], known: URLCache.Entry?
        if let cache = session.settings.urlCache, how != .reloadIgnoringLocalCacheData, how != .reloadIgnoringLocalAndRemoteCacheData, request.value(forHTTPHeaderField: "Range") == nil, let e = cache.entry(request), let r = e.held.response as? HTTPURLResponse {
            now = URLSessionTaskTransactionMetrics(request)
            (now!.resourceFetchType, now!.response) = (.localCache, r)
            metrics.transactionMetrics.append(now!)
            let reads = method == "GET" || method == "HEAD", same = reads && e.varies.allSatisfy { $0.value == request.value(forHTTPHeaderField: $0.key) ?? "" }
            let own = (request.value(forHTTPHeaderField: "Cache-Control") ?? "").lowercased(), asks = own.contains("no-cache") || own.contains("no-store") || own.contains("max-age=0")
            if reads, how == .returnCacheDataElseLoad || how == .returnCacheDataDontLoad || how == .useProtocolCachePolicy && same && !asks && r.isFresh(e.came) {
                if let next = redirect(r) { if let to = try go(to: next, r) { return to } }
                try begin(r)
                if !e.held.data.isEmpty { try give(e.held.data.array) }
                return nil
            }
            if same { (questions, known) = (r.questions.filter { request.value(forHTTPHeaderField: $0.0) == nil }, e) }
        }
        if how == .returnCacheDataDontLoad { throw failure(-1008) }
        now = nil
        if !sent.isNone, method == "GET" || method == "HEAD" {
            now = URLSessionTaskTransactionMetrics(request)
            metrics.transactionMetrics.append(now!)
            throw failure(-1103)
        }

        while true {
            let answer = try exchange(questions, how == .reloadIgnoringLocalAndRemoteCacheData)
            let r = answer.response
            if r.statusCode == 304, let known, !questions.isEmpty {
                try answer.skip()
                let new = (known.held.response as! HTTPURLResponse).renewed(r)
                letGo(answer.isWhole)
                session.settings.urlCache?.store(CachedURLResponse(response: new, data: known.held.data, userInfo: known.held.userInfo, storagePolicy: known.held.storagePolicy), request)
                try begin(new)
                if method != "HEAD", !known.held.data.isEmpty { try give(known.held.data.array) }
                return nil
            }
            // (One that passes requests on and wants to know who asks isn't told: that is the answer.)
            if try r.statusCode == 401 && server.opens(self, r) {
                try answer.skip()
                letGo(answer.isWhole)
                if case .stream = sent { sent = .stream(try newStream(), nil) }
                continue
            }
            if let next = redirect(r) {
                if next.url?.scheme?.lowercased() == "file" { throw failure(-1102) }
                if r.mayBeKept(method), session.settings.urlCache != nil { session.settings.urlCache!.store(CachedURLResponse(response: r, data: Data()), request) }
                if let to = try go(to: next, r) {
                    try answer.skip()
                    letGo(answer.isWhole)
                    if to.httpMethod == "GET" || to.httpMethod == "HEAD" { sent = .none } else if let b = to.httpBody { sent = .bytes(b.array) } else if case .stream = sent { sent = .stream(try newStream(), nil) }
                    return to
                }
            }
            try deliver(answer, method)
            return nil
        }
    }
    /// The request that an answer sends to, if it does.
    private func redirect(_ r: HTTPURLResponse) -> URLRequest? {
        guard [301, 302, 303, 307, 308].contains(r.statusCode), let to = r.value(forHTTPHeaderField: "Location"), var url = URL(string: to, relativeTo: request.url)?.absoluteURL else { return nil }
        if url.fragment == nil, let f = request.url!.fragment, var c = URLComponents(url: url, resolvingAgainstBaseURL: true) { c.fragment = f; url = c.url ?? url }
        var next = request
        next.url = url
        (next.httpBody, next.httpBodyStream) = (nil, nil)
        let method = request.httpMethod!, becomes = r.statusCode == 303 || method == "POST" && (r.statusCode == 301 || r.statusCode == 302)
        if becomes { next.httpMethod = "GET" }
        for (k, v) in session.settings.httpAdditionalHeaders ?? [:] { if let k = k as? String, next.value(forHTTPHeaderField: k) == nil { next.setValue("\(v)", forHTTPHeaderField: k) } }
        for k in ["Authorization", "Host"] + (becomes ? ["Content-Type", "Content-Length"] : []) { next.setValue(nil, forHTTPHeaderField: k) }
        if !becomes, !sent.isNone {
            if let n = sent.size { next.setValue("\(n)", forHTTPHeaderField: "Content-Length") }
            if method == "POST", next.value(forHTTPHeaderField: "Content-Type") == nil { next.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type") }
        }
        for (k, v) in [("Accept", "*/*"), ("Accept-Language", Kinds.languages), ("Accept-Encoding", url.scheme == "https" ? "gzip, deflate, br" : "gzip, deflate")] where next.value(forHTTPHeaderField: k) == nil { next.setValue(v, forHTTPHeaderField: k) }
        return next
    }

    /// What goes over the wire before the body
    private func head(_ all: [(String, String)]) -> String { "\(request.httpMethod!) \(target) HTTP/1.1\r\n" + all.map { "\($0.0): \($0.1)\r\n" }.joined() + "\r\n" }
    /// The same for HTTP/2: what is said of the connection isn't, each cookie is by itself, and how urgent it is goes along.
    private func laneHead(_ all: [(String, String)]) -> [(String, String)] {
        var out = [(":method", request.httpMethod!), (":scheme", "https"), (":path", target)], urgent = false
        for (k, v) in all {
            let k = k.lowercased()
            switch k {
            case "host": out.insert((":authority", v), at: 3)
            case "connection", "keep-alive", "proxy-connection", "transfer-encoding", "upgrade": break
            case "cookie": for c in v.split(separator: ";") { out.append((k, c.trimmingCharacters(in: .whitespaces))) }
            default: urgent = urgent || k == "priority"; out.append((k, v))
            }
        }
        if !urgent { out.append(("priority", urgency)) }
        return out
    }
    private func fields(_ more: [(String, String)], _ noCache: Bool) -> [(String, String)] {
        let url = request.url!, secure = url.scheme!.lowercased() == "https", method = request.httpMethod!
        var all: [(String, String)] = []
        func has(_ k: String) -> Bool { let l = k.lowercased(); return all.contains { $0.0.lowercased() == l } }
        func add(_ k: String, _ v: @autoclosure () -> String) { if !has(k) { all.append((k, v())) } }
        var own = (request.allHTTPHeaderFields ?? [:]).sorted { $0.key < $1.key }
        if let i = own.firstIndex(where: { $0.key == "Host" }) { all.append(own.remove(at: i)) } else { all.append(("Host", named(url))) }
        for (k, v) in own where k.lowercased() != "connection" { all.append((k, v)) }
        all += more
        if noCache { add("Cache-Control", "no-cache") }
        if method == "POST", !sent.isNone, sent.size != 0 { add("Content-Type", "application/x-www-form-urlencoded") }
        let extra = session.settings.httpAdditionalHeaders ?? [:]
        add("Connection", "keep-alive")
        for (k, v) in extra.sorted(by: { "\($0.key)" < "\($1.key)" }) { add(HeaderName.plain("\(k)"), "\(v)") }
        add("Accept", "*/*")
        if let jar = session.settings.httpCookieStorage, request.httpShouldHandleCookies, !has("Cookie"), let c = jar.cookies(for: url), !c.isEmpty { add("Cookie", HTTPCookie.requestHeaderFields(with: c)["Cookie"]!) }
        if way?.kind == .web, !(task is URLSessionWebSocketTask) { add("Proxy-Connection", "keep-alive") }
        if !has("Authorization"), let f = server.known(session, method, target) { add("Authorization", f) }
        add("User-Agent", Kinds.agent)
        add("Accept-Language", Kinds.languages)
        if uploads, asksHowMuch || sent.size != 0 { if !asksHowMuch { add("Upload-Complete", "?1") }; add("Upload-Draft-Interop-Version", "6") }
        if let n = size { if n > 0 || asksHowMuch || !(method == "GET" || method == "HEAD") { add("Content-Length", "\(n)") } } else { add("Transfer-Encoding", "chunked") }
        add("Accept-Encoding", secure ? "gzip, deflate, br" : "gzip, deflate")
        if !session.settings.usesClassicLoadingMode { add("Priority", urgency) }
        return arranged(all, Set(own.map { $0.key.lowercased() }))
    }
    private var urgency: String { "u=\(max(0, 7 - Int((task.priority * 8).rounded(.up))))" }
    /// In the order that Apple's has them in: there it comes of a table of hashes, and this is what that gives for the usual requests. What an app has of its own comes first.
    private func arranged(_ all: [(String, String)], _ own: Set<String>) -> [(String, String)] {
        let names = all.map { $0.0.lowercased() }, later: [String]
        if !session.settings.usesClassicLoadingMode {
            later = ["content-length", "user-agent", "accept", "accept-language", "priority", "accept-encoding", "upload-draft-interop-version", "upload-complete", "cookie", "connection"].filter { !own.contains($0) }
        } else if task is URLSessionWebSocketTask {
            // One more of the app's has the table be another.
            let more = own.contains { !["pragma", "cookie", "sec-websocket-protocol"].contains($0) }
            later = ["pragma"] + (more ? ["accept-encoding"] : []) + ["user-agent", "sec-websocket-protocol", "sec-websocket-key", "sec-websocket-version", "upgrade", "accept", "sec-websocket-extensions", "authorization", "accept-language"] + (more ? [] : ["accept-encoding"]) + ["connection"]
        } else if names.count < 7 {
            later = ["accept", "accept-language", "connection", "accept-encoding", "user-agent"]
        } else if names.contains("upload-complete") {
            later = ["content-type", "upload-draft-interop-version", "connection", "upload-complete", "accept", "cookie", "accept-language", "content-length", "accept-encoding", "user-agent"]
        } else if own.contains("content-type"), own.subtracting(["content-type", "accept", "authorization"]).isEmpty, names.contains("content-length") {
            // What an app says to a server of JSON
            later = own.contains("authorization") ? ["content-type", "cookie", "user-agent", "connection", "accept", "accept-language", "authorization", "accept-encoding", "content-length"]
                : ["content-type", "connection", "accept", "cookie", "user-agent", "content-length", "accept-language", "accept-encoding"]
        } else {
            let early = !["content-length", "authorization", "referer", "priority"].allSatisfy { !names.contains($0) }
            later = ["content-type"] + (early ? ["connection"] : []) + ["proxy-connection", "accept", "cookie", "user-agent", "accept-language", "content-length", "authorization", "referer", "priority", "accept-encoding"] + (early ? [] : ["connection"])
        }
        return all.enumerated().sorted { a, b in
            func place(_ i: Int) -> Int { names[i] == "host" ? -2 : later.firstIndex(of: names[i]) ?? -1 }
            let (x, y) = (place(a.offset), place(b.offset))
            return x == y ? a.offset < b.offset : x < y
        }.map(\.element)
    }
    private var target: String {
        let u = request.url!, p = u.path(percentEncoded: true), rest = (p.isEmpty ? "/" : p) + (u.query(percentEncoded: true).map { "?" + $0 } ?? "")
        // Who passes it on is told where to.
        return way?.kind == .web ? "http://\(named(u))\(rest)" : rest
    }
    /// A server as it is called in a request
    private func named(_ u: URL) -> String { let h = u.host(percentEncoded: true) ?? ""; return (h.contains(":") ? "[\(u.host()!)]" : h) + (u.port.map { $0 == (u.scheme!.lowercased() == "https" ? 443 : 80) ? "" : ":\($0)" } ?? "") }

    // MARK: Who asks for a name

    private func port(_ u: URL) -> Int { u.port ?? (u.scheme?.lowercased() == "https" ? 443 : 80) }
    /// The server of this request, and who stands between, if that one is asked as well
    private var server: Door!, between: Door?, way: _Between?
    /// Who wants to know who asks, and how far that has come
    private final class Door {
        private let host: String, port: Int, name: String, isBetween: Bool
        private var between: _Between?
        private var refused = 0, tried: URLCredential?, nobody = false, login: Login?, accepted: (URLProtectionSpace, URLCredential)?, own: URLCredential?
        init(_ url: URL, _ port: Int) {
            (host, self.port, name, isBetween) = (url.host()!, port, url.scheme!.lowercased(), false)
            if let u = url.user(), let p = url.password() { own = URLCredential(user: u.removingPercentEncoding ?? u, password: p.removingPercentEncoding ?? p, persistence: .forSession) }
        }
        init(_ w: _Between) {
            (host, port, name, isBetween, between) = (w.host, w.port, NSURLProtectionSpaceHTTPSProxy, true, w)
            if let u = w.user { own = URLCredential(user: u, password: w.password ?? "", persistence: .forSession) }
        }
        private func space(_ s: URLSession) -> URLProtectionSpace? { s.logins.keys.first { $0.host == host && $0.port == port && $0.isProxy() == isBetween && ($0.proxyType ?? $0.protocol) == name } }
        /// What is said of who asks: what was found just now
        func found(_ method: String, _ target: String) -> String? { login?.field(method, target) }
        /// And what was good before
        func known(_ s: URLSession, _ method: String, _ target: String) -> String? {
            guard let k = space(s) else { return nil }
            return s.logins[k]!.field(method, target)
        }
        func isOf(_ w: _Between) -> Bool { between == w }
        /// Whether there is an answer to one that wants to know who asks
        func opens(_ load: Load, _ r: HTTPURLResponse) throws -> Bool {
            let offers = Offer.all(r.value(forHTTPHeaderField: isBetween ? "Proxy-Authenticate" : "Www-Authenticate") ?? "")
            let able = ["digest", "basic"].compactMap { k in offers.first { $0.scheme == k && (k == "basic" || ["", "MD5", "MD5-SESS", "SHA-256", "SHA-256-SESS"].contains(($0.parts["algorithm"] ?? "").uppercased())) } }
            guard let first = able.first, !nobody else { return false }
            let task = load.task, session = load.session, storage = session.settings.urlCredentialStorage
            login = nil
            if let k = space(session) { session.logins[k] = nil }
            for o in able {
                let method = o.scheme == "basic" ? NSURLAuthenticationMethodHTTPBasic : NSURLAuthenticationMethodHTTPDigest
                let space = between.map { URLProtectionSpace(met: $0, method) } ?? URLProtectionSpace(host, port, name, first.parts["realm"], method)
                if refused == 0, tried == nil, let own { tried = own; return use(o, space, own) }
                // Whose login an app gave to the Network framework isn't asked for another.
                if isBetween, own != nil { return false }
                let proposed = isBetween ? nil : tried ?? storage?.defaultCredential(for: space), c = URLAuthenticationChallenge(space, proposed, refused, r)
                let (what, with): (URLSession.AuthChallengeDisposition, URLCredential?) = try load.ask((.performDefaultHandling, nil), { d, h in d.urlSession(session, task: task, didReceive: c) { h(($0, $1)) } }, { await $0.urlSession(session, task: task, didReceive: c) })
                switch what {
                case .cancelAuthenticationChallenge: throw load.failure(-999)
                case .rejectProtectionSpace: continue
                case .performDefaultHandling:
                    guard refused == 0, let proposed else { continue }
                    tried = proposed
                    return use(o, space, proposed)
                case .useCredential:
                    guard let with, with.user != nil else { return false }
                    tried = with
                    return use(o, space, with)
                }
            }
            // Nobody knows more: it is asked for once more, by nobody, and what comes then is the answer.
            if refused > 0, !nobody { nobody = true; return true }
            return false
        }
        private func use(_ o: Offer, _ s: URLProtectionSpace, _ c: URLCredential) -> Bool {
            refused += 1
            login = Login(o, c)
            accepted = (s, c)
            return true
        }
        /// It was let in, or what stood in the way was something else: that is good for the session from here on.
        func passed(_ session: URLSession) {
            if let (s, c) = accepted, c.persistence != .none, let login { session.logins[s] = login; session.settings.urlCredentialStorage?.set(c, for: s) }
            accepted = nil
        }
    }

    // MARK: Sending and taking

    /// The connection goes to who needs one next, or is closed.
    private func letGo(_ good: Bool) {
        if let lane = link?.lane { link = nil; lane.close(); return }
        guard let key else { link?.close(); link = nil; return }
        self.key = nil
        let l = link
        link = nil
        if good, let l { session.pool.give(key, l) } else { l?.close(); session.pool.give(key, nil) }
    }
    /// The connection goes to who isn't the session's any more.
    func hand() -> Link? { let l = link; link = nil; if let key { self.key = nil; session.pool.give(key, nil) }; return l }
    func has(_ l: Link) { link = l }
    func connect(_ url: URL, fresh: Bool) throws -> Bool {
        var all = session.settings.ways(url, tunnels: task is URLSessionStreamTask)
        while true {
            way = all.removeFirst()
            guard let way else { between = nil; return try connect(url, fresh, nil) }
            if between?.isOf(way) != true { between = Door(way) }
            babbled = false
            do { return try connect(url, fresh, way) } catch {
                // Of a way that led nowhere nothing is told.
                let m = now!
                m.isProxyConnection = false
                (m.domainLookupStartDate, m.domainLookupEndDate, m.connectStartDate, m.connectEndDate, m.secureConnectionStartDate, m.secureConnectionEndDate) = (nil, nil, nil, nil, nil, nil)
                guard let e = error as? Unreached else { throw error }
                letGo(false)
                if all.isEmpty { throw e.why }
            }
        }
    }
    /// The one that stands between has answered in no language that is known here, and is given a second chance.
    private var babbled = false
    /// Who stands between can't be reached, or doesn't let through: another way may do.
    private struct Unreached: Error { let why: any Error }
    private func connect(_ url: URL, _ fresh: Bool, _ way: _Between?) throws -> Bool {
        let secure = url.scheme!.lowercased() == "https", host = url.host()!, n = port(url), own = task is URLSessionWebSocketTask || task is URLSessionStreamTask
        var k = "\(own ? "own" : secure ? "s" : "p")|\(host.lowercased())|\(n)"
        // One that passes requests on does so for all servers; a way through is a way to one of them.
        if let way { k = way.kind == .web ? "\(own ? "own" : "web")|\(way.host)|\(way.port)" : "\(k)|\(way.kind)|\(way.host)|\(way.port)" }
        now!.isProxyConnection = way != nil && way!.kind != .web
        if let way, way.kind == .tunnel, !way.isNew, ["127.0.0.1", "::1"].contains(host) { throw Unreached(why: failure(way, .refused(0))) }
        now!.domainLookupStartDate = nil
        if fresh { session.pool.closeIdle() }
        var makes = false
        if secure, !own {
            let (lane, first) = try session.pool.lane(k, task.priority) { try self.wait() }
            if let lane { link = lane; now!.isReusedConnection = true; return true }
            makes = first
        }
        defer { if makes { session.pool.made(k, nil) } }
        if let l = try session.pool.take(k, own ? .max : session.settings.httpMaximumConnectionsPerHost, task.priority, { try self.wait() }) {
            (link, key) = (l, k)
            now!.isReusedConnection = true
            return true
        }
        key = k
        let (v4, v6) = (true, true), m = now!
        var waited = false, rest: UInt64 = 1_000_000_000
        while true {
            m.domainLookupStartDate = Date()
            let names = _addresses(of: way?.host ?? host, v4: v4, v6: v6, until: until, stopped: { self.why != nil })
            try check()
            if _now(0) >= until { throw late }
            m.domainLookupEndDate = Date()
            m.domainResolutionProtocol = .udp
            var wrong: any Error
            switch names {
            case .failure(let e):
                (m.domainLookupStartDate, m.domainLookupEndDate) = (nil, nil)
                wrong = (e == .tryAgain || _isOffline) && Kinds.isOffline ? failure(-1009, stream: (50, 1)) : failure(-1003, stream: (Int(e == .unknown ? 8 : e.rawValue), 12))
            case .success(let found):
                m.connectStartDate = Date()
                let r = _dial(found.map { var a = $0; a.port = UInt16(truncatingIfNeeded: way?.port ?? n); return a }, until: until, stopped: { self.why != nil })
                switch r {
                case .success(let f):
                    link = Link(k, f)
                    active = _now(0)
                    if let way, try !passes(way, host, n) { link!.close(); continue }
                    if secure { try self.secure(host) }
                    if secure, !own {
                        if link!.secure!.protocol == "h2" {
                            let s = Shared(link!)
                            link = try s.open(task.priority) {}
                            key = nil
                            session.pool.give(k, nil)
                            session.pool.made(k, s)
                        } else { session.pool.made(k, nil, isOld: true) }
                        makes = false
                    }
                    m.connectEndDate = Date()
                    return false
                case .failure(.stopped): try check(); throw failure(-999)
                case .failure(.late): try check(); throw late
                case .failure(.name(_)): wrong = failure(-1003, stream: (8, 12))
                case .failure(.system(let e)): wrong = [50, 51].contains(e) || e == 65 && Kinds.isOffline ? failure(-1009, stream: (_isOffline ? 50 : Int(e), 1)) : failure(-1004, stream: (Int(e), 1))
                }
            }
            if let way { throw Unreached(why: failure(way, nil)) }
            guard session.settings.waitsForConnectivity, (wrong as? URLError)?.code == .notConnectedToInternet else { throw wrong }
            if !waited { waited = true; let task = task, session = session; tell { $0.urlSession(session, taskIsWaitingForConnectivity: task) } }
            let t = _now(0) + rest
            while _now(0) < t { try check(); _wakeAt(stack, min(t, limit)); _park() }
            _wakeAt(stack, 0)
            rest = min(rest * 2, 30_000_000_000)
            active = _now(0)
        }
    }
    /// Has the one that stands between make a way to the server. False: it is to be asked again, over another connection.
    private func passes(_ w: _Between, _ host: String, _ port: Int) throws -> Bool {
        let f = link!.file, to = "\(host.contains(":") ? "[\(host)]" : host):\(port)"
        func wait(_ e: UInt16) throws { _ = try self.wait(f, e); active = _now(0) }
        do {
            switch w.kind {
            case .web: return true
            case .socks:
                do { try _askSOCKS(f, w, host, port, wait) } catch _BetweenError.login where w.user == nil { while true { try self.wait(patient: false) } }
                return true
            case .socks4: try _askSOCKS4(f, w, host, port, wait); return true
            case .tunnel:
                while true {
                    let said = try _askTunnel(f, host, port, _tunnelFields(port == 443 ? String(to.dropLast(4)) : to, between!.found("CONNECT", to) ?? between!.known(session, "CONNECT", to)), wait)
                    if said.status != 407 { between!.passed(session) }
                    if said.status / 100 == 2 { return true }
                    guard said.status == 407, try between!.opens(self, HTTPURLResponse(request.url!, said.status, said.version, said.fields)) else { throw _BetweenError.refused(said.status) }
                    if try !_skipAnswer(f, said.fields, said.version, wait) { return false }
                }
            }
        } catch _BetweenError.nonsense where w.kind == .tunnel {
            // It is as if it had let through, and what it said were the server's.
            if babbled { throw unsafe(-9836) }
            babbled = true
            return false
        } catch let e as _BetweenError { throw Unreached(why: failure(w, e)) } catch let e as URLError where e.code == .timedOut && w.kind == .tunnel && !w.isNew { throw Unreached(why: failure(w, nil, -2102)) }
    }
    /// Why there is no way by this one: nobody is there, or what it said
    private func failure(_ w: _Between, _ e: _BetweenError?, _ n: Int? = nil) -> any Error {
        func plain(_ domain: String, _ code: Int, _ info: [String: Any]) -> any Error { NSError(domain: domain, code: code, userInfo: marked(info.merging(["NSErrorFailingURLKey": request.url!, "NSErrorFailingURLStringKey": request.url!.absoluteString]) { a, _ in a })) }
        func stream(_ n: Int, _ domain: Int) -> [String: Any] { ["_kCFStreamErrorCodeKey": NSNumber(value: n), "_kCFStreamErrorDomainKey": NSNumber(value: domain)] }
        if !w.isNew, w.kind == .web || w.kind == .tunnel {
            if task is URLSessionWebSocketTask { return plain(NSURLErrorDomain, w.kind == .web ? 306 : 310, [NSLocalizedDescriptionKey: w.kind == .web ? "There was a problem communicating with the web proxy server (HTTP)." : "There was a problem communicating with the secure web proxy server (HTTPS)."]) }
            return plain("kCFErrorDomainCFNetwork", w.kind == .web ? 306 : 310, stream(n ?? (w.kind == .web ? -2094 : -2096), 4))
        }
        switch e {
        case nil: return failure(-1004, stream: (61, 1))
        case .login, .refused(407): return plain(NSPOSIXErrorDomain, 80, stream(80, 1))
        case .noWay, .refused where w.kind == .socks: return failure(-1000, stream: (22, 1))
        default: return w.kind == .tunnel ? failure(-1005, stream: (57, 1)) : failure(-1005, stream: (-4, 4))
        }
    }

    // MARK: TLS

    /// Agrees with the server on keys that nobody else has, when it is who it says it is.
    func secure(_ host: String) throws {
        let l = link!, m = now!, c = session.settings, start = Date(), name = host.lowercased()
        let s = _Secure(l.file, name, task is URLSessionStreamTask ? [] : task is URLSessionWebSocketTask || session.pool.refusing.contains(l.key) ? ["http/1.1"] : ["h2", "http/1.1"], old: c.tlsMinimumSupportedProtocolVersion != .TLSv13, new: c.tlsMaximumSupportedProtocolVersion == .TLSv13)
        l.secure = s
        while true {
            let (phase, n) = s.shake()
            switch phase {
            case .shaking, .signing:
                if n != -35 { throw unsafe(s.problem) }
                _ = try wait(l.file, s.owes ? 5 : 1)
            case .judging:
                m.negotiatedTLSProtocolVersion = tls_protocol_version_t(rawValue: s.version)
                m.negotiatedTLSCipherSuite = tls_ciphersuite_t(rawValue: s.suite)
                m.networkProtocolName = s.protocol.isEmpty ? nil : s.protocol
                // The server is told that it isn't believed.
                do { try believe(s, name) } catch { s.trust(false); _ = s.flush(); throw error }
                if s.isAsked { try introduce(s, name) }
                s.trust(true)
            case .open:
                while s.owes { let n = s.flush(); if n < 0 { if n != -35 { throw unsafe(-9816) }; _ = try wait(l.file, 4) } }
                (m.secureConnectionStartDate, m.secureConnectionEndDate) = (start, Date())
                return
            case .over, .failed:
                throw unsafe(s.problem)
            }
        }
    }
    private func unsafe(_ n: Int, _ info: [String: Any] = [:], _ below: [String: Any] = [:]) -> any Error {
        var info = info, below = below
        if task is URLSessionStreamTask { return NSError(domain: NSOSStatusErrorDomain, code: n, userInfo: marked(["_kCFStreamErrorCodeKey": NSNumber(value: n), "_kCFStreamErrorDomainKey": NSNumber(value: 3)])) }
        if task is URLSessionWebSocketTask { info = [:] }
        let host = request.url!.host()!, code = n == -9808 || n == -9813 ? -1202 : n == -9829 ? -1206 : (-9828 ... -9825).contains(n) || (-9835 ... -9831).contains(n) ? -1205 : -1200
        if code == -1202 { info[NSLocalizedRecoverySuggestionErrorKey] = "Would you like to connect to the server anyway?" }
        below["_kCFNetworkCFStreamSSLErrorOriginalValue"] = NSNumber(value: n)
        below["_kCFStreamPropertySSLClientCertificateState"] = NSNumber(value: 0)
        let words = code == -1202 ? "The certificate for this server is invalid. You might be connecting to a server that is pretending to be “\(host)” which could put your confidential information at risk."
            : code == -1206 ? "The server “\(host)” requires a client certificate." : code == -1205 ? "The server “\(host)” did not accept the certificate." : nil
        return failure(code, stream: (n, 3), words: words, info: info, below: below)
    }
    /// Whether the server's certificates are good: a delegate that is asked has the word, and else the system has.
    private func believe(_ s: _Secure, _ host: String) throws {
        let chain = s.certificates.compactMap { try? SecCertificate($0) }
        guard !chain.isEmpty, chain.count == s.certificates.count else { throw unsafe(-9808) }
        var t: SecTrust?
        SecTrustCreateWithCertificates(chain as CFArray, SecPolicyCreateSSL(true, host as CFString), &t)
        let trust = t!, c = URLAuthenticationChallenge(URLProtectionSpace(host, port(request.url!), "https", nil, NSURLAuthenticationMethodServerTrust, trust: trust), nil, 0, nil)
        let (what, with) = try asked(c)
        if what == .cancelAuthenticationChallenge { throw failure(-999) }
        let strict = Kinds.needsSecurity(host)
        if what == .useCredential, with != nil, !strict { return }
        guard trust.refusal != nil else { return }
        // Where an app may send nothing in the open, its word doesn't make a certificate good.
        throw unsafe(what == .useCredential && with != nil ? -9802 : -9813, ["NSErrorClientCertificateStateKey": NSNumber(value: 0), "NSErrorPeerCertificateChainKey": chain as NSArray, "NSURLErrorFailingURLPeerTrustErrorKey": trust], ["kCFStreamPropertySSLPeerCertificates": chain as NSArray, "kCFStreamPropertySSLPeerTrust": trust])
    }
    /// The server would like to know who is there. Who has nothing to show goes on without.
    private func introduce(_ s: _Secure, _ host: String) throws {
        let space = URLProtectionSpace(host, port(request.url!), "https", nil, NSURLAuthenticationMethodClientCertificate)
        space.believes = s.authorities.map { Data($0) }
        let (what, with) = try asked(URLAuthenticationChallenge(space, nil, 0, nil))
        if what == .cancelAuthenticationChallenge { throw failure(-999) }
        if what == .useCredential, let i = with?.identity { i._show(s, (with!.certificates as? [SecCertificate] ?? []).filter { $0 != i._certificate }) }
    }
    /// What is asked of a whole session is asked of a task when nobody answers for the session.
    private func asked(_ c: URLAuthenticationChallenge) throws -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        let none: (URLSession.AuthChallengeDisposition, URLCredential?) = (.performDefaultHandling, nil)
        guard task.delegate != nil || session.delegate != nil else { return none }
        let answer = Answer<(URLSession.AuthChallengeDisposition, URLCredential?)>(), me = stack, session = session, task = task
        let give: (URLSession.AuthChallengeDisposition, URLCredential?) -> Void = { if answer.said == nil { answer.said = ($0, $1); _wake(me) } }
        session.call {
            let all = ([task.delegate, session.delegate] as [(any URLSessionDelegate)?]).compactMap { $0 }, tasks = all.compactMap { $0 as? any URLSessionTaskDelegate }
            for d in all { if Unheard.heard({ d.urlSession(session, didReceive: c, completionHandler: give) }) { return } }
            Task {
                for d in all { if let r = await Unheard.heard({ await d.urlSession(session, didReceive: c) }) { return give(r.0, r.1) } }
                session.call {
                    for d in tasks { if Unheard.heard({ d.urlSession(session, task: task, didReceive: c, completionHandler: give) }) { return } }
                    Task {
                        for d in tasks { if let r = await Unheard.heard({ await d.urlSession(session, task: task, didReceive: c) }) { return give(r.0, r.1) } }
                        give(none.0, none.1)
                    }
                }
            }
        }
        while answer.said == nil { try wait(patient: true) }
        active = _now(0)
        return answer.said!
    }

    /// Has all these bytes go. False: the other end has answered before it took them all.
    private func send(_ bytes: UnsafeRawBufferPointer, _ tells: Int = 0) throws -> Bool {
        let l = link!
        var at = 0
        if uploads, l.lane != nil || _look([(l.file, 1)])[0] & 1 != 0, try !listens(l) { return false }
        while at < bytes.count {
            let n = l.give(bytes.baseAddress! + at, bytes.count - at)
            if n > 0 { at += n; active = _now(0); continue }
            if n != -35 { try turnedDown(); if let lane = l.lane, lane.wrong == nil { return false }; throw Broken() }
            if try !goes(l) { return false }
        }
        while l.owes { let n = l.secure!.flush(); if n == 0 { break }; if n != -35 { throw Broken() }; if try !goes(l) { return false } }
        return true
    }
    /// Waits until more may be sent. False: an answer came first.
    private func goes(_ l: Link) throws -> Bool {
        // Both ends of a lane may speak at once.
        if l.lane != nil { _ = try wait(l, 4); return true }
        let came = try wait(l.file, 5)
        return came & 1 == 0 || came & 4 != 0 && !uploads ? true : try listens(l)
    }
    /// What the server says while the request still goes may be that it goes on, or where to take it up again. False: it is the answer, or the end.
    private func listens(_ l: Link) throws -> Bool {
        if let lane = l.lane { while let c = lane.coming, c < 200 { let h = lane.head()!; if c != 100 { inform("HTTP/2.0", c, h.1) } }; return true }
        // What came over a secured one may be for itself.
        let n = l.fill()
        if n == -35 { return true }
        while n > 0, l.count > 0 {
            if l.count > 11, l.bytes[9] != 49 || l.bytes[10] == 48 && l.bytes[11] == 49 { break }
            var looked = 0
            let end = Kinds.headEnd(l.bytes, from: &looked)
            if end == 0 { return true }
            let (version, code, fields) = try headOf(l, end)
            if code != 100 { inform(version, code, fields) }
            if l.count == 0 { return true }
        }
        l.cut = true
        return false
    }
    private struct Broken: Error {}
    /// With TLS 1.3 the server says what it thinks of this side's certificate when this side is done already. UNMEASURED
    private func turnedDown() throws { if let s = link!.carrier.secure, s.phase == .failed { throw unsafe(s.problem) } }
    private func told(_ n: Int) {
        task.countOfBytesSent += Int64(n)
        now!.countOfRequestBodyBytesSent += Int64(n)
        now!.countOfRequestBodyBytesBeforeEncoding += Int64(n)
        let b = task.countOfBytesExpectedToSend, task = task, session = session
        gone += Int64(n)
        // One who is slow to hear it hears it all at once.
        if gone == Int64(n) { tell { [self] in let now = gone; gone = 0; $0.urlSession(session, task: task, didSendBodyData: now, totalBytesSent: task.countOfBytesSent, totalBytesExpectedToSend: b) } }
    }
    private var gone: Int64 = 0

    /// Sends the request and takes the head of its answer. A connection that was used before and has died meanwhile is no fault of the
    /// request's: one that changes nothing goes again.
    func exchange(_ questions: [(String, String)], _ noCache: Bool) throws -> HTTPAnswer {
        var again = false, turns = 0
        if server == nil { server = Door(request.url!, port(request.url!)) }
        while true {
            let m = URLSessionTaskTransactionMetrics(request)
            now = m
            metrics.transactionMetrics.append(m)
            let used = try connect(request.url!, fresh: again)
            m.networkProtocolName = link?.lane != nil ? "h2" : "http/1.1"
            if used, let s = link?.carrier.secure { (m.negotiatedTLSProtocolVersion, m.negotiatedTLSCipherSuite) = (tls_protocol_version_t(rawValue: s.version), tls_ciphersuite_t(rawValue: s.suite)) }
            if let l = link { (m.localAddress, m.localPort, m.remoteAddress, m.remotePort) = (l.own?.text, l.own.map { Int($0.port) }, l.peer?.text, l.peer.map { Int($0.port) }) }
            do {
                try sendAll(questions, noCache)
                return try takeHead()
            } catch is Broken {
                if let lane = link!.lane {
                    turns += 1
                    if lane.wrong == 13 { session.pool.refuse(lane.key) }
                    // What the server hasn't looked at may go again, whatever it is; what it may have seen, if that changes nothing.
                    guard turns < 9, lane.isRefused || lane.wrong == 13 || lane.wrong == Lane.cut && ["GET", "HEAD"].contains(request.httpMethod!) else { throw lost(lane) }
                    letGo(false)
                    if case .stream = sent { sent = .stream(try newStream(), nil) }
                    metrics.transactionMetrics.removeLast()
                    continue
                }
                // Who only reads may ask three times, whatever became of the connection.
                turns += 1
                let reads = ["GET", "HEAD"].contains(request.httpMethod!) && !(task is URLSessionWebSocketTask)
                if reads && turns < 3 || used && !again && link!.count == 0 && !["POST", "PATCH"].contains(request.httpMethod!) {
                    if case .stream = sent { throw lost() }
                    letGo(false)
                    metrics.transactionMetrics.removeLast()
                    again = true
                    continue
                }
                throw link!.count == 0 ? lost() : unread()
            }
        }
    }
    private func sendAll(_ questions: [(String, String)], _ noCache: Bool) throws {
        let m = now!
        m.requestStartDate = Date()
        var out = questions
        if let f = server.found(request.httpMethod!, target) { out.append(("Authorization", f)) }
        let lane = link!.lane, said = fields(out, noCache)
        var first: [UInt8] = []
        if let lane {
            lane.left = size
            m.countOfRequestHeaderBytesSent = Int64(lane.ask(laneHead(said), ends: lane.left == 0, bare: request.httpMethod == "HEAD"))
        } else { first = Array(head(said).utf8); m.countOfRequestHeaderBytesSent = Int64(first.count) }
        if !sent.isNone { (task.countOfBytesSent, task.countOfBytesExpectedToSend) = (Int64(from), sent.size.map { Int64($0) } ?? NSURLSessionTransferSizeUnknown) }
        if request.value(forHTTPHeaderField: "Expect")?.lowercased() == "100-continue", !sent.isNone, lane == nil {
            guard try first.withUnsafeBytes({ try send($0) }) else { return }
            first = []
            // A server that doesn't know of this says nothing: then it goes all the same.
            let t = _now(0) + 1_000_000_000
            while link!.count == 0, _now(0) < t { try check(); if _waitFiles([(link!.file, 1)], until: min(t, until))[0] != 0 { if link!.fill() == 0 { throw Broken() } } }
            if link!.count > 12, link!.bytes[9] != 49 { return }
        }
        switch sent {
        case .none: _ = try first.withUnsafeBytes { try send($0) }
        case .bytes(let b):
            // What is small goes with the head.
            if b.count - from <= 32768 {
                first += b[from...]
                if try first.withUnsafeBytes({ try send($0) }), b.count > from { told(b.count - from) }
            } else {
                guard try first.withUnsafeBytes({ try send($0) }) else { return }
                var at = from
                while at < b.count {
                    let n = min(b.count - at, 131072)
                    guard try b.withUnsafeBytes({ try send(UnsafeRawBufferPointer(rebasing: $0[at..<(at + n)])) }) else { return }
                    at += n
                    told(n)
                }
            }
        case .file(let path, _):
            guard try first.withUnsafeBytes({ try send($0) }) else { return }
            let f = _native_open(path, 0o2000000, 0)
            if f < 0 { throw failure(-1102) }
            defer { _ = _native_close(f) }
            if from > 0 { _ = _native_seek(f, from, 0) }
            var room = [UInt8](repeating: 0, count: 131072)
            while true {
                let n = room.withUnsafeMutableBytes { _native_read(f, $0.baseAddress!, 131072) }
                if n <= 0 { break }
                guard try room.withUnsafeBytes({ try send(UnsafeRawBufferPointer(rebasing: $0[..<n])) }) else { return }
                told(n)
            }
        case .stream(let s, let size):
            guard try first.withUnsafeBytes({ try send($0) }) else { return }
            if s.streamStatus == .notOpen { s.open() }
            defer { s.close() }
            var room = [UInt8](repeating: 0, count: 32768)
            while true {
                let n = s.read(&room, maxLength: 32768)
                if n < 0 { throw s.streamError ?? failure(-1021) }
                if size == nil, lane == nil { let h = Array((String(n, radix: 16) + "\r\n").utf8); guard try (n == 0 ? h + [13, 10] : h + room[..<n] + [13, 10]).withUnsafeBytes({ try send($0) }) else { return } }
                else if n > 0 { guard try room.withUnsafeBytes({ try send(UnsafeRawBufferPointer(rebasing: $0[..<n])) }) else { return } }
                if n == 0 { break }
                told(n)
                active = _now(0)
            }
            lane?.endSending()
        }
        m.requestEndDate = Date()
    }
    /// More of what the server says. False: it has ended.
    fileprivate func more() throws -> Bool {
        let l = link!
        while true {
            let n = l.fill()
            if n > 0 { active = _now(0); return true }
            if n == 0 { return false }
            if n == -40 { throw unread() }
            if n != -35 { try turnedDown(); if let lane = l.lane { throw lost(lane) }; throw Broken() }
            _ = try wait(l, 1)
        }
    }
    private func takeHead() throws -> HTTPAnswer {
        let l = link!, m = now!
        if let lane = l.lane {
            m.countOfRequestBodyBytesSent += Int64(lane.around.sent)
            while true {
                guard let (code, fields, n) = lane.head() else {
                    if lane.wrong != nil { throw Broken() }
                    _ = try wait(lane, 1)
                    continue
                }
                active = _now(0)
                if m.responseStartDate == nil { m.responseStartDate = Date() }
                m.countOfResponseHeaderBytesReceived += Int64(n)
                if code >= 200 { return answer("HTTP/2.0", code, fields) }
                if code != 100 { inform("HTTP/2.0", code, fields) }
            }
        }
        while true {
            // The line that says how it went, and what it is called
            var end = 0, looked = 0
            while true {
                if l.count >= 5, !(task is URLSessionWebSocketTask), !l.bytes.prefix(5).elementsEqual("HTTP/".utf8) { break }
                end = Kinds.headEnd(l.bytes, from: &looked)
                if end > 0 { break }
                if try !more() { if l.count == 0 { throw Broken() }; break }
            }
            if m.responseStartDate == nil { m.responseStartDate = Date() }
            if end == 0 {
                // No head at all: all that comes is the answer, as the first HTTP had it.
                if l.count < 5 || !l.bytes.prefix(5).elementsEqual("HTTP/".utf8) {
                    let f = DateFormatter()
                    (f.locale, f.dateFormat) = (Locale(identifier: "en_US_POSIX"), "dd MMM yyyy HH:mm:ss Z")
                    let r = HTTPURLResponse(request.url!, 200, "HTTP/0.9", [("Date", f.string(from: Date())), ("Max-Age", "0")])
                    return HTTPAnswer(self, l, r, .untilEnd, keeps: false, plain: true)
                }
                throw Broken()
            }
            let (version, code, fields) = try headOf(l, end)
            if code < 200, code != 101 {
                if code != 100 { inform(version, code, fields) }
                continue
            }
            return answer(version, code, fields)
        }
    }
    /// A head that is all here, and is taken out
    private func headOf(_ l: Link, _ end: Int) throws -> (String, Int, [(String, String)]) {
        let text = String(decoding: l.bytes[..<end], as: UTF8.self)
        l.drop(end)
        now!.countOfResponseHeaderBytesReceived += Int64(end)
        var lines = text.utf8.split(separator: 10, omittingEmptySubsequences: false).map { l in String(decoding: l.last == 13 ? l.dropLast() : l[...], as: UTF8.self) }
        let status = lines.removeFirst().split(separator: " ", maxSplits: 2)
        guard status.count > 1, let code = Int(status[1]), (100...999).contains(code) else { throw unread() }
        var fields: [(String, String)] = []
        for line in lines where !line.isEmpty {
            if line.first == " " || line.first == "\t" { if !fields.isEmpty { fields[fields.count - 1].1 += " " + line.trimmingCharacters(in: .whitespaces) }; continue }
            guard let c = line.utf8.firstIndex(of: 58) else { continue }
            fields.append((String(line[..<c]), line[line.index(after: c)...].trimmingCharacters(in: .whitespaces)))
        }
        return (String(status[0]), code, fields)
    }
    private func inform(_ version: String, _ code: Int, _ fields: [(String, String)]) {
        let r = HTTPURLResponse(part?.url ?? request.url!, code, version, fields), task = task, session = session
        // Only this draft of it is understood; another server's is left alone.
        if code == 104, uploads, r.value(forHTTPHeaderField: "Upload-Draft-Interop-Version") == "6", let p = r.value(forHTTPHeaderField: "Location"), let u = URL(string: p, relativeTo: request.url) { place = u.absoluteURL }
        tell { $0.urlSession(session, task: task, didReceiveInformationalResponse: r) }
    }
    private func answer(_ version: String, _ code: Int, _ came: [(String, String)]) -> HTTPAnswer {
        func all(_ k: String) -> [String] { came.filter { $0.0.lowercased() == k }.map(\.1) }
        let url = request.url!, connection = all("connection").joined(separator: ",").lowercased()
        let chunked = all("transfer-encoding").joined(separator: ",").lowercased().contains("chunked"), length = all("content-length").first.flatMap { Int($0) }.flatMap { $0 >= 0 ? $0 : nil }
        if let jar = session.settings.httpCookieStorage, request.httpShouldHandleCookies { for c in all("set-cookie") { jar.take(c, url) } }
        let fields = came.map { $0.0.lowercased() == "transfer-encoding" && chunked ? ("Transfer-Encoding", "Identity") : $0 }
        let none = request.httpMethod == "HEAD" || code == 204 || code == 304 || code == 101
        let keeps = version == "HTTP/1.1" ? !connection.contains("close") : connection.contains("keep-alive")
        let r = HTTPURLResponse(part?.url ?? url, code, version, fields)
        if code != 401 { server.passed(session) }
        if code != 407 { between?.passed(session) }
        now!.response = r
        // A lane that gives nothing still says that it ends.
        return HTTPAnswer(self, link!, r, link!.isEnded && link!.count == 0 ? .none : link!.lane != nil ? .untilEnd : none ? .none : chunked ? .chunks : length.map { .length($0) } ?? .untilEnd, keeps: keeps, plain: false)
    }

    /// What the answer holds, to who asked. What it is may have to be seen first: until then nobody hears of it.
    private func deliver(_ a: HTTPAnswer, _ method: String) throws {
        let r = a.response, coding = (r.value(forHTTPHeaderField: "Content-Encoding") ?? "").split(separator: ",").first.map { $0.trimmingCharacters(in: .whitespaces).lowercased() } ?? ""
        let packed = !(r.mimeType ?? "").hasSuffix("gzip") && ["gzip", "x-gzip", "deflate", "br", "zstd"].contains(coding)
        let unpacker = packed ? _Unpacker(coding) : nil
        func next() throws -> [UInt8]? {
            while true {
                do {
                    guard let p = try a.next() else { return nil }
                    now!.countOfResponseBodyBytesReceived += Int64(p.count)
                    guard let unpacker else { return p }
                    if unpacker.isOver { continue }
                    guard let u = p.withUnsafeBytes({ unpacker.push($0) }) else { throw failure(-1015) }
                    if !u.isEmpty { return u }
                } catch is Broken { throw failure(-1005) }
            }
        }
        let guessed = a.isPlain ? "text/plain" : Kinds.guess(r), waits = guessed != nil
        if task is URLSessionDataTask { link?.hold() }
        var first: [UInt8] = [], ended = false, broke: (any Error)?
        while first.count < (waits ? 512 : 1), !ended {
            do { if let p = try next() { if first.isEmpty { first = p } else { first += p } } else { ended = true } }
            // What is known to be coming is told of, though it never comes.
            catch let e as NSURLError where e.code == -1005 && !waits { (broke, ended) = (e, true) }
        }
        // How long it is unpacked is known when all of it is here already.
        while packed, !ended, a.isHere { if let p = try next() { first += p } else { ended = true } }
        if waits { r.mimeType = Kinds.type(of: first, guessed!) }
        let said = Int64(r.value(forHTTPHeaderField: "Content-Length").map { NSString(string: $0).integerValue } ?? -1)
        r.expectedContentLength = packed ? (ended && said > 0 ? Int64(first.count) : -1) : a.isLong ? max(-1, said) : said >= 0 && method == "HEAD" ? said : a.framing == .none ? -1 : max(-1, said)
        let keeps = r.mayBeKept(method) && session.settings.urlCache != nil
        keep = keeps ? [] : nil
        try begin(r, resumed: r.statusCode == 206 ? 1 : nil)
        link?.release()
        if let broke { throw broke }
        if !first.isEmpty { try give(first) }
        while !ended, let p = try next() { try give(p) }
        now!.countOfResponseBodyBytesAfterDecoding = task.countOfBytesReceived
        if let lane = link?.lane { now!.countOfResponseBodyBytesReceived += Int64(lane.around.came) }
        letGo(a.isWhole)
        if keeps { try store(r, .allowed) }
    }
}

/// The answer of a server, whose body is still to be read.
final class HTTPAnswer {
    enum Framing: Equatable { case none, length(Int), chunks, untilEnd }
    let response: HTTPURLResponse, framing: Framing, isPlain: Bool
    private let load: Load, link: Link, keeps: Bool
    private var left: Int, done: Bool, inChunk = false
    init(_ l: Load, _ k: Link, _ r: HTTPURLResponse, _ f: Framing, keeps: Bool, plain: Bool) {
        (load, link, response, framing, self.keeps, isPlain) = (l, k, r, f, keeps, plain)
        if case .length(let n) = f { left = n } else { left = f == .untilEnd ? .max : 0 }
        done = f == .none || left == 0 && f != .chunks
    }
    var isLong: Bool { framing != .none }
    /// Whether the next piece has come already
    var isHere: Bool { done || link.isEnded || link.count > 0 || link.fill() > 0 }
    /// All of it was read, and the connection may serve another
    var isWhole: Bool { done && keeps && !link.cut && framing != .untilEnd && link.count == 0 }
    /// Nobody wants the rest. A little is read over; for more, a new connection is sooner there.
    func skip() throws { if case .length(let n) = framing, n > 65536 { return }; if framing == .untilEnd { return }; while try next() != nil {} }

    func next() throws -> [UInt8]? {
        if done { return nil }
        if framing == .chunks {
            if left == 0 { guard try chunk() else { return nil } }
        } else if link.count == 0, try !load.more() {
            done = true
            if framing != .untilEnd { throw load.failure(-1005) }
            return nil
        }
        if link.count == 0, try !load.more() { done = true; broken = true; return nil }
        let n = min(left, link.count), piece = link.piece(n)
        if left != .max { left -= n }
        if left == 0, framing != .chunks { done = true }
        return piece
    }
    private var broken = false
    /// Reads how long the next chunk is. False: there is none. Nothing comes after the last one: who sends more isn't understood.
    private func chunk() throws -> Bool {
        func line() throws -> [UInt8]? {
            while true {
                if let end = link.bytes.firstIndex(of: 10) { let l = Array(link.bytes[..<end]); link.drop(end + 1); return l.last == 13 ? l.dropLast() : l }
                if try !load.more() { return nil }
            }
        }
        func ended() -> Bool { (done, broken) = (true, true); return false }
        if inChunk { guard let l = try line() else { return ended() }; if !l.isEmpty { throw load.failure(-1017, stream: (-1, 4)) } }
        guard let l = try line() else { return ended() }
        let digits = l.prefix { $0 != 59 && $0 != 32 }
        guard let n = Int(String(decoding: digits, as: UTF8.self), radix: 16), n >= 0 else { throw load.failure(-1017, stream: (-1, 4)) }
        (left, inChunk) = (n, true)
        if n > 0 { return true }
        if let l = try line(), !l.isEmpty { throw load.failure(-1017, stream: (-1, 4)) }
        done = true
        return false
    }
}
