import AVFoundation
@_spi(Modules) import RealityKit

// Films on the surfaces of a scene. They go along by the clock, as every player here, and are black.

@MainActor private func black() { _noted("RealityKit: a film's picture isn't drawn: its surface is black, and the player goes along it by the clock") }
@MainActor @preconcurrency public final class VideoPlaybackController {
    public enum ViewingMode: Hashable, Sendable { case mono, stereo }
    public var preferredViewingMode: ViewingMode?
    public let audioInputMode = 0
}
extension VideoMaterial {
    @MainActor public init(avPlayer p: AVPlayer) { self.init(source: p); ways = VideoPlaybackController(); black() }
    @MainActor public init(videoRenderer r: AVSampleBufferVideoRenderer) { self.init(source: r); ways = VideoPlaybackController(); black() }
    public var avPlayer: AVPlayer? { source as? AVPlayer }
    public var videoRenderer: AVSampleBufferVideoRenderer? { source as? AVSampleBufferVideoRenderer }
    public var controller: VideoPlaybackController { ways as! VideoPlaybackController }
}
/// A player with its own surface, as large as its film
public struct VideoPlayerComponent: TransientComponent {
    public var avPlayer: AVPlayer?, isPassthroughTintingEnabled = false, desiredViewingMode = VideoPlaybackController.ViewingMode.mono
    public var playerScreenSize: SIMD2<Float> { unready("a film that has its own surface in a scene (VideoPlayerComponent)") }
    @MainActor public init(avPlayer p: AVPlayer) { unready("a film that has its own surface in a scene (VideoPlayerComponent)") }
}
