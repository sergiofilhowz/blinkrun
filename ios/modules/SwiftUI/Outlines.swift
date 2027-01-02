import Foundation

// Lists that are trees, sections that fold, and the room between sections.

// MARK: Trees

/// A row for each thing of a tree, and under those that have some in them, what opens these.
public struct OutlineGroup<Data: RandomAccessCollection, ID: Hashable, Parent, Leaf, Subgroup> {
    let all: [One]
    struct One: Identifiable { let id: ID, leaf: () -> Leaf, inner: (() -> AnyView)?; var under: (() -> [One])? = nil }
}
/// What is inside a thing of a tree.
public struct OutlineSubgroupChildren: View {
    let of: () -> AnyView
    public var body: some View { of() }
}
extension OutlineGroup: View where Parent: View, Leaf: View, Subgroup: View {
    public var body: some View {
        ForEach(all) { one in
            if let inner = one.inner { DisclosureGroup { OutlineSubgroupChildren(of: inner) } label: { one.leaf() } } else { one.leaf() }
        }
    }
}
extension OutlineGroup where Parent: View, Parent == Leaf, Subgroup == DisclosureGroup<Parent, OutlineSubgroupChildren> {
    nonisolated private init(_ all: some Sequence<Data.Element>, _ id: @escaping (Data.Element) -> ID, _ children: @escaping (Data.Element) -> Data?, _ content: @escaping (Data.Element) -> Leaf) {
        self.all = all.map { e in One(id: id(e), leaf: { content(e) }, inner: children(e).map { d in { AnyView(Self(d, id, children, content)) } }) }
    }
    public nonisolated init<DataElement>(_ root: DataElement, id: KeyPath<DataElement, ID>, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where DataElement == Data.Element { self.init(CollectionOfOne(root), { $0[keyPath: id] }, { $0[keyPath: children] }, content) }
    public nonisolated init<DataElement>(_ data: Data, id: KeyPath<DataElement, ID>, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where DataElement == Data.Element { self.init(data, { $0[keyPath: id] }, { $0[keyPath: children] }, content) }
}
extension OutlineGroup where ID == Data.Element.ID, Parent: View, Parent == Leaf, Subgroup == DisclosureGroup<Parent, OutlineSubgroupChildren>, Data.Element: Identifiable {
    public nonisolated init<DataElement>(_ root: DataElement, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement: Identifiable, DataElement == Data.Element { self.init(CollectionOfOne(root), { $0.id }, { $0[keyPath: children] }, content) }
    public nonisolated init<DataElement>(_ data: Data, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement: Identifiable, DataElement == Data.Element { self.init(data, { $0.id }, { $0[keyPath: children] }, content) }
}
/// Of things that the rows may change: each has a way to its own, and through that to what is in it.
extension OutlineGroup where Parent: View, Parent == Leaf, Subgroup == DisclosureGroup<Parent, OutlineSubgroupChildren> {
    public nonisolated init<C, E>(_ root: Binding<E>, id: KeyPath<E, ID>, children: WritableKeyPath<E, C?>, @ViewBuilder content: @escaping (Binding<E>) -> Leaf) where Data == Binding<C>, C: MutableCollection & RandomAccessCollection, E == C.Element { self.init(CollectionOfOne(root), { $0.wrappedValue[keyPath: id] }, { Binding<C>($0[dynamicMember: children]) }, content) }
    public nonisolated init<C, E>(_ data: Binding<C>, id: KeyPath<E, ID>, children: WritableKeyPath<E, C?>, @ViewBuilder content: @escaping (Binding<E>) -> Leaf) where Data == Binding<C>, C: MutableCollection & RandomAccessCollection, E == C.Element { self.init(data, { $0.wrappedValue[keyPath: id] }, { Binding<C>($0[dynamicMember: children]) }, content) }
    public nonisolated init<C, E>(_ root: Binding<E>, children: WritableKeyPath<E, C?>, @ViewBuilder content: @escaping (Binding<E>) -> Leaf) where Data == Binding<C>, ID == E.ID, C: MutableCollection & RandomAccessCollection, E: Identifiable, E == C.Element { self.init(root, id: \.id, children: children, content: content) }
    public nonisolated init<C, E>(_ data: Binding<C>, children: WritableKeyPath<E, C?>, @ViewBuilder content: @escaping (Binding<E>) -> Leaf) where Data == Binding<C>, ID == E.ID, C: MutableCollection & RandomAccessCollection, E: Identifiable, E == C.Element { self.init(data, id: \.id, children: children, content: content) }
}
extension List where SelectionValue == Never {
    public nonisolated init<Data: MutableCollection & RandomAccessCollection, RowContent: View>(_ data: Binding<Data>, children: WritableKeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == OutlineGroup<Binding<Data>, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data.Element: Identifiable { (choice, content) = (nil, OutlineGroup(data, children: children, content: rowContent)) }
    public nonisolated init<Data: MutableCollection & RandomAccessCollection, ID: Hashable, RowContent: View>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, children: WritableKeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == OutlineGroup<Binding<Data>, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>> { (choice, content) = (nil, OutlineGroup(data, id: id, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, RowContent: View>(_ data: Data, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data.Element: Identifiable { (choice, content) = (nil, OutlineGroup(data, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, ID: Hashable, RowContent: View>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>> { (choice, content) = (nil, OutlineGroup(data, id: id, children: children, content: rowContent)) }
}
extension List where SelectionValue: Hashable {
    public nonisolated init<Data: RandomAccessCollection, RowContent: View>(_ data: Data, children: KeyPath<Data.Element, Data?>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data.Element: Identifiable { (choice, content) = (selection.map { Choice($0) }, OutlineGroup(data, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, RowContent: View>(_ data: Data, children: KeyPath<Data.Element, Data?>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data.Element: Identifiable { (choice, content) = (selection.map { Choice($0) }, OutlineGroup(data, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, ID: Hashable, RowContent: View>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>> { (choice, content) = (selection.map { Choice($0) }, OutlineGroup(data, id: id, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, ID: Hashable, RowContent: View>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>> { (choice, content) = (selection.map { Choice($0) }, OutlineGroup(data, id: id, children: children, content: rowContent)) }
}

// MARK: Sections that fold

extension Section where Parent: View, Content: View, Footer == EmptyView {
    public nonisolated init(isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) { self.init(header: header(), content: content(), footer: EmptyView(), open: isExpanded) }
}
extension Section where Parent == Text, Content: View, Footer == EmptyView {
    public nonisolated init(_ k: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) { self.init(header: Text(k), content: content(), footer: EmptyView(), open: isExpanded) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) { self.init(header: Text(s), content: content(), footer: EmptyView(), open: isExpanded) }
}
/// What a row of a list opens. Shut again it isn't seen, and what was open in it is open when it is seen again.
struct Inside: View {
    let open: Bool, content: () -> AnyView
    var body: Never { fatalError() }
}
extension Inside: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { InsideNode(Self.self, up, host, env) } }
final class InsideNode: OneNode {
    private var open = false
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let v = v as! Inside, was = open
        (self.env, open) = (env, v.open)
        if was != open { kid?.folded = !open; reshaped() }
        if open { kid = grow(kid, v.content(), env, self) }
    }
    override func makeBoxes() -> [Box] { open ? super.makeBoxes() : [] }
}
/// The rows, as long as they are to be seen.
struct Folded<C: View>: View {
    let open: Binding<Bool>, content: C
    var body: some View { if open.wrappedValue { content } }
}
/// The header of a section that folds: in a sidebar a finger on it does that, in other lists only the app.
struct FoldingHead<P: View>: View {
    let open: Binding<Bool>, head: P
    @Environment(\.self) private var env
    var body: some View {
        if env.told["listStyle"]?.first is SidebarListStyle {
            Button { withAnimation { open.wrappedValue.toggle() } } label: { HStack { head; Spacer(minLength: 0); Chevron(open: open.wrappedValue, black: true) }.contentShape(Rectangle()).kept("opens") }.buttonStyle(QuietButtonStyle())
        } else { head }
    }
}

// MARK: The room that a section has

public struct ListSectionSpacing: Sendable {
    enum Own: Sendable { case usual, compact, custom(CGFloat) }
    let own: Own
    public static let `default` = Self(own: .usual), compact = Self(own: .compact)
    public static func custom(_ n: CGFloat) -> Self { Self(own: .custom(n)) }
    /// What a section gives to the room between it and the next one: nothing, if a header or a footer of its own is there and no number was said.
    func half(tied: Bool) -> CGFloat { switch own { case .usual: tied ? 0 : 17.5; case .compact: tied ? 0 : 6; case .custom(let n): n / 2 } }
}
/// What a section keeps free at its sides, and to the sections over it and under it.
struct SectionRoom {
    var leading: CGFloat, trailing: CGFloat, top: CGFloat?, bottom: CGFloat?
    let spacing: ListSectionSpacing?
    init(_ e: EnvironmentValues, _ kind: ListKind) {
        (leading, trailing) = (kind.side, kind.side)
        spacing = e.told("listSectionSpacing")
        guard !kind.isBare else { return }
        for one in (e[told: "listSectionMargins"] ?? []).compactMap({ $0 as? [Any] }) {
            guard let at = one[0] as? Edge.Set, let n = one[1] as? CGFloat else { continue }
            if at.contains(.leading) { leading = n }; if at.contains(.trailing) { trailing = n }; if at.contains(.top) { top = n }; if at.contains(.bottom) { bottom = n }
        }
    }
}
extension EdgeInsets {
    mutating func set(_ e: Edge.Set, _ n: CGFloat) { if e.contains(.top) { top = n }; if e.contains(.leading) { leading = n }; if e.contains(.bottom) { bottom = n }; if e.contains(.trailing) { trailing = n } }
}
