import Foundation
import Network

// Who the app is for a server, and whether it believes that a server is who it says it is. The engine asks, `logins.kova`, and the request waits.

@MainActor enum Challenges {
    /// Who looks at certificates is asked for every server, which takes a connection more; and nobody else is.
    static func judges(_ d: AnyObject?) -> Bool {
        guard let d = d as? NSObject else { return false }
        return ["webView:didReceive:completionHandler:", "webView:respondTo:completionHandler:"].contains { d.responds(to: Selector($0)) }
    }
    static func asks(_ r: inout Reader, _ view: WKWebView?) {
        let question = r.word(), download = WKDownload.of(r.word()), isTrust = r.byte() == 1, host = r.text(), port = Int(r.word()), scheme = r.text()
        var isSaid = false
        func say(_ how: URLSession.AuthChallengeDisposition, _ c: URLCredential?) {
            if isSaid { return }
            isSaid = true
            var n = Note(.decides, 0)
            n.word(question)
            switch how {
            case .cancelAuthenticationChallenge: n.byte(0)
            case .useCredential:
                guard let c, isTrust || c.user != nil else { n.byte(1); break }
                n.byte(4)
                if !isTrust { n.text(c.user!); n.text(c.password ?? ""); n.flag(c.persistence != .none) }
            default: n.byte(1)
            }
            Pages.tell(n)
        }
        func asks(_ space: URLProtectionSpace, _ tries: Int, _ answer: URLResponse?) {
            let c = URLAuthenticationChallenge(protectionSpace: space, proposedCredential: nil, previousFailureCount: tries, failureResponse: answer, error: nil, sender: Sender(say))
            if let download {
                guard let d = download.delegate else { return say(.performDefaultHandling, nil) }
                let owed = Owed<(URLSession.AuthChallengeDisposition, URLCredential?)>("download:didReceiveAuthenticationChallenge:completionHandler:", d) { say($0.0, $0.1) }
                return d.download(download, didReceive: c) { owed.say(($0, $1)) }
            }
            guard let view, let d = view.navigationDelegate else { return say(.performDefaultHandling, nil) }
            let owed = Owed<(URLSession.AuthChallengeDisposition, URLCredential?)>("webView:didReceiveAuthenticationChallenge:completionHandler:", d) { say($0.0, $0.1) }
            d.webView(view, didReceive: c) { owed.say(($0, $1)) }
        }
        guard isTrust else {
            let method = r.flag() ? NSURLAuthenticationMethodHTTPDigest : NSURLAuthenticationMethodHTTPBasic
            let space = URLProtectionSpace(host: host, port: port, protocol: scheme, realm: r.text(), authenticationMethod: method), tries = Int(r.word())
            return asks(space, tries, r.answer().0)
        }
        Task {
            // Who can't be met is no matter of trust: the page finds out by itself.
            guard let space = await Look.at(host, port, (view ?? download?.webView)?.configuration.websiteDataStore.proxyConfigurations ?? []) else { return say(.performDefaultHandling, nil) }
            asks(space, 0, nil)
        }
    }
    /// The old way to answer
    private final class Sender: NSObject, URLAuthenticationChallengeSender {
        private let say: (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
        init(_ s: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { say = s }
        func use(_ credential: URLCredential, for challenge: URLAuthenticationChallenge) { say(.useCredential, credential) }
        func continueWithoutCredential(for challenge: URLAuthenticationChallenge) { say(.useCredential, nil) }
        func cancel(_ challenge: URLAuthenticationChallenge) { say(.cancelAuthenticationChallenge, nil) }
        func performDefaultHandling(for challenge: URLAuthenticationChallenge) { say(.performDefaultHandling, nil) }
        func rejectProtectionSpaceAndContinue(with challenge: URLAuthenticationChallenge) { say(.rejectProtectionSpace, nil) }
    }
    /// Shakes hands with a server to see its certificates, and goes before it has asked for anything.
    private final class Look: NSObject, URLSessionDelegate, @unchecked Sendable {
        private var space: URLProtectionSpace?
        func urlSession(_ s: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler done: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
            space = c.protectionSpace
            done(.cancelAuthenticationChallenge, nil)
        }
        static func at(_ host: String, _ port: Int, _ proxies: [ProxyConfiguration]) async -> URLProtectionSpace? {
            guard let url = URL(string: "https://\(host):\(port)/") else { return nil }
            let look = Look(), how = URLSessionConfiguration.ephemeral
            how.proxyConfigurations = proxies
            let s = URLSession(configuration: how, delegate: look, delegateQueue: .main)
            _ = try? await s.data(from: url)
            s.invalidateAndCancel()
            return look.space
        }
    }
}
