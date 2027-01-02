@_spi(Modules) import UIKit
import XCTest

/// A bar of tabs as Apple's has it: what of an app's looks is seen, which one stands apart, and where a search is that one of them begins.
@MainActor final class TabLookTests: XCTestCase {
    private let window = UIWindow.ofThePhone()
    override func tearDown() { window.endEditing(true); window.isHidden = true; window.rootViewController = nil }
    private func tab(_ n: String, _ s: String) -> UITab { UITab(title: n, image: UIImage(systemName: s), identifier: n) { _ in let c = UIViewController(); c.view.backgroundColor = .white; return c } }
    private func shown(_ t: [UITab], _ dress: (UITabBarController) -> Void = { _ in }) -> UITabBarController {
        let c = UITabBarController(); c.tabs = t; dress(c); window.rootViewController = c; window.isHidden = false; window.layoutIfNeeded(); return c
    }
    private func buttons() -> [String] { Asked.tree().filter { $0.kind == .button && $0.frame.minY > 780 && !["Emoji", "Dictate"].contains($0.label) }.map { "\($0.label) \(Int($0.frame.minX.rounded())) \(Int($0.frame.minY.rounded())) \(Int($0.frame.width.rounded()))x\(Int($0.frame.height.rounded()))" } }

    func testOneStandsApart() {
        let c = shown([tab("One", "star"), tab("Two", "heart"), tab("Three", "bell")]) { $0.prominentTabIdentifier = "Two" }
        XCTAssertEqual(buttons(), ["One 25 795 94x54", "Three 111 795 94x54", "Two 319 791 62x62"])
        XCTAssertEqual(c.prominentTabIdentifier, "Two")
        c.prominentTabIdentifier = nil
        window.layoutIfNeeded()
        XCTAssertEqual(buttons(), ["One 68 795 94x54", "Two 154 795 94x54", "Three 240 795 94x54"])
    }
    /// One for searching is the last in the bar, and stands apart only if it begins to search by itself.
    func testATabForSearching() {
        let find = UISearchTab { _ in UINavigationController(rootViewController: UIViewController()) }
        let c = shown([find, tab("One", "star"), tab("Two", "heart")])
        XCTAssertEqual(find.preferredPlacement, .pinned)
        XCTAssertEqual(c.tabBar.items?.map(\.title), ["One", "Two", "Search"])
        // The first one that it was given is there, and that is the first by number.
        XCTAssertTrue(c.selectedTab === find); XCTAssertEqual(c.selectedIndex, 0); XCTAssertNil(c.viewControllers)
        XCTAssertEqual(buttons().last, "Search 240 795 94x54")
        find.automaticallyActivatesSearch = true
        window.layoutIfNeeded()
        XCTAssertEqual(buttons(), ["One 25 795 94x54", "Two 111 795 94x54", "Search 319 791 62x62"])
        c.selectedIndex = 2
        XCTAssertEqual(c.selectedTab?.title, "Two")
    }
    /// The field is over the keys then, in the place of the tabs, and who closes it is back where he came from before the search says that it ends.
    func testASearchHasThePlaceOfTheTabs() async throws {
        final class Hears: NSObject, UITabBarControllerDelegate, UISearchControllerDelegate {
            var heard: [String] = []
            func tabBarController(_ t: UITabBarController, didSelectTab tab: UITab, previousTab: UITab?) { heard.append(tab.title) }
            func willPresentSearchController(_ c: UISearchController) { heard.append("will") }
            func didPresentSearchController(_ c: UISearchController) { heard.append("did") }
            func willDismissSearchController(_ c: UISearchController) { heard.append("will end") }
            func didDismissSearchController(_ c: UISearchController) { heard.append("ended") }
        }
        let h = Hears(), s = UISearchController(searchResultsController: nil), page = UIViewController(), find = UISearchTab { _ in page.navigationItem.searchController = s; return UINavigationController(rootViewController: page) }
        find.automaticallyActivatesSearch = true; s.delegate = h
        let c = shown([tab("One", "star"), tab("Two", "heart"), find]) { $0.delegate = h }
        c.selectedTab = find
        await until { h.heard.contains("did") }
        let f = s.searchBar.searchTextField
        XCTAssertEqual(f.convert(f.bounds, to: nil).width, 330); XCTAssertGreaterThan(f.convert(f.bounds, to: nil).minY, 400)
        XCTAssertTrue(buttons().contains("One 28 798 48x48"), "\(buttons())")
        s.isActive = false
        await until { h.heard.contains("ended") }
        XCTAssertEqual(h.heard, ["Search", "will", "did", "One", "will end", "ended"])
        window.layoutIfNeeded()
        XCTAssertTrue(buttons().contains("Search 319 791 62x62"), "\(buttons())")
    }
    /// Whoever shows says how all of them look, and where a bar has looks what is said of single items counts no more.
    func testWhoseLooksCount() throws {
        func bar(_ dress: ([UITabBarItem], UITabBar) -> Void) -> Pixels {
            let b = UITabBar(frame: CGRect(x: 0, y: 0, width: 402, height: 83)), all = ["star.fill", "heart.fill", "bell.fill"].enumerated().map { UITabBarItem(title: "Mm\($0)", image: UIImage(systemName: $1), tag: $0) }
            b.items = all; b.selectedItem = all[0]; all[1].badgeValue = "1"; dress(all, b); b.layoutIfNeeded()
            return Pixels(UIGraphicsImageRenderer(bounds: b.bounds).image { b.layer.render(in: $0.cgContext) })
        }
        let green = UITabBarAppearance(); green.stackedLayoutAppearance.normal.badgeBackgroundColor = .systemGreen; green.stackedLayoutAppearance.selected.iconColor = .systemRed
        func badge(_ p: Pixels) -> [UInt8] { Array(p.at(212, 15)[0...2]) }
        XCTAssertGreaterThan(badge(bar { _, _ in })[0], 200)
        XCTAssertGreaterThan(badge(bar { i, _ in i[0].standardAppearance = green })[1], 180)
        XCTAssertGreaterThan(badge(bar { i, _ in i[1].standardAppearance = green })[0], 200)
        XCTAssertGreaterThan(badge(bar { i, _ in i[1].badgeColor = .systemBlue })[2], 200)
        XCTAssertGreaterThan(badge(bar { i, b in i[1].badgeColor = .systemBlue; b.standardAppearance = UITabBarAppearance() })[0], 200)
        XCTAssertGreaterThan(bar { i, _ in i[0].standardAppearance = green }.at(115, 24)[0], 200)
    }
    /// On its side a tab is at least as wide as a finger, and what stands for a badge is at the end of the name.
    func testHowWideTabsAre() {
        XCTAssertEqual(Looks.tab(lying: "", 21), 66); XCTAssertEqual(Looks.tab(lying: "Second", nil), 68); XCTAssertEqual(Looks.tab(lying: "Second", 21), 90)
        XCTAssertEqual(Looks.tabs(["One", "Second", "Three"]).wide[0], 94); XCTAssertEqual(Looks.tabs(["One", "Second", "Three"], font: .systemFont(ofSize: 20)).wide[0], 107, accuracy: 0.4)
    }
    /// What is under a sheet, by what somebody says of it or of one of its heights
    func testTheGroundOfASheet() async throws {
        let c = UIViewController(), s = try XCTUnwrap(c.sheetPresentationController), half = UISheetPresentationController.Detent.medium()
        s.detents = [half, .large()]; half.backgroundEffect = UIBlurEffect(style: .systemThinMaterial)
        window.rootViewController = UIViewController(); window.rootViewController!.view.backgroundColor = .white; window.isHidden = false; window.layoutIfNeeded()
        window.rootViewController!.present(c, animated: false)
        await until { c.view.window != nil }
        window.layoutIfNeeded()
        func stuff() -> UIVisualEffect? { c.view.superview?.subviews.compactMap { ($0 as? UIVisualEffectView)?.effect }.first }
        XCTAssertTrue(stuff() === half.backgroundEffect)
        s.selectedDetentIdentifier = .large; window.layoutIfNeeded()
        XCTAssertNil(stuff()); XCTAssertEqual(c.view.superview?.backgroundColor, .systemBackground)
        let all = UIBlurEffect(style: .systemUltraThinMaterial); s.backgroundEffect = all; window.layoutIfNeeded()
        XCTAssertTrue(stuff() === all)
        c.dismiss(animated: false)
    }
}
