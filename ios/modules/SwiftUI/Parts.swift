// The views of a view, one by one, for a container of the app's own: `Group(subviews:)`, `ForEach(sections:)` and the like.

/// One of them. It is where the app puts it, and keeps what it has.
public struct Subview: View, Basic, Identifiable {
    public struct ID: Hashable, @unchecked Sendable { let own: ObjectIdentifier }
    /// Whether all of a container are of one size
    public enum ContainerSizingOptions: Sendable { case uniform(axis: Axis.Set), variable }
    public let id: ID
    public let containerValues: ContainerValues
    let owner: WeakNode
}
public struct SubviewsCollection: RandomAccessCollection, View {
    let all: ArraySlice<Subview>
    init(_ a: [Subview]) { all = a[...] }
    private init(_ s: ArraySlice<Subview>) { all = s }
    public nonisolated var startIndex: Int { all.startIndex }
    public nonisolated var endIndex: Int { all.endIndex }
    public nonisolated subscript(i: Int) -> Subview { all[i] }
    public nonisolated subscript(r: Range<Int>) -> SubviewsCollectionSlice { SubviewsCollectionSlice(all: all[r]) }
    public var body: some View { ForEach(all) { $0 } }
}
public struct SubviewsCollectionSlice: RandomAccessCollection, View {
    let all: ArraySlice<Subview>
    public nonisolated var startIndex: Int { all.startIndex }
    public nonisolated var endIndex: Int { all.endIndex }
    public nonisolated subscript(i: Int) -> Subview { all[i] }
    public nonisolated subscript(r: Range<Int>) -> SubviewsCollectionSlice { SubviewsCollectionSlice(all: all[r]) }
    public var body: some View { ForEach(all) { $0 } }
}
/// A section of them. Views that aren't in one are together in a section without a header.
public struct SectionConfiguration: Identifiable {
    public struct ID: Hashable, @unchecked Sendable { let own: ObjectIdentifier }
    public let id: ID
    public let containerValues: ContainerValues
    public let header: SubviewsCollection, footer: SubviewsCollection, content: SubviewsCollection, actions: Actions
    /// What `sectionActions` said can be done with it
    public struct Actions: View { let own: SubviewsCollection; public var body: some View { own } }
}
public struct SectionCollection: RandomAccessCollection {
    let all: [SectionConfiguration]
    public nonisolated var startIndex: Int { 0 }
    public nonisolated var endIndex: Int { all.count }
    public nonisolated subscript(i: Int) -> SectionConfiguration { all[i] }
}
public struct GroupElementsOfContent<Subviews: View, Content: View>: View, Basic { let of: Subviews, make: (SubviewsCollection) -> Content }
public struct GroupSectionsOfContent<Sections: View, Content: View>: View, Basic { let of: Sections, make: (SectionCollection) -> Content }
extension Group {
    public nonisolated init<Base: View, Result: View>(subviews view: Base, @ViewBuilder transform: @escaping (SubviewsCollection) -> Result) where Content == GroupElementsOfContent<Base, Result> { self.init { GroupElementsOfContent(of: view, make: transform) } }
    public nonisolated init<Base: View, Result: View>(sections view: Base, @ViewBuilder transform: @escaping (SectionCollection) -> Result) where Content == GroupSectionsOfContent<Base, Result> { self.init { GroupSectionsOfContent(of: view, make: transform) } }
}
/// What a `ForEach` of views has for data: it knows them once they are in the tree.
public struct ForEachSubviewCollection<Content: View>: RandomAccessCollection, FromViews {
    let of: any View
    public nonisolated var startIndex: Int { 0 }
    public nonisolated var endIndex: Int { 0 }
    public nonisolated subscript(i: Int) -> Subview { unready("the views of a ForEach before it is on the screen") }
    static func node(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node {
        typealias All = ForEach<Self, Subview.ID, Content>
        return PartsNode(All.self, up, host, env, sections: false) { v in let v = v as! All; return (v.data.of, { found in ForEach(found.views) { v.content($0) } }) }
    }
}
public struct ForEachSectionCollection<Content: View>: RandomAccessCollection, FromViews {
    let of: any View
    public nonisolated var startIndex: Int { 0 }
    public nonisolated var endIndex: Int { 0 }
    public nonisolated subscript(i: Int) -> SectionConfiguration { unready("the sections of a ForEach before it is on the screen") }
    static func node(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node {
        typealias All = ForEach<Self, SectionConfiguration.ID, Content>
        return PartsNode(All.self, up, host, env, sections: true) { v in let v = v as! All; return (v.data.of, { found in ForEach(found.sections.all) { v.content($0) } }) }
    }
}
@MainActor protocol FromViews { static func node(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node }
extension ForEach {
    public nonisolated init<V: View>(subviews view: V, @ViewBuilder content: @escaping (Subview) -> Content) where Data == ForEachSubviewCollection<Content>, ID == Subview.ID, Content: View { self.init(data: ForEachSubviewCollection(of: view), id: { $0.id }, content: content) }
    public nonisolated init<V: View>(sections view: V, @ViewBuilder content: @escaping (SectionConfiguration) -> Content) where Data == ForEachSectionCollection<Content>, ID == SectionConfiguration.ID, Content: View { self.init(data: ForEachSectionCollection(of: view), id: { $0.id }, content: content) }
}
extension GroupElementsOfContent: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PartsNode(Self.self, up, host, env, sections: false) { v in let v = v as! Self; return (v.of, { v.make($0.views) }) } } }
extension GroupSectionsOfContent: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PartsNode(Self.self, up, host, env, sections: true) { v in let v = v as! Self; return (v.of, { v.make($0.sections) }) } } }

/// Has the views that it takes apart, and what the app makes of them. Only the second shows.
final class PartsNode: Node {
    struct Found { var views = SubviewsCollection([]), sections = SectionCollection(all: []) }
    private let read: (Any) -> (of: any View, make: (Found) -> any View)
    /// Whether a `Section` under it is one thing with a header, rows and a footer.
    let sections: Bool
    private var view: (of: any View, make: (Found) -> any View)?, base: Node?, made_: Node?
    private var was: [ObjectIdentifier] = [], parts: [ObjectIdentifier: Box] = [:], lent: [WeakNode] = []
    /// What the places say where the app put them, for the views there: a font, a color. By the outermost node that is one of them and nothing else.
    static var placed: [ObjectIdentifier: (node: WeakNode, says: EnvironmentValues.Beyond, from: WeakNode)] = [:]
    private var says: [ObjectIdentifier: EnvironmentValues.Beyond] = [:], makes = false, isOther = false, times = 0
    init(_ kind: Any.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues, sections: Bool, _ read: @escaping (Any) -> (of: any View, make: (Found) -> any View)) { (self.read, self.sections) = (read, sections); super.init(kind, up, host, env) }
    override var kids: [Node] { [base, made_].compactMap { $0 } }
    override func passes(_ kid: Node) -> Bool { kid === made_ }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        (view, self.env, waiting) = (read(v), env, false)
        guard let view else { return }
        growBase(view.of)
        again()
    }
    private func growBase(_ v: some View) {
        var env = env
        if times > 0 { env[told: "parts"] = [times] }
        base = grow(base, v, env, self)
    }
    /// Somebody put one of them where the environment is another.
    fileprivate func put(_ k: ObjectIdentifier, in e: EnvironmentValues) {
        let new = e.beyond(env)
        switch (says[k], new) { case (nil, nil): return; case (let a?, let b?) where a.says(b): return; default: break }
        says[k] = new
        if makes { isOther = true } else { dress() }
    }
    private func dress() {
        guard let view, let base else { return }
        isOther = false
        for (k, b) in parts {
            guard var n = b.core.node else { continue }
            while n !== base, let up = n.up, !(n.boxes.contains { $0 === b }) { n = up }
            while n !== base, let up = n.up, up.boxes.count == 1, up.boxes[0] === b { n = up }
            Self.placed[ObjectIdentifier(n)] = says[k].map { (WeakNode(node: n), $0, WeakNode(node: self)) }
        }
        times += 1
        growBase(view.of)
        let all = base.boxes
        was = all.map { ObjectIdentifier($0) }
        func one(_ b: Box) { parts[ObjectIdentifier(b.core.node ?? self)] = b }
        for b in all { if sections, let s = b.section { (s.header + s.footer + s.rows).forEach(one) } else { one(b) } }
        for l in lent { l.node?.reshaped() }
    }
    private func forget(all: Bool) { if !Self.placed.isEmpty { Self.placed = Self.placed.filter { $0.value.node.node?.gone == false && !(all && $0.value.from.node === self) } } }
    override func again() {
        guard let view, let base else { return }
        (makes, isOther) = (true, false)
        defer { makes = false; if isOther { dress() } }
        if !says.isEmpty { forget(all: false) }
        let all = base.boxes
        was = all.map { ObjectIdentifier($0) }
        parts = [:]
        func one(_ b: Box) -> Subview { let k = ObjectIdentifier(b.core.node ?? self); parts[k] = b; return Subview(id: .init(own: k), containerValues: b.said, owner: WeakNode(node: self)) }
        var found = Found()
        if sections {
            var out: [SectionConfiguration] = [], loose: [Subview] = []
            func close() { if let first = loose.first { out.append(SectionConfiguration(id: .init(own: first.id.own), containerValues: ContainerValues(), header: .init([]), footer: .init([]), content: .init(loose), actions: .init(own: .init([])))); loose = [] } }
            for b in all {
                guard let s = b.section else { loose.append(one(b)); continue }
                close()
                out.append(SectionConfiguration(id: .init(own: ObjectIdentifier(s.node ?? self)), containerValues: b.said, header: .init(s.header.map(one)), footer: .init(s.footer.map(one)), content: .init(s.content.map(one)), actions: .init(own: .init(s.actions.map(one)))))
            }
            close()
            found.sections = SectionCollection(all: out)
        } else { found.views = SubviewsCollection(all.map(one)) }
        func open(_ v: some View) { made_ = grow(made_, v, env, self) }
        open(view.make(found))
        lent.removeAll { $0.node?.gone != false }
        for l in lent { l.node?.reshaped() }
    }
    func lends(to n: PartNode, _ k: ObjectIdentifier) -> Box? { if !lent.contains(where: { $0.node === n }) { lent.append(WeakNode(node: n)) }; return parts[k] }
    override func makeBoxes() -> [Box] {
        // Another view under it than when the app was asked: it is asked again.
        if let base, base.boxes.map({ ObjectIdentifier($0) }) != was { changed() }
        return made_?.boxes ?? []
    }
    override func ended() { view = nil; if !says.isEmpty { forget(all: true) } }
}
/// The place where the app puts one of them.
final class PartNode: Node {
    private var of: Subview?
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! Subview
        if of?.id != v.id { reshaped() }
        (of, self.env) = (v, env)
        (v.owner.node as? PartsNode)?.put(v.id.own, in: env)
    }
    override func makeBoxes() -> [Box] { of.flatMap { ($0.owner.node as? PartsNode)?.lends(to: self, $0.id.own) }.map { [$0] } ?? [] }
}
extension Subview: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PartNode(Self.self, up, host, env) } }
extension Box {
    /// The `ForEach` that made it, and which of that it is
    var place: (of: Node, at: Int)? {
        var from = sequence(first: self, next: { ($0 as? Around)?.own }).reversed().first?.node
        while let n = from, let up = n.up { if let e = up as? any Named { return e.all.firstIndex { $0 === n }.map { (up, e.awake[$0]) } }; from = up }
        return nil
    }
    /// What `containerValue` and `tag` say of it.
    var said: ContainerValues {
        var out = ContainerValues()
        out.named = place.flatMap { ($0.of as? any Named)?.picked(at: $0.at) }
        // The nearest to the view counts: it is read last.
        for one in sequence(first: self, next: { ($0 as? Around)?.own }) {
            guard let m = one as? Marked else { continue }
            if m.name == "tag", let v = m.values.first { (out.tagged, out.isExact) = (v, m.values.count > 1) }
            if m.name == "containerValue", let v = m.values.first as? any SaysOfItself { v.say(to: &out) }
        }
        return out
    }
}
private protocol SaysOfItself { func say(to all: inout ContainerValues) }
struct SaidOfItself<V>: SaysOfItself { let path: WritableKeyPath<ContainerValues, V>, value: V; func say(to all: inout ContainerValues) { all[keyPath: path] = value } }
extension ContainerValues {
    public func tag<V: Hashable>(for: V.Type) -> V? { isExact ? tagged.flatMap { type(of: $0) == V.self ? $0 as? V : nil } : (tagged as? AnyHashable)?.base as? V ?? tagged as? V }
    /// What it is in a picker: its tag, or else what its `ForEach` knows it by
    func stands<V: Hashable>(for: V.Type) -> V? { tag(for: V.self) ?? named?.base as? V }
    public func hasTag<V: Hashable>(_ v: V) -> Bool { tag(for: V.self) == v }
}
