import Foundation

// Lists that are trees, sections that fold, and the room between sections.

// MARK: Trees

/// A row for each thing of a tree, and under those that have some in them, what opens these.
public struct OutlineGroup<Data: RandomAccessCollection, ID: Hashable, Parent, Leaf, Subgroup> {
    let all: [One]
    struct One: Identifiable { let id: ID, leaf: () -> Leaf, inner: (() -> AnyView)? }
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
extension List where Selection == Never {
    public nonisolated init<Data: RandomAccessCollection, RowContent: View>(_ data: Data, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data.Element: Identifiable { (choice, content) = (nil, OutlineGroup(data, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, ID: Hashable, RowContent: View>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>> { (choice, content) = (nil, OutlineGroup(data, id: id, children: children, content: rowContent)) }
}
extension List where Selection: Hashable {
    public nonisolated init<Data: RandomAccessCollection, RowContent: View>(_ data: Data, children: KeyPath<Data.Element, Data?>, selection: Binding<Selection?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data.Element: Identifiable { (choice, content) = (selection.map { Choice($0) }, OutlineGroup(data, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, RowContent: View>(_ data: Data, children: KeyPath<Data.Element, Data?>, selection: Binding<Set<Selection>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data.Element: Identifiable { (choice, content) = (selection.map { Choice($0) }, OutlineGroup(data, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, ID: Hashable, RowContent: View>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, selection: Binding<Selection?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>> { (choice, content) = (selection.map { Choice($0) }, OutlineGroup(data, id: id, children: children, content: rowContent)) }
    public nonisolated init<Data: RandomAccessCollection, ID: Hashable, RowContent: View>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, selection: Binding<Set<Selection>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>> { (choice, content) = (selection.map { Choice($0) }, OutlineGroup(data, id: id, children: children, content: rowContent)) }
}

// MARK: Sections that fold

extension Section where Parent: View, Content: View, Footer == EmptyView {
    public nonisolated init(isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) { self.init(header: header(), content: content(), footer: EmptyView(), open: isExpanded) }
}
extension Section where Parent == Text, Content: View, Footer == EmptyView {
    public nonisolated init(_ k: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) { self.init(header: Text(k), content: content(), footer: EmptyView(), open: isExpanded) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) { self.init(header: Text(s), content: content(), footer: EmptyView(), open: isExpanded) }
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
            Button { withAnimation { open.wrappedValue.toggle() } } label: { HStack { head; Spacer(minLength: 0); Chevron(open: open.wrappedValue, black: true) }.contentShape(Rectangle()) }.buttonStyle(QuietButtonStyle())
        } else { head }
    }
}

// MARK: The room that a section has

public struct ListSectionSpacing: Sendable {
    let own: CGFloat?
    public static let `default` = Self(own: nil), compact = Self(own: 17.5)
    public static func custom(_ n: CGFloat) -> Self { Self(own: n) }
}
/// What a section keeps free at its sides, and to the sections over it and under it.
struct SectionRoom {
    var leading: CGFloat, trailing: CGFloat, top: CGFloat?, bottom: CGFloat?
    let gap: CGFloat
    init(_ e: EnvironmentValues, _ kind: ListKind) {
        (leading, trailing) = (kind.side, kind.side)
        gap = (e.told("listSectionSpacing") as ListSectionSpacing?)?.own ?? 35
        guard kind != .plain else { return }
        for one in (e[told: "listSectionMargins"] ?? []).compactMap({ $0 as? [Any] }) {
            guard let at = one[0] as? Edge.Set, let n = one[1] as? CGFloat else { continue }
            if at.contains(.leading) { leading = n }; if at.contains(.trailing) { trailing = n }; if at.contains(.top) { top = n }; if at.contains(.bottom) { bottom = n }
        }
    }
}
extension EdgeInsets {
    mutating func set(_ e: Edge.Set, _ n: CGFloat) { if e.contains(.top) { top = n }; if e.contains(.leading) { leading = n }; if e.contains(.bottom) { bottom = n }; if e.contains(.trailing) { trailing = n } }
}
