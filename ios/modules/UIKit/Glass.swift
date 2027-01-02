import CoreGraphics

// Whose a finger is when it lands on the glass: the app doesn't get them all. Measured on Apple's simulator with taps from edge to edge.

@MainActor enum Glass {
    case app
    /// The system's own, where the hour stands: whatever window the app has there, it hears nothing of it.
    case clock
    /// Past the round corners, or on the island: no finger is felt there.
    case none

    /// Who has a finger that lands at this place of the screen.
    static func owner(of p: CGPoint) -> Glass {
        let all = UIScreen.main.bounds
        if showsClock, p.y < Phone.current.statusBar { return .clock }
        let r = Phone.corner, x = min(p.x, all.width - p.x), y = min(p.y, all.height - p.y)
        if x < r, y < r, hypot(r - x, r - y) > r { return .none }
        return island.contains(p) ? .none : .app
    }
    /// Who covers the screen says whether the hour is there, as for how it is drawn.
    private static var showsClock: Bool { Phone.current.statusBar > 0 && UIWindow.seen.last { $0.windowLevel == .normal }?.front?.prefersStatusBarHidden != true }
    /// Where the camera is. It stays there when the phone is turned.
    private static var island: CGRect {
        let s = Phone.current.size, r = CGRect(x: s.width / 2 - 63, y: 14, width: 126, height: 110 / 3)
        switch Phone.way {
        case .landscapeRight: return CGRect(x: r.minY, y: r.minX, width: r.height, height: r.width)
        case .landscapeLeft: return CGRect(x: s.height - r.maxY, y: r.minX, width: r.height, height: r.width)
        case .portraitUpsideDown: return CGRect(x: r.minX, y: s.height - r.maxY, width: r.width, height: r.height)
        default: return r
        }
    }
    /// A tap on the hour brings back what is scrolled, in the uppermost window there that has something to bring back.
    static func clockTapped(at p: CGPoint) {
        for w in UIWindow.seen.reversed() where w.windowScene != nil && w.frame.minX <= p.x && p.x < w.frame.maxX && w.clockTapped(w.inside(p).x) { return }
    }
}
