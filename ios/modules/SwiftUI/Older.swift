@_spi(Modules) import Foundation
import UIKit

// How SwiftUI was written once, which apps still do. Apple marks most of it deprecated; each is said in what came after it.

extension Section where Parent: View, Content: View, Footer: View {
    public nonisolated init(header: Parent, footer: Footer, @ViewBuilder content: () -> Content) { self.init(content: content, header: { header }, footer: { footer }) }
}
extension Section where Parent: View, Content: View, Footer == EmptyView { public nonisolated init(header: Parent, @ViewBuilder content: () -> Content) { self.init(content: content, header: { header }) } }
extension Section where Parent == EmptyView, Content: View, Footer: View { public nonisolated init(footer: Footer, @ViewBuilder content: () -> Content) { self.init(content: content, footer: { footer }) } }
extension Picker {
    public nonisolated init(selection: Binding<Selection>, label: Label, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { label } }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, selection: Binding<Selection>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { SwiftUI.Label(k, systemImage: systemImage) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, selection: Binding<Selection>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { SwiftUI.Label(s, systemImage: systemImage) } }
}
extension GroupBox { public nonisolated init(label: Label, @ViewBuilder content: () -> Content) { self.init(content: content) { label } } }
extension Slider where Marks == EmptyView {
    public nonisolated init<V: BinaryFloatingPoint>(value: Binding<V>, in r: ClosedRange<V> = 0...1, onEditingChanged: @escaping (Bool) -> Void = { _ in }, @ViewBuilder label: () -> Label) where V.Stride: BinaryFloatingPoint { self.init(value: value, in: r, label: label, onEditingChanged: onEditingChanged) }
    public nonisolated init<V: BinaryFloatingPoint>(value: Binding<V>, in r: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }, @ViewBuilder label: () -> Label) where V.Stride: BinaryFloatingPoint { self.init(value: value, in: r, step: step, label: label, onEditingChanged: onEditingChanged) }
}
extension NavigationLink {
    public nonisolated init(destination: Destination, @ViewBuilder label: () -> Label) { self.init(destination: { destination }, label: label) }
}
extension NavigationLink where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, destination: Destination) { self.init(destination: { destination }) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, destination: Destination) { self.init(destination: { destination }) { Text(s) } }
}

// MARK: Alerts

/// Words and buttons in one value, for `alert(isPresented:content:)`.
public struct Alert {
    public struct Button {
        enum Kind { case plain, cancel, destructive }
        let kind: Kind, label: Text, action: () -> Void
        public static func `default`(_ label: Text, action: (() -> Void)? = {}) -> Button { Button(kind: .plain, label: label, action: action ?? {}) }
        public static func cancel(_ label: Text, action: (() -> Void)? = {}) -> Button { Button(kind: .cancel, label: label, action: action ?? {}) }
        public static func cancel(_ action: (() -> Void)? = {}) -> Button { Button(kind: .cancel, label: Text(verbatim: String(system: "Cancel")), action: action ?? {}) }
        public static func destructive(_ label: Text, action: (() -> Void)? = {}) -> Button { Button(kind: .destructive, label: label, action: action ?? {}) }
    }
    let title: Text, message: Text?, buttons: [Button]
    public init(title: Text, message: Text? = nil, dismissButton: Button? = nil) { (self.title, self.message, buttons) = (title, message, dismissButton.map { [$0] } ?? []) }
    public init(title: Text, message: Text? = nil, primaryButton: Button, secondaryButton: Button) { (self.title, self.message, buttons) = (title, message, [primaryButton, secondaryButton]) }
}
public struct ActionSheet {
    public typealias Button = Alert.Button
    let title: Text, message: Text?, buttons: [Button]
    public init(title: Text, message: Text? = nil, buttons: [Button] = [.cancel()]) { (self.title, self.message, self.buttons) = (title, message, buttons) }
}
private struct AlertButtons: View {
    let all: [Alert.Button]
    var body: some View {
        ForEach(all.indices, id: \.self) { i in
            SwiftUI.Button(role: all[i].kind == .cancel ? .cancel : all[i].kind == .destructive ? .destructive : nil, action: all[i].action) { all[i].label }
        }
    }
}
extension TextField where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void, onCommit: @escaping () -> Void = {}) { self.init(k, text: text); told = FieldTold(editing: onEditingChanged, commit: onCommit) }
    public nonisolated init(_ k: LocalizedStringKey, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(k, text: text); told = FieldTold(commit: onCommit) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void, onCommit: @escaping () -> Void = {}) { self.init(s, text: text); told = FieldTold(editing: onEditingChanged, commit: onCommit) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(s, text: text); told = FieldTold(commit: onCommit) }
}
extension SecureField where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(k, text: text); told = FieldTold(commit: onCommit) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(s, text: text); told = FieldTold(commit: onCommit) }
}
extension Binding {
    /// Whether there is something; what it becomes `false` by takes it away.
    nonisolated func isThere<T>() -> Binding<Bool> where Value == T? { Binding<Bool>(get: { wrappedValue != nil }, set: { if !$0 { wrappedValue = nil } }) }
}
extension View {
    // What is in one is asked for once it shows.
    private nonisolated func says(_ shown: Binding<Bool>, _ a: Alert?) -> some View {
        kept("alert", Alerts(a?.title.words ?? "", shown, AlertButtons(all: a?.buttons ?? []), a?.message))
    }
    private nonisolated func offers(_ shown: Binding<Bool>, _ a: ActionSheet?) -> some View {
        kept("confirmationDialog", Alerts(a?.title.words ?? "", sheet: true, shown, AlertButtons(all: a?.buttons ?? []), a?.message))
    }
    public nonisolated func alert(isPresented: Binding<Bool>, content: () -> Alert) -> some View { says(isPresented, isPresented.wrappedValue ? content() : nil) }
    public nonisolated func alert<I: Identifiable>(item: Binding<I?>, content: (I) -> Alert) -> some View { says(item.isThere(), item.wrappedValue.map(content)) }
    public nonisolated func actionSheet(isPresented: Binding<Bool>, content: () -> ActionSheet) -> some View { offers(isPresented, isPresented.wrappedValue ? content() : nil) }
    public nonisolated func actionSheet<I: Identifiable>(item: Binding<I?>, content: (I) -> ActionSheet) -> some View { offers(item.isThere(), item.wrappedValue.map(content)) }

    // MARK: Bars
    public nonisolated func navigationBarTitle(_ t: Text) -> some View { navigationTitle(t) }
    public nonisolated func navigationBarTitle(_ k: LocalizedStringKey) -> some View { navigationTitle(k) }
    @_disfavoredOverload public nonisolated func navigationBarTitle<S: StringProtocol>(_ s: S) -> some View { navigationTitle(s) }
    public nonisolated func navigationBarTitle(_ t: Text, displayMode: NavigationBarItem.TitleDisplayMode) -> some View { navigationTitle(t).navigationBarTitleDisplayMode(displayMode) }
    public nonisolated func navigationBarTitle(_ k: LocalizedStringKey, displayMode: NavigationBarItem.TitleDisplayMode) -> some View { navigationTitle(k).navigationBarTitleDisplayMode(displayMode) }
    @_disfavoredOverload public nonisolated func navigationBarTitle<S: StringProtocol>(_ s: S, displayMode: NavigationBarItem.TitleDisplayMode) -> some View { navigationTitle(s).navigationBarTitleDisplayMode(displayMode) }
    public nonisolated func navigationBarItems<L: View, T: View>(leading: L, trailing: T) -> some View {
        toolbar { ToolbarItem(placement: .topBarLeading) { leading }; ToolbarItem(placement: .topBarTrailing) { trailing } }
    }
    public nonisolated func navigationBarItems<L: View>(leading: L) -> some View { toolbar { ToolbarItem(placement: .topBarLeading) { leading } } }
    public nonisolated func navigationBarItems<T: View>(trailing: T) -> some View { toolbar { ToolbarItem(placement: .topBarTrailing) { trailing } } }
    public nonisolated func statusBar(hidden: Bool) -> some View { statusBarHidden(hidden) }

    // MARK: Fields
    public nonisolated func autocapitalization(_ t: UITextAutocapitalizationType) -> some View { textInputAutocapitalization(TextInputAutocapitalization(own: t)) }
    public nonisolated func disableAutocorrection(_ d: Bool?) -> some View { autocorrectionDisabled(d ?? false) }

    // MARK: Accessibility
    public nonisolated func accessibility(label: Text) -> some View { accessibilityLabel(label) }
    public nonisolated func accessibility(value: Text) -> some View { accessibilityValue(value) }
    public nonisolated func accessibility(hint: Text) -> some View { accessibilityHint(hint) }
    public nonisolated func accessibility(hidden: Bool) -> some View { accessibilityHidden(hidden) }
    public nonisolated func accessibility(identifier: String) -> some View { accessibilityIdentifier(identifier) }
    public nonisolated func accessibility(addTraits: AccessibilityTraits) -> some View { accessibilityAddTraits(addTraits) }
    public nonisolated func accessibility(removeTraits: AccessibilityTraits) -> some View { accessibilityRemoveTraits(removeTraits) }
    public nonisolated func accessibility(sortPriority: Double) -> some View { accessibilitySortPriority(sortPriority) }
    public nonisolated func accessibility(inputLabels: [Text]) -> some View { accessibilityInputLabels(inputLabels) }

    // MARK: Previews, which only Xcode shows
    public nonisolated func previewDevice(_ d: PreviewDevice?) -> some View { self }
    public nonisolated func previewLayout(_ l: PreviewLayout) -> some View { self }
    public nonisolated func previewDisplayName(_ n: String?) -> some View { self }
    public nonisolated func previewInterfaceOrientation(_ o: InterfaceOrientation) -> some View { self }
}
public struct PreviewDevice: RawRepresentable, ExpressibleByStringLiteral, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(stringLiteral s: String) { rawValue = s } }
public enum PreviewLayout: Sendable { case device, sizeThatFits, fixed(width: CGFloat, height: CGFloat) }
public struct InterfaceOrientation: CaseIterable, Identifiable, Equatable, Sendable {
    public let id: String
    public static let portrait = Self(id: "portrait"), portraitUpsideDown = Self(id: "portraitUpsideDown"), landscapeLeft = Self(id: "landscapeLeft"), landscapeRight = Self(id: "landscapeRight")
    public static var allCases: [Self] { [portrait, portraitUpsideDown, landscapeLeft, landscapeRight] }
}
