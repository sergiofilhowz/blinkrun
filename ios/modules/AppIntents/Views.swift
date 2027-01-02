@_spi(Modules) import SwiftUI

// Buttons and switches that do an intent, and what leads to Siri and Shortcuts.

/// In the app it is done in the app, after the button is let go.
@MainActor private func does(_ i: any AppIntent) { Task { for e in Ears.all.values { e(i) }; do { _ = try await i.perform() } catch { _noted("an intent failed: \(error)") } } }
/// The views that want to hear of an intent, as long as they show.
@MainActor private enum Ears { static var all: [UUID: (any AppIntent) -> Void] = [:] }
private struct Ear<I: AppIntent>: ViewModifier {
    let act: (I) -> Void
    @State private var id = UUID()
    func body(content: Content) -> some View {
        if Ears.all[id] != nil { Ears.all[id] = hear }
        return content.onAppear { Ears.all[id] = hear }.onDisappear { Ears.all[id] = nil }
    }
    private func hear(_ i: any AppIntent) { if let i = i as? I { act(i) } }
}
private struct TipLook: EnvironmentKey { static let defaultValue = SiriTipViewStyle.automatic }
private struct LinkLook: EnvironmentKey { static let defaultValue = ShortcutsLinkStyle.automatic }
extension EnvironmentValues {
    fileprivate var tipLook: SiriTipViewStyle { get { self[TipLook.self] } set { self[TipLook.self] = newValue } }
    fileprivate var linkLook: ShortcutsLinkStyle { get { self[LinkLook.self] } set { self[LinkLook.self] = newValue } }
}
private struct Lit: ViewModifier { let scheme: ColorScheme?; func body(content: Content) -> some View { if let scheme { content.environment(\.colorScheme, scheme) } else { content } } }
extension Button {
    public nonisolated init(intent: some AppIntent, @ViewBuilder label: () -> Label) { self.init(action: { does(intent) }, label: label) }
    public nonisolated init(role: ButtonRole?, intent: some AppIntent, @ViewBuilder label: () -> Label) { self.init(role: role, action: { does(intent) }, label: label) }
}
extension Button where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, intent: some AppIntent) { self.init(intent: intent) { Text(k) } }
    @_disfavoredOverload public nonisolated init(_ s: some StringProtocol, intent: some AppIntent) { self.init(intent: intent) { Text(s) } }
}
extension Button where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, intent: some AppIntent) { self.init(intent: intent) { SwiftUI.Label(k, systemImage: systemImage) } }
    @_disfavoredOverload public nonisolated init(_ s: some StringProtocol, systemImage: String, intent: some AppIntent) { self.init(intent: intent) { SwiftUI.Label(s, systemImage: systemImage) } }
}
extension Toggle {
    public nonisolated init(isOn: Bool, intent: some AppIntent, @ViewBuilder label: () -> Label) { self.init(isOn: Binding(get: { isOn }, set: { _ in does(intent) }), label: label) }
}
extension Toggle where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, isOn: Bool, intent: some AppIntent) { self.init(isOn: isOn, intent: intent) { Text(k) } }
    @_disfavoredOverload public nonisolated init(_ s: some StringProtocol, isOn: Bool, intent: some AppIntent) { self.init(isOn: isOn, intent: intent) { Text(s) } }
}
extension View {
    public nonisolated func accessibilityAction<I: AppIntent>(_ actionKind: AccessibilityActionKind = .default, intent: I) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityAction(actionKind) { does(intent) } }
    public nonisolated func accessibilityAction<I: AppIntent>(named name: Text, intent: I) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityAction(named: name) { does(intent) } }
    public nonisolated func accessibilityAction<I: AppIntent>(named nameKey: LocalizedStringKey, intent: I) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityAction(named: nameKey) { does(intent) } }
    @_disfavoredOverload public nonisolated func accessibilityAction<I: AppIntent>(named nameResource: LocalizedStringResource, intent: I) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityAction(named: nameResource) { does(intent) } }
    @_disfavoredOverload public nonisolated func accessibilityAction<S: StringProtocol, I: AppIntent>(named name: S, intent: I) -> ModifiedContent<Self, AccessibilityAttachmentModifier> { accessibilityAction(named: name) { does(intent) } }
    public nonisolated func accessibilityAction<I: AppIntent, L: View>(intent: I, @ViewBuilder label: () -> L) -> some View { accessibilityAction(action: { does(intent) }, label: label) }
}
public struct ShortcutsLink: View {
    @Environment(\.linkLook) private var look
    public init() {}
    public var body: some View {
        let b = Button("Open in Shortcuts", systemImage: "square.2.layers.3d") { unready("the Shortcuts app") }
        if look.isOutline { b.buttonStyle(.bordered).modifier(Lit(scheme: look.scheme)) } else { b.buttonStyle(.borderedProminent).modifier(Lit(scheme: look.scheme)) }
    }
}
public struct SiriTipView<Intent: AppIntent>: View {
    private let shown: Binding<Bool>?
    @Environment(\.tipLook) private var look
    public init(intent: Intent, isVisible: Binding<Bool>? = nil) { shown = isVisible }
    public var body: some View { if shown?.wrappedValue != false { HStack { Image(systemName: "mic.fill"); Text("Say “Hey Siri, \(String(localized: Intent.title))”").font(.subheadline); Spacer(); if let shown { Button("Close", systemImage: "xmark") { shown.wrappedValue = false }.labelStyle(.iconOnly) } }.padding().background(.quaternary, in: .rect(cornerRadius: 12)).modifier(Lit(scheme: look.scheme)) } }
}
extension View {
    public nonisolated func siriTipViewStyle(_ s: SiriTipViewStyle) -> some View { environment(\.tipLook, s) }
    public nonisolated func shortcutsLinkStyle(_ s: ShortcutsLinkStyle) -> some View { environment(\.linkLook, s) }
    public nonisolated func onAppIntentExecution<I: TargetContentProvidingIntent>(_ t: I.Type, perform: @escaping (I) -> Void) -> some View { modifier(Ear(act: perform)) }
    /// What is on the screen, for Siri: nobody here asks for it.
    public nonisolated func appEntityIdentifier(_ i: EntityIdentifier?) -> some View { self }
}
public struct SiriTipViewStyle: Sendable { let scheme: ColorScheme?; public static let automatic = Self(scheme: nil), light = Self(scheme: .light), dark = Self(scheme: .dark) }
public struct ShortcutsLinkStyle: Sendable {
    let scheme: ColorScheme?, isOutline: Bool
    public static let automatic = Self(scheme: nil, isOutline: false), automaticOutline = Self(scheme: nil, isOutline: true), light = Self(scheme: .light, isOutline: false)
    public static let lightOutline = Self(scheme: .light, isOutline: true), dark = Self(scheme: .dark, isOutline: false), darkOutline = Self(scheme: .dark, isOutline: true)
}
