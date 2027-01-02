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
/// A picture and the words beside it.
struct Pair: Made {
    let icon: LabelStyleConfiguration.Icon, title: LabelStyleConfiguration.Title
    func made(_ n: Node) -> some View { HStack(alignment: VerticalAlignment(FirstMiddle.self), spacing: n.env.labelIconToTitleSpacing) { if let w = n.env.labelReservedIconWidth { icon.frame(width: w) } else { icon }; title } }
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
