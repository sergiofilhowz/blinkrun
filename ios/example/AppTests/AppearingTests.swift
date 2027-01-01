import SwiftUI
import UIKit
import XCTest

/// What is said of all views of a kind at once. Each test says it of a kind of its own: it stays said.
@MainActor final class AppearingTests: XCTestCase {
    private final class Plate: UIView { @objc dynamic var edge: CGFloat = 1 }
    private final class Shelf: UIView {}
    /// What it is told of goes on to its words, as most kinds of an app have it.
    private final class Tag: UIView {
        let words = UILabel()
        private(set) var count = 0
        @objc dynamic var ink: UIColor? { get { words.textColor } set { words.textColor = newValue; count += 1 } }
        @objc dynamic var size: CGFloat { get { words.font.pointSize } set { words.font = .systemFont(ofSize: newValue) } }
        @objc dynamic var twice: CGFloat { size * 2 }
    }
    private final class Words: UILabel {}
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: UIScreen.main.bounds); window.rootViewController = UIViewController(); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: UIView) { window.rootViewController!.view.addSubview(v) }

    func testAKindTakesItOverAsItComes() {
        Words.appearance().textColor = .red
        Words.appearance().font = .systemFont(ofSize: 31)
        let a = Words(), b = Words(), c = UILabel()
        b.textColor = .blue
        XCTAssertEqual(a.textColor, .label)
        for v in [a, b, c] { show(v) }
        XCTAssertEqual(a.textColor, .red)
        XCTAssertEqual(a.font.pointSize, 31)
        XCTAssertEqual(b.textColor, .blue)
        XCTAssertEqual(c.textColor, .label)
        // Said again, it is taken over as the view comes back.
        Words.appearance().textColor = .green
        XCTAssertEqual(a.textColor, .red)
        a.removeFromSuperview()
        show(a)
        XCTAssertEqual(a.textColor, .green)
    }
    func testWhatAKindOnlySaysThroughOthers() {
        Tag.appearance().ink = .purple
        Tag.appearance().size = 9
        UIView.appearance().corner = 5
        defer { UIView.appearance().corner = 0 }
        let a = Tag(), b = Tag()
        b.ink = .blue
        for v in [a, b] { show(v) }
        XCTAssertEqual(a.ink, .purple)
        XCTAssertEqual(a.words.font.pointSize, 9)
        XCTAssertEqual(a.count, 1)
        XCTAssertEqual(a.twice, 18)
        XCTAssertEqual(b.ink, .blue)
        XCTAssertEqual(a.layer.cornerRadius, 5)
        Tag.appearance().ink = .green
        a.removeFromSuperview()
        show(a)
        XCTAssertEqual(a.ink, .green)
    }
    func testWhatHoldsInTheDark() {
        Dim.appearance(for: UITraitCollection(userInterfaceStyle: .dark)).numberOfLines = 3
        Dim.appearance(for: UITraitCollection(userInterfaceStyle: .light)).numberOfLines = 4
        window.overrideUserInterfaceStyle = .light
        let l = Dim()
        show(l)
        XCTAssertEqual(l.numberOfLines, 4)
        l.overrideUserInterfaceStyle = .dark
        window.layoutIfNeeded()
        XCTAssertEqual(l.numberOfLines, 3)
    }
    private final class Dim: UILabel {}
    func testOneWithinAnotherAndWhatTheAppAdded() {
        UISwitch.appearance(whenContainedInInstancesOf: [Shelf.self]).onTintColor = .orange
        Plate.appearance().edge = 7
        let shelf = Shelf(), in_ = UISwitch(), out = UISwitch(), p = Plate()
        shelf.addSubview(in_)
        for v in [shelf, out, p] { show(v) }
        XCTAssertEqual(in_.onTintColor, .orange)
        XCTAssertNil(out.onTintColor)
        XCTAssertEqual(p.edge, 7)
    }
    func testTheWordsOfABar() {
        let a = UINavigationBarAppearance()
        a.configureWithOpaqueBackground()
        a.backgroundColor = .yellow
        UINavigationBar.appearance(whenContainedInInstancesOf: [Mine.self]).standardAppearance = a
        let n = Mine(rootViewController: UIViewController()), m = UINavigationController(rootViewController: UIViewController())
        window.rootViewController = n
        XCTAssertEqual(n.navigationBar.standardAppearance.backgroundColor, .yellow)
        window.rootViewController = m
        XCTAssertNil(m.navigationBar.standardAppearance.backgroundColor)
    }
    private final class Mine: UINavigationController {}
}
private extension UIView { @objc dynamic var corner: CGFloat { get { layer.cornerRadius } set { layer.cornerRadius = newValue } } }
