// Where a view goes that is only told how far it may go, from right to left, and how places and sizes are rounded
import UIKit
@MainActor func placesByBounds() {
    let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
    w.isHidden = false
    func one(_ what: String, _ size: CGSize = CGSize(width: 400, height: 800), turned: Bool = false, _ f: (UIView, UIView, UIView) -> [NSLayoutConstraint]) {
        let r = UIView(frame: CGRect(origin: .zero, size: size)), a = UIView(), b = UIView()
        if turned { r.semanticContentAttribute = .forceRightToLeft }
        w.addSubview(r)
        for v in [a, b] { v.translatesAutoresizingMaskIntoConstraints = false; r.addSubview(v) }
        NSLayoutConstraint.activate(f(r, a, b)); r.layoutIfNeeded()
        print("\(what) \(a.frame) \(b.frame)")
        r.removeFromSuperview()
    }
    func p(_ c: NSLayoutConstraint, _ f: Float) -> NSLayoutConstraint { c.priority = UILayoutPriority(f); return c }
    one("less") { r, a, b in [a.topAnchor.constraint(lessThanOrEqualTo: r.topAnchor, constant: 10), a.widthAnchor.constraint(equalToConstant: 50)] }
    one("more") { r, a, b in [a.topAnchor.constraint(greaterThanOrEqualTo: r.topAnchor, constant: 10), a.widthAnchor.constraint(equalToConstant: 50)] }
    one("wished") { r, a, b in [p(a.topAnchor.constraint(lessThanOrEqualTo: r.topAnchor, constant: 10), 500), a.widthAnchor.constraint(lessThanOrEqualToConstant: 50)] }
    one("from the end") { r, a, b in [a.bottomAnchor.constraint(lessThanOrEqualTo: r.bottomAnchor, constant: -10), a.heightAnchor.constraint(equalToConstant: 50), a.rightAnchor.constraint(greaterThanOrEqualTo: r.rightAnchor, constant: -10)] }
    one("two") { r, a, b in [a.topAnchor.constraint(equalTo: r.topAnchor, constant: 10), a.heightAnchor.constraint(equalToConstant: 20), b.topAnchor.constraint(greaterThanOrEqualTo: a.bottomAnchor, constant: 5), b.topAnchor.constraint(greaterThanOrEqualTo: r.topAnchor, constant: 50)] }
    one("between") { r, a, b in [a.leftAnchor.constraint(greaterThanOrEqualTo: r.leftAnchor, constant: 10), a.leftAnchor.constraint(lessThanOrEqualTo: r.leftAnchor, constant: 90)] }
    one("between, turned") { r, a, b in [a.leftAnchor.constraint(lessThanOrEqualTo: r.leftAnchor, constant: 90), a.leftAnchor.constraint(greaterThanOrEqualTo: r.leftAnchor, constant: 10)] }
    one("zero") { r, a, b in [a.leftAnchor.constraint(lessThanOrEqualTo: r.leftAnchor, constant: -20), a.widthAnchor.constraint(greaterThanOrEqualToConstant: 30)] }
    one("from the right", turned: true) { r, a, b in [a.widthAnchor.constraint(equalToConstant: 100), a.leadingAnchor.constraint(greaterThanOrEqualTo: r.leadingAnchor, constant: 23), b.leadingAnchor.constraint(equalTo: a.trailingAnchor, constant: 7), b.widthAnchor.constraint(equalToConstant: 10)] }
    one("left is left", turned: true) { r, a, b in [a.widthAnchor.constraint(equalToConstant: 100), a.leftAnchor.constraint(equalTo: r.leftAnchor, constant: 23), b.trailingAnchor.constraint(equalTo: r.trailingAnchor, constant: -5), b.widthAnchor.constraint(equalToConstant: 10)] }
    for (k, size) in [(0.25, CGSize(width: 402, height: 874)), (0.1, CGSize(width: 402, height: 874)), (0.3, CGSize(width: 101, height: 77)), (1.0 / 3, CGSize(width: 100, height: 100))] {
        one("part \(k)", size) { r, a, b in [
            NSLayoutConstraint(item: a, attribute: .height, relatedBy: .equal, toItem: r, attribute: .height, multiplier: k, constant: 0),
            NSLayoutConstraint(item: a, attribute: .width, relatedBy: .equal, toItem: r, attribute: .width, multiplier: k, constant: 0),
            NSLayoutConstraint(item: b, attribute: .top, relatedBy: .equal, toItem: r, attribute: .bottom, multiplier: k, constant: 0),
            NSLayoutConstraint(item: b, attribute: .left, relatedBy: .equal, toItem: r, attribute: .right, multiplier: k, constant: 0),
            b.heightAnchor.constraint(equalToConstant: 100), b.widthAnchor.constraint(equalToConstant: 50.4)] }
        one("middle \(k)", size) { r, a, b in [
            a.centerXAnchor.constraint(equalTo: r.centerXAnchor), a.centerYAnchor.constraint(equalTo: r.centerYAnchor), a.widthAnchor.constraint(equalToConstant: 33.25), a.heightAnchor.constraint(equalToConstant: 20),
            b.leadingAnchor.constraint(equalTo: a.trailingAnchor, constant: 0.2), b.topAnchor.constraint(equalTo: a.bottomAnchor, constant: 0.5), b.widthAnchor.constraint(equalTo: a.widthAnchor, multiplier: 0.5), b.heightAnchor.constraint(equalToConstant: 10.1)] }
    }
    let r = UIView()
    let c = NSLayoutConstraint(item: r, attribute: .width, relatedBy: .equal, toItem: nil, attribute: .notAnAttribute, multiplier: 2, constant: 30)
    print("\(c.multiplier) \(c.constant) \(c.secondAttribute.rawValue) \(c.secondItem == nil)")
    let e = NSLayoutConstraint()
    print("\(e.multiplier) \(e.constant) \(e.priority.rawValue) \(e.relation.rawValue) \(e.firstAttribute.rawValue) \(e.secondAttribute.rawValue) \(e.isActive)")
}
MainActor.assumeIsolated { placesByBounds() }
