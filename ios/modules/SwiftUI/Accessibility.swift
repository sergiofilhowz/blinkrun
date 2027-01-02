public struct AccessibilityTraits: SetAlgebra, OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let isButton = Self(rawValue: 1), isHeader = Self(rawValue: 2), isSelected = Self(rawValue: 4), isLink = Self(rawValue: 8), isSearchField = Self(rawValue: 16), isImage = Self(rawValue: 32), playsSound = Self(rawValue: 64), isKeyboardKey = Self(rawValue: 128), isStaticText = Self(rawValue: 256), isSummaryElement = Self(rawValue: 512), updatesFrequently = Self(rawValue: 1024), startsMediaSession = Self(rawValue: 2048), allowsDirectInteraction = Self(rawValue: 4096), causesPageTurn = Self(rawValue: 8192), isModal = Self(rawValue: 16384), isToggle = Self(rawValue: 32768), isTabBar = Self(rawValue: 65536)
}
public struct AccessibilityChildBehavior: Hashable, Sendable { let own: Int; public static let ignore = Self(own: 0), contain = Self(own: 1), combine = Self(own: 2) }
public struct AccessibilityActionKind: Equatable, Sendable { let own: String; public static let `default` = Self(own: "default"), escape = Self(own: "escape"), magicTap = Self(own: "magicTap"); public init(named: Text) { own = named.words }; init(own: String) { self.own = own } }
public enum AccessibilityAdjustmentDirection: Sendable { case increment, decrement }
public struct AccessibilityZoomGestureAction: Sendable { public enum Direction: Sendable { case zoomIn, zoomOut }; public let direction: Direction, location: UnitPoint, point: CGPoint }
public struct AccessibilityCustomContentKey: Sendable { let own: String; public init(_ s: String) { own = s } }
public struct AccessibilityHeadingLevel: Sendable { let own: Int; public static let unspecified = Self(own: 0), h1 = Self(own: 1), h2 = Self(own: 2), h3 = Self(own: 3), h4 = Self(own: 4), h5 = Self(own: 5), h6 = Self(own: 6) }
public struct AccessibilityDirectTouchOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let silentOnTouch = Self(rawValue: 1), requiresActivation = Self(rawValue: 2) }
extension View {
    public nonisolated func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> some View { kept("accessibilityElement", children) }
    public nonisolated func accessibilityChildren<V: View>(@ViewBuilder children: () -> V) -> some View { kept("accessibilityChildren", children()) }
    public nonisolated func accessibilityRepresentation<V: View>(@ViewBuilder representation: () -> V) -> some View { kept("accessibilityRepresentation", representation()) }
    public nonisolated func accessibilityLabel(_ t: Text) -> some View { kept("accessibilityLabel", t) }
    public nonisolated func accessibilityLabel(_ k: LocalizedStringKey) -> some View { kept("accessibilityLabel", Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityLabel<S: StringProtocol>(_ s: S) -> some View { kept("accessibilityLabel", Text(s)) }
    public nonisolated func accessibilityLabel<V: View>(@ViewBuilder content: (PlaceholderContentView<Self>) -> V) -> some View { kept("accessibilityLabel", content(PlaceholderContentView())) }
    public nonisolated func accessibilityHint(_ t: Text) -> some View { kept("accessibilityHint", t) }
    public nonisolated func accessibilityHint(_ k: LocalizedStringKey) -> some View { kept("accessibilityHint", Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityHint<S: StringProtocol>(_ s: S) -> some View { kept("accessibilityHint", Text(s)) }
    public nonisolated func accessibilityValue(_ t: Text) -> some View { kept("accessibilityValue", t) }
    public nonisolated func accessibilityValue(_ k: LocalizedStringKey) -> some View { kept("accessibilityValue", Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityValue<S: StringProtocol>(_ s: S) -> some View { kept("accessibilityValue", Text(s)) }
    public nonisolated func accessibilityIdentifier(_ s: String) -> some View { kept("accessibilityIdentifier", s) }
    public nonisolated func accessibilityInputLabels(_ t: [Text]) -> some View { kept("accessibilityInputLabels", t) }
    @_disfavoredOverload public nonisolated func accessibilityInputLabels<S: StringProtocol>(_ s: [S]) -> some View { kept("accessibilityInputLabels", s.map { Text($0) }) }
    public nonisolated func accessibilityHidden(_ h: Bool) -> some View { kept("accessibilityHidden", h) }
    public nonisolated func accessibilityHidden(_ h: Bool, isEnabled: Bool) -> some View { kept("accessibilityHidden", h, isEnabled) }
    public nonisolated func accessibilityAddTraits(_ t: AccessibilityTraits) -> some View { kept("accessibilityAddTraits", t) }
    public nonisolated func accessibilityRemoveTraits(_ t: AccessibilityTraits) -> some View { kept("accessibilityRemoveTraits", t) }
    public nonisolated func accessibilitySortPriority(_ p: Double) -> some View { kept("accessibilitySortPriority", p) }
    public nonisolated func accessibilityHeading(_ l: AccessibilityHeadingLevel) -> some View { kept("accessibilityHeading", l) }
    public nonisolated func accessibilityAction(_ k: AccessibilityActionKind = .default, _ f: @escaping () -> Void) -> some View { kept("accessibilityAction", k, f) }
    public nonisolated func accessibilityAction(named t: Text, _ f: @escaping () -> Void) -> some View { kept("accessibilityAction", t, f) }
    public nonisolated func accessibilityAction(named k: LocalizedStringKey, _ f: @escaping () -> Void) -> some View { kept("accessibilityAction", Text(k), f) }
    @_disfavoredOverload public nonisolated func accessibilityAction<S: StringProtocol>(named s: S, _ f: @escaping () -> Void) -> some View { kept("accessibilityAction", Text(s), f) }
    public nonisolated func accessibilityAction<V: View>(action: @escaping () -> Void, @ViewBuilder label: () -> V) -> some View { kept("accessibilityAction", label(), action) }
    public nonisolated func accessibilityActions<V: View>(@ViewBuilder _ v: () -> V) -> some View { kept("accessibilityActions", v()) }
    public nonisolated func accessibilityAdjustableAction(_ f: @escaping (AccessibilityAdjustmentDirection) -> Void) -> some View { kept("accessibilityAdjustableAction", f) }
    public nonisolated func accessibilityScrollAction(_ f: @escaping (Edge) -> Void) -> some View { kept("accessibilityScrollAction", f) }
    public nonisolated func accessibilityZoomAction(_ f: @escaping (AccessibilityZoomGestureAction) -> Void) -> some View { kept("accessibilityZoomAction", f) }
    public nonisolated func accessibilityActivationPoint(_ p: UnitPoint) -> some View { kept("accessibilityActivationPoint", p) }
    public nonisolated func accessibilityActivationPoint(_ p: CGPoint) -> some View { kept("accessibilityActivationPoint", p) }
    public nonisolated func accessibilityFocused(_ b: AccessibilityFocusState<Bool>.Binding) -> some View { kept("accessibilityFocused", b) }
    public nonisolated func accessibilityFocused<V: Hashable>(_ b: AccessibilityFocusState<V>.Binding, equals: V) -> some View { kept("accessibilityFocused", b, equals) }
    public nonisolated func accessibilityRespondsToUserInteraction(_ on: Bool = true) -> some View { kept("accessibilityRespondsToUserInteraction", on) }
    public nonisolated func accessibilityShowsLargeContentViewer<V: View>(@ViewBuilder _ content: () -> V) -> some View { kept("accessibilityShowsLargeContentViewer", content()) }
    public nonisolated func accessibilityShowsLargeContentViewer() -> some View { kept("accessibilityShowsLargeContentViewer") }
    public nonisolated func accessibilityIgnoresInvertColors(_ on: Bool = true) -> some View { kept("accessibilityIgnoresInvertColors", on) }
    public nonisolated func accessibilityTextContentType(_ t: AccessibilityTextContentType) -> some View { kept("accessibilityTextContentType", t) }
    public nonisolated func accessibilityLinkedGroup<ID: Hashable>(id: ID, in n: Namespace.ID) -> some View { kept("accessibilityLinkedGroup", id, n) }
    public nonisolated func accessibilityDirectTouch(_ on: Bool = true, options: AccessibilityDirectTouchOptions = []) -> some View { kept("accessibilityDirectTouch", on, options) }
    @_disfavoredOverload public nonisolated func accessibilityCustomContent<A: StringProtocol, B: StringProtocol>(_ a: A, _ b: B) -> some View { kept("accessibilityCustomContent", String(a), String(b)) }
    public nonisolated func speechSpellsOutCharacters(_ on: Bool = true) -> some View { kept("speechSpellsOutCharacters", on) }
    public nonisolated func speechAlwaysIncludesPunctuation(_ on: Bool = true) -> some View { kept("speechAlwaysIncludesPunctuation", on) }
    public nonisolated func speechAnnouncementsQueued(_ on: Bool = true) -> some View { kept("speechAnnouncementsQueued", on) }
    public nonisolated func speechAdjustedPitch(_ by: Double) -> some View { kept("speechAdjustedPitch", by) }
}

// MARK: For who hears the screen and turns its rotor, which nobody here does

public struct AccessibilitySystemRotor: Sendable {
    let own: String
    public static func links(visited: Bool) -> Self { Self(own: visited ? "visited" : "links") }
    public static func headings(level: AccessibilityHeadingLevel) -> Self { Self(own: "headings \(level.own)") }
    public static let links = Self(own: "links"), headings = Self(own: "headings"), boldText = Self(own: "boldText"), italicText = Self(own: "italicText"), underlineText = Self(own: "underlineText"), misspelledWords = Self(own: "misspelledWords"), images = Self(own: "images"), textFields = Self(own: "textFields"), tables = Self(own: "tables"), lists = Self(own: "lists"), landmarks = Self(own: "landmarks")
}
@MainActor @preconcurrency public protocol AccessibilityRotorContent { associatedtype Body: AccessibilityRotorContent; @AccessibilityRotorContentBuilder @MainActor @preconcurrency var body: Body { get } }
extension Never: AccessibilityRotorContent {}
/// One that has no more in it: what is told of it ends here.
nonisolated public protocol BasicRotorContent: AccessibilityRotorContent where Body == Never {}
extension BasicRotorContent { public var body: Never { unready("the body of \(Self.self)") } }
public struct AccessibilityRotorEntry<ID: Hashable>: BasicRotorContent {
    public nonisolated init(_ t: Text, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    public nonisolated init(_ t: Text? = nil, id: ID, in n: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    public nonisolated init(_ k: LocalizedStringKey, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    public nonisolated init(_ k: LocalizedStringKey, id: ID, in n: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, id: ID, in n: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
}
extension AccessibilityRotorEntry where ID == Never { public nonisolated init(_ t: Text? = nil, textRange: Range<String.Index>, prepare: @escaping () -> Void = {}) {} }
public struct TupleRotorContent<T>: BasicRotorContent { let value: T }
public struct MaybeRotorContent<C: AccessibilityRotorContent>: BasicRotorContent { let own: C? }
extension ForEach: AccessibilityRotorContent where Content: AccessibilityRotorContent {
    public typealias Body = Never
    public var body: Never { unready("the body of a ForEach") }
    public nonisolated init(_ data: Data, id: KeyPath<Data.Element, ID>, @AccessibilityRotorContentBuilder content: @escaping (Data.Element) -> Content) { self.init(data: data, id: { $0[keyPath: id] }, content: content) }
    public nonisolated init(_ data: Data, @AccessibilityRotorContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data: data, id: { $0.id }, content: content) }
}
@resultBuilder public struct AccessibilityRotorContentBuilder {
    public static func buildExpression<C: AccessibilityRotorContent>(_ c: C) -> C { c }
    public static func buildBlock<C: AccessibilityRotorContent>(_ c: C) -> C { c }
    public static func buildBlock<each C: AccessibilityRotorContent>(_ c: repeat each C) -> TupleRotorContent<(repeat each C)> { TupleRotorContent(value: (repeat each c)) }
    public static func buildIf<C: AccessibilityRotorContent>(_ c: C?) -> MaybeRotorContent<C> { MaybeRotorContent(own: c) }
}
extension View {
    public nonisolated func accessibilityRotor<C: AccessibilityRotorContent>(_ t: Text, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    public nonisolated func accessibilityRotor<C: AccessibilityRotorContent>(_ k: LocalizedStringKey, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityRotor<S: StringProtocol, C: AccessibilityRotorContent>(_ s: S, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    public nonisolated func accessibilityRotor<C: AccessibilityRotorContent>(_ r: AccessibilitySystemRotor, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    public nonisolated func accessibilityRotor<E: Identifiable>(_ t: Text, entries: [E], entryLabel: KeyPath<E, String>) -> some View { self }
    public nonisolated func accessibilityRotor<E: Identifiable>(_ k: LocalizedStringKey, entries: [E], entryLabel: KeyPath<E, String>) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityRotor<S: StringProtocol, E: Identifiable>(_ s: S, entries: [E], entryLabel: KeyPath<E, String>) -> some View { self }
    public nonisolated func accessibilityRotor<E: Identifiable>(_ r: AccessibilitySystemRotor, entries: [E], entryLabel: KeyPath<E, String>) -> some View { self }
    public nonisolated func accessibilityRotor<E, ID: Hashable>(_ t: Text, entries: [E], entryID: KeyPath<E, ID>, entryLabel: KeyPath<E, String>) -> some View { self }
    public nonisolated func accessibilityRotor<E, ID: Hashable>(_ k: LocalizedStringKey, entries: [E], entryID: KeyPath<E, ID>, entryLabel: KeyPath<E, String>) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityRotor<S: StringProtocol, E, ID: Hashable>(_ s: S, entries: [E], entryID: KeyPath<E, ID>, entryLabel: KeyPath<E, String>) -> some View { self }
    public nonisolated func accessibilityRotor<E, ID: Hashable>(_ r: AccessibilitySystemRotor, entries: [E], entryID: KeyPath<E, ID>, entryLabel: KeyPath<E, String>) -> some View { self }
    public nonisolated func accessibilityRotor(_ t: Text, textRanges: [Range<String.Index>]) -> some View { self }
    public nonisolated func accessibilityRotor(_ k: LocalizedStringKey, textRanges: [Range<String.Index>]) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityRotor<S: StringProtocol>(_ s: S, textRanges: [Range<String.Index>]) -> some View { self }
    public nonisolated func accessibilityRotor(_ r: AccessibilitySystemRotor, textRanges: [Range<String.Index>]) -> some View { self }
    public nonisolated func accessibilityRotorEntry<ID: Hashable>(id: ID, in n: Namespace.ID) -> some View { self }
    /// Where who hears the screen takes a view up and lets it go, and what is said as it scrolls
    public nonisolated func accessibilityDragPoint(_ p: UnitPoint, description: Text) -> some View { self }
    public nonisolated func accessibilityDragPoint(_ p: UnitPoint, description: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityDragPoint<S: StringProtocol>(_ p: UnitPoint, description: S) -> some View { self }
    public nonisolated func accessibilityDropPoint(_ p: UnitPoint, description: Text) -> some View { self }
    public nonisolated func accessibilityDropPoint(_ p: UnitPoint, description: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityDropPoint<S: StringProtocol>(_ p: UnitPoint, description: S) -> some View { self }
    public nonisolated func accessibilityScrollStatus(_ k: LocalizedStringKey, isEnabled: Bool = true) -> some View { self }
    public nonisolated func accessibilityScrollStatus(_ t: Text, isEnabled: Bool = true) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityScrollStatus<S: StringProtocol>(_ s: S, isEnabled: Bool = true) -> some View { self }
    public nonisolated func speechAdjustedPitch(_ p: Double) -> some View { self }
}

public protocol AXChartDescriptorRepresentable { func makeChartDescriptor() -> AXChartDescriptor; func updateChartDescriptor(_ d: AXChartDescriptor) }
extension AXChartDescriptorRepresentable { public func updateChartDescriptor(_ d: AXChartDescriptor) {} }
extension View {
    /// Only who has a chart played or told point by point would ask for it, and nobody here can.
    public nonisolated func accessibilityChartDescriptor<R: AXChartDescriptorRepresentable>(_ r: R) -> some View { self }
}
