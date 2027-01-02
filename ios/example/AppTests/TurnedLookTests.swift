import UIKit
import XCTest

/// What a view and its controller hear when how things look is another, when they hear it, and what is current meanwhile. All of it was asked of an iPhone.
final class TurnedLookTests: XCTestCase {
    private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), screen = UIViewController()
    override func setUp() { super.setUp(); window.rootViewController = screen; window.isHidden = false; window.layoutIfNeeded() }
    override func tearDown() { window.isHidden = true; window.rootViewController = nil; super.tearDown() }

    private final class Painted: UIView {
        var drawn = 0, laid = 0
        let line = CALayer()
        override func draw(_ r: CGRect) { drawn += 1; UIColor.label.setFill(); UIRectFill(bounds) }
        override func layoutSubviews() { super.layoutSubviews(); laid += 1; line.backgroundColor = UIColor.label.cgColor }
    }
    /// The middle of a view, as it is on the screen: red, green, blue
    private func middle(_ v: UIView) throws -> [UInt8] {
        let r = UIGraphicsImageRenderer(bounds: v.bounds).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }, i = try XCTUnwrap(r.cgImage)
        var px = [UInt8](repeating: 0, count: 4)
        let c = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(i, in: CGRect(x: -i.width / 2, y: -i.height / 2, width: i.width, height: i.height))
        return Array(px[0..<3])
    }

    /// What an app draws and colours itself turns dark with everything else, whoever it is that says so, and back.
    func testWhatAnAppDrawsItselfTurnsDark() throws {
        let v = Painted(frame: CGRect(x: 10, y: 10, width: 40, height: 40))
        v.layer.addSublayer(v.line)
        screen.view.addSubview(v)
        for (n, turn) in [("the view", { v.overrideUserInterfaceStyle = $0 }), ("its controller", { [screen] in screen.overrideUserInterfaceStyle = $0 }), ("the window", { [window] in window.overrideUserInterfaceStyle = $0 })] as [(String, (UIUserInterfaceStyle) -> Void)] {
            for (style, ink) in [(UIUserInterfaceStyle.light, 0), (.dark, 255), (.light, 0)] as [(UIUserInterfaceStyle, UInt8)] {
                turn(style)
                window.layoutIfNeeded()
                XCTAssertEqual(try middle(v), [ink, ink, ink], "\(n) \(style.rawValue)")
                XCTAssertEqual(v.line.backgroundColor?.components?.first, CGFloat(ink) / 255, "the line, \(n) \(style.rawValue)")
            }
            turn(.unspecified)
        }
    }

    private static var heard: [String] = []
    /// Says what it hears, how it looks itself then, and how what is current does.
    private static func hear(_ n: String, _ t: UITraitCollection) { heard.append("\(n) \(t.userInterfaceStyle == .dark ? "dark" : "light")\(UITraitCollection.current.userInterfaceStyle == t.userInterfaceStyle ? "" : ", not what is current")") }
    private final class Ear: UIView {
        override func willMove(toWindow w: UIWindow?) { hear("view goes", traitCollection) }
        override func didMoveToWindow() { hear("view is there", traitCollection) }
        override func traitCollectionDidChange(_ p: UITraitCollection?) { hear("view turned", traitCollection) }
        override func updateConstraints() { hear("view rules", traitCollection); super.updateConstraints() }
        override func updateProperties() { hear("view properties", traitCollection) }
        override func layoutSubviews() { super.layoutSubviews(); hear("view lays", traitCollection) }
        override func tintColorDidChange() { hear("view tint", traitCollection) }
    }
    private final class EarScreen: UIViewController {
        let ear = Ear(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
        override func loadView() { hear("makes", traitCollection); super.loadView() }
        override func viewDidLoad() { hear("made", traitCollection); hear("a new view", UIView().traitCollection); view.addSubview(ear); ear.setNeedsUpdateConstraints() }
        override func viewWillAppear(_ a: Bool) { hear("comes", traitCollection) }
        override func viewDidAppear(_ a: Bool) { hear("is there", traitCollection) }
        override func traitCollectionDidChange(_ p: UITraitCollection?) { hear("turned", traitCollection) }
        override func willTransition(to t: UITraitCollection, with c: any UIViewControllerTransitionCoordinator) { hear("will turn", t); c.animate(alongsideTransition: { _ in heard.append("along") }, completion: { _ in heard.append("after") }) }
    }
    private func said(_ f: () -> Void) -> [String] { Self.heard = []; f(); return Self.heard }

    /// A dark controller in a light window: everything of it is dark from the first line on, and what is current is so wherever it is asked for its look.
    func testADarkOneIsDarkFromTheBeginning() {
        let c = EarScreen()
        XCTAssertEqual(said { c.overrideUserInterfaceStyle = .dark }, ["turned dark"])
        XCTAssertEqual(said { _ = c.view }, ["makes dark", "made dark", "a new view dark"])
        let all = said { screen.addChild(c); screen.view.addSubview(c.view); c.didMove(toParent: screen); window.layoutIfNeeded() }
        XCTAssertEqual(all.filter { !$0.hasPrefix("is there") }, ["comes dark", "view goes dark, not what is current", "turned dark", "view turned dark", "view is there dark, not what is current", "view rules dark", "view properties dark", "view lays dark"])
        XCTAssertEqual(UITraitCollection.current.userInterfaceStyle, .light)
    }
    /// A controller hears at once what is said of it; views before the next layout, once, whatever was said until then.
    func testWhoHearsWhen() {
        let c = EarScreen()
        screen.addChild(c); screen.view.addSubview(c.view); window.layoutIfNeeded()
        XCTAssertEqual(said { c.overrideUserInterfaceStyle = .dark }, ["turned dark"])
        XCTAssertEqual([c.traitCollection, c.view.traitCollection, c.ear.traitCollection].map(\.userInterfaceStyle), [.dark, .light, .light])
        XCTAssertEqual(said { window.layoutIfNeeded() }, ["view turned dark", "view properties dark", "view lays dark"])
        XCTAssertEqual(said { c.ear.overrideUserInterfaceStyle = .light; c.ear.overrideUserInterfaceStyle = .dark; window.layoutIfNeeded() }, [])
        XCTAssertEqual(said { c.ear.overrideUserInterfaceStyle = .light; c.ear.updateTraitsIfNeeded() }, ["view turned light"])
        window.layoutIfNeeded()
        // Of a window its controllers hear beforehand, and what goes along comes once all have heard.
        c.overrideUserInterfaceStyle = .unspecified; c.ear.overrideUserInterfaceStyle = .unspecified; window.layoutIfNeeded()
        XCTAssertEqual(said { window.overrideUserInterfaceStyle = .dark }, ["will turn dark, not what is current", "view tint light"])
        XCTAssertEqual(said { window.layoutIfNeeded() }, ["turned dark", "view turned dark", "along", "after", "view properties dark", "view lays dark"])
    }
    /// Nothing is said of what nobody spoke of, and what is current has the usual for it. Another thread has its own.
    func testWhatIsNotSaid() async {
        let none = UITraitCollection(), dark = UITraitCollection(userInterfaceStyle: .dark)
        XCTAssertEqual(none.userInterfaceStyle, .unspecified)
        XCTAssertEqual(none.preferredContentSizeCategory, .unspecified)
        XCTAssertEqual(none.layoutDirection, .unspecified)
        XCTAssertEqual(none.displayScale, 0)
        XCTAssertEqual([none.horizontalSizeClass, none.verticalSizeClass], [.unspecified, .unspecified])
        XCTAssertEqual(none.userInterfaceLevel, .unspecified)
        XCTAssertEqual(UITraitCollection(userInterfaceStyle: .unspecified), none)
        XCTAssertEqual(UITraitCollection(traitsFrom: [dark, UITraitCollection(userInterfaceStyle: .unspecified)]).userInterfaceStyle, .dark)
        var given: UITraitCollection?, current: UITraitCollection?
        let c = UIColor { t in (given, current) = (t, .current); return t.userInterfaceStyle == .dark ? .red : .green }
        XCTAssertEqual(c.resolvedColor(with: dark), .red)
        XCTAssertEqual(given, dark)
        XCTAssertEqual(current?.userInterfaceStyle, .dark)
        XCTAssertEqual(current?.preferredContentSizeCategory, .large)
        XCTAssertEqual(current?.layoutDirection, .leftToRight)
        XCTAssertEqual(current?.displayScale, UIScreen.main.scale)
        XCTAssertEqual(current?.horizontalSizeClass, .unspecified)
        let was = UITraitCollection.current
        UITraitCollection.current = dark
        let there = await Task.detached { UITraitCollection.current.userInterfaceStyle }.value
        XCTAssertEqual(there, .light)
        XCTAssertEqual(UITraitCollection.current.userInterfaceStyle, .dark)
        UITraitCollection.current = was
    }

    /// A scene and how one is presented hear of it too, and what traits say goes into an archive and comes out of it.
    func testWhoElseHears() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene), w = UIWindow(windowScene: scene), c = UIViewController(), up = UIViewController()
        w.rootViewController = c
        w.isHidden = false
        w.layoutIfNeeded()
        defer { w.isHidden = true; scene.traitOverrides.remove(UITraitUserInterfaceStyle.self); w.layoutIfNeeded() }
        up.modalPresentationStyle = .pageSheet
        let there = expectation(description: "there")
        c.present(up, animated: false) { there.fulfill() }
        wait(for: [there], timeout: 5)
        var heard: [String] = []
        let sheet = try XCTUnwrap(up.sheetPresentationController), handler: UIWindowScene.TraitChangeHandler<UIWindowScene> = { s, was in heard.append("scene \(was.userInterfaceStyle.rawValue) \(s.traitCollection.userInterfaceStyle.rawValue)") }
        let one = scene.registerForTraitChanges([UITraitUserInterfaceStyle.self], handler: handler)
        sheet.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (s: UISheetPresentationController, was) in heard.append("sheet \(was.userInterfaceStyle.rawValue) \(s.traitCollection.userInterfaceStyle.rawValue)") }
        scene.traitOverrides.userInterfaceStyle = .dark
        w.layoutIfNeeded()
        XCTAssertEqual(heard, ["scene 1 2", "sheet 1 2"])
        scene.unregisterForTraitChanges(one)
        scene.traitOverrides.userInterfaceStyle = .light
        w.layoutIfNeeded()
        XCTAssertEqual(heard, ["scene 1 2", "sheet 1 2", "sheet 2 1"])
        XCTAssertTrue(one.copy() as AnyObject === one)

        let said = UITraitCollection { $0.userInterfaceStyle = .dark; $0.preferredContentSizeCategory = .extraLarge; $0.systemPrefersReducedResourceUsage = true }
        XCTAssertTrue(said.systemPrefersReducedResourceUsage)
        let back = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: UITraitCollection.self, from: NSKeyedArchiver.archivedData(withRootObject: said, requiringSecureCoding: true)))
        XCTAssertEqual([back.userInterfaceStyle.rawValue, back.userInterfaceLevel.rawValue], [2, -1])
        XCTAssertEqual(back.preferredContentSizeCategory, .extraLarge)
        // Who says one thing says nothing of the others.
        XCTAssertEqual([UITraitCollection(displayScale: 2).userInterfaceStyle, UITraitCollection(horizontalSizeClass: .compact).userInterfaceStyle, UITraitCollection(imageDynamicRange: .high).userInterfaceStyle], [.unspecified, .unspecified, .unspecified])
    }
}
