import CoreGraphics

// What the system shows over every app: the hour, how good the signal is and the battery at the top of the screen, and the line at its
// bottom by which a finger goes home.

/// What the phone says there. Whoever holds the phone sets it; the hour is that of now unless it is said.
@_spi(Modules) public struct Status {
    public var hour: String?, cells = 4, waves = 3, battery: CGFloat = 1, charging = false
    /// Whether the line at the bottom is there.
    public var line = true
    public init() {}
    @MainActor public static var now = Status()
}

extension UIWindow {
    /// The controller that covers all of the window: who says how the top of the screen looks.
    var front: UIViewController? {
        var at = rootViewController
        while let c = at?.presentedViewController, c.standing == .fullScreen || c.standing == .overFullScreen && c.modalPresentationCapturesStatusBarAppearance { at = c }
        while let c = at?.childForStatusBarStyle { at = c }
        return at
    }
}
/// An app whose Info.plist says that its controllers have no say in it sets it itself, as it was before they did.
@MainActor enum OwnHour {
    private static let info = Bundle.main.infoDictionary ?? [:]
    static let isSo = info["UIViewControllerBasedStatusBarAppearance"] as? Bool == false
    static var style: UIStatusBarStyle = ["UIStatusBarStyleLightContent": .lightContent, "UIStatusBarStyleDarkContent": .darkContent][info["UIStatusBarStyle"] as? String ?? ""] ?? .default, hides = info["UIStatusBarHidden"] as? Bool ?? false
}
extension UIWindow {
    var hourStyle: UIStatusBarStyle { OwnHour.isSo ? OwnHour.style : front?.preferredStatusBarStyle ?? .default }
    var hidesHour: Bool { OwnHour.isSo ? OwnHour.hides : front?.prefersStatusBarHidden == true }
}
extension Looks {
    /// Black or white, by what is below: each side for itself, unless the controller says which.
    static func status(into list: DisplayList, _ w: UIWindow?, width: CGFloat) {
        let front = w?.front
        guard w?.hidesHour != true else { return }
        let style = w?.hourStyle ?? .default, traits = front?.traitCollection ?? w?.traitCollection ?? .current
        func side(_ room: CGRect, _ draw: (DisplayList, CGColor) -> Void) {
            func drawn(_ gray: CGFloat) -> DisplayList { let l = DisplayList(); draw(l, CGColor(gray: gray, alpha: 1)); return l }
            switch style {
            case .lightContent: draw(list, CGColor(gray: 1, alpha: 1))
            case .darkContent: draw(list, CGColor(gray: 0, alpha: 1))
            case .default: list.byLight(in: room, over: traits.userInterfaceStyle == .dark ? 0.705 : 0.405, drawn(0), else: drawn(1))
            }
        }
        side(CGRect(x: 40, y: 22, width: 68, height: 22), hour)
        side(CGRect(x: width - 122, y: 22, width: 88, height: 22)) { signs(into: $0, width - 402, $1) }
    }
    /// The line at the bottom: grey, and the darker the lighter it is there. All numbers of it are measured on Apple's simulator.
    static func line(into list: DisplayList, _ w: UIWindow?, _ screen: CGRect) {
        var front = w?.front
        while let c = front?.childForHomeIndicatorAutoHidden { front = c }
        guard Status.now.line, front?.prefersHomeIndicatorAutoHidden != true else { return }
        let r = CGRect(x: screen.midX - 72, y: screen.maxY - 13, width: 144, height: 5)
        func thins(_ all: [(CGFloat, CGFloat)], _ a: CGPoint, _ b: CGPoint) { list.fill(.rect(r), .linear(all.map { (CGColor(gray: 0, alpha: $0.1), $0.0) }, a, b), blend: .destinationIn) }
        list.layer(bounds: r)
        list.backdrop([.blur(19), .tone(ListTone(0, [0.3, 0.15, -1.446, 0.996]))], in: .rounded(r, [2.5, 2.5, 2.5, 2.5], smooth: true))
        thins([(0, 0.698), (0.9, 0.533), (1, 0.533)], CGPoint(x: 0, y: r.minY), CGPoint(x: 0, y: r.maxY))
        // At its right end it is paler.
        thins([(0, 1), (0.08, 0.987), (0.79, 0.987), (0.863, 0.954), (0.905, 0.89), (0.933, 0.806), (0.96, 0.684), (1, 0.454)], CGPoint(x: r.minX, y: 0), CGPoint(x: r.maxX, y: 0))
        list.restore()
    }
    private static func hour(into list: DisplayList, _ ink: CGColor) {
        // The hour, in the middle of what is left of the camera.
        let font = UIFont.systemFont(ofSize: 17, weight: .semibold), words = NSAttributedString(string: Status.now.hour ?? hour(), attributes: [.font: font]), l = words.lines(font: font)
        words.write(l, at: CGPoint(x: 73.67 - l.size.width / 2, y: 39 - font.ascender), font: font, color: ink, into: list)
    }
    private static func signs(into list: DisplayList, _ x: CGFloat, _ ink: CGColor) {
        let s = Status.now
        // Four columns for the signal: those that it doesn't reach are pale.
        for (i, high) in [6.33, 8.33, 10.67, 13].enumerated() {
            let r = CGRect(x: x + 288 + CGFloat(i) * 16 / 3, y: 38.67 - high, width: 10.0 / 3, height: high)
            list.fill(.rounded(r, [1.33, 1.33, 1.33, 1.33], smooth: false), .color(ink.copy(alpha: i < s.cells ? 1 : 0.3)!))
        }
        // Three waves around a point.
        let from = CGPoint(x: x + 322.87, y: 39), half: CGFloat = 0.728
        for (i, r) in [11.97, 7.2].enumerated() {
            let p = CGMutablePath()
            p.addArc(center: from, radius: r, startAngle: -.pi / 2 - half, endAngle: -.pi / 2 + half, clockwise: false)
            list.stroke(.path(p), .color(ink.copy(alpha: s.waves > 2 - i ? 1 : 0.3)!), ListLine(2.75, cap: .round))
        }
        let dot = CGMutablePath()
        dot.move(to: CGPoint(x: from.x, y: from.y - 1))
        dot.addArc(center: from, radius: 2.95, startAngle: -.pi / 2 - half * 0.8, endAngle: -.pi / 2 + half * 0.8, clockwise: false)
        dot.closeSubpath()
        list.fill(.path(dot), .color(ink.copy(alpha: s.waves > 0 ? 1 : 0.3)!))
        list.stroke(.path(dot), .color(ink.copy(alpha: s.waves > 0 ? 1 : 0.3)!), ListLine(1.6, join: .round))
        battery(into: list, CGRect(x: x + 339, y: 26.33, width: 25, height: 13), s, ink)
    }
    private static func battery(into list: DisplayList, _ r: CGRect, _ s: Status, _ ink: CGColor) {
        let body = Outline.rounded(r, [4, 4, 4, 4], smooth: true), full = s.charging ? CGColor(red: 52.0 / 255, green: 199.0 / 255, blue: 89.0 / 255, alpha: 1) : s.battery <= 0.2 ? CGColor(red: 1, green: 56.0 / 255, blue: 60.0 / 255, alpha: 1) : ink
        let tip = CGMutablePath(), pale = ink.copy(alpha: 0.35)!
        tip.move(to: CGPoint(x: r.maxX + 0.67, y: r.midY - 2.5))
        tip.addCurve(to: CGPoint(x: r.maxX + 0.67, y: r.midY + 2.5), control1: CGPoint(x: r.maxX + 3.33, y: r.midY - 2), control2: CGPoint(x: r.maxX + 3.33, y: r.midY + 2))
        tip.closeSubpath()
        list.layer()
        list.fill(body, .color(pale))
        list.save()
        list.clip(.rect(CGRect(x: r.minX, y: r.minY, width: r.width * max(0.08, min(1, s.battery)), height: r.height)))
        list.fill(body, .color(full))
        list.restore()
        list.fill(.path(tip), .color(s.battery >= 1 ? full : pale))
        if s.charging {
            let bolt = CGMutablePath(), at: [(CGFloat, CGFloat)] = [(14.33, 0.2), (8, 7.33), (12, 7.33), (10.67, 12.8), (17.33, 5.5), (13.33, 5.5)]
            for (i, p) in at.enumerated() { let q = CGPoint(x: r.minX + p.0, y: r.minY + p.1); if i == 0 { bolt.move(to: q) } else { bolt.addLine(to: q) } }
            bolt.closeSubpath()
            list.layer(blend: .destinationOut)
            list.stroke(.path(bolt), .color(CGColor(gray: 0, alpha: 1)), ListLine(2.4, join: .round))
            list.fill(.path(bolt), .color(CGColor(gray: 0, alpha: 1)))
            list.restore()
            list.fill(.path(bolt), .color(pale))
            list.stroke(.path(bolt), .color(pale), ListLine(0.5, join: .round))
        }
        list.restore()
    }
    /// As the region writes it, without the half of the day.
    private static func hour() -> String {
        let f = DateFormatter()
        f.locale = .current
        f.setLocalizedDateFormatFromTemplate("jmm")
        return f.string(from: Date()).filter { $0.isNumber || $0 == ":" || $0 == "." }
    }
}
