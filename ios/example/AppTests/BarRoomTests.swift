@_spi(Modules) import UIKit
import XCTest

/// Which buttons of a bar lie on one piece of glass, where its title is, and what becomes of what has no room. Places are Apple's.
@MainActor final class BarRoomTests: XCTestCase {
    private func picture(_ n: String) -> UIBarButtonItem { UIBarButtonItem(image: UIImage(systemName: n), style: .plain, target: nil, action: nil) }
    private func word(_ n: String) -> UIBarButtonItem { UIBarButtonItem(title: n, style: .plain, target: nil, action: nil) }
    /// From left to right what is in the bar of a screen over another, and where
    private func bar(_ say: (UINavigationItem) -> Void) async -> [(label: String, frame: CGRect)] {
        let a = UIViewController(), c = UIViewController(), n = UINavigationController(rootViewController: a), w = UIWindow.ofThePhone()
        defer { w.isHidden = true }
        (a.title, c.title) = ("First", "Title")
        say(c.navigationItem)
        n.pushViewController(c, animated: false)
        w.rootViewController = n
        w.isHidden = false
        await arrives()
        return Asked.tree().filter { ($0.kind == .button || $0.kind == .staticText || $0.kind == .switch) && $0.frame.maxY < 117 && ($0.kind == .switch || !$0.label.isEmpty) }.map { (label: $0.label, frame: $0.frame) }.sorted { $0.frame.minX < $1.frame.minX }
    }
    private func gap(_ all: [(label: String, frame: CGRect)], _ i: Int) -> CGFloat { ((all[i + 1].frame.minX - all[i].frame.maxX) * 3).rounded() / 3 }

    /// Two on one piece are 16 apart, and two on two of them 20.
    func testWordsLieByThemselves() async {
        let all = await bar { $0.rightBarButtonItems = [picture("star"), picture("bell"), word("Word")] }
        XCTAssertEqual(all.map(\.label), ["First", "Title", "Word", "notifications", "favorite"])
        XCTAssertEqual(gap(all, 2), 20)
        XCTAssertEqual(gap(all, 3), 16)
        XCTAssertEqual(all[4].frame.maxX, 382, accuracy: 0.01)
    }
    func testGroupsOfOneShareTheirs() async {
        let all = await bar {
            $0.trailingItemGroups = [.fixedGroup(items: [picture("star"), picture("bell")]), picture("gear").creatingFixedGroup()]
            $0.pinnedTrailingGroup = picture("square.and.arrow.up").creatingFixedGroup()
        }.suffix(4)
        let of = Array(all)
        XCTAssertEqual(of.map(\.label), ["favorite", "notifications", "settings", "Share"])
        XCTAssertEqual([gap(of, 0), gap(of, 1), gap(of, 2)], [16, 20, 16])
    }
    /// The app's own views lie on glass as pictures do, in a room no narrower than that of one.
    func testViewsOfTheApp() async {
        let all = await bar { $0.rightBarButtonItems = [picture("star"), UIBarButtonItem(customView: UISwitch())] }
        XCTAssertEqual(all.suffix(2).map(\.label), ["", "favorite"])
        XCTAssertEqual(gap(Array(all.suffix(2)), 0), 16)
    }
    /// What is nearest to the edge goes first, and the title too where next to nothing is left.
    func testWhatHasNoRoomIsInAMenu() async {
        let a = word("A"), b = picture("star"), c = word("Some words")
        (a.width, b.width, c.possibleTitles) = (90, 70, ["Some words that are longer"])
        let all = await bar { $0.rightBarButtonItems = [a, b, c] }
        XCTAssertEqual(all.map(\.label), ["First", "Some words", "favorite", "More"])
        XCTAssertEqual(all[2].frame.width, 70)
        XCTAssertEqual(all[3].frame, CGRect(x: 346, y: 66, width: 36, height: 36))
    }
    /// An editor's title is at the side, and what it has for the middle is in the menu.
    func testTheBarOfAnEditor() async {
        let all = await bar {
            $0.style = .editor
            $0.rightBarButtonItem = picture("star")
            $0.centerItemGroups = [picture("bell").creatingMovableGroup(customizationIdentifier: "a")]
        }
        XCTAssertEqual(all.map(\.label), ["First", "Title", "favorite", "More"])
        XCTAssertEqual(all[1].frame.minX, 72, accuracy: 0.4)
        XCTAssertEqual(gap(all, 2), 16)
    }
    func testWhatABadgeSays() async {
        let b = picture("star")
        b.badge = .count(1234)
        let all = await bar { $0.rightBarButtonItem = b }
        XCTAssertEqual(all.last?.label, "favorite")
        XCTAssertEqual(all.last?.frame, CGRect(x: 346, y: 66, width: 36, height: 36))
    }
}
