@_spi(Modules) import UIKit
import XCTest

/// Where the pictures and the words of a bar's buttons are, and how large a picture is where a phone says so.
@MainActor final class BarPictureTests: XCTestCase {
    private func shown(_ set: (UINavigationItem, UINavigationItem) -> Void) async -> UIWindow {
        let w = UIWindow.ofThePhone(), a = UIViewController(), b = UIViewController(), n = UINavigationController(rootViewController: a)
        a.title = "First"
        b.title = "Title"
        set(a.navigationItem, b.navigationItem)
        n.pushViewController(b, animated: false)
        w.rootViewController = n
        w.backgroundColor = .white
        b.view.backgroundColor = .white
        w.makeKeyAndVisible()
        await arrives()
        return w
    }
    /// Where something dark is in a part of the screen, in points
    private func ink(_ w: UIWindow, _ r: CGRect) -> CGRect {
        let p = Pixels(UIGraphicsImageRenderer(bounds: w.bounds).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        var all = CGRect.null
        for y in stride(from: r.minY, to: r.maxY, by: 1 / 3) { for x in stride(from: r.minX, to: r.maxX, by: 1 / 3) where p.at(x + 0.1, y + 0.1)[0] < 110 { all = all.union(CGRect(x: x, y: y, width: 1 / 3, height: 1 / 3)) } }
        return all
    }
    func testASignStandsByWhatItIsLinedUpBy() async {
        let w = await shown { _, i in i.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "star"), style: .plain, target: nil, action: nil) }
        let r = ink(w, CGRect(x: 345, y: 66, width: 38, height: 36))
        XCTAssertEqual(r.midX, 363.833, accuracy: 0.4)
        XCTAssertEqual(r.midY, 83, accuracy: 0.5)
    }
    /// Apple's goes the other way, and only across.
    func testInsetsOfAPicture() async {
        let w = await shown { _, i in
            let b = UIBarButtonItem(image: UIImage(systemName: "star"), style: .plain, target: nil, action: nil)
            b.imageInsets = UIEdgeInsets(top: 6, left: -20, bottom: -6, right: 20)
            i.rightBarButtonItem = b
        }
        let r = ink(w, CGRect(x: 345, y: 66, width: 57, height: 36))
        XCTAssertEqual(r.midX, 383.833, accuracy: 0.4)
        XCTAssertEqual(r.midY, 83, accuracy: 0.5)
    }
    func testWhatLeadsBackSaysWhatItIsGiven() async {
        func back() -> CGRect? { Asked.tree().first { $0.kind == .button && $0.label == "Away" }?.frame }
        let w = await shown { i, _ in i.backBarButtonItem = UIBarButtonItem(title: "Away", style: .plain, target: nil, action: nil) }
        XCTAssertEqual(back()?.width ?? 0, 92.667, accuracy: 0.7)
        let words = ink(w, CGRect(x: 46, y: 66, width: 60, height: 36))
        XCTAssertEqual(words.minX, 51, accuracy: 0.7)
        w.isHidden = true
        let other = await shown { i, _ in i.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil) }
        XCTAssertEqual(Asked.tree().first { $0.kind == .button && $0.frame.minX == 16 }?.frame.width, 44)
        other.isHidden = true
    }
    func testAViewIsAsLargeAsItsPicture() {
        func plate(_ w: CGFloat, _ h: CGFloat) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: w, height: h)).image { $0.fill(CGRect(x: 0, y: 0, width: w, height: h)) } }
        let v = UIImageView()
        v.image = plate(30, 20)
        v.sizeToFit()
        XCTAssertEqual(v.frame.size, CGSize(width: 30, height: 20))
        // With the largest letters it grows, if it is told to.
        let b = UIButton(type: .custom)
        b.setImage(plate(30, 20), for: .normal)
        for one in [v, b] as [UIView] { one.traitOverrides.preferredContentSizeCategory = .accessibilityExtraLarge }
        (v.adjustsImageSizeForAccessibilityContentSizeCategory, b.adjustsImageSizeForAccessibilityContentSizeCategory) = (true, true)
        XCTAssertEqual(v.intrinsicContentSize, CGSize(width: 66, height: 44))
        XCTAssertEqual(b.intrinsicContentSize, CGSize(width: 66, height: 44))
        v.traitOverrides.preferredContentSizeCategory = .extraExtraExtraLarge
        XCTAssertEqual(v.intrinsicContentSize, CGSize(width: 30, height: 20))
    }
}
