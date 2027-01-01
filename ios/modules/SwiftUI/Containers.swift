// What is behind a whole container: a screen of a navigation, a widget, a shop. Who draws the container asks for it.

public struct ContainerBackgroundPlacement: Hashable, Sendable {
    let name: String
    @_spi(Modules) public nonisolated init(named: String) { name = named }
    public static let navigation = Self(named: "navigation"), navigationSplitView = Self(named: "navigationSplitView"), tabView = Self(named: "tabView")
}
@_spi(Modules) public struct _ContainerBackgrounds: PreferenceKey {
    public static var defaultValue: [(at: ContainerBackgroundPlacement, view: AnyView)] { [] }
    public static func reduce(value: inout [(at: ContainerBackgroundPlacement, view: AnyView)], nextValue: () -> [(at: ContainerBackgroundPlacement, view: AnyView)]) { value += nextValue() }
}
private struct Behind<Content: View, Back: View>: View {
    let content: Content, back: Back, at: ContainerBackgroundPlacement
    var body: some View {
        if at == .navigation || at == .navigationSplitView { content.frame(maxWidth: .infinity, maxHeight: .infinity).background { back.ignoresSafeArea() } } else { content.transformPreference(_ContainerBackgrounds.self) { $0.append((at, AnyView(back))) } }
    }
}
extension View {
    public nonisolated func containerBackground<S: ShapeStyle>(_ s: S, for p: ContainerBackgroundPlacement) -> some View { Behind(content: self, back: Rectangle().fill(s), at: p) }
    public nonisolated func containerBackground<V: View>(for p: ContainerBackgroundPlacement, alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { Behind(content: self, back: ZStack(alignment: alignment) { content() }, at: p) }
}
