@_spi(Modules) import Foundation
@_spi(Modules) import SwiftUI

// Buttons and switches that do an intent, and what leads to Siri and Shortcuts.

/// In the app it is done in the app, after the button is let go.
@MainActor private func does(_ i: any AppIntent) { Task { do { _ = try await i.perform() } catch { _noted("an intent failed: \(error)") } } }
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
/// Two plates, one over the other: a sign of our own for the Shortcuts app
private struct Plates: View {
    private func plate(_ c: [Color], _ from: UnitPoint, _ to: UnitPoint, _ y: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 2.6).fill(LinearGradient(colors: c, startPoint: from, endPoint: to)).frame(width: 12.4, height: 12.4).rotationEffect(.degrees(45)).scaleEffect(x: 1, y: 0.8).offset(y: y)
    }
    var body: some View {
        ZStack {
            plate([Color(red: 0.25, green: 0.75, blue: 0.5), Color(red: 0.1, green: 0.5, blue: 1)], .bottom, .trailing, 3.6)
            plate([Color(red: 1, green: 0.4, blue: 0.3), Color(red: 0.95, green: 0.4, blue: 0.8), Color(red: 0.95, green: 0.4, blue: 0.8).opacity(0.5)], .bottomLeading, .topTrailing, -3.6)
        }.frame(width: 32, height: 32).background(Color(red: 0.12, green: 0.12, blue: 0.35), in: .rect(cornerRadius: 7.2, style: .continuous))
    }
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
    @Environment(\.colorScheme) private var scheme
    public init() {}
    public var body: some View {
        // White where all else is dark
        let isDark = (look.scheme ?? (scheme == .dark ? .light : look.isOutline ? .light : .dark)) == .dark, own = Bundle.main
        let name = (own.object(forInfoDictionaryKey: "CFBundleDisplayName") ?? own.object(forInfoDictionaryKey: "CFBundleName")) as? String ?? ""
        Button { unready("the Shortcuts app") } label: { HStack(spacing: 10) { Plates(); Text(String(system: "%@ shortcuts").replacingOccurrences(of: "%@", with: name)).font(.system(size: 13.36, weight: .bold)).foregroundStyle(isDark ? Color.white : Color.black) } }
            .buttonStyle(.plain).padding(11.33)
            .background(isDark ? Color.black : .white, in: .rect(cornerRadius: 12, style: .continuous))
            .overlay { if look.isOutline { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.gray, lineWidth: 0.5) } }
    }
}
public struct SiriTipView<Intent: AppIntent>: View {
    private let shown: Binding<Bool>?
    @Environment(\.tipLook) private var look
    public init(intent: Intent, isVisible: Binding<Bool>? = nil) { shown = isVisible }
    public var body: some View {
        if shown?.wrappedValue != false {
            HStack(spacing: 7) {
                Circle().fill(AngularGradient(colors: [.cyan, .blue, .purple, .pink, .teal, .cyan], center: .center)).overlay { Circle().fill(RadialGradient(colors: [.white, .white.opacity(0)], center: .center, startRadius: 0, endRadius: 6)) }.frame(width: 22, height: 22)
                Text("Say “Hey Siri, \(String(localized: Intent.title))”").font(.footnote)
                Spacer(minLength: 0)
                if let shown { Button { shown.wrappedValue = false } label: { Image(systemName: "xmark").font(.system(size: 13.3)).foregroundStyle(.tertiary).accessibilityLabel("Close") }.buttonStyle(.plain) }
            }.padding(.horizontal, 6).padding(.vertical, 7).background(Color(uiColor: .secondarySystemBackground), in: .rect(cornerRadius: 8, style: .continuous)).modifier(Lit(scheme: look.scheme))
        }
    }
}
extension View {
    public nonisolated func siriTipViewStyle(_ s: SiriTipViewStyle) -> some View { environment(\.tipLook, s) }
    public nonisolated func shortcutsLinkStyle(_ s: ShortcutsLinkStyle) -> some View { environment(\.linkLook, s) }
    /// Siri and the Shortcuts app call it; a button of the app itself doesn't.
    public nonisolated func onAppIntentExecution<I: TargetContentProvidingIntent>(_ t: I.Type, perform: @escaping (I) -> Void) -> some View { self }
    /// What is on the screen, for Siri: nobody here asks for it.
    public nonisolated func appEntityIdentifier(_ i: EntityIdentifier?) -> some View { self }
}
public struct SiriTipViewStyle: Sendable { let scheme: ColorScheme?; public static let automatic = Self(scheme: nil), light = Self(scheme: .light), dark = Self(scheme: .dark) }
public struct ShortcutsLinkStyle: Sendable {
    let scheme: ColorScheme?, isOutline: Bool
    public static let automatic = Self(scheme: nil, isOutline: false), automaticOutline = Self(scheme: nil, isOutline: true), light = Self(scheme: .light, isOutline: false)
    public static let lightOutline = Self(scheme: .light, isOutline: true), dark = Self(scheme: .dark, isOutline: false), darkOutline = Self(scheme: .dark, isOutline: true)
}
