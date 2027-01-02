import AVKit
import Testing
import UIKit
import WebKit
@testable import App

/// What a page plays: who may begin it, and where it plays. The film is nothing but its header.
@MainActor struct PageFilmTests {
    final class Ears: NSObject, WKNavigationDelegate, WKScriptMessageHandler, WKURLSchemeHandler {
        var heard: [String] = [], rests: CheckedContinuation<Void, Never>?, web: WKWebView!
        let window: UIWindow
        init(_ also: (WKWebViewConfiguration) -> Void = { _ in }) {
            window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
            super.init()
            let c = WKWebViewConfiguration()
            c.websiteDataStore = .nonPersistent()
            c.setURLSchemeHandler(self, forURLScheme: "app")
            c.userContentController.add(self, name: "told")
            also(c)
            let home = UIViewController()
            window.rootViewController = home
            window.makeKeyAndVisible()
            web = WKWebView(frame: CGRect(x: 0, y: 100, width: 320, height: 480), configuration: c)
            web.navigationDelegate = self
            home.view.addSubview(web)
        }
        func ends() { window.isHidden = true; window.rootViewController = nil }
        func webView(_ w: WKWebView, start t: any WKURLSchemeTask) {
            let d = SmallFilm.bytes(heard: t.request.url!.path != "/still.mp4")
            t.didReceive(HTTPURLResponse(url: t.request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "video/mp4", "Content-Length": "\(d.count)", "Accept-Ranges": "bytes"])!)
            t.didReceive(d)
            t.didFinish()
        }
        func webView(_ w: WKWebView, stop t: any WKURLSchemeTask) {}
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) { heard.append("\(m.body)") }
        func webView(_ w: WKWebView, didFinish n: WKNavigation!) { rests?.resume(); rests = nil }
        func show(_ body: String) async {
            let page = """
                <meta name=viewport content='width=device-width'><style>body { margin: 0 } video { display: block }</style>\(body)<script>
                const say = t => webkit.messageHandlers.told.postMessage(t), plays = v => v.play().then(() => say('played ' + v.id), e => say(v.id + ' ' + e.name))
                for (const n of ['play', 'pause', 'ended', 'webkitbeginfullscreen', 'webkitendfullscreen', 'fullscreenchange']) document.addEventListener(n, e => say(n + ' ' + (e.target.id || 'document')), true)
                </script>
                """
            await withCheckedContinuation { rests = $0; web.loadHTMLString(page, baseURL: URL(string: "app://films/")) }
            _ = await until { await self.says("[...document.querySelectorAll('video')].every(v => v.readyState > 0)") == "1" }
        }
        func says(_ s: String) async -> String { "\((try? await web.evaluateJavaScript(s)) ?? "nothing")" }
        func until(_ done: () async -> Bool) async -> Bool {
            for _ in 0 ..< 400 { if await done() { return true }; try? await Task.sleep(for: .milliseconds(5)) }
            return await done()
        }
        func hears(_ s: String) async -> Bool { await until { heard.contains(s) } }
        var over: UIViewController? { window.rootViewController?.presentedViewController }
    }

    /// What is heard waits for somebody, what is silent doesn't, and all of it waits if the app says so.
    @Test func whoMayBegin() async throws {
        #expect(WKWebViewConfiguration().mediaTypesRequiringUserActionForPlayback == .audio && !WKWebViewConfiguration().allowsInlineMediaPlayback)
        let three = "<video id=loud src=a.mp4 autoplay playsinline></video><video id=muted src=b.mp4 autoplay muted playsinline></video><video id=still src=still.mp4 autoplay playsinline></video><script>loud.onloadedmetadata = () => plays(loud)</script>"
        let e = Ears { $0.allowsInlineMediaPlayback = true }
        await e.show(three)
        #expect(await e.hears("play still"))
        #expect(await e.hears("play muted"))
        #expect(await e.hears("loud NotAllowedError"))
        #expect(!e.heard.contains("play loud"))
        // What an app runs counts as somebody's wish, and after it the film is free.
        #expect(await e.says("plays(loud); loud.paused") == "0")
        #expect(await e.hears("played loud"))
        e.ends()
        let all = Ears { $0.allowsInlineMediaPlayback = true; $0.mediaTypesRequiringUserActionForPlayback = .all }
        await all.show(three)
        #expect(await all.says("[loud, muted, still].map(v => v.paused).join()") == "true,true,true")
        all.ends()
        let none = Ears { $0.allowsInlineMediaPlayback = true; $0.mediaTypesRequiringUserActionForPlayback = [] }
        await none.show(three)
        #expect(await none.hears("played loud"))
        none.ends()
    }

    /// On a phone a film opens over the screen unless the app and the page both let it play where it is.
    @Test func whereItPlays() async throws {
        let e = Ears { $0.mediaTypesRequiringUserActionForPlayback = [] }
        await e.show("<video id=v src=a.mp4 playsinline></video>")
        #expect(e.over == nil)
        _ = await e.says("plays(v); 0")
        #expect(await e.hears("webkitbeginfullscreen v"))
        let film = try #require(e.over as? AVPlayerViewController), player = try #require(film.player)
        #expect(await e.says("v.webkitDisplayingFullscreen + v.webkitPresentationMode") == "truefullscreen")
        #expect(player.timeControlStatus == .playing && player.currentItem?.presentationSize == CGSize(width: 320, height: 180) && player.currentItem?.duration.seconds == 4)
        // Each hears what is done with the other.
        player.pause()
        #expect(await e.hears("pause v"))
        _ = await e.says("v.currentTime = 2; 0")
        #expect(await e.until { abs(player.currentTime().seconds - 2) < 0.01 })
        await player.seek(to: CMTime(seconds: 3, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        #expect(await e.until { await e.says("v.currentTime") == "3" })
        player.play()
        #expect(await e.until { await e.says("v.paused") == "0" })
        // At its end it stands there.
        #expect(await e.until { e.heard.contains("ended v") })
        #expect(player.timeControlStatus == .paused && e.over === film)
        _ = await e.says("v.webkitExitFullscreen(); 0")
        #expect(await e.hears("webkitendfullscreen v"))
        #expect(await e.until { e.over == nil })
        e.ends()
        for (allows, words, over) in [(true, "", true), (true, "playsinline", false), (false, "playsinline", true)] {
            let e = Ears { $0.mediaTypesRequiringUserActionForPlayback = []; $0.allowsInlineMediaPlayback = allows }
            await e.show("<video id=v src=a.mp4 \(words)></video>")
            _ = await e.says("plays(v); 0")
            #expect(await e.hears("played v"))
            #expect(await e.says("v.webkitDisplayingFullscreen") == (over ? "1" : "0"), "\(allows) \(words)")
            await e.web.closeAllMediaPresentations()
            e.ends()
        }
    }

    /// What an app does with all that a page plays
    @Test func whatTheAppStops() async throws {
        let e = Ears { $0.allowsInlineMediaPlayback = true; $0.mediaTypesRequiringUserActionForPlayback = [] }
        #expect(await e.web.requestMediaPlaybackState() == .none)
        await e.show("<video id=v src=a.mp4 playsinline loop autoplay></video>")
        #expect(await e.hears("play v"))
        #expect(await e.web.requestMediaPlaybackState() == .playing)
        await e.web.pauseAllMediaPlayback()
        #expect(await e.web.requestMediaPlaybackState() == .paused)
        _ = await e.says("plays(v); 0")
        await e.web.setAllMediaPlaybackSuspended(true)
        #expect(await e.web.requestMediaPlaybackState() == .suspended)
        #expect(await e.says("v.paused") == "1")
        await e.web.setAllMediaPlaybackSuspended(false)
        #expect(await e.web.requestMediaPlaybackState() == .playing)
        e.ends()
    }

    /// An element over the whole screen: the web view goes into a window of its own, and comes back to where it was.
    @Test func anElementThatFillsTheScreen() async throws {
        let e = Ears { $0.preferences.isElementFullscreenEnabled = true }
        await e.show("<div id=d style='width: 50px; height: 50px'><p id=p>in it</p></div>")
        var states: [Int] = []
        let watch = e.web.observe(\.fullscreenState) { w, _ in MainActor.assumeIsolated { states.append(w.fullscreenState.rawValue) } }
        let home = e.web.superview
        _ = await e.says("d.requestFullscreen(); 0")
        #expect(await e.hears("fullscreenchange d"))
        #expect(e.web.fullscreenState == .inFullscreen && e.web.window !== e.window && e.web.frame.size == e.window.bounds.size)
        #expect(await e.says("[innerWidth, innerHeight, d.offsetWidth, d.offsetHeight, document.fullscreenElement.id].join()") == "\(Int(e.window.bounds.width)),\(Int(e.window.bounds.height)),\(Int(e.window.bounds.width)),\(Int(e.window.bounds.height)),d")
        _ = await e.says("document.exitFullscreen(); 0")
        #expect(await e.until { e.web.fullscreenState == .notInFullscreen })
        #expect(e.web.superview === home && e.web.frame == CGRect(x: 0, y: 100, width: 320, height: 480) && states == [1, 2, 3, 0])
        #expect(await e.until { await e.says("innerHeight + ' ' + document.fullscreenElement") == "480 null" })
        // And when the app wants it back
        _ = await e.says("p.requestFullscreen(); 0")
        #expect(await e.until { e.web.fullscreenState == .inFullscreen })
        #expect(await e.hears("fullscreenchange p"))
        await e.web.closeAllMediaPresentations()
        #expect(await e.until { await e.says("String(document.fullscreenElement)") == "null" })
        #expect(e.web.window === e.window)
        watch.invalidate()
        // One in a frame takes its frame along.
        await e.show("<iframe id=f srcdoc='<p id=q>in it</p>' style='width: 90px; height: 90px'></iframe>")
        _ = await e.says("f.contentWindow.q.requestFullscreen(); 0")
        #expect(await e.hears("fullscreenchange f"))
        #expect(await e.until { await e.says("[document.fullscreenElement.id, f.contentDocument.fullscreenElement.id, f.contentWindow.innerWidth].join()") == "f,q,\(Int(e.window.bounds.width))" })
        _ = await e.says("document.exitFullscreen(); 0")
        #expect(await e.until { await e.says("f.contentWindow.innerWidth + ' ' + f.contentDocument.fullscreenElement") == "90 null" })
        e.ends()
    }
}
