@_spi(Modules) import QuartzCore
import CoreGraphics

// What a scroll view does by itself: it goes on when a finger lets go of it, gives way past its ends and comes back, turns
// pages, and shows how far along it is. The numbers are of Apple's simulator (iOS 27.2), from where a scroll view was in
// each picture.

/// One axis of a scroll view that nobody holds.
struct Coast {
    enum Motion {
        /// Slower by a part of its speed in every moment.
        case slows(speed: CGFloat, rate: CGFloat)
        /// Drawn to a place.
        case drawn(to: CGFloat, speed: CGFloat, pull: CGFloat, drag: CGFloat)
        case stands
    }
    private(set) var motion: Motion, at: CGFloat
    private var from: CGFloat, began: Double
    init(_ m: Motion, from: CGFloat, began: Double) { (motion, at, self.from, self.began) = (m, from, from, began) }
    /// What is no faster than this, in points a second, stands.
    private static let slow: CGFloat = 10
    /// Where something comes to rest that nothing stops.
    static func rest(_ from: CGFloat, _ speed: CGFloat, _ rate: CGFloat) -> CGFloat { abs(speed) <= slow ? from : from + (speed - (speed < 0 ? -slow : slow)) / rate }
    /// Back from past an end: it leaves the finger at once.
    static func back(_ from: CGFloat, _ speed: CGFloat, to: CGFloat) -> Motion { .drawn(to: to, speed: speed - 9.8 * (from - to), pull: 121, drag: 22) }
    static func page(_ speed: CGFloat, to: CGFloat) -> Motion { .drawn(to: to, speed: speed, pull: 280, drag: 30) }

    var stands: Bool { if case .stands = motion { return true }; return false }
    mutating func step(_ now: Double, _ ends: ClosedRange<CGFloat>, bounces: Bool) {
        let t = CGFloat(max(0, now - began))
        switch motion {
        case .stands: break
        case .slows(let speed, let rate):
            let last = log(max(1, abs(speed) / Self.slow)) / rate, goal = Self.rest(from, speed, rate)
            at = from + speed / rate * (1 - exp(-rate * min(t, last)))
            let end = speed > 0 && goal > ends.upperBound ? ends.upperBound : speed < 0 && goal < ends.lowerBound ? ends.lowerBound : goal
            if end != goal, (at - end) * speed >= 0 {
                // Over the end with the speed that it has there.
                let left = speed - (end - from) * rate
                guard bounces, left * speed > 0 else { (at, motion) = (end, .stands); return }
                began += Double(-log(left / speed) / rate)
                (from, motion) = (end, .drawn(to: end, speed: left, pull: 121, drag: 22))
                return step(now, ends, bounces: true)
            }
            if t >= last { motion = .stands }
        case .drawn(let to, let speed, let pull, let drag):
            let a = drag / 2, d = pull - a * a, x = from - to, fades = exp(-a * t)
            let b = abs(d).squareRoot(), c = d > 0 ? cos(b * t) : 1, s = d > 0 ? sin(b * t) / b : t
            let far = fades * (x * c + (speed + a * x) * s), fast = fades * (speed * c - (a * speed + (a * a + max(0, d)) * x) * s)
            at = to + far
            let held = max(ends.lowerBound, min(to, ends.upperBound))
            if abs(far) < 0.5, abs(fast) < 30 { (at, motion) = (held, .stands) }
            else if held != to { (from, began, motion) = (at, now, .drawn(to: held, speed: fast, pull: pull, drag: drag)) }
        }
    }
    /// Somebody moved it meanwhile: it goes its way from there.
    mutating func shift(_ d: CGFloat) { from += d; at += d }
}

extension UIScrollView {
    /// What moves it.
    @_spi(Modules) public enum Going { case stands, held, coasts, glides }

    // MARK: Ends

    func ends(_ i: UIEdgeInsets) -> (x: ClosedRange<CGFloat>, y: ClosedRange<CGFloat>) {
        if contentAlignmentPoint != .zero {
            // What is smaller than it stands where it was said.
            func one(_ near: CGFloat, _ size: CGFloat, _ far: CGFloat, _ room: CGFloat, _ p: CGFloat) -> ClosedRange<CGFloat> { let free = room - near - size - far; return free > 0 ? 0 - near - free * p...0 - near - free * p : 0 - near...0 - near - free }
            return (one(i.left, contentSize.width, i.right, bounds.width, contentAlignmentPoint.x), one(i.top, contentSize.height, i.bottom, bounds.height, contentAlignmentPoint.y))
        }
        return (0 - i.left...max(0 - i.left, contentSize.width + i.right - bounds.width), 0 - i.top...max(0 - i.top, contentSize.height + i.bottom - bounds.height))
    }
    /// What a bar has folded away comes back before its start is reached; and something short rests under a bar with all but the field of a search.
    var ends: (x: ClosedRange<CGFloat>, y: ClosedRange<CGFloat>) {
        let i = adjustedContentInset, e = ends(i)
        guard let (folded, field) = bar?.gives, folded > 0 else { return e }
        let top = 0 - i.top - folded
        return (e.x, top...max(top + field, contentSize.height + i.bottom - bounds.height))
    }
    private var gives: (x: Bool, y: Bool) { (bounces && bouncesHorizontally && goes.x, bounces && bouncesVertically && goes.y) }
    /// The ways that it goes at all.
    var goes: (x: Bool, y: Bool) {
        let e = ends
        return (e.x.upperBound > e.x.lowerBound + 0.5 || alwaysBounceHorizontal, e.y.upperBound > e.y.lowerBound + 0.5 || alwaysBounceVertical || refreshControl != nil)
    }
    /// Past an end it goes less and less with the finger, and never as far as it is large.
    private static func band(_ past: CGFloat, _ room: CGFloat) -> CGFloat { room > 0 ? past * room * 0.55 / (room + 0.55 * past) : 0 }
    private static func unband(_ past: CGFloat, _ room: CGFloat) -> CGFloat { past < room ? past * room / (0.55 * (room - past)) : past }
    /// `free`: how far it goes past its start as if that weren't an end.
    private static func give(_ v: CGFloat, _ e: ClosedRange<CGFloat>, _ room: CGFloat, _ gives: Bool, free: CGFloat = 0) -> CGFloat {
        if e.contains(v) || gives && v < e.lowerBound && v >= e.lowerBound - free { return v }
        guard gives else { return max(e.lowerBound, min(v, e.upperBound)) }
        return v < e.lowerBound ? e.lowerBound - free - band(e.lowerBound - free - v, room) : e.upperBound + band(v - e.upperBound, room)
    }
    private static func hand(_ v: CGFloat, _ e: ClosedRange<CGFloat>, _ room: CGFloat) -> CGFloat { v < e.lowerBound ? e.lowerBound - unband(e.lowerBound - v, room) : v > e.upperBound ? e.upperBound + unband(v - e.upperBound, room) : v }
    func snap(_ p: CGPoint) -> CGPoint { let k = max(1, traitCollection.displayScale); return CGPoint(x: (p.x * k).rounded() / k, y: (p.y * k).rounded() / k) }

    /// Where it is for one that would be at `p`. Its ends are on dots of the screen.
    func within(_ p: CGPoint, gives: (x: Bool, y: Bool), snaps: Bool = true) -> CGPoint {
        let e = ends, x = snap(CGPoint(x: e.x.upperBound, y: e.y.upperBound))
        let to = CGPoint(x: Self.give(p.x, e.x.lowerBound...max(e.x.lowerBound, x.x), bounds.width, gives.x), y: Self.give(p.y, e.y.lowerBound...max(e.y.lowerBound, x.y), bounds.height, gives.y))
        return snaps ? snap(to) : to
    }
    /// Its finger goes on from where it is now.
    func rehold() { let e = ends; pulled = CGPoint(x: Self.hand(contentOffset.x, e.x, bounds.width), y: Self.hand(contentOffset.y, e.y, bounds.height)) }

    // MARK: A finger

    func follows(_ d: CGPoint) -> Bool { isScrollEnabled && (abs(d.x) > abs(d.y) ? goes.x : goes.y) && !isOthers(d) && !isSheets(d) && !isParents(d) && !isZooms(d) }
    /// The screen that it is on goes back with the finger into what it grew out of.
    private func isZooms(_ d: CGPoint) -> Bool {
        guard d.y > abs(d.x), !(self is Wheel), refreshControl == nil else { return false }
        return sequence(first: self as UIView, next: \.superview).contains { $0.gestureRecognizers?.contains { ($0 as? ZoomPan)?.wants(d, from: self) == true } == true }
    }
    /// The sheet that it is in takes the finger: to another height of it, or away from the start of what scrolls.
    private func isSheets(_ d: CGPoint) -> Bool {
        guard abs(d.y) > abs(d.x), !(self is Wheel), d.y < 0 || refreshControl == nil, let s = sheet else { return false }
        return s.takes(d.y, from: self)
    }
    /// Whether it can go on with the finger, and isn't at that end yet.
    private func goesOn(_ d: CGPoint) -> Bool { let e = ends, o = contentOffset; return abs(d.x) > abs(d.y) ? d.x > 0 ? o.x > e.x.lowerBound + 0.5 : o.x < e.x.upperBound - 0.5 : d.y > 0 ? o.y > e.y.lowerBound + 0.5 : o.y < e.y.upperBound - 0.5 }
    /// At its end it leaves a new finger to one around it that goes the same way, also where that is at its own end and only gives a little. Measured; what is pulled to get new things keeps it.
    private func isParents(_ d: CGPoint) -> Bool {
        guard abs(d.x) > abs(d.y) ? transfersHorizontalScrollingToParent : transfersVerticalScrollingToParent, !goesOn(own(d)) else { return false }
        let flat = abs(d.x) > abs(d.y), fresh = !flat && d.y > 0 && refreshControl != nil
        return sequence(first: self as UIView, next: \.superview).dropFirst().contains { v in (v as? UIScrollView).map { $0.isScrollEnabled && ($0.goesOn($0.own(d)) || !fresh && (flat ? $0.goes.x : $0.goes.y)) } ?? false }
    }
    private var sheet: Stage? { sequence(first: self as UIView, next: \.superview).first(where: { $0 is Stage }) as? Stage }
    var isInSheet: Bool { !(self is Wheel) && sheet?.way == .sheet }
    /// How far a finger goes on it: in a sheet that is smaller than it is laid out, further than on the screen.
    func own(_ d: CGPoint) -> CGPoint {
        let d = layer.isMirrored ? CGPoint(x: -d.x, y: d.y) : d
        guard let sheet, let size = sheet.shrinks, size != 1 else { return d }
        return CGPoint(x: d.x / size, y: d.y / size)
    }
    /// A finger has it: what it did by itself is over.
    func taken() {
        let rests = going == .stands
        stops()
        rehold()
        // What rests past its end, where a title that got small left it, gives way at once as if the finger had pulled it that far.
        if rests { let e = ends; pulled.y = contentOffset.y > e.y.upperBound + 0.5 ? contentOffset.y : pulled.y }
        hand = true
        // One that keeps to one direction does so if the finger began more that way than across.
        let d = isDirectionalLockEnabled ? panGestureRecognizer.whole : .zero
        lane = abs(d.x) > 2 * abs(d.y) ? .horizontal : abs(d.y) > 2 * abs(d.x) ? .vertical : []
        delegate?.scrollViewWillBeginDragging(self)
        switch keyboardDismissMode {
        case .onDrag: _ = window?.first?.resignFirstResponder()
        case .onDragWithAccessory: Keyboard.drops()
        default: break
        }
    }
    private var pullsKeys: Bool { keyboardDismissMode == .interactive || keyboardDismissMode == .interactiveWithAccessory }
    func dragged(by d: CGPoint) {
        // Two fingers that make it larger move it by that too.
        if isZooming { return }
        pulled.x -= lane == .vertical ? 0 : d.x; pulled.y -= lane == .horizontal ? 0 : d.y
        let e = ends, g = gives, waits = refreshControl.map { !$0.isRefreshing } ?? false
        let to = snap(CGPoint(x: Self.give(pulled.x, e.x, bounds.width, g.x), y: Self.give(pulled.y, e.y, bounds.height, g.y, free: waits ? UIRefreshControl.room : 0)))
        if to != contentOffset { byFinger = true; contentOffset = to }
        if pullsKeys, Keyboard.isThere, panGestureRecognizer.numberOfTouches > 0 {
            Keyboard.pulled(to: panGestureRecognizer.location(in: nil).y, early: sequence(first: self as UIView, next: \.superview).lazy.map(\.keysPadding).max() ?? 0)
        }
        if waits, e.y.lowerBound - contentOffset.y >= UIRefreshControl.far { refreshControl?.pulled() }
    }
    /// The finger is gone, at a speed in points a second.
    func released(_ speed: CGPoint) {
        hand = false
        if pullsKeys { Keyboard.released(withBar: keyboardDismissMode == .interactiveWithAccessory) }
        defer { if !isDecelerating { marks("Scroll_DraggingAndDeceleration", false) } }
        if isZoomBouncing { delegate?.scrollViewWillEndDragging(self, withVelocity: .zero, targetContentOffset: &bounds.origin); delegate?.scrollViewDidEndDragging(self, willDecelerate: false); return }
        let e = ends, g = gives, way = goes, rate = -1000 * log(decelerationRate.rawValue)
        // What a refresh control let it go further isn't so any more.
        let from = CGPoint(x: Self.give(pulled.x, e.x, bounds.width, g.x), y: Self.give(pulled.y, e.y, bounds.height, g.y))
        func left(_ v: CGFloat, _ on: Bool, _ from: CGFloat, _ e: ClosedRange<CGFloat>) -> CGFloat { on && abs(v) >= (isPagingEnabled || e.contains(from) ? 300 : 0) ? -v : 0 }
        let v = CGPoint(x: lane == .vertical ? 0 : left(speed.x, way.x, from.x, e.x), y: lane == .horizontal ? 0 : left(speed.y, way.y, from.y, e.y))
        func goal(_ from: CGFloat, _ v: CGFloat, _ e: ClosedRange<CGFloat>, _ page: CGFloat) -> CGFloat {
            var to = Coast.rest(from, v, rate)
            if isPagingEnabled, page > 0 { let n = from / page; to = page * (v > 0 ? n.rounded(.up) : v < 0 ? n.rounded(.down) : n.rounded()) }
            return max(e.lowerBound, min(to, e.upperBound))
        }
        let own = landing(CGPoint(x: goal(from.x, v.x, e.x, bounds.width), y: goal(from.y, v.y, e.y, bounds.height)), from: from, v)
        var to = own
        delegate?.scrollViewWillEndDragging(self, withVelocity: CGPoint(x: v.x / 1000, y: v.y / 1000), targetContentOffset: &to)
        to = CGPoint(x: max(e.x.lowerBound, min(to.x, e.x.upperBound)), y: max(e.y.lowerBound, min(bar?.lands(to.y, self) ?? to.y, e.y.upperBound)))
        func coast(_ from: CGFloat, _ v: CGFloat, _ to: CGFloat, _ e: ClosedRange<CGFloat>) -> Coast {
            let now = Frame.time, natural = Coast.rest(from, v, rate), m: Coast.Motion
            if isPagingEnabled { m = Coast.page(v, to: to) }
            else if !e.contains(from), !e.contains(natural) { m = Coast.back(from, v, to: to) }
            else if to == max(e.lowerBound, min(natural, e.upperBound)) { m = abs(v) > 10 ? .slows(speed: v, rate: rate) : .stands }
            // Asked to rest elsewhere: nearer, it slows down more; further, it gets the speed that takes it there.
            else {
                let way: CGFloat = to < from ? -1 : 1, on = v * way > 10, near = on && (to - from) * way < (natural - from) * way, slows = near ? (abs(v) - 10) / abs(to - from) : on || rate > 5 ? rate : 14.5
                m = .slows(speed: near ? v : (to - from) * slows + way * 10, rate: slows)
            }
            return Coast(from == to && e.contains(from) && abs(v) <= 10 ? .stands : m, from: from, began: now)
        }
        let x = coast(from.x, v.x, to.x, e.x), y = coast(from.y, v.y, to.y, e.y), on = !x.stands || !y.stands
        delegate?.scrollViewDidEndDragging(self, willDecelerate: on)
        guard on, !hand else { if going == .held { going = .stands }; return }
        thrown = e.y.contains(from.y) && e.x.contains(from.x) && (v.x != 0 || v.y != 0)
        delegate?.scrollViewWillBeginDecelerating(self)
        coasts(x, y)
    }
}

/// How far along a scroll view is: a thin bar at its edge, while it moves and a little longer.
@MainActor final class ScrollBars {
    private let upright = CALayer(), level = CALayer()
    private unowned let view: UIScrollView
    private var wait: Timer?
    private(set) var isSeen = false
    private static let wide: CGFloat = 3, off: CGFloat = 3, short: CGFloat = 7
    init(_ v: UIScrollView) {
        view = v
        for b in [upright, level] { (b.cornerRadius, b.zPosition, b.opacity) = (Self.wide / 2, 1e5, 0) }
    }
    func show() {
        wait?.invalidate()
        guard view.window != nil else { return }
        isSeen = true
        CATransaction.begin(); CATransaction.setDisableActions(true)
        for b in [upright, level] { b.removeAllAnimations(); b.opacity = 1; if b.superlayer == nil { view.layer.addSublayer(b) } }
        CATransaction.commit()
        place()
    }
    /// It stands: they go after a while.
    func rest() {
        guard isSeen else { return }
        wait?.invalidate()
        let t = Timer(timeInterval: 1, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.hide() } }
        wait = t
        RunLoop.main.add(t, forMode: .common)
    }
    private func hide() {
        isSeen = false
        for b in [upright, level] {
            let a = CABasicAnimation(keyPath: "opacity")
            (a.fromValue, a.toValue, a.duration, a.timingFunction) = (1, 0, 0.25, CAMediaTimingFunction(name: .easeInEaseOut))
            CATransaction.begin(); CATransaction.setDisableActions(true); b.opacity = 0; CATransaction.commit()
            b.add(a, forKey: "opacity")
        }
        let t = Timer(timeInterval: 0.3, repeats: false) { [weak self] _ in MainActor.assumeIsolated { guard let self, !self.isSeen else { return }; self.upright.removeFromSuperlayer(); self.level.removeFromSuperlayer() } }
        wait = t
        RunLoop.main.add(t, forMode: .common)
    }
    func place() {
        guard isSeen else { return }
        let v = view, b = v.bounds, (beside, under) = v.barRoom(), left = v.hasBarAtLeft, e = v.ends, k = max(1, v.traitCollection.displayScale), dark = v.indicatorStyle == .white || v.indicatorStyle == .default && v.traitCollection.userInterfaceStyle == .dark
        func bar(_ from: CGFloat, _ to: CGFloat, _ at: CGFloat, _ ends: ClosedRange<CGFloat>, _ room: CGFloat) -> (CGFloat, CGFloat) {
            let track = to - from, all = ends.upperBound - ends.lowerBound + room, free = ends.upperBound - ends.lowerBound
            var long = min(track, max(36, track * room / max(1, all)))
            let part = free > 0 ? max(0, min(1, (at - ends.lowerBound) / free)) : 0, past = max(0, ends.lowerBound - at, at - ends.upperBound)
            long = max(Self.short, long - past)
            return (from + part * (track - long), long)
        }
        func snap(_ n: CGFloat) -> CGFloat { (n * k).rounded() / k }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let color = dark ? CGColor(gray: 1, alpha: 0.5) : CGColor(gray: 0, alpha: 0.35)
        upright.isHidden = !v.showsVerticalScrollIndicator || e.y.upperBound <= e.y.lowerBound + 0.5
        if !upright.isHidden {
            let (y, long) = bar(beside.top + Self.off, b.height - beside.bottom - Self.off, b.minY, e.y, b.height)
            upright.frame = CGRect(x: left ? b.minX + beside.left + Self.off : b.maxX - beside.right - Self.off - Self.wide, y: b.minY + snap(y), width: Self.wide, height: snap(long))
            upright.backgroundColor = color
        }
        level.isHidden = !v.showsHorizontalScrollIndicator || e.x.upperBound <= e.x.lowerBound + 0.5
        if !level.isHidden {
            let (x, long) = bar(under.left + Self.off, b.width - under.right - Self.off, b.minX, e.x, b.width)
            level.frame = CGRect(x: b.minX + snap(x), y: b.maxY - under.bottom - Self.off - Self.wide, width: snap(long), height: Self.wide)
            level.backgroundColor = color
        }
        CATransaction.commit()
    }
}
extension UIScrollView {
    /// How far from its edges the bars begin and end that say how far it has scrolled: the one beside what is in it, and the one under that.
    ///
    /// What the phone keeps free by itself is no room for them, but they stay out of the round corners of the screen, or of the sheet that
    /// they are in, and from under the camera. A large title goes with what scrolls, and tools at the bottom float over it: nor is that room.
    /// But what begins or ends outside of the screen keeps clear of all that the phone keeps free, and so does the bar beside rows on a phone
    /// that lies, until they have been scrolled.
    /// `part` is the part of the screen that counts, where that isn't all of it.
    @_spi(Modules) public final func barRoom(_ part: CGRect? = nil) -> (beside: UIEdgeInsets, under: UIEdgeInsets) {
        let i = automaticallyAdjustsScrollIndicatorInsets ? roomOfBars : .zero, own = verticalScrollIndicatorInsets, across = horizontalScrollIndicatorInsets
        /// What an app adds goes on from all that is kept free, the phone's own part too, and comes to nothing where a corner asks for more.
        func adds(_ own: CGFloat, _ free: CGFloat, _ n: CGFloat) -> CGFloat { own > 0 ? max(n, free + own) : n + own }
        let sheet = sequence(first: self as UIView, next: \.superview).lazy.compactMap { $0 as? Panel }.first { $0.corners[0] > 0 }
        guard let box = sheet ?? window else { return (i, i) }
        let r = part.map { box.convert($0, from: nil) } ?? convert(bounds, to: box), whole = box.bounds, high: CGFloat = sheet?.corners[0] ?? 62, low: CGFloat = (sheet?.corners[2]).flatMap { $0 > 0 ? min(54, $0) : nil } ?? 62, safe = sheet?.safe ?? box.safeAreaInsets
        /// How far a round corner reaches into an edge, by how far its ends are from those of the screen.
        func clear(_ corner: CGFloat, _ gap: CGFloat, _ side: CGFloat) -> CGFloat { max(0, corner - max(0, gap, side)) }
        func past(_ n: CGFloat, _ free: CGFloat) -> CGFloat { n > free + 0.5 || isOut ? n : 0 }
        let over = r.minY - whole.minY, left = r.minX - whole.minX, right = whole.maxX - r.maxX, under = whole.maxY - r.maxY, isOut = sheet == nil && min(over, left, right, under) < -0.5, lies = isRows || self is UITableView || self is UICollectionView, back = hasBarAtLeft
        let bottom = isUnderTools ? covered : max(past(i.bottom, safe.bottom), under < -0.5 && isOut ? safe.bottom : 0), side = part != nil ? 0 : max(past(i.right, safe.right), lies && !hasShownBars && !hasTools && abs(right) < 0.5 ? safe.right : 0) + own.right
        // The camera is in the middle of the upper edge, 126 points wide.
        let bar = r.maxX - side - 18, camera: CGFloat = sheet == nil && whole.height > whole.width && abs(bar - whole.midX) < 78 ? max(0, 50.667 - max(0, over)) : 0
        return (UIEdgeInsets(top: adds(own.top, i.top, max(past(i.top, safe.top), clear(high, over, back ? left : right), camera)), left: back ? past(i.left, safe.left) + own.left : 0, bottom: adds(own.bottom, i.bottom, max(bottom, clear(low, under, back ? left : right))), right: side),
                UIEdgeInsets(top: 0, left: adds(across.left, i.left, max(past(i.left, safe.left), clear(low, left, under))), bottom: adds(across.bottom, i.bottom, bottom), right: adds(across.right, i.right, max(past(i.right, safe.right), clear(low, right, under)))))
    }
    /// It is where a line ends. In a collection that is turned over as a whole that is turned over too, and so it is at the right there: measured.
    final var hasBarAtLeft: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    /// Tools at the bottom float over what scrolls.
    @_spi(Modules) open var hasTools: Bool { isUnderTools }
    private var isUnderTools: Bool { for r in sequence(first: self as UIResponder, next: \.next) { if let c = r as? UIViewController { return c.navigationController.map { !$0.isToolbarHidden || $0.toolbar.seat.map { $0.bar.seeker?.isInTabs != true } == true } == true } }; return false }
}
