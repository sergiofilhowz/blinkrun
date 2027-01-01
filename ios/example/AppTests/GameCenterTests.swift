import GameKit
import XCTest

/// Nobody is signed in to Game Center, and a game goes on without it.
@MainActor final class GameCenterTests: XCTestCase {
    func testNobodyIsSignedIn() async {
        XCTAssertFalse(GKLocalPlayer.local.isAuthenticated)
        do { try await GKLeaderboard.submitScore(10, context: 0, player: GKLocalPlayer.local, leaderboardIDs: ["best"]); XCTFail("a score is kept") }
        catch { XCTAssertEqual((error as? GKError)?.code, .notAuthenticated) }
    }
    func testADeed() {
        let a = GKAchievement(identifier: "first")
        XCTAssertFalse(a.isCompleted)
        a.percentComplete = 100
        XCTAssertTrue(a.isCompleted)
        XCTAssertEqual(a.identifier, "first")
    }
    func testAMatchIsAskedFor() {
        let r = GKMatchRequest()
        (r.minPlayers, r.maxPlayers) = (2, 4)
        XCTAssertEqual(r.maxPlayers, 4)
        GKAccessPoint.shared.location = .bottomTrailing
        XCTAssertEqual(GKAccessPoint.shared.location, .bottomTrailing)
    }
}
