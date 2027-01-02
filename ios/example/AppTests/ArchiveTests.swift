@testable import Showcase
import XCTest
import UIKit

/// Views that `NSKeyedArchiver` keeps, and what comes back.
@MainActor final class ArchiveTests: XCTestCase {
    final class Own: UIView {
        var own = 1, by = "code"
        override init(frame: CGRect) { super.init(frame: frame) }
        required init?(coder: NSCoder) { super.init(coder: coder); own = coder.decodeInteger(forKey: "own"); by = "coder" }
        override func encode(with coder: NSCoder) { super.encode(with: coder); coder.encode(own, forKey: "own") }
    }
    final class Shown: UIImageView { var by = "code"; override init(image: UIImage?) { super.init(image: image) }; required init?(coder: NSCoder) { super.init(coder: coder); by = "coder" } }
    private func copy<V: UIView>(_ v: V) throws -> V {
        let u = try NSKeyedUnarchiver(forReadingFrom: NSKeyedArchiver.archivedData(withRootObject: v, requiringSecureCoding: false))
        u.requiresSecureCoding = false
        let o = u.decodeObject(forKey: NSKeyedArchiveRootObjectKey)
        XCTAssertNil(u.error)
        return try XCTUnwrap(o as? V)
    }
    func testAViewComesBack() throws {
        let v = UIView(frame: CGRect(x: 20, y: 120, width: 200, height: 100))
        v.transform = CGAffineTransform(rotationAngle: 0.1)
        (v.alpha, v.isHidden, v.isOpaque, v.clipsToBounds, v.contentMode, v.tag, v.autoresizingMask, v.tintColor, v.backgroundColor) = (0.5, true, false, true, .center, 7, [.flexibleWidth, .flexibleTopMargin], .systemRed, .systemTeal)
        v.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4)
        v.setContentHuggingPriority(UILayoutPriority(600), for: .horizontal)
        let c = try copy(v)
        XCTAssertFalse(c === v)
        XCTAssertEqual(c.bounds, v.bounds)
        XCTAssertEqual(c.center, v.center)
        XCTAssertEqual(c.transform, v.transform)
        XCTAssertEqual([c.alpha, CGFloat(c.tag), CGFloat(c.contentMode.rawValue), CGFloat(c.autoresizingMask.rawValue)], [0.5, 7, CGFloat(UIView.ContentMode.center.rawValue), 10])
        XCTAssertEqual([c.isHidden, c.isOpaque, c.clipsToBounds, c.isUserInteractionEnabled], [true, false, true, true])
        XCTAssertEqual(c.directionalLayoutMargins.leading, 2)
        XCTAssertEqual(c.contentHuggingPriority(for: .horizontal).rawValue, 600)
        XCTAssertEqual(c.contentHuggingPriority(for: .vertical).rawValue, 250)
        XCTAssertEqual(c.backgroundColor?.cgColor, UIColor.systemTeal.cgColor)
        XCTAssertEqual(c.tintColor.cgColor, UIColor.systemRed.cgColor)
    }
    func testWhatIsInItAndHowItIsTied() throws {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 200)), a = UILabel(), b = Own(frame: CGRect(x: 5, y: 6, width: 7, height: 8))
        (a.translatesAutoresizingMaskIntoConstraints, a.text, a.font, a.textAlignment, b.own) = (false, "Words", .boldSystemFont(ofSize: 21), .right, 3)
        box.addSubview(a); box.addSubview(b)
        NSLayoutConstraint.activate([a.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 11), a.topAnchor.constraint(equalTo: box.safeAreaLayoutGuide.topAnchor, constant: 12), a.widthAnchor.constraint(equalToConstant: 50), a.heightAnchor.constraint(equalTo: a.widthAnchor, multiplier: 2)])
        let c = try copy(box)
        c.layoutIfNeeded()
        let l = try XCTUnwrap(c.subviews.first as? UILabel), o = try XCTUnwrap(c.subviews.last as? Own)
        XCTAssertEqual([l.frame.minX, l.frame.minY, l.frame.width, l.frame.height].map { $0.rounded() }, [11, 12, 50, 100])
        XCTAssertEqual([l.text, l.font.fontName], ["Words", a.font.fontName])
        XCTAssertEqual(l.font.pointSize, 21)
        XCTAssertEqual(l.textAlignment, .right)
        XCTAssertEqual(o.own, 3)
        XCTAssertEqual(o.by, "coder")
        XCTAssertEqual(o.frame, CGRect(x: 5, y: 6, width: 7, height: 8))
    }
    func testAButtonSaysWhatItSaid() throws {
        let b = UIButton(type: .system)
        b.setTitle("Press", for: .normal)
        b.setTitle("Pressed", for: .highlighted)
        b.setTitleColor(.red, for: .normal)
        b.setImage(UIImage(systemName: "star"), for: .normal)
        b.isEnabled = false
        let c = try copy(b)
        XCTAssertEqual([c.title(for: .normal), c.title(for: .highlighted)], ["Press", "Pressed"])
        XCTAssertEqual(c.buttonType, .system)
        XCTAssertNotNil(c.image(for: .normal))
        XCTAssertFalse(c.isEnabled)
        XCTAssertEqual(c.titleColor(for: .normal)?.cgColor, UIColor.red.cgColor)
    }
    /// An app puts a class of its own in the place of the one that is in the archive.
    func testAnotherClassInItsPlace() throws {
        let u = try NSKeyedUnarchiver(forReadingFrom: NSKeyedArchiver.archivedData(withRootObject: UIImageView(), requiringSecureCoding: false))
        u.requiresSecureCoding = false
        u.setClass(Shown.self, forClassName: NSStringFromClass(UIImageView.self))
        let v = try XCTUnwrap(u.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? Shown)
        XCTAssertEqual(v.by, "coder")
        XCTAssertFalse(v.isUserInteractionEnabled)
    }
    /// A view is no thing for a secure archive.
    func testASecureArchiveHasNoViews() { XCTAssertThrowsError(try NSKeyedArchiver.archivedData(withRootObject: UIView(), requiringSecureCoding: true)) }
}
