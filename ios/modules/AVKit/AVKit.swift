@_exported import AVFoundation
@_exported import UIKit
import SwiftUI

// A player with its controls. It goes along what it plays by the clock; its picture is black and nobody hears it, and the console says so
// once. Where the controls are, and how they look, is ours: it wasn't compared with Apple's yet.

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
    public static let systemDefaultSpeeds = [AVPlaybackSpeed(rate: 0.5, localizedName: "Half Speed"), AVPlaybackSpeed(rate: 1, localizedName: "Normal"), AVPlaybackSpeed(rate: 1.25, localizedName: "1.25× Speed"), AVPlaybackSpeed(rate: 1.5, localizedName: "1.5× Speed"), AVPlaybackSpeed(rate: 2, localizedName: "Double Speed")]
}

open class AVPlayerViewController: UIViewController {
    open var player: AVPlayer? { didSet { if player !== oldValue { controls.follow(player) } } }
    open var showsPlaybackControls = true { didSet { controls.isOff = !showsPlaybackControls } }
    open var videoGravity = AVLayerVideoGravity.resizeAspect
    open weak var delegate: (any AVPlayerViewControllerDelegate)?
    open var allowsPictureInPicturePlayback = true, canStartPictureInPictureAutomaticallyFromInline = false, requiresLinearPlayback = false, updatesNowPlayingInfoCenter = true, entersFullScreenWhenPlaybackBegins = false, exitsFullScreenWhenPlaybackEnds = false, allowsVideoFrameAnalysis = true, showsTimecodes = false
    open var speeds = AVPlaybackSpeed.systemDefaultSpeeds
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
    private let controls = Controls()
    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        for v in [contentOverlayView!, controls] { v.frame = view.bounds; v.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(v) }
        controls.close = { [weak self] in self?.dismiss(animated: true) }
    }
    open override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); controls.hasClose = presentingViewController != nil && parent == nil }
    open override var prefersStatusBarHidden: Bool { presentingViewController != nil && parent == nil }
}

/// A button in the middle, ones that skip beside it, and the time below. They go by themselves a while after it began to play, and a finger has them again.
private final class Controls: UIView {
    private let play = UIButton(type: .system), back = UIButton(type: .system), ahead = UIButton(type: .system), out = UIButton(type: .system), mute = UIButton(type: .system)
    private let bar = UISlider(), gone = UILabel(), left = UILabel()
    private weak var player: AVPlayer?
    private var watch: Any?, seen: [NSKeyValueObservation] = [], hiding: Timer?
    var close: () -> Void = {}
    var hasClose = false { didSet { out.isHidden = !hasClose } }
    var isOff = false { didSet { isHidden = isOff } }
    override init(frame: CGRect) {
        super.init(frame: frame)
        for (b, name, word, size) in [(play, "play.fill", "Play", 34.0), (back, "gobackward.10", "Skip Backward", 24), (ahead, "goforward.10", "Skip Forward", 24), (out, "xmark", "Close", 17), (mute, "speaker.wave.2.fill", "Mute", 17)] {
            b.tintColor = .white
            b.setImage(UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: .semibold)), for: .normal)
            b.accessibilityLabel = word
            addSubview(b)
        }
        out.isHidden = true
        for l in [gone, left] { l.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium); l.textColor = .white; addSubview(l) }
        left.textAlignment = .right
        (bar.minimumTrackTintColor, bar.maximumTrackTintColor) = (.white, UIColor(white: 1, alpha: 0.3))
        bar.accessibilityLabel = "Current position"
        addSubview(bar)
        play.addAction(UIAction { [weak self] _ in self?.turn() }, for: .touchUpInside)
        back.addAction(UIAction { [weak self] _ in self?.go(-skip) }, for: .touchUpInside)
        ahead.addAction(UIAction { [weak self] _ in self?.go(skip) }, for: .touchUpInside)
        out.addAction(UIAction { [weak self] _ in self?.close() }, for: .touchUpInside)
        mute.addAction(UIAction { [weak self] _ in self?.player?.isMuted.toggle(); self?.tell() }, for: .touchUpInside)
        bar.addAction(UIAction { [weak self] _ in if let self, let n = length { player?.seek(to: CMTime(seconds: Double(bar.value) * n, preferredTimescale: 600)); stay() } }, for: .valueChanged)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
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
            seen = [p.observe(\.timeControlStatus) { [weak self] _, _ in MainActor.assumeIsolated { self?.tell(); self?.stay() } }, p.observe(\.currentItem?.status) { [weak self] _, _ in MainActor.assumeIsolated { self?.tell() } }]
            _noted("a film's picture isn't drawn and its sound isn't heard: a player is black and goes along its film by the clock")
        }
        tell()
    }
    private static func words(_ s: Double) -> String { let n = Int(s.rounded(.down)); return n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60) }
    private func tell() {
        let on = player.map { $0.timeControlStatus != .paused } ?? false, at = player?.currentTime().seconds ?? 0, still = UIImage.SymbolConfiguration(pointSize: 34, weight: .semibold)
        play.setImage(UIImage(systemName: on ? "pause.fill" : "play.fill", withConfiguration: still), for: .normal)
        play.accessibilityLabel = on ? "Pause" : "Play"
        mute.setImage(UIImage(systemName: player?.isMuted == true ? "speaker.slash.fill" : "speaker.wave.2.fill"), for: .normal)
        mute.accessibilityLabel = player?.isMuted == true ? "Unmute" : "Mute"
        gone.text = length == nil ? "--:--" : Self.words(at)
        left.text = length.map { "-" + Self.words(max(0, $0 - at)) } ?? "--:--"
        if !bar.isTracking { bar.value = Float(length.map { at / $0 } ?? 0) }
        bar.isEnabled = length != nil
    }
    private func turn() {
        guard let player else { return }
        if player.timeControlStatus != .paused { return player.pause() }
        // From its end it begins again.
        if let n = length, player.currentTime().seconds >= n { player.seek(to: .zero) }
        player.play()
    }
    private func go(_ by: Double) { guard let player else { return }; player.seek(to: CMTime(seconds: max(0, player.currentTime().seconds + by), preferredTimescale: 600)); stay() }
    private var parts: [UIView] { [play, back, ahead, out, mute, bar, gone, left] }
    private func show(_ on: Bool) { UIView.animate(withDuration: 0.25) { self.parts.forEach { $0.alpha = on ? 1 : 0 } } }
    /// Seen again, and gone three seconds later if it plays.
    private func stay() {
        show(true)
        hiding?.invalidate()
        guard player.map({ $0.timeControlStatus == .playing }) ?? false else { return }
        hiding = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.show(false) } }
    }
    @objc private func tapped() { if play.alpha < 1 { stay() } else if player?.timeControlStatus == .playing { hiding?.invalidate(); show(false) } }
    override func layoutSubviews() {
        super.layoutSubviews()
        let r = bounds.inset(by: safeAreaInsets), c = CGPoint(x: bounds.midX, y: bounds.midY)
        play.frame = CGRect(x: c.x - 30, y: c.y - 30, width: 60, height: 60)
        back.frame = CGRect(x: c.x - 30 - 74, y: c.y - 25, width: 50, height: 50)
        ahead.frame = CGRect(x: c.x + 30 + 24, y: c.y - 25, width: 50, height: 50)
        out.frame = CGRect(x: r.minX + 12, y: r.minY + 8, width: 44, height: 44)
        mute.frame = CGRect(x: r.maxX - 56, y: r.minY + 8, width: 44, height: 44)
        gone.frame = CGRect(x: r.minX + 16, y: r.maxY - 20, width: 80, height: 15)
        left.frame = CGRect(x: r.maxX - 96, y: r.maxY - 20, width: 80, height: 15)
        bar.frame = CGRect(x: r.minX + 16, y: r.maxY - 50, width: r.width - 32, height: 28)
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
    public let playerLayer: AVPlayerLayer
    open var canStartPictureInPictureAutomaticallyFromInline = false, requiresLinearPlayback = false
    public init?(playerLayer: AVPlayerLayer) { return nil }
    open var isPictureInPicturePossible: Bool { false }
    open var isPictureInPictureActive: Bool { false }
    open var isPictureInPictureSuspended: Bool { false }
    open func startPictureInPicture() {}
    open func stopPictureInPicture() {}
}
