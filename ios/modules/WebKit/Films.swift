@_spi(Modules) import AVKit
@_spi(Modules) import UIKit

// What a page plays: who may begin it, and a film over the whole screen, in the app's own player. The page has its clock and the player has one, and
// each hears what somebody does with the other. `app_films.kova` has the page's side.

extension WKWebViewConfiguration {
    /// On a phone a film plays over the whole screen, unless the app lets it play in the page and it says `playsinline` there.
    static var hasSmallScreen: Bool { UIDevice.current.userInterfaceIdiom == .phone }
    var films: UInt8 {
        let waits = mediaTypesRequiringUserActionForPlayback
        return (waits.contains(.video) ? 1 : 0) | (waits.contains(.audio) ? 2 : 0) | (allowsInlineMediaPlayback ? 4 : 0) | (Self.hasSmallScreen ? 8 : 0)
    }
}

/// A player that says what is done with it, but not what the page did
final class PagePlayer: AVPlayer {
    enum Deed: UInt8 { case plays, stops, goes, isMuted, isHeard, ends, leaves }
    var does: (Deed, Double) -> Void = { _, _ in }
    private var isLed = false
    func led(_ f: () -> Void) { isLed = true; f(); isLed = false }
    override var rate: Float {
        get { super.rate }
        set {
            let was = super.rate
            super.rate = newValue
            // At its end the page's stands still by itself.
            if !isLed, was != newValue, newValue != 0 || currentTime() < currentItem!.duration { does(newValue == 0 ? .stops : .plays, 0) }
        }
    }
    override var isMuted: Bool { didSet { if !isLed, isMuted != oldValue { does(isMuted ? .isMuted : .isHeard, 0) } } }
    override func seek(to t: CMTime, completionHandler f: @escaping (Bool) -> Void) { super.seek(to: t, completionHandler: f); if !isLed { does(.goes, t.seconds) } }
}

final class PageFilm: AVPlayerViewController {
    private let frame: UInt32, node: UInt32, address: String, own: PagePlayer
    private weak var web: WKWebView?
    private var isLed = false

    /// What a page says of the film that is over the screen, or that there is none any more
    static func hears(_ r: inout Reader, in web: WKWebView) {
        let frame = r.word(), node = r.word()
        guard node != 0 else { web.film?.goes(); web.film = nil; return }
        let address = r.text(), size = CGSize(width: r.real(), height: r.real()), length = r.real(), at = r.real(), rate = Float(r.real()), plays = r.flag(), isMuted = r.flag()
        if web.film.map({ $0.frame != frame || $0.node != node || $0.address != address }) ?? true {
            web.film?.goes()
            let film = Film.known(size, length.isFinite ? CMTime(seconds: length, preferredTimescale: 1_000_000) : .indefinite)
            web.film = PageFilm(web, frame, node, address, PagePlayer(playerItem: AVPlayerItem(film, of: URL(string: address) ?? URL(fileURLWithPath: "/"))))
            web.film!.comes()
        }
        let p = web.film!.own
        p.led {
            p.defaultRate = rate
            p.isMuted = isMuted
            if abs(p.currentTime().seconds - at) > 0.2 || !plays { p.seek(to: CMTime(seconds: at, preferredTimescale: 1_000_000)) }
            p.rate = plays ? rate : 0
        }
    }
    private init(_ w: WKWebView, _ f: UInt32, _ n: UInt32, _ a: String, _ p: PagePlayer) {
        (web, frame, node, address, own) = (w, f, n, a, p)
        super.init(nibName: nil, bundle: nil)
        player = p
        allowsPictureInPicturePlayback = w.configuration.allowsPictureInPictureMediaPlayback
        modalPresentationStyle = .fullScreen
        p.does = { [weak self] d, t in self?.says(d, t) }
    }
    required init?(coder: NSCoder) { nil }
    private func says(_ d: PagePlayer.Deed, _ t: Double = 0) { web?.tells(.film) { n in n.word(frame); n.word(node); n.byte(d.rawValue); if d == .goes { n.real(t) } } }
    private func comes() {
        var from = web?.window == nil ? nil : sequence(first: web! as UIResponder, next: \.next).first { $0 is UIViewController } as? UIViewController
        while let over = from?.presentedViewController, !over.isBeingDismissed { from = over }
        // A page that isn't on the screen has nowhere to show it.
        guard let from else { isLed = true; return says(.leaves) }
        from.present(self, animated: true)
    }
    func goes() {
        guard !isLed else { return }
        isLed = true
        own.led { own.pause() }
        dismiss(animated: true)
    }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        guard isBeingDismissed, !isLed else { return }
        isLed = true
        own.led { own.pause() }
        says(.ends)
    }
}

extension WKWebView {
    private func films(_ what: UInt8, _ done: @escaping @MainActor (WKMediaPlaybackState) -> Void) {
        guard isOpen else { return DispatchQueue.main.async { done(.none) } }
        let n = Pages.later { r in done(WKMediaPlaybackState(rawValue: Int(r.byte()))!) }
        tells(.films) { o in o.word(n); o.byte(what) }
    }
    public func pauseAllMediaPlayback(completionHandler: (@MainActor () -> Void)? = nil) { films(0) { _ in completionHandler?() } }
    public func pauseAllMediaPlayback() async { await withCheckedContinuation { k in films(0) { _ in k.resume() } } }
    public func setAllMediaPlaybackSuspended(_ on: Bool, completionHandler: (@MainActor () -> Void)? = nil) { films(on ? 1 : 2) { _ in completionHandler?() } }
    public func setAllMediaPlaybackSuspended(_ on: Bool) async { await withCheckedContinuation { k in films(on ? 1 : 2) { _ in k.resume() } } }
    public func closeAllMediaPresentations(completionHandler: (@MainActor () -> Void)? = nil) { leavesFullscreen(); films(3) { _ in completionHandler?() } }
    public func closeAllMediaPresentations() async { leavesFullscreen(); await withCheckedContinuation { k in films(3) { _ in k.resume() } } }
    public func requestMediaPlaybackState(completionHandler: @escaping @MainActor (WKMediaPlaybackState) -> Void) { films(4, completionHandler) }
    public func requestMediaPlaybackState() async -> WKMediaPlaybackState { await withCheckedContinuation { k in films(4) { k.resume(returning: $0) } } }
}
@_foreign public enum WKMediaPlaybackState: Int, Sendable { case none, playing, paused, suspended }
