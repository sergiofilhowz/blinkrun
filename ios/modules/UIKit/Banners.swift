import CoreGraphics
import Foundation
@_spi(Modules) import UserNotifications

// The banner of a notification, which Apple's has another process show over the app. Here it has a window over all others, as what the phone asks has.

extension Board {
    /// Over everything of the app; only its plate is for a finger.
    final class BannerPane: UIWindow {
        override var canBecomeKey: Bool { false }
        override func hitTest(_ p: CGPoint, with e: UIEvent?) -> UIView? { let v = super.hitTest(p, with: e); return v is Banner || v?.superview is Banner ? v : nil }
    }
    private(set) static var banner: BannerPane?
    private static var goes: DispatchWorkItem?

    /// Only where somebody looks at the app: a test of a class finds nothing of it at Apple's either.
    static func banners() {
        UNUserNotificationCenter.shows = { n, tapped in
            DispatchQueue.main.async { MainActor.assumeIsolated { show(n.request.content, tapped) } }
        }
    }
    private static func show(_ c: UNNotificationContent, _ tapped: @escaping () -> Void) {
        take(at: 0)
        let w = BannerPane(frame: UIScreen.main.bounds), root = UIViewController(), b = Banner(c)
        w.windowLevel = UIWindow.Level(10_000_000)
        // It has the light of the phone, not that of the app under it.
        w.overrideUserInterfaceStyle = UIScreen.main.traitCollection.userInterfaceStyle
        w.rootViewController = root
        w.isHidden = false
        root.view.addSubview(b)
        b.frame = b.place(under: (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow?.safeAreaInsets.top ?? 0, in: w.bounds.width)
        b.does = { does in take(at: 0.3); if does { tapped() } }
        banner = w
        let low = b.frame.maxY + 20
        b.transform = CGAffineTransform(translationX: 0, y: -low)
        UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.9, initialSpringVelocity: 0, options: [.allowUserInteraction]) { b.transform = .identity }
        let end = DispatchWorkItem { MainActor.assumeIsolated { take(at: 0.3) } }
        goes = end
        DispatchQueue.main.asyncAfter(deadline: .now() + 7, execute: end)
    }
    private static func take(at seconds: TimeInterval) {
        goes?.cancel()
        goes = nil
        guard let w = banner else { return }
        banner = nil
        guard seconds > 0, let b = w.rootViewController?.view.subviews.first else { w.isHidden = true; return }
        b.isUserInteractionEnabled = false
        UIView.animate(withDuration: seconds, animations: { b.transform = CGAffineTransform(translationX: 0, y: -b.frame.maxY - 20) }, completion: { _ in w.isHidden = true })
    }
}

/// The plate: the app's icon, what the notification says, and when it came. Places and sizes are measured.
final class Banner: UIView {
    /// It was touched, or else pushed away.
    var does: ((Bool) -> Void)?
    private let icon = Icon(frame: CGRect(x: 14, y: 14, width: 38, height: 38)), now = UILabel()
    private var lines: [UILabel] = []
    init(_ c: UNNotificationContent) {
        super.init(frame: .zero)
        if !c.attachments.isEmpty { unready("the picture in a notification's banner") }
        addSubview(icon)
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
        for (i, s) in [c.title.isEmpty ? name : c.title, c.subtitle, c.body].enumerated() where !s.isEmpty {
            let l = UILabel()
            (l.text, l.font, l.textColor, l.numberOfLines) = (s, .systemFont(ofSize: 15, weight: i < 2 ? .semibold : .regular), Self.ink(0.9), i < 2 ? 1 : 4)
            addSubview(l)
            lines.append(l)
        }
        (now.text, now.font, now.textColor) = ("now", .systemFont(ofSize: 13), Self.ink(0.517))
        addSubview(now)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
        let up = UISwipeGestureRecognizer(target: self, action: #selector(pushed))
        up.direction = .up
        addGestureRecognizer(up)
        addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(held)))
    }
    private static func ink(_ alpha: CGFloat) -> UIColor { UIColor { UIColor(white: $0.userInterfaceStyle == .dark ? 1 : 0, alpha: alpha) } }
    required init?(coder: NSCoder) { nil }
    @objc private func tapped() { does?(true) }
    @objc private func pushed() { does?(false) }
    @objc private func held() { unready("what a notification's banner opens to when it is held") }

    /// A little over where the app begins, below the bar with the time
    func place(under top: CGFloat, in whole: CGFloat) -> CGRect { CGRect(x: 8, y: max(8, top - 10 / 3.0), width: whole - 16, height: put(whole - 16)) }
    /// How high it is, and everything in its place for that. Its words stand around the middle, when it came stays at the top.
    @discardableResult private func put(_ width: CGFloat) -> CGFloat {
        let n = now.sizeThatFits(CGSize(width: width, height: 100)), right = width - 17
        var y: CGFloat = 0, all: [CGRect] = []
        for (i, l) in lines.enumerated() {
            let room = (i == 0 ? right - n.width - 8 : right) - 64, s = l.sizeThatFits(CGSize(width: room, height: 1000))
            if i == lines.count - 1 { y += 1 / 3.0 }
            all.append(CGRect(x: 64, y: y, width: min(room, s.width), height: s.height))
            y += s.height
        }
        y += 7 / 3.0
        let high = max(66, y + 22), off = (high - y) / 2
        for (l, r) in zip(lines, all) { l.frame = r.offsetBy(dx: 0, dy: off) }
        now.frame = CGRect(x: right - n.width, y: 40 / 3.0, width: n.width, height: n.height)
        icon.center = CGPoint(x: 33, y: high / 2)
        return high
    }
    override func layoutSubviews() { super.layoutSubviews(); put(bounds.width) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        Looks.glass(into: list, .rounded(bounds, 24, smooth: true), as: .banner, dark: traitCollection.userInterfaceStyle == .dark)
    }

    /// The app's own, or what one without has: a sheet to draw it on.
    private final class Icon: UIView {
        private let own = Catalogue.of(.main).icon
        override init(frame: CGRect) { super.init(frame: frame); isOpaque = false }
        required init?(coder: NSCoder) { nil }
        override func draw(_ r: CGRect) {
            guard let c = UIGraphicsGetCurrentContext() else { return }
            c.addPath(UIBezierPath(roundedRect: bounds, cornerRadius: 9).cgPath)
            c.clip()
            if let own { return own.draw(in: bounds) }
            c.setFillColor(gray: 1, alpha: 1)
            c.fill(bounds)
            c.setStrokeColor(gray: 0.682, alpha: 1)
            c.setLineWidth(1 / 3)
            let near: CGFloat = 2.5, far: CGFloat = 35.5
            for v in [near, 11.833, 19, 26.167, far] {
                c.move(to: CGPoint(x: v, y: 0)); c.addLine(to: CGPoint(x: v, y: 38))
                c.move(to: CGPoint(x: 0, y: v)); c.addLine(to: CGPoint(x: 38, y: v))
            }
            c.move(to: CGPoint(x: near, y: near)); c.addLine(to: CGPoint(x: far, y: far))
            c.move(to: CGPoint(x: far, y: near)); c.addLine(to: CGPoint(x: near, y: far))
            for r in [7.167, 10.167, 16.5] { c.addEllipse(in: CGRect(x: 19 - r, y: 19 - r, width: 2 * r, height: 2 * r)) }
            c.strokePath()
        }
    }
}
