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
        return isOnIsland(p) ? .none : .app
    }
    /// Where the hour stands, or would stand if it weren't hidden: a tap there is the hour's too, whoever else has the finger.
    static func isAtClock(_ p: CGPoint) -> Bool { p.y < Phone.current.statusBar && owner(of: p) != .none }
    /// Its ends are round.
    private static func isOnIsland(_ p: CGPoint) -> Bool {
        let r = island
        guard r.contains(p) else { return false }
        let n = min(r.width, r.height) / 2, x = min(p.x - r.minX, r.maxX - p.x), y = min(p.y - r.minY, r.maxY - p.y)
        return x >= n || y >= n || hypot(n - x, n - y) <= n
    }
    /// Who covers the screen says whether the hour is there, as for how it is drawn.
    private static var showsClock: Bool { Phone.current.statusBar > 0 && UIWindow.seen.last { $0.windowLevel == .normal }?.front?.prefersStatusBarHidden != true }
    /// Where the camera is. It stays there when the phone is turned.
    private static var island: CGRect {
        let s = Phone.current.size, r = CGRect(x: s.width / 2 - 64, y: 14.5, width: 128, height: 217 / 6)
        switch Phone.way {
        case .landscapeRight: return CGRect(x: r.minY, y: r.minX, width: r.height, height: r.width)
        case .landscapeLeft: return CGRect(x: s.height - r.maxY, y: r.minX, width: r.height, height: r.width)
        case .portraitUpsideDown: return CGRect(x: r.minX, y: s.height - r.maxY, width: r.width, height: r.height)
        default: return r
        }
    }
    /// A tap on the hour brings back what is scrolled, in the uppermost window there that has something to bring back. One that is over all the rest, as that of a
    /// question is, was left out on Apple's simulator; from which level on isn't measured.
    static func clockTapped(at p: CGPoint) {
        for w in UIWindow.seen.reversed() where w.windowScene != nil && w.windowLevel < .statusBar && w.frame.minX <= p.x && p.x < w.frame.maxX && w.clockTapped(w.inside(p).x) { return }
    }
}
