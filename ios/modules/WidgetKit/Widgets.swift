@_exported import Foundation
import SwiftUI
import AppIntents

// What an app's widgets are written with. There is no Home Screen here to put them on, so no extension is run; an app that wants its
// widgets drawn anew goes on, and a test can draw a widget's view as large as it would be.

@_foreign public enum WidgetFamily: Int, CaseIterable, Sendable, Codable, CustomStringConvertible, CustomDebugStringConvertible {
    case systemSmall, systemMedium, systemLarge, systemExtraLarge, systemExtraLargePortrait, accessoryCircular, accessoryRectangular, accessoryInline
    public var description: String { switch self { case .systemSmall: "systemSmall"; case .systemMedium: "systemMedium"; case .systemLarge: "systemLarge"; case .systemExtraLarge: "systemExtraLarge"; case .systemExtraLargePortrait: "systemExtraLargePortrait"; case .accessoryCircular: "accessoryCircular"; case .accessoryRectangular: "accessoryRectangular"; case .accessoryInline: "accessoryInline" } }
    public var debugDescription: String { description }
    /// On a phone of 402 by 874 points: as Apple's table for it says
    var size: CGSize {
        switch self {
        case .systemSmall: CGSize(width: 170, height: 170)
        case .systemMedium: CGSize(width: 364, height: 170)
        case .systemLarge: CGSize(width: 364, height: 382)
        case .systemExtraLarge: CGSize(width: 715, height: 330)
        case .systemExtraLargePortrait: CGSize(width: 364, height: 760)
        case .accessoryCircular: CGSize(width: 76, height: 76)
        case .accessoryRectangular: CGSize(width: 172, height: 76)
        case .accessoryInline: CGSize(width: 257, height: 26)
        }
    }
    var isSmallAndPlain: Bool { self == .accessoryCircular || self == .accessoryRectangular || self == .accessoryInline }
}

@MainActor @preconcurrency public protocol Widget { associatedtype Body: WidgetConfiguration; @MainActor @preconcurrency init(); @MainActor @preconcurrency var body: Self.Body { get } }
@MainActor @preconcurrency public protocol WidgetBundle { associatedtype Body: Widget; @MainActor @preconcurrency init(); @WidgetBundleBuilder @MainActor @preconcurrency var body: Self.Body { get } }
extension Widget { @MainActor public static func main() { unready("a widget by itself: there is no Home Screen") } }
extension WidgetBundle { @MainActor public static func main() { unready("widgets by themselves: there is no Home Screen") } }
@MainActor @preconcurrency public protocol WidgetConfiguration { associatedtype Body: WidgetConfiguration; @MainActor @preconcurrency var body: Self.Body { get } }
extension Never: WidgetConfiguration {}
extension WidgetConfiguration where Body == Never { public var body: Never { unready("the body of \(Self.self)") } }
public struct EmptyWidgetConfiguration: WidgetConfiguration { public typealias Body = Never; public nonisolated init() {} }
public struct _ManyWidgets: Widget { public nonisolated init() {}; public var body: some WidgetConfiguration { EmptyWidgetConfiguration() } }
@resultBuilder public struct WidgetBundleBuilder {
    public static func buildExpression<W: Widget>(_ w: W) -> W { w }
    public static func buildExpression<W: ControlWidget>(_ w: W) -> some Widget { _ManyWidgets() }
    public static func buildBlock() -> _ManyWidgets { _ManyWidgets() }
    public static func buildBlock<W: Widget>(_ w: W) -> W { w }
    public static func buildBlock<each W: Widget>(_ w: repeat each W) -> _ManyWidgets { _ManyWidgets() }
    public static func buildOptional(_ w: (any Widget)?) -> _ManyWidgets { _ManyWidgets() }
    public static func buildLimitedAvailability(_ w: any Widget) -> _ManyWidgets { _ManyWidgets() }
}

// MARK: When it shows what

public struct TimelineEntryRelevance: Hashable, Codable, Sendable { public var score: Float, duration: TimeInterval; public init(score: Float, duration: TimeInterval = 0) { (self.score, self.duration) = (score, duration) } }
public protocol TimelineEntry { var date: Date { get }; var relevance: TimelineEntryRelevance? { get } }
extension TimelineEntry { public var relevance: TimelineEntryRelevance? { nil } }
public struct TimelineReloadPolicy: Equatable, Sendable { let own: Int, date: Date?; public static let atEnd = Self(own: 0, date: nil), never = Self(own: 1, date: nil); public static func after(_ d: Date) -> Self { Self(own: 2, date: d) } }
public struct Timeline<EntryType: TimelineEntry> { public let entries: [EntryType], policy: TimelineReloadPolicy; public init(entries: [EntryType], policy: TimelineReloadPolicy) { (self.entries, self.policy) = (entries, policy) } }
extension Timeline: Sendable where EntryType: Sendable {}
public struct TimelineProviderContext { public struct EnvironmentVariants { public subscript<V>(k: WritableKeyPath<EnvironmentValues, V>) -> [V]? { nil } }; public let environmentVariants = EnvironmentVariants(), family: WidgetFamily, isPreview: Bool, displaySize: CGSize }
public protocol TimelineProvider { associatedtype Entry: TimelineEntry; typealias Context = TimelineProviderContext; func placeholder(in context: Context) -> Entry; func getSnapshot(in context: Context, completion: @escaping @Sendable (Entry) -> Void); func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<Entry>) -> Void); func relevances() async -> WidgetRelevances<Void> }
extension TimelineProvider { public func relevances() async -> WidgetRelevances<Void> { WidgetRelevances([]) } }
public protocol AppIntentTimelineProvider: Sendable { associatedtype Entry: TimelineEntry; associatedtype Intent: WidgetConfigurationIntent; typealias Context = TimelineProviderContext; func placeholder(in context: Context) -> Entry; func snapshot(for configuration: Intent, in context: Context) async -> Entry; func timeline(for configuration: Intent, in context: Context) async -> Timeline<Entry>; func recommendations() -> [AppIntentRecommendation<Intent>]; func relevances() async -> WidgetRelevances<Intent>; func relevance() async -> WidgetRelevance<Intent> }
extension AppIntentTimelineProvider { public func recommendations() -> [AppIntentRecommendation<Intent>] { [] }; public func relevances() async -> WidgetRelevances<Intent> { WidgetRelevances([]) }; public func relevance() async -> WidgetRelevance<Intent> { WidgetRelevance([]) } }
public struct AppIntentRecommendation<Intent: WidgetConfigurationIntent> { public init(intent: Intent, description: some StringProtocol) {}; public init(intent: Intent, description: LocalizedStringKey) {}; public init(intent: Intent, description: Text) {} }
public struct WidgetRelevances<C> { public init(_ a: [WidgetRelevanceAttribute<C>]) {} }
public struct WidgetRelevance<C> { public init(_ a: [WidgetRelevanceAttribute<C>]) {} }
public struct WidgetRelevanceAttribute<C> { public init(configuration: C, context: RelevantContext) {}; public init(configuration: C, group: WidgetRelevanceGroup) {}; public init(context: RelevantContext) where C == Void {} }
public struct WidgetRelevanceGroup: Sendable { public static let automatic = Self(), ungrouped = Self(); public static func named(_ s: String) -> Self { Self() } }
public struct RelevantContext: Sendable { public static func date(_ d: Date) -> Self { Self() }; public static func date(interval: DateInterval) -> Self { Self() }; public static func date(from: Date, to: Date) -> Self { Self() }; public static func date(range: ClosedRange<Date>) -> Self { Self() } }

// MARK: What kinds there are

public struct StaticConfiguration<Content: View>: WidgetConfiguration { public typealias Body = Never; public nonisolated init<P: TimelineProvider>(kind: String, provider: P, @ViewBuilder content: @escaping (P.Entry) -> Content) {} }
public struct AppIntentConfiguration<Intent: WidgetConfigurationIntent, Content: View>: WidgetConfiguration { public typealias Body = Never; public nonisolated init<P: AppIntentTimelineProvider>(kind: String, intent: Intent.Type = Intent.self, provider: P, @ViewBuilder content: @escaping (P.Entry) -> Content) where P.Intent == Intent {} }
public struct RelevanceConfiguration<Content: View>: WidgetConfiguration { public typealias Body = Never }
public struct _ChangedWidget<W>: WidgetConfiguration { public typealias Body = Never; let own: W }
extension WidgetConfiguration {
    public nonisolated func configurationDisplayName(_ k: LocalizedStringKey) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func configurationDisplayName(_ t: Text) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    @_disfavoredOverload public nonisolated func configurationDisplayName(_ s: some StringProtocol) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func description(_ k: LocalizedStringKey) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func description(_ t: Text) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    @_disfavoredOverload public nonisolated func description(_ s: some StringProtocol) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func supportedFamilies(_ f: [WidgetFamily]) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func contentMarginsDisabled() -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func containerBackgroundRemovable(_ b: Bool = true) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func disfavoredLocations(_ l: [WidgetLocation], for: [WidgetFamily]) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func promptsForUserConfiguration() -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func onBackgroundURLSessionEvents(matching: String? = nil, _ f: @escaping (String, @escaping () -> Void) -> Void) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func supplementalActivityFamilies(_ f: [ActivityFamily]) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func associatedKind(_ k: String) -> some WidgetConfiguration { _ChangedWidget(own: self) }
    public nonisolated func supportedMountingStyles(_ s: [WidgetMountingStyle]) -> some WidgetConfiguration { _ChangedWidget(own: self) }
}
public struct WidgetLocation: Hashable, Sendable { let name: String; public static let standBy = Self(name: "standBy"), homeScreen = Self(name: "homeScreen"), lockScreen = Self(name: "lockScreen"), carPlay = Self(name: "carPlay"), iPhoneWidgetsOnMac = Self(name: "iPhoneWidgetsOnMac") }
public struct WidgetMountingStyle: Hashable, Sendable { let name: String; public static let elevated = Self(name: "elevated"), recessed = Self(name: "recessed") }
public enum ActivityFamily: Hashable, Sendable, CaseIterable { case small, medium }

// MARK: Controls of the Control Center

@MainActor @preconcurrency public protocol ControlWidget { associatedtype Body: ControlWidgetConfiguration; @MainActor @preconcurrency init(); @MainActor @preconcurrency var body: Self.Body { get } }
extension ControlWidget { @MainActor public static func main() { unready("a control by itself: there is no Control Center") } }
@MainActor @preconcurrency public protocol ControlWidgetConfiguration {}
public protocol ControlWidgetTemplate {}
@resultBuilder public struct ControlWidgetTemplateBuilder { public static func buildBlock<T: ControlWidgetTemplate>(_ t: T) -> T { t } }
public struct StaticControlConfiguration<Content>: ControlWidgetConfiguration { public nonisolated init(kind: String, @ControlWidgetTemplateBuilder content: @escaping () -> Content) {}; public nonisolated init<P: ControlValueProvider>(kind: String, provider: P, @ControlWidgetTemplateBuilder content: @escaping (P.Value) -> Content) {} }
public struct AppIntentControlConfiguration<Intent: ControlConfigurationIntent, Content>: ControlWidgetConfiguration { public nonisolated init(kind: String, intent: Intent.Type = Intent.self, @ControlWidgetTemplateBuilder content: @escaping (Intent) -> Content) {}; public nonisolated init<P: AppIntentControlValueProvider>(kind: String, intent: Intent.Type = Intent.self, provider: P, @ControlWidgetTemplateBuilder content: @escaping (P.Value) -> Content) where P.Configuration == Intent {} }
public protocol ControlValueProvider { associatedtype Value; var previewValue: Value { get }; func currentValue() async throws -> Value }
public protocol AppIntentControlValueProvider { associatedtype Value; associatedtype Configuration: ControlConfigurationIntent; func previewValue(configuration: Configuration) -> Value; func currentValue(configuration: Configuration) async throws -> Value }
public struct ControlWidgetButton<Label: View, Action: AppIntent>: ControlWidgetTemplate { public init(action: Action, @ViewBuilder label: () -> Label) {}; public init<A: View>(action: Action, @ViewBuilder label: () -> Label, @ViewBuilder actionLabel: @escaping (Bool) -> A) {}; public init(_ k: LocalizedStringKey, action: Action, @ViewBuilder label: () -> Label) {} }
public struct ControlWidgetToggle<Label: View, Value: View, Action: SetValueIntent>: ControlWidgetTemplate {
    public init(isOn: Bool, action: Action, @ViewBuilder label: () -> Label, @ViewBuilder valueLabel: @escaping (Bool) -> Value) {}
    public init(_ k: LocalizedStringKey, isOn: Bool, action: Action, @ViewBuilder valueLabel: @escaping (Bool) -> Value) where Label == Text {}
    @_disfavoredOverload public init(_ s: some StringProtocol, isOn: Bool, action: Action, @ViewBuilder valueLabel: @escaping (Bool) -> Value) where Label == Text {}
}
extension ControlWidgetConfiguration { public nonisolated func displayName(_ r: LocalizedStringResource) -> some ControlWidgetConfiguration { _ChangedControl() }; public nonisolated func description(_ r: LocalizedStringResource) -> some ControlWidgetConfiguration { _ChangedControl() }; public nonisolated func promptsForUserConfiguration() -> some ControlWidgetConfiguration { _ChangedControl() } }
public struct _ChangedControl: ControlWidgetConfiguration { nonisolated init() {} }
extension ControlWidgetTemplate { public func tint(_ c: Color?) -> some ControlWidgetTemplate { _ChangedTemplate() }; public func disabled(_ b: Bool) -> some ControlWidgetTemplate { _ChangedTemplate() } }
public struct _ChangedTemplate: ControlWidgetTemplate {}
public final class ControlCenter: Sendable { public static let shared = ControlCenter(); public func reloadAllControls() {}; public func reloadControls(ofKind: String) {}; public func currentControls() async throws -> [ControlInfo] { [] } }
public struct ControlInfo: Hashable, Sendable { public let kind: String }

// MARK: What the app says to its widgets

public struct WidgetInfo: Hashable, Identifiable, Sendable { public let kind: String, family: WidgetFamily; public var id: Self { self }; public func widgetConfigurationIntent<I: WidgetConfigurationIntent>(of: I.Type = I.self) -> I? { nil } }
/// Nobody has put a widget of it anywhere.
public final class WidgetCenter: @unchecked Sendable {
    public static let shared = WidgetCenter()
    public func reloadAllTimelines() {}
    public func reloadTimelines(ofKind: String) {}
    public func invalidateConfigurationRecommendations() {}
    public func invalidateRelevance(ofKind: String) {}
    public func getCurrentConfigurations(_ f: @escaping (Result<[WidgetInfo], any Error>) -> Void) { DispatchQueue.global().async { f(.success([])) } }
    public func currentConfigurations() async throws -> [WidgetInfo] { [] }
}
public enum WidgetUserInfoKey { public static let kind = "WGWidgetUserInfoKeyKind", family = "WGWidgetUserInfoKeyFamily", activityID = "WGWidgetUserInfoKeyActivityID" }
