@_spi(Modules) import Foundation
@_exported import AVFoundation
@_exported import UIKit
import SwiftUI

// A player with its controls. It goes along what it plays by the clock; its picture is black and nobody hears it, and the console says so
// once.

private let skip = 10.0

@MainActor @preconcurrency public protocol AVPlayerViewControllerDelegate: NSObjectProtocol {
    func playerViewControllerWillStartPictureInPicture(_ c: AVPlayerViewController)
    func playerViewControllerDidStartPictureInPicture(_ c: AVPlayerViewController)
    func playerViewController(_ c: AVPlayerViewController, failedToStartPictureInPictureWithError e: any Error)
    func playerViewControllerWillStopPictureInPicture(_ c: AVPlayerViewController)
    func playerViewControllerDidStopPictureInPicture(_ c: AVPlayerViewController)
    func playerViewControllerShouldAutomaticallyDismissAtPictureInPictureStart(_ c: AVPlayerViewController) -> Bool
    func playerViewController(_ c: AVPlayerViewController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler f: @escaping (Bool) -> Void)
    func playerViewController(_ c: AVPlayerViewController, willBeginFullScreenPresentationWithAnimationCoordinator t: any UIViewControllerTransitionCoordinator)
    func playerViewController(_ c: AVPlayerViewController, willEndFullScreenPresentationWithAnimationCoordinator t: any UIViewControllerTransitionCoordinator)
}
extension AVPlayerViewControllerDelegate {
    public func playerViewControllerWillStartPictureInPicture(_ c: AVPlayerViewController) {}
    public func playerViewControllerDidStartPictureInPicture(_ c: AVPlayerViewController) {}
    public func playerViewController(_ c: AVPlayerViewController, failedToStartPictureInPictureWithError e: any Error) {}
    public func playerViewControllerWillStopPictureInPicture(_ c: AVPlayerViewController) {}
    public func playerViewControllerDidStopPictureInPicture(_ c: AVPlayerViewController) {}
    public func playerViewControllerShouldAutomaticallyDismissAtPictureInPictureStart(_ c: AVPlayerViewController) -> Bool { true }
    public func playerViewController(_ c: AVPlayerViewController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler f: @escaping (Bool) -> Void) { f(false) }
    public func playerViewController(_ c: AVPlayerViewController, willBeginFullScreenPresentationWithAnimationCoordinator t: any UIViewControllerTransitionCoordinator) {}
    public func playerViewController(_ c: AVPlayerViewController, willEndFullScreenPresentationWithAnimationCoordinator t: any UIViewControllerTransitionCoordinator) {}
}
public struct AVPlaybackSpeed: Hashable, Sendable {
    public let rate: Float, localizedName: String, localizedNumericName: String
    public init(rate: Float, localizedName n: String) { (self.rate, localizedName, localizedNumericName) = (rate, n, "\(rate.formatted())×") }
    public static let systemDefaultSpeeds = [AVPlaybackSpeed(rate: 0.5, localizedName: String(system: "Half Speed")), AVPlaybackSpeed(rate: 1, localizedName: String(system: "Normal")), AVPlaybackSpeed(rate: 1.25, localizedName: "1.25× Speed"), AVPlaybackSpeed(rate: 1.5, localizedName: "1.5× Speed"), AVPlaybackSpeed(rate: 2, localizedName: String(system: "Double Speed"))]
}

open class AVPlayerViewController: UIViewController {
    open var player: AVPlayer? { didSet { if player !== oldValue { controls.follow(player) } } }
    open var showsPlaybackControls = true { didSet { controls.isOff = !showsPlaybackControls } }
    open var videoGravity = AVLayerVideoGravity.resizeAspect
    open weak var delegate: (any AVPlayerViewControllerDelegate)?
    open var allowsPictureInPicturePlayback = true, canStartPictureInPictureAutomaticallyFromInline = false, requiresLinearPlayback = false, updatesNowPlayingInfoCenter = true, entersFullScreenWhenPlaybackBegins = false, exitsFullScreenWhenPlaybackEnds = false, allowsVideoFrameAnalysis = true, showsTimecodes = false
    open var speeds = AVPlaybackSpeed.systemDefaultSpeeds { didSet { controls.speeds = speeds } }
    open private(set) var selectedSpeed: AVPlaybackSpeed? = AVPlaybackSpeed.systemDefaultSpeeds[1]
    open func selectSpeed(_ s: AVPlaybackSpeed) { selectedSpeed = s; player?.defaultRate = s.rate; if let p = player, p.rate != 0 { p.rate = s.rate } }
    /// Over the picture and under the controls
    public private(set) lazy var contentOverlayView: UIView? = { let v = UIView(); v.isUserInteractionEnabled = true; return v }()
    open var isReadyForDisplay: Bool { player?.currentItem?.status == .readyToPlay }
    open var videoBounds: CGRect {
        guard let s = player?.currentItem?.presentationSize, s.width > 0, s.height > 0 else { return .zero }
        let b = view.bounds, k = videoGravity == .resizeAspectFill ? max(b.width / s.width, b.height / s.height) : min(b.width / s.width, b.height / s.height)
        return videoGravity == .resize ? b : CGRect(x: b.midX - s.width * k / 2, y: b.midY - s.height * k / 2, width: s.width * k, height: s.height * k)
    }
    private let controls = Controls(), film = UIView()
    private var ending: (any NSObjectProtocol)?
    deinit { MainActor.assumeIsolated { if let ending { NotificationCenter.default.removeObserver(ending) } } }
    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        for v in [film, contentOverlayView!, controls] { v.frame = view.bounds; v.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(v) }
        controls.close = { [weak self] in self?.dismiss(animated: true) }
        // Over all of the screen already it stays as it is.
        controls.begins = { [weak self] in if let self, entersFullScreenWhenPlaybackBegins, parent != nil { unready("a film in a part of the screen that takes all of it when it begins (entersFullScreenWhenPlaybackBegins)") as Void } }
        ending = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: nil, queue: nil) { [weak self] n in
            let of = (n.object as? AVPlayerItem).map(ObjectIdentifier.init)
            DispatchQueue.main.async { [weak self] in if let self, exitsFullScreenWhenPlaybackEnds, presentingViewController != nil, parent == nil, of == player?.currentItem.map(ObjectIdentifier.init) { dismiss(animated: true) } }
        }
        controls.choose = { [weak self] in self?.selectSpeed($0) }
        controls.speeds = speeds
        // Who listens hears of the picture, too.
        (film.isAccessibilityElement, film.accessibilityLabel) = (true, String(system: "Video"))
    }
    open override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); controls.hasClose = presentingViewController != nil && parent == nil }
    open override var prefersStatusBarHidden: Bool { presentingViewController != nil && parent == nil }
}

/// Over a darker picture: a button in the middle, ones that skip beside it, its speaker, and the time in a bar below. They come with a tap, and go by
/// themselves a while after it began to play. Where they are, and what they are called, is as Apple's simulator has them on an iPhone.
private final class Controls: UIView {
    private let play = UIButton(type: .system), back = UIButton(type: .system), ahead = UIButton(type: .system), out = UIButton(type: .system), mute = UIButton(type: .system), other = UIButton(type: .system), speed = UIButton(type: .system)
    private let dark = UIView(), below = Controls.glass(), bar = UISlider(), gone = UILabel(), left = UILabel()
    private var round: [(UIVisualEffectView, UIButton)] = []
    private weak var player: AVPlayer?
    private var watch: Any?, seen: [NSKeyValueObservation] = [], hiding: Timer?
    private var wasOn = false
    var begins: () -> Void = {}, close: () -> Void = {}, choose: (AVPlaybackSpeed) -> Void = { _ in }
    var speeds: [AVPlaybackSpeed] = [] { didSet { speed.menu = UIMenu(children: speeds.map { s in UIAction(title: s.localizedName) { [weak self] _ in self?.choose(s) } }) } }
    var hasClose = false { didSet { out.superview?.superview?.isHidden = !hasClose } }
    var isOff = false { didSet { isHidden = isOff } }
    private static func glass() -> UIVisualEffectView { let v = UIVisualEffectView(effect: UIGlassEffect(style: .regular)); v.overrideUserInterfaceStyle = .dark; return v }
    override init(frame: CGRect) {
        super.init(frame: frame)
        dark.backgroundColor = UIColor(white: 0, alpha: 0.4)
        dark.isUserInteractionEnabled = false
        addSubview(dark)
        for (b, name, word, id, size) in [(play, "play.fill", String(system: "Play"), "Play/Pause", 30.0), (back, "gobackward.10", String(system: "Go Backward 10 Seconds"), "Skip Backward", 24), (ahead, "goforward.10", String(system: "Go Forward 10 Seconds"), "Skip Forward", 24), (out, "xmark", String(system: "Close"), "Close", 17), (other, "airplayvideo", "AirPlay", "AirPlay", 17), (mute, "speaker.slash.fill", String(system: "Volume"), "Mute/Unmute", 12)] {
            let g = Self.glass()
            b.tintColor = .white
            b.setImage(UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: size > 24 ? .semibold : .medium)), for: .normal)
            (b.accessibilityLabel, b.accessibilityIdentifier) = (word, id)
            g.contentView.addSubview(b); addSubview(g); round.append((g, b))
        }
        hasClose = false
        mute.accessibilityValue = "0%"
        addSubview(below)
        for l in [gone, left] { l.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium); l.textColor = UIColor(white: 1, alpha: 0.4); below.contentView.addSubview(l) }
        (gone.accessibilityIdentifier, left.accessibilityIdentifier) = ("Elapsed Time", "Remaining Time")
        (bar.minimumTrackTintColor, bar.maximumTrackTintColor) = (.white, UIColor(white: 1, alpha: 0.45))
        bar.sliderStyle = .thumbless
        (bar.accessibilityLabel, bar.accessibilityIdentifier) = (String(system: "Current position"), "Current position")
        below.contentView.addSubview(bar)
        speed.tintColor = .white
        speed.setImage(UIImage(systemName: "gauge.with.dots.needle.67percent", withConfiguration: UIImage.SymbolConfiguration(pointSize: 19.5, weight: .regular)), for: .normal)
        (speed.accessibilityLabel, speed.accessibilityIdentifier, speed.showsMenuAsPrimaryAction) = (String(system: "Playback Speed"), "AVPlaybackSpeedControl", true)
        below.contentView.addSubview(speed)
        play.addAction(UIAction { [weak self] _ in self?.turn() }, for: .touchUpInside)
        back.addAction(UIAction { [weak self] _ in self?.go(-skip) }, for: .touchUpInside)
        ahead.addAction(UIAction { [weak self] _ in self?.go(skip) }, for: .touchUpInside)
        out.addAction(UIAction { [weak self] _ in self?.close() }, for: .touchUpInside)
        other.addAction(UIAction { _ in unready("the list of what else could play a film (AirPlay)") as Void }, for: .touchUpInside)
        mute.addAction(UIAction { [weak self] _ in self?.player?.isMuted.toggle(); self?.tell() }, for: .touchUpInside)
        bar.addAction(UIAction { [weak self] _ in if let self, let n = length { player?.seek(to: CMTime(seconds: Double(bar.value) * n, preferredTimescale: 600)); stay() } }, for: .valueChanged)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
        parts.forEach { $0.alpha = 0 }
        tell()
    }
    required init?(coder: NSCoder) { nil }
    isolated deinit { if let watch { player?.removeTimeObserver(watch) }; hiding?.invalidate() }
    private var length: Double? { (player?.currentItem?.duration).flatMap { $0.isNumeric && $0.seconds > 0 ? $0.seconds : nil } }
    func follow(_ p: AVPlayer?) {
        if let watch { player?.removeTimeObserver(watch) }
        (player, watch, seen) = (p, nil, [])
        if let p {
            watch = p.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.25, preferredTimescale: 600), queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.tell() } }
            seen = [p.observe(\.timeControlStatus) { [weak self] _, _ in MainActor.assumeIsolated { self?.tell(); self?.leave() } }, p.observe(\.currentItem?.status) { [weak self] _, _ in MainActor.assumeIsolated { self?.tell() } }]
            _noted("a film's picture isn't drawn and its sound isn't heard: a player is black and goes along its film by the clock")
        }
        tell()
    }
    private static func words(_ s: Double) -> String { let n = Int(s.rounded(.down)); return n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60) }
    private func tell() {
        let on = player.map { $0.timeControlStatus != .paused } ?? false, at = player?.currentTime().seconds ?? 0
        if on != wasOn { wasOn = on; if on { begins() } }
        play.setImage(UIImage(systemName: on ? "pause.fill" : "play.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 30, weight: .semibold)), for: .normal)
        play.accessibilityLabel = on ? String(system: "Pause") : String(system: "Play")
        gone.text = length == nil ? "--:--" : Self.words(at)
        left.text = length.map { "\u{2212}" + Self.words(max(0, $0 - at)) } ?? "--:--"
        gone.accessibilityLabel = length == nil ? nil : gone.text! + " elapsed"
        left.accessibilityLabel = length == nil ? nil : "\u{200E}" + left.text! + " remaining"
        if !bar.isTracking { bar.value = Float(length.map { at / $0 } ?? 0) }
        bar.isEnabled = length != nil
        setNeedsLayout()
    }
    private func turn() {
        guard let player else { return }
        if player.timeControlStatus != .paused { return player.pause() }
        // From its end it begins again.
        if let n = length, player.currentTime().seconds >= n { player.seek(to: .zero) }
        player.play()
    }
    private func go(_ by: Double) { guard let player else { return }; player.seek(to: CMTime(seconds: max(0, player.currentTime().seconds + by), preferredTimescale: 600)); stay() }
    private var parts: [UIView] { [dark, below] + round.map(\.0) }
    private func show(_ on: Bool) { UIView.animate(withDuration: 0.25) { self.parts.forEach { $0.alpha = on ? 1 : 0 } } }
    /// Seen again, and gone three seconds later if it plays.
    private func stay() { show(true); leave() }
    private func leave() {
        hiding?.invalidate()
        guard dark.alpha > 0, player.map({ $0.timeControlStatus == .playing }) ?? false else { return }
        hiding = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.show(false) } }
    }
    @objc private func tapped() { if dark.alpha < 1 { stay() } else { hiding?.invalidate(); show(false) } }
    override func layoutSubviews() {
        super.layoutSubviews()
        let r = bounds.inset(by: safeAreaInsets), c = CGPoint(x: bounds.midX, y: bounds.midY)
        dark.frame = bounds
        for (b, side, x, y) in [(play, 72.0, c.x, c.y), (back, 52, c.x - 97.8, c.y), (ahead, 52, c.x + 97.8, c.y), (other, 38, r.minX + (hasClose ? 73 : 27), r.minY + 27.5), (out, 38, r.minX + 27, r.minY + 27.5), (mute, 38, r.maxX - 27, r.minY + 27.5)] {
            let g = round.first { $0.1 === b }!.0
            g.frame = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
            g.layer.cornerRadius = side / 2
            b.frame = g.bounds
        }
        below.frame = CGRect(x: r.minX + 8, y: r.maxY - 43, width: max(0, r.width - 16), height: 38)
        (below.layer.cornerRadius, below.layer.cornerCurve) = (19, .continuous)
        // What is said takes the room that it needs, and the bar what is left of it.
        let w = below.bounds.width, a = gone.intrinsicContentSize, b = left.intrinsicContentSize
        gone.frame = CGRect(x: 11, y: 19 - a.height / 2, width: a.width, height: a.height)
        speed.frame = CGRect(x: w - 11 - 23.33, y: 19 - 11.83, width: 23.33, height: 23.67)
        left.frame = CGRect(x: speed.frame.minX - 8 - b.width, y: 19 - b.height / 2, width: b.width, height: b.height)
        bar.frame = CGRect(x: gone.frame.maxX + 6, y: 15, width: max(0, left.frame.minX - gone.frame.maxX - 12), height: 8)
    }
}

/// A player in SwiftUI, and what the app has over its picture.
public struct VideoPlayer<VideoOverlay: View>: View {
    private let player: AVPlayer?, over: VideoOverlay
    public init(player: AVPlayer?, @ViewBuilder videoOverlay: () -> VideoOverlay) { (self.player, over) = (player, videoOverlay()) }
    public var body: some View { Held(player: player, over: over) }
    private struct Held: UIViewControllerRepresentable {
        let player: AVPlayer?, over: VideoOverlay
        func makeCoordinator() -> UIHostingController<VideoOverlay>? { VideoOverlay.self == EmptyView.self ? nil : UIHostingController(rootView: over) }
        func makeUIViewController(context c: Context) -> AVPlayerViewController {
            let p = AVPlayerViewController()
            p.loadViewIfNeeded()
            if let h = c.coordinator, let v = p.contentOverlayView { h.view.backgroundColor = .clear; h.view.frame = v.bounds; h.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; p.addChild(h); v.addSubview(h.view); h.didMove(toParent: p) }
            return p
        }
        func updateUIViewController(_ p: AVPlayerViewController, context c: Context) { p.player = player; c.coordinator?.rootView = over }
    }
}
extension VideoPlayer where VideoOverlay == EmptyView { public init(player: AVPlayer?) { self.init(player: player) { EmptyView() } } }

// MARK: Elsewhere than here

/// Nothing else is near that could play it.
@MainActor @preconcurrency public protocol AVRoutePickerViewDelegate: NSObjectProtocol { func routePickerViewWillBeginPresentingRoutes(_ v: AVRoutePickerView); func routePickerViewDidEndPresentingRoutes(_ v: AVRoutePickerView) }
extension AVRoutePickerViewDelegate { public func routePickerViewWillBeginPresentingRoutes(_ v: AVRoutePickerView) {}; public func routePickerViewDidEndPresentingRoutes(_ v: AVRoutePickerView) {} }
open class AVRoutePickerView: UIView {
    open weak var delegate: (any AVRoutePickerViewDelegate)?
    open var activeTintColor: UIColor! = .tintColor, prioritizesVideoDevices = false
    private let button = UIButton(type: .system)
    public override init(frame: CGRect) {
        super.init(frame: frame)
        button.setImage(UIImage(systemName: "airplayaudio"), for: .normal)
        button.accessibilityLabel = "AirPlay"
        button.addAction(UIAction { _ in unready("the list of what else could play it (AVRoutePickerView)") as Void }, for: .touchUpInside)
        addSubview(button)
    }
    public required init?(coder: NSCoder) { nil }
    open override func layoutSubviews() { super.layoutSubviews(); button.frame = bounds }
}
@MainActor @preconcurrency public protocol AVPictureInPictureControllerDelegate: NSObjectProtocol {
    func pictureInPictureControllerWillStartPictureInPicture(_ c: AVPictureInPictureController)
    func pictureInPictureControllerDidStartPictureInPicture(_ c: AVPictureInPictureController)
    func pictureInPictureController(_ c: AVPictureInPictureController, failedToStartPictureInPictureWithError e: any Error)
    func pictureInPictureControllerWillStopPictureInPicture(_ c: AVPictureInPictureController)
    func pictureInPictureControllerDidStopPictureInPicture(_ c: AVPictureInPictureController)
    func pictureInPictureController(_ c: AVPictureInPictureController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler f: @escaping (Bool) -> Void)
}
extension AVPictureInPictureControllerDelegate {
    public func pictureInPictureControllerWillStartPictureInPicture(_ c: AVPictureInPictureController) {}
    public func pictureInPictureControllerDidStartPictureInPicture(_ c: AVPictureInPictureController) {}
    public func pictureInPictureController(_ c: AVPictureInPictureController, failedToStartPictureInPictureWithError e: any Error) {}
    public func pictureInPictureControllerWillStopPictureInPicture(_ c: AVPictureInPictureController) {}
    public func pictureInPictureControllerDidStopPictureInPicture(_ c: AVPictureInPictureController) {}
    public func pictureInPictureController(_ c: AVPictureInPictureController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler f: @escaping (Bool) -> Void) { f(false) }
}
/// A phone in the simulator has no picture in the picture.
@MainActor open class AVPictureInPictureController: NSObject {
    public nonisolated class func isPictureInPictureSupported() -> Bool { false }
    public nonisolated class var pictureInPictureButtonStartImage: UIImage { UIImage(systemName: "pip.enter")! }
    public nonisolated class var pictureInPictureButtonStopImage: UIImage { UIImage(systemName: "pip.exit")! }
    open weak var delegate: (any AVPictureInPictureControllerDelegate)?
    /// What the small window shows
    public final class ContentSource: NSObject {
        public let playerLayer: AVPlayerLayer?, sampleBufferDisplayLayer: AVSampleBufferDisplayLayer?, activeVideoCallContentViewController: AVPictureInPictureVideoCallViewController?
        public private(set) weak var sampleBufferPlaybackDelegate: (any AVPictureInPictureSampleBufferPlaybackDelegate)?, activeVideoCallSourceView: UIView?
        public init(playerLayer l: AVPlayerLayer) { (playerLayer, sampleBufferDisplayLayer, activeVideoCallContentViewController) = (l, nil, nil) }
        public init(sampleBufferDisplayLayer l: AVSampleBufferDisplayLayer, playbackDelegate d: any AVPictureInPictureSampleBufferPlaybackDelegate) { (playerLayer, sampleBufferDisplayLayer, activeVideoCallContentViewController, sampleBufferPlaybackDelegate) = (nil, l, nil, d) }
        public init(activeVideoCallSourceView v: UIView, contentViewController c: AVPictureInPictureVideoCallViewController) { (playerLayer, sampleBufferDisplayLayer, activeVideoCallContentViewController, activeVideoCallSourceView) = (nil, nil, c, v) }
    }
    open var contentSource: ContentSource?
    open var playerLayer: AVPlayerLayer { contentSource?.playerLayer ?? AVPlayerLayer() }
    open var canStartPictureInPictureAutomaticallyFromInline = false, requiresLinearPlayback = false
    public init?(playerLayer: AVPlayerLayer) { return nil }
    public init(contentSource c: ContentSource) { contentSource = c; super.init() }
    open var isPictureInPicturePossible: Bool { false }
    open var isPictureInPictureActive: Bool { false }
    open var isPictureInPictureSuspended: Bool { false }
    open func invalidatePlaybackState() {}
    /// It isn't possible, which isPictureInPicturePossible says.
    open func startPictureInPicture() {}
    open func stopPictureInPicture() {}
}
open class AVPictureInPictureVideoCallViewController: UIViewController {}
@MainActor @preconcurrency public protocol AVPictureInPictureSampleBufferPlaybackDelegate: NSObjectProtocol {
    func pictureInPictureController(_ c: AVPictureInPictureController, setPlaying: Bool)
    func pictureInPictureControllerTimeRangeForPlayback(_ c: AVPictureInPictureController) -> CMTimeRange
    func pictureInPictureControllerIsPlaybackPaused(_ c: AVPictureInPictureController) -> Bool
    func pictureInPictureController(_ c: AVPictureInPictureController, didTransitionToRenderSize: CMVideoDimensions)
    func pictureInPictureController(_ c: AVPictureInPictureController, skipByInterval: CMTime, completion: @escaping () -> Void)
    func pictureInPictureControllerShouldProhibitBackgroundAudioPlayback(_ c: AVPictureInPictureController) -> Bool
}
extension AVPictureInPictureSampleBufferPlaybackDelegate { public func pictureInPictureControllerShouldProhibitBackgroundAudioPlayback(_ c: AVPictureInPictureController) -> Bool { false } }
