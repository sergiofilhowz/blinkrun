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
    /// An item of its own shows whatever its mode is, a picture of it before words; mere words only in the usual mode; and none beside a title that needs the room, which keeps clear of the buttons.
    func testWhatLeadsBackInWhatRoom() async {
        let long = "As long as any of them can be, and longer"
        func item(_ t: String?, _ i: String? = nil) -> UIBarButtonItem { let b = UIBarButtonItem(title: t, style: .plain, target: nil, action: nil); b.image = i.flatMap { UIImage(systemName: $0) }; return b }
        func seen(_ set: (UINavigationItem, UINavigationItem) -> Void) async -> (back: String, wide: CGFloat, title: CGRect) {
            let w = await shown { set($0, $1); $1.rightBarButtonItem = item(nil, "star") }, all = Asked.tree()
            defer { w.isHidden = true }
            let b = all.first { $0.name == "BackButton" }
            return (b?.label ?? "", ((b?.frame.width ?? 0) * 3).rounded() / 3, all.first { $0.kind == .staticText && ["Title", long].contains($0.label) }?.frame ?? .zero)
        }
        for (name, label, wide, set) in [
            ("nothing", "First", 44, { _ in }), ("words", "Away", 92.667, { $0.backButtonTitle = "Away" }), ("generic words", "Away", 44, { $0.backButtonTitle = "Away"; $0.backButtonDisplayMode = .generic }),
            ("generic", "Away", 92.667, { $0.backBarButtonItem = item("Away"); $0.backButtonDisplayMode = .generic }), ("minimal", "Away", 92.667, { $0.backBarButtonItem = item("Away"); $0.backButtonDisplayMode = .minimal }),
            ("empty", "First", 44, { $0.backBarButtonItem = item("") }), ("both", "Away", 92.667, { $0.backBarButtonItem = item("Away"); $0.backButtonTitle = "Words" }),
            ("picture", "home", 82.333, { $0.backBarButtonItem = item(nil, "house") }), ("picture and words", "Home", 82.333, { $0.backBarButtonItem = item("Home", "house") }),
            ("loud", "Away", 93.667, { let b = item("Away"); b.style = .prominent; $0.backBarButtonItem = b }), ("long", long, 44, { $0.backBarButtonItem = item(long) }),
        ] as [(String, String, CGFloat, (UINavigationItem) -> Void)] {
            let s = await seen { a, _ in set(a) }
            XCTAssertEqual(s.back, label, name)
            XCTAssertEqual(s.wide, wide, accuracy: 0.01, name)
            XCTAssertEqual(s.title.midX, 200.833, accuracy: 0.4, name)
        }
        let s = await seen { a, b in a.backBarButtonItem = item("Away"); b.title = long }
        XCTAssertEqual(s.wide, 44)
        XCTAssertEqual([s.title.minX, s.title.width], [72, 258], "it ends before the button after it")
    }
    func testAViewIsAsLargeAsItsPicture() {
        func plate(_ w: CGFloat, _ h: CGFloat) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: w, height: h)).image { $0.fill(CGRect(x: 0, y: 0, width: w, height: h)) } }
        let v = UIImageView(frame: CGRect(x: 0, y: 0, width: 31, height: 17))
        XCTAssertEqual(v.sizeThatFits(CGSize(width: 50, height: 60)), .zero, "none has no size")
        v.image = plate(30, 20)
        v.sizeToFit()
        XCTAssertEqual(v.frame.size, CGSize(width: 30, height: 20))
        // With the largest letters it grows, if it is told to.
        let b = UIButton(type: .custom)
        b.setImage(plate(30, 20), for: .normal)
        for one in [v, b] as [UIView] { one.traitOverrides.preferredContentSizeCategory = .accessibilityExtraLarge; one.updateTraitsIfNeeded() }
        (v.adjustsImageSizeForAccessibilityContentSizeCategory, b.adjustsImageSizeForAccessibilityContentSizeCategory) = (true, true)
        XCTAssertEqual(v.intrinsicContentSize, CGSize(width: 66, height: 44))
        XCTAssertEqual(b.intrinsicContentSize, CGSize(width: 66, height: 44))
        v.traitOverrides.preferredContentSizeCategory = .extraExtraExtraLarge
        XCTAssertEqual(v.intrinsicContentSize, CGSize(width: 30, height: 20))
    }
}
