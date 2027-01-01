import Foundation

// Files that come out of web pages, or from where the app asks for one with what its pages have: cookies and schemes of its own. The engine gets them,
// `saves.kova`, and here they are written to where the app says.

@MainActor @preconcurrency public final class WKDownload: NSObject, ProgressReporting {
    @_foreign("WKDownloadRedirectPolicy") public enum RedirectPolicy: Int, Sendable { case cancel, allow }
    public weak var delegate: (any WKDownloadDelegate)?
    public private(set) weak var webView: WKWebView?
    public let originalRequest: URLRequest?, originatingFrame: WKFrameInfo, isUserInitiated: Bool
    public nonisolated let progress = Progress(totalUnitCount: -1)

    /// Those on their way: nobody else need have them.
    private static var all: [UInt32: WKDownload] = [:]
    let number = 0x8000_0000 | Pages.number()
    private var file: FileHandle?, to: URL?, early: [[UInt8]] = [], isWhole = false
    init(_ q: URLRequest?, _ f: WKFrameInfo, _ w: WKWebView?, byUser: Bool) {
        (originalRequest, originatingFrame, webView, isUserInitiated) = (q, f, w, byUser)
        super.init()
        progress.kind = .file
        progress.fileOperationKind = .downloading
        progress.cancellationHandler = { [weak self] in DispatchQueue.main.async { self?.stops() } }
        Self.all[number] = self
    }

    /// There is nothing to go on from: the next time it begins anew.
    public func cancel(_ done: (@MainActor (Data?) -> Void)? = nil) { stops(); DispatchQueue.main.async { done?(nil) } }
    public func cancel() async -> Data? { stops(); return nil }
    private func stops() {
        guard Self.all.removeValue(forKey: number) != nil else { return }
        try? file?.close()
        if let to, file != nil { try? FileManager.default.removeItem(at: to) }
        var n = Note(.dropsSaved, 0)
        n.word(number)
        Pages.tell(n)
    }
    private func fails(_ e: any Error) {
        stops()
        delegate?.download(self, didFailWithError: e, resumeData: nil)
    }

    static func of(_ number: UInt32) -> WKDownload? { all[number] }
    static func hears(_ r: inout Reader) {
        let d = all[r.word()]
        let what = r.byte()
        switch what {
        case 0: let (answer, _) = r.answer(); d?.begins(answer, r.text())
        case 1: d?.takes(r.data())
        case 2: d?.isWhole = true; d?.ends()
        case 3: if let d { d.fails(Trouble.of(r.text(), d.originalRequest?.url?.absoluteString ?? "")) }
        default: d?.moves(&r)
        }
        // Nobody wants it any more.
        if what == 4, d == nil { var n = Note(.decides, 0); n.word(r.word()); n.byte(0); Pages.tell(n) }
    }
    private func begins(_ answer: URLResponse, _ name: String) {
        progress.totalUnitCount = answer.expectedContentLength
        guard let delegate else { return stops() }
        let owed = Owed<URL?>("download:decideDestinationUsingResponse:suggestedFilename:completionHandler:", delegate) { [self] to in
            guard Self.all[number] != nil else { return }
            guard let to else { return stops() }
            guard !FileManager.default.fileExists(atPath: to.path), FileManager.default.createFile(atPath: to.path, contents: nil), let f = try? FileHandle(forWritingTo: to) else {
                return fails(NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotCreateFile, userInfo: [NSLocalizedDescriptionKey: "Cannot create file"]))
            }
            (file, self.to, progress.fileURL) = (f, to, to)
            let all = early
            early = []
            for b in all { takes(b) }
            ends()
        }
        delegate.download(self, decideDestinationUsing: answer, suggestedFilename: name) { owed.say($0) }
    }
    private func takes(_ bytes: [UInt8]) {
        guard let file else { return early.append(bytes) }
        do { try file.write(contentsOf: Data(bytes)) } catch { return fails(error) }
        progress.completedUnitCount += Int64(bytes.count)
    }
    private func ends() {
        guard isWhole, let file, Self.all.removeValue(forKey: number) != nil else { return }
        try? file.close()
        if progress.totalUnitCount < 0 { progress.totalUnitCount = progress.completedUnitCount }
        delegate?.downloadDidFinish(self)
    }
    private func moves(_ r: inout Reader) {
        let question = r.word(), from = URL(string: r.text()), status = Int(r.word()), fields = Dictionary(r.fields()) { $0 + ", " + $1 }, to = URL(string: r.text())
        func say(_ yes: Bool) { var n = Note(.decides, 0); n.word(question); n.flag(yes); Pages.tell(n) }
        guard let delegate, let from, let to, let answer = HTTPURLResponse(url: from, statusCode: status, httpVersion: "HTTP/1.1", headerFields: fields) else { return say(true) }
        var q = originalRequest ?? URLRequest(url: to)
        q.url = to
        let owed = Owed<RedirectPolicy>("download:willPerformHTTPRedirection:newRequest:decisionHandler:", delegate) { say($0 == .allow) }
        delegate.download(self, willPerformHTTPRedirection: answer, newRequest: q) { owed.say($0) }
    }
}
@MainActor @preconcurrency public protocol WKDownloadDelegate: NSObjectProtocol {
    func download(_ d: WKDownload, decideDestinationUsing: URLResponse, suggestedFilename: String, completionHandler: @escaping @MainActor @Sendable (URL?) -> Void)
    func download(_ d: WKDownload, decideDestinationUsing: URLResponse, suggestedFilename: String) async -> URL?
    func download(_ d: WKDownload, willPerformHTTPRedirection: HTTPURLResponse, newRequest: URLRequest, decisionHandler: @escaping @MainActor @Sendable (WKDownload.RedirectPolicy) -> Void)
    func download(_ d: WKDownload, willPerformHTTPRedirection: HTTPURLResponse, newRequest: URLRequest) async -> WKDownload.RedirectPolicy
    func download(_ d: WKDownload, didReceive: URLAuthenticationChallenge, completionHandler: @escaping @MainActor @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    func download(_ d: WKDownload, respondTo: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?)
    func downloadDidFinish(_ d: WKDownload)
    func download(_ d: WKDownload, didFailWithError: any Error, resumeData: Data?)
}
extension WKDownloadDelegate {
    public func download(_ d: WKDownload, decideDestinationUsing r: URLResponse, suggestedFilename n: String, completionHandler done: @escaping @MainActor @Sendable (URL?) -> Void) { Task { done(await download(d, decideDestinationUsing: r, suggestedFilename: n)) } }
    public func download(_ d: WKDownload, decideDestinationUsing: URLResponse, suggestedFilename: String) async -> URL? { nil }
    public func download(_ d: WKDownload, willPerformHTTPRedirection r: HTTPURLResponse, newRequest q: URLRequest, decisionHandler done: @escaping @MainActor @Sendable (WKDownload.RedirectPolicy) -> Void) { Task { done(await download(d, willPerformHTTPRedirection: r, newRequest: q)) } }
    public func download(_ d: WKDownload, willPerformHTTPRedirection: HTTPURLResponse, newRequest: URLRequest) async -> WKDownload.RedirectPolicy { .allow }
    public func download(_ d: WKDownload, didReceive c: URLAuthenticationChallenge, completionHandler: @escaping @MainActor @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { Task { let (how, with) = await download(d, respondTo: c); completionHandler(how, with) } }
    public func download(_ d: WKDownload, respondTo: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) { (.performDefaultHandling, nil) }
    public func downloadDidFinish(_ d: WKDownload) {}
    public func download(_ d: WKDownload, didFailWithError: any Error, resumeData: Data?) {}
}

extension WKWebView {
    public func startDownload(using q: URLRequest, completionHandler done: @escaping @MainActor (WKDownload) -> Void) {
        let d = WKDownload(q, frame(1), self, byUser: false)
        tells(.saves) { n in
            n.word(d.number); n.text(q.url?.absoluteString ?? ""); n.text(q.httpMethod ?? "GET"); n.data([UInt8](q.httpBody ?? Data()))
            n.fields((q.allHTTPHeaderFields ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value) })
        }
        done(d)
    }
    public func startDownload(using q: URLRequest) async -> WKDownload { await withCheckedContinuation { c in startDownload(using: q) { c.resume(returning: $0) } } }
    public func resumeDownload(fromResumeData: Data, completionHandler: @escaping @MainActor (WKDownload) -> Void) { unready("a download that goes on where it was") as Void }
    public func resumeDownload(fromResumeData: Data) async -> WKDownload { unready("a download that goes on where it was") }
}
