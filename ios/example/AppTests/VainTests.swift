import UIKit
import XCTest

/// Who says again in each of its layouts what is so already isn't laid out for ever.
@MainActor final class VainTests: XCTestCase {
    private final class Laid: UIView {
        var laid = 0, said: () -> Void = {}
        override func layoutSubviews() { super.layoutSubviews(); laid += 1; said() }
    }
    func testWhatIsSaidAgainAsksForNoLayout() {
        var vain: [String] = []
        func one<V: UIView>(_ name: String, _ v: V, _ say: @escaping (V) -> Void) {
            let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), l = Laid(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
            v.frame = CGRect(x: 10, y: 10, width: 100, height: 50)
            l.addSubview(v); w.addSubview(l); w.isHidden = false
            say(v)
            w.layoutIfNeeded()
            l.said = { say(v) }
            l.laid = 0
            l.setNeedsLayout()
            w.layoutIfNeeded()
            if l.laid > 1 { vain.append("\(name) \(l.laid)") }
            w.isHidden = true
        }
        let font = UIFont.systemFont(ofSize: 15), i = UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4), picture = UIImage(systemName: "star")
        one("frame", UIView()) { $0.frame = CGRect(x: 1, y: 2, width: 30, height: 40) }
        one("bounds", UIView()) { $0.bounds = CGRect(x: 1, y: 2, width: 30, height: 40) }
        one("center", UIView()) { $0.center = CGPoint(x: 40, y: 40) }
        one("transform", UIView()) { $0.transform = CGAffineTransform(scaleX: 2, y: 2) }
        one("isHidden", UIView()) { $0.isHidden = true }
        one("alpha", UIView()) { $0.alpha = 0.5 }
        one("backgroundColor", UIView()) { $0.backgroundColor = .red }
        one("tintColor", UIView()) { $0.tintColor = .red }
        one("layoutMargins", UIView()) { $0.layoutMargins = i }
        one("directional", UIView()) { $0.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4) }
        one("preserves", UIView()) { $0.preservesSuperviewLayoutMargins = true }
        one("insetsLayoutMargins", UIView()) { $0.insetsLayoutMarginsFromSafeArea = false }
        one("semantic", UIView()) { $0.semanticContentAttribute = .forceLeftToRight }
        one("style", UIView()) { $0.overrideUserInterfaceStyle = .dark }
        one("hugging", UIView()) { $0.setContentHuggingPriority(.required, for: .horizontal) }
        one("compression", UIView()) { $0.setContentCompressionResistancePriority(.required, for: .horizontal) }
        one("cornerRadius", UIView()) { $0.layer.cornerRadius = 4 }
        one("clips", UIView()) { $0.clipsToBounds = true }
        one("mask", UIView()) { $0.autoresizingMask = .flexibleWidth }
        one("bring", UIView()) { $0.superview?.bringSubviewToFront($0) }
        one("send", UIView()) { $0.superview?.sendSubviewToBack($0) }
        one("text", UILabel()) { $0.text = "a" }
        one("attributed", UILabel()) { $0.attributedText = NSAttributedString(string: "a") }
        one("font", UILabel()) { $0.font = font }
        one("lines", UILabel()) { $0.numberOfLines = 0 }
        one("alignment", UILabel()) { $0.textAlignment = .center }
        one("breaks", UILabel()) { $0.lineBreakMode = .byCharWrapping }
        one("widest", UILabel()) { $0.preferredMaxLayoutWidth = 90 }
        one("shrinks", UILabel()) { $0.adjustsFontSizeToFitWidth = true; $0.minimumScaleFactor = 0.5 }
        one("textColor", UILabel()) { $0.textColor = .red }
        one("title", UIButton(type: .system)) { $0.setTitle("a", for: .normal) }
        one("titleColor", UIButton(type: .system)) { $0.setTitleColor(.red, for: .normal) }
        one("image", UIButton(type: .system)) { $0.setImage(picture, for: .normal) }
        one("backgroundImage", UIButton(type: .system)) { $0.setBackgroundImage(picture, for: .normal) }
        one("contentEdgeInsets", UIButton(type: .system)) { $0.contentEdgeInsets = i }
        one("titleEdgeInsets", UIButton(type: .system)) { $0.titleEdgeInsets = i }
        one("imageEdgeInsets", UIButton(type: .system)) { $0.imageEdgeInsets = i }
        one("titleLabel.font", UIButton(type: .system)) { $0.titleLabel?.font = font }
        one("horizontal", UIButton(type: .system)) { $0.contentHorizontalAlignment = .left }
        one("isSelected", UIButton(type: .system)) { $0.isSelected = true }
        one("isEnabled", UIButton(type: .system)) { $0.isEnabled = false }
        var c = UIButton.Configuration.filled(); c.title = "a"; c.cornerStyle = .capsule
        one("configuration", UIButton(type: .system)) { $0.configuration = c }
        one("picture", UIImageView()) { $0.image = picture }
        one("contentMode", UIImageView()) { $0.contentMode = .center }
        one("contentInset", UIScrollView()) { $0.contentInset = i }
        one("contentSize", UIScrollView()) { $0.contentSize = CGSize(width: 300, height: 400) }
        one("contentOffset", UIScrollView()) { $0.contentSize = CGSize(width: 300, height: 400); $0.contentOffset = CGPoint(x: 0, y: 10) }
        one("indicatorInsets", UIScrollView()) { $0.scrollIndicatorInsets = i }
        one("adjustment", UIScrollView()) { $0.contentInsetAdjustmentBehavior = .never }
        one("zoom", UIScrollView()) { $0.minimumZoomScale = 1; $0.maximumZoomScale = 2; $0.zoomScale = 1 }
        one("field.text", UITextField()) { $0.text = "a" }
        one("field.font", UITextField()) { $0.font = font }
        one("field.placeholder", UITextField()) { $0.placeholder = "a" }
        one("field.attributedPlaceholder", UITextField()) { $0.attributedPlaceholder = NSAttributedString(string: "a") }
        one("field.border", UITextField()) { $0.borderStyle = .roundedRect }
        let left = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        one("field.leftView", UITextField()) { $0.leftView = left; $0.leftViewMode = .always }
        one("view.text", UITextView()) { $0.text = "a" }
        one("view.font", UITextView()) { $0.font = font }
        one("view.inset", UITextView()) { $0.textContainerInset = i }
        one("view.padding", UITextView()) { $0.textContainer.lineFragmentPadding = 0 }
        one("view.scrolls", UITextView()) { $0.isScrollEnabled = false }
        one("stack.spacing", UIStackView()) { $0.spacing = 4 }
        one("stack.axis", UIStackView()) { $0.axis = .vertical }
        one("stack.alignment", UIStackView()) { $0.alignment = .center; $0.distribution = .fillEqually }
        one("stack.margins", UIStackView()) { $0.isLayoutMarginsRelativeArrangement = true }
        one("slider", UISlider()) { $0.value = 0.5 }
        one("switch", UISwitch()) { $0.isOn = true }
        one("progress", UIProgressView()) { $0.progress = 0.5 }
        one("segments", UISegmentedControl(items: ["a", "b"])) { $0.selectedSegmentIndex = 1 }
        one("segments.title", UISegmentedControl(items: ["a", "b"])) { $0.setTitle("c", forSegmentAt: 0) }
        one("pages", UIPageControl()) { $0.numberOfPages = 3; $0.currentPage = 1 }
        one("table.rowHeight", UITableView()) { $0.rowHeight = 50 }
        one("table.separatorInset", UITableView()) { $0.separatorInset = i }
        one("table.separatorStyle", UITableView()) { $0.separatorStyle = .none }
        let head = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        one("table.header", UITableView()) { $0.tableHeaderView = head }
        one("table.footer", UITableView()) { $0.tableFooterView = nil }
        one("cell.accessory", UITableViewCell()) { $0.accessoryType = .checkmark }
        one("cell.separatorInset", UITableViewCell()) { $0.separatorInset = i }
        one("cell.label", UITableViewCell()) { $0.textLabel?.text = "a" }
        let flow = UICollectionViewFlowLayout()
        one("flow.itemSize", UICollectionView(frame: .zero, collectionViewLayout: flow)) { _ in flow.itemSize = CGSize(width: 20, height: 20) }
        one("flow.sectionInset", UICollectionView(frame: .zero, collectionViewLayout: flow)) { _ in flow.sectionInset = i }
        one("nav.title", UINavigationBar()) { $0.prefersLargeTitles = true }
        one("search", UISearchBar()) { $0.text = "a"; $0.placeholder = "b" }
        one("toolbar", UIToolbar()) { $0.isTranslucent = true }
        one("effect", UIVisualEffectView()) { $0.effect = nil }
        let box = UIView(), wide = box.widthAnchor.constraint(equalToConstant: 30)
        box.translatesAutoresizingMaskIntoConstraints = false
        one("constant", box) { _ in wide.constant = 30; wide.isActive = true; wide.priority = .required }
        // A view that says it of itself
        final class Own: UILabel { var laid = 0; var said: (Own) -> Void = { _ in }; override func layoutSubviews() { super.layoutSubviews(); laid += 1; said(self) } }
        for (name, say) in [("own text", { $0.text = "a" }), ("own font", { $0.font = font }), ("own widest", { $0.preferredMaxLayoutWidth = $0.bounds.width }), ("own shadow", { $0.layer.shadowPath = UIBezierPath(rect: $0.bounds).cgPath }), ("own size", { $0.invalidateIntrinsicContentSize() })] as [(String, (Own) -> Void)] {
            let l = Own(frame: CGRect(x: 0, y: 0, width: 50, height: 20)); say(l); l.layoutIfNeeded(); l.said = say; l.laid = 0; l.setNeedsLayout(); l.layoutIfNeeded()
            if l.laid > 2 { vain.append("\(name) \(l.laid)") }
        }
        final class Press: UIButton { var laid = 0; var said: (Press) -> Void = { _ in }; override func layoutSubviews() { super.layoutSubviews(); laid += 1; said(self) } }
        for (name, say) in [("press title", { $0.setTitle("a", for: .normal) }), ("press insets", { $0.titleEdgeInsets = i }), ("press content", { $0.contentEdgeInsets = i }), ("press image", { $0.imageEdgeInsets = i }), ("press font", { $0.titleLabel?.font = font }), ("press frames", { $0.titleLabel?.frame.origin.x = 3; $0.imageView?.frame.origin.x = 30 }), ("press configuration", { $0.configuration = c })] as [(String, (Press) -> Void)] {
            let l = Press(frame: CGRect(x: 0, y: 0, width: 50, height: 20)); l.setImage(picture, for: .normal); say(l); l.layoutIfNeeded(); l.said = say; l.laid = 0; l.setNeedsLayout(); l.layoutIfNeeded()
            if l.laid > 2 { vain.append("\(name) \(l.laid)") }
        }
        final class Text: UITextView { var laid = 0; var said: (Text) -> Void = { _ in }; override func layoutSubviews() { super.layoutSubviews(); laid += 1; said(self) } }
        for (name, say) in [("text inset", { $0.textContainerInset = i }), ("text content", { $0.contentInset = i }), ("text size", { $0.textContainer.size = CGSize(width: 40, height: 1000) }), ("text font", { $0.font = font }), ("text offset", { $0.contentOffset = .zero }), ("text centred", { $0.contentInset.top = max(0, ($0.bounds.height - $0.contentSize.height) / 2) })] as [(String, (Text) -> Void)] {
            let l = Text(frame: CGRect(x: 0, y: 0, width: 50, height: 200)); l.text = "a b"; say(l); l.layoutIfNeeded(); l.said = say; l.laid = 0; l.setNeedsLayout(); l.layoutIfNeeded()
            if l.laid > 2 { vain.append("\(name) \(l.laid)") }
        }
        XCTAssertEqual(vain, [])
    }
}
