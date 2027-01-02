import Foundation
@_spi(Modules) import UIKit

// A table: rows of values, and columns that say what is shown of each. Where there is no room, as on a phone that is held upright, it is a list of its
// first column without a line above it; the largest phones have room for all when they lie.

extension Never: SortComparator { public typealias Compared = Never; public var order: SortOrder { get { fatalError() } set {} }; public func compare(_ a: Never, _ b: Never) -> ComparisonResult { .orderedSame } }

// MARK: Columns

/// A column as the table has it
struct ColumnOf {
    let label: AnyView, cell: (Any) -> AnyView
    var shows = Visibility.automatic, wide: (least: CGFloat, most: CGFloat) = (10, .infinity), aligns = TableColumnAlignment.automatic
    /// How its rows are put in order, and what the app calls it where it lets somebody change the columns
    var sorts: (any SortComparator)?, id: String?
}
@MainActor protocol Columned { var columns: [ColumnOf] { get } }

@MainActor @preconcurrency public protocol TableColumnContent<TableRowValue, TableColumnSortComparator> {
    associatedtype TableRowValue: Identifiable = Self.TableColumnBody.TableRowValue
    associatedtype TableColumnSortComparator: SortComparator = Self.TableColumnBody.TableColumnSortComparator
    associatedtype TableColumnBody: TableColumnContent
    @TableColumnBuilder<TableRowValue, TableColumnSortComparator> @MainActor @preconcurrency var tableColumnBody: TableColumnBody { get }
    nonisolated static func _makeContent(content: _GraphValue<Self>, inputs: _TableColumnInputs) -> _TableColumnOutputs
}
extension TableColumnContent {
    public nonisolated static func _makeContent(content: _GraphValue<Self>, inputs: _TableColumnInputs) -> _TableColumnOutputs {
        let c = content.value
        return MainActor.assumeIsolated { _TableColumnOutputs(columns: (c as? any Columned)?.columns ?? SwiftUI.columns(c.tableColumnBody)) }
    }
}
/// A value that a view or a part of one is made of
public struct _GraphValue<Value> {
    nonisolated(unsafe) let value: Value
    public subscript<U>(_ p: KeyPath<Value, U>) -> _GraphValue<U> { _GraphValue<U>(value: value[keyPath: p]) }
}
public struct _TableColumnInputs {}
public struct _TableColumnOutputs: @unchecked Sendable { var columns: [ColumnOf] }
@MainActor private func columns<C: TableColumnContent>(_ c: C) -> [ColumnOf] { C._makeContent(content: _GraphValue(value: c), inputs: _TableColumnInputs()).columns }
extension Never: Identifiable { public var id: Never { fatalError() } }
extension Never: TableColumnContent { public typealias TableRowValue = Never; public typealias TableColumnSortComparator = Never; public var tableColumnBody: Never { return fatalError() } }
/// One that says itself what its columns are
@MainActor protocol OwnColumns: Columned, TableColumnContent where TableColumnBody == Never {}
extension OwnColumns { public var tableColumnBody: Never { return fatalError() } }

public struct TableColumn<RowValue: Identifiable, Sort: SortComparator, Content: View, Label: View>: TableColumnContent, OwnColumns {
    public typealias TableRowValue = RowValue
    public typealias TableColumnSortComparator = Sort
    public typealias TableColumnBody = Never
    let label: Label, content: (RowValue) -> Content
    let sorts: Sort?
    var wide: (least: CGFloat, most: CGFloat) = (10, .infinity), aligns = TableColumnAlignment.automatic
    nonisolated init(own label: Label, sorts: Sort? = nil, _ content: @escaping (RowValue) -> Content) { (self.label, self.sorts, self.content) = (label, sorts, content) }
    var columns: [ColumnOf] { let f = content; return [ColumnOf(label: AnyView(label), cell: { AnyView(f($0 as! RowValue)) }, wide: wide, aligns: aligns, sorts: sorts)] }
    public nonisolated func width(_ n: CGFloat? = nil) -> TableColumn<RowValue, Sort, Content, Label> { var c = self; c.wide = (n ?? 10, n ?? .infinity); return c }
    public nonisolated func width(min: CGFloat? = nil, ideal: CGFloat? = nil, max: CGFloat? = nil) -> TableColumn<RowValue, Sort, Content, Label> { var c = self; c.wide = (min ?? 10, max ?? .infinity); return c }
    public nonisolated func alignment(_ a: TableColumnAlignment) -> TableColumn<RowValue, Sort, Content, Label> { var c = self; c.aligns = a; return c }
}
public struct TableColumnAlignment: Hashable, Sendable {
    let name: String
    /// Where between the two sides of its column something is
    var place: CGFloat { name == "center" ? 0.5 : name == "trailing" || name.hasPrefix("numeric") ? 1 : 0 }
    public static let automatic = Self(name: "automatic"), leading = Self(name: "leading"), center = Self(name: "center"), trailing = Self(name: "trailing"), numeric = Self(name: "numeric")
    public static func numeric(_ s: Locale.NumberingSystem) -> Self { Self(name: "numeric \(s.identifier)") }
}

extension TableColumn where Sort == Never, Label == Text {
    public nonisolated init(_ t: LocalizedStringKey, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), content) }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), content) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), content) }
    public nonisolated init(_ t: Text, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, content) }
}
extension TableColumn where Sort == Never, Content == Text, Label == Text {
    public nonisolated init(_ t: LocalizedStringKey, value p: KeyPath<RowValue, String>) { self.init(own: Text(t)) { Text($0[keyPath: p]) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, value p: KeyPath<RowValue, String>) { self.init(own: Text(t)) { Text($0[keyPath: p]) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, String>) { self.init(own: Text(t)) { Text($0[keyPath: p]) } }
    public nonisolated init(_ t: Text, value p: KeyPath<RowValue, String>) { self.init(own: t) { Text($0[keyPath: p]) } }
}
extension TableColumn where Sort == KeyPathComparator<RowValue>, Label == Text {
    public nonisolated init<V: Comparable>(_ t: LocalizedStringKey, value p: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable>(_ t: LocalizedStringResource, value p: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable, S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p), content) }
    public nonisolated init<V: Comparable>(_ t: Text, value p: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: KeyPathComparator(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable>(_ t: LocalizedStringKey, value p: KeyPath<RowValue, V?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable>(_ t: LocalizedStringResource, value p: KeyPath<RowValue, V?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable, S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, V?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable>(_ t: Text, value p: KeyPath<RowValue, V?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: KeyPathComparator(p), content) }
    public nonisolated init<V, C: SortComparator>(_ t: LocalizedStringKey, value p: KeyPath<RowValue, V>, comparator: C, @ViewBuilder content: @escaping (RowValue) -> Content) where V == C.Compared { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator), content) }
    @_disfavoredOverload public nonisolated init<V, C: SortComparator>(_ t: LocalizedStringResource, value p: KeyPath<RowValue, V>, comparator: C, @ViewBuilder content: @escaping (RowValue) -> Content) where V == C.Compared { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator), content) }
    @_disfavoredOverload public nonisolated init<V, C: SortComparator, S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, V>, comparator: C, @ViewBuilder content: @escaping (RowValue) -> Content) where V == C.Compared { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator), content) }
    public nonisolated init<V, C: SortComparator>(_ t: Text, value p: KeyPath<RowValue, V>, comparator: C, @ViewBuilder content: @escaping (RowValue) -> Content) where V == C.Compared { self.init(own: t, sorts: KeyPathComparator(p, comparator: comparator), content) }
    public nonisolated init(_ t: LocalizedStringKey, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator), content) }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator), content) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator), content) }
    public nonisolated init(_ t: Text, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: KeyPathComparator(p, comparator: comparator), content) }
}
/// Of objects, in an order that a fetch request takes too.
extension TableColumn where RowValue: NSObject, Sort == SortDescriptor<RowValue>, Label == Text {
    public nonisolated init<V: Comparable>(_ t: LocalizedStringKey, value p: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable>(_ t: LocalizedStringResource, value p: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable, S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    public nonisolated init<V: Comparable>(_ t: Text, value p: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: SortDescriptor(p), content) }
    public nonisolated init<V: Comparable>(_ t: LocalizedStringKey, value p: KeyPath<RowValue, V?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable>(_ t: LocalizedStringResource, value p: KeyPath<RowValue, V?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    @_disfavoredOverload public nonisolated init<V: Comparable, S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, V?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    public nonisolated init<V: Comparable>(_ t: Text, value p: KeyPath<RowValue, V?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: SortDescriptor(p), content) }
    public nonisolated init(_ t: LocalizedStringKey, value p: KeyPath<RowValue, Bool>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, value p: KeyPath<RowValue, Bool>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, Bool>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    public nonisolated init(_ t: Text, value p: KeyPath<RowValue, Bool>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: SortDescriptor(p), content) }
    public nonisolated init(_ t: LocalizedStringKey, value p: KeyPath<RowValue, Bool?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, value p: KeyPath<RowValue, Bool?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, Bool?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p), content) }
    public nonisolated init(_ t: Text, value p: KeyPath<RowValue, Bool?>, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: SortDescriptor(p), content) }
    public nonisolated init(_ t: LocalizedStringKey, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator), content) }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator), content) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator), content) }
    public nonisolated init(_ t: Text, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: SortDescriptor(p, comparator: comparator), content) }
    public nonisolated init(_ t: LocalizedStringKey, value p: KeyPath<RowValue, String?>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator), content) }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, value p: KeyPath<RowValue, String?>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator), content) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, String?>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator), content) }
    public nonisolated init(_ t: Text, value p: KeyPath<RowValue, String?>, comparator: String.StandardComparator = .localizedStandard, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: SortDescriptor(p, comparator: comparator), content) }
}
extension TableColumn where RowValue: NSObject, Sort == SortDescriptor<RowValue>, Content == Text, Label == Text {
    public nonisolated init(_ t: LocalizedStringKey, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator)) { Text($0[keyPath: p]) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator)) { Text($0[keyPath: p]) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(own: Text(t), sorts: SortDescriptor(p, comparator: comparator)) { Text($0[keyPath: p]) } }
    public nonisolated init(_ t: Text, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(own: t, sorts: SortDescriptor(p, comparator: comparator)) { Text($0[keyPath: p]) } }
}
extension TableColumn where Sort == KeyPathComparator<RowValue>, Content == Text, Label == Text {
    public nonisolated init(_ t: LocalizedStringKey, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator)) { Text($0[keyPath: p]) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator)) { Text($0[keyPath: p]) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(own: Text(t), sorts: KeyPathComparator(p, comparator: comparator)) { Text($0[keyPath: p]) } }
    public nonisolated init(_ t: Text, value p: KeyPath<RowValue, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(own: t, sorts: KeyPathComparator(p, comparator: comparator)) { Text($0[keyPath: p]) } }
}
extension TableColumn where Label == Text {
    public nonisolated init(_ t: LocalizedStringKey, sortUsing comparator: Sort, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: comparator, content) }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, sortUsing comparator: Sort, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: comparator, content) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, sortUsing comparator: Sort, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: Text(t), sorts: comparator, content) }
    public nonisolated init(_ t: Text, sortUsing comparator: Sort, @ViewBuilder content: @escaping (RowValue) -> Content) { self.init(own: t, sorts: comparator, content) }
}

public struct TupleTableColumnContent<RowValue: Identifiable, Sort: SortComparator, T>: OwnColumns {
    public typealias TableRowValue = RowValue
    public typealias TableColumnSortComparator = Sort
    public typealias TableColumnBody = Never
    public var value: T
    let all: [any TableColumnContent]
    nonisolated init(_ v: T, _ all: [any TableColumnContent]) { (value, self.all) = (v, all) }
    var columns: [ColumnOf] { all.flatMap { SwiftUI.columns($0) } }
}
extension Optional: TableColumnContent where Wrapped: TableColumnContent {
    public typealias TableRowValue = Wrapped.TableRowValue
    public typealias TableColumnSortComparator = Wrapped.TableColumnSortComparator
    public typealias TableColumnBody = Never
    public var tableColumnBody: Never { return fatalError() }
}
extension Optional: Columned where Wrapped: TableColumnContent { var columns: [ColumnOf] { map { SwiftUI.columns($0) } ?? [] } }
extension _ConditionalContent: TableColumnContent where A: TableColumnContent, B: TableColumnContent, A.TableRowValue == B.TableRowValue, A.TableColumnSortComparator == B.TableColumnSortComparator {
    public typealias TableRowValue = A.TableRowValue
    public typealias TableColumnSortComparator = A.TableColumnSortComparator
    public typealias TableColumnBody = Never
    public var tableColumnBody: Never { return fatalError() }
}
extension _ConditionalContent: Columned where A: TableColumnContent, B: TableColumnContent { var columns: [ColumnOf] { switch storage { case .trueContent(let a): SwiftUI.columns(a); case .falseContent(let b): SwiftUI.columns(b) } } }
extension Group: TableColumnContent where Content: TableColumnContent {
    public typealias TableRowValue = Content.TableRowValue
    public typealias TableColumnSortComparator = Content.TableColumnSortComparator
    public typealias TableColumnBody = Never
    public var tableColumnBody: Never { return fatalError() }
    public nonisolated init<R, C>(@TableColumnBuilder<R, C> content: () -> Content) where R == Content.TableRowValue, C == Content.TableColumnSortComparator { self.init(own: content()) }
}
extension Group: Columned where Content: TableColumnContent { var columns: [ColumnOf] { SwiftUI.columns(content) } }
public struct TableColumnForEach<Data: RandomAccessCollection, ID: Hashable, RowValue: Identifiable, Sort: SortComparator, Content: TableColumnContent>: OwnColumns where Content.TableRowValue == RowValue, Content.TableColumnSortComparator == Sort {
    public typealias TableRowValue = RowValue
    public typealias TableColumnSortComparator = Sort
    public typealias TableColumnBody = Never
    public var data: Data, content: (Data.Element) -> Content
    public nonisolated init(_ data: Data, @TableColumnBuilder<RowValue, Sort> content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { (self.data, self.content) = (data, content) }
    public nonisolated init(_ data: Data, id: KeyPath<Data.Element, ID>, @TableColumnBuilder<RowValue, Sort> content: @escaping (Data.Element) -> Content) { (self.data, self.content) = (data, content) }
    var columns: [ColumnOf] { data.flatMap { SwiftUI.columns(content($0)) } }
}
/// One of which more is said, whoever it is made by
struct ToldColumn<Of: TableColumnContent>: OwnColumns {
    typealias TableRowValue = Of.TableRowValue
    typealias TableColumnSortComparator = Of.TableColumnSortComparator
    typealias TableColumnBody = Never
    let of: Of, tell: (inout ColumnOf) -> Void
    var columns: [ColumnOf] { SwiftUI.columns(of).map { var c = $0; tell(&c); return c } }
}
extension TableColumnContent {
    public nonisolated func defaultVisibility(_ v: Visibility) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> { ToldColumn(of: self) { $0.shows = v } }
    public nonisolated func customizationID(_ s: String) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> { ToldColumn(of: self) { $0.id = s } }
    public nonisolated func alignment(_ a: TableColumnAlignment) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> { ToldColumn(of: self) { $0.aligns = a } }
    /// On a phone nobody can change them.
    public nonisolated func disabledCustomizationBehavior(_ b: TableColumnCustomizationBehavior) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> { self }
}
public struct TableColumnCustomizationBehavior: SetAlgebra, Hashable, Sendable {
    private var all: Set<String>
    public init() { all = [] }
    private init(_ s: String) { all = [s] }
    public static var reorder: Self { Self("reorder") }
    public static var resize: Self { Self("resize") }
    public static var visibility: Self { Self("visibility") }
    public static var all: Self { var s = reorder; s.all = ["reorder", "resize", "visibility"]; return s }
    public typealias Element = Self
    public func contains(_ m: Self) -> Bool { all.isSuperset(of: m.all) }
    public func union(_ o: Self) -> Self { var s = self; s.formUnion(o); return s }
    public func intersection(_ o: Self) -> Self { var s = self; s.formIntersection(o); return s }
    public func symmetricDifference(_ o: Self) -> Self { var s = self; s.formSymmetricDifference(o); return s }
    public mutating func formUnion(_ o: Self) { all.formUnion(o.all) }
    public mutating func formIntersection(_ o: Self) { all.formIntersection(o.all) }
    public mutating func formSymmetricDifference(_ o: Self) { all.formSymmetricDifference(o.all) }
    public mutating func insert(_ m: Self) -> (inserted: Bool, memberAfterInsert: Self) { let had = contains(m); formUnion(m); return (!had, m) }
    public mutating func remove(_ m: Self) -> Self? { let both = intersection(m); all.subtract(m.all); return both.all.isEmpty ? nil : both }
    public mutating func update(with m: Self) -> Self? { let both = intersection(m); formUnion(m); return both.all.isEmpty ? nil : both }
}
/// What somebody made of the columns. Nobody can where there is but one.
public struct TableColumnCustomization<RowValue: Identifiable>: Equatable, Sendable, Codable {
    private var shown: [String: Bool] = [:]
    public init() {}
    public subscript(visibility id: String) -> Visibility { get { shown[id].map { $0 ? .visible : .hidden } ?? .automatic } set { shown[id] = newValue == .automatic ? nil : newValue == .visible } }
    public mutating func resetOrder() {}
}

@resultBuilder public struct TableColumnBuilder<RowValue: Identifiable, Sort: SortComparator> {
    public static func buildExpression<Content: View, Label: View>(_ c: TableColumn<RowValue, Sort, Content, Label>) -> TableColumn<RowValue, Sort, Content, Label> { c }
    /// One that says nothing of an order, beside others that do
    @_disfavoredOverload public static func buildExpression<Content: View, Label: View>(_ c: TableColumn<RowValue, Never, Content, Label>) -> TableColumn<RowValue, Sort, Content, Label> { var n = TableColumn<RowValue, Sort, Content, Label>(own: c.label, c.content); (n.wide, n.aligns) = (c.wide, c.aligns); return n }
    public static func buildExpression<C: TableColumnContent<RowValue, Sort>>(_ c: C) -> C { c }
    public static func buildBlock<C: TableColumnContent<RowValue, Sort>>(_ c: C) -> C { c }
    public static func buildIf<C: TableColumnContent<RowValue, Sort>>(_ c: C?) -> C? { c }
    public static func buildEither<A: TableColumnContent<RowValue, Sort>, B: TableColumnContent<RowValue, Sort>>(first: A) -> _ConditionalContent<A, B> { _ConditionalContent(.trueContent(first)) }
    public static func buildEither<A: TableColumnContent<RowValue, Sort>, B: TableColumnContent<RowValue, Sort>>(second: B) -> _ConditionalContent<A, B> { _ConditionalContent(.falseContent(second)) }
    public static func buildLimitedAvailability<C: TableColumnContent<RowValue, Sort>>(_ c: C) -> TupleTableColumnContent<RowValue, Sort, C> { TupleTableColumnContent(c, [c]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1) -> TupleTableColumnContent<RowValue, Sort, (C0, C1)> { TupleTableColumnContent((c0, c1), [c0, c1]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>, C2: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1, _ c2: C2) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2)> { TupleTableColumnContent((c0, c1, c2), [c0, c1, c2]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>, C2: TableColumnContent<RowValue, Sort>, C3: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3)> { TupleTableColumnContent((c0, c1, c2, c3), [c0, c1, c2, c3]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>, C2: TableColumnContent<RowValue, Sort>, C3: TableColumnContent<RowValue, Sort>, C4: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4)> { TupleTableColumnContent((c0, c1, c2, c3, c4), [c0, c1, c2, c3, c4]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>, C2: TableColumnContent<RowValue, Sort>, C3: TableColumnContent<RowValue, Sort>, C4: TableColumnContent<RowValue, Sort>, C5: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5)> { TupleTableColumnContent((c0, c1, c2, c3, c4, c5), [c0, c1, c2, c3, c4, c5]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>, C2: TableColumnContent<RowValue, Sort>, C3: TableColumnContent<RowValue, Sort>, C4: TableColumnContent<RowValue, Sort>, C5: TableColumnContent<RowValue, Sort>, C6: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5, C6)> { TupleTableColumnContent((c0, c1, c2, c3, c4, c5, c6), [c0, c1, c2, c3, c4, c5, c6]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>, C2: TableColumnContent<RowValue, Sort>, C3: TableColumnContent<RowValue, Sort>, C4: TableColumnContent<RowValue, Sort>, C5: TableColumnContent<RowValue, Sort>, C6: TableColumnContent<RowValue, Sort>, C7: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5, C6, C7)> { TupleTableColumnContent((c0, c1, c2, c3, c4, c5, c6, c7), [c0, c1, c2, c3, c4, c5, c6, c7]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>, C2: TableColumnContent<RowValue, Sort>, C3: TableColumnContent<RowValue, Sort>, C4: TableColumnContent<RowValue, Sort>, C5: TableColumnContent<RowValue, Sort>, C6: TableColumnContent<RowValue, Sort>, C7: TableColumnContent<RowValue, Sort>, C8: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5, C6, C7, C8)> { TupleTableColumnContent((c0, c1, c2, c3, c4, c5, c6, c7, c8), [c0, c1, c2, c3, c4, c5, c6, c7, c8]) }
    public static func buildBlock<C0: TableColumnContent<RowValue, Sort>, C1: TableColumnContent<RowValue, Sort>, C2: TableColumnContent<RowValue, Sort>, C3: TableColumnContent<RowValue, Sort>, C4: TableColumnContent<RowValue, Sort>, C5: TableColumnContent<RowValue, Sort>, C6: TableColumnContent<RowValue, Sort>, C7: TableColumnContent<RowValue, Sort>, C8: TableColumnContent<RowValue, Sort>, C9: TableColumnContent<RowValue, Sort>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5, C6, C7, C8, C9)> { TupleTableColumnContent((c0, c1, c2, c3, c4, c5, c6, c7, c8, c9), [c0, c1, c2, c3, c4, c5, c6, c7, c8, c9]) }
}

// MARK: Rows

typealias CellOf = (Any) -> AnyView
@MainActor protocol Rowed { func rows(_ c: @escaping CellOf) -> AnyView }
@MainActor func rows(_ r: some TableRowContent, _ c: @escaping CellOf) -> AnyView { (r as? any Rowed)?.rows(c) ?? rows(r.tableRowBody, c) }

@MainActor @preconcurrency public protocol TableRowContent<TableRowValue> {
    associatedtype TableRowValue: Identifiable = Self.TableRowBody.TableRowValue
    associatedtype TableRowBody: TableRowContent
    @TableRowBuilder<TableRowValue> @MainActor @preconcurrency var tableRowBody: TableRowBody { get }
}
extension Never: TableRowContent { public var tableRowBody: Never { return fatalError() } }
@MainActor protocol OwnRows: Rowed, TableRowContent where TableRowBody == Never {}
extension OwnRows { public var tableRowBody: Never { return fatalError() } }

public struct TableRow<Value: Identifiable>: OwnRows {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never
    let value: Value
    public nonisolated init(_ v: Value) { value = v }
    func rows(_ c: @escaping CellOf) -> AnyView { AnyView(c(value).tag(value.id)) }
}
public struct DisclosureTableRow<Label: TableRowContent, Content: TableRowContent>: OwnRows where Label.TableRowValue == Content.TableRowValue {
    public typealias TableRowValue = Label.TableRowValue
    public typealias TableRowBody = Never
    let label: Label, open: Binding<Bool>?, content: () -> Content
    public nonisolated init<V: Identifiable>(_ v: V, isExpanded: Binding<Bool>? = nil, @TableRowBuilder<V> content: @escaping () -> Content) where Label == TableRow<V> { (label, open, self.content) = (TableRow(v), isExpanded, content) }
    func rows(_ c: @escaping CellOf) -> AnyView {
        let inner = { SwiftUI.rows(content(), c) }, l = SwiftUI.rows(label, c)
        return open.map { AnyView(DisclosureGroup(isExpanded: $0, content: inner, label: { l })) } ?? AnyView(DisclosureGroup(content: inner, label: { l }))
    }
}
/// A row for each of some values
public struct TableForEachContent<Data: RandomAccessCollection>: OwnRows, DynamicTableRowContent where Data.Element: Identifiable {
    public typealias TableRowValue = Data.Element
    public typealias TableRowBody = Never
    public var data: Data
    nonisolated init(_ d: Data) { data = d }
    func rows(_ c: @escaping CellOf) -> AnyView { AnyView(ForEach(data) { c($0) }) }
}
/// A tree of them
public struct TableOutlineGroupContent<Data: RandomAccessCollection>: OwnRows where Data.Element: Identifiable {
    public typealias TableRowValue = Data.Element
    public typealias TableRowBody = Never
    let data: Data, children: KeyPath<Data.Element, Data?>
    func rows(_ c: @escaping CellOf) -> AnyView { AnyView(OutlineGroup(data, children: children) { c($0) }) }
}
public struct TupleTableRowContent<Value: Identifiable, T>: OwnRows {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never
    public var value: T
    let all: [any TableRowContent]
    nonisolated init(_ v: T, _ all: [any TableRowContent]) { (value, self.all) = (v, all) }
    func rows(_ c: @escaping CellOf) -> AnyView { AnyView(ForEach(all.indices, id: \.self) { SwiftUI.rows(all[$0], c) }) }
}
public struct EmptyTableRowContent<Value: Identifiable>: OwnRows {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never
    public nonisolated init() {}
    func rows(_ c: @escaping CellOf) -> AnyView { AnyView(EmptyView()) }
}
/// Rows of which something more is said
public struct ModifiedTableRowContent<Of: TableRowContent>: OwnRows {
    public typealias TableRowValue = Of.TableRowValue
    public typealias TableRowBody = Never
    let of: Of, more: (AnyView) -> AnyView
    func rows(_ c: @escaping CellOf) -> AnyView { more(SwiftUI.rows(of, c)) }
}
extension TableRowContent {
    private nonisolated func told<V: View>(_ f: @escaping (AnyView) -> V) -> ModifiedTableRowContent<Self> { ModifiedTableRowContent(of: self) { AnyView(f($0)) } }
    public nonisolated func contextMenu<M: View>(@ViewBuilder menuItems: () -> M) -> some TableRowContent<TableRowValue> { let m = menuItems(); return told { $0.contextMenu { m } } }
    public nonisolated func contextMenu<M: View, P: View>(@ViewBuilder menuItems: () -> M, @ViewBuilder preview: () -> P) -> some TableRowContent<TableRowValue> { let m = menuItems(), p = preview(); return told { $0.contextMenu { m } preview: { p } } }
    public nonisolated func itemProvider(_ f: (() -> NSItemProvider?)?) -> some TableRowContent<TableRowValue> { told { v in f.map { f in AnyView(v.onDrag { f() ?? NSItemProvider() }) } ?? v } }
    public nonisolated func draggable<T: Transferable>(_ v: @autoclosure @escaping () -> T) -> some TableRowContent<TableRowValue> { told { $0.draggable(v()) } }
    public nonisolated func dropDestination<T: Transferable>(for t: T.Type = T.self, action: @escaping ([T]) -> Void) -> some TableRowContent<TableRowValue> { told { $0.dropDestination(for: t) { all, _ in action(all); return true } } }
    public nonisolated func onHover(perform f: @escaping (Bool) -> Void) -> some TableRowContent<TableRowValue> { told { $0.onHover(perform: f) } }
    public nonisolated func selectionDisabled(_ off: Bool = true) -> some TableRowContent<TableRowValue> { told { $0.selectionDisabled(off) } }
}
@MainActor @preconcurrency public protocol DynamicTableRowContent<TableRowValue>: TableRowContent { associatedtype Data: Collection; var data: Data { get } }
extension ForEach: DynamicTableRowContent where Content: TableRowContent {}
extension ForEach: TableRowContent where Content: TableRowContent {
    public typealias TableRowValue = Content.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { return fatalError() }
    @_disfavoredOverload public nonisolated init<V>(_ data: Data, @TableRowBuilder<V> content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID, V == Content.TableRowValue { self.init(data: data, id: { $0.id }, content: content) }
    @_disfavoredOverload public nonisolated init<V>(_ data: Data, id: KeyPath<Data.Element, ID>, @TableRowBuilder<V> content: @escaping (Data.Element) -> Content) where V == Content.TableRowValue { self.init(data: data, id: { $0[keyPath: id] }, content: content) }
}
extension ForEach where Data.Element: Identifiable, ID == Data.Element.ID, Content == TableRow<Data.Element> { public nonisolated init(_ data: Data) { self.init(data: data, id: { $0.id }, content: { TableRow($0) }) } }
extension ForEach: Rowed where Content: TableRowContent { func rows(_ c: @escaping CellOf) -> AnyView { let f = content; return AnyView(ForEach<Data, ID, AnyView>(data: data, id: id) { SwiftUI.rows(f($0), c) }) } }
extension OutlineGroup: TableRowContent where Parent: TableRowContent, Parent == Leaf, Parent == Subgroup, Data.Element == Parent.TableRowValue {
    public typealias TableRowValue = Data.Element
    public typealias TableRowBody = Never
    public var tableRowBody: Never { return fatalError() }
}
extension OutlineGroup: Rowed where Parent: TableRowContent, Parent == Leaf, Parent == Subgroup, Data.Element == Parent.TableRowValue { func rows(_ c: @escaping CellOf) -> AnyView { AnyView(Self.tree(all, c)) } }
extension OutlineGroup where Parent: TableRowContent, Parent == Leaf {
    fileprivate static func tree(_ all: [One], _ c: @escaping CellOf) -> AnyView {
        AnyView(ForEach(all) { one in
            let row = SwiftUI.rows(one.leaf(), c)
            if let inner = one.under { DisclosureGroup { tree(inner(), c) } label: { row } } else { row }
        })
    }
}
/// Its rows are those of the table, each with what is in it under it.
extension OutlineGroup where ID == Data.Element.ID, Parent: TableRowContent, Parent == Leaf, Leaf == Subgroup, Data.Element == Parent.TableRowValue, Data.Element: Identifiable {
    nonisolated private init(of root: some Sequence<Data.Element>, _ id: @escaping (Data.Element) -> ID, _ children: @escaping (Data.Element) -> Data?, _ row: @escaping (Data.Element) -> Leaf) {
        func all(_ d: some Sequence<Data.Element>) -> [One] { d.map { e in One(id: id(e), leaf: { row(e) }, inner: nil, under: children(e).map { d in { all(d) } }) } }
        self.all = all(root)
    }
    public nonisolated init<DataElement>(_ data: Data, children: KeyPath<DataElement, Data?>) where ID == DataElement.ID, Parent == TableRow<DataElement>, Leaf == TableRow<DataElement>, Subgroup == TableRow<DataElement>, DataElement: Identifiable, DataElement == Data.Element { self.init(of: data, { $0.id }, { $0[keyPath: children] }) { TableRow($0) } }
    public nonisolated init<DataElement>(_ root: DataElement, children: KeyPath<DataElement, Data?>) where ID == DataElement.ID, Parent == TableRow<DataElement>, Leaf == TableRow<DataElement>, Subgroup == TableRow<DataElement>, DataElement: Identifiable, DataElement == Data.Element { self.init(of: CollectionOfOne(root), { $0.id }, { $0[keyPath: children] }) { TableRow($0) } }
    public nonisolated init<DataElement>(_ data: Data, children: KeyPath<DataElement, Data?>, @TableRowBuilder<DataElement> content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement: Identifiable, DataElement == Data.Element { self.init(of: data, { $0.id }, { $0[keyPath: children] }, content) }
    public nonisolated init<DataElement>(_ root: DataElement, children: KeyPath<DataElement, Data?>, @TableRowBuilder<DataElement> content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement: Identifiable, DataElement == Data.Element { self.init(of: CollectionOfOne(root), { $0.id }, { $0[keyPath: children] }, content) }
    public nonisolated init<DataElement>(_ data: Data, id: KeyPath<DataElement, ID>, children: KeyPath<DataElement, Data?>, @TableRowBuilder<DataElement> content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement: Identifiable, DataElement == Data.Element { self.init(of: data, { $0[keyPath: id] }, { $0[keyPath: children] }, content) }
    public nonisolated init<DataElement>(_ root: DataElement, id: KeyPath<DataElement, ID>, children: KeyPath<DataElement, Data?>, @TableRowBuilder<DataElement> content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement: Identifiable, DataElement == Data.Element { self.init(of: CollectionOfOne(root), { $0[keyPath: id] }, { $0[keyPath: children] }, content) }
}
extension OutlineSubgroupChildren: TableRowContent { public typealias TableRowValue = Never; public typealias TableRowBody = Never; public var tableRowBody: Never { return fatalError() } }
extension Optional: TableRowContent where Wrapped: TableRowContent { public typealias TableRowBody = Never; public var tableRowBody: Never { return fatalError() } }
extension Optional: Rowed where Wrapped: TableRowContent { func rows(_ c: @escaping CellOf) -> AnyView { map { SwiftUI.rows($0, c) } ?? AnyView(EmptyView()) } }
extension _ConditionalContent: TableRowContent where A: TableRowContent, B: TableRowContent, A.TableRowValue == B.TableRowValue { public typealias TableRowBody = Never; public var tableRowBody: Never { return fatalError() } }
extension _ConditionalContent: Rowed where A: TableRowContent, B: TableRowContent { func rows(_ c: @escaping CellOf) -> AnyView { switch storage { case .trueContent(let a): SwiftUI.rows(a, c); case .falseContent(let b): SwiftUI.rows(b, c) } } }
extension Group: TableRowContent where Content: TableRowContent {
    public typealias TableRowBody = Never
    public var tableRowBody: Never { return fatalError() }
    public nonisolated init<V>(@TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(own: content()) }
}
extension Group: Rowed where Content: TableRowContent { func rows(_ c: @escaping CellOf) -> AnyView { SwiftUI.rows(content, c) } }
extension Section: TableRowContent where Parent: View, Content: TableRowContent, Footer: View { public typealias TableRowValue = Content.TableRowValue; public typealias TableRowBody = Never; public var tableRowBody: Never { return fatalError() } }
extension Section: Rowed where Parent: View, Content: TableRowContent, Footer: View { func rows(_ c: @escaping CellOf) -> AnyView { let inner = SwiftUI.rows(content, c); return AnyView(Section<Parent, AnyView, Footer>(header: header, content: inner, footer: footer, open: open)) } }
extension Section where Parent == EmptyView, Content: TableRowContent, Footer == EmptyView { public nonisolated init<V>(@TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: EmptyView(), content: content(), footer: EmptyView()) } }
extension Section where Parent: View, Content: TableRowContent, Footer == EmptyView {
    public nonisolated init<V>(@TableRowBuilder<V> content: () -> Content, @ViewBuilder header: () -> Parent) where V == Content.TableRowValue { self.init(header: header(), content: content(), footer: EmptyView()) }
    public nonisolated init<V>(isExpanded: Binding<Bool>, @TableRowBuilder<V> content: () -> Content, @ViewBuilder header: () -> Parent) where V == Content.TableRowValue { self.init(header: header(), content: content(), footer: EmptyView(), open: isExpanded) }
}
extension Section where Parent == Text, Content: TableRowContent, Footer == EmptyView {
    public nonisolated init<V>(_ t: LocalizedStringKey, @TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: Text(t), content: content(), footer: EmptyView()) }
    public nonisolated init<V>(_ t: LocalizedStringKey, isExpanded: Binding<Bool>, @TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: Text(t), content: content(), footer: EmptyView(), open: isExpanded) }
    @_disfavoredOverload public nonisolated init<V>(_ t: LocalizedStringResource, @TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: Text(t), content: content(), footer: EmptyView()) }
    @_disfavoredOverload public nonisolated init<V>(_ t: LocalizedStringResource, isExpanded: Binding<Bool>, @TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: Text(t), content: content(), footer: EmptyView(), open: isExpanded) }
    @_disfavoredOverload public nonisolated init<V, S: StringProtocol>(_ t: S, @TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: Text(t), content: content(), footer: EmptyView()) }
    @_disfavoredOverload public nonisolated init<V, S: StringProtocol>(_ t: S, isExpanded: Binding<Bool>, @TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: Text(t), content: content(), footer: EmptyView(), open: isExpanded) }
}

@resultBuilder public struct TableRowBuilder<Value: Identifiable> {
    public static func buildExpression<C: TableRowContent<Value>>(_ c: C) -> C { c }
    public static func buildBlock() -> EmptyTableRowContent<Value> { EmptyTableRowContent() }
    public static func buildBlock<C: TableRowContent<Value>>(_ c: C) -> C { c }
    public static func buildIf<C: TableRowContent<Value>>(_ c: C?) -> C? { c }
    public static func buildEither<A: TableRowContent<Value>, B: TableRowContent<Value>>(first: A) -> _ConditionalContent<A, B> { _ConditionalContent(.trueContent(first)) }
    public static func buildEither<A: TableRowContent<Value>, B: TableRowContent<Value>>(second: B) -> _ConditionalContent<A, B> { _ConditionalContent(.falseContent(second)) }
    public static func buildLimitedAvailability<C: TableRowContent<Value>>(_ c: C) -> TupleTableRowContent<Value, C> { TupleTableRowContent(c, [c]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>>(_ c0: C0, _ c1: C1) -> TupleTableRowContent<Value, (C0, C1)> { TupleTableRowContent((c0, c1), [c0, c1]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>, C2: TableRowContent<Value>>(_ c0: C0, _ c1: C1, _ c2: C2) -> TupleTableRowContent<Value, (C0, C1, C2)> { TupleTableRowContent((c0, c1, c2), [c0, c1, c2]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>, C2: TableRowContent<Value>, C3: TableRowContent<Value>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> TupleTableRowContent<Value, (C0, C1, C2, C3)> { TupleTableRowContent((c0, c1, c2, c3), [c0, c1, c2, c3]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>, C2: TableRowContent<Value>, C3: TableRowContent<Value>, C4: TableRowContent<Value>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> TupleTableRowContent<Value, (C0, C1, C2, C3, C4)> { TupleTableRowContent((c0, c1, c2, c3, c4), [c0, c1, c2, c3, c4]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>, C2: TableRowContent<Value>, C3: TableRowContent<Value>, C4: TableRowContent<Value>, C5: TableRowContent<Value>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) -> TupleTableRowContent<Value, (C0, C1, C2, C3, C4, C5)> { TupleTableRowContent((c0, c1, c2, c3, c4, c5), [c0, c1, c2, c3, c4, c5]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>, C2: TableRowContent<Value>, C3: TableRowContent<Value>, C4: TableRowContent<Value>, C5: TableRowContent<Value>, C6: TableRowContent<Value>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) -> TupleTableRowContent<Value, (C0, C1, C2, C3, C4, C5, C6)> { TupleTableRowContent((c0, c1, c2, c3, c4, c5, c6), [c0, c1, c2, c3, c4, c5, c6]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>, C2: TableRowContent<Value>, C3: TableRowContent<Value>, C4: TableRowContent<Value>, C5: TableRowContent<Value>, C6: TableRowContent<Value>, C7: TableRowContent<Value>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7) -> TupleTableRowContent<Value, (C0, C1, C2, C3, C4, C5, C6, C7)> { TupleTableRowContent((c0, c1, c2, c3, c4, c5, c6, c7), [c0, c1, c2, c3, c4, c5, c6, c7]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>, C2: TableRowContent<Value>, C3: TableRowContent<Value>, C4: TableRowContent<Value>, C5: TableRowContent<Value>, C6: TableRowContent<Value>, C7: TableRowContent<Value>, C8: TableRowContent<Value>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8) -> TupleTableRowContent<Value, (C0, C1, C2, C3, C4, C5, C6, C7, C8)> { TupleTableRowContent((c0, c1, c2, c3, c4, c5, c6, c7, c8), [c0, c1, c2, c3, c4, c5, c6, c7, c8]) }
    public static func buildBlock<C0: TableRowContent<Value>, C1: TableRowContent<Value>, C2: TableRowContent<Value>, C3: TableRowContent<Value>, C4: TableRowContent<Value>, C5: TableRowContent<Value>, C6: TableRowContent<Value>, C7: TableRowContent<Value>, C8: TableRowContent<Value>, C9: TableRowContent<Value>>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9) -> TupleTableRowContent<Value, (C0, C1, C2, C3, C4, C5, C6, C7, C8, C9)> { TupleTableRowContent((c0, c1, c2, c3, c4, c5, c6, c7, c8, c9), [c0, c1, c2, c3, c4, c5, c6, c7, c8, c9]) }
}

// MARK: The table

public struct Table<Value, Rows: TableRowContent, Columns: TableColumnContent>: Basic where Value == Rows.TableRowValue, Rows.TableRowValue == Columns.TableRowValue { let choice: Choice?, own: Rows, all: Columns; var order: Ordering? = nil, custom: ((String) -> Visibility)? = nil }
extension Table: Made {
    func made(_ n: Node) -> some View {
        if let s = n.env.told["tableStyle"]?.first as? any TableStyle, !(s is any SystemTable) { AnyView(styled(s)) } else { plain(n) }
    }
    private func styled<S: TableStyle>(_ s: S) -> any View { Styled(kind: "tableStyle", style: s) { $0.makeBody(configuration: TableStyleConfiguration(own: AnyView(self))) } }
    @ViewBuilder private func plain(_ n: Node) -> some View {
        let all = columns(all).filter { c in let said = c.id.flatMap { custom?($0) } ?? .automatic; return (said == .automatic ? c.shows : said) != .hidden }
        if n.env.horizontalSizeClass == .regular {
            let heads = n.env.told("tableColumnHeaders") as Visibility? != .hidden
            List<Value.ID, _>(choice: choice, content: Group {
                if heads { Section { EmptyView() } header: { TableHead(columns: all, order: order, asks: choice?.many == true) } }
                rows(own) { v in AnyView(TableLine(columns: all, value: v, id: (v as? Value)?.id, choice: choice)) }
            })
            .environment(\.tableDepth, 0).listStyle(TableLook())
        } else { List<Value.ID, AnyView>(choice: choice, content: rows(own) { v in all.first?.cell(v) ?? AnyView(EmptyView()) }).listStyle(.plain) }
    }
}

/// What the app says of the order of its rows, which a finger on a column's name changes
@MainActor struct Ordering {
    /// Which way the rows go by what a column says, if they go by that first
    let way: (any SortComparator) -> SortOrder?, tap: (any SortComparator) -> Void
    nonisolated init<S: SortComparator>(_ b: Binding<[S]>) {
        func isSame(_ a: S, _ c: any SortComparator) -> Bool {
            if let a = a as? any OnPath, let c = c as? any OnPath { return a.path == c.path }
            guard var c = c as? S else { return false }
            c.order = a.order
            return a == c
        }
        way = { c in b.wrappedValue.first.flatMap { isSame($0, c) ? $0.order : nil } }
        tap = { c in
            guard let one = c as? S else { return }
            var all = b.wrappedValue
            if let first = all.first, isSame(first, c) { all[0].order = first.order == .forward ? .reverse : .forward } else { all.removeAll { isSame($0, c) }; all.insert(one, at: 0) }
            b.wrappedValue = all
        }
    }
}
private protocol OnPath { var path: AnyKeyPath { get } }
extension KeyPathComparator: OnPath { fileprivate var path: AnyKeyPath { keyPath } }

/// Rows that are as wide as a card without one, with a pill behind those that are chosen
struct TableLook: ListStyle {}
private nonisolated(unsafe) let depth = OwnKey(Int?.none)
/// How many others a row of a table is in, where that shows its columns
extension EnvironmentValues { var tableDepth: Int? { get { self[own: depth] } set { self[own: depth] = newValue } } }

/// What a table shows at the places of its columns, eight points apart: what may be wider is as wide as there is room, all of them alike.
/// What needs more room than there is goes out at both sides.
private struct Across: Layout {
    let columns: [ColumnOf]
    func widths(_ room: CGFloat) -> [CGFloat] {
        var out = [CGFloat](repeating: 0, count: columns.count), left = max(0, room - 8 * CGFloat(columns.count - 1)), many = columns.count
        for i in columns.indices.sorted(by: { let (a, b) = (columns[$0].wide, columns[$1].wide); return a.most - a.least < b.most - b.least }) {
            out[i] = max(columns[i].wide.least, min(columns[i].wide.most, left / CGFloat(many)))
            left = max(0, left - out[i])
            many -= 1
        }
        return out
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = p.replacingUnspecifiedDimensions(by: CGSize(width: 354, height: 0)).width
        return CGSize(width: w, height: zip(subviews, widths(w)).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0)
    }
    func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let all = widths(r.width)
        var x = r.minX + min(0, r.width - all.reduce(8 * CGFloat(all.count - 1), +)) / 2
        for (i, w) in all.enumerated() where i < subviews.count {
            let k = columns[i].aligns.place
            subviews[i].place(at: CGPoint(x: x + w * k, y: r.midY), anchor: UnitPoint(x: k, y: 0.5), proposal: ProposedViewSize(width: w, height: nil))
            x += w + 8
        }
    }
}
private struct TableLine: View {
    let columns: [ColumnOf], value: Any, id: Any?, choice: Choice?
    @Environment(\.tableDepth) private var depth
    @Environment(\.editMode) private var edits
    var body: some View {
        let on = choice.map { c in id.flatMap { c.fits($0) }.map { c.now().contains($0) } ?? false } ?? false, far = 20 * CGFloat(depth ?? 0)
        Across(columns: columns) { ForEach(columns.indices, id: \.self) { i in HStack(spacing: 0) { columns[i].cell(value) }.padding(.leading, i == 0 ? far : 0).foregroundStyle(i == 0 ? HierarchicalShapeStyle.primary : .secondary) } }
            .foregroundStyle(on ? Color.white : .primary).fontWeight(on && edits?.wrappedValue.isEditing != true ? .medium : nil).lineLimit(1)
            .environment(\.backgroundProminence, on ? .increased : .standard)
            .alignmentGuide(.listRowSeparatorLeading) { _ in far }
    }
}
private struct AfterIt: LabelStyle { func makeBody(configuration c: Configuration) -> some View { HStack(spacing: 8) { c.title; c.icon } } }
/// The names of the columns, which put the rows in order where those say how
private struct TableHead: View {
    let columns: [ColumnOf], order: Ordering?, asks: Bool
    @Environment(\.editMode) private var edits
    var body: some View {
        // Beside the circles of what can be chosen the first is as far in once more.
        let far: CGFloat = asks && edits?.wrappedValue.isEditing == true ? 36 : 0
        Across(columns: columns) {
            ForEach(columns.indices, id: \.self) { i in
                let k = columns[i].aligns.place
                Group {
                    if let order, let c = columns[i].sorts {
                        let way = order.way(c)
                        Button { order.tap(c) } label: {
                            Group { if let way { Label { columns[i].label } icon: { Image(systemName: way == .forward ? "chevron.up" : "chevron.down").imageScale(.small) }.labelStyle(AfterIt()) } else { columns[i].label } }
                                .frame(maxWidth: .infinity, alignment: Alignment(horizontal: k == 0 ? .leading : k == 1 ? .trailing : .center, vertical: .center)).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else { HStack(spacing: 0) { columns[i].label } }
                }
                .padding(.leading, i == 0 ? far : 0)
            }
        }
        .padding(.leading, far)
        .font(.subheadline.weight(.semibold)).foregroundStyle(.tint).lineLimit(1)
    }
}
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (nil, TableForEachContent(data), columns()) } }
extension Table { public nonisolated init(of: Value.Type, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (nil, rows(), columns()) } }
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (nil, TableForEachContent(data), columns()); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, children: KeyPath<Value, Data?>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (nil, TableOutlineGroupContent(data: data, children: children), columns()); if let columnCustomization { custom = { columnCustomization.wrappedValue[visibility: $0] } } } }
extension Table { public nonisolated init(of: Value.Type, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (nil, rows(), columns()); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, selection: Binding<Value.ID?>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), TableForEachContent(data), columns()) } }
extension Table { public nonisolated init(selection: Binding<Value.ID?>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), rows(), columns()) } }
extension Table { public nonisolated init(of: Value.Type, selection: Binding<Value.ID?>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), rows(), columns()) } }
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, selection: Binding<Value.ID?>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), TableForEachContent(data), columns()); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, children: KeyPath<Value, Data?>, selection: Binding<Value.ID?>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), TableOutlineGroupContent(data: data, children: children), columns()); if let columnCustomization { custom = { columnCustomization.wrappedValue[visibility: $0] } } } }
extension Table { public nonisolated init(selection: Binding<Value.ID?>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), rows(), columns()); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init(of: Value.Type, selection: Binding<Value.ID?>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), rows(), columns()); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, selection: Binding<Set<Value.ID>>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), TableForEachContent(data), columns()) } }
extension Table { public nonisolated init(selection: Binding<Set<Value.ID>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), rows(), columns()) } }
extension Table { public nonisolated init(of: Value.Type, selection: Binding<Set<Value.ID>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), rows(), columns()) } }
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, selection: Binding<Set<Value.ID>>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), TableForEachContent(data), columns()); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection>(_ data: Data, children: KeyPath<Value, Data?>, selection: Binding<Set<Value.ID>>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), TableOutlineGroupContent(data: data, children: children), columns()); if let columnCustomization { custom = { columnCustomization.wrappedValue[visibility: $0] } } } }
extension Table { public nonisolated init(selection: Binding<Set<Value.ID>>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), rows(), columns()); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init(of: Value.Type, selection: Binding<Set<Value.ID>>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { (choice, own, all) = (Choice(selection), rows(), columns()); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (nil, TableForEachContent(data), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Sort: SortComparator>(sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (nil, rows(), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Sort: SortComparator>(of: Value.Type, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (nil, rows(), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (nil, TableForEachContent(data), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, children: KeyPath<Value, Data?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (nil, TableOutlineGroupContent(data: data, children: children), columns()); order = Ordering(sortOrder); if let columnCustomization { custom = { columnCustomization.wrappedValue[visibility: $0] } } } }
extension Table { public nonisolated init<Sort: SortComparator>(sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (nil, rows(), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Sort: SortComparator>(of: Value.Type, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (nil, rows(), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), TableForEachContent(data), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Sort: SortComparator>(selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), rows(), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Sort: SortComparator>(of: Value.Type, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), rows(), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), TableForEachContent(data), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, children: KeyPath<Value, Data?>, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), TableOutlineGroupContent(data: data, children: children), columns()); order = Ordering(sortOrder); if let columnCustomization { custom = { columnCustomization.wrappedValue[visibility: $0] } } } }
extension Table { public nonisolated init<Sort: SortComparator>(selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), rows(), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Sort: SortComparator>(of: Value.Type, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), rows(), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), TableForEachContent(data), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Sort: SortComparator>(selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), rows(), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Sort: SortComparator>(of: Value.Type, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), rows(), columns()); order = Ordering(sortOrder) } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), TableForEachContent(data), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, children: KeyPath<Value, Data?>, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Value == Data.Element, Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), TableOutlineGroupContent(data: data, children: children), columns()); order = Ordering(sortOrder); if let columnCustomization { custom = { columnCustomization.wrappedValue[visibility: $0] } } } }
extension Table { public nonisolated init<Sort: SortComparator>(selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), rows(), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }
extension Table { public nonisolated init<Sort: SortComparator>(of: Value.Type, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort { (choice, own, all) = (Choice(selection), rows(), columns()); order = Ordering(sortOrder); custom = { columnCustomization.wrappedValue[visibility: $0] } } }

/// How a table looks where it is one
@MainActor @preconcurrency public protocol TableStyle {
    associatedtype Body: View
    typealias Configuration = TableStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct TableStyleConfiguration { let own: AnyView }
private protocol SystemTable {}
public struct AutomaticTableStyle: TableStyle, SystemTable { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.own } }
public struct InsetTableStyle: TableStyle, SystemTable { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.own }; @available(iOS, unavailable) public nonisolated init(alternatesRowBackgrounds: Bool) {} }
extension TableStyle where Self == AutomaticTableStyle { public nonisolated static var automatic: Self { Self() } }
extension TableStyle where Self == InsetTableStyle { public nonisolated static var inset: Self { Self() }; @available(iOS, unavailable) public nonisolated static func inset(alternatesRowBackgrounds: Bool) -> Self { Self() } }
extension View {
    public nonisolated func tableStyle<S: TableStyle>(_ s: S) -> some View { kept("tableStyle", s) }
    public nonisolated func tableColumnHeaders(_ v: Visibility) -> some View { kept("tableColumnHeaders", v) }
}
