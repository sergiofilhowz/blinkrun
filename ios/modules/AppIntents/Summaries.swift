import Foundation

// How Shortcuts writes an intent in one sentence, and what somebody says to Siri for it.

public protocol ParameterSummary {}
extension Never: ParameterSummary {}
public struct ParameterSummaryString<Intent: AppIntent>: ExpressibleByStringInterpolation, Sendable {
    public struct StringInterpolation: StringInterpolationProtocol {
        var text = ""
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ s: String) { text += s }
        public mutating func appendInterpolation<V>(_ p: KeyPath<Intent, IntentParameter<V>>) { text += "${…}" }
        public mutating func appendInterpolation<V, W>(_ p: KeyPath<Intent, IntentParameter<V>>, _ q: KeyPath<V, W>) { text += "${…}" }
    }
    let text: String
    public init(stringLiteral s: String) { text = s }
    public init(stringInterpolation s: StringInterpolation) { text = s.text }
}
@resultBuilder public struct ParameterSummaryKeyPathsBuilder<Intent: AppIntent> {
    public static func buildExpression<V>(_ p: KeyPath<Intent, IntentParameter<V>>) -> PartialKeyPath<Intent> { p }
    public static func buildBlock(_ p: PartialKeyPath<Intent>...) -> [PartialKeyPath<Intent>] { p }
}
@resultBuilder public struct ParameterSummaryBuilder<Intent: AppIntent> {
    public static func buildExpression<S: ParameterSummary>(_ s: S) -> S { s }
    public static func buildBlock<S: ParameterSummary>(_ s: S) -> S { s }
}
public struct IntentParameterSummary<Intent: AppIntent>: ParameterSummary {
    let text: String
    public init(_ s: ParameterSummaryString<Intent>, table: String? = nil) { text = s.text }
    public init(_ s: ParameterSummaryString<Intent>, table: String? = nil, @ParameterSummaryKeyPathsBuilder<Intent> _ more: () -> [PartialKeyPath<Intent>]) { text = s.text }
    public init(@ParameterSummaryKeyPathsBuilder<Intent> _ more: () -> [PartialKeyPath<Intent>]) { text = "" }
}
public enum ComparisonOperator: Sendable { case equalTo, notEqualTo, lessThan, lessThanOrEqualTo, greaterThan, greaterThanOrEqualTo, oneOf, hasAnyValue, hasNoValue }
public struct ParameterSummaryWhenCondition<Intent: AppIntent, A: ParameterSummary, B: ParameterSummary>: ParameterSummary {
    public init<V>(_ p: KeyPath<Intent, IntentParameter<V>>, _ o: ComparisonOperator, _ v: V, @ParameterSummaryBuilder<Intent> _ then: () -> A, @ParameterSummaryBuilder<Intent> otherwise: () -> B) {}
    public init<V>(_ p: KeyPath<Intent, IntentParameter<V>>, _ o: ComparisonOperator, _ v: [V], @ParameterSummaryBuilder<Intent> _ then: () -> A, @ParameterSummaryBuilder<Intent> otherwise: () -> B) {}
    public init<V>(_ p: KeyPath<Intent, IntentParameter<V>>, _ o: ComparisonOperator, @ParameterSummaryBuilder<Intent> _ then: () -> A, @ParameterSummaryBuilder<Intent> otherwise: () -> B) {}
}
public struct ParameterSummarySwitchCondition<Intent: AppIntent, V, C>: ParameterSummary { public init(_ p: KeyPath<Intent, IntentParameter<V>>, @ParameterSummaryCaseBuilder<Intent, V> _ cases: () -> C) {} }
public protocol ParameterSummaryCase {}
public struct ParameterSummaryCaseCondition<Intent: AppIntent, V, S: ParameterSummary>: ParameterSummaryCase { public init(_ v: V, @ParameterSummaryBuilder<Intent> _ s: () -> S) {}; public init(_ v: [V], @ParameterSummaryBuilder<Intent> _ s: () -> S) {} }
public struct ParameterSummaryDefaultCaseCondition<Intent: AppIntent, S: ParameterSummary>: ParameterSummaryCase { public init(@ParameterSummaryBuilder<Intent> _ s: () -> S) {} }
@resultBuilder public struct ParameterSummaryCaseBuilder<Intent: AppIntent, V> { public static func buildBlock<each C: ParameterSummaryCase>(_ c: repeat each C) -> (repeat each C) { (repeat each c) } }
extension AppIntent {
    public typealias Summary = IntentParameterSummary<Self>
    public typealias When<A: ParameterSummary, B: ParameterSummary> = ParameterSummaryWhenCondition<Self, A, B>
    public typealias Switch<V, C> = ParameterSummarySwitchCondition<Self, V, C>
    public typealias Case<V, S: ParameterSummary> = ParameterSummaryCaseCondition<Self, V, S>
    public typealias DefaultCase<S: ParameterSummary> = ParameterSummaryDefaultCaseCondition<Self, S>
}

// MARK: Shortcuts that are there without anybody making them

public enum AppShortcutPhraseToken: Sendable { case applicationName }
public struct AppShortcutPhrase<Intent: AppIntent>: ExpressibleByStringInterpolation, Sendable {
    public struct StringInterpolation: StringInterpolationProtocol {
        var text = ""
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ s: String) { text += s }
        public mutating func appendInterpolation(_ t: AppShortcutPhraseToken) { text += Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "" }
        public mutating func appendInterpolation<V>(_ p: KeyPath<Intent, IntentParameter<V>>) { text += "…" }
    }
    let text: String
    public init(stringLiteral s: String) { text = s }
    public init(stringInterpolation s: StringInterpolation) { text = s.text }
}
public struct AppShortcut: Sendable {
    let phrases: [String]
    public init<I: AppIntent>(intent: I, phrases p: [AppShortcutPhrase<I>]) { phrases = p.map(\.text) }
    public init<I: AppIntent>(intent: I, phrases p: [AppShortcutPhrase<I>], shortTitle: LocalizedStringResource, systemImageName: String) { phrases = p.map(\.text) }
    public init<I: AppIntent, V>(intent: I, phrases p: [AppShortcutPhrase<I>], shortTitle: LocalizedStringResource, systemImageName: String, parameterPresentation: AppShortcutParameterPresentation<I, V>) { phrases = p.map(\.text) }
}
public struct AppShortcutParameterPresentation<Intent: AppIntent, Value>: Sendable { public init(for: KeyPath<Intent, IntentParameter<Value>>, summary: ParameterSummaryString<Intent>, optionsCollections: () -> Any) {} }
@resultBuilder public struct AppShortcutsBuilder {
    public static func buildExpression(_ s: AppShortcut) -> [AppShortcut] { [s] }
    public static func buildBlock(_ s: [AppShortcut]...) -> [AppShortcut] { s.flatMap { $0 } }
    public static func buildOptional(_ s: [AppShortcut]?) -> [AppShortcut] { s ?? [] }
    public static func buildEither(first s: [AppShortcut]) -> [AppShortcut] { s }
    public static func buildEither(second s: [AppShortcut]) -> [AppShortcut] { s }
    public static func buildLimitedAvailability(_ s: [AppShortcut]) -> [AppShortcut] { s }
}
public protocol AppShortcutsProvider { @AppShortcutsBuilder static var appShortcuts: [AppShortcut] { get }; static var shortcutTileColor: ShortcutTileColor { get }; static var negativePhrases: [NegativeAppShortcutPhrase] { get } }
extension AppShortcutsProvider { public static var shortcutTileColor: ShortcutTileColor { .blue }; public static var negativePhrases: [NegativeAppShortcutPhrase] { [] }; public static func updateAppShortcutParameters() {} }
public struct NegativeAppShortcutPhrase: ExpressibleByStringLiteral, Sendable { public init(stringLiteral s: String) {} }
public enum ShortcutTileColor: Hashable, Sendable { case red, orange, tangerine, yellow, lime, teal, lightBlue, blue, navy, grape, purple, pink, grayBrown, grayGreen, grayBlue }
public protocol AppIntentsPackage { static var includedPackages: [any AppIntentsPackage.Type] { get } }
extension AppIntentsPackage { public static var includedPackages: [any AppIntentsPackage.Type] { [] } }
