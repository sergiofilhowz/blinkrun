import GameKit
import XCTest

/// Nobody is signed in to Game Center, and a game goes on without it.
@MainActor final class GameCenterTests: XCTestCase {
    func testNobodyIsSignedIn() async {
        XCTAssertFalse(GKLocalPlayer.local.isAuthenticated)
        XCTAssertEqual(GKLocalPlayer.local.alias, "Unknown")
        // A score is taken without a word; who asks for the others' hears that nobody answers.
        do { try await GKLeaderboard.submitScore(10, context: 0, player: GKLocalPlayer.local, leaderboardIDs: ["best"]) } catch { XCTFail("\(error)") }
        do { _ = try await GKLeaderboard.loadLeaderboards(IDs: ["best"]); XCTFail("there are scoreboards") }
        catch { XCTAssertEqual((error as? GKError)?.code, .communicationsFailure) }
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
