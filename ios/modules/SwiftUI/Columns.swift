import UIKit

// NavigationSplitView. On a phone its columns are screens of one stack: what is chosen in one leads to the next.

public struct NavigationSplitViewColumn: Hashable, Sendable {
    let own: Int
    public static let sidebar = Self(own: 0), content = Self(own: 1), detail = Self(own: 2)
}
public struct NavigationSplitViewVisibility: Equatable, Hashable, Codable, Sendable {
    let own: Int
    public static let detailOnly = Self(own: 1), doubleColumn = Self(own: 2), all = Self(own: 3), automatic = Self(own: 0)
}
@MainActor @preconcurrency public protocol NavigationSplitViewStyle {
    associatedtype Body: View
    typealias Configuration = NavigationSplitViewStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
/// The view itself, for a style of an app to put something around what a style of the system makes of it
public struct NavigationSplitViewStyleConfiguration { let own: AnyView }
private protocol SystemSplits {}
public struct AutomaticNavigationSplitViewStyle: NavigationSplitViewStyle, SystemSplits { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.own } }
public struct BalancedNavigationSplitViewStyle: NavigationSplitViewStyle, SystemSplits { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.own } }
public struct ProminentDetailNavigationSplitViewStyle: NavigationSplitViewStyle, SystemSplits { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.own } }
extension NavigationSplitViewStyle where Self == AutomaticNavigationSplitViewStyle { public nonisolated static var automatic: Self { Self() } }
extension NavigationSplitViewStyle where Self == BalancedNavigationSplitViewStyle { public nonisolated static var balanced: Self { Self() } }
extension NavigationSplitViewStyle where Self == ProminentDetailNavigationSplitViewStyle { public nonisolated static var prominentDetail: Self { Self() } }
extension View {
    public nonisolated func navigationSplitViewStyle<S: NavigationSplitViewStyle>(_ s: S) -> some View { kept("navigationSplitViewStyle", s) }
    /// How wide a column is: one that fills the screen is as wide as that.
    public nonisolated func navigationSplitViewColumnWidth(_ w: CGFloat) -> some View { kept("navigationSplitViewColumnWidth", w) }
    public nonisolated func navigationSplitViewColumnWidth(min: CGFloat? = nil, ideal: CGFloat, max: CGFloat? = nil) -> some View { kept("navigationSplitViewColumnWidth", ideal) }
}

/// The columns after the first, and which of them the app wants to be seen.
struct Columns {
    let rest: [any View], prefers: Binding<NavigationSplitViewColumn>?, seen: Binding<NavigationSplitViewVisibility>?
    func name(_ i: Int) -> NavigationSplitViewColumn { i == 0 ? .sidebar : i == rest.count ? .detail : .content }
    func at(_ c: NavigationSplitViewColumn) -> Int { c == .sidebar ? 0 : c == .detail ? rest.count : 1 }
}
public struct NavigationSplitView<Sidebar: View, Content: View, Detail: View>: Basic { let sidebar: Sidebar, columns: Columns }
extension NavigationSplitView {
    private nonisolated init(_ s: Sidebar, _ c: Content, _ d: Detail, _ seen: Binding<NavigationSplitViewVisibility>?, _ prefers: Binding<NavigationSplitViewColumn>?) { (sidebar, columns) = (s, Columns(rest: [c, d], prefers: prefers, seen: seen)) }
    public nonisolated init(@ViewBuilder sidebar: () -> Sidebar, @ViewBuilder content: () -> Content, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), content(), detail(), nil, nil) }
    public nonisolated init(columnVisibility: Binding<NavigationSplitViewVisibility>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder content: () -> Content, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), content(), detail(), columnVisibility, nil) }
    public nonisolated init(preferredCompactColumn: Binding<NavigationSplitViewColumn>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder content: () -> Content, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), content(), detail(), nil, preferredCompactColumn) }
    public nonisolated init(columnVisibility: Binding<NavigationSplitViewVisibility>, preferredCompactColumn: Binding<NavigationSplitViewColumn>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder content: () -> Content, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), content(), detail(), columnVisibility, preferredCompactColumn) }
}
extension NavigationSplitView where Content == EmptyView {
    private nonisolated init(_ s: Sidebar, _ d: Detail, _ seen: Binding<NavigationSplitViewVisibility>?, _ prefers: Binding<NavigationSplitViewColumn>?) { (sidebar, columns) = (s, Columns(rest: [d], prefers: prefers, seen: seen)) }
    public nonisolated init(@ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), detail(), nil, nil) }
    public nonisolated init(columnVisibility: Binding<NavigationSplitViewVisibility>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), detail(), columnVisibility, nil) }
    public nonisolated init(preferredCompactColumn: Binding<NavigationSplitViewColumn>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), detail(), nil, preferredCompactColumn) }
    public nonisolated init(columnVisibility: Binding<NavigationSplitViewVisibility>, preferredCompactColumn: Binding<NavigationSplitViewColumn>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), detail(), columnVisibility, preferredCompactColumn) }
}
extension NavigationSplitView: Grown {
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node {
        if let s = env.told["navigationSplitViewStyle"]?.first as? any NavigationSplitViewStyle, !(s is any SystemSplits) { return PassNode<Self>(up, host, env) { v, _ in made(s, AnyView(v)) } }
        return StackNode<Sidebar>(Self.self, up, host, env) { let v = $0 as! Self; return NavigationStack<NavigationPath, Sidebar>(content: v.sidebar, way: nil, columns: v.columns) }
    }
    private static func made<S: NavigationSplitViewStyle>(_ s: S, _ own: AnyView) -> any View { Styled(kind: "navigationSplitViewStyle", style: s) { $0.makeBody(configuration: NavigationSplitViewStyleConfiguration(own: own)) } }
}

/// What a stack has over its first screen: a stack in a column puts that into the one of the columns.
@MainActor protocol Flows: Navigates { var steps: [Step] { get } }
struct Step { let id: AnyHashable, env: EnvironmentValues, to: (any View)?, value: AnyHashable? }
/// The stack that the columns are screens of.
@MainActor protocol Splits: Navigates {
    /// Something in a column was chosen, or a stack in one has other screens.
    func stepped()
    func chose(in l: ListNode)
}
extension Node {
    /// The columns that it is in one of, if nothing with screens of its own is between them.
    var split: (any Splits)? { (env.told["column"]?.first as? WeakNode)?.node as? any Splits }
    /// The first list in a screen whose choice leads somewhere.
    var chooser: ListNode? {
        if let l = self as? ListNode, l.choice != nil, split != nil { return l }
        for k in kids where (self as? any Covers)?.covers(k) != true { if let l = k.chooser { return l } }
        return nil
    }
    /// The first stack in a column that puts its screens into that of the columns.
    var flow: (any Flows)? {
        if let s = self as? any Flows, split != nil { return s }
        for k in kids where (self as? any Covers)?.covers(k) != true { if let s = k.flow { return s } }
        return nil
    }
}
/// What is chosen in the columns, and how many of them that shows.
struct Chosen { var deep = 0, last: [Int: Set<AnyHashable>] = [:], prefers: NavigationSplitViewColumn? }
