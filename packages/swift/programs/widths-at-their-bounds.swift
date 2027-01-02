// How wide a view is that is only told how wide it may be at most
import UIKit
@MainActor func widthsAtTheirBounds() {
    let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
    w.isHidden = false
    func one(_ what: String, _ a: UIView = UIView(), _ b: UIView = UIView(), _ f: (UIView, UIView, UIView) -> [NSLayoutConstraint]) {
        let r = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 600))
        w.addSubview(r)
        for v in [a, b] { v.translatesAutoresizingMaskIntoConstraints = false; r.addSubview(v) }
        NSLayoutConstraint.activate(f(r, a, b)); r.layoutIfNeeded()
        print("\(what) \(a.frame) \(b.frame)")
        r.removeFromSuperview()
    }
    func p(_ c: NSLayoutConstraint, _ f: Float) -> NSLayoutConstraint { c.priority = UILayoutPriority(f); return c }
    one("alone") { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualToConstant: 200)] }
    one("middle") { r, a, b in [a.centerXAnchor.constraint(equalTo: r.centerXAnchor), a.widthAnchor.constraint(lessThanOrEqualToConstant: 200)] }
    one("middle, later") { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualToConstant: 200), a.centerXAnchor.constraint(equalTo: r.centerXAnchor)] }
    one("two") { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualToConstant: 200), a.widthAnchor.constraint(lessThanOrEqualToConstant: 120)] }
    one("two, turned") { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualToConstant: 120), a.widthAnchor.constraint(lessThanOrEqualToConstant: 200)] }
    one("between") { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualToConstant: 200), a.widthAnchor.constraint(greaterThanOrEqualToConstant: 40)] }
    one("between, turned") { r, a, b in [a.widthAnchor.constraint(greaterThanOrEqualToConstant: 40), a.widthAnchor.constraint(lessThanOrEqualToConstant: 200)] }
    one("in it") { r, a, b in [a.leadingAnchor.constraint(equalTo: r.leadingAnchor, constant: 16), a.trailingAnchor.constraint(lessThanOrEqualTo: r.trailingAnchor, constant: -16)] }
    one("in it, both") { r, a, b in [a.leadingAnchor.constraint(greaterThanOrEqualTo: r.leadingAnchor, constant: 16), a.trailingAnchor.constraint(lessThanOrEqualTo: r.trailingAnchor, constant: -16), a.centerXAnchor.constraint(equalTo: r.centerXAnchor)] }
    one("part") { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualTo: r.widthAnchor, multiplier: 0.5), a.heightAnchor.constraint(equalTo: a.widthAnchor)] }
    one("as the other") { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualToConstant: 200), b.widthAnchor.constraint(equalTo: a.widthAnchor)] }
    one("as the other, turned") { r, a, b in [b.widthAnchor.constraint(equalTo: a.widthAnchor), a.widthAnchor.constraint(lessThanOrEqualToConstant: 200)] }
    one("beside") { r, a, b in [a.leadingAnchor.constraint(equalTo: r.leadingAnchor), b.leadingAnchor.constraint(equalTo: a.trailingAnchor), b.trailingAnchor.constraint(equalTo: r.trailingAnchor), a.widthAnchor.constraint(lessThanOrEqualToConstant: 200)] }
    one("wished") { r, a, b in [p(a.widthAnchor.constraint(lessThanOrEqualToConstant: 200), 400), p(a.heightAnchor.constraint(lessThanOrEqualToConstant: 90), 999)] }
    one("wished to be more") { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualToConstant: 200), p(a.widthAnchor.constraint(equalTo: r.widthAnchor), 750)] }
    let box = UIView(); box.translatesAutoresizingMaskIntoConstraints = false
    one("around one", box) { r, a, b in
        let c = UIView(); c.translatesAutoresizingMaskIntoConstraints = false; a.addSubview(c)
        return [a.widthAnchor.constraint(lessThanOrEqualToConstant: 200), c.leadingAnchor.constraint(equalTo: a.leadingAnchor, constant: 10), c.trailingAnchor.constraint(equalTo: a.trailingAnchor, constant: -10), c.widthAnchor.constraint(equalToConstant: 50)]
    }
    let button = UIImageView(image: UIGraphicsImageRenderer(size: CGSize(width: 30, height: 20)).image { _ in })
    one("with its own", button) { r, a, b in [a.widthAnchor.constraint(lessThanOrEqualToConstant: 200), a.heightAnchor.constraint(lessThanOrEqualToConstant: 10)] }
}
MainActor.assumeIsolated { widthsAtTheirBounds() }
