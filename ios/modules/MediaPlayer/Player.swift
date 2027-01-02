import Foundation
import UIKit

// Apple's own player of the person's music. Without the Music app it has nothing to play: a queue stays empty, and it stays stopped.

@_foreign public enum MPMusicPlaybackState: Int, Sendable { case stopped, playing, paused, interrupted, seekingForward, seekingBackward }
@_foreign public enum MPMusicRepeatMode: Int, Sendable { case `default`, none, one, all }
@_foreign public enum MPMusicShuffleMode: Int, Sendable { case `default`, off, songs, albums }
public protocol MPMediaPlayback: AnyObject {
    func prepareToPlay()
    var isPreparedToPlay: Bool { get }
    func play()
    func pause()
    func stop()
    var currentPlaybackTime: TimeInterval { get set }
    var currentPlaybackRate: Float { get set }
    func beginSeekingForward()
    func beginSeekingBackward()
    func endSeeking()
}
extension Notification.Name {
    public static let MPMusicPlayerControllerPlaybackStateDidChange = Self("MPMusicPlayerControllerPlaybackStateDidChangeNotification"), MPMusicPlayerControllerNowPlayingItemDidChange = Self("MPMusicPlayerControllerNowPlayingItemDidChangeNotification"), MPMusicPlayerControllerVolumeDidChange = Self("MPMusicPlayerControllerVolumeDidChangeNotification")
    public static let MPMusicPlayerControllerQueueDidChange = Self("MPMusicPlayerControllerQueueDidChangeNotification"), MPMediaPlaybackIsPreparedToPlayDidChange = Self("MPMediaPlaybackIsPreparedToPlayDidChangeNotification")
}
open class MPMusicPlayerQueueDescriptor: NSObject, @unchecked Sendable { override init() {} }
open class MPMusicPlayerMediaItemQueueDescriptor: MPMusicPlayerQueueDescriptor, @unchecked Sendable {
    public let query: MPMediaQuery, itemCollection: MPMediaItemCollection
    open var startItem: MPMediaItem?
    public init(query q: MPMediaQuery) { (query, itemCollection) = (q, MPMediaItemCollection(items: q.items ?? [])) }
    public init(itemCollection c: MPMediaItemCollection) { (query, itemCollection) = (MPMediaQuery(), c) }
    open func setStartTime(_ t: TimeInterval, for i: MPMediaItem) {}
    open func setEndTime(_ t: TimeInterval, for i: MPMediaItem) {}
}
open class MPMusicPlayerStoreQueueDescriptor: MPMusicPlayerQueueDescriptor, @unchecked Sendable {
    open var startItemID: String?, storeIDs: [String]?
    public init(storeIDs: [String]) { self.storeIDs = storeIDs }
    open func setStartTime(_ t: TimeInterval, forItemWithStoreID i: String) {}
    open func setEndTime(_ t: TimeInterval, forItemWithStoreID i: String) {}
}
open class MPMusicPlayerPlayParameters: NSObject, @unchecked Sendable { public let dictionary: [String: Any]; public init?(dictionary: [String: Any]) { guard dictionary["id"] != nil else { return nil }; self.dictionary = dictionary } }
open class MPMusicPlayerPlayParametersQueueDescriptor: MPMusicPlayerQueueDescriptor, @unchecked Sendable { open var playParametersQueue: [MPMusicPlayerPlayParameters], startItemPlayParameters: MPMusicPlayerPlayParameters?; public init(playParametersQueue q: [MPMusicPlayerPlayParameters]) { playParametersQueue = q } }

open class MPMusicPlayerController: NSObject, MPMediaPlayback, @unchecked Sendable {
    private static let app = MPMusicPlayerController(), system = MPMusicPlayerController(), queued = MPMusicPlayerApplicationController()
    override init() { super.init() }
    open class var applicationMusicPlayer: MPMusicPlayerController { app }
    open class var systemMusicPlayer: MPMusicPlayerController { system }
    open class var applicationQueuePlayer: MPMusicPlayerApplicationController { queued }
    open private(set) var playbackState = MPMusicPlaybackState.stopped
    /// Measured: one that has nothing repeats nothing and doesn't shuffle, and the thing it plays is none, at place 0.
    open var repeatMode = MPMusicRepeatMode.none, shuffleMode = MPMusicShuffleMode.off, volume: Float = 1
    open var nowPlayingItem: MPMediaItem?
    open var indexOfNowPlayingItem: Int { 0 }
    private var wants = false
    open func setQueue(with q: MPMediaQuery) { wants = true }
    open func setQueue(with c: MPMediaItemCollection) { wants = !c.items.isEmpty }
    open func setQueue(with i: [String]) { wants = !i.isEmpty }
    open func setQueue(with d: MPMusicPlayerQueueDescriptor) { wants = true }
    open func prepend(_ d: MPMusicPlayerQueueDescriptor) { wants = true }
    open func append(_ d: MPMusicPlayerQueueDescriptor) { wants = true }
    open func prepareToPlay() {}
    open func prepareToPlay(completionHandler f: @escaping ((any Error)?) -> Void) { DispatchQueue.main.async { f(NSError(domain: "MPMusicPlayerControllerErrorDomain", code: 6)) } }
    open var isPreparedToPlay: Bool { false }
    open func play() { if wants { _noted("there is no Music here: MPMusicPlayerController plays nothing") } }
    open func pause() {}
    open func stop() {}
    open var currentPlaybackTime: TimeInterval { get { 0 } set {} }
    open var currentPlaybackRate: Float { get { 0 } set {} }
    open func beginSeekingForward() {}
    open func beginSeekingBackward() {}
    open func endSeeking() {}
    open func skipToNextItem() {}
    open func skipToBeginning() {}
    open func skipToPreviousItem() {}
    open func beginGeneratingPlaybackNotifications() {}
    open func endGeneratingPlaybackNotifications() {}
}
open class MPMusicPlayerControllerQueue: NSObject, @unchecked Sendable { public let items: [MPMediaItem] = []; override init() {} }
open class MPMusicPlayerControllerMutableQueue: MPMusicPlayerControllerQueue, @unchecked Sendable { open func insert(_ d: MPMusicPlayerQueueDescriptor, after i: MPMediaItem?) {}; open func remove(_ i: MPMediaItem) {} }
open class MPMusicPlayerApplicationController: MPMusicPlayerController, @unchecked Sendable {
    open func perform(queueTransaction t: @escaping (MPMusicPlayerControllerMutableQueue) -> Void, completionHandler f: @escaping (MPMusicPlayerControllerQueue, (any Error)?) -> Void) { let q = MPMusicPlayerControllerMutableQueue(); t(q); DispatchQueue.main.async { f(q, nil) } }
}
