@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// How what has changed gets there. The tree always says how things are to be in the end. What is still on its way is kept beside
// it, on the node or the box that it is of, and only who draws asks where it is now.
//
//   a change ── Batch ── the nodes asked again, and all put in its place ── stir()     what is elsewhere than before gets a `Flow`
//                                                                             │
//                                                        a new view ── Coming ┴ Leaving ── a view that is gone, kept until it is away

// MARK: Values of any kind

/// A value on its way whose kind only it knows.
class Moves {
    var isMoving: Bool { false }
    func now() -> Any { fatalError("a way of no kind") }
    /// False for a value of another kind.
    func go(to new: Any, _ e: EnvironmentValues, _ a: Animation?) -> Bool { false }
    /// From one value to another, if there is anything between them.
    static func from(_ old: Any, _ was: EnvironmentValues, to new: Any, _ e: EnvironmentValues, _ a: Animation) -> Moves? {
        if let s = old as? AnyShapeStyle { return from(s.own, was, to: new, e, a) }
        let w: Moves
        if let c = MovesInk.color(old, was) { w = MovesInk(c) }
        else if let g = MovesBlend.parts(old, was) { w = MovesBlend(g) }
        else if let m = MovesNet.net(old) { w = MovesNet(m, was) }
        else if let f = old as? MovesEffect.Made { w = MovesEffect(f) }
        else if let v = old as? any Animatable { func open<T: Animatable>(_ v: T) -> Moves { MovesOf(v) }; w = open(v) }
        else { return nil }
        return w.go(to: new, e, a) && w.isMoving ? w : nil
    }
}
final class MovesOf<T: Animatable>: Moves {
    private var value: T, flow: Flow<T.AnimatableData>
    init(_ v: T) { (value, flow) = (v, Flow(v.animatableData)) }
    override var isMoving: Bool { flow.isMoving }
    override func now() -> Any { var v = value; v.animatableData = flow.now(); return v }
    override func go(to new: Any, _ e: EnvironmentValues, _ a: Animation?) -> Bool { guard let new = new as? T else { return false }; value = new; flow.go(to: new.animatableData, a); return true }
}
/// What an effect makes of the place of a view, which is known only as it is drawn: both are made, and mixed by how far it is.
final class MovesEffect: Moves {
    typealias Made = (EmptyVisualEffect, GeometryProxy) -> any VisualEffect
    private var from: Made, to: Made, part = Flow(1.0)
    init(_ f: @escaping Made) { (from, to) = (f, f) }
    override var isMoving: Bool { part.isMoving }
    private static func mixed(_ a: @escaping Made, _ b: @escaping Made, _ p: Double) -> Made { { e, g in Mixed.of(a(e, g), b(e, g), CGFloat(p)) } }
    override func now() -> Any { let p = part.now(); return part.isMoving ? Self.mixed(from, to, p) : to }
    override func go(to new: Any, _ e: EnvironmentValues, _ a: Animation?) -> Bool {
        guard let new = new as? Made else { return false }
        if let a { let p = part.now(); if part.isMoving { from = Self.mixed(from, to, p) } else { from = to }; part = Flow(0); part.go(to: 1, a) }
        to = new
        return true
    }
}
/// An effect between two of one kind; of two kinds it is the second.
struct Mixed: VisualEffect, Affecting {
    let inner: any VisualEffect, affects: (name: String, values: [any Sendable])
    @MainActor static func of(_ a: any VisualEffect, _ b: any VisualEffect, _ p: CGFloat) -> any VisualEffect {
        guard let x = a as? any Affecting, let y = b as? any Affecting, x.affects.name == y.affects.name, x.affects.values.count == y.affects.values.count else { return b }
        return Mixed(inner: of(x.inner, y.inner, p), affects: (y.affects.name, zip(x.affects.values, y.affects.values).map { mix($0, $1, p) }))
    }
    private static func mix(_ a: any Sendable, _ b: any Sendable, _ p: CGFloat) -> any Sendable {
        func m(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * p }
        if let a = a as? CGFloat, let b = b as? CGFloat { return m(a, b) }
        if let a = a as? Double, let b = b as? Double { return a + (b - a) * Double(p) }
        if let a = a as? CGSize, let b = b as? CGSize { return CGSize(width: m(a.width, b.width), height: m(a.height, b.height)) }
        if let a = a as? Angle, let b = b as? Angle { return Angle(radians: a.radians + (b.radians - a.radians) * Double(p)) }
        if let a = a as? UnitPoint, let b = b as? UnitPoint { return UnitPoint(x: m(a.x, b.x), y: m(a.y, b.y)) }
        if let a = a as? Turn3, let b = b as? Turn3 { return Turn3(angle: Angle(radians: a.angle.radians + (b.angle.radians - a.angle.radians) * Double(p)), x: m(a.x, b.x), y: m(a.y, b.y), z: m(a.z, b.z), anchor: UnitPoint(x: m(a.anchor.x, b.anchor.x), y: m(a.anchor.y, b.anchor.y)), deep: m(a.deep, b.deep), perspective: m(a.perspective, b.perspective)) }
        return b
    }
}
/// One colour that becomes another.
final class MovesInk: Moves {
    private var flow: Flow<Color.Resolved.AnimatableData>
    init(_ c: Color.Resolved) { flow = Flow(c.animatableData) }
    override var isMoving: Bool { flow.isMoving }
    override func now() -> Any { Color(Color.Resolved(way: flow.now())) }
    override func go(to new: Any, _ e: EnvironmentValues, _ a: Animation?) -> Bool { guard let c = Self.color(new, e) else { return false }; flow.go(to: c.animatableData, a); return true }
    static func color(_ s: Any, _ e: EnvironmentValues) -> Color.Resolved? {
        switch s {
        case let c as Color: c.resolve(in: e)
        case let c as Color.Resolved: c
        case let s as AnyShapeStyle: color(s.own, e)
        case is Gradient, is AnyGradient, is LinearGradient, is RadialGradient, is EllipticalGradient, is AngularGradient, is MeshGradient, is Material: nil
        case let s as any ShapeStyle: { let d = e.dye(s); return d.blend == .normal && d.shadows.isEmpty ? d.color.map { Color.Resolved($0) } : nil }()
        default: nil
        }
    }
}
/// A gradient from point to point whose colours, places and points become others.
final class MovesBlend: Moves {
    typealias Stop = AnimatablePair<Color.Resolved.AnimatableData, CGFloat>
    private var stops: [Flow<Stop>], from: Flow<UnitPoint.AnimatableData>, to: Flow<UnitPoint.AnimatableData>
    init(_ g: (stops: [Stop], from: UnitPoint, to: UnitPoint)) { (stops, from, to) = (g.stops.map { Flow($0) }, Flow(g.from.animatableData), Flow(g.to.animatableData)) }
    override var isMoving: Bool { from.isMoving || to.isMoving || stops.contains { $0.isMoving } }
    override func now() -> Any {
        var a = UnitPoint.zero, b = UnitPoint.zero, all: [Gradient.Stop] = []
        (a.animatableData, b.animatableData) = (from.now(), to.now())
        for i in stops.indices { let s = stops[i].now(); all.append(Gradient.Stop(color: Color(Color.Resolved(way: s.first)), location: s.second)) }
        return LinearGradient(stops: all, startPoint: a, endPoint: b)
    }
    override func go(to new: Any, _ e: EnvironmentValues, _ a: Animation?) -> Bool {
        guard let g = Self.parts(new, e), g.stops.count == stops.count else { return false }
        from.go(to: g.from.animatableData, a); to.go(to: g.to.animatableData, a)
        for i in stops.indices { stops[i].go(to: g.stops[i], a) }
        return true
    }
    static func parts(_ s: Any, _ e: EnvironmentValues) -> (stops: [Stop], from: UnitPoint, to: UnitPoint)? {
        func of(_ g: Gradient, _ a: UnitPoint, _ b: UnitPoint) -> (stops: [Stop], from: UnitPoint, to: UnitPoint) { (g.stops.map { AnimatablePair($0.color.resolve(in: e).animatableData, $0.location) }, a, b) }
        switch s {
        case let s as AnyShapeStyle: return parts(s.own, e)
        case let g as LinearGradient: return of(g.gradient.shown(e), g.from, g.to)
        case let g as Gradient: return of(g, .top, .bottom)
        case let g as AnyGradient: return of(g.shown(e), .top, .bottom)
        default: return nil
        }
    }
}
/// Words that become others: the same ones in other letters go there letter by letter, and any others fade into each other.
class MovesPart: Moves {
    private var flow = Flow(0.0)
    let began = Frame.time
    init(_ a: Animation) { super.init(); flow.go(to: 1, a) }
    override var isMoving: Bool { flow.isMoving }
    var part: CGFloat { CGFloat(flow.now()) }
}
class MovesWords: MovesPart {
    let text: NSAttributedString, lines: TextLines, spot: CGRect, env: EnvironmentValues
    @MainActor init(_ b: TextBox, _ e: EnvironmentValues, _ a: Animation) { (text, lines) = b.drawn(b.proposal); (spot, env) = (b.spot, e); super.init(a) }
    /// The same words in letters between the two sizes and weights, as far apart as is between the two.
    @MainActor func between(_ new: NSAttributedString, _ k: CGFloat, _ e: EnvironmentValues) -> NSAttributedString? {
        guard text.string == new.string, new.length > 0 else { return nil }
        let m = NSMutableAttributedString(attributedString: new)
        for i in 0..<new.length {
            let a = text.attributes(at: i, effectiveRange: nil), b = new.attributes(at: i, effectiveRange: nil), one = NSRange(location: i, length: 1)
            let x = a[.font] as? UIFont ?? env.words, y = b[.font] as? UIFont ?? e.words
            let size = x.pointSize + (y.pointSize - x.pointSize) * k
            if x.weight != y.weight, x.system == .usual, y.system == .usual, y.familyName == UIFont.systemFont(ofSize: 12).familyName { m.addAttribute(.font, value: UIFont.systemFont(ofSize: size, weight: UIFont.Weight(css: x.cssWeight + (y.cssWeight - x.cssWeight) * k)), range: one) }
            else if x.pointSize != y.pointSize { m.addAttribute(.font, value: y.withSize(size), range: one) }
            let p = CGFloat(number(a[.tracking]) ?? number(a[.kern]) ?? 0), q = CGFloat(number(b[.tracking]) ?? number(b[.kern]) ?? 0)
            if p != q { m.addAttribute(a[.tracking] == nil ? .kern : .tracking, value: p + (q - p) * k, range: one) }
            // In colours of their own, or in that of all the words where they have none.
            func ink(_ v: Any?, _ e: EnvironmentValues) -> Color.Resolved? { (v as? UIColor).map { Color(uiColor: $0).resolve(in: e) } ?? MovesInk.color(ForegroundStyle(), e) }
            let old = a[.foregroundColor], ours = b[.foregroundColor]
            if old != nil || ours != nil, let c = ink(old, env), let d = ink(ours, e), c != d { m.addAttribute(.foregroundColor, value: UIColor(cgColor: Color.Resolved.between(c, d, Float(k)).cgColor), range: one) }
        }
        return m
    }
    /// What stays together on a line before and after goes from the one place to the other; `from` and `to` are where the texts are.
    @MainActor func pieces(_ new: TextLines, _ from: CGPoint, _ to: CGPoint, _ k: CGFloat) -> [(range: NSRange, at: CGPoint)] {
        var out: [(range: NSRange, at: CGPoint)] = []
        // The last of the letters that a cut text still shows.
        func end(_ l: TextLines, _ i: Int) -> Int {
            l.lines[i].gone?.lowerBound ?? l.lines[i].range.upperBound
        }
        for (i, a) in lines.lines.enumerated() {
            for (j, b) in new.lines.enumerated() {
                let low = max(a.range.lowerBound, b.range.lowerBound), high = min(end(lines, i), end(new, j))
                guard low < high else { continue }
                func left(_ l: TextLines) -> CGFloat { l.parts(low..<high).map(\.from).min() ?? l.pens[low] }
                let x = from.x + a.x + left(lines), y = from.y + a.baseline
                out.append((NSRange(location: low, length: high - low), CGPoint(x: x + (to.x + b.x + left(new) - x) * k, y: y + (to.y + b.baseline - y) * k)))
            }
        }
        return out
    }
}
extension UIFont.Weight {
    /// By the number that font files have for it.
    init(css w: CGFloat) {
        let all: [(CGFloat, CGFloat)] = [(100, -0.8), (200, -0.6), (300, -0.4), (400, 0), (500, 0.23), (600, 0.3), (700, 0.4), (800, 0.56), (900, 0.62)], i = max(1, all.firstIndex { $0.0 >= w } ?? all.count - 1), a = all[i - 1], b = all[i]
        self.init(rawValue: a.1 + (b.1 - a.1) * (w - a.0) / (b.0 - a.0))
    }
}
/// Digits that roll: whatever animation it is made with, each other one comes from below with a spring of its own, a little after the one
/// before it, and pushes the old one out at the top. New ones come where they are to be, and those that stay go there as the animation says.
final class MovesDigits: MovesWords {
    let down: Bool
    /// For each letter of the new words the place it had among the old ones, if it was there; and for each old one whether it stays.
    let from: [Int?], stays: [Bool]
    /// How many others come, or go, before each.
    private let coming: [Int], going: [Int]
    @MainActor init(_ b: TextBox, _ e: EnvironmentValues, _ a: Animation, _ new: String, down: Bool) {
        let old = Array(b.string.string.utf16), now = Array(new.utf16)
        var long = [[Int]](repeating: [Int](repeating: 0, count: now.count + 1), count: old.count + 1), from = [Int?](repeating: nil, count: now.count), stays = [Bool](repeating: false, count: old.count), i = 0, k = 0
        // As many as can stay in their order, the first ones sooner than others.
        for i in old.indices.reversed() { for k in now.indices.reversed() { long[i][k] = old[i] == now[k] ? long[i + 1][k + 1] + 1 : max(long[i + 1][k], long[i][k + 1]) } }
        while i < old.count, k < now.count {
            if old[i] == now[k] { (from[k], stays[i]) = (i, true); i += 1; k += 1 } else if long[i + 1][k] >= long[i][k + 1] { i += 1 } else { k += 1 }
        }
        func before(_ others: [Bool]) -> [Int] { var n = 0; return others.map { let at = n; if $0 { n += 1 }; return at } }
        (self.down, self.from, self.stays, coming, going) = (down, from, stays, before(from.map { $0 == nil }), before(stays.map { !$0 }))
        super.init(b, e, a)
    }
    private var age: Double { Frame.time - began }
    override var isMoving: Bool { let m = age < 0.11 * Double(max(coming.last ?? 0, going.last ?? 0)) + 0.9; if m { Frame.moves = true }; return super.isMoving || m }
    /// How far the letter there has come, or gone, and how much of it is to be seen.
    func way(_ i: Int, new: Bool) -> (part: CGFloat, share: CGFloat) {
        let t = age - 0.11 * Double((new ? coming : going)[i])
        guard t > 0 else { return (0, 0) }
        return (CGFloat(Spring(response: 0.34, dampingRatio: 0.55).value(target: 1.0, initialVelocity: 0, time: t)), CGFloat(min(1, Spring(response: 0.5, dampingRatio: 1).value(target: 1.0, initialVelocity: 0, time: t))))
    }
}
/// A picture, or a symbol, that becomes another.
class MovesPicture: MovesPart {
    let image: Image, size: CGSize, env: EnvironmentValues
    @MainActor init(_ b: PictureBox, _ e: EnvironmentValues, _ a: Animation) { (image, size, env) = (b.image, b.spot.size, e); super.init(a) }
    private var last: CGFloat = 0
    private var isSymbol: Bool { switch image.own { case .symbol: return true; case .ui(let u): return u.symbolName != nil; default: return false } }
    /// Apple's symbols follow a slow animation for half a second, stand still then, and are the others at its end.
    override var part: CGFloat { if Frame.time - began <= 0.5 || !isMoving || !isSymbol { last = super.part }; return last }
}
/// A symbol that goes as another one comes.
final class SwapsSymbol: MovesPicture {
    let swap: SymbolSwap
    @MainActor init(_ b: PictureBox, _ e: EnvironmentValues, _ c: SymbolCall, to new: String?) { swap = SymbolSwap(c.effect, c.options, from: b.image.symbolName, to: new); super.init(b, e, .default) }
    override var isMoving: Bool { MainActor.assumeIsolated { !swap.isOver } }
}
extension Color.Resolved {
    init(_ c: CGColor) { self = Color(cgColor: c).resolve(in: EnvironmentValues()) }
}

extension Node {
    /// The ways of what a view of this node says, by the place of each among its values: those that go on, turned to the new value, and new ones.
    final func set(_ i: Int, from old: Any, _ was: EnvironmentValues, to new: Any, _ e: EnvironmentValues) {
        guard let host else { return }
        let a = host.motion(for: self)
        if let w = ways?[i] { if !w.go(to: new, e, a) || !w.isMoving { ways![i] = nil; if ways!.isEmpty { ways = nil } } }
        else if let a, let w = Moves.from(old, was, to: new, e, a) { if ways == nil { ways = [:] }; ways![i] = w }
    }
    final var isStirred: Bool { ways != nil || host?.stirs == true }
    /// A value as it is now on its way.
    final func now<T>(_ i: Int, _ v: T) -> T {
        guard let w = ways?[i] else { return v }
        let n = w.now()
        if !w.isMoving { ways![i] = nil; if ways!.isEmpty { ways = nil } }
        return n as? T ?? v
    }
    final func now(_ all: [Any]) -> [Any] { ways == nil ? all : all.enumerated().map { now($0, $1) } }
}

// MARK: What modifies on the way

/// An app's own effect: what is inside goes through a projection that depends on its size.
final class Effected: Around, Drawn {
    let of: any GeometryEffect
    init(_ e: any GeometryEffect, _ own: Box, _ n: Node) { of = e; super.init(own, n) }
    private var solid: CATransform3D {
        func now<E: GeometryEffect>(_ e: E) -> ProjectionTransform { (node?.now(0, e) ?? e).effectValue(size: frame.size) }
        let o = onPixels.origin
        return CATransform3DMakeTranslation(-o.x, -o.y, 0).then(now(of).solid).then(CATransform3DMakeTranslation(o.x, o.y, 0))
    }
    override func place(_ g: Ground) { own.put(onPixels.origin, proposal, g, by: self) }
    override var isBending: Bool { node?.ways?.values.contains { $0.isMoving } == true }
    func look(_ pen: Pen) { turn3(solid, pen) }
    override func inner(_ p: CGPoint) -> CGPoint? { p.before(mirrored(solid)) }
    override var turns: Bool { !(of is any Unheard) }
    override var turning3: CATransform3D? { mirrored(solid) }
}

// MARK: The same thing in two places

struct MatchName: Hashable { let id: AnyHashable, space: Namespace.ID }
/// One of several that show the same thing: the source says where it is, and the others are there too.
final class Matching: Around {
    let name: MatchName, parts: MatchedGeometryProperties, anchor: UnitPoint, isSource: Bool
    private var ground: Ground?
    init(_ v: [Any], _ own: Box, _ n: Node) {
        (name, parts, anchor, isSource) = (MatchName(id: v[0] as! AnyHashable, space: v[1] as! Namespace.ID), v[2] as! MatchedGeometryProperties, v[3] as! UnitPoint, v[4] as! Bool)
        super.init(own, n)
    }
    override func place(_ g: Ground) { ground = g; super.place(g); node?.host?.matches(self) }
    /// Follows the source, in what it was said to follow it in.
    func follow(_ r: CGRect) {
        guard !isSource, let ground else { return }
        let p = parts.contains(.size) ? ProposedViewSize(r.size) : proposal, s = own.size(p)
        let at = parts.contains(.position) ? CGPoint(x: r.minX + (r.width - s.width) * anchor.x, y: r.minY + (r.height - s.height) * anchor.y) : own.spot.origin
        own.put(at, p, ground, by: self)
    }
    /// It and all in it come from the place of another one, or go there.
    func each(_ of: CGRect, _ to: CGRect, _ f: (Box, CGRect) -> Void) {
        guard of.width > 0, of.height > 0 else { return }
        let (x, y) = (to.width / of.width, to.height / of.height)
        func visit(_ b: Box) {
            let r = b.spot
            f(b, CGRect(x: to.minX + (r.minX - of.minX) * x, y: to.minY + (r.minY - of.minY) * y, width: r.width * x, height: r.height * y))
            for one in b.inside where one.canvas === canvas { visit(one) }
        }
        visit(self)
    }
}

// MARK: Places

/// Where a box was before all was put in its place again, or where the one was that it takes the place of.
final class Past {
    let at: CGRect, coming: Coming?, going: Going?
    weak var canvas: Board?
    let reach: Reach?
    init(_ r: CGRect, _ c: Board?, _ coming: Coming?, _ going: Going?, _ reach: Reach?) { (at, canvas, self.coming, self.going, self.reach) = (r, c, coming, going, reach) }
}
/// The way of a box from one place to another.
final class Going {
    typealias Place = CGRect.AnimatableData
    var flow: Flow<Place>
    init(_ r: CGRect) { flow = Flow(r.animatableData) }
    /// What is to be here in something that is on its way goes along with it: as far from it now as in the end.
    init(_ r: CGRect, with g: Going, of room: CGRect) {
        let d = CGRect(x: r.minX - room.minX, y: r.minY - room.minY, width: 0, height: 0).animatableData, own = r.animatableData
        flow = g.flow.changed { Place(($0 + d).first, own.second) }
    }
    var now: CGRect { var r = CGRect.zero; r.animatableData = flow.now(); return r }
}

/// How far a background goes on under the edges of the screen: that changes on its way too, and not as the view itself does.
final class Reach {
    private var flow: Flow<CGRect.AnimatableData>
    private(set) var end: CGRect
    init(_ d: CGRect) { (end, flow) = (d, Flow(d.animatableData)) }
    var now: CGRect { var r = CGRect.zero; r.animatableData = flow.now(); return r }
    /// Where it is put it says how far it is to be; who stirs says then how it gets there, if anything stirs.
    func put(_ d: CGRect) { end = d }
    func moved(_ goes: Bool, _ a: Animation?) { if goes { flow.go(to: end.animatableData, a) } else if flow.goal != end.animatableData { flow = Flow(end.animatableData) } }
}

// MARK: Coming and going

extension AnyTransition {
    /// The parts of it that move a view as a whole, each with an animation of its own if it has one; those that are modifiers are in the tree.
    func parts(goes: Bool, _ a: Animation?) -> [(how: Own, by: Animation?)] {
        switch own {
        case .both(let x, let y): x.parts(goes: goes, a) + y.parts(goes: goes, a)
        case .sides(let come, let go): (goes ? go : come).parts(goes: goes, a)
        case .timed(let t, let own): t.parts(goes: goes, own)
        case .identity: []
        default: [(own, a)]
        }
    }
    /// What it says as modifiers, if it does: a view that it is around has them from the start.
    var isMade: Bool {
        switch own {
        case .modifiers, .custom, .blurReplace: true
        case .both(let x, let y), .sides(let x, let y): x.isMade || y.isMade
        case .timed(let t, _): t.isMade
        default: false
        }
    }
    /// Whether it needs no animation to be seen, as those of symbols.
    var goesAlone: Bool {
        switch own {
        case .custom(let t): t is SymbolEffectTransition
        case .both(let x, let y), .sides(let x, let y): x.goesAlone || y.goesAlone
        case .timed(let t, _): t.goesAlone
        default: false
        }
    }
    /// The view with those modifiers, as they are while it comes, is there or goes.
    @MainActor func around(_ v: any View, _ phase: TransitionPhase) -> any View {
        switch own {
        case .both(let x, let y): return y.around(x.around(v, phase), phase)
        // Both sides, each still as long as the other one moves, so that it is the same view all the time.
        case .sides(let come, let go): return go.around(come.around(v, phase == .willAppear ? phase : .identity), phase == .didDisappear ? phase : .identity)
        case .timed(let t, _): return t.around(v, phase)
        case .modifiers(let away, let there):
            guard let m = (phase == .identity ? there : away) as? any ViewModifier else { return v }
            func open<M: ViewModifier>(_ m: M) -> any View { AnyView(v).modifier(m) }
            return open(m)
        case .custom(let t):
            func open<T: Transition>(_ t: T) -> any View { t.body(content: PlaceholderContentView<T>(), phase: phase).holding(v) }
            return open(t)
        case .blurReplace: return AnyTransition(BlurReplaceTransition(configuration: .downUp)).around(v, phase)
        default: return v
        }
    }
    /// The one that is said by a view, whatever kind it has.
    static func of(_ v: Any) -> AnyTransition { if let t = v as? AnyTransition { return t }; if let t = v as? any Transition { func open<T: Transition>(_ t: T) -> AnyTransition { AnyTransition(t) }; return open(t) }; return .opacity }
}
/// A view that comes or goes as its transition says.
final class Coming {
    let goes: Bool
    private var parts: [(how: AnyTransition.Own, flow: Flow<Double>)]
    init(_ all: [(how: AnyTransition.Own, by: Animation?)], goes: Bool) {
        self.goes = goes
        parts = all.map { one in var f = Flow(goes ? 1.0 : 0); f.go(to: goes ? 0 : 1, one.by); return (one.how, f) }
    }
    /// One that was on its way in goes out from where it is, and the other way round.
    init(back old: Coming, _ a: Animation?) { goes = !old.goes; let to = goes ? 0.0 : 1; parts = old.parts.map { var f = $0.flow; f.go(to: to, a); return ($0.how, f) } }
    var isMoving: Bool { parts.contains { $0.flow.isMoving } }
    /// It makes it larger, or smaller, and is under way.
    var bends: Bool { parts.contains { if case .scale = $0.how { true } else { false } } && isMoving }
    /// How it lies on the plane now.
    @MainActor func way(_ b: Box) -> CGAffineTransform { var p = Pen?.none; return lies(b, &p) }
    var glass: GlassWay? { for p in parts { if case .glass(let g) = p.how { return g } }; return nil }
    @MainActor func look(_ b: Box, _ pen: Pen, _ body: (Pen) -> Void) {
        var own = Optional(pen)
        let t = lies(b, &own), pen = own!
        guard pen.fade > 0, abs(t.a) > 1e-4 else { return }
        if t == .identity { return body(pen) }
        pen.list.save()
        pen.list.transform(t)
        body(pen)
        pen.list.restore()
    }
    @MainActor private func lies(_ b: Box, _ pen: inout Pen?) -> CGAffineTransform {
        var t = CGAffineTransform.identity
        let r = b.frame
        func move(_ e: Edge, _ k: CGFloat) {
            let left = e == .leading && !b.turned || e == .trailing && b.turned
            t = t.concatenating(CGAffineTransform(translationX: e == .top || e == .bottom ? 0 : left ? -r.width * k : r.width * k, y: e == .top ? -r.height * k : e == .bottom ? r.height * k : 0))
        }
        for i in parts.indices {
            let p = CGFloat(parts[i].flow.now()), left = 1 - p
            switch parts[i].how {
            case .opacity: pen?.fade *= max(0, min(1, p))
            case .scale(let s, let at): let k = s + (1 - s) * p, o = r.at(at); t = t.concatenating(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: o.x * (1 - k), ty: o.y * (1 - k)))
            case .move(let e): move(e, left)
            case .slide: move(goes ? .trailing : .leading, left)
            case .push(let e): move(goes ? [.leading: .trailing, .trailing: .leading, .top: .bottom, .bottom: .top][e]! : e, left); pen?.fade *= max(0, min(1, p))
            case .offset(let s): t = t.concatenating(CGAffineTransform(translationX: s.width * left, y: s.height * left))
            case .glass(let g):
                // Out of another it comes from a fifth of its size, and only what lies on it is pale. Out of nothing all of it is, and a little larger.
                let k = g.isNear ? 0.2 + 0.8 * p : 1 + 0.2 * left
                t = t.concatenating(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: r.midX * (1 - k) + g.way.width * left, ty: r.midY * (1 - k) + g.way.height * left))
                if !g.isNear { pen?.fade *= max(0, min(1, p * p * p)) }
                pen?.onGlass = (g.isNear ? max(0, min(1, p)) : 1, max(0, 9 * left))
            default: break
            }
        }
        return t
    }
}
/// A view that isn't in the tree any more, and is seen until it is away.
@MainActor final class Leaving {
    let node: Node, boxes: [Box], slot: AnyHashable?
    /// Who it was one of: the node above it, and the box that had put it.
    weak var up: Node?
    private weak var over: Node?
    private let kind: ObjectIdentifier?
    init(_ n: Node, _ b: [Box], _ slot: AnyHashable?, from up: Node) {
        var put = b.first?.over
        // One with another id is another view: it was where all of it is.
        if let m = put as? Marked, m.name == "id", m.node === up { put = m.over }
        (node, boxes, self.slot, self.up, over) = (n, b, slot, up, put?.node)
        kind = put.map { ObjectIdentifier(type(of: $0)) }
    }
    /// Whether it was put by this one, or by the one that has its place now.
    func was(in b: Box?) -> Bool { guard let kind else { return b == nil }; guard let b, over != nil else { return false }; return b.node === over && ObjectIdentifier(type(of: b)) == kind }
}

extension Box {
    /// How it comes and goes: as said on it, or on what is in it as far as that is one view.
    final var transition: AnyTransition {
        var at: Box? = self
        while let b = at { if let m = b as? Marked, m.name == "transition" { return AnyTransition.of(m.values[0]) }; at = (b as? Around)?.own }
        return .opacity
    }
    /// Tells what puts modifiers around it for its transition.
    final func phase(_ p: TransitionPhase) {
        var at: Box? = self
        while let b = at { if let m = b as? Marked, m.name == "transition" { (m.node as? any Phased)?.phase(p); return }; at = (b as? Around)?.own }
    }
}
extension Node {
    /// Whether it, or what it is all that is seen of, is new to a tree that something moves.
    final var isComing: Bool { comes(alone: false) }
    final func comes(alone: Bool) -> Bool {
        guard let host, host.isBusy else { return false }
        var at = self
        while let up = at.up { if up.born != host.turn { return !host.isWaking && (host.motion(for: up) != nil || alone && !host.isStill(for: up)) }; if !up.passes(at) { return false }; at = up }
        return false
    }
    /// One under it is no longer among its views: out of the tree at once, or along its transition.
    final func lose(_ kid: Node, _ slot: AnyHashable? = nil) {
        guard let host, let boxes = kid.old?.filter({ $0.canvas != nil }), !boxes.isEmpty, host.isBusy, !gone else { return kid.end() }
        let a = host.motion(for: self)
        var wait = 0.0, some = false
        for b in boxes {
            let t = b.transition, parts = b.ways(goes: true, a)
            let alone = t.goesAlone && !host.isStill(for: self)
            guard parts.contains(where: { $0.by != nil }) || t.isMade && (a != nil || alone) else { continue }
            some = true
            b.coming = b.coming.map { Coming(back: $0, a) } ?? Coming(parts, goes: true)
            wait = max(wait, parts.map { $0.by?.rests ?? 0 }.max() ?? 0, a?.rests ?? 0, alone ? 0.2 : 0)
        }
        guard some else { return kid.end() }
        for b in boxes { b.phase(.didDisappear) }
        host.leave(Leaving(kid, boxes, slot, from: self), wait)
    }
    /// The view that is just going from this place and is wanted there again.
    final func back(_ slot: AnyHashable?, _ kind: Any.Type) -> Node? {
        guard let host, !host.leaving.isEmpty, let i = host.leaving.firstIndex(where: { $0.up === self && $0.slot == slot && $0.node.kind == ObjectIdentifier(kind) }) else { return nil }
        let l = host.leaving.remove(at: i), a = host.motion(for: self)
        for b in l.boxes { b.coming = b.coming.flatMap { let c = Coming(back: $0, a); return c.isMoving ? c : nil } }
        for b in l.boxes { b.phase(.identity) }
        return l.node
    }
}
/// A node that has something around its view for each part of a transition.
@MainActor protocol Phased: Node { func phase(_ p: TransitionPhase) }
