@_spi(Modules) import UIKit

// Fingers on views of SwiftUI: which box is under one, the gestures of it and of those around it, and which of them wins.

/// Where a finger is, for the gestures that follow it.
@MainActor struct Point {
    enum Phase { case down, moved, up, cancelled, waited }
    let phase: Phase, at: CGPoint, start: CGPoint, time: Date, began: Date, speed: CGSize, box: Box
    /// The second finger, while there is one.
    var two: (at: CGPoint, start: CGPoint)?
    /// The same for a gesture that begins later.
    func since(_ p: Point, _ speed: CGSize, _ as: Phase? = nil) -> Point { Point(phase: `as` ?? phase, at: at, start: p.at, time: time, began: p.time, speed: speed, box: box, two: two) }
    /// A place on the box's canvas, as one of these spaces has it.
    func place(_ p: CGPoint, _ s: CoordinateSpace) -> CGPoint { box.place(p, in: s) }
}
extension Point {
    /// The other way round: a place of one of these spaces, in the window
    func inWindow(_ q: CGPoint, _ s: CoordinateSpace) -> CGPoint {
        if s == .global { return q }
        let isShown = s == NamedCoordinateSpace.scrollView.own, m = s == .local ? box : box.named(s) ?? (isShown ? nil : box)
        guard let m else { let there = box.frame(in: s), all = box.frame(in: .global); return CGPoint(x: q.x - there.minX + all.minX, y: q.y - there.minY + all.minY) }
        return m.shown(CGRect(x: q.x + m.frame.minX, y: q.y + m.frame.minY, width: 0, height: 0)).origin
    }
}
/// How fast a finger is: as its last step, by a fourth, and for the rest as the one before.
struct Pace {
    private(set) var speed = CGSize.zero
    private var step: CGSize?
    mutating func goes(from a: CGPoint, to b: CGPoint, in t: TimeInterval) {
        // What comes at the same moment is no step.
        guard t > 0.0005 else { return }
        let now = CGSize(width: (b.x - a.x) / t, height: (b.y - a.y) / t), was = step ?? now
        (speed, step) = (CGSize(width: 0.25 * now.width + 0.75 * was.width, height: 0.25 * now.height + 0.75 * was.height), now)
    }
}
enum Feeling<V> { case waiting, changed(V), ended(V), failed }

/// What gestures tell an app. That waits while another may still have the finger.
@MainActor private enum Saying {
    static var kept: [() -> Void]?
    static func say(_ f: @escaping () -> Void) { if kept != nil { kept!.append(f) } else { f() } }
}
/// A gesture that is being made, or may be.
@MainActor class Feel<V> {
    /// How long it still has to hear nothing, to know.
    var wants: TimeInterval? { nil }
    /// Whether a change says that it is this one. A long press tells that a finger is down, and may still be a tap.
    var sure: Bool { true }
    /// Whether it is a drag that has a finger which moved so far: what is under it doesn't scroll then.
    func drags(_ far: CGFloat) -> Bool { false }
    /// Whether something in it is made by two fingers.
    var pairs: Bool { false }
    /// How many taps it is, if it is just that.
    var taps: Int { 0 }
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
@MainActor final class Following<V>: Feel<V> {
    let f: (Point) -> Feeling<V>, time: () -> TimeInterval?, end: () -> Void, certain: () -> Bool, pulls: (CGFloat) -> Bool, both: Bool, count: Int
    init(wants: @escaping () -> TimeInterval? = { nil }, sure: @escaping () -> Bool = { true }, drags: @escaping (CGFloat) -> Bool = { _ in false }, pairs: Bool = false, taps: Int = 0, end: @escaping () -> Void = {}, _ f: @escaping (Point) -> Feeling<V>) { (self.f, time, self.end, certain, pulls, both, count) = (f, wants, end, sure, drags, pairs, taps) }
    override var sure: Bool { certain() }
    override var pairs: Bool { both }
    override var taps: Int { count }
    override func drags(_ far: CGFloat) -> Bool { pulls(far) }
    override var wants: TimeInterval? { time() }
    override func follow(_ p: Point) -> Feeling<V> { f(p) }
    override func stop() { end() }
}
@MainActor private func far(_ p: Point) -> CGFloat { hypot(p.at.x - p.start.x, p.at.y - p.start.y) }
@MainActor private func taps<V>(_ count: Int, _ value: @escaping (Point) -> V) -> Feel<V> {
    var left = count, up: Date?
    // So long one may last, and so soon the next has to come.
    func most() -> TimeInterval { up == nil ? 0.75 : 0.35 }
    return Following(wants: most, taps: count) { p in
        func isLate() -> Bool { p.time.timeIntervalSince(up ?? p.began) > most() - 0.001 }
        switch p.phase {
        case .down: up = nil; return .waiting
        case .moved: return far(p) >= 45 ? .failed : .waiting
        case .up:
            if isLate() { return .failed }
            left -= 1
            up = p.time
            return left == 0 ? .ended(value(p)) : .waiting
        case .waited: return isLate() ? .failed : .waiting
        case .cancelled: return .failed
        }
    }
}
/// A gesture that only these touches make has nothing of others.
@MainActor private func made<V>(by k: GestureInputKinds, _ f: @autoclosure () -> Feel<V>) -> Feel<V> { k.has(Touching.kind) ? f() : Feel() }
extension TapGesture: Felt { func feel() -> Feel<Void> { made(by: kinds, taps(count) { _ in }) } }
extension SpatialTapGesture: Felt { func feel() -> Feel<Value> { let s = space.coordinateSpace; return made(by: kinds, taps(count) { Value(location: $0.place($0.at, s)) }) } }
extension LongPressGesture: Felt {
    func feel() -> Feel<Bool> {
        guard kinds.has(Touching.kind) else { return Feel() }
        let (least, most) = (minimumDuration, maximumDistance)
        var said = false
        return Following(wants: { least }, sure: { false }) { p in
            if far(p) > most || p.phase == .cancelled { return .failed }
            if p.time.timeIntervalSince(p.began) >= least - 0.001 { return .ended(true) }
            if p.phase == .up { return .failed }
            if said { return .waiting }
            said = true
            return .changed(true)
        }
    }
}
extension DragGesture: Felt {
    func feel() -> Feel<Value> {
        guard kinds.has(Touching.kind) else { return Feel() }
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
/// What two fingers make of a number, from where they landed: 1, or no angle.
@MainActor private func pair<V>(_ number: @escaping (_ a: CGPoint, _ b: CGPoint, _ was: CGFloat) -> CGFloat, _ known: @escaping (_ now: CGFloat, _ first: CGFloat) -> Bool, _ value: @escaping (Point, _ now: CGFloat, _ first: CGFloat, _ speed: CGFloat, _ start: CGPoint) -> V) -> Feel<V> {
    var gauge = PinchGauge(), first: CGFloat?, on = false, last: V?
    return Following(drags: { _ in on }, pairs: true) { p in
        guard let two = p.two else {
            if on, let v = last { return p.phase == .cancelled ? .failed : .ended(v) }
            return p.phase == .up || p.phase == .cancelled ? .failed : .waiting
        }
        let t = p.time.timeIntervalSinceReferenceDate
        // It begins as they move.
        if p.phase == .waited, first == nil { return .waiting }
        if first == nil { let n = number(p.start, two.start, 0); first = n; gauge.starts(n, t) }
        if p.phase == .moved { gauge.sees(number(p.at, two.at, gauge.now), t) }
        if p.phase == .cancelled { return .failed }
        if !on, !known(gauge.now, first!) { return p.phase == .up ? .failed : .waiting }
        on = true
        let v = value(p, gauge.now, first!, gauge.speed, CGPoint(x: (p.start.x + two.start.x) / 2, y: (p.start.y + two.start.y) / 2))
        last = v
        return p.phase == .up ? .ended(v) : .changed(v)
    }
}
extension SpatialEventGesture: Felt {
    /// Each finger by itself, from when it lands until it lifts: two at the most, and the gesture is over when the first of them lifts.
    /// Every gesture counts them from the first.
    func feel() -> Feel<Value> {
        let s = coordinateSpace, kind: Value.Event.Kind = Touching.kind == .pencil ? .pencil : Touching.kind == .direct ? .touch : .pointer
        var ids: [Int] = [], count = 0, was: [Value.Event] = []
        return Following(drags: { _ in true }, pairs: true) { p in
            let places = [p.at, p.two?.at].compactMap { $0 }
            if p.phase == .waited, ids.count == places.count { return .waiting }
            let ends: Value.Event.Phase? = p.phase == .up ? .ended : p.phase == .cancelled ? .cancelled : nil
            while ids.count < places.count { count += 1; ids.append(count) }
            var all = places.indices.map { Value.Event(id: .init(own: ids[$0]), timestamp: p.time.timeIntervalSinceReferenceDate, kind: kind, location: p.place(places[$0], s), inputDevicePose: kind == .pointer ? nil : .init(altitude: .degrees(90), azimuth: .zero), phase: ends ?? .active) }
            // The second has lifted: that is told once.
            if ids.count > places.count, var gone = was.last { ids.removeLast(); gone.phase = ends ?? .ended; gone.timestamp = p.time.timeIntervalSinceReferenceDate; all.append(gone) }
            was = all
            return p.phase == .cancelled ? .failed : ends == nil ? .changed(Value(all: all)) : .ended(Value(all: all))
        }
    }
}
extension Point {
    fileprivate func anchor(_ c: CGPoint) -> UnitPoint { let r = box.frame, q = box.brought(c); return UnitPoint(x: r.width > 0 ? (q.x - r.minX) / r.width : 0, y: r.height > 0 ? (q.y - r.minY) / r.height : 0) }
}
@MainActor private func apart(_ a: CGPoint, _ b: CGPoint, _ was: CGFloat) -> CGFloat { max(0.001, hypot(a.x - b.x, a.y - b.y)) }
/// The angle of the line between them, with as many whole turns as it had.
@MainActor private func angle(_ a: CGPoint, _ b: CGPoint, _ was: CGFloat) -> CGFloat { let n = atan2(b.y - a.y, b.x - a.x); return n + ((was - n) / (2 * .pi)).rounded() * 2 * .pi }
extension MagnifyGesture: Felt {
    func feel() -> Feel<Value> { let least = minimumScaleDelta; return made(by: kinds, pair(apart, { abs($0 / $1 - 1) >= least }) { p, now, first, speed, c in Value(time: p.time, magnification: now / first, velocity: speed / first, startAnchor: p.anchor(c), startLocation: p.place(c, .local)) }) }
}
extension MagnificationGesture: Felt { func feel() -> Feel<CGFloat> { let least = minimumScaleDelta; return pair(apart, { abs($0 / $1 - 1) >= least }) { _, now, first, _, _ in now / first } } }
extension RotateGesture: Felt {
    func feel() -> Feel<Value> { let least = CGFloat(minimumAngleDelta.radians); return made(by: kinds, pair(angle, { abs($0 - $1) >= least }) { p, now, first, speed, c in Value(time: p.time, rotation: .radians(now - first), velocity: .radians(speed), startAnchor: p.anchor(c), startLocation: p.place(c, .local)) }) }
}
extension RotationGesture: Felt { func feel() -> Feel<Angle> { let least = CGFloat(minimumAngleDelta.radians); return pair(angle, { abs($0 - $1) >= least }) { _, now, first, _, _ in .radians(now - first) } } }
extension Heard: Felt {
    func feel() -> Feel<Value> {
        let inner = own.felt(), name = name, call = call
        return Following(wants: { inner.wants }, sure: { inner.sure }, drags: { inner.drags($0) }, pairs: inner.pairs, taps: inner.taps, end: { inner.stop() }) { p in
            let f = inner.follow(p)
            func say(_ v: G.Value) { Saying.say { (call as! (G.Value) -> Void)(v) } }
            if name == "onChanged", case .changed(let v) = f { say(v) }
            if name == "onChanged", case .ended(let v) = f, v is Bool == false, G.Value.self != Void.self, p.phase == .down { say(v) }
            if name == "onEnded", case .ended(let v) = f { say(v) }
            return f
        }
    }
}
extension MappedGesture: Felt {
    func feel() -> Feel<Value> { let inner = own.felt(), map = map; return Following(wants: { inner.wants }, sure: { inner.sure }, drags: { inner.drags($0) }, pairs: inner.pairs, taps: inner.taps, end: { inner.stop() }) { p in switch inner.follow(p) { case .waiting: .waiting; case .failed: .failed; case .changed(let v): .changed(map(v)); case .ended(let v): .ended(map(v)) } } }
}
extension AimedGesture: Felt {
    func feel() -> Feel<Value> {
        let inner = own.felt(), aim = aim, join = join
        var at: Any?, hasLooked = false
        return Following(wants: { inner.wants }, sure: { inner.sure }, drags: { at != nil && inner.drags($0) }, pairs: inner.pairs, taps: inner.taps, end: { inner.stop() }) { p in
            if !hasLooked { hasLooked = true; at = aim(p.place(p.start, .global)) }
            guard let at else { return .failed }
            switch inner.follow(p) { case .waiting: return .waiting; case .failed: return .failed; case .changed(let v): return .changed(join(v, at, p.inWindow)); case .ended(let v): return .ended(join(v, at, p.inWindow)) }
        }
    }
}
extension GestureStateGesture: Felt {
    func feel() -> Feel<Value> {
        let inner = base.felt(), cell = state.own, usual = state.first, change = body, reset = state.reset
        // It goes there as the app says with the value, or with what becomes of it at the end.
        func set(_ v: State, _ t: Transaction) { if t.animation == nil, !t.disablesAnimations { cell.value = v } else { withTransaction(t) { cell.value = v } } }
        func back() { var t = Transaction(); reset(cell.quiet, &t); set(usual, t) }
        return Following(wants: { inner.wants }, sure: { inner.sure }, drags: { inner.drags($0) }, pairs: inner.pairs, taps: inner.taps, end: { inner.stop(); back() }) { p in
            let f = inner.follow(p)
            switch f {
            case .changed(let v): Saying.say { var now = cell.quiet, t = Transaction(); change(v, &now, &t); set(now, t) }
            case .ended, .failed: Saying.say(back)
            case .waiting: break
            }
            return f
        }
    }
}
extension Optional: Felt where Wrapped: Gesture {
    func feel() -> Feel<Value> { self?.felt() ?? Following(sure: { false }) { _ in .failed } }
}
extension SimultaneousGesture: Felt {
    func feel() -> Feel<Value> {
        let a = first.felt(), b = second.felt()
        var x: First.Value?, y: Second.Value?, doneA = false, doneB = false, any = false, sure = false
        return Following(wants: { [a.wants, b.wants].compactMap { $0 }.min() }, sure: { sure || any }, drags: { a.drags($0) || b.drags($0) }, pairs: a.pairs || b.pairs, end: { a.stop(); b.stop() }) { p in
            var told = false
            // Who was added last hears first.
            if !doneB { switch b.follow(p) { case .waiting: break; case .failed: doneB = true; case .changed(let v): y = v; told = true; sure = sure || b.sure; case .ended(let v): y = v; told = true; doneB = true; any = true } }
            if !doneA { switch a.follow(p) { case .waiting: break; case .failed: doneA = true; case .changed(let v): x = v; told = true; sure = sure || a.sure; case .ended(let v): x = v; told = true; doneA = true; any = true } }
            if doneA, doneB { return any ? .ended(Value(first: x, second: y)) : .failed }
            return told ? .changed(Value(first: x, second: y)) : .waiting
        }
    }
}
extension SequenceGesture: Felt {
    func feel() -> Feel<Value> {
        let a = first.felt(), b = second.felt()
        var x: First.Value?, from: Point?, last: Point?, pace = Pace()
        return Following(wants: { x == nil ? a.wants : b.wants }, sure: { x != nil || a.sure }, drags: { x == nil ? a.drags($0) : b.drags($0) }, pairs: a.pairs || b.pairs, end: { a.stop(); b.stop() }) { p in
            guard let x else {
                switch a.follow(p) {
                case .waiting: return .waiting
                case .failed: return .failed
                case .changed(let v): return .changed(.first(v))
                case .ended(let v): x = v; return p.phase == .up ? .waiting : .changed(.second(v, nil))
                }
            }
            // For the second it begins where the finger is now.
            var p = p
            if let from, let was = last { pace.goes(from: was.at, to: p.at, in: p.time.timeIntervalSince(was.time)); last = p; p = p.since(from, pace.speed) } else {
                (from, last) = (p, p)
                if p.phase != .down { let up = p.phase == .up; p = p.since(p, .zero, .down); if up { _ = b.follow(p); p = p.since(p, .zero, .up) } }
            }
            switch b.follow(p) { case .waiting: return .changed(.second(x, nil)); case .failed: return .failed; case .changed(let v): return .changed(.second(x, v)); case .ended(let v): return .ended(.second(x, v)) }
        }
    }
}
extension ExclusiveGesture: Felt {
    func feel() -> Feel<Value> {
        let a = first.felt(), b = second.felt()
        var gone = false, chosen = false, kept: Feeling<Second.Value>?
        return Following(wants: { gone ? b.wants : a.wants ?? b.wants }, sure: { gone ? b.sure : a.sure }, drags: { a.drags($0) || b.drags($0) }, pairs: a.pairs || b.pairs, end: { a.stop(); b.stop() }) { p in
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
                guard let s = m.values.lazy.compactMap({ $0 as? any Shape }).first, s.lies(in: frame, env.layoutDirection, by: self).contains(p, eoFill: m.values.last as? Bool == true) else { return nil }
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
        case let h as HostedBox: return h.isHere && h.view.hitTest(canvas.map { h.view.convert(p, from: $0.view) } ?? p, with: e) != nil ? self : nil
        case let f as Filling: return f.covers(p) && !f.clear ? self : nil
        default: break
        }
        for one in inside.enumerated().sorted(by: { ($0.element.depth, $0.offset) > ($1.element.depth, $1.offset) }) { if one.element.canvas === canvas, !hides(one.element), let h = one.element.hit(p, e) { return h } }
        return nil
    }
    /// The view that gets a finger there: one of UIKit's, a scroll view's, or the one that all this is in.
    func under(_ p: CGPoint, _ v: UIView, _ e: UIEvent?) -> UIView? {
        if let h = canvas?.chosen?.hit(p, v, e) { return h }
        let b = hit(p, e), p = b?.brought(p) ?? p
        if let h = b as? HostedBox, h.isHere { return h.view.hitTest(h.view.convert(p, from: v), with: e) ?? v }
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
    var clear: Bool { ((node as? any Leafy)?.leaf as? any Painted)?.wash.map(isClear) ?? false }
}
extension Marked {
    /// Whether the colour or the line that it lays over or under a view is there.
    fileprivate func paints(_ p: CGPoint) -> Bool {
        guard let wash = values[0] as? any ShapeStyle, !isClear(wash) else { return false }
        if name == "border" { let w = values[1] as! CGFloat; return frame.contains(p) && !frame.insetBy(dx: w, dy: w).contains(p) }
        if values.count > 1, let s = values[1] as? any Shape { return s.lies(in: frame, env.layoutDirection, by: self).contains(p, eoFill: (values[2] as? FillStyle)?.isEOFilled == true) }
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
            switch f(frame) { case .color(let c): return c.alpha == 0; case .linear(let s, _, _, _, _, _), .radial(let s, _, _, _, _, _, _, _), .angular(let s, _, _, _): return s.allSatisfy { $0.color.alpha == 0 }; case .tiles, .below: return false }
        }
    }
}

/// One of those that would have a finger.
@MainActor private final class Rival {
    let box: Box, alone: Bool, press: (any Pressed)?
    /// One of the buttons that a row of a list is: those of one row hear a finger together.
    var row = false, pairs = false
    /// How many taps it is made of. Whether it goes its own way, whoever else is there.
    var taps = 0, free = false
    /// What it has to tell, and whether it has told something already; whether it waits for another to be no more.
    var says: [() -> Void] = [], told = false, kept = false
    /// For when the finger lifts after it is done.
    var after: (() -> Void)?
    var feel: ((Point) -> State), stop: () -> Void, wants: () -> TimeInterval?, drags: (CGFloat) -> Bool = { _ in false }
    enum State { case waiting, on, done, failed }
    var state = State.waiting
    init<G: Gesture>(_ g: G, _ b: Box, alone: Bool) {
        let f = g.felt()
        (box, self.alone, press) = (b, alone, nil)
        feel = { switch f.follow($0) { case .waiting: .waiting; case .changed: f.sure ? .on : .waiting; case .ended: .done; case .failed: .failed } }
        (stop, wants, drags, pairs, taps, free) = ({ f.stop() }, { f.wants }, { f.drags($0) }, f.pairs, f.taps, !alone)
    }
    /// How long what scrolls keeps a finger to itself before what is in it shows that it is pressed
    static let late = 0.15
    init(press p: any Pressed, _ b: Box, row: Bool = false, late: Bool = false) {
        (box, alone, press, self.row) = (b, true, p, row)
        var lies = false, waits = late
        feel = { at in
            // Where the button is now: it may have moved from under the finger, or be gone.
            let own = p.boxes.first ?? b, room = row ? sequence(first: own, next: \.over).first { $0 is RowBox } ?? own : own
            let near = p.host?.shows(p) != false && room.frame.insetBy(dx: -40, dy: -40).contains(at.at)
            if waits, at.time.timeIntervalSince(at.began) > Self.late - 0.001, at.phase == .moved || at.phase == .waited { waits = false; if at.phase == .waited { p.press(lies) } }
            switch at.phase {
            case .down: p.lift.at = at.at; if !waits { p.press(near) }; lies = near; return .waiting
            case .moved: if !waits { p.press(near) }; lies = near; return .waiting
            case .up:
                // One that was too quick for that does what it is for, and shows the press after it.
                if waits, near { p.fire(); p.press(true); DispatchQueue.main.async { p.press(false) }; return .done }
                p.press(false); if near { p.fire(); return .done }; return .failed
            case .cancelled: p.press(false); return .failed
            case .waited:
                guard p.opensMenu, lies, at.time.timeIntervalSince(at.began) > Menus.rest - 0.001 else { return .waiting }
                p.press(false); p.fire(); return .done
            }
        }
        (stop, wants) = ({ p.press(false) }, { waits ? Self.late : p.opensMenu && lies ? Menus.rest : nil })
    }
}
@MainActor private func chooser(_ g: some Gesture, _ b: Box) -> Rival { Rival(g, b, alone: true) }
/// A finger, and those that may have it.
@MainActor final class Touching {
    private var rivals: [Rival], start: CGPoint, began = Date(), last: CGPoint, lastTime = Date(), pace = Pace(), timer: Timer?, lifted = false, after: [() -> Void] = []
    private weak var host: Host?
    private weak var home: UIView?
    /// Where it came down, in the window: what is in there may scroll.
    private var whence = CGPoint.zero
    /// Somebody has the finger for himself, and knows what it is; a button has it; it may be a tap.
    private(set) var isTaken = false
    var isPress: Bool { rivals.contains { $0.press != nil && $0.state == .waiting } }
    var mayTap: Bool { rivals.contains { $0.taps > 0 && $0.alone && $0.state == .waiting } }
    /// What touches: a finger, mostly.
    fileprivate(set) static var kind = UITouch.TouchType.direct
    /// The second finger on a gesture that is made by two.
    private var two: (at: CGPoint, start: CGPoint)?
    var over: Bool { rivals.isEmpty }
    /// Another finger landed in what waits for a second one.
    func joins(_ p: CGPoint, _ box: Box) -> Bool {
        guard two == nil, rivals.contains(where: { r in r.pairs && sequence(first: box, next: \.over).contains { $0 === r.box } }) else { return false }
        two = (p, p)
        return true
    }
    /// What the second finger of another is has no gesture for two of its own.
    func isSecond() { for r in rivals where r.pairs { r.stop(); r.state = .failed }; rivals.removeAll { $0.state == .failed } }
    /// The second finger moved, or left.
    func second(_ p: CGPoint?) { two = p.flatMap { at in two.map { (at, $0.start) } } }
    /// Somebody here drags with it, and wants it for himself.
    func drags(_ far: CGFloat) -> Bool { rivals.contains { $0.alone && ($0.state == .waiting || $0.state == .on) && $0.drags(far) } }
    /// `row`: of a list, that the finger is on. `late`: in what scrolls, which keeps a finger to itself for a moment.
    /// `home`: the view that `p` is a place of, which what scrolls has for itself. What is around that hears of the finger too.
    init(_ box: Box, _ p: CGPoint, _ h: Host, home: UIView? = nil, row: RowBox? = nil, late: Bool = false, _ now: Date = Date()) {
        let home = home ?? box.canvas?.view
        (start, last, host, self.home, whence) = (p, p, h, home, home?.convert(p, to: nil) ?? p)
        var high: [Rival] = [], usual: [Rival] = []
        // One button has a finger: the innermost. One that is off keeps it from what is under it, and leaves it to the button that holds it.
        var kept = false, inRow = row != nil, menus = false
        // What can be taken up opens its menu itself, if it stays where it is.
        let gives = sequence(first: box, next: \.over).contains { b in b.canvas === box.canvas && Offer.has(b) != nil }
        func menu(_ m: Box, _ open: @escaping () -> Void) {
            menus = true
            if gives { return }
            let r = Rival(LongPressGesture(minimumDuration: 0.5).onEnded { _ in open() }, m, alone: true)
            r.free = true
            usual.append(r)
        }
        if row == nil, let list = box.node as? ListNode, box === list.boxes.first, let open = list.menuOpens(nil, p) { menu(box, open) }
        for b in sequence(first: box, next: \.over) {
            guard b.canvas === box.canvas || Self.isAround(b) else { continue }
            if b === row {
                // Nobody in the row took it: it is for all the buttons that have no style of their own, wherever they are in it.
                if !kept { if let list = row!.node as? ListNode, row!.isOpen || list.taps(row!) != nil { usual.append(Rival(press: Chooser(list, row!), row!, row: true)) } else { for q in row!.buttons { usual.append(Rival(press: q.pressed!, q, row: true)) } }; kept = true }
                // So is a menu that something in it has.
                if !menus, let m = row!.menu { menu(m, m.menuOpens(row)) }
                if !menus, let open = (row!.node as? ListNode)?.menuOpens(row) { menu(row!, open) }
                inRow = false
            }
            if !kept, let q = b as? PressBox, !(inRow && q.isRow), let n = q.pressed, q.env.isEnabled, !n.isOff { usual.append(Rival(press: n, q, late: late)); kept = true }
            // A link among the words opens by itself.
            if let t = b as? TextBox, t.env.isEnabled, let l = t.links.first(where: { $0.rects.contains { $0.contains(p) } }) { usual.append(Rival(TapGesture().onEnded { t.env.openURL(l.to) }, t, alone: true)) }
            if let t = b as? TextBox, t.isChoosable { for g in t.choosing { usual.append(chooser(g, t)) } }
            guard let m = b as? Marked, m.env.isEnabled else { continue }
            // It is for other touches than this. That it is pressed is said all the same.
            if m.isDeaf, m.name != "onLongPressGesture" { continue }
            func rival(_ g: some Gesture, _ kind: String) -> Rival { Rival(g, m, alone: kind != "simultaneousGesture") }
            switch m.name {
            case "gesture", "highPriorityGesture", "simultaneousGesture":
                if m.values.count > 1, m.values[1] as? Bool == false || (m.values[1] as? GestureMask)?.contains(.gesture) == false { continue }
                guard let g = m.values[0] as? any Gesture else { continue }
                switch m.name {
                case "highPriorityGesture": high.insert(rival(g, m.name), at: 0)
                // What goes along with the view's own hears of a finger before that does.
                case "simultaneousGesture": usual.insert(rival(g, m.name), at: 0)
                default: usual.append(rival(g, m.name))
                }
            case "onTapGesture":
                let count = m.values[0] as! Int
                if let f = m.values.last as? (CGPoint) -> Void {
                    func spatial(_ s: some CoordinateSpaceProtocol) -> Rival { rival(SpatialTapGesture(count: count, coordinateSpace: s).onEnded { f($0.location) }, "") }
                    let there = m.values[1] as! any CoordinateSpaceProtocol
                    usual.append(spatial(there))
                }
                else if let f = m.values.last as? () -> Void { usual.append(rival(TapGesture(count: count).onEnded { f() }, "")) }
            case "contextMenu":
                if !menus { menu(m, m.menuOpens(row)) }
            case "menuHeld":
                usual.append(rival(LongPressGesture(minimumDuration: 0.5).onEnded { [open = m.values[0] as! @MainActor () -> Void] _ in open() }, ""))
            case "onLongPressGesture":
                let f = m.values[2] as! () -> Void, pressing = m.values[3] as? (Bool) -> Void
                // A button in it keeps the finger, however long that stays.
                let theirs = usual.contains { $0.press != nil }, scrolls = home != nil && b.canvas?.view !== home
                var off = false, on = false, waits = late
                let r = rival(LongPressGesture(minimumDuration: m.values[0] as! Double, maximumDistance: m.values[1] as! CGFloat, inputKinds: m.values.last as? GestureInputKinds ?? .all).onEnded { _ in f() }, "")
                // It is pressed for as long as the finger is down, also when it was long enough, or went too far.
                let stop = r.stop, feel = r.feel, wants = r.wants
                r.feel = { p in
                    let lifts = p.phase == .up || p.phase == .cancelled
                    if off { return lifts ? .failed : .waiting }
                    // Nobody has to be sure for that.
                    if !on, !waits && p.phase == .down || waits && (lifts || p.time.timeIntervalSince(p.began) > Rival.late - 0.001) { on = true; waits = false; pressing?(true) }
                    if theirs { return lifts ? .failed : .waiting }
                    // Around what scrolls it waits for that to have no use for the finger: until that has gone.
                    if scrolls, !lifts, hypot(p.at.x - p.start.x, p.at.y - p.start.y) <= m.values[1] as! CGFloat { return .waiting }
                    let s = feel(p)
                    guard s == .failed, !lifts else { return s }
                    off = true
                    return .waiting
                }
                r.wants = { off || (theirs || scrolls) && !waits ? nil : waits ? min(Rival.late, wants() ?? Rival.late) : wants() }
                r.after = { if on { on = false; pressing?(false) } }
                r.stop = { [weak r] in stop(); r?.after?() }
                usual.append(r)
            default: break
            }
        }
        rivals = high + usual
    }
    /// Those of another finger, that has lifted, which wait for this one.
    func takes(_ old: Touching) {
        for (i, r) in rivals.enumerated() where r.press == nil {
            guard let k = old.rivals.firstIndex(where: { $0.press == nil && ($0.state == .waiting || $0.kept) && $0.box.node === r.box.node && $0.alone == r.alone }) else { continue }
            rivals[i] = old.rivals.remove(at: k)
        }
    }
    /// Two fingers on one button press nobody, and make none of those that are made by one. A drag goes on with the finger that it has.
    func shares(_ other: Touching) {
        for a in rivals where !a.pairs {
            for b in other.rivals where (b.press == nil) == (a.press == nil) && b.box.node === a.box.node && b.alone == a.alone { for r in [a, b] where r.press != nil || r.state == .waiting { r.stop(); r.state = .failed } }
        }
        rivals.removeAll { $0.state == .failed }; other.rivals.removeAll { $0.state == .failed }
    }
    var at: CGPoint { last }
    /// A tap that may still be one goes before what is around it, and two before one, wherever they are.
    private func waits(_ r: Rival, _ i: Int) -> Bool {
        guard !r.free, r.press == nil else { return false }
        return rivals.enumerated().contains { k, b in b !== r && !b.free && b.press == nil && b.state == .waiting && b.taps > 0 && (k < i || r.taps > 0 && b.taps > r.taps) }
    }
    /// Who comes first has the finger, once it is sure; the ones that go along with any stay.
    private func hears(_ r: Rival, _ i: Int, lifts: Bool) {
        guard r.state == .on || r.state == .done || !r.says.isEmpty else { return }
        if waits(r, i) { r.kept = r.state == .done; return }
        r.kept = false
        if r.alone, r.state == .on || r.state == .done {
            if r.press == nil { isTaken = true }
            for other in rivals where other !== r && other.alone && !(r.row && other.row) && (other.state == .waiting || other.state == .on || other.kept) { (other.state, other.says, other.kept) = (.failed, [], false); other.stop() }
        }
        if r.state == .done, let f = r.after { r.after = nil; lifts ? f() : after.append(f) }
        let all = r.says
        (r.says, r.told) = ([], r.told || !r.says.isEmpty)
        for f in all { f() }
    }
    /// Somebody around what scrolls who hears of a finger on that.
    private static func isAround(_ b: Box) -> Bool {
        guard b.canvas != nil else { return false }
        return b is PressBox || (b as? Marked).map { ["onTapGesture", "onLongPressGesture"].contains($0.name) } == true
    }
    /// Where the finger is, and where it came down, for one of them.
    private func places(_ p: CGPoint, for b: Box) -> (CGPoint, CGPoint) {
        guard let home, let view = b.canvas?.view, view !== home else { return (p, start) }
        return (view.convert(home.convert(p, to: nil), from: nil), view.convert(whence, from: nil))
    }
    func isAway(_ p: CGPoint) -> Bool { hypot(p.x - last.x, p.y - last.y) > 1 }
    func go(_ phase: Point.Phase, _ p: CGPoint, _ now: Date = Date()) {
        timer?.invalidate(); timer = nil
        // Lifting is a step too.
        if phase == .moved || phase == .up { pace.goes(from: last, to: p, in: now.timeIntervalSince(lastTime)) }
        if phase == .down { start = p; whence = home?.convert(p, to: nil) ?? p; began = now; lifted = false; pace = Pace() }
        if phase == .up { lifted = true }
        if phase != .waited { (last, lastTime) = (p, now) }
        // A view that is no more hears nothing of the finger that came down on it, whoever is there now.
        if phase != .down { for r in rivals where r.press == nil && r.box.node?.gone != false { r.stop(); (r.state, r.says, r.kept) = (.failed, [], false) } }
        for (i, r) in rivals.enumerated() where (r.state == .waiting || r.state == .on) && !r.kept {
            Saying.kept = []
            let (at, from) = places(p, for: r.box)
            r.state = r.feel(Point(phase: phase, at: at, start: from, time: now, began: began, speed: pace.speed, box: r.box, two: two))
            r.says += Saying.kept ?? []
            Saying.kept = nil
            if r.state == .failed {
                let all = r.told ? r.says : []
                r.says = []
                r.stop()
                for f in all { f() }
            } else { hears(r, i, lifts: phase == .up) }
        }
        // Those that waited for one that is no more.
        for (i, r) in rivals.enumerated() where !r.says.isEmpty || r.state == .done { hears(r, i, lifts: phase == .up) }
        rivals.removeAll { $0.state == .failed || $0.state == .done && !$0.kept }
        if phase == .up || phase == .cancelled { let all = after; after = []; for f in all { f() } }
        if phase == .cancelled { for r in rivals { r.stop() }; rivals = [] }
        // A press that lasts, and the second tap that doesn't come, are told by the clock.
        if let next = rivals.compactMap({ $0.kept ? nil : $0.wants() }).min() {
            let wait = lifted ? next : next - now.timeIntervalSince(began)
            // What is due already is told as soon as this is done, and not again after that.
            if wait > 0 || phase != .waited { timer = Timer.inAnyMode(withTimeInterval: max(0.001, wait), repeats: false) { [weak self] _ in MainActor.assumeIsolated { guard let self else { return }; self.go(.waited, self.last) } } }
        } else if lifted { rivals = [] }
    }
}
private extension Marked { var isDeaf: Bool { values.contains { ($0 as? GestureInputKinds)?.has(Touching.kind) == false } } }
extension Host {
    /// A finger is no point: a button or words with a tap have what comes down beside them, before what holds them: as far as half of how wide the finger is, and less to a corner.
    /// One that comes down on words or a picture is theirs.
    private func beside(_ p: CGPoint, _ f: UITouch, _ on: Box?, _ top: Box) -> Box? {
        guard f.type == .direct else { return nil }
        func hears(_ b: Box) -> Bool { b is PressBox || (b as? Marked).map { $0.name == "onTapGesture" && $0.env.isEnabled && !$0.isDeaf } == true }
        let far = f._wide.map { $0 / 2 } ?? 20, holds = on.flatMap { sequence(first: $0, next: \.over).first { hears($0) || ($0 as? Marked)?.name.hasSuffix("esture") == true } }
        if let holds, holds === on { return nil }
        if let on, on.inside.isEmpty, !(on is HostedBox), !(on is Filling) { return nil }
        var best: (box: Box, off: CGFloat)?
        func look(_ b: Box) {
            guard b.canvas === top.canvas || b.canvas == nil else { return }
            if let m = b as? Marked, m.name == "allowsHitTesting" && m.values[0] as? Bool == false || m.name == "hidden" || m.name == "opacity" && (m.values[0] as? Double ?? 1) < 0.01 { return }
            if hears(b), b !== holds, b.canvas === top.canvas, (b as? PressBox).map({ $0.pressed?.isOff == false }) ?? true {
                let q = b
                // What is as far away as that is the first of it, but not its end.
                let x = max(q.frame.minX - p.x, p.x - q.frame.maxX, 0), y = max(q.frame.minY - p.y, p.y - q.frame.maxY, 0), ends = p.x > q.frame.maxX || p.y > q.frame.maxY
                if !q.frame.contains(p), ends ? x + y < far - 0.01 : x + y <= far + 0.01, x + y < best?.off ?? .infinity { best = (q, x + y) }
            }
            b.inside.forEach(look)
        }
        look(holds ?? top)
        return best?.box
    }
    /// What there is for a gesture under the rest of a finger, where there is nothing under its middle but what holds that or lies behind it: it may come down between two lines of one.
    private func near(_ p: CGPoint, _ f: UITouch, _ on: Box?, _ top: Box) -> Box? { near(p, f, on, top) { _ in true } }
    /// Whether a finger is that wide that one of UIKit's recognizers on these boxes hears of it, which it isn't on.
    func isNear(_ p: CGPoint, _ f: UITouch, _ top: Box, to boxes: [Box]) -> Bool {
        near(p, f, top.hit(p), top) { b in sequence(first: b, next: \.over).contains { b in boxes.contains { $0 === b } } } != nil
    }
    private func near(_ p: CGPoint, _ f: UITouch, _ on: Box?, _ top: Box, _ which: (Box) -> Bool) -> Box? {
        func ear(_ b: Box) -> Box? { sequence(first: b, next: \.over).first { $0 is PressBox || ($0 as? Marked).map { $0.name.hasSuffix("esture") && $0.env.isEnabled && !$0.isDeaf } == true || $0.isListened } }
        guard f.type == .direct, !(on is TextBox || on is PictureBox || on is HostedBox || on is ScrollNode.ScrollBox) else { return nil }
        let holds = on.flatMap(ear)
        var from = holds ?? top
        if var b = on, holds != nil {
            while let up = b.over, up.canvas === top.canvas { if let l = up as? Layered, !l.front, l.own !== b { from = l.own; break }; b = up }
        }
        let far = f._wide.map { $0 / 2 } ?? 20
        for (x, y) in [(0, -0.5), (0, 0.5), (-0.5, 0), (0.5, 0), (0, -1), (0, 1), (-1, 0), (1, 0)] as [(CGFloat, CGFloat)] {
            if let b = from.hit(CGPoint(x: p.x + x * far, y: p.y + y * far)), let e = ear(b), e !== holds, which(b) { return b }
        }
        return nil
    }
    /// A tap at a point of the canvas that this box is in.
    func tapped(_ p: CGPoint, from box: Box) -> Bool {
        let t = Touching(box, p, self)
        guard !t.over else { return false }
        t.go(.down, p)
        t.go(.up, p)
        if !t.over { held.append(t) }
        return true
    }
    func drags(_ far: CGFloat) -> Bool { fingers.values.contains { $0.drags(far) } }
    /// Whether one of UIKit's recognizers that sits around all this has to leave a finger to what has it here. A button leaves only those
    /// that drag to others, and a tap is the innermost's.
    func keeps(_ g: UIGestureRecognizer) -> Bool {
        guard g is UITapGestureRecognizer || g is UILongPressGestureRecognizer || type(of: g) == UIPanGestureRecognizer.self, let around = g.view, !(around is UIScrollView), around !== view, view.isDescendant(of: around) else { return false }
        guard g.delegate?.gestureRecognizer(g, shouldRecognizeSimultaneouslyWith: Self.ours) != true else { return false }
        return fingers.values.contains { $0.isTaken || !(g is UIPanGestureRecognizer) && $0.isPress || g is UITapGestureRecognizer && $0.mayTap }
    }
    /// What stands for all gestures of SwiftUI's where a delegate is asked about them
    private static let ours = UIGestureRecognizer()
    /// When this computer started, which a finger's time counts from.
    private static let birth = Date(timeIntervalSinceNow: -ProcessInfo.processInfo.systemUptime)
    /// Fingers that do the same at the same moment.
    func finger(_ all: Set<UITouch>, _ v: UIView, _ top: Box) {
        let all = all.sorted { $0._order < $1._order }
        func when(_ f: UITouch) -> Date { Self.birth.addingTimeInterval(f.timestamp) }
        var gone: [Touching] = []
        // What two of them make is told once, when both are where they are now.
        if all.first?.phase == .moved {
            for f in all { seconds[ObjectIdentifier(f)]?.second(f.location(in: v)) }
            for f in all { if let t = fingers[ObjectIdentifier(f)] { gone.append(t); t.go(.moved, f.location(in: v), when(f)) } }
            for f in all { if let t = seconds[ObjectIdentifier(f)], !gone.contains(where: { $0 === t }) { t.go(.moved, t.at, when(f)) } }
            return
        }
        if all.first?.phase == .began { return land(all.map { ($0, when($0)) }, v, top) }
        for f in all { finger(f, v, top, when(f)) }
    }
    /// The list itself, where no row of it is and somebody wants a menu there.
    private func empty(_ p: CGPoint, _ v: UIView) -> Box? {
        guard let list = (v as? HostingScrollView)?.node as? ListNode, list.meant(nil) != nil, !list.rows.contains(where: { $0.frame.contains(p) }) else { return nil }
        return list.boxes.first
    }
    /// What scrolls, for those around it, where nothing in it is under the finger.
    private func around(_ v: UIView) -> Box? { (v as? HostingScrollView)?.node?.boxes.first }
    private func land(_ all: [(UITouch, Date)], _ v: UIView, _ top: Box) {
        held.removeAll { $0.over }
        var new: [(Touching, CGPoint, Date)] = [], joined: [Touching] = []
        for (f, now) in all {
            let p = f.location(in: v), id = ObjectIdentifier(f)
            Touching.kind = f.type
            let row = ((v as? HostingScrollView)?.node as? ListNode)?.rows.first { $0.frame.contains(p) && (!$0.buttons.isEmpty || $0.menu != nil || $0.isOpen || ($0.node as? ListNode)?.meant($0) != nil) }
            guard let b = top.hit(p).flatMap({ beside(p, f, $0, top) ?? near(p, f, $0, top) ?? $0 }) ?? beside(p, f, nil, top) ?? near(p, f, nil, top) ?? row ?? empty(p, v) ?? around(v) else { continue }
            let with = fingers.values.first { $0.joins(p, b) }, t = Touching(b, p, self, home: v, row: row, late: (v as? UIScrollView)?.isScrollEnabled == true, now)
            if let with { seconds[id] = with; joined.append(with); t.isSecond() }
            // The second tap of two goes on with those that wait for it.
            for one in held { t.takes(one) }
            for other in fingers.values { t.shares(other) }
            fingers[id] = t
            new.append((t, p, now))
        }
        for (t, p, now) in new { t.go(.down, p, now) }
        for t in joined { t.go(.waited, t.at, all[0].1) }
    }
    private func finger(_ f: UITouch, _ v: UIView, _ top: Box, _ now: Date) {
        let p = f.location(in: v), id = ObjectIdentifier(f)
        switch f.phase {
        case .ended, .cancelled:
            if let first = seconds.removeValue(forKey: id) { first.second(nil); if !first.over { first.go(.moved, first.at, now) } }
            guard let t = fingers.removeValue(forKey: id) else { return }
            // It may lift somewhere else than where it was heard of last, and went there.
            if f.phase == .ended, t.isAway(p) { t.go(.moved, p, now) }
            t.go(f.phase == .ended ? .up : .cancelled, p, now)
            for (k, other) in seconds where other === t { seconds[k] = nil }
            if !t.over { held.append(t) }
        default: break
        }
    }
}
