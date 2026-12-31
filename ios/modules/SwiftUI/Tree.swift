@_spi(Reflection) import Swift

// The tree of a screen. A view is a value that is made again and again; a node is the place it has in the tree, and stays
// for as long as the same kind of view is in that place. What a view keeps (`@State` and the like) lives in its node.
//
//   Host ── Node ── Node …     one node for each view, by the way the views were written
//             │
//            Box  ── Box  …     what takes room on the screen: a group has none of its own, a `padding` around three views three

/// Whose body is being asked for: what it reads is what it is asked again for.
enum Reading {
    nonisolated(unsafe) static var now: Node?
    static func by(_ node: Node?, _ f: () -> Void) { let was = now; now = node; defer { now = was }; f() }
}

@MainActor class Node {
    let kind: ObjectIdentifier
    weak var host: Host?
    private(set) weak var up: Node?
    let depth: Int
    var env: EnvironmentValues
    private(set) var gone = false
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
    /// Whether the boxes of this one under it go up as they are, or each with something around it.
    final var watched = false
    func passes(_ kid: Node) -> Bool { true }
    /// Out of the tree, for good.
    func end() {
        guard !gone else { return }
        gone = true
        for kid in kids { kid.end() }
        ended()
    }
    func ended() {}

    /// Its shape is no longer what the boxes above it were told.
    final func reshaped() {
        var at: Node? = self
        while let n = at, !n.closed, n === self || n.shown != nil || n.forgot != Self.asked { n.resized(); if let s = n.shown { n.last = s; n.shown = nil }; at = n.up }
        host?.unplaced()
    }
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
    nonisolated final func changedFromAnywhere() {
        if Thread.isMainThread { MainActor.assumeIsolated { changed() } } else { DispatchQueue.main.async { self.changed() } }
    }
    /// What it says of a preference, or what those under it say together.
    func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? {
        var all: K.Value?
        for kid in kids { if let v = kid.preference(key) { if all == nil { all = v } else { K.reduce(value: &all!) { v } } } }
        return all
    }
    /// All the nodes from here down.
    final func each(_ f: (Node) -> Void) { f(self); for kid in kids { kid.each(f) } }
    final func ups() -> some Sequence<Node> { sequence(first: self) { $0.up } }
}

/// The view in a place: the node that was there, when it is for this kind of view, or a new one.
@MainActor func grow<V: View>(_ old: Node?, _ view: V, _ env: EnvironmentValues, _ up: Node) -> Node {
    if let old, !old.gone, old.kind == ObjectIdentifier(V.self) { old.take(view, env); return old }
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
        _ = _forEachField(of: type) { _, at, type, _ in
            if let own = type as? any DynamicProperty.Type { all.append(Kept_(at: at, type: own, inside: own is any Installed.Type ? [] : of(own))) }
            return true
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
    private var readers: [ObjectIdentifier: WeakNode] = [:]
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
        get { if let now = Reading.now, Thread.isMainThread, readers[ObjectIdentifier(now)]?.node !== now { readers[ObjectIdentifier(now)] = WeakNode(node: now) }; return own }
        set {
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

/// Whether two values are the same as far as anybody could tell: by their own `==`, by who they are, or by their bytes and fields.
func alike<T>(_ a: T, _ b: T) -> Bool {
    if T.self is AnyObject.Type { return (a as AnyObject) === (b as AnyObject) }
    if let a = a as? any Equatable { return equal(a, b) }
    return withUnsafeBytes(of: a) { x in withUnsafeBytes(of: b) { y in alikeBytes(T.self, x.baseAddress, y.baseAddress) } }
}
private func equal<E: Equatable>(_ a: E, _ b: Any) -> Bool { (b as? E).map { $0 == a } ?? false }
private func alikeBytes(_ type: Any.Type, _ x: UnsafeRawPointer?, _ y: UnsafeRawPointer?) -> Bool {
    func open<T>(_: T.Type) -> Bool {
        guard let x, let y else { return true }
        let size = MemoryLayout<T>.size
        if _isPOD(T.self) { return memcmp(x, y, size) == 0 }
        if T.self is AnyClass { return x.load(as: UnsafeRawPointer?.self) == y.load(as: UnsafeRawPointer?.self) }
        if T.self is any Equatable.Type {
            let (a, b) = (x.assumingMemoryBound(to: T.self).pointee, y.assumingMemoryBound(to: T.self).pointee)
            let one = a as! any Equatable
            return equal(one, b)
        }
        if T.self is any Kept__.Type { return true }
        // What the runtime says a type is, in its first word.
        switch unsafeBitCast(T.self as Any.Type, to: UnsafePointer<Int>.self).pointee {
        case 0x200, 0x301: // A struct, a tuple.
            var same = true
            _ = _forEachField(of: T.self) { _, at, type, _ in same = alikeBytes(type, x + at, y + at); return same }
            return same
        case 0x202: return (x.assumingMemoryBound(to: T.self).pointee as! any Maybe).same(y.assumingMemoryBound(to: T.self).pointee)
        case 0x303: // A value of any type, or of any that has a protocol: its bytes start as those of an `Any`, but for a class's or an error's.
            let flags = unsafeBitCast(T.self as Any.Type, to: UnsafePointer<UInt>.self)[1]
            guard flags & 0x8000_0000 != 0, flags & 0x3F00_0000 == 0 else { break }
            let a = x.assumingMemoryBound(to: Any.self).pointee, b = y.assumingMemoryBound(to: Any.self).pointee
            func one<V>(_ v: V) -> Bool { (b as? V).map { alike(v, $0) } ?? false }
            return _openExistential(a, do: one)
        default: break
        }
        // A closure, an enum with something in it: the same bytes are the same thing.
        return memcmp(x, y, size) == 0
    }
    return _openExistential(type, do: open)
}
private protocol Maybe { func same(_ other: Any) -> Bool }
extension Optional: Maybe {
    func same(_ other: Any) -> Bool { guard let other = other as? Wrapped? else { return false }; return switch (self, other) { case (nil, nil): true; case (let a?, let b?): alike(a, b); default: false } }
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
