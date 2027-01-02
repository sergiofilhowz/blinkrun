@_spi(Modules) import Observation
import Native

// The tree of a screen. A view is a value that is made again and again; a node is the place it has in the tree, and stays
// for as long as the same kind of view is in that place. What a view keeps (`@State` and the like) lives in its node.
//
//   Host ── Node ── Node …     one node for each view, by the way the views were written
//             │
//            Box  ── Box  …     what takes room on the screen: a group has none of its own, a `padding` around three views three

/// Whose body is being asked for: what it reads is what it is asked again for.
enum Reading {
    nonisolated(unsafe) static var now: Node?
    static func by(_ node: Node?, _ f: () -> Void) { let was = now; _uncut(1); now = node; defer { now = was; _uncut(-1) }; f() }
}

@MainActor class Node {
    let kind: ObjectIdentifier
    weak var host: Host?
    private(set) weak var up: Node?
    let depth: Int
    var env: EnvironmentValues
    private(set) var gone = false
    /// It is far from what shows of its lazy container: it keeps what it keeps, and has no boxes before it is near again.
    private(set) final var rests = false
    private final var awaits = false
    final func rest() { rests = true; each { n in (n.shown, n.last) = (nil, nil); if n.watched { (n.watched, n.awaits) = (false, true) } } }
    final func comes() { rests = false; each { n in if n.awaits { n.awaits = false; n.host?.watch(n) } } }
    /// What is around it is folded: it keeps what it keeps, and nobody sees it.
    final var folded = false { didSet { if folded { rest() } else if oldValue { comes() } } }
    final var waiting = false
    /// The turn of its host that it was made in.
    let born: Int
    /// What a view of it says that is still on its way, by its place among the values.
    final var ways: [Int: Moves]?

    nonisolated static func kind(_ t: Any.Type) -> ObjectIdentifier { ObjectIdentifier(t) }
    init(_ kind: Any.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues) { (self.kind, self.up, self.host, self.env, depth) = (ObjectIdentifier(kind), up, host, env, (up?.depth ?? -1) + 1); born = host?.turn ?? 0 }

    /// A view of this node's kind takes the place of the last one.
    func take(_ view: Any, _ env: EnvironmentValues) { self.env = env }
    /// Something that the node read has changed.
    func again() {}
    /// The nodes under it, as they were written.
    var kids: [Node] { [] }
    /// What it shows, in order. Kept until something under it changes.
    final var boxes: [Box] {
        if let shown { return shown }
        let b = makeBoxes()
        shown = b
        if let was = last { last = nil; hand(was, to: b) }
        return b
    }
    private var shown: [Box]?
    /// The boxes it had before it was another shape.
    private var last: [Box]?
    /// Those that were put in their places last, though it may be of another shape by now
    final var stood: [Box]? { last ?? shown }
    /// New boxes of its own begin where those were that they take the place of.
    private func hand(_ old: [Box], to new: [Box]) {
        let a = old.filter { $0.node === self }, b = new.filter { $0.node === self }
        guard !a.isEmpty, !b.isEmpty else { return }
        if a.count == b.count { for (x, y) in zip(a, b) { y.past = x.asPast }; return }
        // Around several views, one for each: some of them came or went.
        var all: [ObjectIdentifier: Box] = [:]
        for x in a { if let n = x.core.node { all[ObjectIdentifier(n)] = x } }
        for y in b { if let n = y.core.node, let x = all[ObjectIdentifier(n)] { y.past = x.asPast } }
    }
    /// Its boxes, if they were asked for since its shape last changed.
    final var made: [Box]? { shown }
    /// Those that are on the screen, though they may not be right any more.
    final var old: [Box]? { shown ?? last }
    func makeBoxes() -> [Box] { kids.flatMap(\.boxes) }
    /// Its boxes where it is all there is, as in a screen or over something else: a frame is there then around nothing too.
    final var alone: [Box] { let all = boxes; return all.isEmpty ? aroundNothing : all }
    /// What a modifier that has nothing to go around puts there where it is all there is.
    var aroundNothing: [Box] { [] }
    /// Whether the boxes of this one under it go up as they are, or each with something around it.
    final var watched = false
    func passes(_ kid: Node) -> Bool { true }
    /// Whether those under this one may wait for their boxes until they show, in a lazy container.
    func joins(_ kid: Node) -> Bool { passes(kid) }
    /// In how many trees it is that are made once all around them is there, so that what is in them hears later that it came: one is in the outermost of what holds several, and one in
    /// each place that changes by itself. 255 until somebody asks.
    private final var wave_: UInt8 = 255
    final var wave: UInt8 {
        if wave_ == 255 { wave_ = outer.map(\.wave) ?? up.map { min(254, $0.wave + ($0.opens ? 1 : 0)) } ?? 0 }
        return wave_
    }
    /// What is under it is such a tree: what holds several, one of which may come and go, or a view that may be another by itself.
    var opens: Bool { false }
    /// It is in what holds several, in a list, or in what comes and goes: another that holds several there is no tree of its own.
    private final var held_: UInt8 = 255
    final var isHeld: Bool {
        if held_ == 255 { held_ = outer?.isHeld ?? up.map { $0.isHeld || $0.opens && !$0.isLoose } ?? false ? 1 : 0 }
        return held_ == 1
    }
    /// Another view may come in its place, and it is as if nothing were around that.
    var isLoose: Bool { false }
    /// The same of who hears that a value changed: only what changes by itself counts.
    private final var turns_: UInt8 = 255
    final var turns: UInt8 {
        if turns_ == 255 { turns_ = outer.map(\.turns) ?? up.map { min(254, $0.turns + ($0.comesAndGoes || $0.begins ? 1 : 0)) } ?? 0 }
        return turns_
    }
    /// It changes by itself, whatever is around it.
    var begins: Bool { false }
    /// Which tab it is in, counted as they were made; 0 outside of any, and -1 until somebody asks. Each is a tree of its own.
    private final var tree_: Int32 = -1
    final var tree: Int32 {
        if tree_ < 0 { tree_ = outer?.tree ?? up.map { $0.no > 0 ? $0.no : $0.tree } ?? 0 }
        return tree_
    }
    var no: Int32 { 0 }
    /// Where this was written, if that isn't where it is: what a modifier is given is as early as the modifier.
    var outer: Node? { nil }
    /// It has screens of their own in it, which go before what is around them.
    var hosts: Bool { false }
    /// Something that is under it, and goes up as it is, comes and goes.
    final var changesInside: Bool {
        func look(_ n: Node) -> Bool { n.comesAndGoes || n.kids.contains { n.passes($0) && look($0) } }
        return kids.contains(where: look)
    }
    var comesAndGoes: Bool { false }
    /// Nothing around it puts it with others.
    final var isAlone: Bool {
        var from: Node = self
        while let n = from.up { if !n.passes(from) { return !n.holds }; from = n }
        return true
    }
    var holds: Bool { false }
    /// What is around others comes before them, and of two beside each other the first.
    final func isBefore(_ n: Node) -> Bool {
        guard depth == n.depth else { return depth < n.depth }
        var a: Node = self, b = n
        while a !== b, let x = a.up, let y = b.up { if x === y { return x.kids.first { $0 === a || $0 === b } === a }; (a, b) = (x, y) }
        return false
    }
    /// Out of the tree, for good.
    func end() {
        guard !gone else { return }
        if watched || awaits { ((self as? any Told)?.toldValues.first as? Doing)?.leaves() }
        gone = true
        for kid in kids { kid.end() }
        ended()
    }
    func ended() {}

    /// Its shape is no longer what the boxes above it were told.
    final func reshaped() {
        var at: Node? = self
        while let n = at, !n.closed, n === self || n.shown != nil || n.forgot != Self.asked { n.resized(); if n.isLent { n.lent() }; if let s = n.shown { n.last = s; n.shown = nil }; at = n.up }
        host?.unplaced()
    }
    /// Something under it shows what is beside it, which isn't on the way up from there: the field of a search around a stack or a row of tabs.
    final var isLent = false
    func lent() {}
    /// The same boxes, of other sizes.
    final func resize() {
        var at: Node? = self
        while let n = at, !n.closed, n.forgot != Self.asked { n.resized(); at = n.up }
        host?.unplaced()
    }
    /// Counts the times that sizes were asked for after some were forgotten. A node that forgot since the last one has nothing
    /// more to forget, and neither does what is above it: many that change together go up the tree once.
    private static var asked = 0, forgotten = false
    private var forgot = -1
    static func asks() { if forgotten { forgotten = false; asked += 1 } }
    /// Its own size and boxes don't come from what is under it.
    var closed: Bool { false }
    private func resized() {
        (forgot, Self.forgotten) = (Self.asked, true)
        for box in shown ?? [] { drop(box) }
    }
    /// Those that this node made: what is in them of others knows for itself.
    private func drop(_ box: Box) {
        guard box.node === self else { return }
        box.forget()
        for one in box.inside { drop(one) }
    }

    /// To be asked again before the next frame.
    final func changed() {
        if !gone { Moving.now?.touched = true }
        guard !gone, !waiting else { return }
        waiting = true
        host?.wait(self)
    }
    final func renew() { guard waiting else { return }; waiting = false; if !gone { again() } }
    /// Reads something that it is asked again for when that changes: what a view keeps, and what an `@Observable` has.
    final func reading(_ f: () -> Void) { Reading.by(self) { withObservationTracking(f) { [weak self] in self?.changedFromAnywhere() } } }
    nonisolated final func changedFromAnywhere() {
        if Thread.isMainThread { return MainActor.assumeIsolated { host?.part(); changed() } }
        nonisolated(unsafe) let m = Moving.elsewhere
        DispatchQueue.main.async { let was = Moving.now; if let m { Moving.now = m }; self.changed(); Moving.now = was }
    }
    /// The preferences that a view has ever said something of: of any other there is nothing to look for.
    static var said: Set<ObjectIdentifier> = []
    final func said<K: PreferenceKey>(_ key: K.Type) -> K.Value? { Self.said.contains(ObjectIdentifier(key)) || key == Text.LayoutKey.self ? preference(key) : nil }
    /// What it says of a preference, or what those under it say together.
    func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? {
        var all: K.Value?
        for kid in kids { if let v = kid.preference(key) { if all == nil { all = v } else { K.reduce(value: &all!) { v } } } }
        return all
    }
    /// A `Grid` says what is usual of every preference that nobody in it says: it is told, where else it isn't.
    final var hasGrid: Bool { isGrid || kids.contains(where: \.hasGrid) }
    var isGrid: Bool { false }
    /// All the nodes from here down.
    final func each(_ f: (Node) -> Void) { f(self); for kid in kids { kid.each(f) } }
    final func ups() -> Ups { Ups(at: self) }
    struct Ups: Sequence, IteratorProtocol { fileprivate var at: Node?; mutating func next() -> Node? { let n = at; at = n?.up; return n } }
    /// Whether it may keep what is under it from being seen: asked of each once, and of all above a view at every change.
    final lazy var mayHide = self is any Lazy || self is any Covers
    /// Whether it stands where a closure puts what it was given, and whether it is the one that has that, which may change apart from what the closure makes of it.
    var isPlace: Bool { false }
    var standsApart: Bool? { nil }
    /// What the nearest one around it says of how it changes, without those that speak only of what a closure makes of it.
    final func told<T>(_ of: (Node) -> T?) -> T? {
        var found: T?, before: [T?] = [], passes = false
        for one in ups() {
            if passes { passes = false; continue }
            if one.isPlace { before.append(found) } else if let apart = one.standsApart, let was = before.popLast(), apart { (found, passes) = (was, true) }
            if found == nil, !passes { found = of(one) }
            if found != nil, before.isEmpty, !passes { return found }
        }
        return found
    }
}

/// The view in a place: the node that was there, when it is for this kind of view, or a new one.
@MainActor func grow<V: View>(_ old: Node?, _ view: V, _ env: EnvironmentValues, _ up: Node) -> Node {
    // What the one above changed of the environment, or the host made again, may say what it said before.
    if !PartsNode.placed.isEmpty, let old, !old.gone, old.kind == ObjectIdentifier(V.self), let p = PartsNode.placed[ObjectIdentifier(old)], p.node.node === old, let e = p.from.node?.env { var env = env; env.take(p.says, from: e); old.take(view, env.kept(old.env)); return old }
    if let old, !old.gone, old.kind == ObjectIdentifier(V.self) { old.take(view, env.stamp == up.env.stamp && up.up != nil ? env : env.kept(old.env)); return old }
    if let old { up.lose(old) }
    let node = up.back(nil, V.self) ?? V.node(up, up.host, env)
    node.take(view, env)
    if node.born == up.host?.turn { up.host?.enters(node, under: up) }
    up.reshaped()
    return node
}

extension View {
    /// The node for this kind of view: one that asks for its body, unless the module draws it itself.
    static func node(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node {
        if let own = Self.self as? any Grown.Type { return own.newNode(up, host, env) }
        if Body.self == Never.self {
            if let own = Self.self as? any UIViewRepresentable.Type { return own.viewNode(up, host, env) }
            if let own = Self.self as? any UIViewControllerRepresentable.Type { return own.controllerNode(up, host, env) }
            unready("the SwiftUI view \(Self.self)")
        }
        return BodyNode<Self>(Self.self, up, host, env)
    }
}
/// A view that the module draws itself.
@MainActor protocol Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node }

// MARK: What a view keeps

/// The places of the properties of a kind of view that keep or ask something.
struct Kept_ {
    let at: Int, type: any DynamicProperty.Type, inside: [Kept_]
    nonisolated(unsafe) private static var known: [ObjectIdentifier: [Kept_]] = [:]
    @MainActor static func of(_ type: Any.Type) -> [Kept_] {
        if let all = known[ObjectIdentifier(type)] { return all }
        var all: [Kept_] = []
        for one in _Shape.of(type).fields {
            if let own = one.type as? any DynamicProperty.Type { all.append(Kept_(at: one.at, type: own, inside: own is any Installed.Type ? [] : of(own))) }
        }
        known[ObjectIdentifier(type)] = all
        return all
    }
    @MainActor static func install(_ all: [Kept_], _ base: UnsafeMutableRawPointer, _ node: Node, _ slots: inout [AnyObject?], _ i: inout Int) {
        for one in all {
            func open<T: DynamicProperty>(_: T.Type) {
                let p = (base + one.at).assumingMemoryBound(to: T.self)
                if T.self is any Installed.Type {
                    if i == slots.count { slots.append(nil) }
                    var own = p.pointee as! any Installed
                    own.install(node, &slots[i]); i += 1
                    p.pointee = own as! T
                } else { install(one.inside, base + one.at, node, &slots, &i) }
                p.pointee.update()
            }
            open(one.type)
        }
    }
    /// Whether anything these ask of the environment is another thing now.
    @MainActor static func moved(_ all: [Kept_], _ base: UnsafeRawPointer, _ old: EnvironmentValues, _ new: EnvironmentValues) -> Bool {
        for one in all {
            func open<T: DynamicProperty>(_: T.Type) -> Bool {
                if T.self is any Asking.Type { return ((base + one.at).assumingMemoryBound(to: T.self).pointee as! any Asking).moved(old, new) }
                return moved(one.inside, base + one.at, old, new)
            }
            if open(one.type) { return true }
        }
        return false
    }
}
/// A property that has a slot of its own in the node.
@MainActor protocol Installed: DynamicProperty { mutating func install(_ node: Node, _ slot: inout AnyObject?) }
@MainActor protocol Asking: DynamicProperty { func moved(_ old: EnvironmentValues, _ new: EnvironmentValues) -> Bool }

struct WeakNode { weak var node: Node? }
/// A value that nodes read: a change of it asks them again.
final class Cell<T>: @unchecked Sendable {
    private var made: T?, make: (() -> T)?
    private var readers: [ObjectIdentifier: WeakNode] = [:], isKnown = false
    init(_ v: T) { made = .some(v) }
    /// A value that is made when somebody asks for it: that of a view which never shows isn't.
    init(later make: @escaping () -> T) { self.make = make }
    private var own: T {
        get { if let made { return made }; let v = make!(); made = .some(v); make = nil; return v }
        set { made = .some(newValue); make = nil }
    }
    /// One of its own for a place in the tree, with the same value to begin with.
    var fresh: Cell { if made == nil, let make { return Cell(later: make) }; return Cell(own) }
    var value: T {
        get { if let now = Reading.now, Thread.isMainThread, readers[ObjectIdentifier(now)]?.node !== now { readers[ObjectIdentifier(now)] = WeakNode(node: now); isKnown = true }; return own }
        set {
            // Somebody has read it, and has heard already that it changed.
            if isKnown, readers.isEmpty, let parts = _beforeItChanges, !alike(own, newValue) { parts() }
            guard !readers.isEmpty else { own = newValue; return }
            // What was changed before, in another way, is on its way with the values there were then.
            if Thread.isMainThread { MainActor.assumeIsolated { for one in readers.values { one.node?.host?.part() } } }
            let was = own
            own = newValue
            guard !alike(was, newValue) else { return }
            let all = readers.values
            readers = [:]
            for one in all { one.node?.changedFromAnywhere() }
        }
    }
    var quiet: T { get { own } set { own = newValue } }
}

/// Whether two values are the same as far as anybody could tell: by who they are, or by their bytes and fields, and by `==` only where it is the system's own.
func alike<T>(_ a: T, _ b: T) -> Bool {
    withUnsafeBytes(of: a) { x in withUnsafeBytes(of: b) { y in
        guard let x = x.baseAddress, let y = y.baseAddress else { return true }
        return _alike(T.self, x, y) { shape, x, y in
            if shape.kind == .object {
                let (a, b) = (Unmanaged<AnyObject>.fromOpaque(x.load(as: UnsafeRawPointer.self)).takeUnretainedValue(), Unmanaged<AnyObject>.fromOpaque(y.load(as: UnsafeRawPointer.self)).takeUnretainedValue())
                if let a = a as? SaidOfView { return (b as? SaidOfView).map { a.same($0) } }
                return (a as? Source).map { $0.same(b) }
            }
            if shape.note == 0 { let t = shape.type; shape.note = t is any Kept__.Type ? 1 : 2 }
            return shape.note == 1 ? true : nil
        }
    } }
}
/// What a view keeps isn't part of what it was given.
protocol Kept__ {}

// MARK: A view with a body

final class BodyNode<V: View>: Node {
    private var view: V?, last: V.Body?, kid: Node?, slots: [AnyObject?] = []
    /// One that is on its way starts from what it was.
    private var start: V?
    private let kept = Kept_.of(V.self)
    override var kids: [Node] { kid.map { [$0] } ?? [] }
    override var aroundNothing: [Box] { kid?.aroundNothing ?? [] }

    override func take(_ new: Any, _ env: EnvironmentValues) {
        let new = new as! V, old = self.env
        if let view, isStirred, V.self is any Animatable.Type { let still = ways == nil; set(0, from: view, old, to: new, env); if still, ways != nil { start = view } }
        self.env = env
        if let view, let last, !waiting, alike(view, new) {
            let moved = env.stamp != old.stamp
            if !moved { return }
            if !withUnsafeBytes(of: view, { Kept_.moved(kept, $0.baseAddress!, old, env) }) { kid = grow(kid, last, env, self); return }
        }
        view = new
        waiting = false
        again()
    }
    override func again() {
        guard var view else { return }
        var i = 0
        withUnsafeMutableBytes(of: &view) { bytes in if let base = bytes.baseAddress { Kept_.install(kept, base, self, &slots, &i) } }
        self.view = view
        // One that says how it is on its way is asked again and again until it is there.
        if ways != nil { let on = now(0, view); if let start { view = start; self.start = nil; host?.beat(self) } else { view = on; if ways != nil { host?.beat(self) } } }
        var body: V.Body?
        Reading.by(self) {
            withObservationTracking { body = view.body } onChange: { [weak self] in self?.changedFromAnywhere() }
        }
        last = body
        host?.bodies += 1
        kid = grow(kid, body!, env, self)
    }
    override func ended() { slots = []; view = nil; last = nil }
}

/// A node with one view under it.
class OneNode: Node {
    var kid: Node?
    override var kids: [Node] { kid.map { [$0] } ?? [] }
}
/// Views one after the other, with no place of their own.
class SomeNode: Node {
    var all: [Node] = []
    override var kids: [Node] { all }
}
