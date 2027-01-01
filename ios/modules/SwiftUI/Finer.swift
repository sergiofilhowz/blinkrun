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

// MARK: The environment

public enum ContentSizeCategory: Hashable, CaseIterable, Sendable {
    case extraSmall, small, medium, large, extraLarge, extraExtraLarge, extraExtraExtraLarge, accessibilityMedium, accessibilityLarge, accessibilityExtraLarge, accessibilityExtraExtraLarge, accessibilityExtraExtraExtraLarge
    public init?(_ c: UIContentSizeCategory) { guard let i = UIContentSizeCategory.all.firstIndex(of: c) else { return nil }; self = Self.allCases[i] }
    private var place: Int { Self.allCases.firstIndex(of: self)! }
    public var isAccessibilityCategory: Bool { self >= .accessibilityMedium }
    public static func < (a: Self, b: Self) -> Bool { a.place < b.place }
    public static func <= (a: Self, b: Self) -> Bool { a.place <= b.place }
    public static func > (a: Self, b: Self) -> Bool { a.place > b.place }
    public static func >= (a: Self, b: Self) -> Bool { a.place >= b.place }
    fileprivate init(_ s: DynamicTypeSize) { self = Self.allCases[s.rawValue] }
    fileprivate var size: DynamicTypeSize { DynamicTypeSize(rawValue: place)! }
}
extension UIContentSizeCategory { public init(_ c: ContentSizeCategory?) { self.init(c?.size) } }
/// How much what lies behind something stands out, as a row's that is chosen.
public enum BackgroundProminence: Hashable, Sendable { case standard, increased }
extension EnvironmentValues {
    /// The older name of `dynamicTypeSize`
    public var sizeCategory: ContentSizeCategory { get { ContentSizeCategory(dynamicTypeSize) } set { dynamicTypeSize = newValue.size } }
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
