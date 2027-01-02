import Foundation
@_spi(Modules) import SwiftUI

// What an app can do for who asks from outside: Siri, Shortcuts, a widget. Nobody asks from there here; the app's own buttons, its widgets
// in a test and its tests do, and then the intent does it in this process.

public protocol PersistentlyIdentifiable { static var persistentIdentifier: String { get } }
extension PersistentlyIdentifiable { public static var persistentIdentifier: String { String(describing: Self.self) } }
public protocol AppIntent: PersistentlyIdentifiable, Sendable {
    associatedtype PerformResult: IntentResult
    associatedtype SummaryContent: ParameterSummary = Never
    static var title: LocalizedStringResource { get }
    static var description: IntentDescription? { get }
    static var openAppWhenRun: Bool { get }
    static var isDiscoverable: Bool { get }
    static var authenticationPolicy: IntentAuthenticationPolicy { get }
    static var supportedModes: IntentModes { get }
    @ParameterSummaryBuilder<Self> static var parameterSummary: SummaryContent { get }
    init()
    func perform() async throws -> PerformResult
}
extension AppIntent {
    public typealias Parameter = IntentParameter
    public typealias Dependency = AppDependency
    public static var description: IntentDescription? { nil }
    public static var openAppWhenRun: Bool { false }
    public static var isDiscoverable: Bool { true }
    public static var authenticationPolicy: IntentAuthenticationPolicy { .alwaysAllowed }
    public static var supportedModes: IntentModes { openAppWhenRun ? .foreground : .background }
    public var systemContext: IntentSystemContext { IntentSystemContext() }
    @discardableResult public func callAsFunction(donate: Bool = true) async throws -> PerformResult { try await perform() }
    @discardableResult public func donate() async throws -> IntentDonationIdentifier { IntentDonationIdentifier() }
    @discardableResult public func donate(result: some IntentResult) async throws -> IntentDonationIdentifier { IntentDonationIdentifier() }
    /// Siri would ask; nobody answers here, and who can't be asked says no.
    public func requestConfirmation() async throws { _noted("AppIntents: nobody is there to confirm what an intent asks"); throw AppIntentError.Unrecoverable.notAllowed }
    public func requestConfirmation(actionName: ConfirmationActionName = .continue, dialog: IntentDialog? = nil, showDialogAsPrompt: Bool = true) async throws { try await requestConfirmation() }
    public func requestConfirmation<R: IntentResult>(result: R, confirmationActionName: ConfirmationActionName = .continue, showPrompt: Bool = true) async throws { try await requestConfirmation() }
    public func requestConfirmation(actionName: ConfirmationActionName = .continue, dialog: IntentDialog? = nil, showDialogAsPrompt: Bool = true, @ViewBuilder content: () -> some View) async throws { try await requestConfirmation() }
    public func requestChoice(between: [IntentChoiceOption], dialog: IntentDialog? = nil) async throws -> IntentChoiceOption { _noted("AppIntents: nobody is there to choose what an intent asks"); throw AppIntentError.Unrecoverable.notAllowed }
    public func continueInForeground(_ dialog: IntentDialog? = nil, alwaysConfirm: Bool = true) async throws {}
    public func needsToContinueInForegroundError(_ dialog: IntentDialog? = nil, alwaysConfirm: Bool = true) -> any Error { AppIntentError.Unrecoverable.notAllowed }
}
extension AppIntent where SummaryContent == Never { public static var parameterSummary: Never { unready("the summary of an intent that has none") } }
public struct IntentSystemContext: Sendable { public let preciseTimestamp: Date? = nil }
public struct IntentDonationIdentifier: Hashable, Sendable { let own = UUID() }
public final class IntentDonationManager: Sendable { public static let shared = IntentDonationManager(); @discardableResult public func donate(intent: some AppIntent) async throws -> IntentDonationIdentifier { IntentDonationIdentifier() }; @discardableResult public func donate(intent: some AppIntent, result: some IntentResult) async throws -> IntentDonationIdentifier { IntentDonationIdentifier() }; public func deleteDonations(matching: IntentDonationMatchingPredicate) async throws {} }
public struct IntentDonationMatchingPredicate: Sendable { public static func donationIdentifiers(_ i: [IntentDonationIdentifier]) -> Self { Self() }; public static func intentType(_ t: any AppIntent.Type) -> Self { Self() } }
public struct IntentChoiceOption: Hashable, Sendable { public enum Style: Hashable, Sendable { case `default`, destructive, cancel }; public let title: LocalizedStringResource, style: Style; public init(title: LocalizedStringResource, style: Style = .default) { (self.title, self.style) = (title, style) }; public static var cancel: Self { Self(title: "Cancel", style: .cancel) }; public static func == (a: Self, b: Self) -> Bool { String(localized: a.title) == String(localized: b.title) && a.style == b.style }; public func hash(into h: inout Hasher) { h.combine(String(localized: title)) } }
public enum IntentAuthenticationPolicy: Hashable, Sendable { case alwaysAllowed, requiresAuthentication, requiresLocalDeviceAuthentication }
public struct IntentModes: OptionSet, Sendable { public enum ForegroundMode: Sendable { case immediate, deferred, dynamic }; public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let background = Self(rawValue: 1), foreground = Self(rawValue: 2); public static func foreground(_ m: ForegroundMode) -> Self { foreground } }
public struct ConfirmationActionName: Hashable, Sendable { let name: String; private static func of(_ s: String) -> Self { Self(name: s) }; public static let `continue` = of("continue"), add = of("add"), book = of("book"), buy = of("buy"), call = of("call"), checkIn = of("checkIn"), create = of("create"), `do` = of("do"), download = of("download"), filter = of("filter"), find = of("find"), get = of("get"), go = of("go"), log = of("log"), open = of("open"), order = of("order"), pay = of("pay"), play = of("play"), post = of("post"), request = of("request"), run = of("run"), search = of("search"), send = of("send"), set = of("set"), share = of("share"), start = of("start"), toggle = of("toggle"), turnOff = of("turnOff"), turnOn = of("turnOn"), view = of("view"); public static func custom(acceptLabel: LocalizedStringResource, acceptAlternatives: [LocalizedStringResource] = [], denyLabel: LocalizedStringResource, denyAlternatives: [LocalizedStringResource] = [], destructive: Bool = false) -> Self { of("custom") } }

public protocol OpenIntent: AppIntent { associatedtype Value; var target: Value { get set } }
extension OpenIntent { public static var openAppWhenRun: Bool { true } }
public protocol SystemIntent: AppIntent {}
public protocol DeleteIntent: SystemIntent { associatedtype Entity; var entities: [Entity] { get set } }
public protocol ShowInAppSearchResultsIntent: SystemIntent {}
public protocol URLRepresentableIntent: AppIntent {}
/// What it opens, a view of the app shows: `onAppIntentExecution` hears of it, and by itself it does nothing more.
public protocol TargetContentProvidingIntent: AppIntent {}
extension TargetContentProvidingIntent { public func perform() async throws -> some IntentResult { IntentResultContainer<Never, Never, Never, Never>() } }
public protocol SetValueIntent: SystemIntent { associatedtype ValueType; var value: ValueType { get set } }
public protocol LiveActivityIntent: SystemIntent {}
public protocol LiveActivityStartingIntent: LiveActivityIntent {}
public protocol AudioPlaybackIntent: SystemIntent {}
public protocol AudioStartingIntent: SystemIntent {}
public protocol AudioRecordingIntent: SystemIntent {}
public protocol CameraCaptureIntent: SystemIntent {}
public protocol ForegroundContinuableIntent: SystemIntent {}
extension ForegroundContinuableIntent { public func needsToContinueInForegroundError(_ dialog: IntentDialog? = nil, continuation: (@MainActor () -> Void)? = nil) -> any Error { AppIntentError.Unrecoverable.notAllowed }; public func requestToContinueInForeground(_ dialog: IntentDialog? = nil) async throws {} }
public protocol ProgressReportingIntent: AppIntent { var progress: Progress { get } }
extension ProgressReportingIntent { public var progress: Progress { Progress(totalUnitCount: 100) } }
public protocol CustomIntentMigratedAppIntent: AppIntent { static var intentClassName: String { get } }
public protocol PredictableIntent: AppIntent {}
public protocol SnippetIntent: AppIntent {}
extension SnippetIntent { public static func reload() {} }
public protocol UndoableIntent: AppIntent {}
extension UndoableIntent { public var undoManager: UndoManager? { nil } }
public protocol WidgetConfigurationIntent: SystemIntent {}
extension WidgetConfigurationIntent { public func perform() async throws -> some IntentResult { IntentResultContainer<Never, Never, Never, Never>() } }
public protocol ControlConfigurationIntent: SystemIntent {}
extension ControlConfigurationIntent { public func perform() async throws -> some IntentResult { IntentResultContainer<Never, Never, Never, Never>() } }
public protocol SetFocusFilterIntent: SystemIntent {}
public struct OpenURLIntent: AppIntent { public static let title: LocalizedStringResource = "Open URL"; public var url: URL; public init() { url = URL(fileURLWithPath: "/") }; public init(_ u: URL) { url = u }; public func perform() async throws -> some IntentResult { let u = url; await MainActor.run { UIApplication.shared.open(u) }; return IntentResultContainer<Never, Never, Never, Never>() } }

// MARK: What it gives

public protocol IntentResult: Sendable {}
public protocol ReturnsValue<Value>: IntentResult { associatedtype Value; var value: Value? { get } }
public protocol ProvidesDialog: IntentResult { var dialog: IntentDialog? { get } }
public protocol ShowsSnippetView: IntentResult {}
public protocol ShowsSnippetIntent: IntentResult {}
public protocol OpensIntent: IntentResult {}
extension Never: IntentResult {}
public struct IntentResultContainer<Value, Opens, Snippet, Dialog>: IntentResult, @unchecked Sendable {
    public private(set) var value: Value?, opensIntent: Opens?, view: Snippet?, dialogue: IntentDialog?
    public init() {}
    fileprivate init(value: Value? = nil, opens: Opens? = nil, view: Snippet? = nil, dialog: IntentDialog? = nil) { (self.value, opensIntent, self.view, dialogue) = (value, opens, view, dialog) }
}
extension IntentResultContainer: ReturnsValue {}
extension IntentResultContainer: ProvidesDialog where Dialog == IntentDialog { public var dialog: IntentDialog? { dialogue } }
extension IntentResultContainer: ShowsSnippetView where Snippet: View {}
extension IntentResultContainer: ShowsSnippetIntent where Snippet: AppIntent {}
extension IntentResultContainer: OpensIntent where Opens: AppIntent {}
extension IntentResult {
    public static func result() -> Self where Self == IntentResultContainer<Never, Never, Never, Never> { Self() }
    public static func result<V>(value: V) -> Self where Self == IntentResultContainer<V, Never, Never, Never> { Self(value: value) }
    public static func result(dialog: IntentDialog) -> Self where Self == IntentResultContainer<Never, Never, Never, IntentDialog> { Self(dialog: dialog) }
    public static func result<V>(value: V, dialog: IntentDialog) -> Self where Self == IntentResultContainer<V, Never, Never, IntentDialog> { Self(value: value, dialog: dialog) }
    public static func result<S: View>(@ViewBuilder content: () -> S) -> Self where Self == IntentResultContainer<Never, Never, S, Never> { Self(view: content()) }
    public static func result<S: View>(view: S) -> Self where Self == IntentResultContainer<Never, Never, S, Never> { Self(view: view) }
    public static func result<S: View>(dialog: IntentDialog, @ViewBuilder content: () -> S) -> Self where Self == IntentResultContainer<Never, Never, S, IntentDialog> { Self(view: content(), dialog: dialog) }
    public static func result<S: View>(dialog: IntentDialog, view: S) -> Self where Self == IntentResultContainer<Never, Never, S, IntentDialog> { Self(view: view, dialog: dialog) }
    public static func result<V, S: View>(value: V, @ViewBuilder content: () -> S) -> Self where Self == IntentResultContainer<V, Never, S, Never> { Self(value: value, view: content()) }
    public static func result<V, S: View>(value: V, view: S) -> Self where Self == IntentResultContainer<V, Never, S, Never> { Self(value: value, view: view) }
    public static func result<V, S: View>(value: V, dialog: IntentDialog, @ViewBuilder content: () -> S) -> Self where Self == IntentResultContainer<V, Never, S, IntentDialog> { Self(value: value, view: content(), dialog: dialog) }
    public static func result<V, S: View>(value: V, dialog: IntentDialog, view: S) -> Self where Self == IntentResultContainer<V, Never, S, IntentDialog> { Self(value: value, view: view, dialog: dialog) }
    public static func result<O: AppIntent>(opensIntent: O) -> Self where Self == IntentResultContainer<Never, O, Never, Never> { Self(opens: opensIntent) }
    public static func result<O: AppIntent>(opensIntent: O, dialog: IntentDialog) -> Self where Self == IntentResultContainer<Never, O, Never, IntentDialog> { Self(opens: opensIntent, dialog: dialog) }
    public static func result<V, O: AppIntent>(value: V, opensIntent: O) -> Self where Self == IntentResultContainer<V, O, Never, Never> { Self(value: value, opens: opensIntent) }
    public static func result<V, O: AppIntent>(value: V, opensIntent: O, dialog: IntentDialog) -> Self where Self == IntentResultContainer<V, O, Never, IntentDialog> { Self(value: value, opens: opensIntent, dialog: dialog) }
}
public enum AppIntentError: Error, CustomLocalizedStringResourceConvertible {
    case restartPerform
    public var localizedStringResource: LocalizedStringResource { "The action must be started again." }
    public enum Unrecoverable: Error, CustomLocalizedStringResourceConvertible, Sendable { case entityNotFound, featureCurrentlyRestricted, notAllowed, unknown, userCancelled; public var localizedStringResource: LocalizedStringResource { "The action couldn’t be completed." } }
    public enum PermissionRequired: Error, Sendable { case bluetooth, location, microphone, camera, photos }
    public enum UserActionRequired: Error, Sendable { case accountSetup, confirmation, disambiguation, signin, subscription }
}

// MARK: What it is given

/// A value that the app, a widget's settings or Siri puts there; what has none and no default is asked for.
@propertyWrapper public final class IntentParameter<Value>: @unchecked Sendable {
    private var value: Value?
    public let title: LocalizedStringResource?, description: LocalizedStringResource?
    fileprivate init(_ t: LocalizedStringResource?, _ d: LocalizedStringResource?, _ v: Value?) { (title, description, value) = (t, d, v) }
    private static var none: Value? { (Value.self as? any ExpressibleByNilLiteral.Type).flatMap { $0.init(nilLiteral: ()) as? Value } }
    public var wrappedValue: Value {
        get { guard let v = value ?? Self.none else { fatalError("The parameter “\(title.map { String(localized: $0) } ?? "")” of this intent was read and nobody has given it a value") }; return v }
        set { value = newValue }
    }
    public var projectedValue: IntentParameter<Value> { self }
    public var hasValue: Bool { value != nil }
    public func requestValue(_ dialog: IntentDialog? = nil) async throws -> Value { throw needsValueError(dialog) }
    public func needsValueError(_ dialog: IntentDialog? = nil) -> any Error { _noted("AppIntents: nobody is there to say what an intent asks"); return AppIntentError.UserActionRequired.disambiguation }
    public func requestDisambiguation(among: [Value], dialog: IntentDialog? = nil) async throws -> Value { throw needsValueError(dialog) }
    public func needsDisambiguationError(among: [Value], dialog: IntentDialog? = nil) -> any Error { needsValueError(dialog) }
    public func requestConfirmation(for: Value, dialog: IntentDialog? = nil) async throws -> Bool { throw needsValueError(dialog) }
}
extension IntentParameter {
    public enum ControlStyle: Sendable { case field, stepper, slider }
    public enum DateKind: Sendable { case date, time, dateTime }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
    public convenience init(description: LocalizedStringResource? = nil, default v: Value? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(nil, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default, optionsProvider: some DynamicOptionsProvider) { self.init(title, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default, query: some EntityQuery) { self.init(title, description, nil) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, controlStyle: ControlStyle = .field, inclusiveRange: (Value, Value)? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, kind: DateKind, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, inputOptions: String.IntentInputOptions, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, displayName: Bool.IntentDisplayName, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, supportedTypeIdentifiers: [String], requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, supportedContentTypes: [UTType], requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, size: IntentCollectionSize, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
    public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default v: Value? = nil, size: [IntentWidgetFamily: Int], requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(title, description, v) }
}
public enum InputConnectionBehavior: Sendable { case `default`, never, connectToPreviousIntentResult }
public struct IntentCollectionSize: ExpressibleByIntegerLiteral, Sendable { public init(integerLiteral: Int) {}; public init(min: Int, max: Int) {} }
public enum IntentWidgetFamily: Hashable, Sendable { case systemSmall, systemMedium, systemLarge, systemExtraLarge, accessoryCircular, accessoryRectangular, accessoryInline }
extension String { public struct IntentInputOptions: Sendable { public init(keyboardType: UIKeyboardType = .default, capitalizationType: UITextAutocapitalizationType = .sentences, multiline: Bool = false, autocorrect: Bool = true, smartQuotes: Bool = true, smartDashes: Bool = true) {} } }
extension Bool { public struct IntentDisplayName: Sendable { public init(true: LocalizedStringResource, false: LocalizedStringResource) {} } }
/// Other parameters of the same intent, for who offers choices.
@propertyWrapper public struct IntentParameterDependency<Intent: AppIntent> { public init<each V>(_ p: repeat KeyPath<Intent, IntentParameter<each V>>) {}; public var wrappedValue: Intent? { nil } }
public typealias ParameterDependency = IntentParameterDependency

// MARK: What it needs of the app

public final class AppDependencyManager: @unchecked Sendable {
    public static let shared = AppDependencyManager()
    private let lock = NSLock()
    private var all: [AnyHashable: () -> Any] = [:]
    public init() {}
    public func add<D: Sendable>(key: AnyHashable? = nil, dependency: @autoclosure @escaping @Sendable () -> D) { lock.withLock { all[key ?? AnyHashable(ObjectIdentifier(D.self))] = dependency } }
    public func add<D: Sendable>(key: AnyHashable? = nil, dependency: @escaping @Sendable () async -> D) { _noted("AppIntents: a dependency that is made asynchronously is made where it is added"); Task { let d = await dependency(); self.add(key: key, dependency: d) } }
    func find<D>(_ key: AnyHashable?) -> D? { let f = lock.withLock { all[key ?? AnyHashable(ObjectIdentifier(D.self))] }; return f?() as? D }
}
@propertyWrapper public struct AppDependency<Value>: @unchecked Sendable {
    private let key: AnyHashable?, manager: AppDependencyManager, otherwise: (() -> Value)?
    public init(key: AnyHashable? = nil, manager: AppDependencyManager = .shared) { (self.key, self.manager, otherwise) = (key, manager, nil) }
    public init(key: AnyHashable? = nil, manager: AppDependencyManager = .shared, default d: @autoclosure @escaping () -> Value) { (self.key, self.manager, otherwise) = (key, manager, d) }
    public var wrappedValue: Value { guard let v: Value = manager.find(key) ?? otherwise?() else { fatalError("AppDependency of type \(Value.self) was not initialized prior to access. Add it with AppDependencyManager.") }; return v }
}
