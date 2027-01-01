@_spi(Reflection) import Swift

// The node of each view that the module draws itself: those that only hold others, the stacks, and what has nothing inside.

// MARK: Holding others

extension Node {
    /// What `f` makes of a value whose own properties (`@State`, `@Environment`…) are kept in `slots`; what it reads is watched.
    final func ask<T, R>(_ value: inout T, _ slots: inout [AnyObject?], _ f: (T) -> R) -> R {
        var i = 0
        let kept = Kept_.of(T.self)
        if !kept.isEmpty { withUnsafeMutableBytes(of: &value) { if let base = $0.baseAddress { Kept_.install(kept, base, self, &slots, &i) } } }
        let v = value
        var out: R?
        Reading.by(self) { withObservationTracking { out = f(v) } onChange: { [weak self] in self?.changedFromAnywhere() } }
        host?.bodies += 1
        return out!
    }
    final func growAny(_ old: Node?, _ v: any View, _ env: EnvironmentValues) -> Node { func open<V: View>(_ v: V) -> Node { grow(old, v, env, self) }; return open(v) }
}

/// A view whose place another one takes, whatever kind it is.
final class PassNode<V: View>: OneNode {
    let of: (V, Node) -> (any View)?
    init(_ up: Node?, _ host: Host?, _ env: EnvironmentValues, _ of: @escaping (V, Node) -> (any View)?) { self.of = of; super.init(V.self, up, host, env) }
    private var view: V?
    override var comesAndGoes: Bool { V.self is any MayChange.Type }
    override var opens: Bool { comesAndGoes && isAlone }
    override var isLoose: Bool { V.self == AnyView.self }
    override var outer: Node? { guard let of = (V.self as? any Given_.Type)?.to else { return nil }; return ups().dropFirst().first { ($0 as? any Modifying)?.by == of } }
    override func take(_ v: Any, _ env: EnvironmentValues) { (view, self.env) = (v as? V, env); waiting = false; again() }
    override func ended() { view = nil }
    override func joins(_ kid: Node) -> Bool { true }
    override func again() {
        guard let view else { return }
        // What a closure of it reads is watched, as in a body.
        var inner: (any View)?
        Reading.by(self) { withObservationTracking { inner = of(view, self) } onChange: { [weak self] in self?.changedFromAnywhere() } }
        if let inner { kid = growAny(kid, inner, env) } else if let old = kid { lose(old); kid = nil; reshaped() }
    }
}
/// What a modifier of this type is given.
protocol Given_ { static var to: ObjectIdentifier { get } }
extension _ViewModifier_Content: Given_ { static var to: ObjectIdentifier { ObjectIdentifier(M.self) } }
@MainActor protocol Modifying: Node { var by: ObjectIdentifier { get } }
/// What it has in it may be another view, or none.
protocol MayChange {}
extension AnyView: MayChange {}
extension Optional: MayChange {}
extension AnyView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, _ in v.own } } }
extension Given: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, _ in v.own.own } } }
extension _ViewModifier_Content: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, _ in v.own.own } } }
extension PlaceholderContentView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { _, n in n.env[told: "placeholder"]?.first as? any View } } }
extension Optional: Grown where Wrapped: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, _ in v } } }
extension Group: Grown where Content: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, _ in v.content } } }
extension EmptyView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { Node(Self.self, up, host, env) } }

/// The same view as before isn't asked for again.
extension EquatableView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { EqualNode<Content>(Self.self, up, host, env) } }
final class EqualNode<Content: Equatable & View>: OneNode {
    private var last: Content?
    override func joins(_ kid: Node) -> Bool { true }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let new = (v as! EquatableView<Content>).content, old = self.env
        self.env = env
        if let last, last == new, old.stamp == env.stamp { return }
        last = new
        kid = grow(kid, new, env, self)
    }
}
extension _ConditionalContent: Grown where A: View, B: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { EitherNode<A, B>(Self.self, up, host, env) } }
final class EitherNode<A: View, B: View>: OneNode {
    private var first: Bool?
    override func joins(_ kid: Node) -> Bool { true }
    override var comesAndGoes: Bool { true }
    override var opens: Bool { isAlone }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        self.env = env
        switch (v as! _ConditionalContent<A, B>).storage {
        case .trueContent(let a): if first == false { drop(false) }; first = true; kid = grow(kid ?? back(true, A.self), a, env, self)
        case .falseContent(let b): if first == true { drop(true) }; first = false; kid = grow(kid ?? back(false, B.self), b, env, self)
        }
    }
    private func drop(_ side: Bool) { if let kid { lose(kid, side); reshaped() }; kid = nil }
}
extension TupleView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { TupleNode<T>(Self.self, up, host, env) } }
final class TupleNode<T>: SomeNode {
    override func take(_ v: Any, _ env: EnvironmentValues) {
        self.env = env
        let value = (v as! TupleView<T>).value
        var parts: [any View] = []
        withUnsafeBytes(of: value) { bytes in
            guard let p = bytes.baseAddress else { return }
            for one in _Shape.of(T.self).fields { if let one = _value(one.type, at: p + one.at) as? any View { parts.append(one) } }
        }
        for (i, one) in parts.enumerated() { if i < all.count { all[i] = growAny(all[i], one, env) } else { all.append(growAny(nil, one, env)) } }
    }
}
extension ForEach: Grown where Content: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { (Data.self as? any FromViews.Type)?.node(up, host, env) ?? EachNode<Data, ID, Content>(Self.self, up, host, env) } }
protocol Modified { associatedtype Content: View; var content: Content { get }; var name: String { get }; var values: [Any] { get } }
extension Kept: Modified {}
final class EachNode<Data: RandomAccessCollection, ID: Hashable, Content: View>: SomeNode, Sleeper {
    private struct Name: Hashable { let id: ID, nth: Int }
    private var view: ForEach<Data, ID, Content>?, known: [Name: Node] = [:], order: [Name] = [], elements: [Data.Element] = []
    /// Which elements those in `all` are of.
    private(set) var awake: [Int] = []
    /// In a lazy container: an element has a node once it has been in sight.
    private lazy var late = lazyAbove != nil
    override var comesAndGoes: Bool { true }
    override var opens: Bool { isAlone }
    private(set) var sleeping: [LateBox] = []
    private var guesses: [(p: ProposedViewSize, size: CGSize)] = []
    /// The names of what it shows, for whoever scrolls to one or picks one.
    var ids: [AnyHashable] { order.map { AnyHashable($0.id) } }
    func id(at i: Int) -> AnyHashable { AnyHashable(order[i].id) }
    func place(of id: AnyHashable) -> Int? { if let id = id.base as? ID { order.firstIndex { $0.id == id } } else { order.firstIndex { AnyHashable($0.id) == id } } }
    /// One that has no view yet may have been given a name by `id(_:)`.
    func sleeper(called id: AnyHashable) -> Int? {
        guard let view, Content.self is any Modified.Type, known.count < order.count else { return nil }
        return order.indices.first { i in
            guard known[order[i]] == nil else { return false }
            var v: any View = view.content(elements[i])
            while let one = v as? any Modified { if one.name == "id", one.values.first as? AnyHashable == id { return true }; v = one.content }
            return false
        }
    }
    /// The numbers of a range that never changes are no names.
    var isNamed: Bool { view?.unnamed != true }
    override func take(_ v: Any, _ env: EnvironmentValues) { view = (v as! ForEach<Data, ID, Content>); self.env = env; waiting = false; again() }
    private func made(_ one: Data.Element, _ old: Node?) -> Node {
        var content: Content?
        Reading.by(self) { withObservationTracking { content = view!.content(one) } onChange: { [weak self] in self?.changedFromAnywhere() } }
        return grow(old, content!, env, self)
    }
    override func again() {
        guard let view else { return }
        var fresh: [Name: Node] = [:], names: [Name] = [], count: [ID: Int] = [:], all: [Node] = []
        elements = Array(view.data)
        let had = awake.map { order[$0] }
        awake = []
        for (i, one) in elements.enumerated() {
            let id = view.id(one), nth = count[id, default: 0], name = Name(id: id, nth: nth)
            count[id] = nth + 1
            names.append(name)
            let old = known.removeValue(forKey: name)
            guard !late || old != nil else { continue }
            let n = made(one, old ?? back(AnyHashable(name), Content.self))
            fresh[name] = n; all.append(n); awake.append(i)
        }
        // One at least has its view: the others are taken to be as long.
        if late, all.isEmpty, let first = elements.first { let n = made(first, nil); fresh[names[0]] = n; all = [n]; awake = [0] }
        for name in had.reversed() { if let gone = known[name] { lose(gone, AnyHashable(name)) } }
        let moved = names != order || all.count != self.all.count || !zip(all, self.all).allSatisfy { $0 === $1 }
        (known, order, self.all) = (fresh, names, all)
        if moved { reshaped() }
    }
    func wake(_ late: [Int]) {
        let late = late.filter { order.indices.contains($0) && known[order[$0]] == nil }
        guard !late.isEmpty else { return }
        host?.isWaking = true
        defer { host?.isWaking = false }
        for i in late { known[order[i]] = made(elements[i], nil) }
        awake = (awake + late).sorted()
        all = awake.map { known[order[$0]]! }
        reshaped()
    }
    func node(at i: Int) -> Node? { order.indices.contains(i) ? known[order[i]] : nil }
    override func makeBoxes() -> [Box] {
        (sleeping, guesses) = ([], [])
        guard late, all.count < order.count else { return all.flatMap(\.boxes) }
        var out: [Box] = [], next = 0
        let most = isInRow ? order.count : 1
        func sleep(until i: Int) { while next < i { let b = LateBox(next, min(most, i - next), self); sleeping.append(b); out.append(b); next += b.count } }
        for (i, n) in zip(awake, all) { sleep(until: i); out += n.boxes; next = i + 1 }
        sleep(until: order.count)
        return out
    }
    func guess(_ p: ProposedViewSize) -> CGSize {
        if let g = guesses.first(where: { $0.p == p }) { return g.size }
        var sum = CGSize.zero, n: CGFloat = 0, widest = CGSize.zero
        for one in all.prefix(60) { for b in one.boxes { let late = b.core as? LateBox, s = late?.one(p) ?? b.size(p), k = CGFloat(late?.count ?? 1); sum.width += k * s.width; sum.height += k * s.height; n += k; widest = CGSize(width: max(widest.width, s.width), height: max(widest.height, s.height)) } }
        let along = lazyAbove?.lazyAxis ?? .vertical
        var size = widest
        if n > 0 { size[along] = along == .vertical ? sum.height / n : sum.width / n }
        guesses.append((p, size))
        return size
    }
    override func ended() { view = nil; (known, elements, order, sleeping, awake) = ([:], [], [], [], []) }
}
extension Named {
    /// What a picker or a list takes a view for that has no tag: its name, or else its place. In `ForEach(3..<9)` a 4 is the fifth, 7.
    func picked(at i: Int) -> AnyHashable { isNamed ? id(at: i) : AnyHashable(i) }
}
/// Elements with names: `node(at:)` is nil for one that hasn't been in sight.
@MainActor protocol Named: Node {
    var ids: [AnyHashable] { get }
    func id(at i: Int) -> AnyHashable
    func place(of id: AnyHashable) -> Int?
    func sleeper(called id: AnyHashable) -> Int?
    var isNamed: Bool { get }
    /// Those that have one, and which they are.
    var all: [Node] { get }
    var awake: [Int] { get }
    func node(at i: Int) -> Node?
}
extension EachNode: Named {}

extension ModifiedContent: Grown where Content: View, Modifier: ViewModifier { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ModifierNode<Content, Modifier>(Self.self, up, host, env) } }
/// Two modifiers as one: the first, and the second around it.
@MainActor protocol TwoModifiers { func apply(_ v: some View) -> any View }
extension ModifiedContent: TwoModifiers where Content: ViewModifier, Modifier: ViewModifier { func apply(_ v: some View) -> any View { v.modifier(content).modifier(modifier) } }
extension Kept: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { KeptNode<Content>(Self.self, up, host, env) } }

// MARK: Stacks and what else places several

/// A view that puts those inside it with one box.
@MainActor protocol Holding: Basic, Grown { associatedtype Content: View; var content: Content { get }; var said: [Any] { get }; func box(_ all: [Box], _ n: Node) -> Box }
extension Holding { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { HoldingNode<Self>(Self.self, up, host, env) } }
class HoldingNode<V: Holding>: OneNode {
    private(set) var view: V!
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! V, same = view.map { alikeAll($0.said, v.said) } ?? false
        (view, self.env) = (v, env)
        kid = grow(kid, v.content, inner(env), self)
        if !same { reshaped() }
    }
    func inner(_ e: EnvironmentValues) -> EnvironmentValues { e }
    override var holds: Bool { true }
    override var opens: Bool { !isHeld || changesInside }
    override func passes(_ from: Node) -> Bool { false }
    override func makeBoxes() -> [Box] { [view.box(kid?.boxes ?? [], self)] }
}
extension HStack: Holding { var said: [Any] { [alignment, spacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { Stack(.horizontal, alignment.id, spacing, all, n) } }
extension VStack: Holding { var said: [Any] { [alignment, spacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(alignment); return Stack(.vertical, alignment.id, spacing, all, n) } }
extension ZStack: Holding { var said: [Any] { [alignment] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(alignment.horizontal); return Pile(alignment, all, n) } }
extension LazyVStack: Holding { var said: [Any] { [alignment, spacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(alignment); return LazyStack(.vertical, alignment.id, spacing, all, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LazyNode<Self>(Self.self, up, host, env) } }
extension LazyHStack: Holding { var said: [Any] { [alignment, spacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { LazyStack(.horizontal, alignment.id, spacing, all, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LazyNode<Self>(Self.self, up, host, env) } }
extension LazyVGrid: Holding { var said: [Any] { [columns, alignment, spacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(alignment); return Cells(.vertical, columns, Alignment(horizontal: alignment, vertical: .center), spacing, all, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LazyNode<Self>(Self.self, up, host, env) } }
extension LazyHGrid: Holding { var said: [Any] { [rows, alignment, spacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { Cells(.horizontal, rows, Alignment(horizontal: .center, vertical: alignment), spacing, all, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LazyNode<Self>(Self.self, up, host, env) } }
extension ViewThatFits: Holding { var said: [Any] { [axes] }; func box(_ all: [Box], _ n: Node) -> Box { Fitting(all, axes, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { FitsNode<Self>(Self.self, up, host, env) } }
/// Only the one that fits is there for who asks whether it shows.
final class FitsNode<V: Holding>: HoldingNode<V>, Covers {
    func covers(_ n: Node) -> Bool {
        guard let b = boxes.first as? Fitting, let shown = b.shown else { return false }
        let ups = Array(n.ups())
        return b.all.contains { one in one !== shown && ups.contains { $0 === one.node } }
    }
    func screen(of n: Node) -> Node? { nil }
}
extension LaidOut: Holding {
    var said: [Any] { [layout] }
    func box(_ all: [Box], _ n: Node) -> Box {
        func open(_ l: some Layout) -> Box {
            switch l {
            case let l as HStackLayout: return Stack(.horizontal, l.alignment.id, l.spacing, all, n)
            case let l as VStackLayout: usesAcross(l.alignment); return Stack(.vertical, l.alignment.id, l.spacing, all, n)
            case let l as ZStackLayout: usesAcross(l.alignment.horizontal); return Pile(l.alignment, all, n)
            case let l as GridLayout: return Table(l, tableRows(n), n)
            case let l as AnyLayout: return open(l.own)
            default: return Custom(l, all, n)
            }
        }
        return open(layout)
    }
}
extension Grid: Holding { var said: [Any] { [layout.alignment, layout.horizontalSpacing as Any, layout.verticalSpacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(layout.alignment.horizontal); return Table(layout, tableRows(n), n) } }
extension GridRow: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { RowNode<Content>(Self.self, up, host, env) } }
@MainActor protocol Row: Node { var alignment: VerticalAlignment? { get } }
final class RowNode<Content: View>: OneNode, Row {
    private(set) var alignment: VerticalAlignment?
    override func take(_ v: Any, _ env: EnvironmentValues) { let v = v as! GridRow<Content>; self.env = env; if v.alignment != alignment { alignment = v.alignment; reshaped() }; kid = grow(kid, v.content, env, self) }
}
/// The rows under a grid: a `GridRow`'s cells, and any other view as a row of its own.
@MainActor private func tableRows(_ n: Node) -> [(boxes: [Box], alignment: VerticalAlignment?, whole: Bool)] {
    n.kids.flatMap { k -> [(boxes: [Box], alignment: VerticalAlignment?, whole: Bool)] in
        if let r = k as? any Row { return [(r.boxes, r.alignment, false)] }
        // What groups or chooses is looked into; what puts a box of its own is a row.
        if k is any Row == false, k.isGroup { return tableRows(k) }
        return k.boxes.map { ([$0], nil, true) }
    }
}
extension Node { var isGroup: Bool { let own = boxes, below = kids.flatMap(\.boxes); return own.count == below.count && zip(own, below).allSatisfy { $0 === $1 } } }

/// A stack in a scroll view shows only what is in sight: the others haven't appeared.
final class LazyNode<V: Holding>: HoldingNode<V>, Lazy, Settling {
    var lazyBox: Box? { boxes.first }
    var sleepers: (at: Int, all: [any Sleeper])?
    var lazyAxis: Axis { V.self is any Lying.Type ? .horizontal : .vertical }
    var isRow: Bool { !(V.self is any Celled.Type) }
    override var opens: Bool { true }
    override func take(_ v: Any, _ env: EnvironmentValues) { super.take(v, env); host?.watch(self) }
    func settle(_ h: Host) { rouse(h) }
}
/// Those that go across.
protocol Lying {}
extension LazyHStack: Lying {}
extension LazyHGrid: Lying {}
/// Those with several beside each other.
protocol Celled {}
extension LazyVGrid: Celled {}
extension LazyHGrid: Celled {}
extension Node {
    /// The box that the lazy container above it puts, of those that this node is in.
    func lone(under top: Node) -> Box? {
        var at = boxes.first
        while let b = at, let over = b.over, over.node !== top { at = over }
        return at
    }
}
/// Across, it takes all the room there is. Along, it is whole points long, whatever is in it.
final class LazyStack: Box {
    let own: Stack
    init(_ axis: Axis, _ guide: any AlignmentID.Type, _ gap: CGFloat?, _ all: [Box], _ n: Node) {
        // A section in a lazy stack is its header, its rows and its footer, one after the other.
        let all = all.flatMap { b in b.section.map { $0.header + $0.rows + $0.footer } ?? [b] }
        for one in all { (one.core as? LateBox)?.stack(axis, gap ?? one.rims.distance(to: one.rims, along: axis), in: one) }
        own = Stack(axis, guide, gap, all, n)
        super.init(n)
    }
    override var inside: [Box] { [own] }
    private func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(own.axis, nil, p[own.axis.other]) }
    override func forget() { super.forget(); own.forget() }
    override func measure(_ p: ProposedViewSize) -> CGSize { var s = own.size(inner(p)); s[own.axis] = s[own.axis].rounded(.up); s[own.axis.other] = max(s[own.axis.other], (p[own.axis.other] ?? 0).plain); return s }
    override func place(_ g: Ground) {
        let q = inner(proposal), across = own.axis.other, d = own.dimensions(q)
        var at = frame.origin
        let room = ViewDimensions(width: frame.width, height: frame.height, own: { _ in nil })
        at[across] += max(0, room[own.guide_] - (own.line(own.guide_, q) ?? own.guide_.defaultValue(in: d)))
        own.put(at, q, g, by: self)
    }
}

extension Section: Grown where Parent: View, Content: View, Footer: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { SectionNode<Parent, Content, Footer>(Self.self, up, host, env) } }
final class SectionNode<P: View, C: View, F: View>: Node {
    private var header: Node?, rows: Node?, footer: Node?
    override var kids: [Node] { [header, rows, footer].compactMap { $0 } }
    override func joins(_ kid: Node) -> Bool { kid === rows }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! Section<P, C, F>
        self.env = env
        // In a list what stands over the rows and under them is written in letters of its own.
        var over = env, under = env
        if inList {
            let strong = env.headerProminence == .increased
            if env.font == nil { (over.font, under.font) = (strong ? .system(size: 20, weight: .semibold) : .system(size: 17, weight: .semibold), .system(size: 13)) }
            over.write(in: EnvironmentValues.system(strong ? .label : .secondaryLabel)); under.write(in: EnvironmentValues.system(.secondaryLabel))
        }
        if let open = v.open {
            header = grow(header, FoldingHead(open: open, head: v.header), over, self); rows = grow(rows, Folded(open: open, content: v.content), env, self)
        } else { header = grow(header, v.header, over, self); rows = grow(rows, v.content, env, self) }
        footer = grow(footer, v.footer, under, self)
    }
    override func makeBoxes() -> [Box] {
        // In a list the parts look different; anywhere else they are views one after the other.
        var listed = false
        for n in ups().dropFirst() { if n is any Listing || (n as? PartsNode)?.sections == true { listed = true; break }; if n is any Lazy { break } }
        return listed ? [SectionBox(header!.boxes, rows!.boxes, footer!.boxes, self)] : kids.flatMap(\.boxes)
    }
}
@MainActor protocol Listing: Node {}

extension GeometryReader: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { GeometryNode<Content>(Self.self, up, host, env) } }
/// Reads the room that it has.
@MainActor protocol Sizing: Node {}
/// When a screen came whose room isn't known yet.
enum Early { case first, pushed }
/// What is inside is asked for once the place is known, and again when that changes.
final class GeometryNode<Content: View>: OneNode, Settling, Sizing {
    private var make: ((GeometryProxy) -> Content)?, was: (CGSize, EdgeInsets, CGRect)?, box: RoomBox!
    override var closed: Bool { true }
    override var opens: Bool { true }
    override func passes(_ from: Node) -> Bool { false }
    override func take(_ v: Any, _ env: EnvironmentValues) { make = (v as! GeometryReader<Content>).content; self.env = env; waiting = false; was = nil; host?.watch(self); host?.unplaced() }
    override func again() { was = nil; host?.unplaced() }
    override func makeBoxes() -> [Box] {
        box = RoomBox(self)
        box.fill = { [weak self] g in
            guard let self else { return }
            let sides = (max(0, g.safe.minX - g.whole.minX).plain * (box.frame.minX <= g.safe.minX + 0.01 ? 1 : 0), max(0, g.whole.maxX - g.safe.maxX).plain * (box.frame.maxX >= g.safe.maxX - 0.01 ? 1 : 0)), turned = env.layoutDirection == .rightToLeft
            let safe = EdgeInsets(top: max(0, g.safe.minY - g.whole.minY).plain * (box.frame.minY <= g.safe.minY + 0.01 ? 1 : 0), leading: turned ? sides.1 : sides.0, bottom: max(0, g.whole.maxY - g.safe.maxY).plain * (box.frame.maxY >= g.safe.maxY - 0.01 ? 1 : 0), trailing: turned ? sides.0 : sides.1)
            let at = box.frame(in: .global)
            if was == nil || was!.0 != box.frame.size || was!.1 != safe || was!.2.origin != at.origin && asksWhere { ask(at, safe) }
            box.has = inner
            for one in box.has { let q = ProposedViewSize(box.frame.size); one.put(box.frame.origin, q, g, by: box) }
        }
        return [box]
    }
    private var asksWhere = false
    private var inner: [Box] { kid?.boxes ?? [] }
    private func ask(_ at: CGRect, _ safe: EdgeInsets) {
        guard let make else { return }
        was = (box.frame.size, safe, at)
        let proxy = GeometryProxy(size: box.frame.size, safeAreaInsets: safe, own: GeometryProxy.Spot(box: box))
        var c: Content?
        Reading.by(self) { withObservationTracking { c = make(proxy) } onChange: { [weak self] in self?.changedFromAnywhere() } }
        asksWhere = proxy.own.asked
        host?.bodies += 1
        kid = grow(kid, c!, env, self)
    }
    func settle(_ h: Host) { if asksWhere, let was, let box, box.canvas != nil, box.frame(in: .global).origin != was.2.origin { h.unplaced() } }
}
final class RoomBox: Box {
    var fill: ((Ground) -> Void)?, has: [Box] = []
    override var inside: [Box] { has }
    override func measure(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    override func place(_ g: Ground) { fill?(g) }
}

extension TimelineView: Grown where Content: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { TimelineNode<Schedule, Content>(Self.self, up, host, env) } }
final class TimelineNode<S: TimelineSchedule, Content: View>: OneNode {
    private var view: TimelineView<S, Content>?, timer: Timer?
    override func take(_ v: Any, _ env: EnvironmentValues) { view = (v as! TimelineView<S, Content>); self.env = env; waiting = false; again() }
    override func again() {
        guard let view else { return }
        let now = Date()
        var at = now, next: Date?
        for one in view.schedule.entries(from: now, mode: .normal) { if one <= now { at = one } else { next = one; break } }
        var c: Content?
        Reading.by(self) { withObservationTracking { c = view.content(TimelineViewDefaultContext(date: at, cadence: .live)) } onChange: { [weak self] in self?.changedFromAnywhere() } }
        host?.bodies += 1
        kid = grow(kid, c!, env, self)
        timer?.invalidate(); timer = nil
        guard let next else { return }
        let t = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.changed() } }
        timer = t
        RunLoop.main.add(t, forMode: .common)
    }
    override func ended() { timer?.invalidate(); timer = nil; view = nil }
}

// MARK: With nothing inside

/// A view that is one box, made again when the view is another.
@MainActor protocol Leaf: Basic, Grown {
    func box(_ n: Node) -> Box
    /// Whether `box`, the one before it had, is as good for this one, which takes as much room.
    func takes(_ box: Box) -> Bool
    /// What of it goes to another, on its node.
    func begins(_ n: Node, _ was: EnvironmentValues, to new: Self, _ e: EnvironmentValues)
}
extension Leaf { func takes(_ box: Box) -> Bool { false }; func begins(_ n: Node, _ was: EnvironmentValues, to new: Self, _ e: EnvironmentValues) {} }
extension Leaf { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LeafNode<Self>(Self.self, up, host, env) } }
final class LeafNode<V: Leaf>: Node {
    private(set) var view: V!
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! V, same = view.map { alike($0, v) } ?? false, old = self.env.looks
        if let view, isStirred, !same || old != env.looks { view.begins(self, self.env, to: v, env) }
        (view, self.env) = (v, env)
        if !same { if old != env.looks || made.map({ $0.count != 1 || !v.takes($0[0]) }) ?? true { reshaped() } } else if old != env.looks { resize() }
    }
    override func makeBoxes() -> [Box] { [view.box(self)] }
    override func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? {
        guard K.self == Text.LayoutKey.self, let b = boxes.first as? TextBox, b.canvas != nil || b.over != nil else { return super.preference(key) }
        return [Text.LayoutKey.AnchoredLayout(origin: Anchor(source: .topLeading, spot: GeometryProxy.Spot(box: b), at: b.frame(in: .global)), layout: b.layout())] as? K.Value
    }
}
extension Spacer: Leaf { func box(_ n: Node) -> Box { SpacerBox(minLength, n) } }
extension Divider: Leaf { func box(_ n: Node) -> Box { LineBox(n) } }
extension Leaf where Self: ShapeStyle { func begins(_ n: Node, _ was: EnvironmentValues, to new: Self, _ e: EnvironmentValues) { n.set(0, from: self, was, to: new, e) } }
extension Color: Leaf { func box(_ n: Node) -> Box { Filling(n) } }
extension LinearGradient: Leaf { func box(_ n: Node) -> Box { Filling(n) } }
extension RadialGradient: Leaf { func box(_ n: Node) -> Box { Filling(n) } }
extension AngularGradient: Leaf { func box(_ n: Node) -> Box { Filling(n) } }
extension Canvas: Leaf {
    private var named: (any View)? { Symbols.self == EmptyView.self ? nil : symbols }
    func box(_ n: Node) -> Box { InkBox(n, renderer, named) }
    func takes(_ box: Box) -> Bool { (box as? InkBox)?.take(renderer, named) != nil }
}
extension _ShapeView: Leaf {
    func begins(_ n: Node, _ was: EnvironmentValues, to new: Self, _ e: EnvironmentValues) {
        n.set(0, from: style, was, to: new.style, e)
        n.set(1, from: shape, was, to: new.shape, e)
        if let line, let to = new.line { n.set(2, from: line, was, to: to, e) }
    }
    func box(_ n: Node) -> Box {
        let s = shape, fill = fill, line = line
        return Filling(n, outline: { [weak n] room, p in let path = s.lies(in: room, n?.env.layoutDirection ?? .leftToRight); return line.map { path.strokedPath($0).contains(p) } ?? path.contains(p, eoFill: fill.isEOFilled) }) { s.sizeThatFits($0) }
    }
}
extension Text: Leaf {
    func box(_ n: Node) -> Box { TextBox(self, n) }
    func begins(_ n: Node, _ was: EnvironmentValues, to new: Self, _ e: EnvironmentValues) {
        n.set(0, from: ForegroundStyle(), was, to: ForegroundStyle(), e)
        if let a = was.renderer, let b = e.renderer { n.set(4, from: a, was, to: b, e) }
        guard let b = n.old?.first as? TextBox, b.canvas != nil, !b.string.isEqual(to: new.attributed(e)) else { return }
        let how: ContentTransition = e.told("contentTransition") ?? .interpolate
        if let a = n.host?.motion(for: n), how == .interpolate || how == .opacity { n.ways = n.ways ?? [:]; n.ways![3] = MovesWords(b, was, a) }
        else if let a = n.host?.motion(for: n), how.own == 3 {
            let before = (was.told("contentTransition") as ContentTransition?)?.value, down = how.value.flatMap { v in before.map { v < $0 } } ?? how.down
            n.ways = n.ways ?? [:]
            n.ways![3] = MovesDigits(b, was, a, new.attributed(e).string, down: down)
        } else { n.ways?[3] = nil }
    }
}
extension Image: Leaf {
    func box(_ n: Node) -> Box { PictureBox(self, n) }
    func begins(_ n: Node, _ was: EnvironmentValues, to new: Self, _ e: EnvironmentValues) {
        n.set(0, from: ForegroundStyle(), was, to: ForegroundStyle(), e)
        guard !alike(own, new.own), let b = n.old?.first as? PictureBox, b.canvas != nil else { return }
        if let a = n.host?.motion(for: n), e.told("contentTransition") != ContentTransition.identity { n.ways = n.ways ?? [:]; n.ways![3] = MovesPicture(b, was, a) } else { n.ways?[3] = nil }
    }
}
