@_spi(Modules) import Foundation
@_spi(Modules) import QuartzCore
import CoreGraphics

// What comes over a screen and leaves some of it in sight: sheets, questions, popovers. Each stands on a stage as large as the
// window, which makes what lies below darker and takes the fingers that miss it.

final class Stage: UIView {
    enum Way { case sheet, question, popover }
    private(set) weak var shown: UIViewController?
    let way: Way
    let plate = Panel()
    private let grabber = Grabber()
    init(_ c: UIViewController, _ way: Way, in window: UIWindow) {
        (shown, self.way, hall) = (c, way, window)
        super.init(frame: window.bounds)
        if way == .popover || (c as? UIAlertController)?.preferredStyle == .actionSheet && c.popoverPresentationController?.sourceView != nil { Shells.hasEffects = true }
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(plate)
        plate.layer.masksToBounds = true
        plate.layer.cornerCurve = .continuous
        // What is over something else is a little lighter in the dark.
        plate.traitOverrides.userInterfaceLevel = .elevated
        plate.addSubview(c.view)
        plate.addSubview(grabber)
        if way == .sheet { addGestureRecognizer(Pulls(self)) }
    }
    required init?(coder: NSCoder) { unready() }
    override func layoutSubviews() { super.layoutSubviews(); if mover == nil { place() } }
    private var wide: CGRect { CGRect(x: -bounds.width, y: -bounds.height, width: bounds.width * 3, height: bounds.height * 3) }
    /// What dims all that a sheet lies over is there once more, beside what it dims.
    var dims: NSObject? {
        guard way == .sheet, panel == nil, Asked.seesBelow || !hidesBelow else { return nil }
        return isGlass && !isOpen ? AskedPiece(self, .other, String(system: "dismiss popup"), name: "PopoverDismissRegion", wide) : AskedPiece(self, .other, wide, in: [])
    }
    /// Something with an arrow is shown.
    var isArrowed: Bool { way == .popover || isBalloon }
    /// A snapshot has nothing of what is under it, but for what can be used under a sheet.
    var hidesBelow: Bool { !goes && !isOpen }
    override var part: AskedPart? {
        guard let c = shown, let view = c.viewIfLoaded else { return nil }
        // A tap beside what is shown sends it away.
        func region(_ r: CGRect) -> AskedPiece {
            let p = plate.frame, free = p.minY > safeAreaInsets.top + 20 ? CGPoint(x: bounds.midX, y: (safeAreaInsets.top + p.minY) / 2) : CGPoint(x: bounds.midX, y: (p.maxY + bounds.maxY) / 2)
            return AskedPiece(self, .other, String(system: "dismiss popup"), name: "PopoverDismissRegion", r, point: convert(free, to: nil))
        }
        func box(_ r: CGRect, _ all: [NSObject]) -> NSObject { AskedPiece(self, .other, r, in: all) }
        // Between a balloon, which has its arrow in it, and what it shows
        func balloon(_ r: CGRect, _ all: [NSObject]) -> [NSObject] {
            guard Asked.isDeep else { return all }
            let p = plate.frame, body = CGRect(origin: r.origin, size: p.size)
            let low = Shells.deep(2, body, [box(CGRect(origin: r.origin, size: .zero), [Shells.deep(2, body, [Shells.deep(2, p, all, box)], box)])], box)
            return [Shells.deep(3, r, [low], box)]
        }
        // The arrow of a balloon is a part of it.
        let all = tip.map { plate.frame.union(CGRect(origin: $0, size: .zero)) } ?? plate.frame
        switch way {
        case .question:
            let q = (view as! QuestionView).asked
            if isBalloon { return AskedPart(.other, [region(bounds), AskedPiece(self, .popover, all, in: balloon(all, [q]))]) }
            return AskedPart(.other, (Asked.isDeep && Asked.seesBelow ? [box(bounds, []), box(bounds, [])] : []) + [q])
        case .popover:
            return AskedPart(.other, [region(bounds), AskedPiece(self, .popover, all, in: balloon(all, [view]))])
        case .sheet:
            if panel != nil { return AskedPart(.other, [region(bounds), AskedPiece(self, .popover, all, in: balloon(all, [view]))]) }
            let s = c.sheet
            var all: [NSObject] = isGlass && !isOpen ? [region(wide)] : []
            if Asked.isDeep {
                // Under one that leaves the rest to be used it is there only with all else that is under it.
                if all.isEmpty, hidesBelow || Asked.seesBelow { all = [box(wide, [])] }
                let r = plate.frame, grip = grab.map { AskedPiece(plate, .button, String(system: "Sheet Grabber"), value: stands?.identifier == .large ? String(system: "Expanded") : String(system: "Half screen"), $0) }
                return AskedPart(.other, all + [box(r, (grip.map { [$0] } ?? []) + [box(r, [view])] + (isGlass ? [!isBare ? Shells.glass(r, box) : box(r, [])] : []))])
            }
            if let r = grab { all.append(AskedPiece(plate, .button, String(system: "Sheet Grabber"), value: stands?.identifier == .large ? String(system: "Expanded") : String(system: "Half screen"), r)) }
            return AskedPart(.other, all + [view])
        }
    }
    override func keyboardMoved() {
        super.keyboardMoved()
        setNeedsLayout()
        guard way == .sheet, !goes, let c = shown else { return }
        let writes = Keyboard.isThere && Keyboard.at === hall && (Keyboard.at?.first as? UIView)?.isDescendant(of: c.view) == true, up = writes && panel == nil && !fills && heights.count > 1
        if up != isLifted { isLifted = up; resized() }
    }
    /// While somebody writes in it, it stands as high as it gets, whatever was chosen.
    private var isLifted = false
    private var stands: UISheetPresentationController.Detent? { isLifted ? heights.last?.at : shown?.sheet.now }
    /// What shares is a sheet of its own kind: as high as its rows, off all edges, and nothing under it gets darker.
    private var panel: UIActivityViewController? { shown as? UIActivityViewController }
    private func placePanel(_ safe: UIEdgeInsets) {
        let all = heights, low = all[0].high, high = reach.map { max($0, low) } ?? all.first { $0.at.identifier == shown?.sheet.now?.identifier }?.high ?? low
        isGlass = high < full
        // On its way up it gets as wide as the screen.
        let share = isGlass ? max(0, min(1, (full - 10 - high) / max(1, full - 10 - low))) : 0, off = 9 * share
        plate.bounds = CGRect(x: 0, y: 0, width: bounds.width - (bounds.width - UIActivityViewController.wide(bounds.size)) * share, height: high)
        plate.center = CGPoint(x: bounds.midX, y: bounds.maxY - off - high / 2 + (reach.map { max(0, low - $0) } ?? 0))
        let foot: CGFloat = bounds.width > bounds.height ? 38 : 55
        plate.corners = [38, 38, foot, foot]
        plate.safe = UIEdgeInsets(top: 0, left: 0, bottom: isGlass ? 0 : safe.bottom, right: 0)
        plate.overBar = 0
    }

    /// Lets a part of what is below through, as glass.
    private(set) var isGlass = false
    var points: Bool { !goes && (way == .popover || isBalloon) }
    /// Where a popover's arrow ends.
    private var tip: CGPoint?
    /// What the app wants under the view: in the place of the glass, or over it, and where there is none over the system's ground.
    var isLiningOver = false { didSet { if oldValue != isLiningOver { setNeedsLayout() } } }
    private var isBare: Bool { lining != nil && !isLiningOver }
    var lining: UIView? { didSet { if oldValue !== lining { oldValue?.removeFromSuperview(); if let lining { plate.insertSubview(lining, at: 0) }; setNeedsLayout() } } }
    /// What somebody said of a sheet or of one of its heights stands in the place of its glass, at any height. Of clear glass nothing is seen there.
    private var stuff: UIVisualEffectView?
    private func stuffs(_ c: UIViewController) {
        guard way != .question, panel == nil else { return }
        let e = (way == .sheet ? c.sheet.now?.backgroundEffect : nil) ?? c.presentationController?.backgroundEffect
        if let e { if stuff == nil { stuff = UIVisualEffectView(); lining = stuff }; let e = (e as? UIGlassEffect)?.style == .clear ? nil : e; if stuff!.effect !== e { stuff!.effect = e } } else if let s = stuff { stuff = nil; if lining === s { lining = nil } }
    }
    func place() {
        guard let c = shown, let view = c.viewIfLoaded else { return }
        stuffs(c)
        let safe = edges, end = min(bounds.maxY - safe.bottom, Keyboard.top(in: hall))
        if !goes, window != nil { greys(!isOpen) }
        grabber.isHidden = true
        plate.transform = .identity
        switch way {
        case .sheet where panel != nil: placePanel(safe)
        case .sheet:
            let s = c.sheet, most = bounds.height - safe.top - safe.bottom, own = fills ? most : isLifted ? stands?.height(most, in: hall?.traitCollection) ?? most : s.height(most), r = fills ? 0 : s.preferredCornerRadius, all = heights, low = all[0].high
            let high = reach.map { max($0, low) } ?? (own < most && low < full ? own + safe.bottom : full), down = reach.map { max(0, low - $0) } ?? 0
            isGlass = high < full
            if isGlass {
                // It is laid out as wide as the screen, and is a little smaller than that; on its way up to all of the screen less and less.
                let from = all.last { $0.high < full }?.high ?? high, off = high <= from ? 8 : 8 * max(0, min(1, (full - 10 - high) / max(1, full - 10 - from))), k = (bounds.width - 2 * off) / bounds.width
                plate.bounds = CGRect(x: 0, y: 0, width: bounds.width, height: high)
                plate.transform = CGAffineTransform(scaleX: k, y: k)
                plate.center = CGPoint(x: bounds.midX, y: bounds.maxY - off - high * k / 2 + down)
                plate.corners = [r ?? 38, r ?? 38, (r ?? 55) * off / 8, (r ?? 55) * off / 8]
            } else {
                let top = bounds.maxY - full
                plate.frame = CGRect(x: 0, y: top + down, width: bounds.width, height: full).insetBy(dx: isAtEdge ? max(safe.left, safe.right) : 0, dy: 0)
                plate.corners = [r ?? 38, r ?? 38, 0, 0]
                if above != nil { plate.transform = steppedBack }
                below?.covered(by: self, nil)
            }
            plate.safe = UIEdgeInsets(top: hall?.windowScene == nil ? max(0, Phone.current.statusBar - plate.frame.minY) : 0, left: 0, bottom: safe.bottom, right: 0)
            if fills { plate.safe = safe }
            plate.overBar = fills ? 0 : 16
            grabber.isHidden = fills || !s.prefersGrabberVisible
            grabber.frame = CGRect(x: bounds.midX - 30, y: 6, width: 60, height: 4)
        case .question:
            let v = view as! QuestionView, size = CGSize(width: v.wide, height: v.fit(end - safe.top - 8))
            isGlass = true
            if v.isBalloon { (plate.frame, tip) = c.popoverPresentationController!.place(size, in: self, safe: safe, end: end) }
            else { plate.frame = CGRect(x: ((bounds.width - size.width) / 2).rounded(), y: ((safe.top + end - size.height) / 2).rounded(), width: size.width, height: size.height) }
            plate.corners = [34, 34, 34, 34]
        case .popover:
            isGlass = true
            var size = c.preferredContentSize
            if size == .zero { size = view.sizeThatFits(CGSize(width: bounds.width - 32, height: end - safe.top)); (size.width, size.height) = (max(68, size.width), max(68, size.height)) }
            (plate.frame, tip) = c.popoverPresentationController!.place(size, in: self, safe: safe, end: end)
            let r = min(34, min(size.width, size.height) * 0.3676)
            plate.corners = [r, r, r, r]
        }
        view.autoresizingMask = []
        view.transform = .identity
        view.frame = plate.bounds
        lining?.frame = plate.bounds
        lining?.backgroundColor = isLiningOver && !isGlass ? .systemBackground : nil
        c.stands(onGlass: isGlass, over: lining != nil && !(isLiningOver && isGlass))
        // All the way up, under a view without a ground, there is the system's.
        plate.backgroundColor = way == .sheet && !isGlass && !fills && panel == nil && lining == nil && view.backgroundColor == nil ? .systemBackground : nil
        view.isDye = isGlass && lining == nil && view.backgroundColor.map { $0.cgColor.alpha > 0 } == true
        setNeedsDisplay()
    }
    // MARK: A finger that has it

    /// How much of it is up, of the height that it is laid out with, while a finger has it or it finds its place again.
    private var reach: CGFloat?, moving: Timer?, goal: CGFloat?
    /// Whose sheet it is: it takes its place before it is in there.
    private weak var hall: UIWindow?
    /// A sheet begins below what the screen keeps clear. In a window without a scene it begins at the top, and keeps clear of the hour itself.
    private var edges: UIEdgeInsets { hall.map { $0.windowScene == nil ? .zero : $0.rootInsets } ?? .zero }
    /// As high as it gets.
    private var full: CGFloat { fills || isAtEdge ? bounds.height : bounds.height - edges.top - (panel != nil ? 1 : below == nil ? 0 : 10) }
    /// On a phone that lies on its side a sheet takes all of the screen, if the app doesn't want it at an edge.
    var fills: Bool { way == .sheet && hall?.windowScene != nil && traitCollection.verticalSizeClass == .compact && shown?.sheet.prefersEdgeAttachedInCompactHeight != true }
    /// There it stands at the lower edge then, between the sides that the camera needs, and goes up to the upper edge of the screen.
    private var isAtEdge: Bool { way == .sheet && !fills && hall?.windowScene != nil && traitCollection.verticalSizeClass == .compact }
    /// Where it may stand, the lowest first.
    private var heights: [(high: CGFloat, at: UISheetPresentationController.Detent)] {
        guard let s = shown?.sheet else { return [] }
        let safe = edges, most = bounds.height - safe.top - safe.bottom, full = full
        if let panel { let w = UIActivityViewController.wide(bounds.size); return (panel.isBig ? [] : [(min(panel.low(w), bounds.height - 18), s.detents[0])]) + (panel.isBig || panel.hasMore(w) ? [(full, s.detents.last!)] : []) }
        if fills { return [(full, s.now ?? .large())] }
        // A middle one is none there.
        if isAtEdge, s.detents.allSatisfy({ $0.identifier == .medium || $0.identifier == .large }) { return [(full, s.detents.last!)] }
        return s.detents.map { d in let own = d.height(most, in: hall?.traitCollection); return (own < most ? own + safe.bottom : full, d) }.sorted { $0.0 < $1.0 }
    }
    /// What it is taken by, in its own places, if it can be.
    private var grab: CGRect? { guard way == .sheet, !fills, panel == nil, let s = shown?.sheet, s.detents.count > 1 || s.prefersGrabberVisible else { return nil }; return CGRect(x: bounds.midX - 50, y: -4, width: 100, height: 24) }
    private var held: CGFloat { reach ?? plate.bounds.height }
    /// Whether it goes with a finger that moves up or down, and not what scrolls in it.
    func takes(_ d: CGFloat, from s: UIScrollView) -> Bool {
        guard way == .sheet, !fills, let how = shown?.sheet else { return false }
        return d < 0 ? how.prefersScrollingExpandsWhenScrolledToEdge && held < (heights.last?.high ?? 0) - 0.5 : s.contentOffset.y <= s.ends.y.lowerBound + 0.5
    }
    fileprivate func taken() -> CGFloat { if taking?.goes == false { settled() }; moving?.invalidate(); (moving, goal, mayGo) = (nil, nil, nil); reach = held; return held }
    /// A finger takes it away; and whether it may, which is asked as soon as it comes below where it may stand.
    private var taking: Taking?, mayGo: Bool?, wasGone: CGFloat = 0, wish: CGFloat = 0
    /// How much of its way out is behind it
    private var gone: CGFloat { goes ? wasGone + (1 - wasGone) * (swing?.part ?? 1) : 1 - rest }
    private func asksToGo() {
        guard mayGo == nil, panel == nil, let c = shown, !c.isModalInPresentation, let how = c.presentationController else { return }
        mayGo = how.delegate?.presentationControllerShouldDismiss(how) != false
        guard mayGo == true else { return }
        let t = Taking { [weak self] in self?.gone ?? 1 }
        how.delegate?.presentationControllerWillDismiss(how)
        if c.isTaken(t) { taking = t }
    }
    /// It is back where it may stand.
    private func settled() { guard let t = taking, t.goes == false, let c = shown else { return }; taking = nil; c.standsAgain(t) }
    /// Past where it may stand it gives way less and less; above all of the screen there is nothing.
    fileprivate func pulled(to up: CGFloat) {
        func band(_ x: CGFloat, _ room: CGFloat) -> CGFloat { room * (1 - 1 / (0.55 * x / room + 1)) }
        // On its way out there may be nobody in it any more, while the finger is still there.
        let all = heights
        guard let low = all.first?.high, let top = all.last?.high else { return }
        if up < low - 0.01 { asksToGo() }
        wish = up
        reach = up > top ? (top < full ? top + band(up - top, top / 2) : top) : up < low && (shown?.isModalInPresentation == true || mayGo == false) ? low - band(low - up, 200) : up
        place()
    }
    /// How large a sheet is that stands off the edges, of what it is laid out as.
    var shrinks: CGFloat? { isGlass ? plate.transform.a : nil }
    /// How far a finger is over the largest height, where what scrolls in it goes on.
    fileprivate func past(_ up: CGFloat) -> CGFloat { max(0, up - (heights.last?.high ?? 0)) }
    /// The finger left it at a speed, in points a second down. It goes to the height that is nearest to where it would be a
    /// tenth of a second later, or away: that is a height of 0. From a thousand points a second on, it goes to the next one.
    fileprivate func left(_ speed: CGFloat) {
        guard let c = shown, let how = c.presentationController, reach != nil else { return }
        // Where it may not go it is held back, and goes by where the finger is all the same.
        let all = heights, now = wish, soon = now - speed * 0.1
        let next = speed > 1000 ? all.last { $0.high < now - 0.5 } : speed < -1000 ? all.first { $0.high > now + 0.5 } ?? all.last : all.min { abs($0.high - soon) < abs($1.high - soon) }
        if speed > 1000 ? next == nil : soon < (next?.high ?? 0) && soon < all[0].high / 2 {
            if !c.isModalInPresentation, mayGo != false, how.delegate?.presentationControllerShouldDismiss(how) != false {
                guard panel != nil else { return sendAway(c, how, push: Double(speed / max(1, now)), speed) }
                // The delegate doesn't hear of this.
                push = Double(speed / max(1, now))
                c.presentingViewController?.dismiss(animated: true) { c.leftByHand() }
                return
            }
            stand((next ?? all[0]).at, speed, says: panel == nil)
            how.delegate?.presentationControllerDidAttemptToDismiss(how)
            return
        }
        stand((next ?? all[0]).at, speed, says: taking != nil)
    }
    /// `says`: who was about to go hears of his height in any case: measured.
    private func stand(_ d: UISheetPresentationController.Detent, _ speed: CGFloat = 0, says: Bool = false) {
        guard let how = shown?.sheet else { return }
        let was = how.now?.identifier
        isLifted = false
        how.selectedDetentIdentifier = d.identifier
        if was != d.identifier { how.chose?(d.identifier) }
        if was != d.identifier || says { (how.delegate as? any UISheetPresentationControllerDelegate)?.sheetPresentationControllerDidChangeSelectedDetentIdentifier(how) }
        if let t = taking, t.goes == nil { shown?.staysAfterAll(t, speed) }
        finds(speed)
        if moving == nil { settled() }
    }
    /// The app gave it other heights, or chose another of them.
    func resized() {
        guard way == .sheet, window != nil, let swing, !swing.isMoving, !goes, UIView.areAnimationsEnabled else { return place() }
        reach = held
        finds(0)
    }
    /// From where it is to where it is to stand.
    private func finds(_ speed: CGFloat) {
        guard let from = reach, let at = stands, let to = heights.first(where: { $0.at.identifier == at.identifier })?.high else { return }
        guard goal != to else { return }
        moving?.invalidate()
        guard abs(from - to) > 0.1 || abs(speed) > 1 else { (reach, goal, moving) = (nil, nil, nil); return place() }
        goal = to
        let began = Frame.time, w = 18.257, a = Double(from - to), v = -Double(speed)
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] t in
            MainActor.assumeIsolated {
                guard let self, self.moving === t else { return t.invalidate() }
                let age = Frame.time - began
                if age >= 0.506 { t.invalidate(); (self.reach, self.goal, self.moving) = (nil, nil, nil); defer { self.settled() } } else {
                    let away: Double = a + (v + w * a) * age
                    self.reach = to + CGFloat(away * exp(-w * age))
                }
                self.place()
            }
        }
        moving = t
        RunLoop.main.add(t, forMode: .common)
    }
    /// How much of it is still there, as a finger takes it away.
    private var rest: CGFloat { guard way == .sheet, let reach, let low = heights.first?.high, low > 0 else { return 1 }; return max(0, min(1, reach / low)) }
    private func sendAway(_ c: UIViewController, _ how: UIPresentationController, push: Double = 0, _ speed: CGFloat = 0) {
        self.push = push
        if let t = taking, t.goes == nil {
            wasGone = gone
            c.leftByHand()
            return c.goesOn(t, speed) { how.delegate?.presentationControllerDidDismiss(how) }
        }
        how.delegate?.presentationControllerWillDismiss(how)
        let late = panel != nil
        if !late { c.leftByHand() }
        c.presentingViewController?.dismiss(animated: true) { if late { c.leftByHand() }; how.delegate?.presentationControllerDidDismiss(how); if let p = how as? UIPopoverPresentationController { (p.delegate as? any UIPopoverPresentationControllerDelegate)?.popoverPresentationControllerDidDismissPopover(p) } }
    }
    private var push = 0.0
    /// What has the tint below it is grey while it is there, from the moment when it comes to that when it goes, if nothing below can be used.
    private weak var greyed: UIView?
    private func greys(_ on: Bool) {
        guard on else { greyed?.isGreyed = false; greyed = nil; return }
        guard greyed == nil, let all = superview?.subviews, let i = all.firstIndex(of: self), i > 0 else { return }
        greyed = all[i - 1]
        greyed!.isGreyed = true
    }
    override func didMoveToWindow() { super.didMoveToWindow(); if window != nil { greys(!goes && !isOpen) } }

    /// On its way in or out: a sheet from under the screen, a question a fifth too large and hardly to be seen. What has an arrow comes out of its end.
    private var swing: Swing?, goes = false
    /// How much of it is there, while it goes as somebody else says
    var mover: (() -> CGFloat)? { didSet { setNeedsLayout(); setNeedsDisplay() } }
    private var share: CGFloat { if let mover { return mover() }; guard let p = swing?.part else { return goes ? 0 : 1 }; return goes ? 1 - p : p }
    func comes() {
        if way == .popover || isBalloon, let small = atTip {
            let s = Swing.balloon
            swing = s
            s.move(plate.layer, "transform", small, CATransform3DIdentity)
            return s.move(plate.layer, "opacity", 0, 1)
        }
        let s = way == .sheet ? Swing.sheet : .question
        swing = s
        if let below, below.above === self { below.above = nil; below.plate.transform = .identity; below.covered(by: self, s) }
        if way == .sheet { s.move(plate.layer, "position", CGPoint(x: 0, y: bounds.maxY - plate.frame.minY), CGPoint.zero, adds: true); return }
        let t = plate.layer.transform
        s.move(plate.layer, "transform", CATransform3DScale(t, 1.2, 1.2, 1), t)
        s.move(plate.layer, "opacity", 0, 1)
    }
    /// It goes, and is out of the window once it is away.
    func leaves(now: Bool = false, _ done: @escaping () -> Void) {
        isUserInteractionEnabled = false
        greys(false)
        guard !now, window != nil, way == .sheet || way == .question || atTip != nil else { below?.covered(by: nil, nil); done(); return removeFromSuperview() }
        if way == .popover || isBalloon, let small = atTip {
            let s = Swing.burst
            (swing, goes) = (s, true)
            setNeedsDisplay()
            s.move(plate.layer, "transform", CATransform3DIdentity, small)
            s.move(plate.layer, "opacity", 1, 0)
            return s.after(in: self) { [self] in done(); removeFromSuperview() }
        }
        let s = way == .sheet ? Swing.sheet(push: push) : .question
        moving?.invalidate()
        below?.covered(by: nil, s)
        (swing, goes) = (s, true)
        if way == .sheet { s.move(plate.layer, "position", CGPoint.zero, CGPoint(x: 0, y: bounds.maxY - plate.frame.minY), adds: true) } else { s.move(plate.layer, "opacity", 1, 0) }
        setNeedsDisplay()
        s.after(in: self) { [self] in done(); removeFromSuperview() }
    }
    /// As small as nothing, at the end of the arrow.
    private var atTip: CATransform3D? {
        guard let tip else { return nil }
        let k = 0.001, x = tip.x - plate.center.x, y = tip.y - plate.center.y
        return CATransform3DScale(CATransform3DMakeTranslation(x * (1 - k), y * (1 - k), 0), k, k, 1)
    }
    private var isBalloon: Bool { (shown?.viewIfLoaded as? QuestionView)?.isBalloon == true }
    /// A sheet that another one covers steps back: a little smaller, with some of it in sight over the other, and in the shade.
    private weak var above: Stage?
    private var veil: Veil?
    private var isWhole: Bool { way == .sheet && !isGlass }
    private var below: Stage? {
        guard isWhole, let all = superview?.subviews, let i = all.firstIndex(of: self) else { return nil }
        return (all[..<i].last { ($0 as? Stage)?.goes == false } as? Stage).flatMap { $0.isWhole ? $0 : nil }
    }
    private var steppedBack: CGAffineTransform { let k = (bounds.width - 32) / bounds.width; return CGAffineTransform(translationX: 0, y: -(1 - k) * plate.bounds.height / 2).scaledBy(x: k, y: k) }
    private func covered(by s: Stage?, _ swing: Swing?) {
        guard s !== above else { return }
        above = s
        let was = plate.layer.transform
        plate.transform = s == nil ? .identity : steppedBack
        swing?.move(plate.layer, "transform", was, plate.layer.transform)
        if let s { let v = veil ?? Veil(); (veil, v.by) = (v, s); v.frame = plate.bounds; plate.addSubview(v) }
        else if let swing, let v = veil { swing.after { [weak self] in if self?.above == nil { v.removeFromSuperview() } } } else { veil?.removeFromSuperview() }
    }
    private final class Veil: UIView {
        weak var by: Stage?
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { let part = by?.share ?? 0; if part > 0 { list.fill(.rect(bounds), .color(CGColor(gray: 0, alpha: part * (traitCollection.userInterfaceStyle == .dark ? 0.29 : 0.12)))) } }
        override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { nil }
    }
    /// The app says that what is below can be used while it is as high as it is.
    private var isOpen: Bool {
        guard way == .sheet, let c = shown, case let s = c.sheet, panel == nil, let free = s.largestUndimmedDetentIdentifier, let most = s.detents.first(where: { $0.identifier == free }), let now = stands else { return false }
        return now.height(1000) <= most.height(1000)
    }
    /// How dark it makes what is below.
    private var shade: CGFloat {
        guard let c = shown, way != .popover, panel == nil, (c.viewIfLoaded as? QuestionView)?.isBalloon != true, below == nil else { return 0 }
        if isOpen { return 0 }
        return traitCollection.userInterfaceStyle == .dark ? 0.48 : 0.2
    }
    /// A question is a little larger while a finger is on one of its answers.
    func touched(_ p: CGPoint?) {
        glow.show(p, on: plate, plate.corners[0])
        plate.transform = p == nil ? .identity : CGAffineTransform(scaleX: 1 + 4 / plate.bounds.width, y: 1 + 4 / plate.bounds.width)
        setNeedsDisplay()
    }
    override func removeFromSuperview() { greys(false); super.removeFromSuperview(); shown?.viewIfLoaded?.isDye = false }
    private let glow = Looks.Glow(0.11, spread: 55)
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let dark = traitCollection.userInterfaceStyle == .dark, share = share, shade = shade * share * rest
        if shade > 0 { list.fill(.rect(bounds), .color(CGColor(gray: 0, alpha: shade))) }
        // What shares has its rim and its shadow as a page too.
        guard isGlass || panel != nil, !isBare, share > 0 else { return }
        list.save()
        defer { list.restore() }
        if share != 1, let tip {
            list.transform(CGAffineTransform(translationX: tip.x * (1 - share), y: tip.y * (1 - share)).scaledBy(x: share, y: share))
            if share < 1 { list.layer(opacity: share) }
        } else if share < 1 {
            if way == .sheet { list.transform(CGAffineTransform(translationX: 0, y: (bounds.maxY - plate.frame.minY) * (1 - share))) }
            else {
                if !goes { let c = plate.center, k = 1 + 0.2 * (1 - share); list.transform(CGAffineTransform(translationX: c.x * (1 - k), y: c.y * (1 - k)).scaledBy(x: k, y: k)) }
                list.layer(opacity: share)
            }
        }
        defer { if share < 1, way != .sheet { list.restore() } }
        let r = plate.frame, k = r.width / plate.bounds.width, shape = Outline.rounded(r, plate.corners.map { $0 * k }, smooth: true)
        Looks.glass(into: list, tip.map { .path(Looks.balloon(r, plate.corners[0] * k, $0)) } ?? shape, sheet: way == .sheet && panel == nil, body: shape, dark: dark)
        if way == .popover, let c = shown?.popoverPresentationController?.backgroundColor { list.fill(tip.map { .path(Looks.balloon(r, plate.corners[0] * k, $0)) } ?? shape, .color(Looks.ink(c, traitCollection))) }
        if let v = shown?.viewIfLoaded, v.isDye, let c = v.backgroundColor { Looks.glass(into: list, shape, tint: Looks.ink(c, traitCollection), small: 0, shade: false, dark: dark) }
    }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        if let grab, isUserInteractionEnabled, grab.contains(convert(p, to: plate)) { return self }
        let v = super.hitTest(p, with: event)
        if v === self, way == .popover, let through = shown?.popoverPresentationController?.passthroughViews { for one in through where one.window === window { if let hit = one.hitTest(convert(p, to: one), with: event) { return hit } } }
        return v === self && shade == 0 && way == .sheet && panel == nil ? nil : v
    }
    /// A tap next to it sends it away, unless it is a question that has to be answered.
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) {
        guard let c = shown, let p = t.first?.location(in: self) else { return }
        // A tap on the short line goes on to the next height, and from the last to the first.
        if let grab, grab.contains(convert(p, to: plate)) {
            let all = heights, i = all.firstIndex { $0.at.identifier == c.sheet.now?.identifier } ?? 0
            if all.count > 1 { reach = held; stand(all[(i + 1) % all.count].at) }
            return
        }
        guard !plate.frame.contains(p) else { return }
        if let a = c as? UIAlertController { if a.preferredStyle == .actionSheet { a.answer(a.actions.first { $0.style == .cancel }) }; return }
        guard let how = c.presentationController else { return }
        let floats = (how as? UIPopoverPresentationController).flatMap { p in (p.delegate as? any UIPopoverPresentationControllerDelegate).map { (p, $0) } }
        guard !c.isModalInPresentation, how.delegate?.presentationControllerShouldDismiss(how) != false, floats.map({ $1.popoverPresentationControllerShouldDismissPopover($0) }) != false else { how.delegate?.presentationControllerDidAttemptToDismiss(how); return }
        sendAway(c, how)
    }
}
/// A finger on a sheet, or next to it: the sheet goes with it.
private final class Pulls: UIGestureRecognizer {
    /// The finger keeps this for as long as it's down, and the sheet may be gone before.
    private weak var held: Stage?
    private var stage: Stage { held! }
    private var isGone: Bool { if held != nil { return false }; state = [.began, .changed].contains(state) ? .cancelled : .failed; return true }
    /// Knows how fast the finger is, for what scrolls.
    private let pan = UIPanGestureRecognizer()
    /// As fast as its last step, by a quarter, and for the rest as the one before: also when it has rested since.
    private var steps: (last: CGFloat, before: CGFloat?) = (0, nil), time = 0.0
    private var speed: CGFloat { 0.25 * steps.last + 0.75 * (steps.before ?? steps.last) }
    /// What scrolls under the finger, and how far it went on with it when there was no more sheet.
    private var under: UIScrollView?, over: CGFloat = 0, sooner: CGFloat = 0
    private var start = CGPoint.zero, before = CGPoint.zero, began = 0.0, from: (finger: CGFloat, up: CGFloat) = (0, 0), isOut = false
    init(_ s: Stage) { held = s; super.init(target: nil, action: nil) }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent) {
        if held?.fills == true { state = .failed; return }
        guard fingers.count == 1, let f = fingers.first else { return }
        let p = f.location(in: nil)
        (start, before, began, time, steps, under, over) = (p, p, f.timestamp, f.timestamp, (0, nil), nil, 0)
        pan.starts(p, began)
    }
    /// It goes on from where the finger was just before.
    private func knows(_ p: CGPoint, _ f: UITouch) -> Bool {
        let d = CGPoint(x: p.x - start.x, y: p.y - start.y)
        guard abs(d.y) >= 10 else { return false }
        for v in sequence(first: f.view ?? stage, next: \.superview) {
            if v === stage { break }
            if v.isOthers(d) { state = .failed; return false }
            if let s = v as? UIScrollView, s.isScrollEnabled, s.goes.y {
                if s.follows(d) { state = .failed; return false }
                under = under ?? s
            }
        }
        let up = stage.taken()
        sooner = max(0, -(p.y - before.y))
        (from, isOut) = ((before.y, up), stage.convert(start, from: nil).y < stage.bounds.maxY - up)
        return true
    }
    private func goes(_ p: CGPoint) {
        // Next to it, it waits for the finger to come to its edge.
        let up = isOut ? min(from.up, stage.bounds.maxY - stage.convert(p, from: nil).y) : from.up - (p.y - from.finger)
        stage.pulled(to: up)
        guard let under, !isOut else { return }
        // What scrolls had the finger a picture sooner.
        let more = stage.past(up + sooner)
        if more > 0, over == 0 { under.taken() }
        if more != over { under.dragged(by: CGPoint(x: 0, y: over - more)) }
        if more == 0, over > 0 { under.released(.zero) }
        over = more
    }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent) {
        if isGone { return }
        guard let f = fingers.first, t.contains(f) else { return }
        let p = f.location(in: nil)
        pan.sees(p, f.timestamp)
        if f.timestamp - time > 0.004 { steps = ((p.y - before.y) / (f.timestamp - time), time == began ? nil : steps.last); time = f.timestamp }
        defer { before = p }
        if state == .possible {
            if abs(p.x - start.x) >= 10, abs(p.x - start.x) > abs(p.y - start.y) { state = .failed }
            let late = pan.isLate(hypot(p.x - start.x, p.y - start.y), f.timestamp)
            guard state == .possible, !late, knows(p, f) else { return }
            state = .began
            goes(p)
        } else if [.began, .changed].contains(state) { goes(p); state = .changed }
    }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent) {
        if isGone { return }
        guard let f = fingers.first, t.contains(f) else { return }
        // One that was too quick for that is known by where it left.
        if state == .possible, knows(f.location(in: nil), f) { state = .began }
        guard [.began, .changed].contains(state) else { if state == .possible { state = .failed }; return }
        state = .ended
        if over > 0 { under?.released(CGPoint(x: 0, y: pan.left().y)) }
        stage.left(speed)
    }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent) { if isGone { return }; if [.began, .changed].contains(state) { state = .cancelled; stage.left(0) } else { state = .failed } }
}
/// What the presented view is in: with corners of its own, and room at the bottom for the line that leads home.
final class Panel: UIView {
    var corners: [CGFloat] = [0, 0, 0, 0] { didSet { layer.corners = corners } }
    var safe = UIEdgeInsets.zero { didSet { if safe != oldValue { clearChanged() } } }
    /// It says by itself what is clear in it.
    override func kept(of all: UIEdgeInsets) -> UIEdgeInsets { safe }
    /// The room that it leaves over a bar.
    var overBar: CGFloat = 0
    // What is next to a question is the whole screen to an app that looks at what its view is in, and a sheet has the finger that pulls it: for who listens there for taps beside an alert, or lets nobody pull.
    private var stage: Stage? { superview as? Stage }
    override func addGestureRecognizer(_ g: UIGestureRecognizer) { if let stage, stage.way == .question { stage.addGestureRecognizer(g) } else { super.addGestureRecognizer(g) } }
    override var gestureRecognizers: [UIGestureRecognizer]? { get { stage.map { (hands ?? []) + ($0.hands ?? []) } ?? hands } set { super.gestureRecognizers = newValue } }
}
extension UIView {
    /// How much lower the bar of a view begins that is at the top of a sheet.
    @_spi(Modules) public var roomOverBar: CGFloat {
        for v in sequence(first: self, next: \.superview) { if let p = v as? Panel { return convert(CGPoint.zero, to: p).y < 0.5 ? p.overBar : 0 } }
        return 0
    }
}
/// The short line that a finger takes a sheet by.
private final class Grabber: UIView {
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { let dark = traitCollection.userInterfaceStyle == .dark; list.fill(Looks.capsule(bounds), .color(CGColor(gray: dark ? 1 : 0, alpha: dark ? 0.314 : 0.263))) }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { nil }
}
extension UIViewController {
    /// The one that a presented controller is on; one that fills the screen has none.
    var stage: Stage? { { var at = viewIfLoaded; while let v = at { if let s = v as? Stage, s.shown === self { return s }; at = v.superview }; return nil }() }
    var stageWay: Stage.Way? {
        if self is UIAlertController { return .question }
        switch standing {
        case .automatic, .pageSheet, .formSheet: return .sheet
        case .popover: return adapted == .popover ? .popover : .sheet
        default: return nil
        }
    }
    /// In which way it is presented, whatever it asked for
    var standing: UIModalPresentationStyle { adapted ?? modalPresentationStyle }
    /// Asks what becomes of a popover or a sheet where there is little room. The app may have another controller come in its place.
    func adapts(in t: UITraitCollection) -> UIViewController? {
        guard !isStandIn else { return nil }
        guard [.automatic, .popover, .pageSheet, .formSheet].contains(toldStyle), !(self is UIAlertController), let how = presentationController, let d = how.delegate else { adapted = nil; return nil }
        let said = d.adaptivePresentationStyle(for: how, traitCollection: t), floats = modalPresentationStyle == .popover
        adapted = said == .none ? (floats ? .popover : nil) : said == .automatic || said == .popover ? nil : said
        if floats, said != .none { d.presentationController(how, prepare: [nil, .formSheet, .pageSheet].contains(adapted) ? sheet : UIPresentationController(presentedViewController: self, presenting: nil)) }
        guard said != .none, floats || adapted != nil, let other = d.presentationController(how, viewControllerForAdaptivePresentationStyle: adapted ?? .formSheet), other !== self else { return nil }
        // What is asked for from then on is the other one. Its own delegate is asked no more.
        (other.adapted, other.modalPresentationStyle) = (nil, adapted ?? .automatic)
        other.isStandIn = true
        other.settlesHow()
        if other.presentationController?.delegate == nil { other.presentationController?.delegate = d }
        return other
    }
    /// What was a popover is asked for once more as it comes, and nothing becomes of the answer: as measured.
    func adaptsAgain() { if modalPresentationStyle == .popover, adapted != .popover, !(self is UIAlertController), let how = presentationController { _ = how.delegate?.adaptivePresentationStyle(for: how, traitCollection: traitCollection) } }
    /// Says how it comes, just before it does.
    func tellsHow() {
        guard !(self is UIAlertController), let how = presentationController, let d = how.delegate else { return }
        d.presentationController(how, willPresentWithAdaptiveStyle: adapted == .popover ? .none : adapted ?? (isStandIn || modalPresentationStyle == .popover ? .formSheet : .none), transitionCoordinator: transitionCoordinator)
    }
    /// A popover is asked for the last things as it comes.
    func tellsPopover() { if adapted == .popover, let p = popoverPresentationController { (p.delegate as? any UIPopoverPresentationControllerDelegate)?.prepareForPopoverPresentation(p) } }
}
extension UISheetPresentationController {
    /// The detent that it stands at.
    var now: Detent? { detents.first { $0.identifier == selectedDetentIdentifier } ?? detents.min { $0.height(1000) < $1.height(1000) } }
    func height(_ most: CGFloat) -> CGFloat { min(most, now?.height(most, in: containerView?.traitCollection) ?? most) }
}

extension UIPopoverPresentationController {
    /// How far the arrow goes
    private static let arrow: CGFloat = 13
    /// Over what it comes from, after it, before it or under it, with an arrow that ends there: where most of it has room, then where its middle is nearest to
    /// that of what it comes from, and then to the side where its own middle is nearer. What has no room at all begins in the corner, without an arrow; a question
    /// of SwiftUI's is in the middle then. As measured for 264 places on a phone.
    func place(_ size: CGSize, in s: UIView, safe: UIEdgeInsets, end: CGFloat) -> (CGRect, tip: CGPoint?) {
        let m = popoverLayoutMargins, (most, least) = (max(10, m.left), max(10, m.right)), high = max(10, safe.top) + max(0, m.top - 10), all = CGRect(x: 0, y: high, width: s.bounds.width, height: end - high - max(0, m.bottom - 10)), (left, right, arrow) = (safe.left + most, all.maxX - safe.right - least, Self.arrow)
        let whole = sourceView.map { let r = follows?() ?? sourceRect; return $0.convert(r.isNull ? $0.bounds : r, to: s) } ?? (sourceItem ?? barButtonItem)?.frame(in: s) ?? all, from = whole.intersection(all), (x, y) = (from.midX, from.midY)
        var best: (r: CGRect, tip: CGPoint, to: UIPopoverArrowDirection, far: CGFloat, half: CGFloat)?
        /// Where a side begins that is that long, which is whole points from where what it comes from does, and how far that is from where it would be: 1 is as far as its arrow can go.
        func along(_ start: CGFloat, _ high: CGFloat, _ long: CGFloat, _ from: CGFloat, _ to: CGFloat) -> (at: CGFloat, far: CGFloat) { let mid = start + high / 2, at = min(max(start + ((high - long) / 2 + 1e-4).rounded(.down), from), to - long); return (at, abs(min(max(mid - long / 2, from), to - long) + long / 2 - mid) / max(1, long / 2 - arrow)) }
        /// Its tip, which doesn't come into the corners
        func tip(_ mid: CGFloat, _ at: CGFloat, _ long: CGFloat) -> CGFloat { let free = min(49, long / 2); return min(max(mid, at + free), at + long - free) }
        func look(_ to: UIPopoverArrowDirection, _ r: CGRect, _ tip: CGPoint, _ far: CGFloat, _ half: CGFloat) {
            guard permittedArrowDirections.contains(to), r.width > 0, r.height > 0 else { return }
            if let b = best {
                let more = r.width * r.height - b.r.width * b.r.height
                guard more > 0.01 || more > -0.01 && (far < b.far - 1e-6 || far < b.far + 1e-6 && half < b.half - 0.01) else { return }
            }
            best = (r, tip, to, far, half)
        }
        let wide = min(size.width, right - left), tall = min(size.height, all.height), over = along(from.minX, from.width, wide, left, right), beside = along(from.minY, from.height, tall, all.minY, all.maxY)
        // To a side it may begin over what it comes from, but not past the middle of that, nor by much.
        let past = min(from.width / 2, 22)
        let after = max(from.maxX + arrow - past, min(from.maxX + arrow, right - size.width)), before = min(from.minX - arrow + past, max(from.minX - arrow, left + size.width))
        let up = min(size.height, from.minY - arrow - all.minY), down = min(size.height, all.maxY - from.maxY - arrow), ahead = min(size.width, right - after), back = min(size.width, before - left)
        look(.down, CGRect(x: over.at, y: from.minY - arrow - up, width: wide, height: max(0, up)), CGPoint(x: tip(x, over.at, wide), y: from.minY), over.far, size.height)
        look(.left, CGRect(x: after, y: beside.at, width: max(0, ahead), height: tall), CGPoint(x: after - arrow, y: tip(y, beside.at, tall)), beside.far, size.width)
        look(.right, CGRect(x: before - back, y: beside.at, width: max(0, back), height: tall), CGPoint(x: before + arrow, y: tip(y, beside.at, tall)), beside.far, size.width)
        look(.up, CGRect(x: over.at, y: from.maxY + arrow, width: wide, height: max(0, down)), CGPoint(x: tip(x, over.at, wide), y: from.maxY), over.far, size.height)
        arrowDirection = best?.to ?? []
        // Where it may lie over what it comes from it goes there with what has no room beside it, and its arrow with it.
        if canOverlapSourceViewRect, var b = best {
            switch b.to {
            case .up: let h = tall; b.r = CGRect(x: b.r.minX, y: min(b.r.minY, all.maxY - h), width: b.r.width, height: h); b.tip.y = b.r.minY - arrow
            case .down: b.r.size.height = tall; b.r.origin.y = max(all.minY, b.r.maxY - tall); b.tip.y = b.r.maxY + arrow
            case .left: b.r = CGRect(x: min(b.r.minX, right - wide), y: b.r.minY, width: wide, height: b.r.height); b.tip.x = b.r.minX - arrow
            default: let end = b.r.maxX; b.r = CGRect(x: max(left, end - wide), y: b.r.minY, width: wide, height: b.r.height); b.tip.x = b.r.maxX + arrow
            }
            best = b
        }
        if let best { return (best.r, best.tip) }
        guard presentedViewController is UIAlertController else { return (CGRect(origin: CGPoint(x: left, y: all.minY), size: size), nil) }
        // That is the middle of all of it, also of what isn't on the screen.
        return (CGRect(x: max(left, min(right - size.width, x - size.width / 2)), y: (max(all.minY, min(all.maxY - size.height, whole.midY - size.height / 2 - 0.83)) * 3).rounded() / 3, width: size.width, height: size.height), nil)
    }
    /// With its arrow
    open override var frameOfPresentedViewInContainerView: CGRect {
        guard let r = presentedViewController.stage?.plate.frame else { return super.frameOfPresentedViewInContainerView }
        // A question that comes from nowhere is in none.
        if presentedViewController is UIAlertController, sourceView == nil { return .zero }
        let a = Self.arrow
        return switch arrowDirection { case .up: CGRect(x: r.minX, y: r.minY - a, width: r.width, height: r.height + a); case .down: CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height + a); case .left: CGRect(x: r.minX - a, y: r.minY, width: r.width + a, height: r.height); case .right: CGRect(x: r.minX, y: r.minY, width: r.width + a, height: r.height); default: r }
    }
}
extension Looks {
    /// A plate with an arrow at one of its edges.
    static func balloon(_ r: CGRect, _ radius: CGFloat, _ tip: CGPoint) -> CGPath {
        let p = UIBezierPath(roundedRect: r, cornerRadius: radius).cgPath.mutableCopy()!
        // At a side it is the same, lying down.
        if tip.x < r.minX || tip.x > r.maxX {
            let lies = CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0), all = balloon(r.applying(lies), radius, tip.applying(lies)), m = CGMutablePath()
            m.addPath(all, transform: lies)
            return m
        }
        let up = tip.y < r.minY, y = up ? r.minY : r.maxY, d: CGFloat = up ? 1 : -1, a = CGMutablePath()
        func at(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: tip.x + dx, y: tip.y + d * dy) }
        a.move(to: CGPoint(x: tip.x - 14.5, y: y + d * 0.5))
        a.addLine(to: CGPoint(x: tip.x - 14.5, y: y))
        a.addQuadCurve(to: at(-10.7, 11), control: at(-12.4, 13))
        a.addLine(to: at(-2.4, 1.3))
        a.addQuadCurve(to: at(2.4, 1.3), control: at(0, -0.9))
        a.addLine(to: at(10.7, 11))
        a.addQuadCurve(to: CGPoint(x: tip.x + 14.5, y: y), control: at(12.4, 13))
        a.addLine(to: CGPoint(x: tip.x + 14.5, y: y + d * 0.5))
        a.closeSubpath()
        p.addPath(a)
        return p
    }
}

// MARK: Questions

/// The title, what is said, the fields and the buttons of an alert.
final class QuestionView: UIView {
    private unowned let c: UIAlertController
    /// All its buttons are under one another; it hangs on what it comes from, if it knows that, with the one that takes all back left out.
    var isSheet: Bool { c.preferredStyle == .actionSheet }
    var isBalloon: Bool { isSheet && c.popoverPresentationController?.sourceView != nil }
    var wide: CGFloat { isBalloon ? 240 : 320 }
    private let title = UILabel(), words = UILabel()
    private var buttons: [Answer] = [], plates: [CGRect] = []
    /// What is over its answers came closer, for want of room.
    private var isTight = false
    /// Its words and fields scroll, and so do its answers. All of it lies in views of glass, which a test finds too.
    var asked: AskedPiece {
        let end = (buttons.first?.frame.minY ?? bounds.maxY) - 16, all = bounds
        func box(_ r: CGRect, _ inside: [NSObject] = []) -> AskedPiece { AskedPiece(self, .other, r, in: inside) }
        func boxes(_ n: Int, _ r: CGRect, _ inside: [NSObject] = []) -> AskedPiece { (1..<n).reduce(box(r, inside)) { one, _ in box(r, [one]) } }
        let turned = effectiveUserInterfaceLayoutDirection == .rightToLeft
        func bar(_ name: String, across: Bool = false, _ r: CGRect, _ thumb: CGRect) -> AskedPiece { AskedPiece(self, .other, name + ", " + String(system: "{0} pages", one: "{0} page", 1), value: String(systemPercent: turned && across ? 100 : 0), r, in: [box(thumb)]) }
        // The bars of what scrolls there are as they were laid out with nothing in it, and keep clear of the corners of what points at something.
        let clear: CGFloat = isBalloon ? 34 : 0
        func part(_ r: CGRect, _ inside: [NSObject], isFirst: Bool) -> AskedPiece {
            let x = turned ? r.minX - (isFirst ? 33 : 24) : r.maxX - 33, high = min(30, r.height / 2), side = isFirst ? 0 : clear, at: CGFloat = isFirst ? -39 : 90, long: CGFloat = isFirst ? 36 : 7
            func up() -> AskedPiece { bar(String(system: "Vertical scroll bar"), CGRect(x: x, y: r.minY + (isFirst || end <= 0 ? min(clear, r.height / 2) : 0), width: 30, height: r.height - min(clear, r.height / 2) * (end <= 0 ? 2 : 1)), CGRect(x: x + 27, y: r.minY + at, width: 3, height: long)) }
            func along() -> AskedPiece { bar(String(system: "Horizontal scroll bar"), across: true, CGRect(x: r.minX + side, y: r.maxY - 3 - high, width: r.width - 2 * side, height: high), CGRect(x: r.minX + at, y: r.maxY - 6, width: long, height: 3)) }
            let line = isFirst && !isBalloon && !isTight ? [box(CGRect(x: r.minX, y: r.maxY - 2, width: r.width, height: 2))] : []
            return AskedPiece(self, .scrollView, r, in: [box(r, inside)] + line + (isFirst && isBalloon ? [along(), up(), up(), along()] : [up(), along(), up(), along()]))
        }
        var high: [NSObject] = [title, words].filter { !$0.isHidden }
        if let r = plates.first {
            let fields = c.textFields ?? [], list = CGRect(x: 0, y: r.minY, width: all.width, height: r.height + 4), low = min(30, list.height / 2)
            let cells = fields.enumerated().map { i, f in
                let at = CGRect(x: r.minX, y: r.minY + 48 * CGFloat(i), width: r.width, height: 48), line = CGRect(x: 30, y: at.maxY - 1, width: wide - 60, height: 1)
                return AskedPiece(self, .cell, at, in: [boxes(3, at, [box(at, [box(at), f])] + (i < fields.count - 1 ? [boxes(2, line)] : []))])
            }
            let bars = { [bar(String(system: "Vertical scroll bar"), CGRect(x: list.maxX - 33, y: list.minY, width: 30, height: list.height), CGRect(x: list.maxX - 6, y: list.minY + 7, width: 3, height: list.height - 10)), bar(String(system: "Horizontal scroll bar"), across: true, CGRect(x: 0, y: list.maxY - 3 - low, width: list.width, height: low), CGRect(x: 3, y: list.maxY - 6, width: list.width - 6, height: 3))] }
            high.append(boxes(2, list, [AskedPiece(self, .collectionView, list, in: cells + bars() + bars())]))
        }
        let answers = CGRect(x: 0, y: end, width: all.width, height: all.height - end)
        let parts = (end > 0 ? [part(CGRect(x: 0, y: 0, width: all.width, height: end), high, isFirst: true)] : []) + [part(answers, [box(answers.insetBy(dx: 16, dy: 16), buttons)], isFirst: false)]
        let screen = CGRect(origin: .zero, size: window?.bounds.size ?? all.size)
        let glass = isBalloon ? [] : [boxes(3, all, [boxes(2, all, [box(screen)]), box(all, [box(screen)])])]
        return AskedPiece(self, isSheet ? .sheet : .alert, c.title, in: [boxes(2, all, [box(all), box(all, parts)])] + glass)
    }
    init(_ c: UIAlertController) {
        self.c = c
        super.init(frame: .zero)
        for l in [title, words] { l.numberOfLines = 0; addSubview(l) }
    }
    required init?(coder: NSCoder) { unready() }
    private func set(_ l: UILabel, _ s: String?, _ f: UIFont, _ i: UIColor, _ a: NSTextAlignment) {
        l.isHidden = (s ?? "").isEmpty
        let p = NSMutableParagraphStyle()
        p.alignment = a
        l.attributedText = NSAttributedString(string: s ?? "", attributes: [.font: f, .foregroundColor: i, .paragraphStyle: p])
    }
    /// Puts all in its place and says how high it is.
    /// Where there is hardly room for its fields, what is over them comes closer.
    func fit(_ most: CGFloat) -> CGFloat {
        let high = fit(less: 0)
        isTight = high > most && c.textFields?.isEmpty == false
        return isTight ? fit(less: min(20, high - most)) : high
    }
    private func fit(less: CGFloat) -> CGFloat {
        let dark = traitCollection.userInterfaceStyle == .dark
        words.vibrance = dark ? 0.302 : 0.4
        let start = effectiveUserInterfaceLayoutDirection == .rightToLeft ? NSTextAlignment.right : .left
        // What has no title says its message in its place.
        let alone = (c.title ?? "").isEmpty, said = !alone && !(c.message ?? "").isEmpty, room = CGSize(width: wide - 60, height: .greatestFiniteMagnitude), px: CGFloat = 3
        func up(_ x: CGFloat) -> CGFloat { (x * px).rounded(.up) / px }
        set(title, alone ? c.message : c.title, .own(.headline, said ? .semibold : .regular), .label, said ? start : .center)
        set(words, said ? c.message : nil, .own(.subheadline), .secondaryLabel, start)
        var y: CGFloat = 65 / px - less * 0.4
        // Alone, and of more than one line, it begins where one reads from too.
        if !said, !title.isHidden, title.sizeThatFits(room).height > title.font.lineHeight * 1.5 { set(title, title.text, .own(.headline, .regular), .label, start) }
        if !title.isHidden { let h = up(title.sizeThatFits(room).height); title.frame = CGRect(x: 30, y: said || isBalloon ? 22 - less * 0.4 : y, width: room.width, height: h); y = title.frame.maxY - (isBalloon && !said ? 2 : 0) }
        if !words.isHidden { y += isBalloon ? 23 / px : 22 / px; words.frame = CGRect(x: 30, y: y, width: room.width, height: up(words.sizeThatFits(room).height)); y = words.frame.maxY + 1 / px }
        // Where the letters of the language need higher lines, the words stand lower in the same room.
        let more = UIFont.room(.headline, size: title.font.pointSize), low = more > 0 && !isBalloon ? (more + 2) / 3 : 0
        if low > 0 { title.frame.origin.y += low + (said ? 1 / px : 0); words.frame.origin.y += low }
        plates = []
        let fields = c.textFields ?? []
        // Over the answers of a question that says nothing there is nothing, not even room.
        if title.isHidden, words.isHidden, isBalloon || fields.isEmpty { y = -4 }
        if !fields.isEmpty { y = (y + 16 - less * 0.6).rounded() }
        if !fields.isEmpty { plates = [CGRect(x: 15, y: y, width: wide - 30, height: 48 * CGFloat(fields.count))] }
        for f in fields {
            if f.superview !== self { addSubview(f) }
            f.borderStyle = .none
            f.vibrance = dark ? 0.204 : 0.167
            if f.font == nil { f.font = .systemFont(ofSize: 17) }
            f.frame = CGRect(x: 30, y: y + 7, width: wide - 60, height: 35)
            y += 48
        }
        y += 4 + 16
        // The one that takes nothing back comes first, or last where they are under one another.
        var all = c.actions.filter { !isBalloon || $0.style != .cancel }
        let cancel = all.filter { $0.style == .cancel }, half = (wide - 40) / 2, font = Answer.font
        all.removeAll { $0.style == .cancel }
        let two = !isBalloon && all.count + cancel.count == 2 && (all + cancel).allSatisfy { NSAttributedString(string: $0.title ?? "", attributes: [.font: font]).lines(font: font).size.width <= half - 24 }
        all = two ? cancel + all : all + cancel
        if buttons.map(\.own) != all { buttons.forEach { $0.removeFromSuperview() }; buttons = all.map { a in Answer(a, first: a === c.preferredAction) { [weak c] in c?.answer(a) } }; buttons.forEach(addSubview) }
        for (i, b) in buttons.enumerated() {
            b.isEnabled = b.own.isEnabled
            b.frame = two ? mirrored(CGRect(x: 16 + CGFloat(i) * (half + 8), y: y, width: half, height: 48)) : CGRect(x: 16, y: y + CGFloat(i) * 56, width: wide - 32, height: 48)
        }
        return (buttons.last?.frame.maxY ?? y - 16) + 16
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let dark = traitCollection.userInterfaceStyle == .dark
        for r in plates {
            list.backdrop(Looks.sunk(dark: dark), in: .rounded(r, 24))
            // A line between one field and the next.
            for y in stride(from: r.minY + 47, to: r.maxY - 2, by: 48) { list.backdrop(Looks.sunk(dark: dark, share: 2), in: .rect(CGRect(x: 30, y: y, width: wide - 60, height: 1))) }
        }
    }
}
/// A button of a question.
private final class Answer: UIControl {
    static let font = UIFont.own(.body, .medium)
    /// The one that the app would have chosen has the tint.
    private let first: Bool
    let own: UIAlertAction
    init(_ a: UIAlertAction, first: Bool, _ f: @escaping () -> Void) { (own, self.first) = (a, first); super.init(frame: .zero); addAction(UIAction { _ in f() }, for: .touchUpInside) }
    required init?(coder: NSCoder) { unready() }
    override var isHighlighted: Bool {
        didSet {
            guard isHighlighted != oldValue else { return }
            setNeedsDisplay()
            nearest(Stage.self)?.touched(isHighlighted ? self.at : nil)
        }
    }
    /// Where the finger came down, in the window.
    private var at = CGPoint.zero
    override func touchesBegan(_ t: Set<UITouch>, with event: UIEvent?) { if let one = t.first { at = one.location(in: nil) }; super.touchesBegan(t, with: event) }
    override var isEnabled: Bool { didSet { setNeedsDisplay() } }
    override var standsFor: NSObject? { own }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (own.title, nil, isEnabled ? .button : [.button, .notEnabled]) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let first = first && isEnabled
        if first { list.fill(Looks.capsule(bounds), .color(Looks.ink(tintColor, traitCollection))) }
        else { list.backdrop(Looks.sunk(dark: traitCollection.userInterfaceStyle == .dark, share: isHighlighted ? traitCollection.userInterfaceStyle == .dark ? 0.7 : 0.4 : 1), in: Looks.capsule(bounds)) }
        let dark = traitCollection.userInterfaceStyle == .dark, red = CGColor(red: dark ? 1 : 235.0 / 255, green: dark ? 103.0 / 255 : 42.0 / 255, blue: dark ? 106.0 / 255 : 45.0 / 255, alpha: 1)
        let font = first ? UIFont.own(.headline, .semibold) : Self.font, ink = first ? CGColor(gray: 1, alpha: 1) : isEnabled && own.style == .destructive ? red : Looks.ink(isEnabled ? .label : .tertiaryLabel, traitCollection)
        let s = NSAttributedString(string: own.title ?? "", attributes: [.font: font]), l = s.lines(width: bounds.width - 24, atMost: 1, font: font)
        s.write(l, at: CGPoint(x: (bounds.width - l.size.width) / 2, y: 14), font: font, color: ink, into: list)
    }
}
extension Looks {
    /// A button or a field in a piece of glass: a little darker than it, or lighter in the dark.
    static func sunk(dark: Bool, share: CGFloat = 1) -> [ListFilter] {
        let k: CGFloat = 1 - (dark ? 0.011 : 0.019) * share, b: CGFloat = (dark ? 0.114 : -0.1035) * share
        return [.colors([k, 0, 0, 0, b, 0, k, 0, 0, b, 0, 0, k, 0, b, 0, 0, 0, 1, 0])]
    }
}
