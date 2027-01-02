// What a row of tabs is described by: tabs whose values are of the kind that is selected, which a builder of its own puts together.

@MainActor @preconcurrency public protocol TabContent<TabValue>: View where Body: TabContent {
    associatedtype TabValue: Hashable = Self.Body.TabValue
    @TabContentBuilder<TabValue> @MainActor @preconcurrency var body: Self.Body { get }
}
extension Never: TabContent { public typealias TabValue = Never }

@resultBuilder public struct TabContentBuilder<TabValue: Hashable> {
    public struct Content<C: TabContent>: Basic { let own: C }
    public static func buildExpression<C: TabContent<TabValue>>(_ c: C) -> C { c }
    public static func buildBlock<C: TabContent<TabValue>>(_ c: C) -> C { c }
    public static func buildBlock<each C: TabContent>(_ c: repeat each C) -> TupleTabContent<TabValue, TupleView<(repeat each C)>> where repeat (each C).TabValue == TabValue { TupleTabContent(own: TupleView((repeat each c))) }
    public static func buildIf<C: TabContent<TabValue>>(_ c: C?) -> C? { c }
    public static func buildEither<A: TabContent<TabValue>, B: TabContent<TabValue>>(first: A) -> _ConditionalContent<A, B> { _ConditionalContent(.trueContent(first)) }
    public static func buildEither<A: TabContent<TabValue>, B: TabContent<TabValue>>(second: B) -> _ConditionalContent<A, B> { _ConditionalContent(.falseContent(second)) }
    public static func buildLimitedAvailability<C: TabContent>(_ c: C) -> AnyTabContent<C.TabValue> { AnyTabContent(c) }
}
extension TabContentBuilder.Content: Made { func made(_ n: Node) -> some View { own } }

/// Tabs as the view that they are made of.
public struct TupleTabContent<TabValue: Hashable, Own: View>: TabContent, Basic { let own: Own }
extension TupleTabContent: Made { func made(_ n: Node) -> some View { own } }
public struct AnyTabContent<TabValue: Hashable>: TabContent, Basic {
    let own: AnyView
    public nonisolated init<C: TabContent<TabValue>>(_ c: C) { own = AnyView(c) }
    public nonisolated init<C: TabContent<TabValue>>(erasing c: C) { own = AnyView(c) }
}
extension AnyTabContent: Made { func made(_ n: Node) -> some View { own } }
extension Optional: TabContent where Wrapped: TabContent { public typealias TabValue = Wrapped.TabValue }
extension _ConditionalContent: TabContent where A: TabContent, B: TabContent, A.TabValue == B.TabValue { public typealias TabValue = A.TabValue }
extension Group: TabContent where Content: TabContent {
    public typealias TabValue = Content.TabValue
    public nonisolated init<V>(@TabContentBuilder<V> content: () -> Content) where V == Content.TabValue { self.init(own: content()) }
}
extension ForEach: TabContent where Content: TabContent {
    public typealias TabValue = Content.TabValue
    @_disfavoredOverload public nonisolated init<V>(_ data: Data, @TabContentBuilder<V> content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID, V == Content.TabValue { self.init(data: data, id: { $0.id }, content: content) }
    @_disfavoredOverload public nonisolated init<V>(_ data: Data, id: KeyPath<Data.Element, ID>, @TabContentBuilder<V> content: @escaping (Data.Element) -> Content) where V == Content.TabValue { self.init(data: data, id: { $0[keyPath: id] }, content: content) }
}

extension TabView {
    public nonisolated init<C: TabContent>(selection: Binding<SelectionValue>, @TabContentBuilder<SelectionValue> content: () -> C) where Content == TabContentBuilder<SelectionValue>.Content<C> { (self.selection, self.content) = (selection, Content(own: content())) }
    public nonisolated init<C: TabContent>(@TabContentBuilder<Never> content: () -> C) where SelectionValue == Never, Content == TabContentBuilder<Never>.Content<C> { (selection, self.content) = (nil, Content(own: content())) }
}

/// Tabs that belong together: a sidebar shows them under a header, a row of tabs one after the other.
nonisolated public struct TabSection<Header, Content, Footer, TabValue: Hashable>: TabContent, Basic { let content: Content }
extension TabSection: Made where Content: View { func made(_ n: Node) -> some View { content } }
extension TabSection where Header: View, Content: TabContent, Footer == EmptyView, TabValue == Content.TabValue {
    public nonisolated init(@TabContentBuilder<TabValue> content: () -> Content, @ViewBuilder header: () -> Header) { self.content = content() }
}
extension TabSection where Header == EmptyView, Content: TabContent, Footer == EmptyView, TabValue == Content.TabValue { public nonisolated init(@TabContentBuilder<TabValue> content: () -> Content) { self.content = content() } }
extension TabSection where Header == Text, Content: TabContent, Footer == EmptyView, TabValue == Content.TabValue {
    public nonisolated init(_ k: LocalizedStringKey, @TabContentBuilder<TabValue> content: () -> Content) { self.content = content() }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, @TabContentBuilder<TabValue> content: () -> Content) { self.content = content() }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @TabContentBuilder<TabValue> content: () -> Content) { self.content = content() }
}

extension View {
    /// Buttons that are rows after those of the section
    public nonisolated func sectionActions<V: View>(@ViewBuilder content: () -> V) -> some View { kept("sectionActions", AnyView(content())) }
}
/// What is said of tabs, as a view would be told it. Of a sidebar nothing is said on a phone, which has none.
extension TabContent {
    private nonisolated func told<V: View>(_ v: V) -> TupleTabContent<TabValue, V> { TupleTabContent(own: v) }
    public nonisolated func customizationID(_ s: String) -> some TabContent<TabValue> { self }
    public nonisolated func customizationBehavior(_ b: TabCustomizationBehavior, for all: AdaptableTabBarPlacement...) -> some TabContent<TabValue> { self }
    public nonisolated func defaultVisibility(_ v: Visibility, for all: AdaptableTabBarPlacement...) -> some TabContent<TabValue> { self }
    public nonisolated func tabPlacement(_ p: TabPlacement) -> some TabContent<TabValue> { told(AnyView(self).kept("tabPlacement", p)) }
    public nonisolated func sectionActions<V: View>(@ViewBuilder content: () -> V) -> some TabContent<TabValue> { self }
    /// Whether the section that it is in is open at first where tabs are at the side, which they are on no phone
    public nonisolated func defaultSectionExpansion(_ expansion: TabSectionExpansion) -> some TabContent<TabValue> { self }
    public nonisolated func hidden(_ off: Bool = true) -> some TabContent<TabValue> { off ? nil : self }
    public nonisolated func disabled(_ off: Bool) -> some TabContent<TabValue> { told(AnyView(self).disabled(off)) }
    public nonisolated func dropDestination<T: Transferable>(for payloadType: T.Type = T.self, action: @escaping ([T]) -> Void) -> some TabContent<TabValue> {
        told(AnyView(self).kept("tabDrop", T.importedTypes, Simple(near: { _ in }) { info in Loading(info.providers.filter { $0.carries(T.self) }, action).start(); return true }))
    }
    public nonisolated func springLoadingBehavior(_ b: SpringLoadingBehavior) -> some TabContent<TabValue> { told(AnyView(self).springLoadingBehavior(b)) }
    public nonisolated func badge(_ n: Int) -> some TabContent<TabValue> { told(AnyView(self).badge(n)) }
    public nonisolated func badge(_ t: Text?) -> some TabContent<TabValue> { told(AnyView(self).badge(t)) }
    public nonisolated func badge(_ k: LocalizedStringKey?) -> some TabContent<TabValue> { told(AnyView(self).badge(k.map { Text($0) })) }
    @_disfavoredOverload public nonisolated func badge(_ k: LocalizedStringResource?) -> some TabContent<TabValue> { told(AnyView(self).badge(k.map { Text($0) })) }
    @_disfavoredOverload public nonisolated func badge<S: StringProtocol>(_ s: S?) -> some TabContent<TabValue> { told(AnyView(self).badge(s.map { Text($0) })) }
    public nonisolated func accessibilityIdentifier(_ s: String, isEnabled: Bool = true) -> some TabContent<TabValue> { told(isEnabled ? AnyView(AnyView(self).accessibilityIdentifier(s)) : AnyView(self)) }
    public nonisolated func accessibilityLabel(_ t: Text, isEnabled: Bool = true) -> some TabContent<TabValue> { told(isEnabled ? AnyView(AnyView(self).accessibilityLabel(t)) : AnyView(self)) }
    public nonisolated func accessibilityLabel(_ k: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityLabel(Text(k), isEnabled: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityLabel<S: StringProtocol>(_ s: S, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityLabel(Text(s), isEnabled: isEnabled) }
    public nonisolated func accessibilityHint(_ t: Text, isEnabled: Bool = true) -> some TabContent<TabValue> { told(isEnabled ? AnyView(AnyView(self).accessibilityHint(t)) : AnyView(self)) }
    public nonisolated func accessibilityHint(_ k: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityHint(Text(k), isEnabled: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityHint<S: StringProtocol>(_ s: S, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityHint(Text(s), isEnabled: isEnabled) }
    public nonisolated func accessibilityValue(_ t: Text, isEnabled: Bool = true) -> some TabContent<TabValue> { told(isEnabled ? AnyView(AnyView(self).accessibilityValue(t)) : AnyView(self)) }
    public nonisolated func accessibilityValue(_ k: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityValue(Text(k), isEnabled: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityValue<S: StringProtocol>(_ s: S, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityValue(Text(s), isEnabled: isEnabled) }
    public nonisolated func accessibilityInputLabels(_ all: [Text], isEnabled: Bool = true) -> some TabContent<TabValue> { told(isEnabled ? AnyView(AnyView(self).accessibilityInputLabels(all)) : AnyView(self)) }
    public nonisolated func contextMenu<V: View>(@ViewBuilder menuItems: () -> V) -> some TabContent<TabValue> { told(AnyView(self).contextMenu(menuItems: menuItems)) }
    public nonisolated func swipeActions<V: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> V) -> some TabContent<TabValue> { self }
}

public struct TabSectionExpansion: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), collapsed = Self(own: 1), expanded = Self(own: 2) }
