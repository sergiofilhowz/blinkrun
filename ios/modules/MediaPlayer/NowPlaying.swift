import AVFoundation
@_exported import Foundation
@_exported import UIKit

// What plays now, as the lock screen and a headset know it. There is neither here, so what an app says stays what it said, and nobody presses a button.

public let MPNowPlayingInfoPropertyElapsedPlaybackTime = "MPNowPlayingInfoPropertyElapsedPlaybackTime", MPNowPlayingInfoPropertyPlaybackRate = "MPNowPlayingInfoPropertyPlaybackRate", MPNowPlayingInfoPropertyDefaultPlaybackRate = "MPNowPlayingInfoPropertyDefaultPlaybackRate", MPNowPlayingInfoPropertyPlaybackQueueIndex = "MPNowPlayingInfoPropertyPlaybackQueueIndex", MPNowPlayingInfoPropertyPlaybackQueueCount = "MPNowPlayingInfoPropertyPlaybackQueueCount", MPNowPlayingInfoPropertyChapterNumber = "MPNowPlayingInfoPropertyChapterNumber", MPNowPlayingInfoPropertyChapterCount = "MPNowPlayingInfoPropertyChapterCount", MPNowPlayingInfoPropertyIsLiveStream = "MPNowPlayingInfoPropertyIsLiveStream", MPNowPlayingInfoPropertyAvailableLanguageOptions = "MPNowPlayingInfoPropertyAvailableLanguageOptions", MPNowPlayingInfoPropertyCurrentLanguageOptions = "MPNowPlayingInfoPropertyCurrentLanguageOptions", MPNowPlayingInfoPropertyExternalContentIdentifier = "MPNowPlayingInfoPropertyExternalContentIdentifier", MPNowPlayingInfoPropertyExternalUserProfileIdentifier = "MPNowPlayingInfoPropertyExternalUserProfileIdentifier", MPNowPlayingInfoPropertyServiceIdentifier = "MPNowPlayingInfoPropertyServiceIdentifier", MPNowPlayingInfoPropertyPlaybackProgress = "MPNowPlayingInfoPropertyPlaybackProgress", MPNowPlayingInfoPropertyMediaType = "MPNowPlayingInfoPropertyMediaType", MPNowPlayingInfoPropertyAssetURL = "MPNowPlayingInfoPropertyAssetURL", MPNowPlayingInfoPropertyCurrentPlaybackDate = "MPNowPlayingInfoPropertyCurrentPlaybackDate", MPNowPlayingInfoPropertyAdTimeRanges = "MPNowPlayingInfoPropertyAdTimeRanges", MPNowPlayingInfoPropertyCreditsStartTime = "MPNowPlayingInfoPropertyCreditsStartTime", MPNowPlayingInfoPropertyExcludeFromSuggestions = "MPNowPlayingInfoPropertyExcludeFromSuggestions", MPNowPlayingInfoPropertyInternationalStandardRecordingCode = "MPNowPlayingInfoPropertyInternationalStandardRecordingCode", MPNowPlayingInfoCollectionIdentifier = "MPNowPlayingInfoCollectionIdentifier"
@_foreign public enum MPNowPlayingPlaybackState: UInt, Sendable { case unknown, playing, paused, stopped, interrupted }
@_foreign public enum MPNowPlayingInfoMediaType: UInt, Sendable { case none, audio, video }
@_foreign public enum MPNowPlayingInfoLanguageOptionType: UInt, Sendable { case audible, legible }
open class MPNowPlayingInfoCenter: NSObject, @unchecked Sendable {
    private static let one = MPNowPlayingInfoCenter()
    fileprivate override init() { super.init() }
    open class func `default`() -> MPNowPlayingInfoCenter { one }
    /// Measured: a cover is drawn as large as it is as soon as it is told.
    open var nowPlayingInfo: [String: Any]? { didSet { if let a = nowPlayingInfo?[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork { _ = a.image(at: a.bounds.size) } } }
    /// Only a Mac heeds it: a phone knows by the sound whether something plays.
    open var playbackState = MPNowPlayingPlaybackState.unknown
}
open class MPNowPlayingInfoLanguageOption: NSObject, @unchecked Sendable {
    public let languageOptionType: MPNowPlayingInfoLanguageOptionType, languageTag: String?, languageOptionCharacteristics: [String]?, displayName: String?, identifier: String?
    public init(type: MPNowPlayingInfoLanguageOptionType, languageTag: String, characteristics: [String]?, displayName: String, identifier: String) { (languageOptionType, self.languageTag, languageOptionCharacteristics, self.displayName, self.identifier) = (type, languageTag, characteristics, displayName, identifier) }
    open func isAutomaticLegibleLanguageOption() -> Bool { languageOptionType == .legible && languageTag == nil }
    open func isAutomaticAudibleLanguageOption() -> Bool { languageOptionType == .audible && languageTag == nil }
}
open class MPNowPlayingInfoLanguageOptionGroup: NSObject, @unchecked Sendable {
    public let languageOptions: [MPNowPlayingInfoLanguageOption], defaultLanguageOption: MPNowPlayingInfoLanguageOption?, allowEmptySelection: Bool
    public init(languageOptions: [MPNowPlayingInfoLanguageOption], defaultLanguageOption: MPNowPlayingInfoLanguageOption?, allowEmptySelection: Bool) { (self.languageOptions, self.defaultLanguageOption, self.allowEmptySelection) = (languageOptions, defaultLanguageOption, allowEmptySelection) }
}
/// Players that share one place on the lock screen
@MainActor @objc public protocol MPNowPlayingSessionDelegate: NSObjectProtocol {
    @objc optional func nowPlayingSessionDidChangeActive(_ s: MPNowPlayingSession)
    @objc optional func nowPlayingSessionDidChangeCanBecomeActive(_ s: MPNowPlayingSession)
}
@MainActor open class MPNowPlayingSession: NSObject {
    open private(set) var players: [AVPlayer]
    open weak var delegate: (any MPNowPlayingSessionDelegate)?
    open var automaticallyPublishesNowPlayingInfo = false
    public let nowPlayingInfoCenter = MPNowPlayingInfoCenter(), remoteCommandCenter = MPRemoteCommandCenter()
    open private(set) var isActive = false
    open var canBecomeActive: Bool { players.contains { $0.rate > 0 } }
    public init(players: [AVPlayer]) { self.players = players; super.init() }
    open func becomeActiveIfPossible(completion f: ((Bool) -> Void)? = nil) {
        let now = canBecomeActive, changed = now != isActive
        isActive = now
        if changed { delegate?.nowPlayingSessionDidChangeActive?(self) }
        f?(now)
    }
    open func addPlayer(_ p: AVPlayer) { if !players.contains(where: { $0 === p }) { players.append(p) } }
    open func removePlayer(_ p: AVPlayer) { players.removeAll { $0 === p } }
}
open class MPMediaItemArtwork: NSObject, @unchecked Sendable {
    public let bounds: CGRect
    private let make: (CGSize) -> UIImage
    public init(boundsSize s: CGSize, requestHandler f: @escaping (CGSize) -> UIImage) { (bounds, make) = (CGRect(origin: .zero, size: s), f) }
    public convenience init(image: UIImage) { self.init(boundsSize: image.size) { _ in image } }
    open var imageCropRect: CGRect { bounds }
    open func image(at s: CGSize) -> UIImage? { make(s) }
}

// MARK: Buttons

@_foreign public enum MPRemoteCommandHandlerStatus: Int, Sendable { case success = 0, noSuchContent = 100, noActionableNowPlayingItem = 110, deviceNotFound = 120, commandFailed = 200 }
@_foreign public enum MPSeekCommandEventType: UInt, Sendable { case beginSeeking, endSeeking }
@_foreign public enum MPShuffleType: Int, Sendable { case off, items, collections }
@_foreign public enum MPRepeatType: Int, Sendable { case off, one, all }
@_foreign public enum MPChangeLanguageOptionSetting: Int, Sendable { case none, nowPlayingItemOnly, permanent }
open class MPRemoteCommand: NSObject, @unchecked Sendable {
    open var isEnabled = true
    private var told: [(who: NSObject, action: Selector?, does: ((MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus)?)] = []
    fileprivate override init() { super.init() }
    open func addTarget(_ t: Any, action: Selector) { if let t = t as? NSObject { told.append((t, action, nil)) } }
    /// Gives what takes it away again.
    open func addTarget(handler: @escaping (MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus) -> Any { let token = NSObject(); told.append((token, nil, handler)); return token }
    open func removeTarget(_ t: Any, action: Selector?) { told.removeAll { $0.who === t as AnyObject && (action == nil || $0.action == action) } }
    open func removeTarget(_ t: Any?) { guard let t else { return told.removeAll() }; removeTarget(t, action: nil) }
}
open class MPSkipIntervalCommand: MPRemoteCommand, @unchecked Sendable { open var preferredIntervals: [NSNumber] = [10] }
open class MPFeedbackCommand: MPRemoteCommand, @unchecked Sendable { open var isActive = false, localizedTitle = "", localizedShortTitle = "" }
open class MPRatingCommand: MPRemoteCommand, @unchecked Sendable { open var minimumRating: Float = 0, maximumRating: Float = 0 }
open class MPChangePlaybackRateCommand: MPRemoteCommand, @unchecked Sendable { open var supportedPlaybackRates: [NSNumber] = [] }
open class MPChangePlaybackPositionCommand: MPRemoteCommand, @unchecked Sendable {}
open class MPChangeShuffleModeCommand: MPRemoteCommand, @unchecked Sendable { open var currentShuffleType = MPShuffleType.off }
open class MPChangeRepeatModeCommand: MPRemoteCommand, @unchecked Sendable { open var currentRepeatType = MPRepeatType.off }
open class MPRemoteCommandEvent: NSObject, @unchecked Sendable { public let command: MPRemoteCommand, timestamp: TimeInterval; init(_ c: MPRemoteCommand) { (command, timestamp) = (c, ProcessInfo.processInfo.systemUptime) } }
open class MPSkipIntervalCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open private(set) var interval: TimeInterval = 0 }
open class MPSeekCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open private(set) var type = MPSeekCommandEventType.beginSeeking }
open class MPRatingCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open private(set) var rating: Float = 0 }
open class MPChangePlaybackRateCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open private(set) var playbackRate: Float = 1 }
open class MPFeedbackCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open private(set) var isNegative = false }
open class MPChangeLanguageOptionCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open var languageOption: MPNowPlayingInfoLanguageOption { MPNowPlayingInfoLanguageOption(type: .audible, languageTag: "", characteristics: nil, displayName: "", identifier: "") }; open private(set) var setting = MPChangeLanguageOptionSetting.none }
open class MPChangePlaybackPositionCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open private(set) var positionTime: TimeInterval = 0 }
open class MPChangeShuffleModeCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open private(set) var shuffleType = MPShuffleType.off, preservesShuffleMode = false }
open class MPChangeRepeatModeCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { open private(set) var repeatType = MPRepeatType.off, preservesRepeatMode = false }
open class MPRemoteCommandCenter: NSObject, @unchecked Sendable {
    private static let one = MPRemoteCommandCenter()
    fileprivate override init() { super.init() }
    open class func shared() -> MPRemoteCommandCenter { one }
    public let pauseCommand = MPRemoteCommand(), playCommand = MPRemoteCommand(), stopCommand = MPRemoteCommand(), togglePlayPauseCommand = MPRemoteCommand(), enableLanguageOptionCommand = MPRemoteCommand(), disableLanguageOptionCommand = MPRemoteCommand()
    public let nextTrackCommand = MPRemoteCommand(), previousTrackCommand = MPRemoteCommand(), seekForwardCommand = MPRemoteCommand(), seekBackwardCommand = MPRemoteCommand(), skipForwardCommand = MPSkipIntervalCommand(), skipBackwardCommand = MPSkipIntervalCommand()
    public let changePlaybackRateCommand = MPChangePlaybackRateCommand(), changePlaybackPositionCommand = MPChangePlaybackPositionCommand(), changeRepeatModeCommand = MPChangeRepeatModeCommand(), changeShuffleModeCommand = MPChangeShuffleModeCommand()
    public let ratingCommand = MPRatingCommand(), likeCommand = MPFeedbackCommand(), dislikeCommand = MPFeedbackCommand(), bookmarkCommand = MPFeedbackCommand()
}

/// Loudness and where the sound goes: a simulator has neither, and nothing is seen there.
@MainActor open class MPVolumeView: UIView {
    open var showsVolumeSlider = true, showsRouteButton = true, volumeWarningSliderImage: UIImage?
    open private(set) var isWirelessRouteActive = false, areWirelessRoutesAvailable = false
    private var pictures: [String: UIImage] = [:]
    private func set(_ i: UIImage?, _ what: String, _ s: UIControl.State) { pictures["\(what) \(s.rawValue)"] = i }
    private func get(_ what: String, _ s: UIControl.State) -> UIImage? { pictures["\(what) \(s.rawValue)"] ?? pictures["\(what) 0"] }
    open func setMinimumVolumeSliderImage(_ i: UIImage?, for s: UIControl.State) { set(i, "least", s) }
    open func setMaximumVolumeSliderImage(_ i: UIImage?, for s: UIControl.State) { set(i, "most", s) }
    open func setVolumeThumbImage(_ i: UIImage?, for s: UIControl.State) { set(i, "thumb", s) }
    open func setRouteButtonImage(_ i: UIImage?, for s: UIControl.State) { set(i, "route", s) }
    open func minimumVolumeSliderImage(for s: UIControl.State) -> UIImage? { get("least", s) }
    open func maximumVolumeSliderImage(for s: UIControl.State) -> UIImage? { get("most", s) }
    open func volumeThumbImage(for s: UIControl.State) -> UIImage? { get("thumb", s) }
    open func routeButtonImage(for s: UIControl.State) -> UIImage? { get("route", s) }
    open func volumeSliderRect(forBounds r: CGRect) -> CGRect { r }
    open func volumeThumbRect(forBounds b: CGRect, volumeSliderRect r: CGRect, value v: Float) -> CGRect { CGRect(x: r.minX + (r.width - 28) * CGFloat(v), y: r.midY - 14, width: 28, height: 28) }
    open func routeButtonRect(forBounds r: CGRect) -> CGRect { .zero }
}
extension Notification.Name { public static let MPVolumeViewWirelessRoutesAvailableDidChange = Self("MPVolumeViewWirelessRoutesAvailableDidChangeNotification"), MPVolumeViewWirelessRouteActiveDidChange = Self("MPVolumeViewWirelessRouteActiveDidChangeNotification") }
