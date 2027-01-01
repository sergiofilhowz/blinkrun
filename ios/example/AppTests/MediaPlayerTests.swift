import AVFoundation
import MediaPlayer
import XCTest

/// What an app that plays sound says of itself, and a phone without any music.
@MainActor final class MediaPlayerTests: XCTestCase {
    func testWhatPlaysNowStaysAsSaid() throws {
        let center = MPNowPlayingInfoCenter.default()
        defer { center.nowPlayingInfo = nil }
        let art = MPMediaItemArtwork(boundsSize: CGSize(width: 40, height: 20)) { size in UIGraphicsImageRenderer(size: size).image { _ in } }
        center.nowPlayingInfo = [MPMediaItemPropertyTitle: "Song", MPMediaItemPropertyPlaybackDuration: 90.0, MPNowPlayingInfoPropertyElapsedPlaybackTime: 12.0, MPMediaItemPropertyArtwork: art]
        XCTAssertEqual(center.nowPlayingInfo?["title"] as? String, "Song")
        XCTAssertEqual(center.nowPlayingInfo?[MPMediaItemPropertyPlaybackDuration] as? Double, 90)
        XCTAssertEqual(art.bounds, CGRect(x: 0, y: 0, width: 40, height: 20))
        XCTAssertEqual(try XCTUnwrap(art.image(at: CGSize(width: 10, height: 5))).size, CGSize(width: 10, height: 5))
    }
    func testButtonsOfAHeadset() {
        let center = MPRemoteCommandCenter.shared()
        XCTAssertTrue(center === MPRemoteCommandCenter.shared())
        let token = center.playCommand.addTarget { _ in .success }
        center.playCommand.removeTarget(token)
        XCTAssertTrue(center.playCommand.isEnabled)
        center.skipForwardCommand.preferredIntervals = [15]
        XCTAssertEqual(center.skipForwardCommand.preferredIntervals, [15])
        center.changePlaybackPositionCommand.isEnabled = false
        XCTAssertFalse(center.changePlaybackPositionCommand.isEnabled)
        center.changePlaybackPositionCommand.isEnabled = true
    }
    func testNothingIsPlayedWithoutAQueue() {
        let player = MPMusicPlayerController.applicationMusicPlayer
        XCTAssertEqual(player.playbackState, .stopped)
        XCTAssertNil(player.nowPlayingItem)
        XCTAssertEqual(MPMediaQuery.albums().groupingType, .album)
        XCTAssertEqual(MPMediaItemCollection(items: []).count, 0)
    }
}
