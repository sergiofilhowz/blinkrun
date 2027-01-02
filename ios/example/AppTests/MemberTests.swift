import Observation
import UIKit
import XCTest

/// What apps ask of controls, views and controllers besides what is drawn
@MainActor final class MemberTests: XCTestCase {
    @Observable final class Model { var words = "a"; var count = 1 }
    private final class Told: UIView {
        let model: Model
        var did: [String] = []
        init(_ m: Model) { model = m; super.init(frame: CGRect(x: 0, y: 0, width: 50, height: 50)) }
        required init?(coder: NSCoder) { fatalError() }
        override func updateProperties() { super.updateProperties(); did.append("properties \(model.words)") }
        override func layoutSubviews() { super.layoutSubviews(); did.append("layout \(model.count)") }
    }
    private func window() -> UIWindow { let w = UIWindow(frame: UIScreen.main.bounds); w.rootViewController = UIViewController(); w.isHidden = false; return w }
    private func turn() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)) }

    func testAViewHearsOfAModelThatItRead() {
        let w = window(), m = Model(), v = Told(m)
        w.rootViewController!.view.addSubview(v)
        w.layoutIfNeeded()
        XCTAssertEqual(v.did, ["properties a", "layout 1"])
        v.did = []
        m.words = "b"
        XCTAssertEqual(v.did, [])
        turn()
        XCTAssertEqual(v.did, ["properties b"])
        m.count = 2
        turn()
        XCTAssertEqual(v.did, ["properties b", "layout 2"])
        w.isHidden = true
    }
    func testActionsGoByTheirNames() {
        let c = UIControl(), id = UIAction.Identifier("one")
        var heard: [String] = []
        c.addAction(UIAction(identifier: id) { _ in heard.append("first") }, for: [.touchUpInside, .valueChanged])
        c.sendActions(for: .valueChanged)
        c.addAction(UIAction(identifier: id) { _ in heard.append("second") }, for: .valueChanged)
        c.sendActions(for: .valueChanged)
        c.sendActions(for: .touchUpInside)
        XCTAssertEqual(heard, ["first", "second", "first"])
        XCTAssertEqual(c.allControlEvents, [.touchUpInside, .valueChanged])
        c.removeAction(identifiedBy: id, for: .allEvents)
        XCTAssertEqual(c.allControlEvents, [])
    }
    func testAButtonsInsetsPushItsParts() {
        let b = UIButton(type: .custom), i = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { _ in }
        b.setImage(i, for: .normal)
        b.setTitle("Words", for: .normal)
        b.frame = CGRect(x: 0, y: 0, width: 200, height: 40)
        b.layoutIfNeeded()
        let image = b.imageView!.frame, title = b.titleLabel!.frame
        XCTAssertEqual(image.maxX, title.minX, accuracy: 0.5)
        b.titleEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: -10)
        b.layoutIfNeeded()
        XCTAssertEqual(b.titleLabel!.frame.minX, title.minX + 10, accuracy: 0.5)
        XCTAssertEqual(b.imageView!.frame, image)
        (b.titleEdgeInsets, b.contentHorizontalAlignment) = (.zero, .left)
        b.layoutIfNeeded()
        XCTAssertEqual(b.imageView!.frame.minX, 0)
        b.contentHorizontalAlignment = .right
        b.layoutIfNeeded()
        XCTAssertEqual(b.titleLabel!.frame.maxX, 200, accuracy: 0.5)
    }
    func testAFontGrowsWithTheWordsOfThePhone() {
        let w = window(), l = UILabel()
        l.font = .preferredFont(forTextStyle: .body)
        w.rootViewController!.view.addSubview(l)
        w.rootViewController!.view.traitOverrides.preferredContentSizeCategory = .accessibilityLarge; l.updateTraitsIfNeeded()
        XCTAssertEqual(l.font.pointSize, 17)
        l.adjustsFontForContentSizeCategory = true
        XCTAssertEqual(l.font.pointSize, 33)
        l.maximumContentSizeCategory = .extraLarge
        XCTAssertEqual(l.font.pointSize, 19)
        w.isHidden = true
    }
    func testPicturesRunOneAfterTheOther() {
        let all = (0..<3).map { _ in UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { _ in } }, v = UIImageView(image: all[0])
        v.animationImages = all
        (v.animationDuration, v.animationRepeatCount) = (0.06, 1)
        v.startAnimating()
        XCTAssertTrue(v.isAnimating)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertFalse(v.isAnimating)
        let moving = UIImage.animatedImage(with: all, duration: 1)!
        XCTAssertEqual(moving.images?.count, 3)
        XCTAssertEqual(moving.size, CGSize(width: 10, height: 10))
    }
    func testAContainerMayTellItsChildrenItself() {
        final class Box: UIViewController { override var shouldAutomaticallyForwardAppearanceMethods: Bool { false } }
        final class Child: UIViewController { var did: [String] = []; override func viewWillAppear(_ a: Bool) { did.append("will") }; override func viewDidAppear(_ a: Bool) { did.append("did") }; override func viewWillDisappear(_ a: Bool) { did.append("goes") } }
        let w = window(), box = Box(), c = Child()
        w.rootViewController = box
        turn()
        box.addChild(c)
        box.view.addSubview(c.view)
        c.didMove(toParent: box)
        turn()
        XCTAssertEqual(c.did, [])
        c.beginAppearanceTransition(true, animated: false)
        XCTAssertEqual(c.did, ["will"])
        c.endAppearanceTransition()
        XCTAssertEqual(c.did, ["will", "did"])
        w.isHidden = true
    }
    func testCornersGoByWhatTheyLieIn() {
        let out = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), v = UIView(frame: CGRect(x: 10, y: 10, width: 180, height: 180))
        out.cornerConfiguration = .corners(radius: 30)
        out.addSubview(v)
        v.cornerConfiguration = .uniformCorners(radius: .containerConcentric(minimum: 4))
        out.layoutIfNeeded()
        XCTAssertEqual(v.effectiveRadius(corner: .topLeft), 20)
        v.frame = CGRect(x: 40, y: 40, width: 50, height: 50)
        v.layoutIfNeeded()
        XCTAssertEqual(v.effectiveRadius(corner: .topLeft), 4)
    }
    /// Many bytes are compared at once, and the first two that differ still say which is more.
    func testBytesAreComparedUpToTheFirstThatDiffer() {
        let a = [UInt8](repeating: 7, count: 1000)
        XCTAssertEqual(memcmp(a, a, 1000), 0)
        for i in [0, 1, 7, 8, 63, 64, 500, 998] {
            var b = a
            (b[i], b[999]) = (200, 0)
            XCTAssertEqual([memcmp(a, b, 1000), memcmp(a, b, i), memcmp(a, b, i + 1), memcmp(b, a, 1000)].map { $0.signum() }, [-1, 0, -1, 1], "at \(i)")
        }
    }
}
