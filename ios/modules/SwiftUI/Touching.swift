@_spi(Modules) import UIKit

// Fingers on views of SwiftUI: which box is under one, the gestures of it and of those around it, and which of them wins.

/// Where a finger is, for the gestures that follow it.
@MainActor struct Point {
    enum Phase { case down, moved, up, cancelled, waited }
    let phase: Phase, at: CGPoint, start: CGPoint, time: Date, began: Date, speed: CGSize, box: Box
    /// A place on the box's canvas, as one of these spaces has it.
    func place(_ p: CGPoint, _ s: CoordinateSpace) -> CGPoint {
        let own = box.frame, there = box.frame(in: s), p = s == .global ? p : box.brought(p)
        return s == .local ? CGPoint(x: p.x - own.minX, y: p.y - own.minY) : CGPoint(x: p.x - own.minX + there.minX, y: p.y - own.minY + there.minY)
    }
}
enum Feeling<V> { case waiting, changed(V), ended(V), failed }

/// A gesture that is being made, or may be.
@MainActor class Feel<V> {
    /// How long it still has to hear nothing, to know.
    var wants: TimeInterval? { nil }
    /// Whether a change says that it is this one. A long press tells that a finger is down, and may still be a tap.
    var sure: Bool { true }
    /// Whether it is a drag that has a finger which moved so far: what is under it doesn't scroll then.
    func drags(_ far: CGFloat) -> Bool { false }
    func follow(_ p: Point) -> Feeling<V> { .failed }
    func stop() {}
}
/// A gesture that the module knows how to follow.
@MainActor protocol Felt { associatedtype Value; func feel() -> Feel<Value> }
extension Felt { fileprivate func anyFeel() -> Any { feel() } }
extension Gesture {
    func felt() -> Feel<Value> {
        if let own = self as? any Felt { return own.anyFeel() as! Feel<Value> }
        if Body.self == Never.self { unready("the gesture \(Self.self)") }
        return body.felt() as Any as? Feel<Value> ?? unready("the gesture \(Self.self)")
    }
}
@MainActor private final class Following<V>: Feel<V> {
    let f: (Point) -> Feeling<V>, time: () -> TimeInterval?, end: () -> Void, certain: () -> Bool, pulls: (CGFloat) -> Bool
    init(wants: @escaping () -> TimeInterval? = { nil }, sure: @escaping () -> Bool = { true }, drags: @escaping (CGFloat) -> Bool = { _ in false }, end: @escaping () -> Void = {}, _ f: @escaping (Point) -> Feeling<V>) { (self.f, time, self.end, pulls, certain) = (f, wants, end, drags, sure) }
    override var sure: Bool { certain() }
    override func drags(_ far: CGFloat) -> Bool { pulls(far) }
    override var wants: TimeInterval? { time() }
    override func follow(_ p: Point) -> Feeling<V> { f(p) }
    override func stop() { end() }
}
@MainActor private func far(_ p: Point) -> CGFloat { hypot(p.at.x - p.start.x, p.at.y - p.start.y) }
@MainActor private func taps<V>(_ count: Int, _ value: @escaping (Point) -> V) -> Feel<V> {
    var left = count
    return Following(wants: { left < count ? 0.35 : nil }) { p in
        switch p.phase {
        case .moved: return far(p) > 44 ? .failed : .waiting
        case .up: left -= 1; return left == 0 ? .ended(value(p)) : .waiting
        case .cancelled, .waited: return .failed
        case .down: return .waiting
        }
    }
}
extension TapGesture: Felt { func feel() -> Feel<Void> { taps(count) { _ in } } }
extension SpatialTapGesture: Felt { func feel() -> Feel<Value> { let s = space.coordinateSpace; return taps(count) { Value(location: $0.place($0.at, s)) } } }
extension LongPressGesture: Felt {
    func feel() -> Feel<Bool> {
        let (least, most) = (minimumDuration, maximumDistance)
        var said = false
        return Following(wants: { least }, sure: { false }) { p in
            if far(p) > most || p.phase == .cancelled { return .failed }
            if p.time.timeIntervalSince(p.began) >= least - 0.001 || p.phase == .waited { return .ended(true) }
            if p.phase == .up { return .failed }
            if said { return .waiting }
            said = true
            return .changed(true)
        }
    }
}
extension DragGesture: Felt {
    func feel() -> Feel<Value> {
        let (least, s) = (minimumDistance, space.coordinateSpace)
        var on = false
        return Following(drags: { on || $0 >= least }) { p in
            let v = Value(time: p.time, location: p.place(p.at, s), startLocation: p.place(p.start, s), velocity: p.speed)
            switch p.phase {
            case .cancelled: return .failed
            case .up: return on ? .ended(v) : .failed
            case .waited: return .waiting
            case .down, .moved: if on || far(p) >= least { on = true; return .changed(v) }; return .waiting
            }
        }
    }
}
/// Two fingers: a test has one so far, and with one they never begin.
extension MagnifyGesture: Felt { func feel() -> Feel<Value> { Following { $0.phase == .up || $0.phase == .cancelled ? .failed : .waiting } } }
extension MagnificationGesture: Felt { func feel() -> Feel<CGFloat> { Following { $0.phase == .up || $0.phase == .cancelled ? .failed : .waiting } } }
extension RotateGesture: Felt { func feel() -> Feel<Value> { Following { $0.phase == .up || $0.phase == .cancelled ? .failed : .waiting } } }
extension Heard: Felt {
    func feel() -> Feel<Value> {
        let inner = own.felt(), name = name, call = call
        return Following(wants: { inner.wants }, sure: { inner.sure }, drags: { inner.drags($0) }, end: { inner.stop() }) { p in
            let f = inner.follow(p)
            if name == "onChanged", case .changed(let v) = f { (call as! (G.Value) -> Void)(v) }
            if name == "onChanged", case .ended(let v) = f, v is Bool == false, G.Value.self != Void.self, p.phase == .down { (call as! (G.Value) -> Void)(v) }
            if name == "onEnded", case .ended(let v) = f { (call as! (G.Value) -> Void)(v) }
            return f
        }
    }
}
extension MappedGesture: Felt {
    func feel() -> Feel<Value> { let inner = own.felt(), map = map; return Following(wants: { inner.wants }, sure: { inner.sure }, drags: { inner.drags($0) }, end: { inner.stop() }) { p in switch inner.follow(p) { case .waiting: .waiting; case .failed: .failed; case .changed(let v): .changed(map(v)); case .ended(let v): .ended(map(v)) } } }
}
extension GestureStateGesture: Felt {
    func feel() -> Feel<Value> {
        let inner = own.felt(), cell = state.own, usual = state.first, change = change
        func back() { cell.value = usual }
        return Following(wants: { inner.wants }, sure: { inner.sure }, drags: { inner.drags($0) }, end: { inner.stop(); back() }) { p in
            let f = inner.follow(p)
            switch f {
            case .changed(let v): var now = cell.quiet, t = Transaction(); change(v, &now, &t); cell.value = now
            case .ended, .failed: back()
            case .waiting: break
            }
            return f
        }
    }
}
extension SimultaneousGesture: Felt {
    func feel() -> Feel<Value> {
        let a = first.felt(), b = second.felt()
        var x: A.Value?, y: B.Value?, doneA = false, doneB = false, any = false, sure = false
        return Following(wants: { [a.wants, b.wants].compactMap { $0 }.min() }, sure: { sure || any }, drags: { a.drags($0) || b.drags($0) }, end: { a.stop(); b.stop() }) { p in
            var told = false
            if !doneA { switch a.follow(p) { case .waiting: break; case .failed: doneA = true; case .changed(let v): x = v; told = true; sure = sure || a.sure; case .ended(let v): x = v; told = true; doneA = true; any = true } }
            if !doneB { switch b.follow(p) { case .waiting: break; case .failed: doneB = true; case .changed(let v): y = v; told = true; sure = sure || b.sure; case .ended(let v): y = v; told = true; doneB = true; any = true } }
            if doneA, doneB { return any ? .ended(Value(first: x, second: y)) : .failed }
            return told ? .changed(Value(first: x, second: y)) : .waiting
        }
    }
}
extension SequenceGesture: Felt {
    func feel() -> Feel<Value> {
        let a = first.felt(), b = second.felt()
        var x: A.Value?
        return Following(wants: { x == nil ? a.wants : b.wants }, sure: { x != nil || a.sure }, drags: { x == nil ? a.drags($0) : b.drags($0) }, end: { a.stop(); b.stop() }) { p in
            guard let x else {
                switch a.follow(p) {
                case .waiting: return .waiting
                case .failed: return .failed
                case .changed(let v): return .changed(.first(v))
                case .ended(let v): x = v; return p.phase == .up ? .waiting : .changed(.second(v, nil))
                }
            }
            switch b.follow(p) { case .waiting: return .changed(.second(x, nil)); case .failed: return .failed; case .changed(let v): return .changed(.second(x, v)); case .ended(let v): return .ended(.second(x, v)) }
        }
    }
}
extension ExclusiveGesture: Felt {
    func feel() -> Feel<Value> {
        let a = first.felt(), b = second.felt()
        var gone = false, chosen = false, kept: Feeling<B.Value>?
        return Following(wants: { gone ? b.wants : a.wants ?? b.wants }, sure: { gone ? b.sure : a.sure }, drags: { a.drags($0) || b.drags($0) }, end: { a.stop(); b.stop() }) { p in
            if !gone {
                switch a.follow(p) { case .changed(let v): chosen = true; return .changed(.first(v)); case .ended(let v): return .ended(.first(v)); case .failed: gone = true; if chosen { return .failed }; case .waiting: break }
            }
            let f = kept ?? b.follow(p)
            // The second waits for as long as the first may still be.
            if !gone { if case .ended = f { kept = f }; return .waiting }
            switch f { case .waiting: return .waiting; case .failed: return .failed; case .changed(let v): return .changed(.second(v)); case .ended(let v): return .ended(.second(v)) }
        }
    }
}
extension AnyGesture: Felt { func feel() -> Feel<Value> { (own as! any Gesture).anyFelt() as! Feel<Value> } }
extension Gesture { fileprivate func anyFelt() -> Any { felt() } }

// MARK: Which box, and who wins

extension Box {
    /// The box in front at a point, if anything there can be touched. A view of UIKit's that won't have it leaves it to what is under.
    func hit(_ p: CGPoint, _ e: UIEvent? = nil) -> Box? {
        guard env.isEnabled || !(self is PressBox) else { return nil }
        var p = p
        if let a = self as? Around { guard let q = a.inner(p) else { return nil }; p = q }
        if let m = self as? Marked {
            if m.name == "allowsHitTesting", m.values[0] as? Bool == false { return nil }
            if m.name == "hidden" || m.name == "opacity" && (m.values[0] as? Double ?? 1) < 0.01 { return nil }
            // A colour, a material or a line that is laid over or under a view is touched like the view itself.
            if m.name == "overlay" || m.name == "border", m.paints(p) { return m }
            if m.name == "background" { return m.own.hit(p, e) ?? (m.paints(p) ? m : nil) }
            // What is touched is the shape, whatever is drawn; a shape for another end, as the menu's preview, changes nothing here.
            if m.name == "contentShape", (m.values[0] as? ContentShapeKinds)?.contains(.interaction) != false {
                guard let s = m.values.lazy.compactMap({ $0 as? any Shape }).first, s.lies(in: frame, env.layoutDirection).contains(p, eoFill: m.values.last as? Bool == true) else { return nil }
                return m.own.hit(p, e) ?? self
            }
        }
        if let s = self as? ScrollNode.ScrollBox { return s.frame.contains(p) || (s.node as? ScrollNode)?.scroll?.frame.contains(p) == true ? s : nil }
        // A button in a bar is all of its room.
        if let s = self as? ScreenBox, let c = s.cell(at: p) { return c.hit(CGPoint(x: c.frame.midX, y: c.frame.midY), e) }
        switch self {
        // A mask is only looked through. Neither it nor what cuts a view takes away from where that can be touched.
        case let m as Layered where (m.node as? any Told)?.toldName == "mask": return m.own.hit(p, e)
        case is TextBox, is PictureBox, is InkBox: return frame.contains(p) ? self : nil
        case let h as HostedBox: return h.view.hitTest(canvas.map { h.view.convert(p, from: $0.view) } ?? p, with: e) != nil ? self : nil
        case let f as Filling: return f.covers(p) && !f.clear ? self : nil
        default: break
        }
        for one in inside.enumerated().sorted(by: { ($0.element.depth, $0.offset) > ($1.element.depth, $1.offset) }) { if one.element.canvas === canvas, !hides(one.element), let h = one.element.hit(p, e) { return h } }
        return nil
    }
    /// The view that gets a finger there: one of UIKit's, a scroll view's, or the one that all this is in.
    func under(_ p: CGPoint, _ v: UIView, _ e: UIEvent?) -> UIView? {
        let b = hit(p, e), p = b?.brought(p) ?? p
        if let h = b as? HostedBox { return h.view.hitTest(h.view.convert(p, from: v), with: e) ?? v }
        if let s = (b as? ScrollNode.ScrollBox)?.node as? ScrollNode, let inner = s.scroll { return inner.hitTest(inner.convert(p, from: v), with: e) ?? v }
        return v
    }
    /// A point of the canvas as this box has it, which may be in something that is turned or made larger.
    func brought(_ p: CGPoint) -> CGPoint {
        var all: [Around] = []
        for b in sequence(first: self, next: \.over) { if b.canvas !== canvas { break }; if b !== self, let m = b as? Around { all.append(m) } }
        return all.reversed().reduce(p) { $1.inner($0) ?? $0 }
    }
}
extension Filling {
    fileprivate var clear: Bool { ((node as? any Leafy)?.leaf as? any Painted)?.wash.map(isClear) ?? false }
}
extension Marked {
    /// Whether the colour or the line that it lays over or under a view is there.
    fileprivate func paints(_ p: CGPoint) -> Bool {
        guard let wash = values[0] as? any ShapeStyle, !isClear(wash) else { return false }
        if name == "border" { let w = values[1] as! CGFloat; return frame.contains(p) && !frame.insetBy(dx: w, dy: w).contains(p) }
        if values.count > 1, let s = values[1] as? any Shape { return s.lies(in: frame, env.layoutDirection).contains(p, eoFill: (values[2] as? FillStyle)?.isEOFilled == true) }
        return (values.count > 1 && values[1] is Edge.Set ? reachWide : frame).contains(p)
    }
}
extension Box {
    /// What is all clear isn't there for a finger.
    fileprivate func isClear(_ wash: any ShapeStyle) -> Bool {
        switch env.dye(wash).own {
        case .material: return false
        case .color(let c): return c.alpha == 0
        case .room(let f):
            switch f(frame) { case .color(let c): return c.alpha == 0; case .linear(let s, _, _, _, _, _), .radial(let s, _, _, _, _, _, _, _), .angular(let s, _, _, _): return s.allSatisfy { $0.color.alpha == 0 }; case .tiles: return false }
        }
    }
}

/// One of those that would have a finger.
@MainActor private final class Rival {
    let box: Box, alone: Bool, press: (any Pressed)?
    /// One of the buttons that a row of a list is: those of one row hear a finger together.
    var row = false
    var feel: ((Point) -> State), stop: () -> Void, wants: () -> TimeInterval?, drags: (CGFloat) -> Bool = { _ in false }
    enum State { case waiting, on, done, failed }
    var state = State.waiting
    init<G: Gesture>(_ g: G, _ b: Box, alone: Bool) {
        let f = g.felt()
        (box, self.alone, press) = (b, alone, nil)
        feel = { switch f.follow($0) { case .waiting: .waiting; case .changed: f.sure ? .on : .waiting; case .ended: .done; case .failed: .failed } }
        (stop, wants, drags) = ({ f.stop() }, { f.wants }, { f.drags($0) })
    }
    init(press p: any Pressed, _ b: Box, row: Bool = false) {
        (box, alone, press, self.row) = (b, true, p, row)
        feel = { at in
            // Where the button is now: it may have moved from under the finger, or be gone.
            let own = p.boxes.first ?? b, room = row ? sequence(first: own, next: \.over).first { $0 is RowBox } ?? own : own
            let near = p.host?.shows(p) != false && room.frame.insetBy(dx: -40, dy: -40).contains(at.at)
            switch at.phase {
            case .down: p.lift.at = at.at; p.press(near); return .waiting
            case .moved: p.press(near); return .waiting
            case .up: p.press(false); if near { p.fire(); return .done }; return .failed
            case .cancelled: p.press(false); return .failed
            case .waited: return .waiting
            }
        }
        (stop, wants) = ({ p.press(false) }, { nil })
    }
}
/// A finger, and those that may have it.
@MainActor final class Touching {
    private var rivals: [Rival], start: CGPoint, began = Date(), last: CGPoint, lastTime = Date(), speed = CGSize.zero, timer: Timer?, lifted = false
    private weak var host: Host?
    var over: Bool { rivals.isEmpty }
    /// Somebody here drags with it, and wants it for himself.
    func drags(_ far: CGFloat) -> Bool { rivals.contains { $0.alone && ($0.state == .waiting || $0.state == .on) && $0.drags(far) } }
    /// `row`: of a list, that the finger is on.
    init(_ box: Box, _ p: CGPoint, _ h: Host, row: RowBox? = nil) {
        (start, last, host) = (p, p, h)
        var high: [Rival] = [], usual: [Rival] = []
        // One button has a finger: the innermost. One that is off has it too, and does nothing: the button that holds it isn't pressed.
        var kept = false, inRow = row != nil, menus = false
        func menu(_ m: Marked) -> Rival {
            let own = m.values[0] as! any View
            if m.values.count > 1 { unready("the preview of a menu that an app makes") as Void }
            return Rival(LongPressGesture(minimumDuration: 0.5).onEnded { [weak m, weak list = row?.node as? ListNode, key = row?.key] _ in
                guard let n = m?.node else { return }
                // In a list it is the whole row that is held.
                n.open(own, held: { [weak n] in key == nil ? n?.boxes.first : list?.rows.first { $0.key == key } })
            }, m, alone: true)
        }
        for b in sequence(first: box, next: \.over) {
            guard b.canvas === box.canvas else { continue }
            if b === row {
                // Nobody in the row took it: it is for all the buttons that have no style of their own, wherever they are in it.
                if !kept { for q in row!.buttons { usual.append(Rival(press: q.pressed!, q, row: true)) }; kept = true }
                // So is a menu that something in it has.
                if !menus, let m = row!.menu { usual.append(menu(m)) }
                inRow = false
            }
            if !kept, let q = b as? PressBox, !(inRow && q.isRow), let n = q.pressed { if q.env.isEnabled, !n.isOff { usual.append(Rival(press: n, q)) }; kept = !q.env.isEnabled || !n.isOff }
            guard let m = b as? Marked, m.env.isEnabled else { continue }
            func rival(_ g: some Gesture, _ kind: String) -> Rival { Rival(g, m, alone: kind != "simultaneousGesture") }
            switch m.name {
            case "gesture", "highPriorityGesture", "simultaneousGesture":
                if m.values.count > 1, m.values[1] as? Bool == false || (m.values[1] as? GestureMask)?.contains(.gesture) == false { continue }
                guard let g = m.values[0] as? any Gesture else { continue }
                if m.name == "highPriorityGesture" { high.insert(rival(g, m.name), at: 0) } else { usual.append(rival(g, m.name)) }
            case "onTapGesture":
                let count = m.values[0] as! Int
                if let f = m.values.last as? (CGPoint) -> Void {
                    func spatial(_ s: some CoordinateSpaceProtocol) -> Rival { rival(SpatialTapGesture(count: count, coordinateSpace: s).onEnded { f($0.location) }, "") }
                    let there = m.values[1] as! any CoordinateSpaceProtocol
                    usual.append(spatial(there))
                }
                else if let f = m.values.last as? () -> Void { usual.append(rival(TapGesture(count: count).onEnded { f() }, "")) }
            case "contextMenu":
                if !menus { usual.append(menu(m)); menus = true }
            case "onLongPressGesture":
                let f = m.values[2] as! () -> Void, pressing = m.values[3] as? (Bool) -> Void
                let r = rival(LongPressGesture(minimumDuration: m.values[0] as! Double, maximumDistance: m.values[1] as! CGFloat).onChanged { _ in pressing?(true) }.onEnded { _ in f(); pressing?(false) }, "")
                let stop = r.stop
                r.stop = { stop(); pressing?(false) }
                usual.append(r)
            default: break
            }
        }
        rivals = high + usual
        go(.down, p)
    }
    func shares(_ other: Touching) {
        for a in rivals where a.press != nil { for b in other.rivals where b.press != nil && b.box.node === a.box.node { for r in [a, b] { r.stop(); r.state = .failed } } }
        rivals.removeAll { $0.state == .failed }; other.rivals.removeAll { $0.state == .failed }
    }
    func go(_ phase: Point.Phase, _ p: CGPoint) {
        timer?.invalidate(); timer = nil
        let now = Date(), dt = now.timeIntervalSince(lastTime)
        if phase == .moved, dt > 0.0005 { speed = CGSize(width: (p.x - last.x) / dt, height: (p.y - last.y) / dt) }
        if phase == .down { start = p; began = now; lifted = false }
        if phase == .up { lifted = true }
        (last, lastTime) = (p, now)
        for r in rivals where r.state == .waiting || r.state == .on {
            r.state = r.feel(Point(phase: phase, at: p, start: start, time: now, began: began, speed: speed, box: r.box))
            if r.state == .failed { r.stop(); continue }
            // Who comes first has it, once it is sure; the ones that go along with any stay.
            if r.alone, r.state == .on || r.state == .done { for other in rivals where other !== r && other.alone && !(r.row && other.row) && (other.state == .waiting || other.state == .on) { other.stop(); other.state = .failed } }
        }
        rivals.removeAll { $0.state == .done || $0.state == .failed }
        if phase == .cancelled { for r in rivals { r.stop() }; rivals = [] }
        // A press that lasts, and the second tap that doesn't come, are told by the clock.
        if let next = rivals.compactMap({ $0.wants() }).min() {
            let wait = lifted ? next : max(0, next - now.timeIntervalSince(began))
            if lifted || wait > 0 { timer = Timer.scheduledTimer(withTimeInterval: wait, repeats: false) { [weak self] _ in MainActor.assumeIsolated { guard let self else { return }; self.go(.waited, self.last) } } }
        } else if lifted { rivals = [] }
    }
}
extension Host {
    /// A finger is no point: a button has what comes down as far from it as half the finger's radius, ten points or more, before what holds that button.
    private func beside(_ p: CGPoint, _ f: UITouch, _ on: Box?, _ top: Box) -> Box? {
        guard f.type == .direct else { return nil }
        let far = max(10, f.majorRadius / 2), holds = on.flatMap { sequence(first: $0, next: \.over).first { $0 is PressBox } }
        if let holds, holds === on { return nil }
        var best: (box: Box, off: CGFloat)?
        func look(_ b: Box) {
            guard b.canvas === top.canvas || b.canvas == nil else { return }
            if let m = b as? Marked, m.name == "allowsHitTesting" && m.values[0] as? Bool == false || m.name == "hidden" || m.name == "opacity" && (m.values[0] as? Double ?? 1) < 0.01 { return }
            if let q = b as? PressBox, q !== holds, let n = q.pressed, !n.isOff, q.canvas === top.canvas {
                let off = hypot(max(q.frame.minX - p.x, p.x - q.frame.maxX, 0), max(q.frame.minY - p.y, p.y - q.frame.maxY, 0))
                if !q.frame.contains(p), off <= far, off < best?.off ?? .infinity { best = (q, off) }
            }
            b.inside.forEach(look)
        }
        look(holds ?? top)
        return best?.box
    }
    /// A tap at a point of the canvas that this box is in.
    func tapped(_ p: CGPoint, from box: Box) -> Bool {
        let t = Touching(box, p, self)
        guard !t.over else { return false }
        t.go(.up, p)
        if !t.over { held.append(t) }
        return true
    }
    func drags(_ far: CGFloat) -> Bool { fingers.values.contains { $0.drags(far) } }
    func finger(_ f: UITouch, _ v: UIView, _ top: Box) {
        let p = f.location(in: v)
        switch f.phase {
        case .began:
            held.removeAll { $0.over }
            // The second tap of two goes on with those that wait for it.
            if let waiting = held.last, f.tapCount > 1 { waiting.go(.down, p); fingers[ObjectIdentifier(f)] = waiting; return }
            let row = ((v as? HostingScrollView)?.node as? ListNode)?.rows.first { $0.frame.contains(p) && (!$0.buttons.isEmpty || $0.menu != nil) }
            guard let b = top.hit(p).flatMap({ beside(p, f, $0, top) ?? $0 }) ?? beside(p, f, nil, top) ?? row else { return }
            let t = Touching(b, p, self, row: row)
            // Two fingers on one button press nobody.
            for other in fingers.values { t.shares(other) }
            fingers[ObjectIdentifier(f)] = t
        case .moved, .stationary: fingers[ObjectIdentifier(f)]?.go(.moved, p)
        case .ended, .cancelled:
            guard let t = fingers.removeValue(forKey: ObjectIdentifier(f)) else { return }
            t.go(f.phase == .ended ? .up : .cancelled, p)
            if !t.over { held.append(t) }
        default: break
        }
    }
}
