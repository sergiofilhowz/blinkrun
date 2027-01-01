@_spi(Modules) import SwiftUI

// Buttons and switches that do an intent, and what leads to Siri and Shortcuts.

/// In the app it is done in the app, after the button is let go.
@MainActor private func does(_ i: any AppIntent) { Task { do { _ = try await i.perform() } catch { _noted("an intent failed: \(error)") } } }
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
public struct ShortcutsLink: View { public init() {}; public var body: some View { Button("Open in Shortcuts", systemImage: "square.2.layers.3d") { unready("the Shortcuts app") }.buttonStyle(.borderedProminent) } }
public struct SiriTipView<Intent: AppIntent>: View {
    private let shown: Binding<Bool>?
    public init(intent: Intent, isVisible: Binding<Bool>? = nil) { shown = isVisible }
    public var body: some View { if shown?.wrappedValue != false { HStack { Image(systemName: "mic.fill"); Text("Say “Hey Siri, \(String(localized: Intent.title))”").font(.subheadline); Spacer(); if let shown { Button("Close", systemImage: "xmark") { shown.wrappedValue = false }.labelStyle(.iconOnly) } }.padding().background(.quaternary, in: .rect(cornerRadius: 12)) } }
}
extension View {
    public nonisolated func siriTipViewStyle(_ s: SiriTipViewStyle) -> some View { self }
    public nonisolated func shortcutsLinkStyle(_ s: ShortcutsLinkStyle) -> some View { self }
    public nonisolated func onAppIntentExecution<I: AppIntent>(_ t: I.Type, perform: @escaping (I) -> Void) -> some View { self }
    public nonisolated func appEntityIdentifier(_ i: EntityIdentifier?) -> some View { self }
}
public struct SiriTipViewStyle: Sendable { public static let automatic = Self(), light = Self(), dark = Self() }
public struct ShortcutsLinkStyle: Sendable { public static let automatic = Self(), automaticOutline = Self(), light = Self(), lightOutline = Self(), dark = Self(), darkOutline = Self() }
