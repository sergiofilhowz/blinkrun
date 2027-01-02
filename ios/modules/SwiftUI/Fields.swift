import UIKit

// How a field or an editor looks: as the system has it, or as an app writes it.

@MainActor @preconcurrency public protocol TextFieldStyle {
    associatedtype _Body: View
    typealias _Label = _TextFieldStyleLabel
    /// What stands where the field was. Apple never wrote down that an app may say it, and many do.
    @ViewBuilder @MainActor @preconcurrency func _body(configuration: TextField<Self._Label>) -> _Body
}
public struct _TextFieldStyleLabel: Basic { let own: AnyView }
/// One of the system's, which the field itself draws.
protocol SystemLook {}
/// Has a line around it
protocol BorderLook {}
extension TextFieldStyle where Self: SystemLook { public func _body(configuration c: TextField<Self._Label>) -> some View { c.textFieldStyle(self) } }
public struct DefaultTextFieldStyle: TextFieldStyle, SystemLook { public nonisolated init() {} }
public struct PlainTextFieldStyle: TextFieldStyle, SystemLook { public nonisolated init() {} }
public struct RoundedBorderTextFieldStyle: TextFieldStyle, SystemLook, BorderLook { public nonisolated init() {} }
/// On a phone it looks like the one with a rounded border, whatever `textInputBorderShape` says: measured.
public struct BorderedTextFieldStyle: TextFieldStyle, SystemLook, BorderLook { public nonisolated init() {} }
extension TextFieldStyle where Self == DefaultTextFieldStyle { public nonisolated static var automatic: Self { Self() } }
extension TextFieldStyle where Self == PlainTextFieldStyle { public nonisolated static var plain: Self { Self() } }
extension TextFieldStyle where Self == RoundedBorderTextFieldStyle { public nonisolated static var roundedBorder: Self { Self() } }
extension TextFieldStyle where Self == BorderedTextFieldStyle { public nonisolated static var bordered: Self { Self() } }

public struct TextInputBorderShape: InsettableShape, Equatable {
    enum Own: Sendable { case automatic, capsule, rounded }
    let own: Own
    var inset: CGFloat = 0
    public static var automatic: Self { Self(own: .automatic) }
    public static var capsule: Self { Self(own: .capsule) }
    public static var roundedRectangle: Self { Self(own: .rounded) }
    public nonisolated func path(in r: CGRect) -> Path {
        if case .capsule = own { return Capsule().path(in: r.insetBy(dx: inset, dy: inset)) }
        return RoundedRectangle(cornerRadius: 10, style: .continuous).path(in: r.insetBy(dx: inset, dy: inset))
    }
    public nonisolated func inset(by a: CGFloat) -> Self { var s = self; s.inset += a; return s }
}
extension Shape where Self == TextInputBorderShape { public static var textInputBorder: TextInputBorderShape { .automatic } }

public struct TextEditorStyleConfiguration {}
@MainActor @preconcurrency public protocol TextEditorStyle {
    associatedtype Body: View
    typealias Configuration = TextEditorStyleConfiguration
    @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body
}
extension TextEditorStyle where Self: SystemLook { public func makeBody(configuration c: Configuration) -> some View { EmptyView() } }
public struct PlainTextEditorStyle: TextEditorStyle, SystemLook { public nonisolated init() {} }
public struct AutomaticTextEditorStyle: TextEditorStyle, SystemLook { public nonisolated init() {} }
extension TextEditorStyle where Self == AutomaticTextEditorStyle { public nonisolated static var automatic: Self { Self() } }
extension TextEditorStyle where Self == PlainTextEditorStyle { public nonisolated static var plain: Self { Self() } }

/// Where the buttons are that make letters bold and so on.
public struct TextInputFormattingControlPlacement: Sendable {
    public struct Set: OptionSet, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let contextMenu = Self(rawValue: 1), inputAssistant = Self(rawValue: 2), all: Self = [contextMenu, inputAssistant], `default`: Self = all
    }
}

/// The bar that finds words, as an editor that an app writes would have to show it.
public struct FindContext {
    public var isPresented: Binding<Bool>?, supportsReplace: Bool
}
extension EnvironmentValues { public var findContext: FindContext? { canFind ? FindContext(isPresented: told("findNavigator"), supportsReplace: told["replaceDisabled"] == nil) : nil } }

// MARK: Which size of a text stands there

public protocol TextVariantPreference {}
public struct FixedTextVariant: TextVariantPreference, Sendable { public init() {} }
public struct SizeDependentTextVariant: TextVariantPreference, Sendable { public init() {} }
extension TextVariantPreference where Self == FixedTextVariant { public static var fixed: Self { Self() } }
extension TextVariantPreference where Self == SizeDependentTextVariant { public static var sizeDependent: Self { Self() } }

// MARK: The boxes they put

/// A field as its style has it: one line, or as many as the words need, by the axis it was given, or what an app makes of it.
final class FieldOrArea<L: View>: OneNode {
    private enum Look { case line, lines, styled }
    private var look: Look?
    private static func field(_ v: Any) -> TextField<L> { v as? TextField<L> ?? (v as! SecureField<L>).field }
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let t = Self.field(v), own = env.told["textFieldStyle"]?.first as? any TextFieldStyle, now: Look = own != nil && !(own is any SystemLook) ? .styled : t.axis == .horizontal ? .line : .lines
        self.env = env
        let isNew = look != now
        if isNew { kid?.end(); (kid, look) = (nil, now) }
        switch now {
        case .styled: kid = growAny(kid, Self.styled(own!, t), env)
        case .line:
            if isNew { kid = FieldNode(L.self, self, host, env) { let t = Self.field($0); return .init(text: t.text, selection: t.selection, prompt: t.prompt, label: (t.label as? _TextFieldStyleLabel)?.own.own ?? t.label, secret: t.isSecret, told: t.told) } }
            kid!.take(v, env)
        case .lines:
            if isNew { kid = AreaNode(L.self, self, host, env) { let t = Self.field($0), l = (t.label as? _TextFieldStyleLabel)?.own.own ?? t.label; return .init(text: t.text, selection: t.selection, prompt: t.prompt ?? (l as? Text), grows: true) } }
            kid!.take(v, env)
        }
        if isNew { reshaped() }
    }
    private static func styled<S: TextFieldStyle>(_ s: S, _ t: TextField<L>) -> any View {
        var given = TextField<_TextFieldStyleLabel>(text: t.text, picks: t.selection, prompt: t.prompt, axis: t.axis) { (t.label as? _TextFieldStyleLabel) ?? _TextFieldStyleLabel(own: AnyView(t.label)) }
        (given.told, given.isSecret) = (t.told, t.isSecret)
        return Styled(kind: "textFieldStyle", style: s) { $0._body(configuration: given) }
    }
}
extension TextField: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { FieldOrArea<Label>(Self.self, up, host, env) } }
extension SecureField: Grown {
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { FieldOrArea<Label>(Self.self, up, host, env) }
    nonisolated var field: TextField<Label> { var t = TextField<Label>(text: text, picks: nil, prompt: prompt) { label }; (t.told, t.isSecret) = (told, true); return t }
}
/// An editor, or what an app's own style puts there.
final class EditorNode: OneNode {
    private var isStyled: Bool?
    override func take(_ v: Any, _ env: EnvironmentValues) {
        let own = env.told["textEditorStyle"]?.first as? any TextEditorStyle, styled = own != nil && !(own is any SystemLook), isNew = isStyled != styled
        self.env = env
        if isNew { kid?.end(); (kid, isStyled) = (nil, styled) }
        if styled { kid = growAny(kid, Self.styled(own!), env) } else {
            if isNew { kid = AreaNode(TextEditor.self, self, host, env) { let t = $0 as! TextEditor; return .init(text: t.text, selection: t.selection, prompt: nil, grows: false, rich: t.rich) } }
            kid!.take(v, env)
        }
        if isNew { reshaped() }
    }
    private static func styled<S: TextEditorStyle>(_ s: S) -> any View { Styled(kind: "textEditorStyle", style: s) { $0.makeBody(configuration: TextEditorStyleConfiguration()) } }
}
extension TextEditor: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { EditorNode(Self.self, up, host, env) } }
