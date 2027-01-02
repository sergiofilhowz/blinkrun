// Who answers a request: the net, or a class of the app's in its place.

public protocol URLProtocolClient: NSObjectProtocol {
    func urlProtocol(_ p: URLProtocol, wasRedirectedTo request: URLRequest, redirectResponse: URLResponse)
    func urlProtocol(_ p: URLProtocol, cachedResponseIsValid cachedResponse: CachedURLResponse)
    func urlProtocol(_ p: URLProtocol, didReceive response: URLResponse, cacheStoragePolicy policy: URLCache.StoragePolicy)
    func urlProtocol(_ p: URLProtocol, didLoad data: Data)
    func urlProtocolDidFinishLoading(_ p: URLProtocol)
    func urlProtocol(_ p: URLProtocol, didFailWithError error: any Error)
    func urlProtocol(_ p: URLProtocol, didReceive challenge: URLAuthenticationChallenge)
    func urlProtocol(_ p: URLProtocol, didCancel challenge: URLAuthenticationChallenge)
}

open class URLProtocol: NSObject, @unchecked Sendable {
    /// Those for every session made by `URLSession.shared`, the last one first
    nonisolated(unsafe) static var registered: [URLProtocol.Type] = []
    public let request: URLRequest, cachedResponse: CachedURLResponse?, client: (any URLProtocolClient)?
    open internal(set) var task: URLSessionTask?
    public init(request: URLRequest, cachedResponse: CachedURLResponse?, client: (any URLProtocolClient)?) { (self.request, self.cachedResponse, self.client) = (request, cachedResponse, client) }
    public convenience init(task: URLSessionTask, cachedResponse: CachedURLResponse?, client: (any URLProtocolClient)?) { self.init(request: task.currentRequest!, cachedResponse: cachedResponse, client: client); self.task = task }
    open class func canInit(with request: URLRequest) -> Bool { unready("URLProtocol.canInit(with:) of a class that hasn't one") }
    open class func canInit(with task: URLSessionTask) -> Bool { task.currentRequest.map { canInit(with: $0) } ?? false }
    open class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    open class func requestIsCacheEquivalent(_ a: URLRequest, to b: URLRequest) -> Bool { a == b }
    open func startLoading() {}
    open func stopLoading() {}
    open class func property(forKey k: String, in r: URLRequest) -> Any? { r.kept[k] }
    open class func setProperty(_ v: Any, forKey k: String, in r: NSMutableURLRequest) { r.held.kept[k] = v }
    open class func removeProperty(forKey k: String, in r: NSMutableURLRequest) { r.held.kept[k] = nil }
    @discardableResult open class func registerClass(_ c: AnyClass) -> Bool { guard let t = c as? URLProtocol.Type else { return false }; registered.insert(t, at: 0); return true }
    open class func unregisterClass(_ c: AnyClass) { if let t = c as? URLProtocol.Type, let i = registered.firstIndex(where: { $0 == t }) { registered.remove(at: i) } }
}
// What the system has of its own: in a configuration's list, where an app looks at them or takes them out.
class SystemProtocol: URLProtocol, @unchecked Sendable { class var schemes: [String] { [] }; override class func canInit(with r: URLRequest) -> Bool { schemes.contains(r.url?.scheme?.lowercased() ?? "") } }
final class HTTPProtocol: SystemProtocol, @unchecked Sendable { override class var schemes: [String] { ["http", "https"] } }
final class WebSocketProtocol: SystemProtocol, @unchecked Sendable { override class var schemes: [String] { ["ws", "wss"] } }
final class FileProtocol: SystemProtocol, @unchecked Sendable { override class var schemes: [String] { ["file"] } }
final class DataURLProtocol: SystemProtocol, @unchecked Sendable { override class var schemes: [String] { ["data"] } }
final class AboutProtocol: SystemProtocol, @unchecked Sendable { override class var schemes: [String] { ["about"] } }
final class FTPProtocol: SystemProtocol, @unchecked Sendable { override class var schemes: [String] { ["ftp"] } }

/// Hears what an app's protocol says and keeps it for the task's own stack.
final class ProtocolEar: NSObject, URLProtocolClient, @unchecked Sendable {
    enum Word { case response(URLResponse, URLCache.StoragePolicy), data(Data), redirect(URLRequest, URLResponse), end, failed(any Error), cached(CachedURLResponse), challenge(URLAuthenticationChallenge) }
    private(set) var words: [Word] = []
    private let stack: Int
    init(_ s: Int) { stack = s }
    func next() -> Word? { words.isEmpty ? nil : words.removeFirst() }
    private func hear(_ w: Word) { words.append(w); _wake(stack) }
    func urlProtocol(_ p: URLProtocol, wasRedirectedTo request: URLRequest, redirectResponse r: URLResponse) { hear(.redirect(request, r)) }
    func urlProtocol(_ p: URLProtocol, cachedResponseIsValid c: CachedURLResponse) { hear(.cached(c)) }
    func urlProtocol(_ p: URLProtocol, didReceive r: URLResponse, cacheStoragePolicy policy: URLCache.StoragePolicy) { hear(.response(r, policy)) }
    func urlProtocol(_ p: URLProtocol, didLoad d: Data) { hear(.data(d)) }
    func urlProtocolDidFinishLoading(_ p: URLProtocol) { hear(.end) }
    func urlProtocol(_ p: URLProtocol, didFailWithError e: any Error) { hear(.failed(e)) }
    func urlProtocol(_ p: URLProtocol, didReceive c: URLAuthenticationChallenge) { hear(.challenge(c)) }
    func urlProtocol(_ p: URLProtocol, didCancel c: URLAuthenticationChallenge) {}
}
/// Stands before the protocol where a session's delegate sees who asked
final class ProtocolSender: NSObject, URLAuthenticationChallengeSender, @unchecked Sendable {
    private let inner: any URLAuthenticationChallengeSender
    init(_ s: any URLAuthenticationChallengeSender) { inner = s }
    func use(_ c: URLCredential, for a: URLAuthenticationChallenge) { inner.use(c, for: a) }
    func continueWithoutCredential(for a: URLAuthenticationChallenge) { inner.continueWithoutCredential(for: a) }
    func cancel(_ a: URLAuthenticationChallenge) { inner.cancel(a) }
    func performDefaultHandling(for a: URLAuthenticationChallenge) { inner.performDefaultHandling(for: a) }
    func rejectProtectionSpaceAndContinue(with a: URLAuthenticationChallenge) { inner.rejectProtectionSpaceAndContinue(with: a) }
}
