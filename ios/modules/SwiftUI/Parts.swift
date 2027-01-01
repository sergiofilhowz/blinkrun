// The views of a view, one by one, for a container of the app's own: `Group(subviews:)`, `ForEach(sections:)` and the like.

/// One of them. It is where the app puts it, and keeps what it has.
public struct Subview: View, Basic, Identifiable {
    public struct ID: Hashable, @unchecked Sendable { let own: ObjectIdentifier }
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
    public let header: SubviewsCollection, footer: SubviewsCollection, content: SubviewsCollection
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
    init(_ kind: Any.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues, sections: Bool, _ read: @escaping (Any) -> (of: any View, make: (Found) -> any View)) { (self.read, self.sections) = (read, sections); super.init(kind, up, host, env) }
    override var kids: [Node] { [base, made_].compactMap { $0 } }
    override func passes(_ kid: Node) -> Bool { kid === made_ }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        (view, self.env, waiting) = (read(v), env, false)
        guard let view else { return }
        func open(_ v: some View) { base = grow(base, v, env, self) }
        open(view.of)
        again()
    }
    override func again() {
        guard let view, let base else { return }
        let all = base.boxes
        was = all.map { ObjectIdentifier($0) }
        parts = [:]
        func one(_ b: Box) -> Subview { let k = ObjectIdentifier(b.core.node ?? self); parts[k] = b; return Subview(id: .init(own: k), containerValues: b.said, owner: WeakNode(node: self)) }
        var found = Found()
        if sections {
            var out: [SectionConfiguration] = [], loose: [Subview] = []
            func close() { if let first = loose.first { out.append(SectionConfiguration(id: .init(own: first.id.own), containerValues: ContainerValues(), header: .init([]), footer: .init([]), content: .init(loose))); loose = [] } }
            for b in all {
                guard let s = b.section else { loose.append(one(b)); continue }
                close()
                out.append(SectionConfiguration(id: .init(own: ObjectIdentifier(s.node ?? self)), containerValues: b.said, header: .init(s.header.map(one)), footer: .init(s.footer.map(one)), content: .init(s.rows.map(one))))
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
    override func ended() { view = nil }
}
/// The place where the app puts one of them.
final class PartNode: Node {
    private var of: Subview?
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! Subview
        if of?.id != v.id { reshaped() }
        (of, self.env) = (v, env)
    }
    override func makeBoxes() -> [Box] { of.flatMap { ($0.owner.node as? PartsNode)?.lends(to: self, $0.id.own) }.map { [$0] } ?? [] }
}
extension Subview: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PartNode(Self.self, up, host, env) } }
extension Box {
    /// What `containerValue` and `tag` say of it.
    var said: ContainerValues {
        var out = ContainerValues()
        // The nearest to the view counts: it is read last.
        for one in sequence(first: self, next: { ($0 as? Around)?.own }) {
            guard let m = one as? Marked else { continue }
            if m.name == "tag", let v = m.values.first { out.tagged = v }
            if m.name == "containerValue", m.values.count == 2 {
                func set<V>(_ v: V) { if let p = m.values[0] as? WritableKeyPath<ContainerValues, V> { out[keyPath: p] = v } }
                set(m.values[1])
            }
        }
        return out
    }
}
extension ContainerValues {
    public func tag<V: Hashable>(for: V.Type) -> V? { (tagged as? AnyHashable)?.base as? V ?? tagged as? V }
    public func hasTag<V: Hashable>(_ v: V) -> Bool { tag(for: V.self) == v }
}
