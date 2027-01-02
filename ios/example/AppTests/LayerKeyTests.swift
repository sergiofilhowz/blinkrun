import UIKit
import XCTest

/// A layer takes values by any name, and an app's own class may have some that move.
@MainActor final class LayerKeyTests: XCTestCase {
    class Dial: CALayer {
        @NSManaged var level: CGFloat
        @NSManaged var ink: CGColor?
        @NSManaged var place: CGPoint
        var seen: [CGFloat] = []
        override class func needsDisplay(forKey key: String) -> Bool { key == "level" || super.needsDisplay(forKey: key) }
        override func display() { seen.append(presentation()?.level ?? level) }
    }
    /// It has an `init` of its own and none without parameters.
    class Named: CALayer {
        let title: String
        init(title: String) { self.title = title; super.init() }
        override init(layer: Any) { title = (layer as! Named).title; super.init(layer: layer) }
        required init?(coder: NSCoder) { nil }
    }
    class Rows: UICollectionViewLayout {
        let height: CGFloat
        init(height: CGFloat) { self.height = height; super.init() }
        required init?(coder: NSCoder) { nil }
    }

    func testValuesByAnyName() {
        let l = CALayer()
        XCTAssertNil(l.value(forKey: "foo"))
        l.setValue(5, forKey: "foo"); XCTAssertEqual(l.value(forKey: "foo") as? Int, 5)
        l.setValue(["bar": 7], forKey: "foo"); XCTAssertEqual(l.value(forKeyPath: "foo.bar") as? Int, 7)
        l.setValue(nil, forKey: "foo"); XCTAssertNil(l.value(forKey: "foo"))
        l.setValue(3, forKeyPath: "transform.scale.x"); XCTAssertEqual(l.transform.m11, 3)
        l.setValue(CGSize(width: 4, height: 5), forKeyPath: "transform.translation"); XCTAssertEqual(l.transform.m42, 5)
    }

    func testAClassWithValuesOfItsOwn() {
        let d = Dial()
        XCTAssertEqual(d.level, 0); XCTAssertNil(d.ink); XCTAssertEqual(d.place, .zero)
        d.level = 4; d.place = CGPoint(x: 1, y: 2); d.ink = UIColor.red.cgColor
        XCTAssertEqual(d.level, 4); XCTAssertEqual(d.place.y, 2); XCTAssertEqual(d.ink?.components?.first, 1)
        XCTAssertEqual(d.value(forKey: "level") as? CGFloat, 4)
        d.setValue(9, forKey: "level"); XCTAssertEqual(d.level, 9)
        // A copy made by hand hasn't them; the one that is shown has.
        XCTAssertEqual(Dial(layer: d).level, 0)
        XCTAssertEqual(Named(layer: Named(title: "a")).title, "a")
        XCTAssertEqual(Rows(height: 3).height, 3)
    }

    /// A mask belongs to the layer that it cuts, and is laid out with it.
    func testAMaskHasItsLayer() {
        class Counted: CALayer { var laid = 0; override func layoutSublayers() { laid += 1 } }
        let l = CALayer(), m = Counted()
        l.mask = m
        XCTAssertTrue(m.superlayer === l); XCTAssertNil(l.sublayers)
        m.bounds.size = CGSize(width: 5, height: 5); m.setNeedsLayout(); l.layoutIfNeeded(); XCTAssertEqual(m.laid, 1)
        m.removeFromSuperlayer(); XCTAssertNil(l.mask); XCTAssertNil(m.superlayer)
    }

    /// While one moves, the layer is asked to show each step, and is as it was told to be after that.
    func testAValueOfItsOwnMoves() async throws {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), d = Dial()
        w.windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        w.isHidden = false
        d.frame = CGRect(x: 0, y: 0, width: 50, height: 50)
        w.layer.addSublayer(d)
        try await Task.sleep(nanoseconds: 100_000_000)
        d.level = 1
        let a = CABasicAnimation(keyPath: "level")
        (a.fromValue, a.toValue, a.duration) = (10, 20, 0.4)
        d.add(a, forKey: nil)
        try await Task.sleep(nanoseconds: 200_000_000)
        let now = try XCTUnwrap(d.presentation()).level
        XCTAssertEqual(d.level, 1); XCTAssertTrue(now > 11 && now < 19, "\(now)")
        try await Task.sleep(nanoseconds: 400_000_000)
        let way = d.seen.filter { $0 > 10 && $0 < 20 }
        XCTAssertGreaterThan(way.count, 5); XCTAssertEqual(way, way.sorted()); XCTAssertEqual(d.seen.last, 1)
    }
    /// Its first picture is of its beginning, however long what came before it in that turn takes.
    func testItGoesFromItsFirstPicture() async throws {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), d = Dial()
        w.windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        w.isHidden = false
        d.frame = CGRect(x: 0, y: 0, width: 50, height: 50)
        w.layer.addSublayer(d)
        try await Task.sleep(nanoseconds: 100_000_000)
        d.level = 1
        let a = CABasicAnimation(keyPath: "level")
        (a.fromValue, a.toValue, a.duration) = (10, 20, 0.4)
        d.add(a, forKey: nil)
        Thread.sleep(forTimeInterval: 0.15)
        try await Task.sleep(nanoseconds: 700_000_000)
        let way = d.seen.filter { $0 >= 10 && $0 < 20 }
        XCTAssertLessThan(try XCTUnwrap(way.first), 11.5); XCTAssertEqual(way, way.sorted()); XCTAssertEqual(d.seen.last, 1)
    }
}
