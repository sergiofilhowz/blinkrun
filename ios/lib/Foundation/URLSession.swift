// Sessions and their tasks, as an app has them. What they do with the net is in `Loading.swift`.

public let NSURLSessionTransferSizeUnknown: Int64 = -1
public let NSURLSessionDownloadTaskResumeData = "NSURLSessionDownloadTaskResumeData", NSURLSessionUploadTaskResumeData = "NSURLSessionUploadTaskResumeData"

public enum tls_protocol_version_t: UInt16, Sendable { case TLSv10 = 0x0301, TLSv11 = 0x0302, TLSv12 = 0x0303, TLSv13 = 0x0304, DTLSv10 = 0xFEFF, DTLSv12 = 0xFEFD }

open class URLSessionConfiguration: NSObject, NSCopying, @unchecked Sendable {
    @_foreign("NSURLSessionMultipathServiceType") public enum MultipathServiceType: Int, Sendable { case none, handover, interactive, aggregate }
    /// What an app puts here is asked before what the system has.
    static let own: [AnyClass] = [HTTPProtocol.self, WebSocketProtocol.self, FileProtocol.self, DataURLProtocol.self, AboutProtocol.self, FTPProtocol.self]
    open class var `default`: URLSessionConfiguration { let c = URLSessionConfiguration(); (c.urlCache, c.httpCookieStorage, c.urlCredentialStorage) = (.shared, .shared, .shared); return c }
    open class var ephemeral: URLSessionConfiguration { let c = URLSessionConfiguration(); (c.urlCache, c.httpCookieStorage, c.urlCredentialStorage) = (URLCache(memoryCapacity: 512_000, diskCapacity: 0), HTTPCookieStorage(), URLCredentialStorage(keeps: true)); return c }
    /// It goes on no longer than the app does, and is as any other for the rest.
    open class func background(withIdentifier s: String) -> URLSessionConfiguration { let c = `default`; (c.identifier, c.sessionSendsLaunchEvents, c.urlCache) = (s, true, nil); return c }
    public override init() {}
    open private(set) var identifier: String?
    open var requestCachePolicy = NSURLRequest.CachePolicy.useProtocolCachePolicy, timeoutIntervalForRequest: TimeInterval = 60, timeoutIntervalForResource: TimeInterval = 604_800
    open var networkServiceType = NSURLRequest.NetworkServiceType.default, multipathServiceType = MultipathServiceType.none
    open var allowsCellularAccess = true, allowsExpensiveNetworkAccess = true, allowsConstrainedNetworkAccess = true, allowsUltraConstrainedNetworkAccess = false, requiresDNSSECValidation = false, waitsForConnectivity = false, isDiscretionary = false, sessionSendsLaunchEvents = false, shouldUseExtendedBackgroundIdleMode = false, enablesEarlyData = false
    open var sharedContainerIdentifier: String?, connectionProxyDictionary: [AnyHashable: Any]?
    open var tlsMinimumSupportedProtocolVersion = tls_protocol_version_t.TLSv12, tlsMaximumSupportedProtocolVersion = tls_protocol_version_t.TLSv13
    open var httpShouldUsePipelining = false, httpShouldSetCookies = true, httpCookieAcceptPolicy = HTTPCookie.AcceptPolicy.onlyFromMainDocumentDomain, httpAdditionalHeaders: [AnyHashable: Any]?, httpMaximumConnectionsPerHost = 6
    open var httpCookieStorage: HTTPCookieStorage?, urlCredentialStorage: URLCredentialStorage?, urlCache: URLCache?
    open var protocolClasses: [AnyClass]? = URLSessionConfiguration.own
    /// What the Network framework's `proxyConfigurations` say
    public var _proxies: [any _BetweenChoice] = []
    /// There is one way of loading here, whichever is asked for.
    open var usesClassicLoadingMode = true
    open func copy(with zone: NSZone? = nil) -> Any {
        let c = URLSessionConfiguration()
        (c.identifier, c.requestCachePolicy, c.timeoutIntervalForRequest, c.timeoutIntervalForResource, c.networkServiceType, c.multipathServiceType) = (identifier, requestCachePolicy, timeoutIntervalForRequest, timeoutIntervalForResource, networkServiceType, multipathServiceType)
        (c.allowsCellularAccess, c.allowsExpensiveNetworkAccess, c.allowsConstrainedNetworkAccess, c.allowsUltraConstrainedNetworkAccess, c.requiresDNSSECValidation, c.waitsForConnectivity) = (allowsCellularAccess, allowsExpensiveNetworkAccess, allowsConstrainedNetworkAccess, allowsUltraConstrainedNetworkAccess, requiresDNSSECValidation, waitsForConnectivity)
        (c.isDiscretionary, c.sessionSendsLaunchEvents, c.shouldUseExtendedBackgroundIdleMode, c.enablesEarlyData, c.sharedContainerIdentifier, c.connectionProxyDictionary) = (isDiscretionary, sessionSendsLaunchEvents, shouldUseExtendedBackgroundIdleMode, enablesEarlyData, sharedContainerIdentifier, connectionProxyDictionary)
        (c.tlsMinimumSupportedProtocolVersion, c.tlsMaximumSupportedProtocolVersion, c.httpShouldUsePipelining, c.httpShouldSetCookies, c.httpCookieAcceptPolicy, c.httpAdditionalHeaders, c.httpMaximumConnectionsPerHost) = (tlsMinimumSupportedProtocolVersion, tlsMaximumSupportedProtocolVersion, httpShouldUsePipelining, httpShouldSetCookies, httpCookieAcceptPolicy, httpAdditionalHeaders, httpMaximumConnectionsPerHost)
        (c.httpCookieStorage, c.urlCredentialStorage, c.urlCache, c.protocolClasses, c._proxies, c.usesClassicLoadingMode) = (httpCookieStorage, urlCredentialStorage, urlCache, protocolClasses, _proxies, usesClassicLoadingMode)
        return c
    }
}

open class URLSession: NSObject, @unchecked Sendable {
    @_foreign("NSURLSessionAuthChallengeDisposition") public enum AuthChallengeDisposition: Int, Sendable { case useCredential, performDefaultHandling, cancelAuthenticationChallenge, rejectProtectionSpace }
    @_foreign("NSURLSessionResponseDisposition") public enum ResponseDisposition: Int, Sendable { case cancel, allow, becomeDownload, becomeStream }
    @_foreign("NSURLSessionDelayedRequestDisposition") public enum DelayedRequestDisposition: Int, Sendable { case continueLoading, useNewRequest, cancel }

    private static let one = URLSession(configuration: .default)
    open class var shared: URLSession { one }
    let settings: URLSessionConfiguration, pool = Pool(), name = UUID()
    open var configuration: URLSessionConfiguration { settings.copy() as! URLSessionConfiguration }
    /// It is held until the session has ended.
    open private(set) var delegate: (any URLSessionDelegate)?
    public let delegateQueue: OperationQueue
    /// The queue that was made here, where there was none: who is called on it asks in vain which one it is, as on Apple's systems.
    private let calls: DispatchQueue?
    open var sessionDescription: String?
    open override var description: String { "<__NSURLSessionLocal: \(Unmanaged.passUnretained(self).toOpaque())>" }
    /// All that were made and aren't over, those too that nobody has resumed
    private(set) var running: [URLSessionTask] = []
    private var last = 0, ending = false, ended = false
    /// Who has been let in, by the space that asked: for as long as the session lives
    var logins: [URLProtectionSpace: Login] = [:]

    public convenience init(configuration: URLSessionConfiguration) { self.init(configuration: configuration, delegate: nil, delegateQueue: nil) }
    public init(configuration c: URLSessionConfiguration, delegate: (any URLSessionDelegate)?, delegateQueue q: OperationQueue?) {
        settings = c.copy() as! URLSessionConfiguration
        self.delegate = delegate
        if let q { (delegateQueue, calls) = (q, nil) } else {
            let own = DispatchQueue(label: "com.apple.NSURLSession-delegate")
            (delegateQueue, calls) = (OperationQueue(), own)
            (delegateQueue.underlyingQueue, delegateQueue.maxConcurrentOperationCount) = (own, 1)
        }
        super.init()
        if q == nil { delegateQueue.name = "NSOperationQueue \(ObjectBox.at(delegateQueue))" }
    }
    /// Calls back in order.
    func call(_ body: @escaping () -> Void) { if let calls { calls.async(execute: body) } else { delegateQueue.addOperation(body) } }

    fileprivate func add(_ t: URLSessionTask) {
        if ending || ended { _raise(.genericException, "Task created in a session that has been invalidated") }
        last += 1
        t.taskIdentifier = last
        t.session = self
        running.append(t)
        if let d = delegate as? any URLSessionTaskDelegate { d.urlSession(self, didCreateTask: t) }
    }
    func newIdentifier() -> Int { last += 1; return last }
    func becomes(_ t: URLSessionTask, _ new: URLSessionTask) { if let i = running.firstIndex(where: { $0 === t }) { running[i] = new } }
    func over(_ t: URLSessionTask) { running.removeAll { $0 === t }; if ending { end() } }
    private func end() {
        guard running.isEmpty, !ended else { return }
        ended = true
        pool.close()
        call { [self] in delegate?.urlSession(self, didBecomeInvalidWithError: nil); delegate = nil }
    }
    open func finishTasksAndInvalidate() { if self === URLSession.one { return }; ending = true; end() }
    open func invalidateAndCancel() { if self === URLSession.one { return }; ending = true; for t in running { t.cancel() }; end() }
    open func reset(completionHandler h: @escaping @Sendable () -> Void) { settings.httpCookieStorage?.removeCookies(since: .distantPast); settings.urlCache?.removeAllCachedResponses(); logins = [:]; flush(completionHandler: h) }
    open func flush(completionHandler h: @escaping @Sendable () -> Void) { pool.leave(); call(h) }
    public func reset() async { await withCheckedContinuation { k in reset { k.resume() } } }
    public func flush() async { await withCheckedContinuation { k in flush { k.resume() } } }
    open func getTasksWithCompletionHandler(_ h: @escaping @Sendable ([URLSessionDataTask], [URLSessionUploadTask], [URLSessionDownloadTask]) -> Void) { let all = lists; call { h(all.0, all.1, all.2) } }
    open func getAllTasks(completionHandler h: @escaping @Sendable ([URLSessionTask]) -> Void) { let all = begun; call { h(all) } }
    /// Of one that nobody has resumed nothing is told, though the session has it.
    private var begun: [URLSessionTask] { running.filter { $0.load != nil } }
    private var lists: ([URLSessionDataTask], [URLSessionUploadTask], [URLSessionDownloadTask]) { let all = begun; return (all.compactMap { $0 is URLSessionUploadTask ? nil : $0 as? URLSessionDataTask }, all.compactMap { $0 as? URLSessionUploadTask }, all.compactMap { $0 as? URLSessionDownloadTask }) }
    public var tasks: ([URLSessionDataTask], [URLSessionUploadTask], [URLSessionDownloadTask]) { get async { lists } }
    public var allTasks: [URLSessionTask] { get async { begun } }

    // MARK: Tasks

    private func made<T: URLSessionTask>(_ t: T, _ r: URLRequest, _ change: (T) -> Void = { _ in }) -> T { t.begin(r); change(t); add(t); return t }
    private func plain(_ u: URL) -> URLRequest { URLRequest(url: u, cachePolicy: settings.requestCachePolicy, timeoutInterval: settings.timeoutIntervalForRequest) }
    open func dataTask(with r: URLRequest) -> URLSessionDataTask { made(URLSessionDataTask(), r) }
    open func dataTask(with u: URL) -> URLSessionDataTask { dataTask(with: plain(u)) }
    open func dataTask(with r: URLRequest, completionHandler h: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> URLSessionDataTask { made(URLSessionDataTask(), r) { $0.handler = h } }
    open func dataTask(with u: URL, completionHandler h: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> URLSessionDataTask { dataTask(with: plain(u), completionHandler: h) }
    private func body(_ r: URLRequest, _ d: Data?) -> URLRequest { var r = r; r.httpBody = d; return r }
    open func uploadTask(with r: URLRequest, from d: Data) -> URLSessionUploadTask { made(URLSessionUploadTask(), body(r, d)) }
    open func uploadTask(with r: URLRequest, from d: Data?, completionHandler h: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> URLSessionUploadTask { made(URLSessionUploadTask(), body(r, d)) { $0.handler = h } }
    open func uploadTask(with r: URLRequest, fromFile u: URL) -> URLSessionUploadTask { made(URLSessionUploadTask(), body(r, nil)) { $0.file = u } }
    open func uploadTask(with r: URLRequest, fromFile u: URL, completionHandler h: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> URLSessionUploadTask { made(URLSessionUploadTask(), body(r, nil)) { $0.file = u; $0.handler = h } }
    open func uploadTask(withStreamedRequest r: URLRequest) -> URLSessionUploadTask { made(URLSessionUploadTask(), r) { $0.streams = true } }
    open func uploadTask(withResumeData d: Data) -> URLSessionUploadTask { taken(d) { _ in } }
    open func uploadTask(withResumeData d: Data, completionHandler h: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> URLSessionUploadTask { taken(d) { $0.handler = h } }
    private func taken(_ d: Data, _ change: (URLSessionUploadTask) -> Void) -> URLSessionUploadTask {
        // Out of what nobody knows comes one that never does anything nor ends, as Apple's.
        guard let u = Upload(d) else { let t = URLSessionUploadTask(); add(t); over(t); (t.state, t.session) = (.running, nil); return t }
        return made(URLSessionUploadTask(), body(u.request, u.bytes.map { Data($0) })) { ($0.again, $0.file) = (u, u.file.map { URL(fileURLWithPath: $0) }); change($0) }
    }
    open func downloadTask(with r: URLRequest) -> URLSessionDownloadTask { made(URLSessionDownloadTask(), r) }
    open func downloadTask(with u: URL) -> URLSessionDownloadTask { downloadTask(with: plain(u)) }
    open func downloadTask(with r: URLRequest, completionHandler h: @escaping @Sendable (URL?, URLResponse?, (any Error)?) -> Void) -> URLSessionDownloadTask { made(URLSessionDownloadTask(), r) { $0.handler = h } }
    open func downloadTask(with u: URL, completionHandler h: @escaping @Sendable (URL?, URLResponse?, (any Error)?) -> Void) -> URLSessionDownloadTask { downloadTask(with: plain(u), completionHandler: h) }
    open func downloadTask(withResumeData d: Data) -> URLSessionDownloadTask { let p = Partial(d); return made(URLSessionDownloadTask(), p?.request ?? URLRequest(url: URL(string: "about:resume")!)) { $0.partial = p; $0.lost = p == nil } }
    open func downloadTask(withResumeData d: Data, completionHandler h: @escaping @Sendable (URL?, URLResponse?, (any Error)?) -> Void) -> URLSessionDownloadTask { let p = Partial(d); return made(URLSessionDownloadTask(), p?.request ?? URLRequest(url: URL(string: "about:resume")!)) { $0.partial = p; $0.lost = p == nil; $0.handler = h } }
    open func webSocketTask(with r: URLRequest) -> URLSessionWebSocketTask {
        var r = r
        if let u = r.url, let s = u.scheme?.lowercased(), s == "ws" || s == "wss", var c = URLComponents(url: u, resolvingAgainstBaseURL: true) { c.scheme = s == "ws" ? "http" : "https"; r.url = c.url }
        return made(URLSessionWebSocketTask(), r)
    }
    open func webSocketTask(with u: URL) -> URLSessionWebSocketTask { webSocketTask(with: plain(u)) }
    open func webSocketTask(with u: URL, protocols p: [String]) -> URLSessionWebSocketTask { var r = plain(u); if !p.isEmpty { r.setValue(p.joined(separator: ", "), forHTTPHeaderField: "Sec-WebSocket-Protocol") }; return webSocketTask(with: r) }
    open func streamTask(withHostName h: String, port: Int) -> URLSessionStreamTask { made(URLSessionStreamTask(), URLRequest(url: URL(string: "http://\(h):\(port)")!)) { ($0.host, $0.port) = (h, port) } }
    open func streamTask(with s: NetService) -> URLSessionStreamTask {
        guard let host = s.hostName else { unready("a stream to a NetService whose place isn't known yet") }
        return streamTask(withHostName: host, port: s.port)
    }

    // MARK: Functions that are waited for

    /// Begins a task with its delegate and waits for it; who is cancelled cancels it.
    private func wait<T: URLSessionTask, R>(_ t: T, _ d: (any URLSessionTaskDelegate)?, _ begin: (T, CheckedContinuation<R, any Error>) -> Void) async throws -> R {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { k in begin(t, k); t.resume() }
        } onCancel: { t.cancel() }
    }
    /// The delegate is there before the task is told of.
    private func made<T: URLSessionTask>(_ t: T, _ r: URLRequest, _ d: (any URLSessionTaskDelegate)?) -> T {
        t.begin(r)
        t.delegate = d
        precondition(!ending && !ended, "Task created in a session that has been invalidated")
        last += 1
        (t.taskIdentifier, t.session) = (last, self)
        running.append(t)
        if !t.hears({ $0.urlSession(self, didCreateTask: t) }) { (delegate as? any URLSessionTaskDelegate)?.urlSession(self, didCreateTask: t) }
        return t
    }
    private func dataOf(_ t: URLSessionDataTask, _ d: (any URLSessionTaskDelegate)?) async throws -> (Data, URLResponse) {
        try await wait(t, d) { t, k in t.handler = { d, r, e in if let e { k.resume(throwing: e) } else { k.resume(returning: (d ?? Data(), r!)) } } }
    }
    public func data(for r: URLRequest, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) { try await dataOf(made(URLSessionDataTask(), r, d), d) }
    public func data(from u: URL, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) { try await data(for: plain(u), delegate: d) }
    // The same as Objective-C has them, without anybody who is told: `fetch: session.data(from:)`. There is none of them for `download(from:)`.
    public func data(for r: URLRequest) async throws -> (Data, URLResponse) { try await data(for: r, delegate: nil) }
    public func data(from u: URL) async throws -> (Data, URLResponse) { try await data(from: u, delegate: nil) }
    public func upload(for r: URLRequest, from b: Data) async throws -> (Data, URLResponse) { try await upload(for: r, from: b, delegate: nil) }
    public func upload(for r: URLRequest, fromFile u: URL) async throws -> (Data, URLResponse) { try await upload(for: r, fromFile: u, delegate: nil) }
    public func download(for r: URLRequest) async throws -> (URL, URLResponse) { try await download(for: r, delegate: nil) }
    public func download(resumeFrom b: Data) async throws -> (URL, URLResponse) { try await download(resumeFrom: b, delegate: nil) }
    public func upload(for r: URLRequest, from b: Data, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) { try await dataOf(made(URLSessionUploadTask(), body(r, b), d), d) }
    public func upload(for r: URLRequest, fromFile u: URL, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) { let t = made(URLSessionUploadTask(), body(r, nil), d); t.file = u; return try await dataOf(t, d) }
    private func file(_ t: URLSessionDownloadTask, _ d: (any URLSessionTaskDelegate)?) async throws -> (URL, URLResponse) {
        // The file is the caller's: it stays where it is.
        t.keeps = true
        return try await wait(t, d) { t, k in t.handler = { u, r, e in if let e { k.resume(throwing: e) } else { k.resume(returning: (u!, r!)) } } }
    }
    public func download(for r: URLRequest, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) { try await file(made(URLSessionDownloadTask(), r, d), d) }
    public func download(from u: URL, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) { try await download(for: plain(u), delegate: d) }
    public func download(resumeFrom b: Data, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) { let p = Partial(b), t = made(URLSessionDownloadTask(), p?.request ?? URLRequest(url: URL(string: "about:resume")!), d); (t.partial, t.lost) = (p, p == nil); return try await file(t, d) }
    public func bytes(for r: URLRequest, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (AsyncBytes, URLResponse) {
        let t = made(URLSessionDataTask(), r, d), feed = Feed(t)
        t.feed = feed
        let response = try await wait(t, d) { _, k in feed.begun = { k.resume(with: $0) } }
        return (AsyncBytes(task: t, feed: feed), response)
    }
    public func bytes(from u: URL, delegate d: (any URLSessionTaskDelegate)? = nil) async throws -> (AsyncBytes, URLResponse) { try await bytes(for: plain(u), delegate: d) }

    public struct AsyncBytes: AsyncSequence, Sendable {
        public typealias Element = UInt8
        public let task: URLSessionDataTask
        let feed: Feed
        public typealias AsyncIterator = Iterator
        public struct Iterator: AsyncIteratorProtocol {
            public typealias Element = UInt8
            let feed: Feed
            var piece: [UInt8] = [], at = 0
            public mutating func next() async throws -> UInt8? {
                if at == piece.count {
                    guard let more = try await feed.next() else { return nil }
                    (piece, at) = (more, 0)
                }
                at += 1
                return piece[at - 1]
            }
        }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(feed: feed) }
    }
}
/// What has come and wasn't read yet. Who reads too slowly has the sender wait.
final class Feed: @unchecked Sendable {
    private unowned let task: URLSessionTask
    var begun: ((Result<URLResponse, any Error>) -> Void)?
    private var pieces: [[UInt8]] = [], end: Result<Void, any Error>?, reader: CheckedContinuation<Void, Never>?
    private(set) var size = 0
    let room = _Line()
    init(_ t: URLSessionTask) { task = t }
    func add(_ piece: [UInt8]) { pieces.append(piece); size += piece.count; wake() }
    func finish(_ r: Result<Void, any Error>) { end = r; if case .failure(let e) = r { begun?(.failure(e)); begun = nil }; wake() }
    private func wake() { let r = reader; reader = nil; r?.resume() }
    func next() async throws -> [UInt8]? {
        while pieces.isEmpty {
            try Task.checkCancellation()
            if let end { try end.get(); return nil }
            await withTaskCancellationHandler { await withCheckedContinuation { reader = $0 } } onCancel: { [self] in task.cancel(); wake() }
        }
        try Task.checkCancellation()
        let one = pieces.removeFirst()
        size -= one.count
        room.callAll()
        return one
    }
}

// MARK: Tasks

open class URLSessionTask: NSObject, NSCopying, ProgressReporting, @unchecked Sendable {
    @_foreign("NSURLSessionTaskState") public enum State: Int, Sendable { case running, suspended, canceling, completed }
    public static let defaultPriority: Float = 0.5, lowPriority: Float = 0.25, highPriority: Float = 0.75
    public override init() {}
    open internal(set) var taskIdentifier = 0, originalRequest: URLRequest?, currentRequest: URLRequest?, response: URLResponse?, error: (any Error)?
    open internal(set) dynamic var countOfBytesReceived: Int64 = 0, countOfBytesSent: Int64 = 0, countOfBytesExpectedToSend: Int64 = 0, countOfBytesExpectedToReceive: Int64 = 0
    open var countOfBytesClientExpectsToSend = NSURLSessionTransferSizeUnknown, countOfBytesClientExpectsToReceive = NSURLSessionTransferSizeUnknown
    open var earliestBeginDate: Date?, taskDescription: String?, priority = URLSessionTask.defaultPriority, prefersIncrementalDelivery = true
    open var delegate: (any URLSessionTaskDelegate)?
    open internal(set) dynamic var state = State.suspended
    var session: URLSession?, load: Load?, paused = 0
    private lazy var told: Progress = { let p = Progress(totalUnitCount: 100); p.kind = .file; p.cancellationHandler = { [weak self] in self?.cancel() }; p.pausingHandler = { [weak self] in self?.suspend() }; p.resumingHandler = { [weak self] in self?.resume() }; return p }()
    private var tellsProgress = false
    open var progress: Progress { tellsProgress = true; progressed(); return told }
    func begin(_ r: URLRequest) { (originalRequest, currentRequest) = (r, r) }
    /// How far it is, out of a hundred: what goes counts as much as what comes.
    func progressed() {
        guard tellsProgress else { return }
        let n = state == .completed && error == nil ? 100 : countOfBytesExpectedToReceive > 0 ? min(99, countOfBytesReceived * 100 / countOfBytesExpectedToReceive) : 0
        if told.completedUnitCount != n { told.completedUnitCount = n }
    }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open func resume() {
        guard let session, state == .suspended else { return }
        state = .running
        if let load { load.wake(); return }
        load = Load(self, session)
        load!.start()
    }
    open func suspend() { if state == .running { state = .suspended } }
    open func cancel() { stop([:]) }
    func stop(_ info: [String: Any]) {
        // One whose streams somebody has is over, but what feeds them isn't.
        guard let session, state == .running || state == .suspended || (self as? URLSessionStreamTask)?.isCaptured ?? false && load != nil else { return }
        state = .canceling
        if load == nil { load = Load(self, session); load!.start(cancelled: true) }
        load!.stop(load!.failure(-999, info: info))
    }
    open var kindName: String { "Task" }
    open override var description: String { "Local\(kindName) <\(session?.name.uuidString ?? "")>.<\(taskIdentifier)>" }
    open override var debugDescription: String { description }

    /// Whether the task's own delegate has heard it
    func hears(_ body: (any URLSessionTaskDelegate) -> Void) -> Bool { guard let delegate else { return false }; return Unheard.heard { body(delegate) } }
}
open class URLSessionDataTask: URLSessionTask, @unchecked Sendable {
    var handler: (@Sendable (Data?, URLResponse?, (any Error)?) -> Void)?, feed: Feed?
    open override var kindName: String { "DataTask" }
}
open class URLSessionUploadTask: URLSessionDataTask, @unchecked Sendable {
    var file: URL?, streams = false, again: Upload?
    open override var kindName: String { "UploadTask" }
    open func cancel(byProducingResumeData h: @escaping @Sendable (Data?) -> Void) {
        let d = state == .running || state == .suspended ? load?.upload?.data : nil
        stop(d.map { [NSURLSessionUploadTaskResumeData: $0] } ?? [:])
        session?.call { h(d) }
    }
    public func cancelByProducingResumeData() async -> Data? { await withCheckedContinuation { k in cancel { k.resume(returning: $0) } } }
}
open class URLSessionDownloadTask: URLSessionTask, @unchecked Sendable {
    var handler: (@Sendable (URL?, URLResponse?, (any Error)?) -> Void)?, partial: Partial?, lost = false, keeps = false
    open override var kindName: String { "DownloadTask" }
    open func cancel(byProducingResumeData h: @escaping @Sendable (Data?) -> Void) {
        let d = (state == .running || state == .suspended) && load?.resumable ?? false ? load?.partial?.data : nil
        load?.keepsFile = d != nil
        stop(d.map { [NSURLSessionDownloadTaskResumeData: $0] } ?? [:])
        session?.call { h(d) }
    }
    public func cancelByProducingResumeData() async -> Data? { await withCheckedContinuation { k in cancel { k.resume(returning: $0) } } }
}
/// A download that stopped on its way: what was asked for, what the server called it, and the file with what came.
struct Partial {
    var request: URLRequest, file: String, size: Int, mark: String
    init(_ r: URLRequest, _ f: String, _ n: Int, _ m: String) { (request, file, size, mark) = (r, f, n, m) }
    init?(_ d: Data) {
        guard let all = (try? PropertyListSerialization.propertyList(from: d, format: nil)) as? [String: Any], let u = (all["NSURLSessionDownloadURL"] as? String).flatMap({ URL(string: $0) }), let f = all["NSURLSessionResumeInfoTempFileName"] as? String, let n = all["NSURLSessionResumeBytesReceived"] as? Int else { return nil }
        var r = URLRequest(url: u)
        if let fields = all["NSURLSessionResumeFields"] as? [String: String] { r.allHTTPHeaderFields = fields }
        self.init(r, NSTemporaryDirectory() + f, n, all["NSURLSessionResumeEntityTag"] as? String ?? all["NSURLSessionResumeServerDownloadDate"] as? String ?? "")
    }
    var data: Data? {
        var all: [String: Any] = ["NSURLSessionDownloadURL": request.url?.absoluteString ?? "", "NSURLSessionResumeInfoTempFileName": (file as NSString).lastPathComponent, "NSURLSessionResumeBytesReceived": size, "NSURLSessionResumeInfoVersion": 2, "NSURLSessionResumeFields": request.allHTTPHeaderFields ?? [:]]
        all[mark.hasPrefix("\"") || mark.hasPrefix("W/") ? "NSURLSessionResumeEntityTag" : "NSURLSessionResumeServerDownloadDate"] = mark
        return try? PropertyListSerialization.data(fromPropertyList: all, format: .xml, options: 0)
    }
}

/// An upload that was cut off: what was asked for, where the rest of it goes, and what there is to send
struct Upload {
    var request: URLRequest, place: URL, bytes: [UInt8]?, file: String?
    init(request r: URLRequest, place p: URL, bytes b: [UInt8]?, file f: String?) { (request, place, bytes, file) = (r, p, b, f) }
    private static let mark = Array("upload 1\n".utf8)
    init?(_ d: Data) {
        guard d.starts(with: Self.mark), let all = (try? PropertyListSerialization.propertyList(from: Data(d.dropFirst(Self.mark.count)), format: nil)) as? [String: Any], let u = (all["url"] as? String).flatMap({ URL(string: $0) }), let p = (all["place"] as? String).flatMap({ URL(string: $0) }) else { return nil }
        var r = URLRequest(url: u)
        (r.httpMethod, r.allHTTPHeaderFields) = (all["method"] as? String, all["fields"] as? [String: String])
        self.init(request: r, place: p, bytes: (all["bytes"] as? Data)?.array, file: all["file"] as? String)
    }
    var data: Data? {
        var all: [String: Any] = ["url": request.url!.absoluteString, "place": place.absoluteString, "method": request.httpMethod ?? "GET", "fields": request.allHTTPHeaderFields ?? [:]]
        if let bytes { all["bytes"] = Data(bytes) }
        all["file"] = file
        return (try? PropertyListSerialization.data(fromPropertyList: all, format: .binary, options: 0)).map { Data(Self.mark) + $0 }
    }
}

// MARK: Delegates

/// Which of these methods an app's class has isn't asked: one that it hasn't is this library's own, and says so by this.
enum Unheard {
    private static var stack = 0
    static func say() { stack = _stackSerial() }
    static func heard(_ body: () -> Void) -> Bool { stack = 0; body(); let r = stack != _stackSerial(); stack = 0; return r }
    /// Of a function that is waited for: each has a stack of its own, so others don't come between.
    static func heard<T>(_ body: () async -> T) async -> T? { stack = 0; let r = await body(); if stack == _stackSerial() { stack = 0; return nil }; return r }
}

public protocol URLSessionDelegate: NSObjectProtocol, Sendable {
    func urlSession(_ session: URLSession, didBecomeInvalidWithError error: (any Error)?)
    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?)
    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession)
}
extension URLSessionDelegate {
    public func urlSession(_ session: URLSession, didBecomeInvalidWithError error: (any Error)?) {}
    public func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { Unheard.say() }
    public func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) { Unheard.say(); return (.performDefaultHandling, nil) }
    public func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {}
}
public protocol URLSessionTaskDelegate: URLSessionDelegate {
    func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask)
    func urlSession(_ session: URLSession, task: URLSessionTask, willBeginDelayedRequest request: URLRequest, completionHandler: @escaping @Sendable (URLSession.DelayedRequestDisposition, URLRequest?) -> Void)
    func urlSession(_ session: URLSession, task: URLSessionTask, willBeginDelayedRequest request: URLRequest) async -> (URLSession.DelayedRequestDisposition, URLRequest?)
    func urlSession(_ session: URLSession, taskIsWaitingForConnectivity task: URLSessionTask)
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void)
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest) async -> URLRequest?
    func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?)
    func urlSession(_ session: URLSession, task: URLSessionTask, needNewBodyStream completionHandler: @escaping @Sendable (InputStream?) -> Void)
    func urlSession(_ session: URLSession, needNewBodyStreamForTask task: URLSessionTask) async -> InputStream?
    func urlSession(_ session: URLSession, task: URLSessionTask, needNewBodyStreamFrom offset: Int64, completionHandler: @escaping @Sendable (InputStream?) -> Void)
    func urlSession(_ session: URLSession, needNewBodyStreamForTask task: URLSessionTask, from offset: Int64) async -> InputStream?
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64)
    func urlSession(_ session: URLSession, task: URLSessionTask, didReceiveInformationalResponse response: HTTPURLResponse)
    func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics)
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?)
}
extension URLSessionTaskDelegate {
    public func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) { Unheard.say() }
    public func urlSession(_ session: URLSession, task: URLSessionTask, willBeginDelayedRequest request: URLRequest, completionHandler: @escaping @Sendable (URLSession.DelayedRequestDisposition, URLRequest?) -> Void) { Unheard.say() }
    public func urlSession(_ session: URLSession, task: URLSessionTask, willBeginDelayedRequest request: URLRequest) async -> (URLSession.DelayedRequestDisposition, URLRequest?) { Unheard.say(); return (.continueLoading, nil) }
    public func urlSession(_ session: URLSession, taskIsWaitingForConnectivity task: URLSessionTask) { Unheard.say() }
    public func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) { Unheard.say() }
    public func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest) async -> URLRequest? { Unheard.say(); return request }
    public func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { Unheard.say() }
    public func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) { Unheard.say(); return (.performDefaultHandling, nil) }
    public func urlSession(_ session: URLSession, task: URLSessionTask, needNewBodyStream completionHandler: @escaping @Sendable (InputStream?) -> Void) { Unheard.say() }
    public func urlSession(_ session: URLSession, needNewBodyStreamForTask task: URLSessionTask) async -> InputStream? { Unheard.say(); return nil }
    public func urlSession(_ session: URLSession, task: URLSessionTask, needNewBodyStreamFrom offset: Int64, completionHandler: @escaping @Sendable (InputStream?) -> Void) { Unheard.say() }
    public func urlSession(_ session: URLSession, needNewBodyStreamForTask task: URLSessionTask, from offset: Int64) async -> InputStream? { Unheard.say(); return nil }
    public func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) { Unheard.say() }
    public func urlSession(_ session: URLSession, task: URLSessionTask, didReceiveInformationalResponse response: HTTPURLResponse) { Unheard.say() }
    public func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) { Unheard.say() }
    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) { Unheard.say() }
}
public protocol URLSessionDataDelegate: URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping @Sendable (URLSession.ResponseDisposition) -> Void)
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse) async -> URLSession.ResponseDisposition
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didBecome downloadTask: URLSessionDownloadTask)
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didBecome streamTask: URLSessionStreamTask)
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data)
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, willCacheResponse proposedResponse: CachedURLResponse, completionHandler: @escaping @Sendable (CachedURLResponse?) -> Void)
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, willCacheResponse proposedResponse: CachedURLResponse) async -> CachedURLResponse?
}
extension URLSessionDataDelegate {
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping @Sendable (URLSession.ResponseDisposition) -> Void) { Unheard.say() }
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse) async -> URLSession.ResponseDisposition { Unheard.say(); return .allow }
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didBecome downloadTask: URLSessionDownloadTask) { Unheard.say() }
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didBecome streamTask: URLSessionStreamTask) { Unheard.say() }
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) { Unheard.say() }
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, willCacheResponse proposedResponse: CachedURLResponse, completionHandler: @escaping @Sendable (CachedURLResponse?) -> Void) { Unheard.say() }
    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, willCacheResponse proposedResponse: CachedURLResponse) async -> CachedURLResponse? { Unheard.say(); return proposedResponse }
}
public protocol URLSessionDownloadDelegate: URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL)
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64)
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didResumeAtOffset fileOffset: Int64, expectedTotalBytes: Int64)
}
extension URLSessionDownloadDelegate {
    public func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) { Unheard.say() }
    public func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didResumeAtOffset fileOffset: Int64, expectedTotalBytes: Int64) { Unheard.say() }
}

// MARK: What a task took

open class URLSessionTaskTransactionMetrics: NSObject, @unchecked Sendable {
    public var earlyDataStatus: URLSessionTaskMetrics.EarlyDataStatus { .notAttempted }
    @_foreign("NSURLSessionTaskMetricsDomainResolutionProtocol") public enum DomainResolutionProtocol: Int, Sendable { case unknown, udp, tcp, tls, https }
    public internal(set) var request: URLRequest, response: URLResponse?
    public internal(set) var fetchStartDate: Date?, domainLookupStartDate: Date?, domainLookupEndDate: Date?, connectStartDate: Date?, secureConnectionStartDate: Date?, secureConnectionEndDate: Date?, connectEndDate: Date?, requestStartDate: Date?, requestEndDate: Date?, responseStartDate: Date?, responseEndDate: Date?
    public internal(set) var networkProtocolName: String?, isProxyConnection = false, isReusedConnection = false, resourceFetchType = URLSessionTaskMetrics.ResourceFetchType.networkLoad
    public internal(set) var countOfRequestHeaderBytesSent: Int64 = 0, countOfRequestBodyBytesSent: Int64 = 0, countOfRequestBodyBytesBeforeEncoding: Int64 = 0, countOfResponseHeaderBytesReceived: Int64 = 0, countOfResponseBodyBytesReceived: Int64 = 0, countOfResponseBodyBytesAfterDecoding: Int64 = 0
    public internal(set) var localAddress: String?, localPort: Int?, remoteAddress: String?, remotePort: Int?, negotiatedTLSProtocolVersion: tls_protocol_version_t?, negotiatedTLSCipherSuite: tls_ciphersuite_t?
    public internal(set) var isCellular = false, isExpensive = false, isConstrained = false, isMultipath = false, domainResolutionProtocol = DomainResolutionProtocol.unknown
    init(_ r: URLRequest) { request = r; fetchStartDate = Date() }
}
/// How versions were counted before `tls_protocol_version_t`
public enum SSLProtocol: Int32, Sendable {
    case sslProtocolUnknown = 0, sslProtocol2 = 1, sslProtocol3 = 2, sslProtocol3Only = 3, tlsProtocol1 = 4, tlsProtocol1Only = 5, sslProtocolAll = 6, tlsProtocol11 = 7, tlsProtocol12 = 8, dtlsProtocol1 = 9, tlsProtocol13 = 10, dtlsProtocol12 = 11, tlsProtocolMaxSupported = 999
    public var _version: tls_protocol_version_t {
        switch self {
        case .tlsProtocol1, .tlsProtocol1Only: .TLSv10
        case .tlsProtocol11: .TLSv11
        case .tlsProtocol12: .TLSv12
        case .tlsProtocol13, .tlsProtocolMaxSupported: .TLSv13
        case .dtlsProtocol1: .DTLSv10
        case .dtlsProtocol12: .DTLSv12
        default: unready("the version of TLS that \(self) is")
        }
    }
    public init(_ v: tls_protocol_version_t) {
        switch v {
        case .TLSv10: self = .tlsProtocol1
        case .TLSv11: self = .tlsProtocol11
        case .TLSv12: self = .tlsProtocol12
        case .TLSv13: self = .tlsProtocol13
        case .DTLSv10: self = .dtlsProtocol1
        case .DTLSv12: self = .dtlsProtocol12
        }
    }
}
extension URLSessionConfiguration {
    public var tlsMinimumSupportedProtocol: SSLProtocol { get { SSLProtocol(tlsMinimumSupportedProtocolVersion) } set { tlsMinimumSupportedProtocolVersion = newValue._version } }
    public var tlsMaximumSupportedProtocol: SSLProtocol { get { SSLProtocol(tlsMaximumSupportedProtocolVersion) } set { tlsMaximumSupportedProtocolVersion = newValue._version } }
}
public struct tls_ciphersuite_t: RawRepresentable, Hashable, Sendable {
    public let rawValue: UInt16
    /// There is one for each number, as for all that C counts.
    public init?(rawValue: UInt16) { self.rawValue = rawValue }
    private init(_ n: UInt16) { rawValue = n }
    public static let RSA_WITH_3DES_EDE_CBC_SHA = Self(0x000A), RSA_WITH_AES_128_CBC_SHA = Self(0x002F), RSA_WITH_AES_256_CBC_SHA = Self(0x0035), RSA_WITH_AES_128_GCM_SHA256 = Self(0x009C), RSA_WITH_AES_256_GCM_SHA384 = Self(0x009D), RSA_WITH_AES_128_CBC_SHA256 = Self(0x003C), RSA_WITH_AES_256_CBC_SHA256 = Self(0x003D)
    public static let ECDHE_ECDSA_WITH_3DES_EDE_CBC_SHA = Self(0xC008), ECDHE_ECDSA_WITH_AES_128_CBC_SHA = Self(0xC009), ECDHE_ECDSA_WITH_AES_256_CBC_SHA = Self(0xC00A), ECDHE_RSA_WITH_3DES_EDE_CBC_SHA = Self(0xC012), ECDHE_RSA_WITH_AES_128_CBC_SHA = Self(0xC013), ECDHE_RSA_WITH_AES_256_CBC_SHA = Self(0xC014)
    public static let ECDHE_ECDSA_WITH_AES_128_CBC_SHA256 = Self(0xC023), ECDHE_ECDSA_WITH_AES_256_CBC_SHA384 = Self(0xC024), ECDHE_RSA_WITH_AES_128_CBC_SHA256 = Self(0xC027), ECDHE_RSA_WITH_AES_256_CBC_SHA384 = Self(0xC028)
    public static let AES_128_GCM_SHA256 = Self(0x1301), AES_256_GCM_SHA384 = Self(0x1302), CHACHA20_POLY1305_SHA256 = Self(0x1303)
    public static let ECDHE_ECDSA_WITH_AES_128_GCM_SHA256 = Self(0xC02B), ECDHE_ECDSA_WITH_AES_256_GCM_SHA384 = Self(0xC02C), ECDHE_RSA_WITH_AES_128_GCM_SHA256 = Self(0xC02F), ECDHE_RSA_WITH_AES_256_GCM_SHA384 = Self(0xC030), ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 = Self(0xCCA8), ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256 = Self(0xCCA9)
}
open class URLSessionTaskMetrics: NSObject, @unchecked Sendable {
    @_foreign("NSURLSessionTaskMetricsResourceFetchType") public enum ResourceFetchType: Int, Sendable { case unknown, networkLoad, serverPush, localCache }
    /// Nothing goes before both sides have agreed on the keys.
    @_foreign("NSURLSessionTaskMetricsEarlyDataStatus") public enum EarlyDataStatus: Int, Sendable { case notAttempted, attempted, attemptedAndAccepted }
    public internal(set) var transactionMetrics: [URLSessionTaskTransactionMetrics] = [], taskInterval = DateInterval(), redirectCount = 0
}
