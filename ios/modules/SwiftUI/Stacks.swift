// What came before NavigationStack and NavigationSplitView, and is still in many apps.

/// On a phone it is a stack with the first of its views; what else it has is for wider screens.
public struct NavigationView<Content: View>: Basic { let content: Content; public nonisolated init(@ViewBuilder content: () -> Content) { self.content = content() } }
@MainActor @preconcurrency public protocol NavigationViewStyle {}
public struct DefaultNavigationViewStyle: NavigationViewStyle { public nonisolated init() {} }
public struct StackNavigationViewStyle: NavigationViewStyle { public nonisolated init() {} }
public struct ColumnNavigationViewStyle: NavigationViewStyle { nonisolated init() {} }
public struct DoubleColumnNavigationViewStyle: NavigationViewStyle { public nonisolated init() {} }
extension NavigationViewStyle where Self == DefaultNavigationViewStyle { public nonisolated static var automatic: Self { Self() } }
extension NavigationViewStyle where Self == StackNavigationViewStyle { public nonisolated static var stack: Self { Self() } }
extension NavigationViewStyle where Self == ColumnNavigationViewStyle { public nonisolated static var columns: Self { Self() } }
extension View { public nonisolated func navigationViewStyle<S: NavigationViewStyle>(_ s: S) -> some View { kept("navigationViewStyle", s is StackNavigationViewStyle) } }
extension NavigationView: Made { func made(_ n: Node) -> some View { NavigationStack { AnyView(firstOf(content)) }.kept("oldStack", n.env.told("navigationViewStyle") == true) } }

/// The first of some views that are written one after the other.
@MainActor private func firstOf(_ v: any View) -> any View {
    guard let all = v as? any Together, let one = all.first else { return v }
    return firstOf(one)
}
protocol Together { var first: (any View)? { get } }
extension TupleView: Together { var first: (any View)? { Mirror(reflecting: value).children.lazy.compactMap { $0.value as? any View }.first } }
