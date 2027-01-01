import Foundation
@_spi(Modules) import UIKit

// What an app says for larger screens, of which a phone shows little or nothing, and how a sheet shares the screen with what is under it.

// MARK: Sheets

/// How large a sheet wants to be. On a phone it is as wide as the screen and as high as its detents, whatever is said here.
@MainActor @preconcurrency public protocol PresentationSizing { func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize }
public struct PresentationSizingRoot { let fits: (ProposedViewSize) -> CGSize; public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { fits(p) } }
public struct PresentationSizingContext {}
public struct AutomaticPresentationSizing: PresentationSizing { public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize { .unspecified } }
public struct FittedPresentationSizing: PresentationSizing { public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize { ProposedViewSize(root.sizeThatFits(.unspecified)) } }
public struct FormPresentationSizing: PresentationSizing { public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize { ProposedViewSize(width: 540, height: 620) } }
public struct PagePresentationSizing: PresentationSizing { public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize { ProposedViewSize(width: 712, height: 944) } }
struct PartlySizing<S: PresentationSizing>: PresentationSizing {
    let own: S, across: Bool, up: Bool
    func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        let p = own.proposedSize(for: root, context: context), s = root.sizeThatFits(p)
        return ProposedViewSize(width: across ? s.width : p.width, height: up ? s.height : p.height)
    }
}
extension PresentationSizing {
    public func fitted(horizontal: Bool, vertical: Bool) -> some PresentationSizing { PartlySizing(own: self, across: horizontal, up: vertical) }
    public func sticky(horizontal: Bool = false, vertical: Bool = false) -> some PresentationSizing { self }
}
extension PresentationSizing where Self == AutomaticPresentationSizing { public static var automatic: Self { Self() } }
extension PresentationSizing where Self == FittedPresentationSizing { public static var fitted: Self { Self() } }
extension PresentationSizing where Self == FormPresentationSizing { public static var form: Self { Self() } }
extension PresentationSizing where Self == PagePresentationSizing { public static var page: Self { Self() } }

/// Who gets a finger that moves over what is in a sheet, before that is all open.
public struct PresentationContentInteraction: Equatable, Sendable { let own: Int; public static let automatic = Self(own: 0), resizes = Self(own: 1), scrolls = Self(own: 2) }
/// Whether a finger reaches what is beside a sheet.
public struct PresentationBackgroundInteraction: Sendable {
    /// The highest detent at which it does; nothing: at none.
    let most: PresentationDetent?
    public static let automatic = Self(most: nil), enabled = Self(most: .large), disabled = Self(most: nil)
    public static func enabled(upThrough d: PresentationDetent) -> Self { Self(most: d) }
}
extension View {
    public nonisolated func presentationSizing(_ s: some PresentationSizing) -> some View { kept("presentationSizing") }
    public nonisolated func presentationContentInteraction(_ i: PresentationContentInteraction) -> some View { kept("presentationContentInteraction", i) }
    public nonisolated func presentationBackgroundInteraction(_ i: PresentationBackgroundInteraction) -> some View { kept("presentationBackgroundInteraction", i) }
    /// Beside the screen where there is room for it, which a phone hasn't: there it is a sheet.
    public nonisolated func inspector<V: View>(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> V) -> some View { sheet(isPresented: isPresented, content: content) }
    public nonisolated func inspectorColumnWidth(_ w: CGFloat) -> some View { kept("inspectorColumnWidth") }
    public nonisolated func inspectorColumnWidth(min: CGFloat? = nil, ideal: CGFloat, max: CGFloat? = nil) -> some View { kept("inspectorColumnWidth") }
}

// MARK: Tabs of larger screens

/// Tabs that belong together: a sidebar shows them under a header, a row of tabs one after the other.
public struct TabSection<Header, Content, Footer>: TabContent, Basic { let content: Content }
extension TabSection: Made where Content: View { func made(_ n: Node) -> some View { content } }
extension TabSection where Header: View, Content: View, Footer == EmptyView {
    public nonisolated init(@TabContentBuilder content: () -> Content, @ViewBuilder header: () -> Header) { self.content = content() }
}
extension TabSection where Header == EmptyView, Content: View, Footer == EmptyView { public nonisolated init(@TabContentBuilder content: () -> Content) { self.content = content() } }
extension TabSection where Header == Text, Content: View, Footer == EmptyView {
    public nonisolated init(_ k: LocalizedStringKey, @TabContentBuilder content: () -> Content) { self.content = content() }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @TabContentBuilder content: () -> Content) { self.content = content() }
}
public struct SidebarAdaptableTabViewStyle: TabViewStyle { public nonisolated init() {} }
public struct TabBarOnlyTabViewStyle: TabViewStyle { public nonisolated init() {} }
extension TabViewStyle where Self == SidebarAdaptableTabViewStyle { public nonisolated static var sidebarAdaptable: Self { Self() } }
extension TabViewStyle where Self == TabBarOnlyTabViewStyle { public nonisolated static var tabBarOnly: Self { Self() } }
public struct TabCustomizationBehavior: Equatable, Sendable { let own: Int; public static let automatic = Self(own: 0), reorderable = Self(own: 1), disabled = Self(own: 2) }
public struct AdaptableTabBarPlacement: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), tabBar = Self(own: 1), sidebar = Self(own: 2) }
public struct TabPlacement: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), pinned = Self(own: 1), sidebarOnly = Self(own: 2) }
/// What a person changed of the sidebar. On a phone there is none, and it stays as it was read.
public struct TabViewCustomization: Codable, Equatable, Sendable {
    public struct TabCustomization: Equatable, Sendable { public var tabBarVisibility: Visibility = .automatic, sidebarVisibility: Visibility = .automatic }
    public struct SectionCustomization: Equatable, Sendable { public var tabOrder: [String]? { nil } }
    private var tabs: [String: [Int]] = [:]
    private static let order: [Visibility] = [.automatic, .visible, .hidden]
    public init() {}
    public subscript(tab id: String) -> TabCustomization {
        get { let n = tabs[id] ?? [0, 0]; return TabCustomization(tabBarVisibility: Self.order[n[0]], sidebarVisibility: Self.order[n[1]]) }
        set { tabs[id] = [Self.order.firstIndex(of: newValue.tabBarVisibility)!, Self.order.firstIndex(of: newValue.sidebarVisibility)!] }
    }
    public subscript(section id: String) -> SectionCustomization { SectionCustomization() }
    public mutating func resetTabOrder() {}
    public mutating func resetVisibility() { tabs = [:] }
}
extension TabContent {
    public nonisolated func customizationID(_ s: String) -> some TabContent { self }
    public nonisolated func customizationBehavior(_ b: TabCustomizationBehavior, for all: AdaptableTabBarPlacement...) -> some TabContent { self }
    public nonisolated func defaultVisibility(_ v: Visibility, for all: AdaptableTabBarPlacement...) -> some TabContent { self }
    public nonisolated func sectionActions<V: View>(@ViewBuilder content: () -> V) -> some TabContent { self }
    public nonisolated func hidden(_ off: Bool = true) -> some TabContent { HiddenTab(own: off ? nil : self) }
}
/// Where what an app puts over the row of tabs is: over it, or beside what is left of it.
public enum TabViewBottomAccessoryPlacement: Hashable, Sendable { case inline, expanded }
extension EnvironmentValues { public internal(set) var tabViewBottomAccessoryPlacement: TabViewBottomAccessoryPlacement? { get { told("accessoryPlacement") } set { self[told: "accessoryPlacement"] = newValue.map { [$0] } } } }
extension View {
    public nonisolated func tabViewBottomAccessory<C: View>(@ViewBuilder content: () -> C) -> some View { let c = content(); return kept("tabAccessory", c) }
    public nonisolated func tabViewBottomAccessory<C: View>(isEnabled: Bool, @ViewBuilder content: () -> C) -> some View { let c = content(); return kept("tabAccessory", isEnabled ? c as Any : Optional<Never>.none as Any) }
}
/// Whether the row of tabs makes room as one scrolls.
public struct TabBarMinimizeBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), never = Self(own: 1), onScrollDown = Self(own: 2), onScrollUp = Self(own: 3) }
extension View { @ViewBuilder public nonisolated func tabBarMinimizeBehavior(_ b: TabBarMinimizeBehavior) -> some View { if b.own < 2 { self } else { kept("tabBarMinimizeBehavior", b) } } }
struct HiddenTab<C: View>: TabContent { let own: C?; var body: some View { if let own { own } } }
extension View {
    public nonisolated func tabViewCustomization(_ b: Binding<TabViewCustomization>?) -> some View { self }
    public nonisolated func tabViewSidebarHeader<V: View>(@ViewBuilder content: () -> V) -> some View { self }
    public nonisolated func tabViewSidebarFooter<V: View>(@ViewBuilder content: () -> V) -> some View { self }
    public nonisolated func tabViewSidebarBottomBar<V: View>(@ViewBuilder content: () -> V) -> some View { self }
    /// Keys of a keyboard that hangs on the phone: nobody presses one here.
    public nonisolated func onModifierKeysChanged(mask: EventModifiers = .all, initial: Bool = true, _ f: @escaping (EventModifiers, EventModifiers) -> Void) -> some View { onAppear { if initial { f([], []) } } }
}

// MARK: The room of a scene

public struct ScenePadding: Equatable, Sendable { let own: Int; public static let minimum = Self(own: 0); @available(iOS, unavailable) public static let navigationBar = Self(own: 1) }
extension View {
    public nonisolated func scenePadding(_ e: Edge.Set = .all) -> some View { padding(e, 16) }
    public nonisolated func scenePadding(_ p: ScenePadding, edges: Edge.Set = .all) -> some View { padding(edges, 16) }
}
