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
/// Still has the view that it was made of.
@MainActor protocol MadeOf: Node { var held: (any View)? { get } }
final class PassNode<V: View>: OneNode, MadeOf {
    override var aroundNothing: [Box] { kid?.aroundNothing ?? [] }
    var held: (any View)? { view }
    let of: (V, Node) -> (any View)?
    init(_ up: Node?, _ host: Host?, _ env: EnvironmentValues, _ of: @escaping (V, Node) -> (any View)?) { self.of = of; super.init(V.self, up, host, env) }
    private var view: V?
    override var comesAndGoes: Bool { V.self is any MayChange.Type }
    override var opens: Bool { comesAndGoes && isAlone }
    override var isLoose: Bool { V.self == AnyView.self }
    override var outer: Node? { guard let of = (V.self as? any Given_.Type)?.to else { return nil }; return ups().dropFirst().first { ($0 as? any Modifying)?.by == of } }
    override func take(_ v: Any, _ env: EnvironmentValues) { (view, self.env) = (v as? V, env); waiting = false; again() }
    override func ended() { view = nil }
    override var isPlace: Bool { V.self is any Placed.Type }
    override func again() {
        guard let view else { return }
        // What a closure of it reads is watched, as in a body.
        var inner: (any View)?
        Reading.by(self) { withObservationTracking { inner = of(view, self) } onChange: { [weak self] in self?.changedFromAnywhere() } }
        var env = env
        // What stands there may stand in such a place itself: that of what is around.
        if isPlace { env[told: "placeholder"] = env[told: "placeholder"].map { Array($0.dropFirst()) } }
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
private protocol Placed {}
extension PlaceholderContentView: Placed {}
extension PlaceholderContentView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { _, n in n.env[told: "placeholder"]?.first as? any View } } }
extension Optional: Grown where Wrapped: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, _ in v } } }
extension Group: Grown where Content: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, _ in v.content } } }
extension EmptyView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { Node(Self.self, up, host, env) } }

/// The same view as before isn't asked for again.
extension EquatableView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { EqualNode<Content>(Self.self, up, host, env) } }
final class EqualNode<Content: Equatable & View>: OneNode {
    private var last: Content?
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
        for (i, one) in (v as! TupleView<T>).all.enumerated() { if i < all.count { all[i] = growAny(all[i], one, env) } else { all.append(growAny(nil, one, env)) } }
    }
}
extension ForEach: Grown where Content: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { (Data.self as? any FromViews.Type)?.node(up, host, env) ?? (Data.self as? any Edited.Type)?.node(ID.self, Content.self, up, host, env) ?? EachNode<Data, ID, Content>(Self.self, up, host, env) } }
extension TupleView {
    /// The views in it
    var all: [any View] {
        withUnsafeBytes(of: value) { bytes in bytes.baseAddress.map { p in _Shape.of(T.self).fields.compactMap { _value($0.type, at: p + $0.at) as? any View } } ?? [] }
    }
}
protocol Modified { associatedtype Content: View; var content: Content { get }; var name: String { get }; var values: [Any] { get } }
extension Modified { static var inner: Any.Type { Content.self } }
extension Kept: Modified {}
extension ModifiedContent: Modified where Content: View, Modifier == AccessibilityAttachmentModifier { var name: String { modifier.name }; var values: [Any] { modifier.values } }
/// A collection that stays as it is, whatever becomes of where it came from.
private protocol Steady {}
extension Array: Steady {}
extension ArraySlice: Steady {}
extension ContiguousArray: Steady {}
extension Range: Steady where Bound: Strideable, Bound.Stride: SignedInteger {}
extension ClosedRange: Steady where Bound: Strideable, Bound.Stride: SignedInteger {}

final class EachNode<Data: RandomAccessCollection, ID: Hashable, Content: View>: SomeNode, Sleeper {
    /// The elements as they were the last time, to find out which are others now.
    private enum Held {
        case own(Data), copied([Data.Element])
        init(_ d: Data) { self = d is any Steady ? .own(d) : .copied(Array(d)) }
        var count: Int { switch self { case .own(let d): d.count; case .copied(let a): a.count } }
        subscript(i: Int) -> Data.Element { switch self { case .own(let d): d[d.index(d.startIndex, offsetBy: i)]; case .copied(let a): a[i] } }
        /// Whether these elements are the same in both, to the byte. What isn't may still have the same name.
        func same(_ o: Held, _ r: Range<Int>, _ by: Int) -> Bool {
            func bytes(_ h: Held, _ f: (UnsafeBufferPointer<Data.Element>) -> Bool) -> Bool { (switch h { case .own(let d): d.withContiguousStorageIfAvailable(f); case .copied(let a): a.withContiguousStorageIfAvailable(f) }) ?? false }
            return bytes(self) { a in bytes(o) { b in memcmp(a.baseAddress! + r.lowerBound, b.baseAddress! + r.lowerBound + by, r.count * MemoryLayout<Data.Element>.stride) == 0 } }
        }
    }
    private var view: ForEach<Data, ID, Content>?, held: Held?
    /// Something is carried to another place, and its things stand as if it were there already.
    var carried: Carried? { didSet { if carried != nil || oldValue != nil { changed() } } }
    /// The empty place among them, and who it is in front of
    private var gap: (box: Box, at: Int)?
    var empty: Box? { gap?.box }
    private func asCarried(_ d: Data) -> Held {
        guard let carried, carried.gap == nil, let view else { return Held(d) }
        var all = d.filter { !carried.away.contains(AnyHashable(view.id($0))) }
        if let here = carried.here { all.insert(contentsOf: here.compactMap { $0 as? Data.Element }, at: carried.before.flatMap { b in all.firstIndex { AnyHashable(view.id($0)) == b } } ?? all.count) }
        return .copied(all)
    }
    var count: Int { held?.count ?? 0 }
    /// Which elements those in `all` are of, and those that have a view and no boxes: both in order.
    private(set) var awake: [Int] = [], rested: [Resting] = []
    /// In a lazy container: an element has a node once it has been in sight.
    private lazy var late = lazyAbove != nil
    override var comesAndGoes: Bool { true }
    override var opens: Bool { isAlone }
    private(set) var sleeping: [LateBox] = []
    private var guesses: [(p: ProposedViewSize, it: Guess)] = []
    /// What each says that it is, where that isn't the same for all, and as far as it was asked
    private var said: [Parts?] = []
    /// The names of what it shows, for whoever scrolls to one or picks one.
    var ids: [AnyHashable] { (0..<count).map { id(at: $0) } }
    func id(at i: Int) -> AnyHashable { AnyHashable(view!.id(held![i])) }
    func place(of id: AnyHashable) -> Int? {
        guard let view, let held else { return nil }
        let id = ID.self == AnyHashable.self ? (id.base as? Untyped)?.id ?? id : id
        if let id = id.base as? ID { return (0..<held.count).first { view.id(held[$0]) == id } }
        return (0..<held.count).first { AnyHashable(view.id(held[$0])) == id }
    }
    /// One that has no view yet may have been given a name by `id(_:)`, or have something in it that has one.
    func sleeper(called id: AnyHashable) -> Int? {
        guard let view, let held, awake.count < held.count, Content.self is any Modified.Type || Content.self is any Many.Type else { return nil }
        let up = Set(awake)
        return (0..<held.count).first { !up.contains($0) && has(view.content(held[$0]), id, said: true) }
    }
    var isOpen: Bool { SwiftUI.isOpen(Content.self) }
    /// The numbers of a range that never changes are no names.
    var isNamed: Bool { view?.unnamed != true }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        // Letters of another size: nobody knows any more how long those are that rest.
        if env.dynamicTypeSize != self.env.dynamicTypeSize { rested = rested.map { Resting(at: $0.at, node: $0.node, length: $0.length, across: -1, tally: $0.tally, old: true) } }
        let new = v as! ForEach<Data, ID, Content>, moved = env.stamp != self.env.stamp, isSame = !waiting && moved && view.map { alike($0, new) } ?? false
        (view, self.env, waiting) = (new, env, false)
        // Only what is around it changed: nobody asks for its views again.
        if isSame, all.allSatisfy({ views[ObjectIdentifier($0)] != nil }) { for i in rested.indices { rested[i].old = true }; for n in all { _ = grow(n, views[ObjectIdentifier(n)]!, env, self) } } else { again() }
    }
    /// What each of its nodes was last made of.
    private var views: [ObjectIdentifier: Content] = [:]
    private func made(_ i: Int, _ old: Node?) -> Node {
        var content: Content?
        let one = held![i]
        Reading.by(self) { withObservationTracking { content = view!.content(one) } onChange: { [weak self] in self?.changedFromAnywhere() } }
        let node = grow(old, content!, env, self)
        views[ObjectIdentifier(node)] = content
        return node
    }
    /// How many at the start and at the end have the names that they had.
    private func kept(_ old: Held, _ new: Held) -> (head: Int, tail: Int) {
        let (m, n) = (old.count, new.count), most = min(m, n), id = view!.id
        if case .own(let a) = old, case .own(let b) = new, m == n, alike(a, b) { return (n, 0) }
        /// From 0 on, as long as the element there has its name: looked at by many at once first.
        func run(_ most: Int, _ at: (Int) -> Int, _ by: Int, _ back: Bool) -> Int {
            var k = 0, step = 64
            while k < most {
                let some = min(step, most - k), from = back ? at(k + some - 1) : at(k)
                if old.same(new, from..<from + some, by) { k += some; step *= 8; continue }
                if some > 64 { step = some / 8; continue }
                for _ in 0..<some { guard id(old[at(k)]) == id(new[at(k) + by]) else { return k }; k += 1 }
            }
            return k
        }
        let head = run(most, { $0 }, 0, false)
        return (head, head == most ? most - head : run(most - head, { m - 1 - $0 }, n - m, true))
    }
    override func again() {
        guard let view else { return }
        said = []
        let old = held, new = asCarried(view.data), m = count, n = new.count, (head, tail) = old.map { kept($0, new) } ?? (0, 0), id = view.id
        // Where those are now that have a view: by their names, if they aren't at the start or the end as they were.
        var names: [ID: Int] = [:], places: [ID: Int] = [:]
        func moved(_ i: Int) -> Bool { i >= head && i < m - tail }
        for i in awake where moved(i) { names[id(old![i])] = i }
        for r in rested where moved(r.at) { names[id(old![r.at])] = r.at }
        if !names.isEmpty { for i in head..<n - tail { let name = id(new[i]); if names[name] != nil, places[name] == nil { places[name] = i } } }
        func now(_ i: Int) -> Int? {
            guard moved(i) else { return i < head ? i : i + n - m }
            let name = id(old![i])
            return names[name] == i ? places[name] : nil
        }
        if late, old != nil, let host, !host.isWaking, m != n || head < n, let l = lazyAbove { l.keeps(host) }
        held = new
        var had: [Int: Node] = [:], lost: [(at: Int, node: Node)] = [], left: [Resting] = []
        for (i, node) in zip(awake, all) { if let k = now(i) { had[k] = node } else { lost.append((i, node)) } }
        for r in rested { if var r = Optional(r), let k = now(r.at) { (r.at, r.old) = (k, true); left.append(r) } else { lost.append((r.at, r.node)) } }
        left.sort { $0.at < $1.at }
        // One at least has its view: the others are taken to be as long.
        let above = late ? lazyAbove as? any Averaging : nil
        // Elements that come or go are heard of at once; those of a section that has just come into sight were counted before.
        if host?.isWaking != true { above?.unsaid() }
        awake = late ? had.isEmpty && left.isEmpty && n > 0 ? above.map { Array(0..<min(n, $0.takesFirst())) } ?? [0] : had.keys.sorted() : Array(0..<n)
        let was = all
        all = awake.map { i in made(i, had[i] ?? (late ? nil : back(AnyHashable(id(new[i])), Content.self))) }
        rested = left
        for (i, node) in lost.sorted(by: { $0.at > $1.at }) { views[ObjectIdentifier(node)] = nil; lose(node, AnyHashable(id(old![i]))) }
        let gap = carried?.gap.map { size in Filling(self) { _ in size } }, hadGap = self.gap
        self.gap = gap.map { ($0, carried!.before.flatMap(place) ?? n) }
        if m != n || head < n || hadGap?.at != self.gap?.at || all.count != was.count || !zip(all, was).allSatisfy({ $0 === $1 }) { reshaped() }
    }
    func wake(_ late: [Int]) {
        host?.isWaking = true
        defer { host?.isWaking = false }
        var some: [(at: Int, node: Node)] = []
        for i in late.sorted() where i < count {
            guard let k = place(resting: i) else { some.append((i, made(i, nil))); continue }
            let r = rested.remove(at: k)
            r.node.comes()
            some.append((i, r.old ? made(i, r.node) : r.node))
        }
        var k = 0, now: [(at: Int, node: Node)] = []
        for (i, node) in zip(awake, all) { while k < some.count, some[k].at < i { now.append(some[k]); k += 1 }; now.append((i, node)) }
        now += some[k...]
        (awake, all) = (now.map(\.at), now.map(\.node))
        reshaped()
    }
    func begins(_ some: Range<Int>) { let there = Set(awake), new = some.clamped(to: 0..<count).filter { !there.contains($0) }; if !new.isEmpty { wake(new) } }
    func wake(from i: Int, while more: (Node) -> Bool) {
        host?.isWaking = true
        defer { host?.isWaking = false }
        var some: [(at: Int, node: Node)] = [], i = i
        let up = Set(awake)
        while i < count, !up.contains(i) {
            var node: Node!
            if let k = place(resting: i) { let r = rested.remove(at: k); r.node.comes(); node = r.old ? made(i, r.node) : r.node } else { node = made(i, nil) }
            some.append((i, node))
            guard more(node) else { break }
            i += 1
        }
        guard let first = some.first?.at else { return }
        let k = awake.firstIndex { $0 > first } ?? awake.count
        awake.insert(contentsOf: some.map(\.at), at: k); all.insert(contentsOf: some.map(\.node), at: k)
        reshaped()
    }
    /// Where it is among those that rest
    private func place(resting i: Int) -> Int? { let k = after(i); return k < rested.count && rested[k].at == i ? k : nil }
    private func after(_ i: Int) -> Int { var a = 0, z = rested.count; while a < z { let m = (a + z) / 2; if rested[m].at < i { a = m + 1 } else { z = m } }; return a }
    func rest(_ some: [Resting]) {
        for r in some { r.node.rest(); rested.insert(r, at: after(r.at)) }
        let near = zip(awake, all).filter { !$1.rests }
        (awake, all) = (near.map(\.0), near.map(\.1))
        reshaped()
    }
    func node(at i: Int) -> Node? { awake.firstIndex(of: i).map { all[$0] } }
    override func makeBoxes() -> [Box] {
        (sleeping, guesses) = ([], [])
        guard late, all.count < count else {
            guard let gap else { return all.flatMap(\.boxes) }
            var out = zip(awake, all).flatMap { i, n in (i == gap.at ? [gap.box] : []) + n.boxes }
            if gap.at == count { out.append(gap.box) }
            return out
        }
        var out: [Box] = [], next = 0
        let asks = varies(Content.self)
        if asks, said.isEmpty { said = Array(repeating: nil, count: count) }
        func say(_ some: Range<Int>) -> [Parts] {
            if let view, let held, some.contains(where: { said[$0] == nil }) {
                Reading.by(self) { withObservationTracking { for i in some where said[i] == nil { said[i] = parts(view.content(held[i])) } } onChange: { [weak self] in self?.changedFromAnywhere() } }
            }
            return some.map { said[$0] ?? Parts() }
        }
        func sleep(until i: Int) { if next < i { let b = LateBox(next, i - next, rested[after(next)..<after(i)], asks ? say(next..<i) : nil, self); sleeping.append(b); out.append(b) } }
        for (i, n) in zip(awake, all) { sleep(until: i); out += n.boxes; next = i + 1 }
        sleep(until: count)
        return out
    }
    /// What one that hasn't shown is taken for: how large the boxes of the first of the others are on average, and how many each has.
    func guess(_ p: ProposedViewSize) -> Guess {
        if let g = guesses.first(where: { $0.p == p }) { return g.it }
        let along = lazyAbove?.lazyAxis ?? .vertical
        var t = Tally(), k = 0, seen = 0
        for (i, one) in zip(awake, all) where seen < 60 {
            while k < rested.count, rested[k].at < i, seen < 60 { if rested[k].tally.count == 0 || alike(rested[k].across, p[along.other]) { t.add(rested[k].tally); seen += 1 }; k += 1 }
            for b in one.boxes { t.add(b, p) }
            seen += 1
        }
        while k < rested.count, seen < 60 { if rested[k].tally.count == 0 || alike(rested[k].across, p[along.other]) { t.add(rested[k].tally); seen += 1 }; k += 1 }
        var size = t.widest
        // Some are known to have views, and none of those was seen: they are as high as things often are.
        if t.count > 0 { size[along] = t.sum[along] / t.count } else if varies(Content.self) { size = CGSize(width: 44, height: 44) }
        var each = Parts(rows: t.count > 0 ? 0 : 1)
        if t.count > 0 { each.add(t.parts, 1 / CGFloat(seen)) }
        guesses.append((p, Guess(box: size, parts: each)))
        return guesses.last!.it
    }
    override func ended() { for r in rested { r.node.end() }; (view, held) = (nil, nil); (sleeping, awake, rested, views, said) = ([], [], [], [:], []) }
}
extension Named {
    /// What a picker or a list takes a view for that has no tag: its name, or else its place. In `ForEach(3..<9)` a 4 is the fifth, 7.
    func picked(at i: Int) -> AnyHashable { isNamed ? id(at: i) : AnyHashable(i) }
}
/// Elements with names: `node(at:)` is nil for one that isn't near what shows.
extension EachNode: Ordered {
    var things: [(id: AnyHashable, it: Any)] { view.map { v in v.data.map { (AnyHashable(v.id($0)), $0) } } ?? [] }
    func fits(_ one: Any) -> Bool { one is Data.Element }
}
@MainActor protocol Named: Node {
    var ids: [AnyHashable] { get }
    func id(at i: Int) -> AnyHashable
    func place(of id: AnyHashable) -> Int?
    func sleeper(called id: AnyHashable) -> Int?
    var isNamed: Bool { get }
    /// Those that have one, and which they are.
    var all: [Node] { get }
    var awake: [Int] { get }
    /// Those that have one and are far from what shows
    var rested: [Resting] { get }
    func node(at i: Int) -> Node?
}

extension ModifiedContent: Grown where Content: View, Modifier: ViewModifier {
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node {
        Modifier.self == AccessibilityAttachmentModifier.self ? KeptNode<Content>(Self.self, up, host, env) : ModifierNode<Content, Modifier>(Self.self, up, host, env)
    }
}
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
    override var isGrid: Bool { view is any Gridded }
    override var holds: Bool { true }
    override var opens: Bool { !isHeld || changesInside }
    override func passes(_ from: Node) -> Bool { false }
    override func makeBoxes() -> [Box] { [view.box(kid?.boxes ?? [], self)] }
}
extension HStack: Holding { var said: [Any] { [alignment, spacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { Stack(.horizontal, alignment.id, spacing, all, n) } }
extension VStack: Holding { var said: [Any] { [alignment, spacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(alignment); return Stack(.vertical, alignment.id, spacing, all, n) } }
extension ZStack: Holding { var said: [Any] { [alignment] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(alignment.horizontal); return Pile(alignment, all, n) } }
extension LazyVStack: Holding { var said: [Any] { [alignment, spacing as Any, pinned.rawValue] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(alignment); return LazyStack(.vertical, alignment.id, spacing, all, pinned, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LazyNode<Self>(Self.self, up, host, env) } }
extension LazyHStack: Holding { var said: [Any] { [alignment, spacing as Any, pinned.rawValue] }; func box(_ all: [Box], _ n: Node) -> Box { LazyStack(.horizontal, alignment.id, spacing, all, pinned, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LazyNode<Self>(Self.self, up, host, env) } }
extension LazyVGrid: Holding { var said: [Any] { [columns, alignment, spacing as Any, pinned.rawValue] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(alignment); return Cells(.vertical, columns, Alignment(horizontal: alignment, vertical: .center), spacing, all, pinned, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LazyNode<Self>(Self.self, up, host, env) } }
extension LazyHGrid: Holding { var said: [Any] { [rows, alignment, spacing as Any, pinned.rawValue] }; func box(_ all: [Box], _ n: Node) -> Box { Cells(.horizontal, rows, Alignment(horizontal: .center, vertical: alignment), spacing, all, pinned, n) }; static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { LazyNode<Self>(Self.self, up, host, env) } }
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
            case let l as GridLayout: return GridBox(l, tableRows(n), n)
            case let l as AnyLayout: return open(l.own)
            default: return Custom(l, all, n)
            }
        }
        return open(layout)
    }
}
protocol Gridded {}
extension Grid: Gridded {}
extension Grid: Holding { var said: [Any] { [layout.alignment, layout.horizontalSpacing as Any, layout.verticalSpacing as Any] }; func box(_ all: [Box], _ n: Node) -> Box { usesAcross(layout.alignment.horizontal); return GridBox(layout, tableRows(n), n) } }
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
final class LazyNode<V: Holding>: HoldingNode<V>, Averaging, Settling {
    var lazyBox: Box? { boxes.first }
    var sleepers: (at: Int, all: [any Sleeper])?
    var lazyAxis: Axis { V.self is any Lying.Type ? .horizontal : .vertical }
    var looked: Looked?, mean = Mean(), aside: (mean: Mean, turn: Int)?
    var tracks: [GridItem]? { view.said.first as? [GridItem] }
    override var opens: Bool { true }
    override func take(_ v: Any, _ env: EnvironmentValues) { super.take(v, env); mean.asks = true; host?.watch(self) }
    func settle(_ h: Host) { rouse(h); for one in (lazyBox as? LazyStack)?.pins ?? (lazyBox as? Cells)?.pins ?? [] { one.slides() } }
}
/// Those that go across.
protocol Lying {}
extension LazyHStack: Lying {}
extension LazyHGrid: Lying {}
extension Node {
    /// Whether it is in the header of a section in there
    func isHeader(under top: Node) -> Bool {
        var at: Node = self
        while let up = at.up, up !== top { if (up as? any Sectioned)?.isHead(at) == true { return true }; at = up }
        return false
    }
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
    /// The first two things in it, but for headers
    private let firsts: [Box]
    let pins: [PinBox]
    /// `heads`: those in `all` that stay in sight in a list, which knows them
    init(_ axis: Axis, _ guide: any AlignmentID.Type, _ gap: CGFloat?, _ all: [Box], _ which: PinnedScrollableViews, heads: [PinBox] = [], _ n: Node) {
        // A section in a lazy stack is its header, its rows and its footer, one after the other.
        let (all, pins) = PinBox.pinned(all.flatMap { b in b.section.map { $0.header + $0.rows + $0.footer } ?? [b] }, which, axis, n)
        self.pins = pins + heads
        own = Stack(axis, guide, gap, all.map { b in (b.core as? LateBox).map { RunBox(b, $0, axis, gap ?? b.rims.distance(to: b.rims, along: axis), n) } ?? b }, n)
        firsts = own.all.prefix(2).filter { !($0 is RunBox) && $0.core.node?.isHeader(under: n) != true }
        super.init(n)
    }
    override var inside: [Box] { [own] }
    private var averaging: (any Averaging)? { node as? any Averaging }
    func inner(_ p: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(own.axis, nil, p[own.axis.other]) }
    /// How long all in it is, by what those are taken for that nobody has seen
    func long(_ p: ProposedViewSize) -> CGFloat {
        let p = inner(p), all = own.size(p)[own.axis], spare = own.all.reduce(0) { $0 + (($1 as? RunBox)?.spare(p) ?? 0) }
        return spare == 0 ? all : ((all - spare) * 1e6).rounded() / 1e6
    }
    override func forget() { super.forget(); own.forget(); if node?.host?.isWaking != true { averaging?.unsaid() } }
    /// The same, of other lengths of what nobody has seen
    func again() { super.forget(); own.forget() }
    override func measure(_ p: ProposedViewSize) -> CGSize {
        let axis = own.axis, across = p[axis.other]
        var begins = false
        if let a = averaging, let across, across.isFinite, a.startsOver(across: across) {
            a.mean = Mean(across: across, begun: true)
            a.mean.add(firsts.map { $0.size(inner(p))[axis] })
            a.mean.one = a.mean.now
            begins = own.all.contains { $0 is RunBox }
        }
        var s = own.size(inner(p))
        s[axis] = long(p)
        // First of all it goes by the first two alone.
        if begins, let one = averaging?.mean.one { averaging!.mean.told = own.all.dropFirst(2).reduce(s[axis]) { $1 is RunBox ? $0 : $0 + one - $1.size(inner(p))[axis] } }
        if let m = averaging?.mean, let told = m.told, alike(m.across, across) { s[axis] = told }
        // A stack says a whole number of points, a list what its rows need.
        if !(node is any Listing) { s[axis] = s[axis].rounded(.up) }
        s[axis.other] = max(s[axis.other], (across ?? 0).plain)
        return s
    }
    override func place(_ g: Ground) {
        let q = inner(proposal), across = own.axis.other, d = own.dimensions(q)
        var at = frame.origin
        let room = ViewDimensions(width: frame.width, height: frame.height, own: { _ in nil })
        at[across] += max(0, room[own.guide_] - (own.line(own.guide_, q) ?? own.guide_.defaultValue(in: d)))
        if let a = averaging, a.mean.slid != 0 { if own.all.contains(where: { $0 is RunBox }) { at[own.axis] += a.mean.slid } else { a.mean.slid = 0 } }
        own.put(at, q, g, by: self)
        for one in pins { one.slides() }
    }
}

extension Section: Grown where Parent: View, Content: View, Footer: View { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { SectionNode<Parent, Content, Footer>(Self.self, up, host, env) } }
@MainActor protocol Sectioned: Node { func isHead(_ n: Node) -> Bool; func isFoot(_ n: Node) -> Bool }
final class SectionNode<P: View, C: View, F: View>: Node, Sectioned {
    /// In another section of a list its header and its footer are rows like any other.
    private var isInner: Bool { for n in ups().dropFirst() { if n is any Sectioned { return true }; if n is any Listing { return false } }; return false }
    private var header: Node?, rows: Node?, acts: Node?, footer: Node?
    override var kids: [Node] { [header, rows, acts, footer].compactMap { $0 } }
    func isHead(_ n: Node) -> Bool { n === header }
    func isFoot(_ n: Node) -> Bool { n === footer }
    /// Its rows, also while they are being made
    override func joins(_ kid: Node) -> Bool { kid === rows || kid === acts || header != nil && rows == nil }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! Section<P, C, F>
        self.env = env
        // What can be done with the section is a row each after the others.
        var env = env
        let more = listed ? env.told["sectionActions"]?.first as? AnyView : nil
        env[told: "sectionActions"] = nil
        // In a list what stands over the rows and under them is written in letters of its own.
        var over = env, under = env
        if inList, !isInner {
            (over[told: "inHead"], under[told: "inHead"]) = ([true], [true])
            let strong = env.headerProminence == .increased
            if env.font == nil { (over.font, under.font) = (strong ? .system(size: 20, weight: .semibold) : .headline, .footnote.leading(.tight)) }
            over.write(in: EnvironmentValues.system(strong ? .label : .secondaryLabel)); under.write(in: EnvironmentValues.system(.secondaryLabel))
        }
        if let open = v.open {
            header = grow(header, FoldingHead(open: open, head: v.header), over, self); rows = grow(rows, Folded(open: open, content: v.content), env, self)
        } else { header = grow(header, v.header, over, self); rows = grow(rows, v.content, env, self) }
        if let more { acts = grow(acts, more, env, self) } else { acts?.end(); acts = nil }
        footer = grow(footer, v.footer, under, self)
    }
    /// In a list the parts look different; anywhere else they are views one after the other.
    private var listed: Bool {
        for n in ups().dropFirst() { if n is any Sectioned { return false }; if n is any Listing || (n as? PartsNode)?.sections == true { return true }; if n is any Lazy { return false } }
        return false
    }
    override func makeBoxes() -> [Box] { listed ? [SectionBox(header!.boxes, rows!.boxes, acts?.boxes ?? [], footer!.boxes, self)] : kids.flatMap(\.boxes) }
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
            let safe = g.covered(box.frame, env.layoutDirection == .rightToLeft)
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
    /// The moves of a symbol: Symbols.swift
    var moving: SymbolMoving?
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! V, same = view.map { alike($0, v) } ?? false, old = self.env.looks
        if let view, !same || old != env.looks, isStirred || !same && v is Image { view.begins(self, self.env, to: v, env) }
        if old != env.looks || view == nil, let me = self as? LeafNode<Image> { me.move(view.map { _ in self.env }, env, (v as! Image).symbolName) }
        (view, self.env) = (v, env)
        if let t = v as? Text { goOn(t) }
        if !same { if old != env.looks || made.map({ $0.count != 1 || !v.takes($0[0]) }) ?? true { reshaped() } } else if old != env.looks { resize() }
    }
    /// Rings when the words of a text that goes with the clock are others.
    private var clock: Timer?
    private func goOn(_ t: Text) {
        clock?.invalidate(); clock = nil
        let now = Date()
        guard let next = t.changes(after: now, env.whereabouts) else { return }
        // No oftener than the screen shows anything
        let c = Timer(fire: max(next, now + 1 / 60), interval: 0, repeats: false) { [weak self] _ in MainActor.assumeIsolated { if let self, let t = self.view as? Text { self.goOn(t); self.reshaped() } } }
        clock = c
        RunLoop.main.add(c, forMode: .common)
    }
    override func ended() { super.ended(); clock?.invalidate(); clock = nil }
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
extension EllipticalGradient: Leaf { func box(_ n: Node) -> Box { Filling(n) } }
extension AngularGradient: Leaf { func box(_ n: Node) -> Box { Filling(n) } }
extension Canvas: Leaf {
    private var named: (any View)? { Symbols.self == EmptyView.self ? nil : symbols }
    func box(_ n: Node) -> Box { InkBox(n, renderer, named) }
    func takes(_ box: Box) -> Bool { (box as? InkBox)?.take(renderer, named) != nil }
}
extension Text: Leaf {
    func box(_ n: Node) -> Box { TextBox(self, n) }
    func begins(_ n: Node, _ was: EnvironmentValues, to new: Self, _ e: EnvironmentValues) {
        n.set(0, from: ForegroundStyle(), was, to: ForegroundStyle(), e)
        if let a = was.renderer, let b = e.renderer { n.set(4, from: a, was, to: b, e) }
        guard let b = n.old?.first as? TextBox, b.canvas != nil, !b.string.isEqual(to: new.attributed(e)) else { return }
        let how: ContentTransition = e.told("contentTransition") ?? .interpolate
        if let a = n.host?.motion(for: n), how == .interpolate || how == .opacity || how == .usual { n.ways = n.ways ?? [:]; n.ways![3] = MovesWords(b, was, a) }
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
        let how: ContentTransition? = e.told("contentTransition")
        if let c = how?.symbol, let h = n.host, h.isBusy, !h.isStill(for: n), b.image.symbolName != nil, new.symbolName != nil { n.ways = n.ways ?? [:]; n.ways![3] = SwapsSymbol(b, was, c, to: new.symbolName) }
        else if let a = n.host?.motion(for: n), how != .identity { n.ways = n.ways ?? [:]; n.ways![3] = MovesPicture(b, was, a) } else { n.ways?[3] = nil }
    }
}
