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
    /// The colour in the middle of a place
    private func color(_ v: UIView, _ p: CGPoint) -> [Int] {
        let i = UIGraphicsImageRenderer(bounds: CGRect(x: p.x, y: p.y, width: 1, height: 1)).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }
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
    func testAGround() {
        let solid = bar { b in let a = UINavigationBarAppearance(); a.configureWithOpaqueBackground(); a.backgroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1); b.standardAppearance = a; b.scrollEdgeAppearance = a }
        XCTAssertEqual(color(solid, CGPoint(x: 20, y: 30)), [255, 0, 0])
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { UIColor(red: 0, green: 0, blue: 1, alpha: 1).setFill(); $0.fill(CGRect(x: 0, y: 0, width: 10, height: 10)) }
        XCTAssertEqual(color(bar { $0.setBackgroundImage(picture, for: .default) }, CGPoint(x: 20, y: 30)), [0, 0, 255])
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
