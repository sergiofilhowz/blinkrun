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
    private final class Row: UITableViewCell {}
    /// The labels that a cell makes have their colour from it, which counts for more; an app's own in it take what is said.
    func testLabelsOfACell() {
        UILabel.appearance(whenContainedInInstancesOf: [Row.self]).textColor = .blue
        let r = Row(style: .subtitle, reuseIdentifier: nil), l = UILabel()
        r.textLabel?.text = "A"
        r.contentView.addSubview(l)
        show(r)
        XCTAssertEqual(r.textLabel?.textColor, .label)
        XCTAssertEqual(l.textColor, .blue)
    }
    /// The round border of a field is filled with its colour, up to its corners; what empties it takes a fifth of the light.
    func testAFieldOfAColour() {
        let f = UITextField(frame: CGRect(x: 0, y: 0, width: 100, height: 34))
        (f.backgroundColor, f.borderStyle, f.text, f.clearButtonMode) = (.green, .roundedRect, "a", .always)
        show(f)
        window.layoutIfNeeded()
        var px = [UInt8](repeating: 0, count: 300 * 102 * 4)
        px.withUnsafeMutableBytes { b in
            let c = CGContext(data: b.baseAddress, width: 300, height: 102, bitsPerComponent: 8, bytesPerRow: 1200, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.scaleBy(x: 3, y: 3)
            f.layer.render(in: c)
        }
        func at(_ x: Int, _ y: Int) -> [UInt8] { Array(px[(y * 300 + x) * 4..<(y * 300 + x) * 4 + 4]) }
        XCTAssertEqual(at(0, 0), [0, 0, 0, 0])
        XCTAssertEqual(at(150, 20), [0, 255, 0, 255])
        XCTAssertEqual(at(232, 51), [0, 204, 0, 255])
    }
}
private extension UIView { @objc dynamic var corner: CGFloat { get { layer.cornerRadius } set { layer.cornerRadius = newValue } } }
