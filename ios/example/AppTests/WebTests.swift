import AuthenticationServices
import PDFKit
import SafariServices
import Testing
import SwiftUI
import UIKit
import WebKit
import Network

/// Pages in a web view: what is loaded, whom it tells, and what its scripts and the app say to each other.
@MainActor struct WebTests {
    final class Ears: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, WKURLSchemeHandler {
        var heard: [String] = [], pages: [String: String] = [:], refuses = "", rests: CheckedContinuation<Void, Never>?
        lazy var web: WKWebView = {
            let c = WKWebViewConfiguration()
            c.websiteDataStore = .nonPersistent()
            c.setURLSchemeHandler(self, forURLScheme: "app")
            c.userContentController.add(self, name: "told")
            also(c, self)
            let w = WKWebView(frame: CGRect(x: 0, y: 0, width: 320, height: 480), configuration: c)
            w.navigationDelegate = self
            w.uiDelegate = self
            return w
        }()
        let also: (WKWebViewConfiguration, Ears) -> Void
        init(also: @escaping (WKWebViewConfiguration, Ears) -> Void = { _, _ in }) { self.also = also }
        func goes(_ way: (WKWebView) -> Void) async { await withCheckedContinuation { rests = $0; way(web) } }
        func rest() { rests?.resume(); rests = nil }
        /// The title comes by itself, after the end of a page that was there at once.
        func isCalled(_ title: String) async -> Bool {
            for _ in 0 ..< 400 where web.title != title { try? await Task.sleep(for: .milliseconds(5)) }
            return web.title == title
        }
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
        func webView(_ w: WKWebView, didFinish n: WKNavigation!) { heard.append("finishes \(w.isLoading)"); rest() }
        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: any Error) { heard.append("fails \((e as NSError).domain) \((e as NSError).code)"); rest() }
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) { heard.append("\(m.name) \(m.body)") }
        func webView(_ w: WKWebView, start t: any WKURLSchemeTask) {
            let url = t.request.url!
            guard let page = pages[url.path] else { return t.didFailWithError(NSError(domain: "Mine", code: 7)) }
            t.didReceive(URLResponse(url: url, mimeType: kind, expectedContentLength: kind == "text/html" ? -1 : page.utf8.count, textEncodingName: "utf-8"))
            t.didReceive(Data(page.utf8))
            t.didFinish()
        }
        /// What its pages are
        var kind = "text/html"
        func webView(_ w: WKWebView, stop t: any WKURLSchemeTask) {}
        var opens = false, windows: [WKWebView] = []
        func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            heard.append("window \(a.navigationType.rawValue) \(a.targetFrame == nil) \(windowFeatures.width ?? 0)")
            guard opens else { return nil }
            let w = WKWebView(frame: CGRect(x: 0, y: 0, width: 200, height: 200), configuration: c)
            w.navigationDelegate = self
            w.uiDelegate = self
            windows.append(w)
            return w
        }
        func webViewDidClose(_ w: WKWebView) { heard.append("closes \(w.title!)"); rest() }
        func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor (Bool) -> Void) { heard.append("asks \(m)"); completionHandler(true) }
    }

    /// A page and its app have one clock, also while neither has anything to do.
    @Test func whatAPageWaitsFor() async {
        let ears = Ears(), began = Date()
        await ears.show("<script>const told = webkit.messageHandlers.told; for (const s of [1000, 3000]) setTimeout(() => told.postMessage(`page ${s}`), s); </script>")
        ears.heard = []
        for s in [0.5, 2, 4] { try? await Task.sleep(for: .seconds(began.addingTimeInterval(s).timeIntervalSinceNow)); ears.heard.append("app \(s)") }
        #expect(ears.heard == ["app 0.5", "told page 1000", "app 2.0", "told page 3000", "app 4.0"])
        let now = try? await ears.web.evaluateJavaScript("Date.now()") as? Double
        #expect(abs((now ?? 0) / 1000 - Date().timeIntervalSince1970) < 0.5)
    }
    @Test func aPageOfWords() async throws {
        let e = Ears()
        #expect(e.web.url == nil && !e.web.isLoading)
        await e.show("<title>Words</title><p id=p>in it</p>")
        #expect(e.heard == ["may about:blank -1", "starts about:blank true", "commits", "finishes false"])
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
        #expect(e.heard.filter { !$0.hasPrefix("may") } == ["starts about:blank true", "commits", "told first", "asks sure?", "told yes", "finishes false"])
    }

    @Test func pagesOfTheApp() async throws {
        let e = Ears()
        e.pages = ["/one": "<title>One</title><a href=two>two</a>", "/two": "<title>Two</title>"]
        await e.open("app://here/one")
        await withCheckedContinuation { e.rests = $0; e.web.evaluateJavaScript("document.links[0].click()") }
        #expect(await e.isCalled("Two") && e.web.canGoBack && !e.web.canGoForward)
        #expect(e.web.backForwardList.backList.map(\.url.absoluteString) == ["app://here/one"] && e.web.backForwardList.currentItem?.title == "Two")
        await withCheckedContinuation { e.rests = $0; #expect(e.web.goBack() != nil) }
        #expect(e.heard == ["may app://here/one -1", "starts app://here/one true", "commits", "finishes false", "may app://here/two 0", "starts app://here/two true", "commits", "finishes false", "may app://here/one 2", "starts app://here/one true", "commits", "finishes false"])
        #expect(await e.isCalled("One") && e.web.canGoForward && e.web.backForwardList.forwardItem?.title == "Two")
        e.heard = []
        await e.open("app://here/three")
        e.refuses = "app://here/two"
        await e.open("app://here/two")
        #expect(e.heard == ["may app://here/three -1", "starts app://here/three true", "fails Mine 7", "may app://here/two -1"])
        #expect(e.web.url?.absoluteString == "app://here/one" && !e.web.isLoading)
    }

    /// A scheme of the app's has places like any other, as apps made of web pages need.
    @Test func originsOfTheAppsSchemes() async throws {
        let e = Ears()
        e.pages = ["/": "<title>Home</title>", "/data": "42"]
        await e.open("app://here/")
        func say(_ s: String) async -> String { do { return String(describing: try await e.web.callAsyncJavaScript(s, contentWorld: .page) ?? "nil") } catch { return (error as NSError).userInfo["WKJavaScriptExceptionMessage"] as? String ?? "\(error)" } }
        #expect(await say("return [location.origin, self.origin, isSecureContext, new URL('app://there:8/x').origin].join()") == "app://here,app://here,true,app://there:8")
        #expect(await say("return (await fetch('data')).text()") == "42")
        #expect(await say("localStorage.setItem('a', 'b'); return localStorage.a") == "b")
        #expect(await say("document.cookie = 'a=b'; return document.cookie") == "")
        #expect(await say("return (await fetch('app://there/data')).text()") == "TypeError: Load failed")
    }

    @Test func framesOfAPage() async throws {
        let e = Ears()
        e.pages = ["/outer": "<title>Outer</title><iframe name=inner src='app://other/inner'></iframe><iframe srcdoc='<p>hi'></iframe><iframe></iframe><a target=inner href='app://other/second'>in</a>",
                   "/inner": "<script>webkit.messageHandlers.told.postMessage('from ' + location.href)</script>", "/second": "second"]
        await e.open("app://here/outer")
        #expect(e.heard.filter { $0.hasPrefix("may") || $0.hasPrefix("told") } == ["may app://here/outer -1", "may app://other/inner -1", "may about:srcdoc -1", "may about:blank -1", "told from app://other/inner"])
        #expect(e.heard.last == "finishes false")
        e.heard = []
        #expect(try await e.web.evaluateJavaScript("document.links[0].click(); frames.length") as? Int == 3)
        try await Task.sleep(for: .milliseconds(100))
        #expect(e.heard == ["may app://other/second 0"])
    }

    @Test func whatPagesLeaveBehind() async throws {
        let e = Ears(), store = e.web.configuration.websiteDataStore
        let given = HTTPCookie(properties: [.name: "given", .value: "1", .domain: "www.example.com", .path: "/"])!
        // Before there is a page, and with one.
        await store.httpCookieStore.setCookie(given)
        #expect(await store.httpCookieStore.allCookies().map(\.name) == ["given"])
        await e.show("<script>document.cookie = 'mine=2; path=/; max-age=1000'; localStorage.a = 'b'; webkit.messageHandlers.told.postMessage(document.cookie)</script>", base: "https://www.example.com/")
        #expect(e.heard.last { $0.hasPrefix("told") } == "told given=1; mine=2")
        let all = await store.httpCookieStore.allCookies().sorted { $0.name < $1.name }
        #expect(all.map(\.name) == ["given", "mine"] && all.map(\.isSessionOnly) == [true, false] && all[1].domain == "www.example.com")
        let kinds = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await store.dataRecords(ofTypes: kinds)
        #expect(records.map(\.displayName) == ["example.com"] && records.first?.dataTypes == [WKWebsiteDataTypeCookies, WKWebsiteDataTypeLocalStorage])
        await store.httpCookieStore.deleteCookie(all[0])
        #expect(try await e.web.evaluateJavaScript("document.cookie") as? String == "mine=2")
        await store.removeData(ofTypes: kinds, modifiedSince: .distantPast)
        #expect(await store.dataRecords(ofTypes: kinds).isEmpty)
        #expect(try await e.web.evaluateJavaScript("document.cookie + localStorage.length") as? String == "0")
    }

    @Test func picturesAndWords() async throws {
        let e = Ears()
        await e.show("<meta name=viewport content='width=device-width'><body style='margin:0;background:#00f'><div style='background:#f00;height:100px'></div><p style='margin-top:2000px'>far away</p>")
        let c = WKSnapshotConfiguration()
        c.rect = CGRect(x: 0, y: 90, width: 20, height: 20)
        let i = try await e.web.takeSnapshot(configuration: c)
        #expect(i.size == CGSize(width: 20, height: 20))
        func colour(_ x: Int, _ y: Int, of i: UIImage) -> [UInt8] {
            var dot: [UInt8] = [0, 0, 0, 0]
            let d = CGContext(data: &dot, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            d.draw(i.cgImage!.cropping(to: CGRect(x: x, y: y, width: 1, height: 1))!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return dot
        }
        #expect(colour(2, 2, of: i) == [255, 0, 0, 255] && colour(2, i.cgImage!.height - 2, of: i) == [0, 0, 255, 255])
        #expect(try await e.web.find("FAR away").matchFound)
        #expect(try await e.web.evaluateJavaScript("getSelection() + ''") as? String == "far away")
        #expect(e.web.scrollView.contentOffset.y > 1000)
        #expect(!(try await e.web.find("nowhere").matchFound))
        // A picture that is made of shapes, over a ground with a gradient.
        await e.show("<meta name=viewport content='width=device-width'><body style='margin:0;background:linear-gradient(#00f,#00f)'><img style='display:block' src=\"data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40'><rect width='40' height='40' fill='lime'/></svg>\">")
        c.rect = CGRect(x: 0, y: 30, width: 20, height: 20)
        let shapes = try await e.web.takeSnapshot(configuration: c)
        #expect(colour(2, 2, of: shapes) == [0, 255, 0, 255] && colour(2, shapes.cgImage!.height - 2, of: shapes) == [0, 0, 255, 255])
    }

    /// A page that says that it goes on under the phone's bars and corners is as large as the view, and hears how much they take.
    @Test func whatBarsAndCornersTake() async throws {
        let e = Ears(), host = UIViewController(), w = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        host.additionalSafeAreaInsets = UIEdgeInsets(top: 11, left: 0, bottom: 5, right: 0)
        w.rootViewController = host
        w.isHidden = false
        host.view.addSubview(e.web)
        e.web.frame = host.view.bounds
        host.view.layoutIfNeeded()
        let taken = e.web.safeAreaInsets, all = e.web.bounds.height
        #expect(taken.top >= 11 && taken.bottom >= 5)
        let heard = "[innerHeight, parseFloat(getComputedStyle(p).paddingTop), parseFloat(getComputedStyle(p).paddingBottom), document.getElementById('end').getBoundingClientRect().bottom]"
        func page(_ more: String) -> String { "<meta name=viewport content='width=device-width\(more)'><body style='margin: 0'><p id=p style='margin: 0; padding: env(safe-area-inset-top) 0 env(safe-area-inset-bottom, 3px)'>words<b id=end style='position: fixed; bottom: 0'>end" }
        await e.show(page(""))
        #expect(try await e.web.evaluateJavaScript(heard) as? [CGFloat] == [all - taken.top - taken.bottom, 0, 0, all - taken.top - taken.bottom])
        #expect(e.web.scrollView.contentOffset.y == -taken.top)
        await e.show(page(", viewport-fit=cover"))
        for _ in 0 ..< 400 where e.web.scrollView.contentOffset.y != 0 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(e.web.scrollView.contentOffset.y == 0 && e.web.scrollView.adjustedContentInset == .zero)
        #expect(try await e.web.evaluateJavaScript(heard) as? [CGFloat] == [all, taken.top, taken.bottom, all])
        // Another one that does has it from the start, and the next one doesn't say so.
        await e.show(page(", viewport-fit=cover"))
        #expect(try await e.web.evaluateJavaScript(heard) as? [CGFloat] == [all, taken.top, taken.bottom, all])
        await e.show(page(""))
        for _ in 0 ..< 400 where e.web.scrollView.contentOffset.y == 0 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(try await e.web.evaluateJavaScript(heard) as? [CGFloat] == [all - taken.top - taken.bottom, 0, 0, all - taken.top - taken.bottom])
        // The first page of a view, and one under the app's own bars, begin at their top too.
        for (more, top) in [(", viewport-fit=cover", CGFloat(0)), ("", 120)] {
            let first = Ears()
            host.view.addSubview(first.web)
            first.web.frame = host.view.bounds
            if top != 0 { first.web.obscuredContentInsets.top = top }
            host.view.layoutIfNeeded()
            await first.show(page(more))
            for _ in 0 ..< 400 where first.web.scrollView.contentOffset.y != -top { try await Task.sleep(for: .milliseconds(5)) }
            #expect(first.web.scrollView.contentOffset.y == -top)
            #expect(try await first.web.evaluateJavaScript("scrollY") as? CGFloat == 0)
        }
        w.isHidden = true
    }

    /// An app may want to see a page only when all of it is there, or nothing of what it asks for.
    @Test func aPageThatIsWholeAndOneThatIsAlone() async throws {
        final class Slow: NSObject, WKURLSchemeHandler {
            var asked: [String] = [], late: (any WKURLSchemeTask)?
            func webView(_ w: WKWebView, start t: any WKURLSchemeTask) {
                asked.append(t.request.url!.lastPathComponent)
                if asked.last == "late.css" { late = t } else { ends(t, "text/javascript", "window.other = 1") }
            }
            func ends(_ t: any WKURLSchemeTask, _ kind: String, _ s: String) { t.didReceive(URLResponse(url: t.request.url!, mimeType: kind, expectedContentLength: -1, textEncodingName: "utf-8")); t.didReceive(Data(s.utf8)); t.didFinish() }
            func webView(_ w: WKWebView, stop t: any WKURLSchemeTask) {}
        }
        let host = UIViewController(), w = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        w.rootViewController = host
        w.makeKeyAndVisible()
        func isRed() -> Bool {
            let one = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in w.drawHierarchy(in: CGRect(x: -100, y: -300, width: w.bounds.width, height: w.bounds.height), afterScreenUpdates: true) }
            let c = one.cgImage!, d = c.dataProvider!.data! as Data
            return c.bitsPerPixel == 32 && d.prefix(3).contains { $0 > 200 } && d.prefix(3).contains { $0 < 50 }
        }
        let page = "<body style='background: #f00'><script src='other.js'></script><p>Words</p><img src='picture.png'><script>const l = document.createElement('link'); l.rel = 'stylesheet'; l.href = 'late.css'; document.body.append(l)</script>"
        for whole in [false, true] {
            let slow = Slow(), e = Ears { c, _ in c.suppressesIncrementalRendering = whole; c.setURLSchemeHandler(slow, forURLScheme: "slow") }
            e.web.frame = host.view.bounds
            host.view.addSubview(e.web)
            e.web.loadHTMLString(page, baseURL: URL(string: "slow://site/"))
            for _ in 0 ..< 400 where slow.late == nil { try await Task.sleep(for: .milliseconds(5)) }
            for _ in 0 ..< (whole ? 20 : 200) where !isRed() { try await Task.sleep(for: .milliseconds(10)) }
            #expect(isRed() == !whole && e.web.isLoading)
            slow.ends(try #require(slow.late), "text/css", "p { color: blue }")
            for _ in 0 ..< 200 where !isRed() || e.web.isLoading { try await Task.sleep(for: .milliseconds(10)) }
            #expect(isRed() && !e.web.isLoading && slow.asked.sorted() == ["late.css", "other.js", "picture.png"])
            e.web.removeFromSuperview()
        }

        let slow = Slow()
        struct Mine: URLSchemeHandler {
            let slow: Slow
            func reply(for r: URLRequest) -> some AsyncSequence<URLSchemeTaskResult, any Error> { AsyncThrowingStream { c in MainActor.assumeIsolated { slow.asked.append(r.url!.lastPathComponent) }; c.finish(throwing: URLError(.badURL)) } }
        }
        var c = WebPage.Configuration()
        c.loadsSubresources = false
        c.urlSchemeHandlers[URLScheme("slow")!] = Mine(slow: slow)
        let alone = WebPage(configuration: c)
        for try await _ in alone.load(html: page + "<iframe src='inner.html'></iframe>", baseURL: URL(string: "slow://site/")!) {}
        #expect(try await alone.callJavaScript("return [typeof other, document.querySelector('link').href, document.images[0].naturalWidth]") as? [AnyHashable] == ["undefined", "slow://site/late.css", 0])
        #expect(slow.asked.isEmpty)
    }

    /// The phone's own bar finds words in a page, in its frames too, and goes from one to the next.
    @Test func wordsThatTheBarFinds() async throws {
        let e = Ears(), host = UIViewController(), w = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        w.rootViewController = host
        w.makeKeyAndVisible()
        host.view.addSubview(e.web)
        e.web.frame = host.view.bounds
        #expect(e.web.findInteraction == nil)
        e.web.isFindInteractionEnabled = true
        let i = try #require(e.web.findInteraction)
        await e.show("<meta name=viewport content='width=device-width'><p>One one</p><p style='margin-top: 2000px'>alone</p><iframe srcdoc='<p>one more'></iframe>")
        i.presentFindNavigator(showingReplace: true)
        #expect(i.isFindNavigatorVisible)
        let s = try #require(i.activeFindSession as? UITextSearchingFindSession)
        #expect(!s.supportsReplacement)
        func finds(_ q: String, _ n: Int) async throws -> Bool {
            s.performSearch(query: q, options: nil)
            for _ in 0 ..< 400 where s.resultCount != n { try await Task.sleep(for: .milliseconds(5)) }
            return s.resultCount == n
        }
        // Who searches by himself is at none of them until he goes on to the first.
        #expect(try await finds("one", 4) && s.highlightedResultIndex == NSNotFound)
        i.findNext()
        #expect(s.highlightedResultIndex == 0)
        #expect(e.web.scrollView.contentOffset.y <= 0)
        i.findNext()
        i.findNext()
        for _ in 0 ..< 400 where e.web.scrollView.contentOffset.y < 1000 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(s.highlightedResultIndex == 2 && e.web.scrollView.contentOffset.y > 1000)
        #expect(try await finds("nowhere", 0) && s.highlightedResultIndex == NSNotFound)
        // Another page ends it.
        #expect(try await finds("more", 1))
        await e.show("<p>one")
        #expect(!i.isFindNavigatorVisible && s.resultCount == 0)
        e.web.isFindInteractionEnabled = false
        #expect(e.web.findInteraction == nil)
        w.isHidden = true
    }

    /// The app's own bars: the page's window is what they leave, and the scroll view stays as the app has it.
    @Test func barsOfTheApp() async throws {
        let e = Ears()
        e.web.scrollView.contentInset = UIEdgeInsets(top: 50, left: 0, bottom: 30, right: 0)
        e.web.obscuredContentInsets = UIEdgeInsets(top: 50, left: 0, bottom: 30, right: 0)
        await e.show("<meta name=viewport content='width=device-width'><body style='margin: 0; height: 2000px'><b id=end style='position: fixed; bottom: 0'>end")
        let heard = "[innerHeight, scrollY, document.getElementById('end').getBoundingClientRect().bottom]"
        #expect(try await e.web.evaluateJavaScript(heard) as? [CGFloat] == [400, 0, 400])
        #expect(e.web.scrollView.contentOffset.y == -50 && e.web.scrollView.contentInset.top == 50)
        _ = try await e.web.evaluateJavaScript("scrollTo(0, 300)")
        for _ in 0 ..< 400 where e.web.scrollView.contentOffset.y != 250 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(e.web.scrollView.contentOffset.y == 250)
        // A bar that goes away as one scrolls
        e.web.obscuredContentInsets = UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0)
        #expect(try await e.web.evaluateJavaScript(heard) as? [CGFloat] == [460, 270, 460])
    }

    /// As on a Mac: what it is told of who asks, and how wide it is.
    @Test func aPageAsOnAMac() async throws {
        let e = Ears()
        let heard = "[navigator.userAgent, navigator.platform, String(innerWidth)]", page = "<meta name=viewport content='width=device-width'><p>words"
        await e.show(page)
        let phone = try #require(try await e.web.evaluateJavaScript(heard) as? [String])
        #expect(phone[0].hasPrefix("Mozilla/5.0 (iPhone; CPU iPhone OS") && phone[0].hasSuffix(" Mobile/15E148") && Array(phone[1...]) == ["iPhone", "320"])
        e.web.configuration.defaultWebpagePreferences.preferredContentMode = .desktop
        let n = e.web.loadHTMLString(page, baseURL: nil)
        await withCheckedContinuation { e.rests = $0 }
        #expect(n?.effectiveContentMode == .desktop)
        #expect(try await e.web.evaluateJavaScript(heard) as? [String] == ["Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko)", "MacIntel", "980"])
        e.web.configuration.defaultWebpagePreferences.preferredContentMode = .recommended
        await e.show(page)
        #expect(try await e.web.evaluateJavaScript(heard) as? [String] == phone)
    }

    /// Variables of an app's scripts are out of the page's sight, and the other way round; the document is the same for both.
    @Test func worldsOfScripts() async throws {
        let mine = WKContentWorld.world(name: "mine")
        let e = Ears(also: { c, e in
            c.userContentController.addUserScript(WKUserScript(source: "var fromMine = 1; webkit.messageHandlers.mine.postMessage(typeof fromPage + ' ' + (window === globalThis && document.defaultView === window))", injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: mine))
            c.userContentController.add(e, contentWorld: mine, name: "mine")
        })
        await e.show("<body onclick='clicked = typeof fromMine'><script>var fromPage = 1; addEventListener('ping', () => { heard = typeof fromMine })</script>")
        #expect(e.heard.last { $0.hasPrefix("mine") } == "mine undefined true")
        #expect(try await e.web.evaluateJavaScript("typeof fromMine + typeof webkit.messageHandlers.mine") as? String == "undefinedundefined")
        #expect(try await e.web.callAsyncJavaScript("dispatchEvent(new Event('ping')); document.body.click(); return [typeof fromPage, typeof fromMine, typeof clicked]", arguments: [:], in: nil, contentWorld: mine) as? [String] == ["undefined", "number", "undefined"])
        #expect(try await e.web.evaluateJavaScript("heard + clicked") as? String == "undefinedundefined")
        #expect(try await e.web.evaluateJavaScript("typeof fromPage + typeof fromMine", in: nil, contentWorld: .defaultClient) as? String == "undefinedundefined")
    }

    /// What an app gives as a page is no place to go back to, and the address it was given with is what is loaded again.
    @Test func whatIsNoPlaceOfTheHistory() async throws {
        let e = Ears()
        e.pages = ["/one": "1", "/two": "2", "/three": "3"]
        await e.open("app://site/one")
        await e.open("app://site/two")
        await e.show("<title>given</title>", base: "app://site/given")
        #expect(await e.isCalled("given") && e.web.url?.path() == "/given" && e.web.canGoBack && !e.web.canGoForward)
        #expect(e.web.backForwardList.currentItem?.url.path() == "/two" && e.web.backForwardList.backList.map { $0.url.path() } == ["/one"])
        await e.goes { $0.goBack() }
        #expect(e.web.url?.path() == "/one")
        await e.show("<title>given</title>")
        #expect(!e.web.canGoBack)
        await e.goes { $0.reload() }
        #expect(e.web.url?.absoluteString == "about:blank" && e.web.title == "")
        await e.open("app://site/three")
        #expect(e.web.backForwardList.backList.map { $0.url.path() } == ["/one"])
    }

    struct Mine: URLSchemeHandler {
        func reply(for r: URLRequest) -> AsyncThrowingStream<URLSchemeTaskResult, any Error> {
            AsyncThrowingStream { c in
                guard r.url!.path() == "/one" else { return c.finish(throwing: NSError(domain: "Mine", code: 7)) }
                c.yield(.response(URLResponse(url: r.url!, mimeType: "text/html", expectedContentLength: -1, textEncodingName: "utf-8")))
                c.yield(.data(Data("<title>One</title><meta name=viewport content='width=device-width'><body style='margin:0;height:3000px'>".utf8)))
                c.finish()
            }
        }
    }
    struct Asks: WebPage.NavigationDeciding, WebPage.DialogPresenting {
        func decidePolicy(for a: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences) async -> WKNavigationActionPolicy { a.request.url!.path() == "/no" ? .cancel : .allow }
        func handleJavaScriptConfirm(message: String, initiatedBy f: WebPage.FrameInfo) async -> WebPage.JavaScriptConfirmResult { message == "sure?" && f.isMainFrame ? .ok : .cancel }
    }
    @Test func aPageOfSwiftUI() async throws {
        var c = WebPage.Configuration()
        c.websiteDataStore = .nonPersistent()
        c.urlSchemeHandlers[URLScheme("app")!] = Mine()
        let page = WebPage(configuration: c, navigationDecider: Asks(), dialogPresenter: Asks())
        #expect(page.url == nil && page.title == "" && !page.isLoading && page.backForwardList.currentItem == nil)
        func events(_ n: some AsyncSequence<WebPage.NavigationEvent, any Error>) async -> [String] {
            var all: [String] = []
            do { for try await e in n { all.append("\(e)") } } catch WebPage.NavigationError.failedProvisionalNavigation(let e) { all.append("fails \((e as NSError).domain) \((e as NSError).code)") } catch { all.append("\(error)") }
            return all
        }
        #expect(await events(page.load(URL(string: "app://site/one"))) == ["startedProvisionalNavigation", "committed", "finished"])
        for _ in 0 ..< 400 where page.title != "One" { try await Task.sleep(for: .milliseconds(5)) }
        #expect(page.title == "One" && page.url?.path() == "/one" && page.estimatedProgress == 1 && page.backForwardList.currentItem?.title == "One")
        #expect(await events(page.load(URL(string: "app://site/two"))) == ["startedProvisionalNavigation", "fails Mine 7"])
        #expect(await events(page.load(nil as URL?)) == ["invalidURL"])
        #expect(try await page.callJavaScript("return [a, confirm('sure?'), confirm('really?')]", arguments: ["a": 2]) as? [Int] == [2, 1, 0])

        // In a view, which scrolls it where the app says and tells where it is.
        let window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene), heights = Heights()
        window.rootViewController = UIHostingController(rootView: WebView(page).ignoresSafeArea().webViewScrollPosition(.constant(ScrollPosition(y: 700))).webViewOnScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y }) { _, y in heights.all.append(y) })
        window.isHidden = false
        var at = 0
        for _ in 0 ..< 100 where at < 600 { try await Task.sleep(for: .milliseconds(10)); at = try await page.callJavaScript("return Math.round(scrollY)") as! Int }
        #expect(at >= 600 && at <= 700 + 62)
        #expect(try await page.callJavaScript("scrollTo(0, 900); return innerWidth") as? Int == Int(window.bounds.width))
        for _ in 0 ..< 100 where (heights.all.last ?? 0) < 800 { try await Task.sleep(for: .milliseconds(10)) }
        #expect((heights.all.last ?? 0) >= 800)
    }
    final class Heights { var all: [CGFloat] = [] }

    /// A page's letters of the system are those of the app, and it finds no font that an iPhone hasn't.
    /// A script has the window that the app gives it at once, and each page reaches into the other.
    @Test func rulesOfWhatPagesLoad() async throws {
        let store = WKContentRuleListStore(url: FileManager.default.temporaryDirectory.appending(path: "rules"))!, e = Ears()
        func rules(_ all: String...) async -> String {
            do {
                let l = try await store.compileContentRuleList(forIdentifier: "one/two", encodedContentRuleList: "[" + all.joined(separator: ",") + "]")!
                e.web.configuration.userContentController.removeAllContentRuleLists()
                e.web.configuration.userContentController.add(l)
                return l.identifier
            } catch { return (error as NSError).userInfo[NSHelpAnchorErrorKey] as? String ?? "\(error)" }
        }
        func rule(_ filter: String, _ more: String = "", does: String = "block", _ selector: String = "") -> String { "{\"trigger\":{\"url-filter\":\"\(filter)\"\(more)},\"action\":{\"type\":\"\(does)\"\(selector)}}" }
        // Which of these the page gets
        let all = ["/a.js", "/b/x.js", "/B.JS", "/aab", "/c?d=1", "/"]
        for u in all { e.pages[String(u.prefix { $0 != "?" })] = "<p class=ad>Words<p id=b>More" }
        func gets() async throws -> String { try await e.web.callAsyncJavaScript("let out = []; for (const u of all) { try { await fetch(u); out.push(u) } catch { out.push('-') } } return out.join(' ')", arguments: ["all": all], contentWorld: .page) as! String }
        await e.open("app://here/")
        #expect(try await gets() == "/a.js /b/x.js /B.JS /aab /c?d=1 /")
        #expect(await rules(rule("\\\\.js$")) == "one/two")
        #expect(try await gets() == "- - - /aab /c?d=1 /")
        _ = await rules(rule("\\\\.js$", ",\"url-filter-is-case-sensitive\":true"), rule("^app://[a-z]+/a(ab)?$"), rule("\\\\?d=[0-9]*"))
        #expect(try await gets() == "- - /B.JS - - /")
        _ = await rules(rule(".*"), rule("/b", does: "ignore-previous-rules"), rule("/(b/)?x"))
        #expect(try await gets() == "- - /B.JS - - -")
        _ = await rules(rule(".*", ",\"if-domain\":[\"there\"]"), rule("aab", ",\"unless-domain\":[\"*here\"]"), rule("/c", ",\"resource-type\":[\"image\",\"script\"]"), rule("B", ",\"load-type\":[\"third-party\"]"))
        #expect(try await gets() == "/a.js /b/x.js /B.JS /aab /c?d=1 /")
        // What is hidden stays there.
        _ = await rules(rule(".*", ",\"resource-type\":[\"document\"]", does: "css-display-none", ",\"selector\":\".ad\""))
        await e.open("app://here/")
        #expect(try await e.web.evaluateJavaScript("document.querySelector('.ad').offsetHeight + ' ' + (b.offsetHeight > 0)") as? String == "0 true")
        e.heard = []
        _ = await rules(rule("aab", ",\"resource-type\":[\"top-document\"]"))
        await e.open("app://here/aab")
        #expect(e.heard == ["may app://here/aab -1", "starts app://here/aab true", "fails WebKitErrorDomain 104"])
        #expect(await rules(rule("a|b")) == "Rule list compilation failed: Invalid or unsupported regular expression.")
        #expect(await rules(rule("a", does: "nothing")) == "Rule list compilation failed: Invalid action type.")
        #expect(try await store.contentRuleList(forIdentifier: "one/two")?.identifier == "one/two")
        #expect(await store.availableIdentifiers() == ["one/two"])
        try await store.removeContentRuleList(forIdentifier: "one/two")
        #expect(await store.availableIdentifiers() == [])
    }

    @Test func whoThePagesSayTheyAre() async throws {
        let e = Ears { c, _ in c.applicationNameForUserAgent = "Mine/1"; c.preferences.minimumFontSize = 20 }
        func asks(_ s: String) async throws -> String { try await e.web.evaluateJavaScript(s) as? String ?? "nothing" }
        await e.show("<p id=p style='font-size: 9px'>small<b id=b style='font-size: 30px'>large", base: "https://example.com/")
        #expect(try await asks("navigator.userAgent").hasSuffix("Gecko) Mine/1"))
        #expect(try await asks("getComputedStyle(p).fontSize + ' ' + getComputedStyle(b).fontSize") == "20px 30px")
        e.web.customUserAgent = "Nobody"
        #expect(try await asks("navigator.userAgent") == "Nobody")
        e.web.customUserAgent = nil
        #expect(try await asks("navigator.userAgent").hasPrefix("Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X)"))
        #expect(try await asks("document.cookie = 'a=1'; document.cookie") == "a=1")
        await e.web.configuration.websiteDataStore.httpCookieStore.setCookiePolicy(.disallow)
        #expect(try await asks("document.cookie = 'b=2'; document.cookie") == "a=1")
    }

    @Test func windowsOfPages() async throws {
        let e = Ears()
        e.pages = ["/one": "<title>One</title><a id=a target=_blank rel=opener href='app://x/two'>a</a>", "/two": "<title>Two</title><script>opener.said = 'from two'</script>"]
        await e.open("app://x/one")
        e.heard = []
        #expect(try await e.web.evaluateJavaScript("String(window.open('app://x/two', 'x', 'width=100'))") as? String == "null")
        #expect(e.heard == ["window -1 true 100"])
        (e.opens, e.heard) = (true, [])
        #expect(try await e.web.evaluateJavaScript("var w = open('', 'named'); w.document.body.textContent = 'written'; w.document.body.textContent") as? String == "written")
        #expect(e.heard == ["window -1 true 0"])
        let own = try #require(e.windows.first)
        #expect(try await own.evaluateJavaScript("document.body.textContent + name") as? String == "writtennamed")
        e.heard = []
        await e.goes { _ in e.web.evaluateJavaScript("w.location = 'app://x/two'; 0") }
        #expect(e.heard == ["may app://x/two -1", "starts app://x/two true", "commits", "finishes false"])
        #expect(try await e.web.evaluateJavaScript("[said, w.document.title, w.closed].join()") as? String == "from two,Two,false")
        e.heard = []
        await e.goes { _ in e.web.evaluateJavaScript("w.close()") }
        #expect(e.heard == ["closes Two"])
        e.heard = []
        await e.goes { _ in e.web.evaluateJavaScript("a.click()") }
        #expect(e.heard == ["may app://x/two 0", "window 0 true 0", "may app://x/two -1", "starts app://x/two true", "commits", "finishes false"])
        (e.refuses, e.heard) = ("app://x/two", [])
        await e.goes { _ in e.web.evaluateJavaScript("a.click()") }
        #expect(e.heard == ["may app://x/two 0"] && e.windows.count == 2)
    }

    @Test func lettersOfAPage() async throws {
        let e = Ears(), words = "Hamburgefonstiv AVATAR 0123, To you."
        await e.show("<meta name=viewport content='width=device-width'><span id=s style='white-space:nowrap'>\(words)</span>")
        func wide(_ font: String) async throws -> Double { try await e.web.callAsyncJavaScript("s.style.font = font; return s.getBoundingClientRect().width", arguments: ["font": font], contentWorld: .page) as! Double }
        for (size, weight, css) in [(13, UIFont.Weight.regular, 400), (17, .regular, 400), (17, .bold, 700), (28, .regular, 400)] {
            let ours = (words as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: CGFloat(size), weight: weight)]).width
            #expect(abs(try await wide("\(css) \(size)px -apple-system") - ours) < 1, "\(size) \(css)")
        }
        // Those of Times are as wide as in an app, which aren't on every machine.
        for (css, name) in [("", "TimesNewRomanPSMT"), ("bold", "TimesNewRomanPS-BoldMT"), ("italic", "TimesNewRomanPS-ItalicMT"), ("italic bold", "TimesNewRomanPS-BoldItalicMT")] {
            let ours = (words as NSString).size(withAttributes: [.font: UIFont(name: name, size: 20)!]).width
            #expect(abs(try await wide("\(css) 20px serif") - ours) < 2, "\(name)")
        }
        #expect(try await wide("16px Georgia") > wide("16px serif"))
        #expect(try await wide("16px ui-serif") != wide("16px ui-sans-serif"))
        #expect(try await wide("16px nobody") == wide("16px Times"))
        #expect(try await wide("16px Inter, Helvetica") == wide("16px Arial"))
        #expect(try await wide("16px Courier") > wide("16px Helvetica"))
    }

    /// A delegate that has the files itself
    final class Files: NSObject, WKUIDelegate {
        var file: URL?, asked: [String] = []
        func webView(_ w: WKWebView, runOpenPanelWith p: WKOpenPanelParameters, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor ([URL]?) -> Void) {
            asked.append("\(p.allowsMultipleSelection) \(p.allowsDirectories) \(f.isMainFrame)")
            done(file.map { [$0] })
        }
    }
    @Test func filesOfTheApps() async throws {
        let e = Ears(), d = Files()
        e.web.uiDelegate = d
        await e.show("""
            <input type=file id=one><input type=file multiple id=many><script>
            var said = []
            for (const i of [one, many]) for (const k of ['input', 'change', 'cancel']) i.addEventListener(k, () => said.push(i.id + ' ' + k))
            </script>
            """)
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("letter.txt")
        try "Dear all".write(to: u, atomically: true, encoding: .utf8)
        d.file = u
        _ = try await e.web.evaluateJavaScript("one.click()")
        let text = try await e.web.callAsyncJavaScript("while (!one.files.length) await new Promise(r => setTimeout(r, 10)); const f = one.files[0]; return [f.name, f.type, f.size, await f.text(), one.value, said.join()].join(' ')", contentWorld: .page)
        #expect(text as? String == "letter.txt text/plain 8 Dear all C:\\fakepath\\letter.txt one input,one change")
        // None
        d.file = nil
        _ = try await e.web.evaluateJavaScript("said = []; many.click()")
        let none = try await e.web.callAsyncJavaScript("await new Promise(r => setTimeout(r, 100)); return many.files.length + ' ' + said.join()", contentWorld: .page)
        #expect(none as? String == "0 many cancel")
        #expect(d.asked == ["false false true", "true false true"])
    }

    /// Keeps what a page gives away
    final class Saver: NSObject, WKNavigationDelegate, WKDownloadDelegate {
        var heard: [String] = [], rests: CheckedContinuation<Void, Never>?, files: [URL] = [], keeps = true
        func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) { decisionHandler(a.shouldPerformDownload ? .download : .allow) }
        func webView(_ w: WKWebView, decidePolicyFor r: WKNavigationResponse, decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void) { decisionHandler(r.canShowMIMEType ? .allow : .download) }
        func webView(_ w: WKWebView, navigationAction a: WKNavigationAction, didBecome d: WKDownload) { heard.append("action \(d.originalRequest?.url?.scheme ?? "")"); d.delegate = self }
        func webView(_ w: WKWebView, navigationResponse r: WKNavigationResponse, didBecome d: WKDownload) { heard.append("response \(r.response.mimeType ?? "")"); d.delegate = self }
        func webView(_ w: WKWebView, didFinish n: WKNavigation!) { rests?.resume(); rests = nil }
        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: any Error) { heard.append("fails \((e as NSError).code)") }
        func download(_ d: WKDownload, decideDestinationUsing r: URLResponse, suggestedFilename n: String, completionHandler done: @escaping @MainActor (URL?) -> Void) {
            heard.append("to \(n) \(r.expectedContentLength)")
            let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + n)
            files.append(to)
            done(keeps ? to : nil)
            if !keeps { rests?.resume(); rests = nil }
        }
        func downloadDidFinish(_ d: WKDownload) {
            heard.append("finishes \((try? String(contentsOf: files.last!, encoding: .utf8)) ?? "nothing") \(d.progress.completedUnitCount) \(d.progress.isFinished)")
            rests?.resume(); rests = nil
        }
        func download(_ d: WKDownload, didFailWithError e: any Error, resumeData: Data?) { heard.append("fails \((e as NSError).domain) \((e as NSError).code)"); rests?.resume(); rests = nil }
    }
    @Test func filesOutOfPages() async throws {
        let e = Ears(), d = Saver()
        e.web.navigationDelegate = d
        e.pages["/letter.bin"] = "Dear all"
        func waits(_ go: () -> Void) async { await withCheckedContinuation { d.rests = $0; go() } }
        await waits { e.web.loadHTMLString("<a id=a download='my words.txt' href='data:text/plain,words'>a</a><a id=b>b</a><a id=c href='app://x/letter.bin'>c</a><script>b.href = URL.createObjectURL(new Blob(['of a blob'], { type: 'text/plain' })); b.download = 'blob.txt'</script>", baseURL: URL(string: "app://x/")) }
        await waits { e.web.evaluateJavaScript("a.click()") }
        #expect(d.heard == ["action data", "to my words.txt 5", "finishes words 5 true"])
        d.heard = []
        await waits { e.web.evaluateJavaScript("b.click()") }
        #expect(d.heard == ["action blob", "to blob.txt 9", "finishes of a blob 9 true"])
        // An answer that is no page: the way there ends before the file begins.
        d.heard = []
        e.kind = "application/octet-stream"
        await waits { e.web.evaluateJavaScript("c.click()") }
        #expect(d.heard == ["response application/octet-stream", "fails 102", "to letter.bin 8", "finishes Dear all 8 true"])
        // The app's own wish, and what goes wrong
        d.heard = []
        let own = await e.web.startDownload(using: URLRequest(url: URL(string: "app://x/letter.bin")!))
        await waits { own.delegate = d }
        #expect(d.heard == ["to letter.bin 8", "finishes Dear all 8 true"])
        d.heard = []
        let none = await e.web.startDownload(using: URLRequest(url: URL(string: "app://x/none")!))
        await waits { none.delegate = d }
        #expect(d.heard == ["fails Mine 7"])
        // The page stays as it was.
        #expect(try await e.web.evaluateJavaScript("a.textContent") as? String == "a")
    }

    @Test func aPageThatIsLaidOutLarger() async throws {
        let e = Ears(), w = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        w.addSubview(e.web)
        w.isHidden = false
        e.web.pageZoom = 2
        await e.show("<meta name=viewport content='width=device-width'><style>body { margin: 0 }</style><div style='height: 300px; width: 100px; background: red' id=box></div><div style='height: 500px'></div><script>onscroll = () => document.title = scrollY</script>")
        let now = try await e.web.evaluateJavaScript("[innerWidth, innerHeight, devicePixelRatio == screenScale, box.getBoundingClientRect().height].join()".replacingOccurrences(of: "screenScale", with: "\(e.web.traitCollection.displayScale)")) as? String
        #expect(now == "160,240,true,300")
        #expect(e.web.scrollView.contentSize == CGSize(width: 320, height: 1600))
        #expect(e.web.scrollView.zoomScale == 1)
        let p = try await e.web.takeSnapshot(configuration: nil).cgImage!, k = p.width / 320
        func red(_ x: Int, _ y: Int) -> Bool {
            var b: [UInt8] = [0, 0, 0, 0]
            let c = CGContext(data: &b, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(p.cropping(to: CGRect(x: x * k, y: y * k, width: 1, height: 1))!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return b[0] > 200 && b[1] < 50
        }
        #expect(red(190, 470) && !red(210, 470))
        // It is as far down for the page as it is for the finger, in its own px.
        e.web.scrollView.contentOffset.y = 100
        #expect(try await e.web.callAsyncJavaScript("while (scrollY != 50) await new Promise(r => setTimeout(r, 5)); return scrollY", contentWorld: .page) as? Int == 50)
        e.web.pageZoom = 1
        #expect(try await e.web.callAsyncJavaScript("while (innerWidth != 320) await new Promise(r => setTimeout(r, 5)); return innerHeight", contentWorld: .page) as? Int == 480)
    }

    @Test func whatThePageWantsTheBarsToLookLike() async throws {
        let e = Ears()
        var seen: [UIColor?] = []
        let watch = e.web.observe(\.themeColor) { w, _ in MainActor.assumeIsolated { seen.append(w.themeColor) } }
        await e.show("<meta name=theme-color content=red media='(min-width: 5000px)'><meta name=theme-color content='rgb(0 128 0)' id=m><meta name=theme-color content=blue>")
        func has(_ c: UIColor?) async -> Bool { for _ in 0 ..< 400 { if e.web.themeColor == c { return true }; try? await Task.sleep(for: .milliseconds(5)) }; return false }
        #expect(await has(UIColor(red: 0, green: 128 / 255, blue: 0, alpha: 1)))
        _ = try await e.web.evaluateJavaScript("m.content = 'no colour'")
        #expect(await has(UIColor(red: 0, green: 0, blue: 1, alpha: 1)))
        _ = try await e.web.evaluateJavaScript("document.head.textContent = ''")
        #expect(await has(nil))
        #expect(seen.count == 3)
        _ = watch
    }

    /// A bar of progress watches the key: it goes up to 1 with each page.
    @Test func whoWatchesHowFarAPageIs() async throws {
        let e = Ears()
        var seen: [(old: Double?, new: Double?, now: Double)] = []
        let watch = e.web.observe(\.estimatedProgress, options: [.old, .new]) { w, c in MainActor.assumeIsolated { seen.append((c.oldValue, c.newValue, w.estimatedProgress)) } }
        await e.show("<p>one")
        for _ in 0 ..< 400 where e.web.estimatedProgress < 1 { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(seen.last?.new == 1)
        #expect(seen.allSatisfy { $0.new == $0.now && $0.old != nil })
        #expect(zip(seen, seen.dropFirst()).allSatisfy { $0.now <= $1.now }, "it never goes back while one page loads")
        let n = seen.count
        watch.invalidate()
        await e.show("<p>two")
        #expect(seen.count == n, "who has stopped hears nothing")
    }

    /// A delegate that says of each page whether its scripts run
    final class Silent: NSObject, WKNavigationDelegate {
        var quiet = ""
        func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, preferences p: WKWebpagePreferences, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
            p.allowsContentJavaScript = a.request.url?.path != quiet
            decisionHandler(.allow, p)
        }
        var ends: CheckedContinuation<Void, Never>?
        func webView(_ w: WKWebView, didFinish n: WKNavigation!) { ends?.resume(); ends = nil }
    }
    @Test func aPageWhoseScriptsAreOff() async throws {
        let e = Ears(), d = Silent()
        for p in ["/a", "/b"] { e.pages[p] = "<title>as it came</title><noscript>none</noscript><script>document.title = 'changed'</script>" }
        e.web.navigationDelegate = d
        func open(_ u: String) async { await withCheckedContinuation { d.ends = $0; e.web.load(URLRequest(url: URL(string: u)!)) } }
        d.quiet = "/a"
        await open("app://here/a")
        #expect(await e.isCalled("as it came"))
        // The app's own scripts run there all the same.
        #expect(try await e.web.evaluateJavaScript("document.querySelector('noscript').children.length + document.title") as? String == "0as it came")
        await open("app://here/b")
        #expect(await e.isCalled("changed"))
        #expect(e.web.configuration.defaultWebpagePreferences.allowsContentJavaScript)
    }

    /// What an app refuses is often a word for the app: the page that says it goes on.
    @Test func aPageThatSpeaksByItsAddress() async throws {
        let e = Ears()
        e.pages = ["/calls": "<title>before</title><script>location.href = 'mine://ready'; document.title = 'after'</script><p>there<script>document.title += ' the end'</script>"]
        e.refuses = "mine://ready"
        await e.open("app://here/calls")
        #expect(await e.isCalled("after the end") && e.heard.contains("may mine://ready -1") && e.heard.contains("finishes false"))
        #expect(try await e.web.evaluateJavaScript("document.body.innerText") as? String == "there")
        #expect(!e.web.isLoading && e.web.url?.absoluteString == "app://here/calls")

        // Within the page the app is asked as well, before the script goes on.
        e.heard = []
        e.refuses = "app://here/calls#no"
        #expect(try await e.web.evaluateJavaScript("location.hash = 'no'; location.hash = 'yes'; location.hash") as? String == "#yes")
        #expect(e.heard == ["may app://here/calls#no -1", "may app://here/calls#yes -1"] && e.web.canGoBack)
        #expect(try await e.web.evaluateJavaScript("history.replaceState(1, '', 'app://here/elsewhere'); location.pathname") as? String == "/elsewhere")
        #expect(e.web.backForwardList.currentItem?.url.path == "/elsewhere" && e.web.backForwardList.currentItem?.initialURL.fragment == "yes")
    }

    @Test func placesThatTheAppKeeps() async throws {
        let e = Ears(), pages = ["/a": "<title>A</title><div style='height: 3000px'>a", "/b": "<title>B</title>b", "/c": "<title>C</title>c"]
        e.pages = pages
        await e.open("app://here/a")
        _ = try await e.web.evaluateJavaScript("history.replaceState({deep: [1, 'é']}, ''); scrollTo(0, 700)")
        await e.open("app://here/b")
        await e.open("app://here/c")
        await e.goes { $0.goBack() }
        let kept = try #require(e.web.interactionState as? Data), f = Ears()
        f.pages = pages
        await f.goes { w in
            w.interactionState = kept
            #expect(w.url?.absoluteString == "app://here/b" && w.canGoBack && w.canGoForward)
            #expect(w.backForwardList.backItem?.title == "A" && w.backForwardList.forwardItem?.url.path == "/c")
        }
        #expect(f.heard == ["may app://here/b 2", "starts app://here/b true", "commits", "finishes false"])
        let first = f.web.backForwardList.backItem
        await f.goes { $0.goBack() }
        #expect(await f.isCalled("A") && f.web.backForwardList.currentItem === first && !f.web.canGoBack)
        #expect(f.web.backForwardList.forwardList.map(\.title) == ["B", "C"])
        #expect(try await f.web.callAsyncJavaScript("for (let i = 0; i < 200 && scrollY != 700; i++) await new Promise(r => setTimeout(r, 5)); return scrollY + JSON.stringify(history.state)", contentWorld: .page) as? String == "700{\"deep\":[1,\"é\"]}")
        // A view that has shown nothing has been nowhere.
        let none = Ears()
        none.web.interactionState = Ears().web.interactionState
        #expect(none.web.url == nil && none.web.backForwardList.currentItem == nil)
    }

    @Test func aPageThatGoesOnAfterItHasCome() async throws {
        let page = WebPage()
        for try await e in page.load(html: "<title>First</title><meta name=theme-color content=black>", baseURL: URL(string: "about:blank")!) where e == .finished { break }
        _ = try await page.callJavaScript("setTimeout(() => document.title = 'Later', 20)")
        for _ in 0 ..< 400 where page.title != "Later" { try await Task.sleep(for: .milliseconds(5)) }
        #expect(page.title == "Later")
        #expect(page.themeColor != nil)
    }

    @Test func aPageOnPaper() async throws {
        let e = Ears()
        await e.show("<meta name=viewport content='width=device-width'><style>body { margin: 0 }</style><div style='height: 20000px; background: linear-gradient(red 0 50%, blue 50%)'>At the top</div><p>At the end of it</p>")
        let all = try #require(PDFDocument(data: try await e.web.pdf()))
        #expect(all.pageCount == 2)
        let first = try #require(all.page(at: 0)), second = try #require(all.page(at: 1))
        #expect(first.bounds(for: .mediaBox).size == CGSize(width: 320, height: 14400))
        #expect(first.string?.contains("At the top") == true && second.string?.contains("At the end of it") == true)
        let c = WKPDFConfiguration()
        c.rect = CGRect(x: 10, y: 9900, width: 100, height: 200)
        let data = try await withCheckedThrowingContinuation { k in e.web.createPDF(configuration: c) { k.resume(with: $0) } }
        let part = try #require(PDFDocument(data: data)?.page(at: 0))
        #expect(part.bounds(for: .mediaBox) == CGRect(x: 0, y: 0, width: 100, height: 200))
        let p = part.thumbnail(of: CGSize(width: 100, height: 200), for: .mediaBox).cgImage!, k = p.width / 100
        func color(_ y: Int) -> [UInt8] {
            var b: [UInt8] = [0, 0, 0, 0]
            let c = CGContext(data: &b, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(p.cropping(to: CGRect(x: 50 * k, y: y * k, width: 1, height: 1))!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return b
        }
        #expect(color(20)[0] > 200 && color(20)[2] < 50 && color(180)[2] > 200 && color(180)[0] < 50)
    }

    /// Where an app makes its document with what prints: lines go onto the next sheet whole, a third smaller than on the screen.
    @Test(arguments: [false, true]) func aPageOnSheetsOfPaper(grounds: Bool) async throws {
        let e = Ears { c, _ in c.preferences.shouldPrintBackgrounds = grounds }
        await e.show("<meta name=viewport content='width=device-width'><style>body { margin: 0; background: #fd6 } p { margin: 0; height: 100px } @media print { .s { display: none } } @media screen { .p { display: none } }</style><p class=s>Screen</p><p class=p>Print</p>" + (1 ... 12).map { "<p>Row \($0)</p>" }.joined())
        let paper = CGRect(x: 0, y: 0, width: 400, height: 500), r = UIPrintPageRenderer(), d = NSMutableData()
        r.addPrintFormatter(e.web.viewPrintFormatter(), startingAtPageAt: 0)
        r.setValue(NSValue(cgRect: paper), forKey: "paperRect")
        r.setValue(NSValue(cgRect: paper.insetBy(dx: 50, dy: 50)), forKey: "printableRect")
        #expect(r.numberOfPages == 3)
        UIGraphicsBeginPDFContextToData(d, paper, nil)
        for i in 0 ..< r.numberOfPages { UIGraphicsBeginPDFPage(); r.drawPage(at: i, in: UIGraphicsGetPDFContextBounds()) }
        UIGraphicsEndPDFContext()
        let doc = try #require(PDFDocument(data: d as Data)), words = (0 ..< doc.pageCount).map { doc.page(at: $0)?.string?.split(whereSeparator: \.isNewline).joined(separator: ",") ?? "" }
        #expect(words == ["Print,Row 1,Row 2,Row 3,Row 4,Row 5", "Row 6,Row 7,Row 8,Row 9,Row 10", "Row 11,Row 12"])
        let image = UIGraphicsImageRenderer(size: paper.size).image { c in
            UIColor.white.setFill()
            c.fill(paper)
            c.cgContext.translateBy(x: 0, y: 500)
            c.cgContext.scaleBy(x: 1, y: -1)
            doc.page(at: 1)!.draw(with: .mediaBox, to: c.cgContext)
        }
        func color(_ x: Int, _ y: Int) -> [UInt8] {
            let k = Int(image.scale)
            var b: [UInt8] = [0, 0, 0, 0]
            let c = CGContext(data: &b, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(image.cgImage!.cropping(to: CGRect(x: x * k, y: y * k, width: 1, height: 1))!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return b
        }
        #expect((color(300, 200)[2] < 150) == grounds && color(20, 200)[2] == 255)
        // The page on the screen is as it was.
        #expect(try await e.web.evaluateJavaScript("innerWidth + ' ' + document.querySelector('.s').offsetHeight + ' ' + matchMedia('print').matches") as? String == "320 100 false")
    }

    /// Addresses and telephone numbers that a page has as text only become links where an app wants them; what is a link, or no text to read, stays as it is.
    @Test func textThatBecomesLinks() async {
        let some = "<p>Call (415) 555-0132, or see www.<b>example</b>.org.</p><a href='about:x'>www.example.org</a><button>www.example.org</button><pre>jane@example.com</pre><iframe srcdoc='<p>https://example.com/a?b=c</p>'></iframe>"
        for (kinds, links) in [(.all, ["about:x", "https://example.com/a?b=c", "https://www.example.org", "https://www.example.org", "https://www.example.org", "mailto:jane@example.com", "tel:4155550132"]), (.phoneNumber, ["about:x", "tel:4155550132"]), ([], ["about:x"])] as [(WKDataDetectorTypes, [String])] {
            let e = Ears { c, _ in c.dataDetectorTypes = kinds }
            await e.show(some)
            let all = "[...document.links, ...frames[0].document.links].map(a => a.getAttribute('href')).sort()"
            for _ in 0 ..< 200 { if (try? await e.web.evaluateJavaScript(all) as? [String]) == links { break }; try? await Task.sleep(for: .milliseconds(5)) }
            #expect((try? await e.web.evaluateJavaScript(all) as? [String]) == links)
            #expect((try? await e.web.evaluateJavaScript("document.querySelector('p').textContent") as? String) == "Call (415) 555-0132, or see www.example.org.")
        }
    }

    /// A server that lets nobody in who hasn't the word
    final class Gate: @unchecked Sendable {
        let l: NWListener
        private(set) var heard: [String] = []
        init() throws { let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any); l = try NWListener(using: p) }
        func opens() async -> String {
            l.newConnectionHandler = { [weak self] c in c.start(queue: .main); self?.hears(c, Data()) }
            return await withCheckedContinuation { done in
                var once = false
                l.stateUpdateHandler = { [l] s in if case .ready = s, !once { once = true; done.resume(returning: "http://127.0.0.1:\(l.port!.rawValue)") } }
                l.start(queue: .main)
            }
        }
        private func hears(_ c: NWConnection, _ had: Data) {
            c.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] d, _, _, _ in
                guard let self, let d else { return }
                let all = had + d, text = String(decoding: all, as: UTF8.self)
                guard text.contains("\r\n\r\n") else { return self.hears(c, all) }
                let isIn = text.contains("Authorization: Basic dTpw"), path = text.split(separator: " ")[1]
                self.heard.append("\(path) \(isIn)")
                let body = isIn ? "<title>in</title>in" : "<title>out</title>out"
                let head = isIn ? "HTTP/1.1 200 OK" : "HTTP/1.1 401 Unauthorized\r\nWWW-Authenticate: Basic realm=\"here\""
                c.send(content: Data("\(head)\r\nContent-Type: text/html\r\nConnection: close\r\nContent-Length: \(body.utf8.count)\r\n\r\n\(body)".utf8), completion: .contentProcessed { _ in c.cancel() })
            }
        }
    }
    /// What the app lets fingers and elements do beyond what the page itself says
    @Test func whatTheAppAllowsAPage() async throws {
        let page = "<meta name=viewport content='width=device-width, maximum-scale=2'><p id=p>Words</p>"
        for (any, fills) in [(false, false), (true, false), (false, true)] {
            let ears = Ears { c, _ in (c.ignoresViewportScaleLimits, c.preferences.isElementFullscreenEnabled) = (any, fills) }
            await ears.show(page)
            for _ in 0 ..< 200 where ears.web.scrollView.maximumZoomScale == 1 { try? await Task.sleep(for: .milliseconds(5)) }
            #expect(ears.web.scrollView.maximumZoomScale == (any ? 5 : 2))
            #expect(try await ears.web.evaluateJavaScript("document.fullscreenEnabled === true") as? Bool == fills)
        }
    }
    final class Names: NSObject, WKNavigationDelegate {
        var heard: [String] = [], gives: [(URLSession.AuthChallengeDisposition, URLCredential?)] = [], rests: CheckedContinuation<Void, Never>?
        func webView(_ w: WKWebView, didReceive c: URLAuthenticationChallenge, completionHandler: @escaping @MainActor @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
            heard.append("asked \(c.protectionSpace.authenticationMethod == NSURLAuthenticationMethodHTTPBasic) \(c.protectionSpace.realm ?? "nil") \(c.previousFailureCount)")
            let (how, with) = gives.isEmpty ? (.performDefaultHandling, nil) : gives.removeFirst()
            completionHandler(how, with)
        }
        func webView(_ w: WKWebView, didFinish n: WKNavigation!) { heard.append("finishes"); rests?.resume(); rests = nil }
        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: any Error) { heard.append("fails \((e as NSError).code)"); rests?.resume(); rests = nil }
    }
    @Test func serversThatAskForAName() async throws {
        let gate = try Gate(), base = await gate.opens(), c = WKWebViewConfiguration(), names = Names()
        defer { gate.l.cancel() }
        c.websiteDataStore = .nonPersistent()
        let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 300), configuration: c)
        web.navigationDelegate = names
        func open(_ path: String, _ gives: (URLSession.AuthChallengeDisposition, URLCredential?)...) async throws -> String? {
            (names.heard, names.gives) = ([], gives)
            await withCheckedContinuation { names.rests = $0; web.load(URLRequest(url: URL(string: base + path)!)) }
            return try await web.evaluateJavaScript("document.body.innerText") as? String
        }
        func name(_ word: String) -> (URLSession.AuthChallengeDisposition, URLCredential?) { (.useCredential, URLCredential(user: "u", password: word, persistence: .forSession)) }
        // Without a name there is what the server says to strangers.
        #expect(try await open("/a") == "out" && names.heard == ["asked true here 0", "finishes"])
        #expect(try await open("/b", (.cancelAuthenticationChallenge, nil)) == "out" && names.heard == ["asked true here 0", "fails -999"])
        #expect(try await open("/c", name("wrong"), name("p")) == "in" && names.heard == ["asked true here 0", "asked true here 1", "finishes"])
        // It is known from then on.
        #expect(try await open("/c/d") == "in" && names.heard == ["finishes"])
        #expect(gate.heard.contains("/c/d true"))
    }

    /// A page that is told its size and its scale goes to another scale when it is told one, also where nothing in it moves, and is no longer than whole pixels.
    @Test func aPageIsToldAnotherScale() async throws {
        let window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        defer { window.isHidden = true }
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        let high = 844.0 / 390, web = WKWebView(frame: CGRect(x: 0, y: 0, width: 311, height: (311 * high * 3).rounded(.down) / 3))
        web.scrollView.contentInsetAdjustmentBehavior = .never
        window.rootViewController!.view.addSubview(web)
        func says(_ scale: Double) -> String {
            let one = (scale * 1e6).rounded(.up) / 1e6
            return "width=390, height=844, initial-scale=\(one), minimum-scale=\(one), maximum-scale=\(one), user-scalable=no"
        }
        web.loadHTMLString("<!doctype html><meta name=viewport content='\(says(311.0 / 390))'><style>*{margin:0}html,body{height:100%}</style>", baseURL: nil)
        func comes(_ wide: Double) async throws {
            var seen = ""
            for _ in 0..<50 {
                try await Task.sleep(for: .milliseconds(50))
                seen = try await web.evaluateJavaScript("[innerWidth, document.documentElement.clientWidth, document.documentElement.clientHeight].join(' ')") as? String ?? ""
                if seen == "390 390 844", abs(web.scrollView.zoomScale - wide / 390) < 0.001 { break }
            }
            #expect(seen == "390 390 844", "\(wide)")
            #expect(abs(web.scrollView.zoomScale - wide / 390) < 0.001, "\(wide): \(web.scrollView.zoomScale)")
            let all = web.scrollView.contentSize, room = web.bounds.size
            #expect(all.width <= room.width + 0.001 && all.height <= room.height + 0.001, "\(all) in \(room)")
        }
        try await comes(311)
        for wide in [420.0, 353, 207] {
            _ = try await web.evaluateJavaScript("document.querySelector('meta').content = '\(says(wide / 390))'; 0")
            web.frame.size = CGSize(width: wide, height: (wide * high * 3).rounded(.down) / 3)
            try await comes(wide)
        }
    }
}
