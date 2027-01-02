@_spi(Modules) import AVFAudio
import CoreGraphics
import Foundation

// A player goes along what it plays by the clock, as far as its item says that it is long. Nothing is heard of it.

open class AVAudioMixInputParameters: NSObject, @unchecked Sendable { open var trackID: Int32 = 0 }
open class AVAudioMix: NSObject, @unchecked Sendable { open var inputParameters: [AVAudioMixInputParameters] { [] }; public override init() { super.init() } }
public final class AVPlayerItemErrorLogEvent: NSObject { public let errorStatusCode = 0, errorDomain = "", errorComment: String? = nil }
public final class AVPlayerItemErrorLog: NSObject { public let events: [AVPlayerItemErrorLogEvent] = [] }
public let AVPlayerItemFailedToPlayToEndTimeErrorKey = "AVPlayerItemFailedToPlayToEndTimeErrorKey"
@_foreign public struct AVAudioTimePitchAlgorithm: NamedText, Hashable, Sendable { public let rawValue: String; public static let timeDomain = Self(rawValue: "TimeDomain"), spectral = Self(rawValue: "Spectral"), varispeed = Self(rawValue: "Varispeed") }

open class AVPlayerItem: NSObject, @unchecked Sendable {
    @_foreign public enum Status: Int, Sendable { case unknown, readyToPlay, failed }
    public let asset: AVAsset
    public init(asset: AVAsset) { self.asset = asset }
    public convenience init(url: URL) { self.init(asset: AVURLAsset(url: url)) }
    /// One whose film somebody else has read already
    @_spi(Modules) public init(_ known: Film, of url: URL) { (asset, film, asked, status) = (AVURLAsset(url: url), known, true, .readyToPlay) }
    /// The player it is in.
    @MainActor weak var player: AVPlayer?
    private var film: Film?, asked = false
    open override var description: String { "<\(super.description.dropFirst().dropLast()), asset = \(asset)>" }
    open private(set) var status = Status.unknown
    open private(set) var error: (any Error)?
    open var duration: CMTime { film?.duration ?? .indefinite }
    open var presentationSize: CGSize { film?.size ?? .zero }
    open var loadedTimeRanges: [NSValue] { film.map { [NSValue.timeRange(CMTimeRange(start: .zero, duration: $0.duration))] } ?? [] }
    open var isPlaybackLikelyToKeepUp: Bool { film != nil }
    open var isPlaybackBufferEmpty: Bool { film == nil }
    open var preferredForwardBufferDuration: TimeInterval = 0
    open var audioTimePitchAlgorithm = AVAudioTimePitchAlgorithm.timeDomain
    var hasPicture: Bool { film?.tracks.contains { $0.type == .video } ?? false }
    /// Where it is to begin, if somebody said so before its turn came
    var begins = CMTime.zero
    open func currentTime() -> CMTime { MainActor.assumeIsolated { player?.currentItem === self ? player!.currentTime() : begins } }
    open func seek(to t: CMTime, completionHandler f: ((Bool) -> Void)?) { MainActor.assumeIsolated { if let p = player, p.currentItem === self { p.seek(to: t) { f?($0) } } else { begins = t; f?(true) } } }
    open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime, completionHandler f: ((Bool) -> Void)?) { seek(to: t, completionHandler: f) }
    @discardableResult open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) async -> Bool { await withCheckedContinuation { c in seek(to: t) { c.resume(returning: $0) } } }
    @discardableResult open func seek(to t: CMTime) async -> Bool { await withCheckedContinuation { c in seek(to: t) { c.resume(returning: $0) } } }
    open func cancelPendingSeeks() {}
    open func errorLog() -> AVPlayerItemErrorLog? { nil }
    /// Reads what it is made of, once a player has it.
    @MainActor func start() {
        guard !asked else { return }
        asked = true
        Task { @MainActor [self] in
            var found: Film?, wrong: (any Error)?
            do { let f = try await asset.film(); if f.isPlayable { found = f } else { wrong = AVError(.decoderNotFound) } } catch { wrong = error }
            let was = (status, duration, presentationSize, loadedTimeRanges, isPlaybackLikelyToKeepUp, isPlaybackBufferEmpty)
            (film, error, status) = (found, wrong, found == nil ? .failed : .readyToPlay)
            if found != nil {
                changed(\AVPlayerItem.duration, from: was.1, to: duration)
                changed(\AVPlayerItem.presentationSize, from: was.2, to: presentationSize)
                changed(\AVPlayerItem.loadedTimeRanges, from: was.3, to: loadedTimeRanges)
                changed(\AVPlayerItem.isPlaybackLikelyToKeepUp, from: was.4, to: isPlaybackLikelyToKeepUp)
                changed(\AVPlayerItem.isPlaybackBufferEmpty, from: was.5, to: isPlaybackBufferEmpty)
            }
            changed(\AVPlayerItem.status, from: was.0, to: status)
            if let player, player.currentItem === self { player.follow() }
        }
    }
    public static let didPlayToEndTimeNotification = Notification.Name("AVPlayerItemDidPlayToEndTimeNotification"), failedToPlayToEndTimeNotification = Notification.Name("AVPlayerItemFailedToPlayToEndTimeNotification"), playbackStalledNotification = Notification.Name("AVPlayerItemPlaybackStalledNotification"), newErrorLogEntryNotification = Notification.Name("AVPlayerItemNewErrorLogEntryNotification")
}

@MainActor open class AVPlayer: NSObject {
    @_foreign public enum TimeControlStatus: Int, Sendable { case paused, waitingToPlayAtSpecifiedRate, playing }
    @_foreign public enum Status: Int, Sendable { case unknown, readyToPlay, failed }
    @_foreign public enum ActionAtItemEnd: Int, Sendable { case advance, pause, none }
    @_foreign public struct WaitingReason: NamedText, Hashable, Sendable { public let rawValue: String; public static let toMinimizeStalls = Self(rawValue: "AVPlayerWaitingToMinimizeStallsReason"), noItemToPlay = Self(rawValue: "AVPlayerWaitingWithNoItemToPlayReason"), evaluatingBufferingRate = Self(rawValue: "AVPlayerWaitingWhileEvaluatingBufferingRateReason") }
    private final class Watch: NSObject { let every: Double, queue: DispatchQueue, tell: @Sendable (CMTime) -> Void; var timer: Timer?; init(_ e: Double, _ q: DispatchQueue, _ t: @escaping @Sendable (CMTime) -> Void) { (every, queue, tell) = (e, q, t) } }
    /// Where it was the last time that it began, stopped or went elsewhere, and when that was.
    private var place = 0.0, since = 0.0, speed: Float = 0, ending: Timer?, watches: [Watch] = []

    public nonisolated override init() { super.init() }
    public init(playerItem: AVPlayerItem?) { currentItem = playerItem; super.init(); if playerItem != nil { wakes() }; playerItem?.player = self; playerItem?.start() }
    public convenience init(url: URL) { self.init(playerItem: AVPlayerItem(url: url)) }
    open private(set) var currentItem: AVPlayerItem? { didSet { changed(\AVPlayer.currentItem, from: oldValue, to: currentItem) } }
    /// Who watches its rate hears of that before what comes of it.
    open override class func automaticallyNotifiesObservers(forKey key: String) -> Bool { key != "rate" && super.automaticallyNotifiesObservers(forKey: key) }
    /// What plays for it is another program, which has to be there first: it says what it was told once more then.
    private func wakes() {
        if status != .unknown || isWaking { return }
        isWaking = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            changed(\AVPlayer.actionAtItemEnd, from: actionAtItemEnd, to: actionAtItemEnd)
            status = .readyToPlay
            changed(\AVPlayer.status, from: .unknown, to: status)
            changed(\AVPlayer.isMuted, from: isMuted, to: isMuted)
            changed(\AVPlayer.volume, from: volume, to: volume)
        }
    }
    private var isWaking = false
    open func replaceCurrentItem(with i: AVPlayerItem?) {
        guard i !== currentItem else { return }
        if i != nil { wakes() }
        let was = timeControlStatus
        defer { if was == timeControlStatus { changed(\AVPlayer.timeControlStatus, from: was, to: was) } }
        currentItem?.player = nil
        (place, since) = (i.map { $0.begins.isNumeric ? $0.begins.seconds : 0 } ?? 0, 0)
        currentItem = i
        i?.player = self
        i?.start()
        follow()
    }
    open private(set) var timeControlStatus = TimeControlStatus.paused { didSet { if oldValue != timeControlStatus { changed(\AVPlayer.timeControlStatus, from: oldValue, to: timeControlStatus) } } }
    open private(set) var reasonForWaitingToPlay: WaitingReason?
    open var rate: Float {
        get { speed }
        set {
            guard newValue != speed else { return }
            stay()
            let was = speed
            speed = newValue
            changed(\AVPlayer.rate, from: was, to: newValue)
            follow()
        }
    }
    open var defaultRate: Float = 1, volume: Float = 1, isMuted = false, actionAtItemEnd = ActionAtItemEnd.pause, automaticallyWaitsToMinimizeStalling = true, allowsExternalPlayback = true, preventsDisplaySleepDuringVideoPlayback = true
    open private(set) var status = Status.unknown
    open var error: (any Error)? { nil }
    open func play() { rate = defaultRate }
    open func pause() { rate = 0 }
    open func playImmediately(atRate r: Float) { rate = r }

    private static func now() -> Double { ProcessInfo.processInfo.systemUptime }
    private var length: Double { let d = currentItem?.duration ?? .zero; return d.isNumeric ? d.seconds : .infinity }
    private var seconds: Double { timeControlStatus == .playing ? max(0, min(length, place + (Self.now() - since) * Double(speed))) : place }
    /// Keeps the place it is at, from which it goes on.
    private func stay() { (place, since) = (seconds, Self.now()) }
    open func currentTime() -> CMTime { let t = seconds; return t == 0 ? .zero : CMTime(seconds: t, preferredTimescale: 1_000_000_000) }
    /// Goes along as it was asked to and as its item lets it.
    func follow() {
        stay()
        ending?.invalidate()
        ending = nil
        for w in watches { w.timer?.invalidate(); w.timer = nil }
        switch (speed != 0, currentItem?.status) {
        case (false, _): (reasonForWaitingToPlay, timeControlStatus) = (nil, .paused)
        case (true, nil): (reasonForWaitingToPlay, timeControlStatus) = (.noItemToPlay, .waitingToPlayAtSpecifiedRate)
        case (true, .readyToPlay):
            (reasonForWaitingToPlay, timeControlStatus) = (nil, .playing)
            let left = (speed > 0 ? length - place : place) / Double(abs(speed))
            if left.isFinite { ending = after(left, false) { $0.end() } }
            for w in watches { watch(w) }
        case (true, _): (reasonForWaitingToPlay, timeControlStatus) = (.evaluatingBufferingRate, .waitingToPlayAtSpecifiedRate)
        }
        tell()
    }
    private func after(_ s: Double, _ again: Bool, _ f: @escaping @MainActor (AVPlayer) -> Void) -> Timer {
        let t = Timer(timeInterval: max(0.001, s), repeats: again) { [weak self] t in MainActor.assumeIsolated { if let self { f(self) } else { t.invalidate() } } }
        RunLoop.main.add(t, forMode: .common)
        return t
    }
    private func end() {
        guard let item = currentItem else { return }
        (place, since) = (speed > 0 ? length : 0, Self.now())
        let goesOn = actionAtItemEnd == .advance && place > 0 && follows()
        if !goesOn, actionAtItemEnd != .none { rate = 0 }
        if goesOn || place > 0 { NotificationCenter.default.post(name: AVPlayerItem.didPlayToEndTimeNotification, object: item) }
    }
    /// Takes what comes after this one, if something does.
    func follows() -> Bool { false }
    open func seek(to t: CMTime) { seek(to: t, completionHandler: { _ in }) }
    open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) { seek(to: t) }
    open func seek(to t: CMTime, completionHandler: @escaping (Bool) -> Void) {
        (place, since) = (max(0, min(length, t.flags.contains(.positiveInfinity) ? length : t.isNumeric ? t.seconds : 0)), Self.now())
        follow()
        RunLoop.main.perform(inModes: [.common]) { completionHandler(true) }
    }
    open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime, completionHandler: @escaping (Bool) -> Void) { seek(to: t, completionHandler: completionHandler) }
    @discardableResult open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) async -> Bool { await withCheckedContinuation { c in seek(to: t) { c.resume(returning: $0) } } }

    /// Told as often as is asked while it plays, and when it begins, stops or goes elsewhere.
    open func addPeriodicTimeObserver(forInterval i: CMTime, queue: DispatchQueue?, using f: @escaping @Sendable (CMTime) -> Void) -> Any {
        let w = Watch(i.seconds, queue ?? .main, f)
        watches.append(w)
        if timeControlStatus == .playing { watch(w) }
        return w
    }
    open func removeTimeObserver(_ o: Any) { if let w = o as? Watch { w.timer?.invalidate(); watches.removeAll { $0 === w } } }
    private func watch(_ w: Watch) { w.timer = after(w.every / Double(abs(speed)), true) { $0.tell(w) } }
    private func tell(_ only: Watch? = nil) {
        let t = currentTime()
        for w in watches where only == nil || w === only { let f = w.tell; w.queue.async { f(t) } }
    }
}

/// Plays one after the other.
@MainActor open class AVQueuePlayer: AVPlayer {
    private var queue: [AVPlayerItem] = []
    fileprivate weak var looper: AVPlayerLooper?
    @MainActor public override init() { super.init(); actionAtItemEnd = .advance }
    public override init(playerItem i: AVPlayerItem?) { queue = i.map { [$0] } ?? []; super.init(playerItem: i); actionAtItemEnd = .advance }
    public init(items: [AVPlayerItem]) { queue = items; super.init(playerItem: items.first); actionAtItemEnd = .advance }
    public convenience init(url: URL) { self.init(playerItem: AVPlayerItem(url: url)) }
    open func items() -> [AVPlayerItem] { queue }
    open func advanceToNextItem() { _ = follows() }
    override func follows() -> Bool {
        if !queue.isEmpty { queue.removeFirst() }
        looper?.goesOn(self)
        super.replaceCurrentItem(with: queue.first)
        return !queue.isEmpty
    }
    open override func replaceCurrentItem(with i: AVPlayerItem?) { if !queue.isEmpty { queue.removeFirst() }; if let i { queue.insert(i, at: 0) }; super.replaceCurrentItem(with: i) }
    open func canInsert(_ i: AVPlayerItem, after: AVPlayerItem?) -> Bool { !queue.contains { $0 === i } && (after == nil || queue.contains { $0 === after }) }
    open func insert(_ i: AVPlayerItem, after: AVPlayerItem?) {
        queue.insert(i, at: after.flatMap { a in queue.firstIndex { $0 === a } }.map { $0 + 1 } ?? queue.count)
        if queue.count == 1 { super.replaceCurrentItem(with: i) }
    }
    open func remove(_ i: AVPlayerItem) { if queue.first === i { advanceToNextItem() } else { queue.removeAll { $0 === i } } }
    open func removeAllItems() { queue = []; super.replaceCurrentItem(with: nil) }
}
/// Plays an item again and again, each time another that is made like it.
@MainActor open class AVPlayerLooper: NSObject {
    @_foreign("AVPlayerLooperStatus") public nonisolated enum Status: Int, Sendable { case unknown, ready, failed, cancelled }
    @_foreign("AVPlayerLooperItemOrdering") public nonisolated enum ItemOrdering: Int, Sendable { case loopingItemsPrecedeExistingItems, loopingItemsFollowExistingItems }
    private let item: AVPlayerItem
    private weak var player: AVQueuePlayer?
    open private(set) var loopingPlayerItems: [AVPlayerItem] = [], loopCount = 0, status = Status.ready
    open var error: (any Error)? { nil }
    public init(player p: AVQueuePlayer, templateItem i: AVPlayerItem, timeRange r: CMTimeRange = .invalid, existingItemsOrdering: ItemOrdering = .loopingItemsPrecedeExistingItems) {
        if r.isValid { unready("an AVPlayerLooper of a part of its item") }
        (item, player) = (i, p)
        super.init()
        loopingPlayerItems = (0..<3).map { _ in AVPlayerItem(asset: i.asset) }
        p.looper = self
        p.removeAllItems()
        for one in loopingPlayerItems { p.insert(one, after: nil) }
    }
    fileprivate func goesOn(_ p: AVQueuePlayer) { guard status == .ready else { return }; loopCount += 1; let next = AVPlayerItem(asset: item.asset); loopingPlayerItems.removeFirst(); loopingPlayerItems.append(next); p.insert(next, after: nil) }
    open func disableLooping() { status = .cancelled }
}

@MainActor @preconcurrency open class AVPlayerLayer: CALayer, @unchecked Sendable {
    open var player: AVPlayer? { didSet { setNeedsDisplay() } }
    open var videoGravity = AVLayerVideoGravity.resizeAspect, pixelBufferAttributes: [String: Any]?
    public override init() { super.init() }
    public override init(layer: Any) { super.init(layer: layer) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(player p: AVPlayer?) { self.init(); player = p }
    private var hasPicture: Bool { player?.currentItem?.hasPicture ?? false }
    open override func paint(into list: DisplayList, scale: CGFloat) { if hasPicture { unready("the picture of an AVPlayer") } }
    open var isReadyForDisplay: Bool { hasPicture }
    open var videoRect: CGRect {
        guard hasPicture, let s = player?.currentItem?.presentationSize, s.width > 0, s.height > 0 else { return .zero }
        if videoGravity == .resize { return bounds }
        let (x, y) = (bounds.width / s.width, bounds.height / s.height), k = videoGravity == .resizeAspect ? min(x, y) : max(x, y)
        return CGRect(x: bounds.midX - s.width * k / 2, y: bounds.midY - s.height * k / 2, width: s.width * k, height: s.height * k)
    }
}
extension NSNotification.Name {
    public static let AVPlayerItemDidPlayToEndTime = AVPlayerItem.didPlayToEndTimeNotification, AVPlayerItemFailedToPlayToEndTime = AVPlayerItem.failedToPlayToEndTimeNotification, AVPlayerItemPlaybackStalled = NSNotification.Name("AVPlayerItemPlaybackStalledNotification")
    public static let AVPlayerItemNewAccessLogEntry = NSNotification.Name("AVPlayerItemNewAccessLogEntryNotification"), AVPlayerItemNewErrorLogEntry = NSNotification.Name("AVPlayerItemNewErrorLogEntryNotification")
}
