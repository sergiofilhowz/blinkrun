@_spi(Modules) import UIKit

// The rows of a list that are chosen: one of them, or several while the list is edited.

/// Where the app keeps what is chosen.
struct Choice {
    let many: Bool
    /// What a row stands for, if that is of the app's kind.
    let fits: (Any) -> AnyHashable?
    /// Whether it is of that kind itself, where a tag says that what may be nothing is another.
    let exact: (Any) -> Bool
    let now: () -> Set<AnyHashable>, set: (Set<AnyHashable>) -> Void
    init<V: Hashable>(_ b: Binding<Set<V>>) {
        (many, fits, exact) = (true, Self.fits(V.self), { type(of: $0) == V.self })
        (now, set) = ({ Set(b.wrappedValue.map { AnyHashable($0) }) }, { b.wrappedValue = Set($0.compactMap { $0.base as? V }) })
    }
    init<V: Hashable>(_ b: Binding<V?>) {
        (many, fits, exact) = (false, Self.fits(V.self), { type(of: $0) == V.self })
        (now, set) = ({ b.wrappedValue.map { [AnyHashable($0)] } ?? [] }, { b.wrappedValue = $0.first?.base as? V })
    }
    /// What may be nothing isn't of the kind of what can't.
    private static func fits<V: Hashable>(_: V.Type) -> (Any) -> AnyHashable? { { v in type(of: v) is any ExpressibleByNilLiteral.Type && !(V.self is any ExpressibleByNilLiteral.Type) ? nil : (((v as? AnyHashable)?.base ?? v) as? V).map { AnyHashable($0) } } }
}
protocol Choosing { var choice: Choice? { get } }
extension List where SelectionValue: Hashable {
    public nonisolated init(selection: Binding<Set<SelectionValue>>?, @ViewBuilder content: () -> Content) { (choice, self.content) = (selection.map { Choice($0) }, content()) }
    public nonisolated init(selection: Binding<SelectionValue?>?, @ViewBuilder content: () -> Content) { (choice, self.content) = (selection.map { Choice($0) }, content()) }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, R: View>(_ d: Binding<D>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Element: Identifiable, D.Index: Hashable, Content == ForEach<LazyMapSequence<D.Indices, (D.Index, D.Element.ID)>, D.Element.ID, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(d, content: rowContent)) }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, ID: Hashable, R: View>(_ d: Binding<D>, id: KeyPath<D.Element, ID>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Index: Hashable, Content == ForEach<LazyMapSequence<D.Indices, (D.Index, ID)>, ID, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(d, id: id, content: rowContent)) }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, R: View>(_ d: Binding<D>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Element: Identifiable, D.Index: Hashable, Content == ForEach<LazyMapSequence<D.Indices, (D.Index, D.Element.ID)>, D.Element.ID, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(d, content: rowContent)) }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, ID: Hashable, R: View>(_ d: Binding<D>, id: KeyPath<D.Element, ID>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Index: Hashable, Content == ForEach<LazyMapSequence<D.Indices, (D.Index, ID)>, ID, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(d, id: id, content: rowContent)) }
    @_disfavoredOverload public nonisolated init<D: RandomAccessCollection, R: View>(_ d: D, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (D.Element) -> R) where D.Element: Identifiable, Content == ForEach<D, D.Element.ID, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(d, content: rowContent)) }
    @_disfavoredOverload public nonisolated init<D: RandomAccessCollection, R: View>(_ d: D, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (D.Element) -> R) where D.Element: Identifiable, Content == ForEach<D, D.Element.ID, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(d, content: rowContent)) }
    @_disfavoredOverload public nonisolated init<D: RandomAccessCollection, ID: Hashable, R: View>(_ d: D, id: KeyPath<D.Element, ID>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (D.Element) -> R) where Content == ForEach<D, ID, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(d, id: id, content: rowContent)) }
    @_disfavoredOverload public nonisolated init<D: RandomAccessCollection, ID: Hashable, R: View>(_ d: D, id: KeyPath<D.Element, ID>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (D.Element) -> R) where Content == ForEach<D, ID, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(d, id: id, content: rowContent)) }
    /// Of numbers, each row is one, however much is said of it. So Apple has it, here alone.
    public nonisolated init<R: View>(_ r: Range<Int>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Int) -> R) where Content == ForEach<Range<Int>, Int, HStack<R>> { (choice, content) = (selection.map { Choice($0) }, ForEach(r) { i in HStack { rowContent(i) } }) }
    public nonisolated init<R: View>(_ r: Range<Int>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Int) -> R) where Content == ForEach<Range<Int>, Int, R> { (choice, content) = (selection.map { Choice($0) }, ForEach(r, content: rowContent)) }
}
extension View { public nonisolated func selectionDisabled(_ off: Bool = true) -> some View { kept("selectionDisabled", off) } }

/// The list hears a finger on a row that can be chosen, as a button would.
final class Chooser: Node, Pressed {
    private weak var list: ListNode?
    /// The row that the finger is on.
    private(set) var down: ObjectIdentifier?
    private let key: ObjectIdentifier
    init(_ l: ListNode, _ row: RowBox) { (list, key) = (l, row.key); super.init(Chooser.self, l, l.host, l.env) }
    var isOff: Bool { false }
    var isApart: Bool { false }
    var opensMenu: Bool { false }
    var role: ButtonRole? { nil }
    var mark: CGFloat { down != nil ? 1 : 0 }
    let lift = Looks.Lift()
    func press(_ d: Bool) { list?.press(d ? key : nil) }
    func fire() { list?.choose(key) }
}
extension RowBox {
    /// What a `reorderable` put around what is in it
    var carries: Marked? { sequence(first: of as Box, next: { ($0 as? Around)?.own }).lazy.compactMap { $0 as? Marked }.first { $0.name == "onDrag" && ($0.values[0] as? Offer)?.collection != nil } }
    /// All that its list has chosen, from the top down
    var chosenWithIt: [AnyHashable] { guard let l = node as? ListNode, let c = l.choice else { return [] }; let now = c.now(); return l.rows.compactMap { $0.value(c) }.filter(now.contains) }
    /// What it stands for: its tag, or what the `ForEach` knows it by.
    func value(_ c: Choice) -> AnyHashable? {
        for one in sequence(first: of as Box, next: { ($0 as? Around)?.own }) {
            guard let m = one as? Marked else { continue }
            if m.name == "tag", m.values.count == 1 || c.exact(m.values[0]), let v = c.fits(m.values[0]) { return v }
            // In a column a link chooses what it stands for. Elsewhere it leads there itself, as does one to a view of its own.
            if m.name == "leads" { return node?.split == nil ? nil : (m.values[0] as? AnyHashable).flatMap { c.fits($0) } }
        }
        return place.flatMap { ($0.of as? any Named)?.picked(at: $0.at) }.flatMap { c.fits($0) }
    }
}
