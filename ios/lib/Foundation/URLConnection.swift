// The way to load before there were sessions: one object for each request, whose delegate hears of it on the run loop where it began, or on a
// queue. The loading itself is a session's, with what the old way did of its own, as Apple's still does: one whose challenge nobody took goes again without, and only then is the 401 told.

@objc public protocol NSURLConnectionDelegate: NSObjectProtocol {
    @objc optional func connection(_ connection: NSURLConnection, didFailWithError error: any Error)
    @objc optional func connectionShouldUseCredentialStorage(_ connection: NSURLConnection) -> Bool
    @objc optional func connection(_ connection: NSURLConnection, willSendRequestFor challenge: URLAuthenticationChallenge)
    @objc optional func connection(_ connection: NSURLConnection, canAuthenticateAgainstProtectionSpace protectionSpace: URLProtectionSpace) -> Bool
    @objc optional func connection(_ connection: NSURLConnection, didReceive challenge: URLAuthenticationChallenge)
    @objc optional func connection(_ connection: NSURLConnection, didCancel challenge: URLAuthenticationChallenge)
}
@objc public protocol NSURLConnectionDataDelegate: NSURLConnectionDelegate {
    @objc optional func connection(_ connection: NSURLConnection, willSend request: URLRequest, redirectResponse response: URLResponse?) -> URLRequest?
    @objc optional func connection(_ connection: NSURLConnection, didReceive response: URLResponse)
    @objc optional func connection(_ connection: NSURLConnection, didReceive data: Data)
    @objc optional func connection(_ connection: NSURLConnection, needNewBodyStream request: URLRequest) -> InputStream?
    @objc optional func connection(_ connection: NSURLConnection, didSendBodyData bytesWritten: Int, totalBytesWritten: Int, totalBytesExpectedToWrite: Int)
    @objc optional func connection(_ connection: NSURLConnection, willCacheResponse cachedResponse: CachedURLResponse) -> CachedURLResponse?
    @objc optional func connectionDidFinishLoading(_ connection: NSURLConnection)
}
@objc public protocol NSURLConnectionDownloadDelegate: NSURLConnectionDelegate {
    @objc optional func connection(_ connection: NSURLConnection, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, expectedTotalBytes: Int64)
    @objc optional func connectionDidResumeDownloading(_ connection: NSURLConnection, totalBytesWritten: Int64, expectedTotalBytes: Int64)
    func connectionDidFinishDownloading(_ connection: NSURLConnection, destinationURL: URL)
}

open class NSURLConnection: NSObject, @unchecked Sendable {
    private static let session = URLSession(configuration: .default)
    open class func canHandle(_ r: URLRequest) -> Bool { (URLProtocol.registered + URLSessionConfiguration.own.compactMap { $0 as? URLProtocol.Type }).contains { $0.canInit(with: r) } }
    open class func sendSynchronousRequest(_ r: URLRequest, returning to: AutoreleasingUnsafeMutablePointer<URLResponse?>?) throws -> Data {
        let done = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var all: (Data?, URLResponse?, (any Error)?)
        load(r) { all = ($0, $1, $2); done.signal() }
        done.wait()
        // Of an answer that asks for a login only the words come.
        to?.pointee = (all.1 as? HTTPURLResponse)?.statusCode == 401 ? nil : all.1
        if let e = all.2 { throw e }
        return all.0 ?? Data()
    }
    /// What is at an address, with this stack waiting for it. Whatever went wrong, it couldn't be opened.
    class func contents(_ u: URL) throws -> (Data, URLResponse?) {
        var a: URLResponse?
        // (It is kept for others, and never taken from what was kept.)
        guard let d = try? sendSynchronousRequest(URLRequest(url: u, cachePolicy: .reloadIgnoringLocalCacheData), returning: &a), (a as? HTTPURLResponse).map({ $0.statusCode < 400 }) ?? true else { throw CocoaError(.fileReadUnknown, userInfo: [NSURLErrorKey: u]) }
        return (d, a)
    }
    open class func sendAsynchronousRequest(_ r: URLRequest, queue: OperationQueue, completionHandler done: @escaping (URLResponse?, Data?, (any Error)?) -> Void) {
        load(r) { d, a, e in queue.addOperation { done(a, d, e) } }
    }

    private class func load(_ r: URLRequest, _ done: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) {
        let one = Nobody(), t = session.dataTask(with: r) { d, a, e in if one.isAsked { session.dataTask(with: r) { done($0, $1, $2.map(own)) }.resume() } else { done(d, a, e.map(own)) } }
        t.delegate = one
        t.resume()
    }
    /// Where there is no delegate nobody has a login either, and that the request goes once more without one is the same.
    private final class Nobody: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
        private(set) var isAsked = false
        func urlSession(_ s: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler done: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
            isAsked = ![NSURLAuthenticationMethodServerTrust, NSURLAuthenticationMethodClientCertificate].contains(c.protectionSpace.authenticationMethod)
            done(.performDefaultHandling, nil)
        }
    }
    /// An error as it is where no session is known
    private class func own(_ e: any Error) -> any Error { Load.unmarked(e as NSError) }
    private class func refusal(_ u: URL?) -> NSError { NSError(domain: NSURLErrorDomain, code: NSURLErrorUserCancelledAuthentication, userInfo: u.map { [NSURLErrorFailingURLErrorKey: $0, NSURLErrorFailingURLStringErrorKey: $0.absoluteString] } ?? [:]) }

    /// What was asked for, which Apple's doesn't change either when it is sent elsewhere
    public let originalRequest: URLRequest
    public var currentRequest: URLRequest { originalRequest }
    /// It is held until all has been said.
    private var delegate: AnyObject?, ear: Ear?, task: URLSessionDataTask?, queue: OperationQueue?, loops: [(RunLoop, RunLoop.Mode)] = [], isOver = false
    /// A loop has something to wait for in those modes as long as it goes on.
    private let port = Port()
    public convenience init?(request: URLRequest, delegate: Any?) { self.init(request: request, delegate: delegate, startImmediately: true) }
    public init?(request r: URLRequest, delegate d: Any?, startImmediately: Bool) {
        (originalRequest, delegate) = (r, d.map { $0 as AnyObject })
        super.init()
        if startImmediately { start() }
    }
    open func schedule(in l: RunLoop, forMode m: RunLoop.Mode) { queue = nil; loops.append((l, m)); if ear != nil { l.add(port, forMode: m) } }
    open func unschedule(from l: RunLoop, forMode m: RunLoop.Mode) { loops.removeAll { $0.0 === l && $0.1 == m }; l.remove(port, forMode: m) }
    open func setDelegateQueue(_ q: OperationQueue?) { queue = q; if q != nil { leave(); loops = [] } }
    open func start() {
        guard ear == nil, !isOver else { return }
        if queue == nil, loops.isEmpty { loops = [(.current, .default)] }
        ear = Ear(self)
        for (l, m) in loops { l.add(port, forMode: m) }
        // The delegate sees the first request too, before it goes.
        ask(originalRequest, { [self] in
            // Who is told not to says no more.
            if !isOver, let r = $0 { goes(r) }
        }) { [self] d in
            let r = sends(d, originalRequest, nil)
            _ = d.connectionShouldUseCredentialStorage?(self)
            return r
        }
    }
    private func goes(_ r: URLRequest) {
        let t = NSURLConnection.session.dataTask(with: r)
        task = t
        t.delegate = ear
        t.resume()
    }
    /// Nothing more is said.
    open func cancel() { guard !isOver else { return }; isOver = true; let t = task; end(); t?.cancel() }
    private func end() { isOver = true; (delegate, ear) = (nil, nil); leave() }
    private func leave() { for (l, m) in loops { l.remove(port, forMode: m) } }

    fileprivate func say(_ body: @escaping (any NSURLConnectionDelegate) -> Void) {
        let go: @Sendable () -> Void = { [self] in if !isOver, let d = delegate as? any NSURLConnectionDelegate { body(d) } }
        if let queue { queue.addOperation(go) } else if let (l, _) = loops.first { l.perform(inModes: loops.filter { $0.0 === l }.map(\.1), block: go) }
    }
    /// The same of what an answer is waited for, which is this one where nobody is there any more.
    fileprivate func ask<T>(_ none: T, _ done: @escaping (T) -> Void, _ body: @escaping (any NSURLConnectionDelegate) -> T) {
        guard !isOver, delegate is any NSURLConnectionDelegate else { return done(none) }
        say { done(body($0)) }
    }
    /// What is to go instead of a request; one who doesn't care for it is no one who says no.
    fileprivate func sends(_ d: any NSURLConnectionDelegate, _ r: URLRequest, _ after: URLResponse?) -> URLRequest? {
        guard let d = d as? any NSURLConnectionDataDelegate, d.responds(to: #selector(NSURLConnectionDataDelegate.connection(_:willSend:redirectResponse:))) else { return r }
        return d.connection!(self, willSend: r, redirectResponse: after)
    }
    fileprivate func ends(_ t: URLSessionTask, _ e: (any Error)?, _ refused: Bool) {
        say { [self] d in
            if let e { d.connection?(self, didFailWithError: refused ? NSURLConnection.refusal(originalRequest.url) : NSURLConnection.own(e)) } else { (d as? any NSURLConnectionDataDelegate)?.connectionDidFinishLoading?(self) }
            end()
        }
    }

    /// Who answers a challenge of old: whoever holds it may do so later.
    private final class Judge: NSObject, URLAuthenticationChallengeSender, @unchecked Sendable {
        private var done: ((URLSession.AuthChallengeDisposition, URLCredential?) -> Void)?
        init(_ d: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { done = d }
        private func say(_ w: URLSession.AuthChallengeDisposition, _ c: URLCredential? = nil) { let d = done; done = nil; d?(w, c) }
        func use(_ c: URLCredential, for: URLAuthenticationChallenge) { say(.useCredential, c) }
        func continueWithoutCredential(for: URLAuthenticationChallenge) { say(.useCredential) }
        func cancel(_: URLAuthenticationChallenge) { say(.cancelAuthenticationChallenge) }
        func performDefaultHandling(for: URLAuthenticationChallenge) { say(.performDefaultHandling) }
        func rejectProtectionSpaceAndContinue(with: URLAuthenticationChallenge) { say(.rejectProtectionSpace) }
    }
    private final class Ear: NSObject, URLSessionDataDelegate, @unchecked Sendable {
        let to: NSURLConnection
        /// Whether a login was called off, and whether the request that goes is the one after nobody had one
        private var refused = false, without = false
        init(_ c: NSURLConnection) { to = c }
        func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest q: URLRequest, completionHandler done: @escaping @Sendable (URLRequest?) -> Void) {
            to.ask(q, done) { [to] d in to.sends(d, q, r) }
        }
        func urlSession(_ s: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler done: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
            let way = c.protectionSpace.authenticationMethod, login = ![NSURLAuthenticationMethodServerTrust, NSURLAuthenticationMethodClientCertificate].contains(way)
            if without, login { return done(.performDefaultHandling, nil) }
            to.ask((), {}) { [self, to] d in
                let c = URLAuthenticationChallenge(authenticationChallenge: c, sender: Judge { [self] w, l in
                    if w == .cancelAuthenticationChallenge { refused = true }
                    guard login, w != .cancelAuthenticationChallenge, l == nil, !to.isOver, let r = task.currentRequest else { return done(w, l) }
                    without = true
                    to.goes(r)
                    done(.cancelAuthenticationChallenge, nil)
                })
                if d.responds(to: #selector(NSURLConnectionDelegate.connection(_:willSendRequestFor:))) { d.connection!(to, willSendRequestFor: c) }
                else if d.connection?(to, canAuthenticateAgainstProtectionSpace: c.protectionSpace) ?? ![NSURLAuthenticationMethodServerTrust, NSURLAuthenticationMethodClientCertificate].contains(c.protectionSpace.authenticationMethod), d.responds(to: #selector(NSURLConnectionDelegate.connection(_:didReceive:))) { d.connection!(to, didReceive: c) }
                else { c.sender!.performDefaultHandling(for: c) }
            }
        }
        func urlSession(_ s: URLSession, task: URLSessionTask, needNewBodyStream done: @escaping @Sendable (InputStream?) -> Void) {
            to.ask(nil, done) { [to] d in (d as? any NSURLConnectionDataDelegate)?.connection?(to, needNewBodyStream: to.currentRequest) ?? nil }
        }
        func urlSession(_ s: URLSession, task: URLSessionTask, didSendBodyData n: Int64, totalBytesSent all: Int64, totalBytesExpectedToSend most: Int64) {
            to.say { [to] in ($0 as? any NSURLConnectionDataDelegate)?.connection?(to, didSendBodyData: Int(n), totalBytesWritten: Int(all), totalBytesExpectedToWrite: Int(most)) }
        }
        func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse, completionHandler done: @escaping @Sendable (URLSession.ResponseDisposition) -> Void) {
            guard dataTask === to.task else { return done(.cancel) }
            to.say { [to] in ($0 as? any NSURLConnectionDataDelegate)?.connection?(to, didReceive: r) }
            done(.allow)
        }
        func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive b: Data) { if dataTask === to.task { to.say { [to] in ($0 as? any NSURLConnectionDataDelegate)?.connection?(to, didReceive: b) } } }
        func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, willCacheResponse r: CachedURLResponse, completionHandler done: @escaping @Sendable (CachedURLResponse?) -> Void) {
            to.ask(r, done) { [to] d in
                guard let d = d as? any NSURLConnectionDataDelegate, d.responds(to: #selector(NSURLConnectionDataDelegate.connection(_:willCacheResponse:))) else { return r }
                return d.connection!(to, willCacheResponse: r)
            }
        }
        func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: (any Error)?) { if task === to.task { to.ends(task, e, refused) } }
    }
}
