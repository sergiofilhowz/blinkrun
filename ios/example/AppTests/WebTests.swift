import Testing
import UIKit
import WebKit

/// Pages in a web view: what is loaded, whom it tells, and what its scripts and the app say to each other.
@MainActor struct WebTests {
    final class Ears: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, WKURLSchemeHandler {
        var heard: [String] = [], pages: [String: String] = [:], refuses = "", rests: CheckedContinuation<Void, Never>?
        lazy var web: WKWebView = {
            let c = WKWebViewConfiguration()
            c.websiteDataStore = .nonPersistent()
            c.setURLSchemeHandler(self, forURLScheme: "app")
            c.userContentController.add(self, name: "told")
            let w = WKWebView(frame: CGRect(x: 0, y: 0, width: 320, height: 480), configuration: c)
            w.navigationDelegate = self
            w.uiDelegate = self
            return w
        }()
        func rest() { rests?.resume(); rests = nil }
        func show(_ html: String, base: String? = nil) async { await withCheckedContinuation { rests = $0; web.loadHTMLString(html, baseURL: base.flatMap { URL(string: $0) }) } }
        func open(_ url: String) async { await withCheckedContinuation { rests = $0; web.load(URLRequest(url: URL(string: url)!)) } }
        func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
            let url = a.request.url!.absoluteString
            heard.append("may \(url) \(a.navigationType.rawValue)")
            decisionHandler(url == refuses ? .cancel : .allow)
            if url == refuses { rest() }
        }
        func webView(_ w: WKWebView, didStartProvisionalNavigation n: WKNavigation!) { heard.append("starts \(w.url!.absoluteString) \(w.isLoading)") }
        func webView(_ w: WKWebView, didCommit n: WKNavigation!) { heard.append("commits") }
        func webView(_ w: WKWebView, didFinish n: WKNavigation!) { heard.append("finishes \(w.title!) \(w.isLoading)"); rest() }
        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: any Error) { heard.append("fails \((e as NSError).domain) \((e as NSError).code)"); rest() }
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) { heard.append("\(m.name) \(m.body)") }
        func webView(_ w: WKWebView, start t: any WKURLSchemeTask) {
            let url = t.request.url!
            guard let page = pages[url.path] else { return t.didFailWithError(NSError(domain: "Mine", code: 7)) }
            t.didReceive(URLResponse(url: url, mimeType: "text/html", expectedContentLength: -1, textEncodingName: "utf-8"))
            t.didReceive(Data(page.utf8))
            t.didFinish()
        }
        func webView(_ w: WKWebView, stop t: any WKURLSchemeTask) {}
        func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor (Bool) -> Void) { heard.append("asks \(m)"); completionHandler(true) }
    }

    @Test func aPageOfWords() async throws {
        let e = Ears()
        #expect(e.web.url == nil && !e.web.isLoading)
        await e.show("<title>Words</title><p id=p>in it</p>")
        #expect(e.heard == ["may about:blank -1", "starts about:blank true", "commits", "finishes Words false"])
        #expect(e.web.url?.absoluteString == "about:blank")
        #expect(try await e.web.evaluateJavaScript("document.getElementById('p').textContent") as? String == "in it")
    }

    @Test func valuesOfScripts() async throws {
        let e = Ears()
        await e.show("<p>")
        #expect(try await e.web.evaluateJavaScript("[1, 'two', null, {three: true}]") as? NSArray == [1, "two", NSNull(), ["three": true]])
        #expect(try await e.web.evaluateJavaScript("undefined") == nil)
        #expect(try await e.web.evaluateJavaScript("new Date(1500)") as? Date == Date(timeIntervalSince1970: 1.5))
        #expect(try await e.web.callAsyncJavaScript("return a + await new Promise(r => setTimeout(() => r(b.c), 5))", arguments: ["a": 1, "b": ["c": 2]], contentWorld: .page) as? Int == 3)
        await #expect { try await e.web.evaluateJavaScript("nothing.there") } throws: {
            ($0 as? WKError)?.code == .javaScriptExceptionOccurred && ($0 as NSError).userInfo["WKJavaScriptExceptionMessage"] as? String == "ReferenceError: Can't find variable: nothing"
        }
        await #expect { try await e.web.evaluateJavaScript("document") } throws: { ($0 as? WKError)?.code == .javaScriptResultTypeIsUnsupported }
    }

    @Test func messagesAndQuestions() async throws {
        let e = Ears()
        e.web.configuration.userContentController.addUserScript(WKUserScript(source: "webkit.messageHandlers.told.postMessage('first')", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        await e.show("<script>webkit.messageHandlers.told.postMessage(confirm('sure?') ? 'yes' : 'no')</script>")
        #expect(e.heard.filter { !$0.hasPrefix("may") } == ["starts about:blank true", "commits", "told first", "asks sure?", "told yes", "finishes  false"])
    }

    @Test func pagesOfTheApp() async throws {
        let e = Ears()
        e.pages = ["/one": "<title>One</title><a href=two>two</a>", "/two": "<title>Two</title>"]
        await e.open("app://here/one")
        await withCheckedContinuation { e.rests = $0; e.web.evaluateJavaScript("document.links[0].click()") }
        #expect(e.web.canGoBack && !e.web.canGoForward && e.web.title == "Two")
        #expect(e.web.backForwardList.backList.map(\.url.absoluteString) == ["app://here/one"] && e.web.backForwardList.currentItem?.title == "Two")
        await withCheckedContinuation { e.rests = $0; #expect(e.web.goBack() != nil) }
        #expect(e.heard == ["may app://here/one -1", "starts app://here/one true", "commits", "finishes One false", "may app://here/two 0", "starts app://here/two true", "commits", "finishes Two false", "may app://here/one 2", "starts app://here/one true", "commits", "finishes One false"])
        #expect(e.web.canGoForward && e.web.backForwardList.forwardItem?.title == "Two")
        e.heard = []
        await e.open("app://here/three")
        e.refuses = "app://here/two"
        await e.open("app://here/two")
        #expect(e.heard == ["may app://here/three -1", "starts app://here/three true", "fails Mine 7", "may app://here/two -1"])
        #expect(e.web.url?.absoluteString == "app://here/one" && !e.web.isLoading)
    }
}
