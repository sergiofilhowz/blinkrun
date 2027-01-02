import Network
import Testing
import WebKit

/// What an app's Info.plist says of its web views. No page here is asked for from anywhere: the app gives them itself, under the address that it says.
@MainActor struct BoundTests {
    final class Ears: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var heard: [String] = [], rests: CheckedContinuation<Void, Never>?, how = WKWebpagePreferences.UpgradeToHTTPSPolicy.keepAsRequested
        let web: WKWebView
        init(limits: Bool) {
            let c = WKWebViewConfiguration()
            c.websiteDataStore = .nonPersistent()
            c.limitsNavigationsToAppBoundDomains = limits
            c.userContentController.addUserScript(WKUserScript(source: "document.title = 'ours'", injectionTime: .atDocumentEnd, forMainFrameOnly: true))
            web = WKWebView(frame: CGRect(x: 0, y: 0, width: 320, height: 480), configuration: c)
            super.init()
            web.configuration.userContentController.add(self, name: "told")
            web.navigationDelegate = self
        }
        func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, preferences p: WKWebpagePreferences, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
            heard.append("may \(a.request.url!)")
            p.preferredHTTPSNavigationPolicy = how
            decisionHandler(.allow, p)
        }
        func webView(_ w: WKWebView, didFinish n: WKNavigation!) { heard.append("finishes"); rest() }
        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: any Error) { heard.append("fails \((e as NSError).domain) \((e as NSError).code)"); rest() }
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) { heard.append("told \(m.body)") }
        private func rest() { rests?.resume(); rests = nil }
        /// What is heard of a page with this address
        func shows(_ url: String) async -> [String] {
            heard = []
            await withCheckedContinuation { rests = $0; web.loadSimulatedRequest(URLRequest(url: URL(string: url)!), responseHTML: "<title>theirs</title><script>window.webkit?.messageHandlers?.told?.postMessage('hello')</script>") }
            return heard
        }
        func asks(_ url: String) async -> [String] {
            heard = []
            await withCheckedContinuation { rests = $0; web.load(URLRequest(url: URL(string: url)!)) }
            return heard
        }
        func says(_ s: String) async -> String { do { return "\(try await web.evaluateJavaScript(s) ?? "nothing")" } catch { return "\((error as NSError).domain) \((error as NSError).code)" } }
    }

    /// A view that stays with the app's own domains
    @Test func aViewThatStays() async {
        let e = Ears(limits: true)
        #expect(await e.shows("https://bound.example/a") == ["may https://bound.example/a", "told hello", "finishes"])
        #expect(await e.says("document.title") == "ours")
        #expect(await e.shows("https://www.bound.example/") == ["may https://www.bound.example/", "told hello", "finishes"])
        for other in ["https://elsewhere.example/", "https://unbound.example/", "https://bound.example.org/"] { #expect(await e.shows(other) == ["may \(other)", "fails WKErrorDomain 13"]) }
        // The page that was there is there still.
        #expect(e.web.url?.absoluteString == "https://www.bound.example/")
        #expect(await e.says("location.host") == "www.bound.example")
        // What is no site is the app's own.
        await withCheckedContinuation { e.rests = $0; e.web.loadHTMLString("<p>words", baseURL: nil) }
        #expect(await e.says("document.title") == "ours")
    }

    /// One that goes anywhere has no say there.
    @Test func aViewThatGoesAnywhere() async {
        let e = Ears(limits: false)
        #expect(await e.shows("https://elsewhere.example/") == ["may https://elsewhere.example/", "finishes"])
        // The title comes by itself, behind the end of its page.
        for _ in 0 ..< 400 where e.web.title != "theirs" { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(e.web.title == "theirs")
        #expect(await e.says("document.title") == "WKErrorDomain 14")
        await withCheckedContinuation { e.rests = $0; e.web.loadHTMLString("<p>words", baseURL: nil) }
        #expect(await e.says("document.title") == "ours")
    }

    /// A server on this machine: `/to/<host>` leads there, all else is a page.
    final class Server: @unchecked Sendable {
        private let l: NWListener
        /// Fetches, shows and has in it what the address names
        private static let all = """
            (async () => {
              const at = `http://${location.pathname.slice(5)}/`, got = []
              try { got.push('fetched ' + (await fetch(at + 'part')).status) } catch (e) { got.push(e.name + ' ' + e.message) }
              got.push(await new Promise(k => { const i = new Image(); i.onload = () => k('loads'); i.onerror = () => k('error'); i.src = at + 'picture' }))
              got.push(await new Promise(k => { const f = document.createElement('iframe'); f.onload = () => k('loads'); f.src = at + 'frame'; document.body.append(f); setTimeout(() => k('nothing'), 600) }))
              document.title = got.join(', ')
            })()
            """
        init() throws { let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any); l = try NWListener(using: p) }
        func opens() async -> Int {
            l.newConnectionHandler = { c in c.start(queue: .global()); self.hears(c, Data()) }
            await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: .global()) }
            return Int(l.port!.rawValue)
        }
        func ends() { l.cancel() }
        private func hears(_ c: NWConnection, _ had: Data) {
            guard had.range(of: Data("\r\n\r\n".utf8)) != nil else { return c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { d, _, _, _ in if let d { self.hears(c, had + d) } } }
            let path = String(decoding: had, as: UTF8.self).split(separator: " ")[1], page = "<title>here</title>here<script>\(path.hasPrefix("/all/") ? Self.all : path == "/leaves" ? "setTimeout(() => location.href = 'http://secret.example/by-script', 50)" : "")</script>"
            let head = path.hasPrefix("/to/") ? "302 Found\r\nLocation: http://\(path.dropFirst(4))/\r\nContent-Length: 0" : "200 OK\r\nContent-Type: text/html\r\nAccess-Control-Allow-Origin: *\r\nContent-Length: \(page.count)"
            c.send(content: Data("HTTP/1.1 \(head)\r\nConnection: close\r\n\r\n\(path.hasPrefix("/to/") ? "" : page)".utf8), contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in })
        }
    }
    /// What holds for a page holds for where it is sent on to, for what a script wants and for what is in it.
    @Test func whatAPageAsksForWithoutHTTPS() async throws {
        let s = try Server(), port = await s.opens(), e = Ears(limits: false), barred = "fails NSURLErrorDomain -1022"
        #expect(await e.asks("http://127.0.0.1:\(port)/to/secret.example").last == barred)
        for near in ["127.0.0.1", "localhost"] { #expect(await e.asks("http://\(near):\(port)/one").last == "finishes") }
        #expect(await e.asks("http://0.0.0.0:\(port)/one").last == "fails WebKitErrorDomain 103")
        #expect(e.web.url?.host() == "localhost")
        // The app has no scripts there: the page says in its title what it got.
        for (host, got) in [("127.0.0.1:\(port)", "fetched 200, error, loads"), ("secret.example", "TypeError Load failed, error, nothing"), ("0.0.0.0:\(port)", "TypeError Load failed, error, nothing")] {
            #expect(await e.asks("http://localhost:\(port)/all/\(host)").last == "finishes")
            for _ in 0 ..< 400 where e.web.title?.contains(",") != true { try await Task.sleep(for: .milliseconds(5)) }
            #expect(e.web.title == got, "\(host)")
        }
        #expect(await e.asks("http://localhost:\(port)/leaves").last == "finishes")
        await withCheckedContinuation { e.rests = $0 }
        #expect(e.heard.suffix(2) == ["may http://secret.example/by-script", barred])
        #expect(e.web.url?.path() == "/leaves" && !e.web.isLoading)
        s.ends()
    }

    /// Without HTTPS only those are spoken to that are named. No name here leads anywhere, and there may be no network.
    @Test func whoIsSpokenToWithoutHTTPS() async {
        let e = Ears(limits: false), nowhere = ["fails NSURLErrorDomain -1003", "fails NSURLErrorDomain -1009"], barred = "fails NSURLErrorDomain -1022"
        #expect(await e.asks("http://secret.example/").last == barred)
        #expect(nowhere.contains(await e.asks("http://plain.example/").last!))
        #expect(nowhere.contains(await e.asks("http://www.plain.example/").last!))
        #expect(nowhere.contains(await e.asks("https://secret.example/").last!))
        // A name of its own holds for what is below it only if it says so, and in capitals for nobody. Near are names of one word and addresses of no one's.
        for h in ["narrow.example", "word", "printer.local", "10.255.255.1", "[fe80::1]"] { #expect(nowhere.contains(await e.asks("http://\(h)/").last!), "\(h)") }
        for h in ["below.narrow.example", "large.example", "a.localhost", "1.2.3.4", "100.64.0.1", "[2001:db8::1]"] { #expect(await e.asks("http://\(h)/").last == barred, "\(h)") }
        // With HTTPS tried first, and without it after that, if the app wants it so.
        e.how = .automaticFallbackToHTTP
        #expect(await e.asks("http://secret.example/") == ["may http://secret.example/", barred])
        #expect(nowhere.contains(await e.asks("http://plain.example/").last!))
        e.how = .errorOnFailure
        #expect(await e.asks("http://plain.example/").last == "fails WebKitErrorDomain 305")
    }
}
