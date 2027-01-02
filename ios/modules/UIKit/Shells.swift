import CoreGraphics
import Foundation

// What another process finds around the things of an app, as a test does: Apple's has a good many views there that nobody sees or hears. They
// are made only when somebody asks, and each is as Apple's simulator tells of it.

extension Thing {
    static func deep(_ f: () -> Thing) -> Thing {
        Asked.isDeep = true
        defer { Asked.isDeep = false }
        return f()
    }
    /// As another process finds it: between a window and what fills it there are two views.
    func deepened() -> Thing {
        for w in kids where w.kind == .window {
            guard let fills = (w.who as? UIWindow)?.rootViewController?.viewIfLoaded else { continue }
            // Something of a row of tabs is beside all else.
            let hasTabs = w.find(.tabBar), isTabs = (w.who as? UIWindow)?.rootViewController is UITabBarController, stages = (w.who as? UIWindow)?.subviews.compactMap { $0 as? Stage } ?? []
            let dims = stages.first?.dims.map { Thing.of($0, true) } ?? []
            // So is something for the fingers beside a balloon, and beside the menu of a selection.
            let isRow = (w.who as? UIWindow)?.subviews.contains { ($0 as? MenuStage)?.isWhole == false } == true
            defer { if hasTabs || isRow || Asked.seesBelow && stages.contains(where: \.isArrowed) { let o = Thing(fills); o.frame = w.frame; w.kids.insert(o, at: 0) } }
            w.kids = w.kids.map { k in
                // What covers all of it is in one view.
                if k.kind == .other, ((k.who as? UIView)?.next as? UIViewController)?.hidesAll == true { let o = Thing(fills); (o.frame, o.kids) = (w.frame, [k]); return o }
                guard k.who === fills else { return k }
                return (0..<(isTabs ? 3 : 2)).reduce(k) { t, n in let o = Thing(fills); (o.frame, o.kids) = (w.frame, (n == 0 ? dims + k.before : []) + [t]); return o }
            }
        }
        return self
    }
    /// What a selection is taken by at either end is in a text that somebody writes in, at its beginning as long as nothing is selected.
    static func grips(_ v: UITextView) -> Thing {
        func one(_ r: CGRect, _ name: String = "", _ inside: [Thing] = []) -> Thing { let o = Thing(v); (o.frame, o.identifier, o.kids) = (r, name, inside); return o }
        let p = v.convert(CGPoint.zero, to: nil), none = CGRect(origin: p, size: .zero)
        return one(none, "_UITextSelectionRangeAdjustmentContainerView", (0..<2).map { _ in
            one(none, "com.apple.text.grabber.leading", [one(CGRect(x: p.x - 7.25, y: p.y - 13.5, width: 16.5, height: 16.5)), one(CGRect(x: p.x, y: p.y, width: 2, height: 0))])
        })
    }
    private func find(_ k: Kind) -> Bool { kind == k || kids.contains { $0.find(k) } }
}
/// The views that the system's own glass and rows are made of. `Box` makes one, of its place and what is in it.
@_spi(Modules) public enum Shells {
    /// The first menu, balloon, keyboard or thing that is dragged, but not the row of a selection, brings a window of its own, which then stays, with nothing in it.
    @MainActor static var hasEffects = false
    /// That window. While there are keys it has the room that they take, and what the app has over them.
    @MainActor static func effects(_ whole: CGRect) -> Thing {
        func box(_ r: CGRect, _ all: [Thing] = [], _ name: String = "") -> Thing { let t = Thing(UIApplication.shared); (t.frame, t.kids, t.identifier) = (r, all, name); return t }
        var all = [box(whole)]
        if Keyboard.window?.isHidden == false, let r = Keyboard.place {
            let over = Keyboard.over.map { Thing.of($0, true) } ?? [], high = Keyboard.over?.frame.height ?? 0, top = CGRect(x: r.minX, y: r.minY, width: r.width, height: high)
            all.append(box(r, (Keyboard.over == nil ? [] : [box(top, over)]) + [box(CGRect(x: r.minX, y: r.minY + high, width: r.width, height: r.height - high), [], "inputView")]))
        }
        let w = box(whole, [box(whole, all)])
        w.kind = .window
        return w
    }
    public typealias Box = (CGRect, [NSObject]) -> NSObject
    /// So many in one another
    public static func deep(_ n: Int, _ r: CGRect, _ inside: [NSObject] = [], _ box: Box) -> NSObject { (1..<n).reduce(box(r, inside)) { one, _ in box(r, [one]) } }
    /// A piece of glass
    public static func glass(_ r: CGRect, _ box: Box) -> NSObject { deep(3, r, [deep(3, r, box), deep(2, r, box)], box) }
    /// The buttons of a row of tabs on their glass, with the drop that lies under the one
    /// that shows, if it is one of them. `says`: one of them has a badge; these lie in a view of their own.
    public static func tabs(_ ones: [NSObject], _ places: [CGRect], on: Int?, says: Bool = false, _ box: Box) -> [NSObject] {
        guard let first = places.first else { return ones }
        // A small one shows the tab that is on, and no drop.
        if places.count == 1, first.width == first.height { return [box(first, [box(first, ones), box(first, [])])] }
        let r = places.reduce(first) { $0.union($1) }.insetBy(dx: -4, dy: -4)
        var all = (on.map { [box(CGRect(origin: r.origin, size: places[$0].size), [])] } ?? []) + [box(r, ones), box(r, [])] + (says ? [glass(r, box)] : [])
        if let on { let d = places[on]; all.append(deep(2, d, [box(d, []), box(d, [box(d, [deep(2, d, box), box(d, [])]), box(d, [])])], box)) }
        return [box(r, all)]
    }
    private static func deep(_ n: Int, _ r: CGRect, _ box: Box) -> NSObject { deep(n, r, [], box) }
    /// A row of tabs over the whole screen, and its glass: one more with what an app has over the row, which makes it 56 points higher. A small row
    /// lies 7 points lower, with glass of the same height.
    public static func row(_ bar: [NSObject], _ r: CGRect, _ whole: CGRect, over: Bool = false, isSmall: Bool = false, high: CGFloat? = nil, _ box: Box) -> NSObject {
        let more: CGFloat = over ? 56 : 0, up = high == nil ? more : 0, down: CGFloat = isSmall ? 7 : 0, r = CGRect(x: r.minX, y: r.minY - up + down, width: r.width, height: r.height + up - down)
        var full = r
        full.size.height = (high.map { $0 + more } ?? full.height) + down
        let glass = deep(2, r, [deep(2, r, [box(full, [])], box), box(r, [box(full, [])])], box)
        return box(whole, [box(r, [box(whole, bar), box(r, over ? [glass, glass] : [glass])])])
    }
}
extension UIScrollView {
    /// What fades out under the bars at its ends, and under the hour: each of them, and those that something goes on under now. They go on
    /// 40 points past the bar.
    @_spi(Modules) public var fades: (all: [CGRect], seen: [CGRect]) {
        var i = roomUnderBars
        let r = CGRect(origin: .zero, size: bounds.size), safe = window?.safeAreaInsets ?? .zero, place = convert(bounds, to: nil)
        // Under a bar that has nothing in its row, but a large title under it, or none at all, only what is over that row fades.
        if isBarFree { i.top = max(safe.top, i.top - highOfFree) }
        // One that doesn't go up and down lies under the hour as it is.
        i.top = isAcross ? safe.top - place.minY : max(i.top, safe.top - place.minY)
        // What floats there of an app's own is as a bar.
        if let v = floating { (i.top, i.bottom) = (max(i.top, v.top), max(i.bottom, v.bottom)) }
        var all: [CGRect] = [], seen: [CGRect] = []
        if i.top > 0.5 {
            let f = CGRect(x: 0, y: 0, width: r.width, height: i.top + 40)
            all.append(f)
            if fading(at: .top) ?? (isAcross || contentTop < i.top - 0.5) { seen.append(f) }
        }
        // Keys have no such thing: what is over them fades as far as into them.
        let keys = max(0, place.maxY - Keyboard.top(in: window)), low = i.bottom - max(keys, safe.bottom)
        if low > 0.5 {
            // A row of tabs and a bar of buttons keep ten points more, but not where nothing is to fade.
            let more: CGFloat = isOverRow && fading(at: .bottom) != false ? 10 : 0, f = CGRect(x: 0, y: r.height - i.bottom - more - 40, width: r.width, height: keys > 0 ? low + more + 80 : i.bottom + more + 40)
            all.append(f)
            if fading(at: .bottom) ?? (isAcross || contentSize.height - contentOffset.y > r.height - i.bottom + 0.5) { seen.append(f) }
        } else if keys > 0, isOverTabs, let window {
            // Of tabs that are under the keys it is what would be over them, from the keys' side: it begins where that of the keys ends.
            let from = Keyboard.top(in: window) + 40 - place.minY, to = window.bounds.height - safe.bottom - BarSize.tabs - 50 - place.minY
            if to > from { let f = CGRect(x: 0, y: from, width: r.width, height: to - from); all.append(f); seen.append(f) }
        }
        return (all, seen)
    }
    /// The two views that they are in
    var fading: [NSObject] {
        let f = fades
        func put(_ all: [CGRect]) -> NSObject { AskedPiece(self, .other, bounds, in: all.map { AskedPiece(self, .other, $0.offsetBy(dx: bounds.minX, dy: bounds.minY), in: []) }) }
        return f.all.isEmpty ? [] : [put(f.all), put(f.seen)]
    }
}
extension Thing {
    /// What fades out is among what scrolls as if it lay there, and around what is in the same place.
    func fades(_ s: UIScrollView) {
        let two = s.fading.flatMap { Thing.of($0, true) }
        guard let first = two.first else { return }
        let from = kids.firstIndex { !Thing.goes($0, before: first, line: 8) } ?? kids.count
        let to = kids[from...].firstIndex { Thing.goes(first, before: $0, line: 8) } ?? kids.count
        kids.insert(contentsOf: two.dropFirst(), at: to)
        kids.insert(first, at: from)
    }
}
