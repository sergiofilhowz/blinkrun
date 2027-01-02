import UIKit
import XCTest

/// Buttons that nobody gave a configuration: where their words and pictures stand, and what shows that they are pressed, off or chosen. The numbers are
/// those that Apple's have.
@MainActor final class PlainButtonTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: UIScreen.main.bounds); window.rootViewController = UIViewController(); window.isHidden = false; window.overrideUserInterfaceStyle = .light }
    override func tearDown() async throws { window.isHidden = true }
    private func square(_ w: CGFloat, _ h: CGFloat) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: w, height: h)).image { c in UIColor.orange.setFill(); c.fill(CGRect(x: 0, y: 0, width: w, height: h)) } }
    private func button(_ type: UIButton.ButtonType = .custom, _ title: String? = "Title", _ image: UIImage? = nil, _ size: CGSize? = nil) -> UIButton {
        let b = UIButton(type: type)
        b.setTitle(title, for: .normal)
        b.setImage(image, for: .normal)
        if let size { b.frame.size = size } else { b.sizeToFit() }
        window.rootViewController!.view.addSubview(b)
        b.layoutIfNeeded()
        return b
    }
    private func assert(_ a: CGRect, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, line: UInt = #line) {
        for (p, q) in [(a.minX, x), (a.minY, y), (a.width, w), (a.height, h)] { XCTAssertEqual(p, q, accuracy: 0.01, "\(a)", line: line) }
    }
    /// The words and the picture are where they belong before anybody lays anything out.
    func testPlacesAreThereBeforeALayout() {
        let b = UIButton(frame: CGRect(x: 10, y: 10, width: 100, height: 100))
        b.setTitle("Title", for: .normal)
        b.setImage(UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { UIColor.green.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 10, height: 10)) }, for: .normal)
        func near(_ a: CGRect?, _ b: CGRect, line: UInt = #line) { XCTAssertEqual(a?.minX ?? -1, b.minX, accuracy: 0.34, line: line); XCTAssertEqual(a?.minY ?? -1, b.minY, accuracy: 0.34, line: line); XCTAssertEqual(a?.size ?? .zero, b.size, line: line) }
        near(b.imageView?.frame, CGRect(x: 27.333, y: 45, width: 10, height: 10))
        near(b.titleLabel?.frame, CGRect(x: 37.667, y: 39, width: 35, height: 22))
        b.imageEdgeInsets = UIEdgeInsets(top: 0, left: -10, bottom: 0, right: 10)
        b.titleEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: -10)
        b.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        near(b.imageView?.frame, CGRect(x: 17.333, y: 45, width: 10, height: 10))
        near(b.titleLabel?.frame, CGRect(x: 47.667, y: 39, width: 35, height: 22))
        // Who puts them elsewhere finds them there.
        b.titleLabel?.frame.origin.x = 3
        XCTAssertEqual(b.titleLabel?.frame.minX, 3)
    }
    func testHowLargeTheyAre() {
        XCTAssertEqual(button().bounds.size, CGSize(width: 35, height: 34))
        XCTAssertEqual(button(.system).bounds.size, CGSize(width: 30, height: 30))
        XCTAssertEqual(button(.custom, nil).bounds.size, CGSize(width: 30, height: 34))
        // A picture alone is as high as a line of words.
        XCTAssertEqual(button(.custom, nil, square(20, 20)).bounds.size, CGSize(width: 20, height: 22))
        XCTAssertEqual(button(.custom, "Title", square(20, 20)).bounds.size, CGSize(width: 55, height: 22))
        let star = button(.custom, "Title", UIImage(systemName: "star")).bounds.size
        XCTAssertEqual(star.width, 57, accuracy: 0.01)
        XCTAssertEqual(star.height, 22.333, accuracy: 0.01)
        let b = button()
        b.setBackgroundImage(square(80, 50), for: .normal)
        XCTAssertEqual(b.intrinsicContentSize, CGSize(width: 80, height: 50))
        b.setBackgroundImage(square(10, 5), for: .normal)
        XCTAssertEqual(b.intrinsicContentSize, CGSize(width: 35, height: 22))
    }
    /// What a symbol says of its size goes before what the button prefers, and a system button prefers large ones unless the app says what it does.
    func testHowLargeASymbolIs() {
        func star(_ own: UIImage.SymbolConfiguration?) -> UIImage { UIImage(systemName: "star.fill", withConfiguration: own)! }
        func wide(_ own: UIImage.SymbolConfiguration?, _ wish: UIImage.SymbolConfiguration?) -> CGFloat { let b = UIButton(type: .system); b.setImage(star(own), for: .normal); b.setPreferredSymbolConfiguration(wish, forImageIn: .normal); return b.intrinsicContentSize.width }
        func seen(_ own: UIImage.SymbolConfiguration?, _ wish: UIImage.SymbolConfiguration?) -> CGFloat { let v = UIImageView(image: star(own)); v.preferredSymbolConfiguration = wish; return v.intrinsicContentSize.width }
        let bold = UIImage.SymbolConfiguration(pointSize: 30, weight: .bold), twenty = UIImage.SymbolConfiguration(pointSize: 20), title = UIImage.SymbolConfiguration(textStyle: .title1)
        for (a, b) in [(wide(nil, nil), 28), (wide(twenty, nil), 32.667), (wide(twenty, bold), 26.667), (wide(.init(scale: .medium), nil), 22), (wide(nil, .unspecified), 22), (wide(title, .init(weight: .bold)), 37.333)] as [(CGFloat, CGFloat)] { XCTAssertEqual(a, b, accuracy: 0.01) }
        for (a, b) in [(seen(nil, nil), 22), (seen(twenty, bold), 26.667), (seen(bold, twenty), 39.667), (seen(.init(scale: .large), .init(scale: .small)), 28)] as [(CGFloat, CGFloat)] { XCTAssertEqual(a, b, accuracy: 0.01) }
    }
    /// A capsule around a picture alone is round.
    func testACapsuleAroundAPicture() {
        func size(_ c: UIButton.Configuration, _ i: UIImage?, _ how: (inout UIButton.Configuration) -> Void = { _ in }) -> CGSize { var c = c; c.image = i; how(&c); return UIButton(configuration: c).intrinsicContentSize }
        func same(_ a: CGSize, _ w: CGFloat, _ h: CGFloat, line: UInt = #line) { XCTAssertEqual(a.width, w, accuracy: 0.01, line: line); XCTAssertEqual(a.height, h, accuracy: 0.01, line: line) }
        let star = UIImage(systemName: "star.fill")
        same(size(.glass(), star), 34.333, 34.333)
        same(size(.filled(), star), 52, 34.333)
        same(size(.filled(), star) { $0.cornerStyle = .capsule }, 34.333, 34.333)
        same(size(.glass(), star) { $0.cornerStyle = .medium }, 52, 34.333)
        same(size(.glass(), star) { $0.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 30, bottom: 10, trailing: 20) }, 40.333, 40.333)
        // About another picture it goes around its insets.
        same(size(.glass(), square(20, 10)), 44, 44)
        same(size(.filled(), square(20, 10)), 44, 24)
        // A tall symbol stays inside.
        same(size(.plain(), star) { $0.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 30, weight: .bold) }, 75, 51)
    }
    func testWhereThePartsStand() {
        let size = CGSize(width: 200, height: 60), b = button(.custom, "Title", square(20, 20), size)
        assert(b.titleLabel!.frame, 92.667, 19, 35, 22)
        assert(b.imageView!.frame, 72.333, 20, 20, 20)
        b.titleEdgeInsets.left = 10
        b.layoutIfNeeded()
        assert(b.titleLabel!.frame, 97.667, 19, 35, 22)
        assert(b.imageView!.frame, 72.333, 20, 20, 20)
        b.titleEdgeInsets.left = 0
        b.contentHorizontalAlignment = .fill
        b.layoutIfNeeded()
        assert(b.titleLabel!.frame, 72.667, 19, 127.273, 22)
        assert(b.imageView!.frame, 0, 20, 72.727, 20)
        b.semanticContentAttribute = .forceRightToLeft
        b.contentHorizontalAlignment = .leading
        b.layoutIfNeeded()
        assert(b.titleLabel!.frame, 145, 19, 35, 22)
        assert(b.imageView!.frame, 180, 20, 20, 20)
        // Words that have no room are cut in their middle, and a picture is no larger than the button.
        let long = button(.custom, "Title", square(300, 100), size)
        assert(long.imageView!.frame, 0, 0, 200, 60)
        XCTAssertEqual(long.titleLabel!.frame.width, 0)
        XCTAssertEqual(long.titleLabel!.lineBreakMode, .byTruncatingMiddle)
        XCTAssertEqual(long.contentRect(forBounds: long.bounds), CGRect(origin: .zero, size: size))
        XCTAssertEqual(button(.custom, "Title", nil, size).contentRect(forBounds: CGRect(origin: .zero, size: size)), CGRect(x: 0, y: 6, width: 200, height: 48))
    }
    /// The colour at a place of a button of 76 by 44 with a picture of 40 by 30 in its middle
    private func colour(_ b: UIButton, _ x: CGFloat, _ y: CGFloat) -> [Int] {
        b.layoutIfNeeded()
        var p = [UInt8](repeating: 0, count: 4)
        let c = CGContext(data: &p, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x: -x, y: y + 1)
        c.scaleBy(x: 1, y: -1)
        b.layer.render(in: c)
        return p.map(Int.init)
    }
    private func near(_ a: [Int], _ b: [Int], line: UInt = #line) { XCTAssertTrue(zip(a, b).allSatisfy { abs($0 - $1) <= 2 }, "\(a) \(b)", line: line) }
    func testWhatShowsHowTheyAre() {
        let size = CGSize(width: 76, height: 44), b = button(.custom, nil, square(40, 30), size)
        near(colour(b, 30, 20), [255, 128, 0, 255])
        b.isHighlighted = true
        near(colour(b, 30, 20), [136, 68, 0, 255])
        b.adjustsImageWhenHighlighted = false
        near(colour(b, 30, 20), [255, 128, 0, 255])
        b.isHighlighted = false
        b.isEnabled = false
        near(colour(b, 30, 20), [128, 64, 0, 128])
        let s = button(.system, "Title", nil, size)
        s.tintColor = .red
        XCTAssertFalse(s.adjustsImageWhenHighlighted)
        s.isHighlighted = true
        s.layoutIfNeeded()
        XCTAssertEqual(s.titleLabel!.alpha, 0.2, accuracy: 0.001)
        s.overrideUserInterfaceStyle = .dark
        s.isHighlighted = false
        s.isHighlighted = true
        s.layoutIfNeeded()
        XCTAssertEqual(s.titleLabel!.alpha, 0.4, accuracy: 0.001)
        // One that is chosen has its colour behind its words.
        s.isHighlighted = false
        XCTAssertEqual(colour(s, 20, 20)[3], 0)
        s.isSelected = true
        near(colour(s, 20, 20), [255, 0, 0, 255])
        XCTAssertEqual(colour(s, 14, 20)[3], 0)
    }
    func testAFingerGoesThroughOneThatIsOff() {
        let b = button(.custom, "Title", nil, CGSize(width: 80, height: 40)), room = window.rootViewController!.view!
        XCTAssertTrue(room.hitTest(CGPoint(x: 20, y: 20), with: nil) === b)
        b.isEnabled = false
        XCTAssertTrue(room.hitTest(CGPoint(x: 20, y: 20), with: nil) === room)
    }
}
