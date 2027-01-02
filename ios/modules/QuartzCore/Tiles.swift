import CoreGraphics
import Foundation

/// Drawn in parts, each when it is first to be seen, away from the main thread, and as sharp as it is then shown. Measured: a part has `tileSize` px, those
/// that are out of sight aren't asked for, and what is already there at the sharpest or the coarsest level serves for all beyond it.
@MainActor @preconcurrency open class CATiledLayer: CALayer, @unchecked Sendable {
    /// How long a part takes to come
    open class func fadeDuration() -> CFTimeInterval { 0.25 }
    /// How many levels there are, each half as sharp as the one before, and how many of them are sharper than the screen
    open var levelsOfDetail = 1 { didSet { if levelsOfDetail != oldValue { setNeedsDisplay() } } }
    open var levelsOfDetailBias = 0 { didSet { if levelsOfDetailBias != oldValue { setNeedsDisplay() } } }
    open var tileSize = CGSize(width: 256, height: 256) { didSet { if tileSize != oldValue { setNeedsDisplay() } } }

    private struct Tile: Hashable { let level, x, y: Int }
    private struct Drawn { let list: DisplayList, since: CFTimeInterval; var px: CGImage? }
    private var all: [Tile: Drawn] = [:], asked: Set<Tile> = []
    /// Those asked for before all was to be drawn anew count for nothing.
    private var turn = 0
    private nonisolated static let away = DispatchQueue(label: "com.apple.tiledlayer")

    private func sharp(_ level: Int) -> CGFloat { contentsScale * (level < 0 ? 1 / CGFloat(1 << -level) : CGFloat(1 << level)) }
    private func room(_ t: Tile) -> CGRect {
        let k = sharp(t.level), s = CGSize(width: max(1, tileSize.width) / k, height: max(1, tileSize.height) / k)
        return CGRect(x: bounds.minX + CGFloat(t.x) * s.width, y: bounds.minY + CGFloat(t.y) * s.height, width: s.width, height: s.height).intersection(bounds)
    }
    /// What of it can be seen, and how many times as large as it is
    private var seen: (CGRect, CGFloat) {
        let over = Array(sequence(first: superlayer) { $0?.superlayer }.prefix { $0 != nil }.compactMap { $0 })
        var r = bounds
        for l in over where l.masksToBounds || l.superlayer == nil { r = r.intersection(convert(l.bounds, from: l)) }
        guard let root = over.last else { return (bounds, 1) }
        let a = convert(CGPoint.zero, to: root), b = convert(CGPoint(x: 1, y: 0), to: root)
        return (r, hypot(b.x - a.x, b.y - a.y))
    }
    /// The coarsest of the levels that is as sharp as what is seen
    private func level(_ zoom: CGFloat) -> Int {
        let most = levelsOfDetailBias, least = most - max(1, levelsOfDetail) + 1, wish = zoom > 0 ? Int((log2(zoom) - 0.001).rounded(.up)) : least
        return min(most, max(least, wish))
    }
    open override func display() { turn += 1; (all, asked) = ([:], []); Self.ever.add(self); Self.hears(); looks() }
    /// What comes into sight is asked for with each layout, and not only when a picture is made.
    private nonisolated(unsafe) static let ever = NSHashTable<CATiledLayer>.weakObjects()
    private static func hears() {
        let me = ObjectIdentifier(CATiledLayer.self)
        if Frame.each[me] == nil { Frame.each[me] = { Frame.end { let some = ever.allObjects; if some.isEmpty { Frame.each[me] = nil }; for l in some where l.isShown && l.isOut { l.looks() } } } }
    }
    /// The parts of it that are seen, asked for where they aren't there, and the level that is right for them
    @discardableResult private func looks() -> (r: CGRect, zoom: CGFloat, level: Int, here: [Tile]) {
        let (r, zoom) = seen, l = level(zoom), k = sharp(l), w = tileSize.width / k, h = tileSize.height / k
        guard !r.isEmpty, w > 0, h > 0 else { return (.zero, zoom, l, []) }
        func span(_ from: CGFloat, _ to: CGFloat, _ one: CGFloat) -> Range<Int> { let a = Int((from / one).rounded(.down)); return a..<max(a, Int((to / one).rounded(.up))) }
        let here = span(r.minY - bounds.minY, r.maxY - bounds.minY, h).flatMap { y in span(r.minX - bounds.minX, r.maxX - bounds.minX, w).map { Tile(level: l, x: $0, y: y) } }
        for t in here where all[t] == nil && !asked.contains(t) { asks(t) }
        return (r, zoom, l, here)
    }
    /// Only the parts that it touches are drawn anew.
    open override func setNeedsDisplay(_ r: CGRect) {
        let gone = { (t: Tile) in self.room(t).intersects(r) }
        all = all.filter { !gone($0.key) }
        asked = asked.filter { !gone($0) }
        Frame.ask()
    }
    open override func draw(in ctx: CGContext) { delegate?.draw(self, in: ctx) }

    private func asks(_ t: Tile) {
        asked.insert(t)
        // One that is opaque and has no ground begins black, as any other.
        let r = room(t), k = sharp(t.level), now = turn, up = contentsAreFlipped(), high = bounds.height, black = isOpaque && backgroundColor == nil
        nonisolated(unsafe) let me = self
        Self.away.async {
            let ctx = CGContext(marksIn: CGSize(width: (r.width * k).rounded(.up), height: (r.height * k).rounded(.up)))
            ctx.scaleBy(x: k, y: k)
            if !up { ctx.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: high)) }
            ctx.base = ctx.pen.transform
            ctx.translateBy(x: -r.minX, y: -r.minY)
            me.draw(in: ctx)
            let list = DisplayList(), apart = ctx.mixes
            if black { list.fill(.rect(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height)), .color(CGColor(gray: 0, alpha: 1))) }
            if apart { list.layer(bounds: CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height)) }
            ctx.write(into: list)
            if apart { list.restore() }
            nonisolated(unsafe) let made = list
            DispatchQueue.main.async {
                guard me.turn == now, me.asked.remove(t) != nil else { return }
                me.all[t] = Drawn(list: made, since: Frame.time)
                Frame.ask()
            }
        }
    }
    open override func paint(into list: DisplayList, scale: CGFloat) {
        let (r, zoom, l, here) = looks()
        let fade = type(of: self).fadeDuration(), now = Frame.time
        func part(_ t: Tile) -> CGFloat { guard let d = all[t] else { return 0 }; return fade > 0 ? min(1, CGFloat((now - d.since) / fade)) : 1 }
        // What is there at other levels is seen until those of this one have come, and is then let go, as is what is far away.
        if here.allSatisfy({ part($0) == 1 }) { let near = r.insetBy(dx: -r.width, dy: -r.height); all = all.filter { $0.key.level == l && room($0.key).intersects(near) } }
        else { for t in all.keys.filter({ $0.level != l && room($0).intersects(r) }).sorted(by: { ($0.level, $0.y, $0.x) < ($1.level, $1.y, $1.x) }) { write(t, 1, into: list, zoom: zoom * scale) } }
        for t in here { let p = part(t); if p > 0 { write(t, p, into: list, zoom: zoom * scale) }; if p < 1, all[t] != nil { Frame.moves = true } }
        MainActor.assumeIsolated { delegate?.paint(self, into: list, scale: scale) }
    }
    private func write(_ t: Tile, _ opacity: CGFloat, into list: DisplayList, zoom: CGFloat) {
        guard var d = all[t] else { return }
        let r = room(t), k = sharp(t.level)
        list.save()
        list.clip(.rect(r))
        if opacity < 1 { list.layer(opacity: opacity) }
        if k >= zoom - 0.01 { list.transform(CGAffineTransform(a: 1 / k, b: 0, c: 0, d: 1 / k, tx: r.minX, ty: r.minY)); list.append(d.list) } else {
            // Shown larger than it was drawn, it isn't sharp.
            if d.px == nil { d.px = d.list.image(width: max(1, Int((r.width * k).rounded(.up))), height: max(1, Int((r.height * k).rounded(.up))), scale: 1); all[t] = d }
            if let px = d.px { list.image(px, to: r) }
        }
        if opacity < 1 { list.restore() }
        list.restore()
    }
}
