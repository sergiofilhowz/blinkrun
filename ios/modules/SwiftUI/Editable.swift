import Foundation

// Rows that the app's own collection is changed by, with nothing said but what may be done to them.

public struct EditActions<Data>: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue } }
extension EditActions where Data: RangeReplaceableCollection { public static var delete: Self { Self(rawValue: 1) }; public static var all: Self { .delete } }
extension EditActions where Data: MutableCollection { public static var move: Self { Self(rawValue: 2) }; public static var all: Self { .move } }
extension EditActions where Data: MutableCollection & RangeReplaceableCollection { public static var all: Self { [.delete, .move] } }

/// The names of what is in a collection, with where each is.
public struct IndexedIdentifierCollection<Base: Collection, ID: Hashable>: Collection {
    public struct Element { let id: ID, index: Base.Index }
    public typealias Index = Base.Index
    let base: Base, name: (Base.Element) -> ID
    /// What is done to the app's own
    var delete: ((IndexSet) -> Void)?, move: ((IndexSet, Int) -> Void)?
    public var startIndex: Index { base.startIndex }
    public var endIndex: Index { base.endIndex }
    public subscript(i: Index) -> Element { Element(id: name(base[i]), index: i) }
    public func index(after i: Index) -> Index { base.index(after: i) }
}
extension IndexedIdentifierCollection: BidirectionalCollection where Base: BidirectionalCollection { public func index(before i: Index) -> Index { base.index(before: i) } }
extension IndexedIdentifierCollection: RandomAccessCollection where Base: RandomAccessCollection {
    public func index(_ i: Index, offsetBy n: Int) -> Index { base.index(i, offsetBy: n) }
    public func distance(from a: Index, to b: Index) -> Int { base.distance(from: a, to: b) }
}
public struct EditableCollectionContent<Content, Data> { let own: Content }
extension EditableCollectionContent: View where Content: View { public var body: some View { own } }

/// It is the rows, and around them what `onDelete` and `onMove` would say.
private final class EditsNode<C: RandomAccessCollection, ID: Hashable, R: View>: OneNode {
    override func take(_ v: Any, _ env: EnvironmentValues) {
        self.env = env
        let v = v as! ForEach<IndexedIdentifierCollection<C, ID>, ID, EditableCollectionContent<R, C>>
        kid = grow(kid, ForEach(data: Array(v.data), id: v.id, content: v.content).onDelete(perform: v.data.delete).onMove(perform: v.data.move), env, self)
    }
}
@MainActor protocol Edited { static func node<I: Hashable, V: View>(_ id: I.Type, _ content: V.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node? }
@MainActor private protocol EditedRow { static func node<B: RandomAccessCollection, I: Hashable>(_ base: B.Type, _ id: I.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node }
extension EditableCollectionContent: EditedRow where Content: View {
    static func node<B: RandomAccessCollection, I: Hashable>(_ base: B.Type, _ id: I.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { EditsNode<B, I, Content>(ForEach<IndexedIdentifierCollection<B, I>, I, Self>.self, up, host, env) }
}
extension IndexedIdentifierCollection: Edited where Base: RandomAccessCollection {
    static func node<I: Hashable, V: View>(_ id: I.Type, _ content: V.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node? { (content as? any EditedRow.Type)?.node(Base.self, I.self, up, host, env) }
}

private func without<C: RangeReplaceableCollection>(_ all: C, _ gone: IndexSet) -> C { var all = all; for i in gone.reversed() { all.remove(at: all.index(all.startIndex, offsetBy: i)) }; return all }
extension ForEach {
    public nonisolated init<C: MutableCollection & RandomAccessCollection, R: View>(_ data: Binding<C>, editActions: EditActions<C>, @ViewBuilder content: @escaping (Binding<C.Element>) -> R) where Data == IndexedIdentifierCollection<C, ID>, ID == C.Element.ID, Content == EditableCollectionContent<R, C>, C.Element: Identifiable, C.Index: Hashable { self.init(data, id: \.id, editActions: editActions, content: content) }
    public nonisolated init<C: MutableCollection & RandomAccessCollection, R: View>(_ data: Binding<C>, id: KeyPath<C.Element, ID>, editActions: EditActions<C>, @ViewBuilder content: @escaping (Binding<C.Element>) -> R) where Data == IndexedIdentifierCollection<C, ID>, Content == EditableCollectionContent<R, C>, C.Index: Hashable {
        var all = IndexedIdentifierCollection(base: data.wrappedValue, name: { $0[keyPath: id] })
        if editActions.rawValue & 1 != 0 { all.delete = { gone in if let c = data.wrappedValue as? any RangeReplaceableCollection { data.wrappedValue = without(c, gone) as! C } } }
        if editActions.rawValue & 2 != 0 { all.move = { data.wrappedValue.move(fromOffsets: $0, toOffset: $1) } }
        self.init(data: all, id: { $0.id }, content: { EditableCollectionContent(own: content(data[$0.index])) })
    }
}
extension List where SelectionValue == Never {
    public nonisolated init<D: MutableCollection & RandomAccessCollection, R: View>(_ d: Binding<D>, editActions: EditActions<D>, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Element: Identifiable, D.Index: Hashable, Content == ForEach<IndexedIdentifierCollection<D, D.Element.ID>, D.Element.ID, EditableCollectionContent<R, D>> { (choice, content) = (nil, ForEach(d, editActions: editActions, content: rowContent)) }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, ID: Hashable, R: View>(_ d: Binding<D>, id: KeyPath<D.Element, ID>, editActions: EditActions<D>, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Index: Hashable, Content == ForEach<IndexedIdentifierCollection<D, ID>, ID, EditableCollectionContent<R, D>> { (choice, content) = (nil, ForEach(d, id: id, editActions: editActions, content: rowContent)) }
}
extension List where SelectionValue: Hashable {
    public nonisolated init<D: MutableCollection & RandomAccessCollection, R: View>(_ d: Binding<D>, editActions: EditActions<D>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Element: Identifiable, D.Index: Hashable, Content == ForEach<IndexedIdentifierCollection<D, D.Element.ID>, D.Element.ID, EditableCollectionContent<R, D>> { self.init(selection: selection) { ForEach(d, editActions: editActions, content: rowContent) } }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, R: View>(_ d: Binding<D>, editActions: EditActions<D>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Element: Identifiable, D.Index: Hashable, Content == ForEach<IndexedIdentifierCollection<D, D.Element.ID>, D.Element.ID, EditableCollectionContent<R, D>> { self.init(selection: selection) { ForEach(d, editActions: editActions, content: rowContent) } }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, ID: Hashable, R: View>(_ d: Binding<D>, id: KeyPath<D.Element, ID>, editActions: EditActions<D>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Index: Hashable, Content == ForEach<IndexedIdentifierCollection<D, ID>, ID, EditableCollectionContent<R, D>> { self.init(selection: selection) { ForEach(d, id: id, editActions: editActions, content: rowContent) } }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, ID: Hashable, R: View>(_ d: Binding<D>, id: KeyPath<D.Element, ID>, editActions: EditActions<D>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Index: Hashable, Content == ForEach<IndexedIdentifierCollection<D, ID>, ID, EditableCollectionContent<R, D>> { self.init(selection: selection) { ForEach(d, id: id, editActions: editActions, content: rowContent) } }
}
