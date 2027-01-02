import XCTest
import UIKit

/// How an app dresses a bar: appearances, the older ways, and what it hears of a bar that is by itself.
@MainActor final class DressedBarTests: XCTestCase {
    private final class Ears: NSObject, UINavigationBarDelegate, UINavigationItemRenameDelegate {
        var heard: [String] = []
        func navigationBar(_ b: UINavigationBar, shouldPush i: UINavigationItem) -> Bool { heard.append("should push \(i.title ?? "")"); return i.title != "No" }
        func navigationBar(_ b: UINavigationBar, didPush i: UINavigationItem) { heard.append("did push \(i.title ?? "")") }
        func navigationBar(_ b: UINavigationBar, didPop i: UINavigationItem) { heard.append("did pop \(i.title ?? "")") }
        func navigationItem(_ i: UINavigationItem, didEndRenamingWith t: String) { heard.append("is called \(t)") }
    }
    /// The colour of the pixel there
    private func color(_ v: UIView, _ p: CGPoint) -> [Int] {
        let i = UIGraphicsImageRenderer(bounds: CGRect(x: p.x, y: p.y, width: 1 / 3.0, height: 1 / 3.0)).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }
        var px = [UInt8](repeating: 0, count: 4)
        CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i.cgImage!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return px.prefix(3).map(Int.init)
    }
    private func bar(_ dress: (UINavigationBar) -> Void) -> UINavigationBar {
        let b = UINavigationBar(frame: CGRect(x: 0, y: 0, width: 402, height: 54))
        b.setItems([UINavigationItem(title: "Title")], animated: false)
        dress(b)
        b.layoutIfNeeded()
        return b
    }

    func testACopyIsItsOwn() {
        let a = UINavigationBarAppearance()
        a.configureWithOpaqueBackground()
        (a.backgroundColor, a.titlePositionAdjustment) = (.red, UIOffset(horizontal: 1, vertical: 2))
        a.buttonAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.green]
        let b = a.copy()
        XCTAssertEqual(a, b)
        b.buttonAppearance.normal.titleTextAttributes = [:]
        XCTAssertNotEqual(a, b)
        XCTAssertNotNil(a.buttonAppearance.normal.titleTextAttributes[.foregroundColor])
        XCTAssertEqual(UINavigationBarAppearance(barAppearance: a).backgroundColor, .red)
    }
    private let blue = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { UIColor(red: 0, green: 0, blue: 1, alpha: 1).setFill(); $0.fill(CGRect(x: 0, y: 0, width: 10, height: 10)) }
    private func red() -> UINavigationBarAppearance { let a = UINavigationBarAppearance(); a.configureWithOpaqueBackground(); a.backgroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1); return a }
    /// A bar over something long, as it is at its top and once that has gone on.
    private func colors(_ places: [CGPoint], _ dress: (UINavigationBar) -> Void) -> (start: [[Int]], on: [[Int]]) {
        let w = UIWindow.ofThePhone(), c = UIViewController(), s = UIScrollView(), n = UINavigationController(rootViewController: c)
        (w.backgroundColor, s.backgroundColor) = (.white, .white)
        s.contentSize = CGSize(width: 402, height: 3000)
        c.view = s
        dress(n.navigationBar)
        w.rootViewController = n
        w.makeKeyAndVisible()
        defer { w.isHidden = true }
        w.layoutIfNeeded()
        let start = places.map { color(w, $0) }
        s.contentOffset.y = 400
        w.layoutIfNeeded()
        return (start, places.map { color(w, $0) })
    }
    func testAGround() {
        let solid = bar { [self] b in let a = red(); b.standardAppearance = a; b.scrollEdgeAppearance = a }
        XCTAssertEqual(color(solid, CGPoint(x: 20, y: 30)), [255, 0, 0])
    }
    /// Measured: what is said of the standard look alone isn't there while nothing is under the bar, nor are the older pictures.
    func testAGroundComesOnceSomethingIsUnderIt() {
        let p = CGPoint(x: 20, y: 90)
        var seen = colors([p]) { $0.standardAppearance = red() }
        XCTAssertEqual(seen.start, [[255, 255, 255]])
        XCTAssertEqual(seen.on, [[255, 0, 0]])
        seen = colors([p]) { $0.standardAppearance = red(); $0.scrollEdgeAppearance = red() }
        XCTAssertEqual(seen.start, [[255, 0, 0]])
        seen = colors([p]) { $0.setBackgroundImage(blue, for: .default); XCTAssertFalse($0.isTranslucent) }
        XCTAssertEqual(seen.start, [[255, 255, 255]])
        XCTAssertEqual(seen.on, [[0, 0, 255]])
        // A colour of old is for a bar that nothing shines through.
        seen = colors([p]) { $0.barTintColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1); $0.isTranslucent = false }
        XCTAssertEqual(seen.start, [[255, 255, 255]])
        XCTAssertEqual(seen.on, [[255, 0, 0]])
    }
    /// Measured: a third of a point right under an opaque bar, and none of its own where an app makes a look by itself.
    func testALineUnderIt() {
        let places = [CGPoint(x: 20, y: 115), CGPoint(x: 20, y: 116), CGPoint(x: 20, y: 117)]
        let seen = colors(places) { let a = UINavigationBarAppearance(); a.configureWithOpaqueBackground(); $0.standardAppearance = a; $0.scrollEdgeAppearance = a }.start
        XCTAssertEqual(seen[0], [255, 255, 255])
        XCTAssertLessThan(seen[1][0], 255)
        XCTAssertEqual(seen[2], [255, 255, 255])
        XCTAssertNil(UINavigationBarAppearance().shadowColor)
        XCTAssertNotNil(UITabBarAppearance().shadowColor)
    }
    func testABarByItselfAsksFirst() {
        let ears = Ears(), b = bar { _ in }
        b.delegate = ears
        b.pushItem(UINavigationItem(title: "No"), animated: false)
        b.pushItem(UINavigationItem(title: "Second"), animated: false)
        XCTAssertEqual(b.popItem(animated: false)?.title, "Second")
        XCTAssertEqual(ears.heard, ["should push No", "should push Second", "did push Second", "did pop Second"])
        XCTAssertEqual(b.topItem?.title, "Title")
    }
}
