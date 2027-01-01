@_spi(Modules) import SwiftUI

// A widget's view, in an app or in a picture that a test takes of it.

public struct WidgetRenderingMode: Hashable, Sendable, CustomStringConvertible { public let description: String; public static let fullColor = Self(description: "fullColor"), accented = Self(description: "accented"), vibrant = Self(description: "vibrant") }
public struct WidgetAccentedRenderingMode: Hashable, Sendable { let name: String; public static let accented = Self(name: "accented"), desaturated = Self(name: "desaturated"), accentedDesaturated = Self(name: "accentedDesaturated"), fullColor = Self(name: "fullColor") }
private struct FamilyKey: EnvironmentKey { static let defaultValue = WidgetFamily.systemMedium }
private struct ModeKey: EnvironmentKey { static let defaultValue = WidgetRenderingMode.fullColor }
private struct BackKey: EnvironmentKey { static let defaultValue = true }
private struct MarginsKey: EnvironmentKey { static let defaultValue = EdgeInsets() }
private struct ActivityKey: EnvironmentKey { static let defaultValue = ActivityFamily.medium }
extension EnvironmentValues {
    public internal(set) var widgetFamily: WidgetFamily { get { self[FamilyKey.self] } set { self[FamilyKey.self] = newValue } }
    public var widgetRenderingMode: WidgetRenderingMode { get { self[ModeKey.self] } set { self[ModeKey.self] = newValue } }
    public internal(set) var showsWidgetContainerBackground: Bool { get { self[BackKey.self] } set { self[BackKey.self] = newValue } }
    public internal(set) var widgetContentMargins: EdgeInsets { get { self[MarginsKey.self] } set { self[MarginsKey.self] = newValue } }
    public var showsWidgetLabel: Bool { false }
    public var activityFamily: ActivityFamily { get { self[ActivityKey.self] } set { self[ActivityKey.self] = newValue } }
    public var isActivityFullscreen: Bool { false }
    public var levelOfDetail: LevelOfDetail { .default }
}
public struct LevelOfDetail: Hashable, Sendable { let own: Int; public static let `default` = Self(own: 0), simplified = Self(own: 1) }
extension ContainerBackgroundPlacement { public static let widget = Self(named: "widget") }
extension View {
    public nonisolated func widgetURL(_ u: URL?) -> some View { self }
    public nonisolated func widgetAccentable(_ b: Bool = true) -> some View { self }
    public nonisolated func widgetLabel(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func widgetLabel(_ s: some StringProtocol) -> some View { self }
    public nonisolated func widgetLabel(@ViewBuilder label: () -> some View) -> some View { self }
    public nonisolated func widgetCurvesContent(_ b: Bool = true) -> some View { self }
    public nonisolated func activityBackgroundTint(_ c: Color?) -> some View { self }
    public nonisolated func activitySystemActionForegroundColor(_ c: Color?) -> some View { self }
    public nonisolated func dynamicIsland(verticalPlacement: DynamicIslandExpandedRegionVerticalPlacement) -> some View { self }
    public nonisolated func previewContext(_ c: WidgetPreviewContext) -> some View { Framed(content: self, family: c.family) }
}
extension Image { public nonisolated func widgetAccentedRenderingMode(_ m: WidgetAccentedRenderingMode?) -> Image { self } }
public struct AccessoryWidgetBackground: View { public nonisolated init() {}; public var body: some View { Rectangle().fill(.primary.opacity(0.15)) } }
public struct AccessoryWidgetGroup<Label: View, Content: View>: View {
    let label: Label, content: Content
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.label, self.content) = (label(), content()) }
    public init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) where Label == Text { (label, self.content) = (Text(k), content()) }
    public var body: some View { VStack { label; HStack { content } } }
}
/// What a preview, or a picture in a test, shows a widget's view as.
public struct WidgetPreviewContext: Sendable { let family: WidgetFamily; public init(family: WidgetFamily) { self.family = family } }
private struct Framed<Content: View>: View {
    let content: Content, family: WidgetFamily
    @State private var back: [(at: ContainerBackgroundPlacement, view: AnyView)] = []
    private var margin: CGFloat { family.isSmallAndPlain ? 0 : 16 }
    var body: some View {
        content.padding(margin).frame(width: family.size.width, height: family.size.height)
            .backgroundPreferenceValue(_ContainerBackgrounds.self) { all in ZStack { Color(uiColor: .systemBackground).opacity(family.isSmallAndPlain ? 0 : 1); ForEach(all.indices, id: \.self) { i in if all[i].at == .widget { all[i].view } } } }
            .clipShape(.rect(cornerRadius: family.isSmallAndPlain ? 0 : 22, style: .continuous))
            .environment(\.widgetFamily, family).environment(\.widgetContentMargins, EdgeInsets(top: margin, leading: margin, bottom: margin, trailing: margin))
    }
}

// MARK: The island around the camera

public struct DynamicIslandExpandedRegionVerticalPlacement: Hashable, Sendable { let own: Int; public static let `default` = Self(own: 0), belowIfTooWide = Self(own: 1) }
public struct DynamicIslandExpandedRegionPosition: Hashable, Sendable { let own: Int; public static let leading = Self(own: 0), trailing = Self(own: 1), center = Self(own: 2), bottom = Self(own: 3) }
public struct DynamicIslandExpandedRegion<Content: View> { public init(_ p: DynamicIslandExpandedRegionPosition, priority: Double = 0, @ViewBuilder content: () -> Content) {} }
public struct DynamicIslandExpandedContent<Content> {}
@resultBuilder public struct DynamicIslandExpandedContentBuilder {
    public static func buildExpression<C: View>(_ r: DynamicIslandExpandedRegion<C>) -> DynamicIslandExpandedRegion<C> { r }
    public static func buildBlock<each C: View>(_ r: repeat DynamicIslandExpandedRegion<each C>) -> DynamicIslandExpandedContent<Void> { DynamicIslandExpandedContent() }
}
public struct DynamicIslandMode: Hashable, Sendable { let own: Int; public static let expanded = Self(own: 0), compactLeading = Self(own: 1), compactTrailing = Self(own: 2), minimal = Self(own: 3) }
public struct DynamicIsland {
    public init<E, L: View, T: View, M: View>(@DynamicIslandExpandedContentBuilder expanded: @escaping () -> DynamicIslandExpandedContent<E>, @ViewBuilder compactLeading: @escaping () -> L, @ViewBuilder compactTrailing: @escaping () -> T, @ViewBuilder minimal: @escaping () -> M) {}
    public func widgetURL(_ u: URL?) -> Self { self }
    public func keylineTint(_ c: Color?) -> Self { self }
    public func contentMargins(_ e: Edge.Set = .all, _ n: CGFloat, for: DynamicIslandMode) -> Self { self }
}
