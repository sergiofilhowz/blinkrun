@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// More of what a view can ask about where it is: how what scrolls there behaves, what a tab bar or a toolbar around it is
// like. Much of it is the same for every view on a phone.

private nonisolated(unsafe) let keys = (
    across: OwnKey(ScrollIndicatorVisibility.automatic), down: OwnKey(ScrollIndicatorVisibility.automatic), keyboard: OwnKey(ScrollDismissesKeyboardMode.automatic), backAcross: OwnKey(ScrollBounceBehavior.automatic), backDown: OwnKey(ScrollBounceBehavior.automatic),
    focus: OwnKey(true), group: OwnKey(false), reduced: OwnKey(false), sparing: OwnKey(false), bar: OwnKey(TabBarPlacement?.none)
)
extension EnvironmentValues {
    public var horizontalScrollIndicatorVisibility: ScrollIndicatorVisibility { get { self[own: keys.across] } set { self[own: keys.across] = newValue } }
    public var verticalScrollIndicatorVisibility: ScrollIndicatorVisibility { get { self[own: keys.down] } set { self[own: keys.down] = newValue } }
    public var scrollDismissesKeyboardMode: ScrollDismissesKeyboardMode { get { self[own: keys.keyboard] } set { self[own: keys.keyboard] = newValue } }
    public var horizontalScrollBounceBehavior: ScrollBounceBehavior { get { self[own: keys.backAcross] } set { self[own: keys.backAcross] = newValue } }
    public var verticalScrollBounceBehavior: ScrollBounceBehavior { get { self[own: keys.backDown] } set { self[own: keys.backDown] = newValue } }
    public var isFocusEffectEnabled: Bool { get { self[own: keys.focus] } set { self[own: keys.focus] = newValue } }
    public var contentTransitionAddsDrawingGroup: Bool { get { self[own: keys.group] } set { self[own: keys.group] = newValue } }
    /// The pictures of a widget come less often. An app's own screen isn't one.
    public var isActivityUpdateReduced: Bool { get { self[own: keys.reduced] } set { self[own: keys.reduced] = newValue } }
    public var systemPrefersReducedResourceUsage: Bool { get { self[own: keys.sparing] } set { self[own: keys.sparing] = newValue } }
    /// Rows of a sidebar have this one size but on a Mac, whatever is set.
    public var sidebarRowSize: SidebarRowSize { get { .medium } set {} }
    public internal(set) var tabBarPlacement: TabBarPlacement? { get { self[own: keys.bar] } set { self[own: keys.bar] = newValue } }
    /// Sections of tabs show in a sidebar, and a phone has none.
    public var isTabBarShowingSections: Bool { false }
    public var isTabViewSidebarAvailable: Bool { false }
    public var toolbarLabelStyle: ToolbarLabelStyle? { nil }
    /// A toolbar stands at the side on no phone.
    public var toolbarVerticalEdge: HorizontalEdge? { nil }
    public var supportsRemoteScenes: Bool { false }
}
public enum SidebarRowSize: Hashable, Sendable { case small, medium, large }
public struct TabBarPlacement: Hashable, Sendable {
    let own: Int
    public static let bottomBar = Self(own: 0), topBar = Self(own: 1), sidebar = Self(own: 2), pageIndicator = Self(own: 3), ornament = Self(own: 4)
}
public struct ToolbarLabelStyle: Equatable, Sendable {
    let own: Int
    public static var automatic: Self { Self(own: 0) }
    public static var titleAndIcon: Self { Self(own: 1) }
    public static var titleOnly: Self { Self(own: 2) }
    public static var iconOnly: Self { Self(own: 3) }
}

// MARK: What only other machines do
//
// A phone shows one window, which nobody resizes, moves or names, and its tabs are at the bottom. Apple's has all of these
// there too, and does nothing for them.

public struct WindowToolbarFullScreenVisibility: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), visible = Self(own: 1), onHover = Self(own: 2) }
public struct DismissBehavior: Equatable, Sendable { let own: Int; public static let interactive = Self(own: 0), destructive = Self(own: 1) }
public struct PresentationPlacement: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), leading = Self(own: 1), trailing = Self(own: 2), center = Self(own: 3) }
public struct HandGestureShortcut: Hashable, Sendable { let own: Int; public static let primaryAction = Self(own: 0) }
public struct ScrollContentOffsetAdjustmentBehavior: Equatable, Sendable { let own: Int; public static var automatic: Self { Self(own: 0) }; public static var disabled: Self { Self(own: 1) } }
public enum HorizontalDirection: Int8, CaseIterable, Sendable {
    case leading, trailing
    public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public init(_ d: HorizontalDirection) { rawValue = 1 << d.rawValue }; public static let leading = Self(.leading), trailing = Self(.trailing), all: Self = [.leading, .trailing] }
}
public enum VerticalDirection: Int8, CaseIterable, Sendable {
    case up, down
    public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public init(_ d: VerticalDirection) { rawValue = 1 << d.rawValue }; public static let up = Self(.up), down = Self(.down), all: Self = [.up, .down] }
}
extension View {
    public nonisolated func windowToolbarFullScreenVisibility(_ v: WindowToolbarFullScreenVisibility) -> some View { self }
    public nonisolated func allowsWindowActivationEvents() -> some View { self }
    public nonisolated func allowsWindowActivationEvents(_ v: Bool?) -> some View { self }
    public nonisolated func defaultAdaptableTabBarPlacement(_ p: AdaptableTabBarPlacement = .automatic) -> some View { self }
    public nonisolated func defaultTabBarPlacement(_ p: AdaptableTabBarPlacement) -> some View { self }
    /// A sheet is as wide as the phone: it has no side to stand at.
    public nonisolated func presentationPlacement(_ p: PresentationPlacement) -> some View { self }
    public nonisolated func onInteractiveResizeChange(_ f: @escaping (Bool) -> Void) -> some View { self }
    /// Typing a row's first letters chooses it on a Mac.
    public nonisolated func typeSelectEquivalent(_ t: Text?) -> some View { self }
    public nonisolated func typeSelectEquivalent(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func typeSelectEquivalent(_ k: LocalizedStringResource) -> some View { self }
    @_disfavoredOverload public nonisolated func typeSelectEquivalent<S: StringProtocol>(_ s: S) -> some View { self }
    /// Two fingers of the hand that wears a watch.
    public nonisolated func handGestureShortcut(_ s: HandGestureShortcut, isEnabled: Bool = true) -> some View { self }
    /// A name for what measures how an app is used, on watches and in its own records.
    public nonisolated func interactionActivityTrackingTag(_ t: String) -> some View { self }
}
extension Transaction {
    private enum Leaves: TransactionKey { static let defaultValue = DismissBehavior.interactive }
    private enum Runs: TransactionKey { static let defaultValue = false }
    public var dismissBehavior: DismissBehavior { get { self[Leaves.self] } set { self[Leaves.self] = newValue } }
    /// What glides goes on doing so where it is put
    public var scrollPositionUpdatePreservesVelocity: Bool { get { self[Runs.self] } set { if newValue { unready("scrollPositionUpdatePreservesVelocity") as Void }; self[Runs.self] = newValue } }
}
