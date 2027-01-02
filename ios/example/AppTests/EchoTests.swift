import SwiftUI
@_spi(Modules) import UIKit
import XCTest

/// What goes on beyond its edges as in a mirror, less and less sharp.
@MainActor final class EchoTests: XCTestCase {
    private func picture(_ s: CGSize) -> UIImage { UIGraphicsImageRenderer(size: s).image { c in UIColor.red.setFill(); c.fill(CGRect(origin: .zero, size: s)); UIColor.blue.setFill(); c.fill(CGRect(x: 0, y: 20, width: s.width, height: s.height - 20)) } }
    private func look(_ w: UIWindow) -> Pixels { w.layoutIfNeeded(); return Pixels(UIGraphicsImageRenderer(bounds: w.bounds).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }) }
    /// The first 20 points are red: so are the last before it, and those before them are blue again.
    private func check(_ p: Pixels, from top: CGFloat, _ line: UInt = #line) {
        XCTAssertEqual(p.at(200, top + 10), [255, 0, 0, 255], line: line); XCTAssertEqual(p.at(200, top + 40), [0, 0, 255, 255], line: line)
        XCTAssertEqual(p.at(200, top - 8), [255, 0, 0, 255], line: line)
        let far = p.at(200, top - 50); XCTAssertGreaterThan(far[2], 200, line: line); XCTAssertLessThan(far[0], 60, line: line)
        // Between both it isn't sharp any more.
        let mid = p.at(200, top - 20); XCTAssertTrue((70...190).contains(mid[0]), "\(mid)", line: line)
    }
    func testTheViewOfUIKit() {
        let w = UIWindow.ofThePhone(), c = UIViewController(), v = UIBackgroundExtensionView(frame: w.bounds), i = UIImageView(image: picture(CGSize(width: 402, height: 778)))
        w.rootViewController = c; c.view.addSubview(v); v.contentView = i; w.isHidden = false; defer { w.isHidden = true }
        w.layoutIfNeeded()
        XCTAssertEqual(i.frame, CGRect(x: 0, y: 62, width: 402, height: 778)); XCTAssertTrue(i.superview === v)
        check(look(w), from: 62)
        // Where the app says itself where it is, all around it is filled.
        v.automaticallyPlacesContentView = false; i.frame = CGRect(x: 0, y: 150, width: 402, height: 400)
        let p = look(w); XCTAssertEqual(p.at(200, 145), [255, 0, 0, 255]); XCTAssertEqual(p.at(200, 560), [0, 0, 255, 255])
        v.contentView = nil; XCTAssertNil(i.superview)
    }
    func testTheEffectOfSwiftUI() {
        let w = UIWindow.ofThePhone(); w.rootViewController = UIHostingController(rootView: Image(uiImage: picture(CGSize(width: 402, height: 778))).resizable().backgroundExtensionEffect()); w.isHidden = false; defer { w.isHidden = true }
        check(look(w), from: 62)
    }
}
