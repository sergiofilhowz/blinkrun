import Foundation
@_spi(Modules) import UIKit

// The finer things that an app says of labels, rows, menus and badges, and what the environment says besides.

// MARK: Labels

extension View {
    /// Hidden as `labelsHidden()` has it; visible takes that back.
    public nonisolated func labelsVisibility(_ v: Visibility) -> some View { kept("labelsVisibility", v) }
    public nonisolated func labelIconToTitleSpacing(_ s: CGFloat) -> some View { kept("labelSpacing", s) }
    public nonisolated func labelReservedIconWidth(_ w: CGFloat) -> some View { kept("labelRoom", w) }
}
extension EnvironmentValues {
    public var labelsVisibility: Visibility { get { told["labelsHidden"] != nil ? .hidden : .automatic } set { if newValue != .automatic { self[told: "labelsHidden"] = newValue == .hidden ? [] : nil } } }
    public var labelIconToTitleSpacing: CGFloat? { get { told("labelSpacing") } set { self[told: "labelSpacing"] = newValue.map { [$0] } } }
    public var labelReservedIconWidth: CGFloat? { get { told("labelRoom") } set { self[told: "labelRoom"] = newValue.map { [$0] } } }
}
/// A picture and the words beside it, whose lines start together in a button too.
struct Pair: Made {
    let icon: LabelStyleConfiguration.Icon, title: LabelStyleConfiguration.Title
    func made(_ n: Node) -> some View { HStack(alignment: VerticalAlignment(FirstMiddle.self), spacing: n.env.labelIconToTitleSpacing) { if let w = n.env.labelReservedIconWidth { icon.frame(width: w) } else { icon }; title.multilineTextAlignment(.leading) } }
}

// MARK: Menus and rows

public struct MenuOrder: Equatable, Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), priority = Self(own: 1), fixed = Self(own: 2) }
public struct MenuActionDismissBehavior: Equatable, Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), enabled = Self(own: 1), disabled = Self(own: 2) }
extension View {
    public nonisolated func menuOrder(_ o: MenuOrder) -> some View { environment(\.menuOrder, o) }
    /// Whether the menu goes as something in it is chosen
    public nonisolated func menuActionDismissBehavior(_ b: MenuActionDismissBehavior) -> some View { kept("menuStays", b) }
    public nonisolated func menuIndicator(_ v: Visibility) -> some View { environment(\.menuIndicatorVisibility, v) }
    /// The small arrow at the end of a row that leads somewhere
    public nonisolated func navigationLinkIndicatorVisibility(_ v: Visibility) -> some View { kept("linkSign", v) }
}
extension EnvironmentValues {
    public var menuOrder: MenuOrder { get { told("menuOrder") ?? .automatic } set { self[told: "menuOrder"] = [newValue] } }
    public var menuIndicatorVisibility: Visibility { get { told("menuSign") ?? .automatic } set { self[told: "menuSign"] = [newValue] } }
}

// MARK: A long list's letters, and things put elsewhere

extension View {
    /// What stands at the side of a list for this section: a finger there goes to it.
    public nonisolated func sectionIndexLabel(_ t: Text?) -> some View { kept("sectionIndexLabel", t as Any) }
    public nonisolated func sectionIndexLabel<S: StringProtocol>(_ s: S?) -> some View { kept("sectionIndexLabel", s.map { Text($0) } as Any) }
    public nonisolated func listSectionIndexVisibility(_ v: Visibility) -> some View { kept("indexVisibility", v) }
}
/// What was put where: in front of another, or behind all
public struct ReorderDifference<ItemID: Hashable, CollectionID: Hashable> {
    public struct Destination { public enum Position { case before(ItemID), end }; public let position: Position, collectionID: CollectionID }
    public let sources: [ItemID], destination: Destination
}
extension DynamicViewContent {
    public nonisolated func reorderable<ID: Hashable>(collectionID: ID) -> some DynamicViewContent { kept("onDrag", Offer(provider: { unready("carrying something to another place of a reorderContainer") }, preview: nil, reorders: true)) }
    public nonisolated func reorderable() -> some DynamicViewContent { reorderable(collectionID: 0) }
}
extension View {
    /// Things in it may be carried to other places. They stand where they are; who takes one up hears that this isn't ready.
    public nonisolated func reorderContainer<Item: Identifiable, ID: Hashable>(for: Item.Type, in: ID.Type, isEnabled: Bool = true, move: @escaping (ReorderDifference<Item.ID, ID>) -> Void) -> some View { kept("reorders", isEnabled) }
}

// MARK: The dots under pages

public protocol IndexViewStyle {}
public struct PageIndexViewStyle: IndexViewStyle {
    public struct BackgroundDisplayMode: Equatable, Sendable { let own: Int; public static let automatic = Self(own: 0), interactive = Self(own: 1), always = Self(own: 2), never = Self(own: 3) }
    let ground: BackgroundDisplayMode
    public init(backgroundDisplayMode: BackgroundDisplayMode = .automatic) { ground = backgroundDisplayMode }
}
extension IndexViewStyle where Self == PageIndexViewStyle { public static var page: Self { Self() }; public static func page(backgroundDisplayMode: PageIndexViewStyle.BackgroundDisplayMode) -> Self { Self(backgroundDisplayMode: backgroundDisplayMode) } }
extension View { public nonisolated func indexViewStyle<S: IndexViewStyle>(_ s: S) -> some View { kept("indexViewStyle", s) } }

// MARK: The environment

/// How much what lies behind something stands out, as a row's that is chosen.
public enum BackgroundProminence: Hashable, Sendable { case standard, increased }
extension EnvironmentValues {
    public var backgroundProminence: BackgroundProminence { get { told("backgroundProminence") ?? .standard } set { self[told: "backgroundProminence"] = [newValue] } }
    public var backgroundMaterial: Material? { get { told("backgroundMaterial") } set { self[told: "backgroundMaterial"] = newValue.map { [$0] } } }
    /// Nobody films this screen or looks at it from elsewhere.
    public var isSceneCaptured: Bool { get { told("sceneCaptured") ?? false } set { self[told: "sceneCaptured"] = [newValue] } }
    /// Of a screen that is always on, and dim while nobody looks: no iPhone without its lock shows an app so.
    public var isLuminanceReduced: Bool { get { told("luminanceReduced") ?? false } set { self[told: "luminanceReduced"] = [newValue] } }
    public var appearsActive: Bool { get { told("appearsActive") ?? true } set { self[told: "appearsActive"] = [newValue] } }
}

// MARK: What moves

/// The older way to a modifier that is on its way between two values
@MainActor @preconcurrency public protocol AnimatableModifier: Animatable, ViewModifier {}

// MARK: Previews, which only Xcode shows

public struct PreviewModifierContent: View { public var body: some View { EmptyView() } }
@MainActor @preconcurrency public protocol PreviewModifier {
    associatedtype Context = Void
    associatedtype Body: View
    typealias Content = PreviewModifierContent
    static func makeSharedContext() async throws -> Context
    @ViewBuilder func body(content: Content, context: Context) -> Body
}
extension PreviewModifier where Context == Void { public static func makeSharedContext() async throws {} }
extension PreviewTrait where T == Preview.ViewTraits { @MainActor @preconcurrency public static func modifier(_ m: some PreviewModifier) -> PreviewTrait { PreviewTrait() } }

// MARK: Said of a dialog, a field or a text, and seen elsewhere only

/// How words are chosen that are the last of a line or the first of the next: an iPhone has no caret that would say so.
public enum TextSelectionAffinity: Equatable, Hashable, Sendable { case automatic, upstream, downstream }
extension EnvironmentValues { public var textSelectionAffinity: TextSelectionAffinity { get { told("textSelectionAffinity") ?? .automatic } set { self[told: "textSelectionAffinity"] = [newValue] } } }
extension View {
    /// A Mac's and a watch's alerts have a picture and a box to tick "don't ask again"; an iPhone's have neither.
    public nonisolated func dialogIcon(_ i: Image?) -> some View { self }
    public nonisolated func dialogSuppressionToggle(_ k: LocalizedStringKey, isSuppressed: Binding<Bool>) -> some View { self }
    @_disfavoredOverload public nonisolated func dialogSuppressionToggle<S: StringProtocol>(_ s: S, isSuppressed: Binding<Bool>) -> some View { self }
    public nonisolated func dialogSuppressionToggle(_ t: Text, isSuppressed: Binding<Bool>) -> some View { self }
    public nonisolated func dialogSuppressionToggle(isSuppressed: Binding<Bool>) -> some View { self }
    public nonisolated func textSelectionAffinity(_ a: TextSelectionAffinity) -> some View { kept("textSelectionAffinity", a) }
    /// The button over chosen words that leads to Writing Tools, which no simulator has
    public nonisolated func writingToolsAffordanceVisibility(_ v: Visibility) -> some View { self }
    /// The bar that finds words in an editor. Until somebody asks for it there is nothing to see.
    public nonisolated func findNavigator(isPresented: Binding<Bool>) -> some View { onChange(of: isPresented.wrappedValue, initial: true) { _, on in if on { unready("the bar that finds words in a text") } } }
    public nonisolated func findDisabled(_ d: Bool = true) -> some View { self }
    public nonisolated func replaceDisabled(_ d: Bool = true) -> some View { self }
}

// MARK: Glass that comes and goes

/// How a piece of glass joins the others of its container, and leaves them
public struct GlassEffectTransition: Sendable { let own: Int; public static let identity = Self(own: 0), matchedGeometry = Self(own: 1), materialize = Self(own: 2) }
extension View {
    public nonisolated func glassEffectTransition(_ t: GlassEffectTransition) -> some View { kept("glassTransition", t) }
}
