public struct AccessibilityTraits: SetAlgebra, OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let isButton = Self(rawValue: 1), isHeader = Self(rawValue: 2), isSelected = Self(rawValue: 4), isLink = Self(rawValue: 8), isSearchField = Self(rawValue: 16), isImage = Self(rawValue: 32), playsSound = Self(rawValue: 64), isKeyboardKey = Self(rawValue: 128), isStaticText = Self(rawValue: 256), isSummaryElement = Self(rawValue: 512), updatesFrequently = Self(rawValue: 1024), startsMediaSession = Self(rawValue: 2048), allowsDirectInteraction = Self(rawValue: 4096), causesPageTurn = Self(rawValue: 8192), isModal = Self(rawValue: 16384), isToggle = Self(rawValue: 32768), isTabBar = Self(rawValue: 65536)
}
public struct AccessibilityChildBehavior: Hashable, Sendable { let own: Int; public static let ignore = Self(own: 0), contain = Self(own: 1), combine = Self(own: 2) }
public struct AccessibilityActionKind: Equatable, Sendable { let own: String; public static let `default` = Self(own: "default"), escape = Self(own: "escape"), magicTap = Self(own: "magicTap"); public init(named: Text) { own = named.words }; init(own: String) { self.own = own } }
public enum AccessibilityAdjustmentDirection: Sendable { case increment, decrement }
public struct AccessibilityZoomGestureAction: Sendable { public enum Direction: Sendable { case zoomIn, zoomOut }; public let direction: Direction, location: UnitPoint, point: CGPoint }
/// By its name one piece of content is known from another, whatever words it has.
public struct AccessibilityCustomContentKey: Equatable, Sendable {
    let id: String, label: Text
    public init(_ label: Text, id: String) { (self.label, self.id) = (label, id) }
    public init(_ labelKey: LocalizedStringKey, id: String) { self.init(Text(labelKey), id: id) }
    public init(_ labelKey: LocalizedStringKey) { let t = Text(labelKey); self.init(t, id: t.words) }
    @_disfavoredOverload public init(_ label: LocalizedStringResource, id: String) { self.init(Text(label), id: id) }
    @_disfavoredOverload public init(_ label: LocalizedStringResource) { let t = Text(label); self.init(t, id: t.words) }
}
/// What a modifier says of a view's elements. All those below that have no view of their own to show give one of these.
nonisolated public struct AccessibilityAttachmentModifier: ViewModifier { public typealias Body = Never; let name: String, values: [Any] }
/// A group of actions, as somebody who listens finds them: those of editing, the usual ones or an app's own.
public struct AccessibilityActionCategory: Equatable, Sendable {
    let own: String
    public static let `default` = Self(own: ""), edit = Self(own: "UIAccessibilityCustomActionCategoryEdit")
    private init(own: String) { self.own = own }
    public init(_ name: Text) { own = name.words }
    public init(_ nameKey: LocalizedStringKey) { self.init(Text(nameKey)) }
    @_disfavoredOverload public init<S: StringProtocol>(_ name: S) { own = String(name) }
    @_disfavoredOverload public init(_ nameResource: LocalizedStringResource) { self.init(Text(nameResource)) }
}
@frozen public enum AccessibilityLabeledPairRole: Sendable { case label, content }
public struct AccessibilityTechnologies: SetAlgebra, Sendable {
    public typealias Element = Self
    public typealias ArrayLiteralElement = Self
    private var own: Int
    private init(own: Int) { self.own = own }
    public init() { own = 0 }
    public static let voiceOver = Self(own: 1), switchControl = Self(own: 2)
    public func contains(_ member: Self) -> Bool { own & member.own == member.own }
    public func union(_ other: Self) -> Self { Self(own: own | other.own) }
    public func intersection(_ other: Self) -> Self { Self(own: own & other.own) }
    public func symmetricDifference(_ other: Self) -> Self { Self(own: own ^ other.own) }
    @discardableResult public mutating func insert(_ n: Self) -> (inserted: Bool, memberAfterInsert: Self) { let had = contains(n); own |= n.own; return (!had, n) }
    @discardableResult public mutating func remove(_ m: Self) -> Self? { let had = own & m.own; own &= ~m.own; return had == 0 ? nil : Self(own: had) }
    @discardableResult public mutating func update(with n: Self) -> Self? { let had = own & n.own; own |= n.own; return had == 0 ? nil : Self(own: had) }
    public mutating func formUnion(_ o: Self) { own |= o.own }
    public mutating func formIntersection(_ o: Self) { own &= o.own }
    public mutating func formSymmetricDifference(_ o: Self) { own ^= o.own }
}
public enum AccessibilityHeadingLevel: UInt, Sendable { case unspecified, h1, h2, h3, h4, h5, h6 }
public struct AccessibilityDirectTouchOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let silentOnTouch = Self(rawValue: 1), requiresActivation = Self(rawValue: 2) }
extension View {
    /// What isn't to be said for now leaves all as it is.
    fileprivate nonisolated func attached(_ name: String, _ values: Any..., on: Bool = true) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { modifier(AccessibilityAttachmentModifier(name: on ? name : "accessibilityOff", values: on ? values : [])) }
    public nonisolated func accessibilityLabel(_ t: Text) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityLabel", t) }
    public nonisolated func accessibilityLabel(_ k: LocalizedStringKey) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityLabel", Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityLabel<S: StringProtocol>(_ s: S) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityLabel", Text(s)) }
    @_disfavoredOverload public nonisolated func accessibilityLabel(_ r: LocalizedStringResource) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityLabel", Text(r)) }
    public nonisolated func accessibilityLabel(_ t: Text, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityLabel", t, on: isEnabled) }
    public nonisolated func accessibilityLabel(_ k: LocalizedStringKey, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityLabel", Text(k), on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityLabel<S: StringProtocol>(_ s: S, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityLabel", Text(s), on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityLabel(_ r: LocalizedStringResource, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityLabel", Text(r), on: isEnabled) }
    public nonisolated func accessibilityHint(_ t: Text) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHint", t) }
    public nonisolated func accessibilityHint(_ k: LocalizedStringKey) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHint", Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityHint<S: StringProtocol>(_ s: S) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHint", Text(s)) }
    @_disfavoredOverload public nonisolated func accessibilityHint(_ r: LocalizedStringResource) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHint", Text(r)) }
    public nonisolated func accessibilityHint(_ t: Text, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHint", t, on: isEnabled) }
    public nonisolated func accessibilityHint(_ k: LocalizedStringKey, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHint", Text(k), on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityHint<S: StringProtocol>(_ s: S, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHint", Text(s), on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityHint(_ r: LocalizedStringResource, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHint", Text(r), on: isEnabled) }
    public nonisolated func accessibilityValue(_ t: Text) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityValue", t) }
    public nonisolated func accessibilityValue(_ k: LocalizedStringKey) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityValue", Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityValue<S: StringProtocol>(_ s: S) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityValue", Text(s)) }
    @_disfavoredOverload public nonisolated func accessibilityValue(_ r: LocalizedStringResource) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityValue", Text(r)) }
    public nonisolated func accessibilityValue(_ t: Text, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityValue", t, on: isEnabled) }
    public nonisolated func accessibilityValue(_ k: LocalizedStringKey, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityValue", Text(k), on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityValue<S: StringProtocol>(_ s: S, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityValue", Text(s), on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityValue(_ r: LocalizedStringResource, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityValue", Text(r), on: isEnabled) }
    public nonisolated func accessibilityIdentifier(_ s: String) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityIdentifier", s) }
    public nonisolated func accessibilityIdentifier(_ s: String, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityIdentifier", s, on: isEnabled) }
    public nonisolated func accessibilityInputLabels(_ t: [Text]) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityInputLabels", t) }
    public nonisolated func accessibilityInputLabels(_ k: [LocalizedStringKey]) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityInputLabels", k.map { Text($0) }) }
    @_disfavoredOverload public nonisolated func accessibilityInputLabels<S: StringProtocol>(_ s: [S]) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityInputLabels", s.map { Text($0) }) }
    public nonisolated func accessibilityInputLabels(_ t: [Text], isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityInputLabels", t, on: isEnabled) }
    public nonisolated func accessibilityInputLabels(_ k: [LocalizedStringKey], isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityInputLabels", k.map { Text($0) }, on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityInputLabels<S: StringProtocol>(_ s: [S], isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityInputLabels", s.map { Text($0) }, on: isEnabled) }
    public nonisolated func accessibilityActivationPoint(_ p: UnitPoint) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityActivationPoint", p) }
    public nonisolated func accessibilityActivationPoint(_ p: CGPoint) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityActivationPoint", p) }
    public nonisolated func accessibilityActivationPoint(_ p: UnitPoint, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityActivationPoint", p, on: isEnabled) }
    public nonisolated func accessibilityActivationPoint(_ p: CGPoint, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityActivationPoint", p, on: isEnabled) }
    public nonisolated func accessibilityRespondsToUserInteraction(_ on: Bool = true) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityRespondsToUserInteraction", on) }
    public nonisolated func accessibilityRespondsToUserInteraction(_ on: Bool = true, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityRespondsToUserInteraction", on, on: isEnabled) }
    /// More about it, for who asks for more: one piece by its key, which another by the same key takes the place of, and nothing takes away.
    public nonisolated func accessibilityCustomContent(_ key: AccessibilityCustomContentKey, _ value: Text?, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityCustomContent", key, value as Any, importance) }
    public nonisolated func accessibilityCustomContent(_ key: AccessibilityCustomContentKey, _ valueKey: LocalizedStringKey, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(key, Text(valueKey), importance: importance) }
    @_disfavoredOverload public nonisolated func accessibilityCustomContent<V: StringProtocol>(_ key: AccessibilityCustomContentKey, _ value: V, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(key, Text(value), importance: importance) }
    @_disfavoredOverload public nonisolated func accessibilityCustomContent(_ key: AccessibilityCustomContentKey, _ valueResource: LocalizedStringResource, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(key, Text(valueResource), importance: importance) }
    @_disfavoredOverload public nonisolated func accessibilityCustomContent(_ label: LocalizedStringResource, _ value: Text, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(AccessibilityCustomContentKey(label), value, importance: importance) }
    @_disfavoredOverload public nonisolated func accessibilityCustomContent(_ label: LocalizedStringResource, _ value: LocalizedStringResource, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(label, Text(value), importance: importance) }
    @_disfavoredOverload public nonisolated func accessibilityCustomContent<V: StringProtocol>(_ label: LocalizedStringResource, _ value: V, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(label, Text(value), importance: importance) }
    public nonisolated func accessibilityCustomContent(_ label: Text, _ value: Text, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(AccessibilityCustomContentKey(label, id: label.words), value, importance: importance) }
    public nonisolated func accessibilityCustomContent(_ labelKey: LocalizedStringKey, _ value: Text, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(AccessibilityCustomContentKey(labelKey), value, importance: importance) }
    public nonisolated func accessibilityCustomContent(_ labelKey: LocalizedStringKey, _ valueKey: LocalizedStringKey, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(labelKey, Text(valueKey), importance: importance) }
    @_disfavoredOverload public nonisolated func accessibilityCustomContent<V: StringProtocol>(_ labelKey: LocalizedStringKey, _ value: V, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(labelKey, Text(value), importance: importance) }
    @_disfavoredOverload public nonisolated func accessibilityCustomContent<L: StringProtocol, V: StringProtocol>(_ label: L, _ value: V, importance: AXCustomContent.Importance = .default) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityCustomContent(Text(label), Text(value), importance: importance) }
    public nonisolated func accessibilityActions<V: View>(category: AccessibilityActionCategory, @ViewBuilder _ content: () -> V) -> some View { kept("accessibilityActions", content(), category) }
    public nonisolated func accessibilityLabeledPair<ID: Hashable>(role: AccessibilityLabeledPairRole, id: ID, in namespace: Namespace.ID) -> some View { kept("accessibilityLabeledPair", role, id, namespace) }
    /// Who listens begins there; without somebody who does, it stays on none.
    public nonisolated func accessibilityDefaultFocus<V: Hashable>(_ binding: AccessibilityFocusState<V>.Binding, _ value: V) -> some View { kept("accessibilityDefaultFocus", binding, value) }
    public nonisolated func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> some View { kept("accessibilityElement", children) }
    public nonisolated func accessibilityChildren<V: View>(@ViewBuilder children: () -> V) -> some View { kept("accessibilityChildren", children()) }
    public nonisolated func accessibilityRepresentation<V: View>(@ViewBuilder representation: () -> V) -> some View { kept("accessibilityRepresentation", representation()) }
    public nonisolated func accessibilityLabel<V: View>(@ViewBuilder content: (PlaceholderContentView<Self>) -> V) -> some View { kept("accessibilityLabel", content(PlaceholderContentView())) }
    public nonisolated func accessibilityHidden(_ h: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHidden", h) }
    public nonisolated func accessibilityHidden(_ h: Bool, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHidden", h, isEnabled) }
    public nonisolated func accessibilityAddTraits(_ t: AccessibilityTraits) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityAddTraits", t) }
    public nonisolated func accessibilityRemoveTraits(_ t: AccessibilityTraits) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityRemoveTraits", t) }
    public nonisolated func accessibilitySortPriority(_ p: Double) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilitySortPriority", p) }
    public nonisolated func accessibilityHeading(_ l: AccessibilityHeadingLevel) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityHeading", l) }
    public nonisolated func accessibilityAction(_ k: AccessibilityActionKind = .default, _ f: @escaping () -> Void) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityAction", k, f) }
    public nonisolated func accessibilityAction(named t: Text, _ f: @escaping () -> Void) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityAction", t, f) }
    public nonisolated func accessibilityAction(named k: LocalizedStringKey, _ f: @escaping () -> Void) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityAction", Text(k), f) }
    @_disfavoredOverload public nonisolated func accessibilityAction<S: StringProtocol>(named s: S, _ f: @escaping () -> Void) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityAction", Text(s), f) }
    public nonisolated func accessibilityAction<V: View>(action: @escaping () -> Void, @ViewBuilder label: () -> V) -> some View { kept("accessibilityAction", label(), action) }
    public nonisolated func accessibilityActions<V: View>(@ViewBuilder _ v: () -> V) -> some View { kept("accessibilityActions", v()) }
    public nonisolated func accessibilityAdjustableAction(_ f: @escaping (AccessibilityAdjustmentDirection) -> Void) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityAdjustableAction", f) }
    public nonisolated func accessibilityScrollAction(_ f: @escaping (Edge) -> Void) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityScrollAction", f) }
    public nonisolated func accessibilityZoomAction(_ f: @escaping (AccessibilityZoomGestureAction) -> Void) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityZoomAction", f) }
    public nonisolated func accessibilityFocused(_ b: AccessibilityFocusState<Bool>.Binding) -> some View { kept("accessibilityFocused", b) }
    public nonisolated func accessibilityFocused<V: Hashable>(_ b: AccessibilityFocusState<V>.Binding, equals: V) -> some View { kept("accessibilityFocused", b, equals) }
    public nonisolated func accessibilityShowsLargeContentViewer<V: View>(@ViewBuilder _ content: () -> V) -> some View { kept("accessibilityShowsLargeContentViewer", content()) }
    public nonisolated func accessibilityShowsLargeContentViewer() -> some View { kept("accessibilityShowsLargeContentViewer") }
    public nonisolated func accessibilityIgnoresInvertColors(_ on: Bool = true) -> some View { kept("accessibilityIgnoresInvertColors", on) }
    public nonisolated func accessibilityTextContentType(_ t: AccessibilityTextContentType) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityTextContentType", t) }
    public nonisolated func accessibilityLinkedGroup<ID: Hashable>(id: ID, in n: Namespace.ID) -> some View { kept("accessibilityLinkedGroup", id, n) }
    public nonisolated func accessibilityDirectTouch(_ on: Bool = true, options: AccessibilityDirectTouchOptions = []) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDirectTouch", on, options) }
    public nonisolated func speechSpellsOutCharacters(_ on: Bool = true) -> some View { kept("speechSpellsOutCharacters", on) }
    public nonisolated func speechAlwaysIncludesPunctuation(_ on: Bool = true) -> some View { kept("speechAlwaysIncludesPunctuation", on) }
    public nonisolated func speechAnnouncementsQueued(_ on: Bool = true) -> some View { kept("speechAnnouncementsQueued", on) }
    public nonisolated func speechAdjustedPitch(_ by: Double) -> some View { kept("speechAdjustedPitch", by) }
}

// MARK: For who hears the screen and turns its rotor, which nobody here does

public struct AccessibilitySystemRotor: Sendable {
    let own: String
    public static func links(visited: Bool) -> Self { Self(own: visited ? "visited" : "links") }
    public static func headings(level: AccessibilityHeadingLevel) -> Self { Self(own: "headings \(level.rawValue)") }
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
extension AccessibilityRotorEntry {
    @_disfavoredOverload public nonisolated init<L: StringProtocol>(_ label: L, _ id: ID, in namespace: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) { self.init(label, id: id, in: namespace, textRange: textRange, prepare: prepare) }
}
extension AccessibilityRotorEntry {
    @_disfavoredOverload public nonisolated init(_ r: LocalizedStringResource, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) { self.init(Text(r), id: id, textRange: textRange, prepare: prepare) }
    @_disfavoredOverload public nonisolated init(_ r: LocalizedStringResource, id: ID, in n: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) { self.init(Text(r), id: id, in: n, textRange: textRange, prepare: prepare) }
}
extension AccessibilityRotorEntry where ID == Never {
    public nonisolated init(_ t: Text? = nil, textRange: Range<String.Index>, prepare: @escaping () -> Void = {}) {}
    public nonisolated init(_ k: LocalizedStringKey, textRange: Range<String.Index>, prepare: @escaping () -> Void = {}) { self.init(Text(k), textRange: textRange, prepare: prepare) }
    @_disfavoredOverload public nonisolated init(_ r: LocalizedStringResource, textRange: Range<String.Index>, prepare: @escaping () -> Void = {}) { self.init(Text(r), textRange: textRange, prepare: prepare) }
    @_disfavoredOverload public nonisolated init<L: StringProtocol>(_ s: L, textRange: Range<String.Index>, prepare: @escaping () -> Void = {}) { self.init(Text(s), textRange: textRange, prepare: prepare) }
}
public struct TupleRotorContent<T>: BasicRotorContent { let value: T }
extension Optional: AccessibilityRotorContent where Wrapped: AccessibilityRotorContent { public typealias Body = Never; public var body: Never { unready("the body of \(Self.self)") } }
extension Group: AccessibilityRotorContent where Content: AccessibilityRotorContent {
    public typealias Body = Never
    public var body: Never { unready("the body of \(Self.self)") }
    public nonisolated init(@AccessibilityRotorContentBuilder content: () -> Content) { self.init(own: content()) }
}
extension ForEach: AccessibilityRotorContent where Content: AccessibilityRotorContent {
    public typealias Body = Never
    public var body: Never { unready("the body of a ForEach") }
    @_disfavoredOverload public nonisolated init(_ data: Data, id: KeyPath<Data.Element, ID>, @AccessibilityRotorContentBuilder content: @escaping (Data.Element) -> Content) { self.init(data: data, id: { $0[keyPath: id] }, content: content) }
    @_disfavoredOverload public nonisolated init(_ data: Data, @AccessibilityRotorContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data: data, id: { $0.id }, content: content) }
}
@resultBuilder public struct AccessibilityRotorContentBuilder {
    public static func buildExpression<C: AccessibilityRotorContent>(_ c: C) -> C { c }
    public static func buildBlock<C: AccessibilityRotorContent>(_ c: C) -> C { c }
    public static func buildBlock<each C: AccessibilityRotorContent>(_ c: repeat each C) -> TupleRotorContent<(repeat each C)> { TupleRotorContent(value: (repeat each c)) }
    public static func buildIf<C: AccessibilityRotorContent>(_ c: C?) -> C? { c }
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
    @_disfavoredOverload public nonisolated func accessibilityRotor<C: AccessibilityRotorContent>(_ r: LocalizedStringResource, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityRotor<E: Identifiable>(_ r: LocalizedStringResource, entries: [E], entryLabel: KeyPath<E, String>) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityRotor<E, ID: Hashable>(_ r: LocalizedStringResource, entries: [E], entryID: KeyPath<E, ID>, entryLabel: KeyPath<E, String>) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityRotor(_ r: LocalizedStringResource, textRanges: [Range<String.Index>]) -> some View { self }
    public nonisolated func accessibilityRotorEntry<ID: Hashable>(id: ID, in n: Namespace.ID) -> some View { self }
    /// Where who hears the screen takes a view up and lets it go, and what is said as it scrolls
}

extension View {
    public nonisolated func accessibilityDragPoint(_ p: UnitPoint, description: Text) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDragPoint", p) }
    public nonisolated func accessibilityDragPoint(_ p: UnitPoint, description: Text, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDragPoint", p, on: isEnabled) }
    public nonisolated func accessibilityDragPoint(_ p: UnitPoint, description: LocalizedStringKey) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDragPoint", p) }
    public nonisolated func accessibilityDragPoint(_ p: UnitPoint, description: LocalizedStringKey, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDragPoint", p, on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityDragPoint(_ p: UnitPoint, description: LocalizedStringResource) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDragPoint", p) }
    @_disfavoredOverload public nonisolated func accessibilityDragPoint(_ p: UnitPoint, description: LocalizedStringResource, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDragPoint", p, on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityDragPoint<S: StringProtocol>(_ p: UnitPoint, description: S) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDragPoint", p) }
    @_disfavoredOverload public nonisolated func accessibilityDragPoint<S: StringProtocol>(_ p: UnitPoint, description: S, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDragPoint", p, on: isEnabled) }
    public nonisolated func accessibilityDropPoint(_ p: UnitPoint, description: Text) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDropPoint", p) }
    public nonisolated func accessibilityDropPoint(_ p: UnitPoint, description: Text, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDropPoint", p, on: isEnabled) }
    public nonisolated func accessibilityDropPoint(_ p: UnitPoint, description: LocalizedStringKey) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDropPoint", p) }
    public nonisolated func accessibilityDropPoint(_ p: UnitPoint, description: LocalizedStringKey, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDropPoint", p, on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityDropPoint(_ p: UnitPoint, description: LocalizedStringResource) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDropPoint", p) }
    @_disfavoredOverload public nonisolated func accessibilityDropPoint(_ p: UnitPoint, description: LocalizedStringResource, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDropPoint", p, on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityDropPoint<S: StringProtocol>(_ p: UnitPoint, description: S) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDropPoint", p) }
    @_disfavoredOverload public nonisolated func accessibilityDropPoint<S: StringProtocol>(_ p: UnitPoint, description: S, isEnabled: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityDropPoint", p, on: isEnabled) }
    public nonisolated func accessibilityScrollStatus(_ status: LocalizedStringKey, isEnabled: Bool = true) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityScrollStatus", on: isEnabled) }
    public nonisolated func accessibilityScrollStatus(_ status: Text, isEnabled: Bool = true) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityScrollStatus", on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityScrollStatus(_ status: LocalizedStringResource, isEnabled: Bool = true) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityScrollStatus", on: isEnabled) }
    @_disfavoredOverload public nonisolated func accessibilityScrollStatus<S: StringProtocol>(_ status: S, isEnabled: Bool = true) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { attached("accessibilityScrollStatus", on: isEnabled) }
}

public protocol AXChartDescriptorRepresentable { func makeChartDescriptor() -> AXChartDescriptor; func updateChartDescriptor(_ d: AXChartDescriptor) }
extension AXChartDescriptorRepresentable { public func updateChartDescriptor(_ d: AXChartDescriptor) {} }
extension View {
    /// Only who has a chart played or told point by point would ask for it, and nobody here can.
    public nonisolated func accessibilityChartDescriptor<R: AXChartDescriptorRepresentable>(_ r: R) -> some View { self }
}
