import UIKit

// Styles that an app writes itself. What a style makes stands where the control was. A style may have a state and an environment of its
// own, as a view has. A control of the same kind in what it makes (`Toggle(configuration)`) takes the next style outside of it, or the usual one.

struct Styled<S>: Basic { let kind: String, style: S, make: @MainActor (S) -> any View }
extension Styled: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { StyledNode<S>(Self.self, up, host, env) } }
final class StyledNode<S>: OneNode {
    private var view: Styled<S>?, slots: [AnyObject?] = []
    override func joins(_ kid: Node) -> Bool { true }
    override func take(_ v: Any, _ env: EnvironmentValues) { (view, self.env) = (v as? Styled<S>, env); waiting = false; again() }
    override func ended() { view = nil; slots = [] }
    override func again() {
        guard let view else { return }
        var style = view.style, inner = env
        inner.step(out: view.kind)
        kid = growAny(kid, ask(&style, &slots) { view.make($0) }, inner)
    }
}
extension EnvironmentValues {
    /// Those of a kind of control that are said one in the other: the nearest is first.
    static let nested: Set<String> = ["buttonStyle", "labelStyle", "toggleStyle", "progressViewStyle", "disclosureGroupStyle", "labeledContentStyle", "menuStyle", "datePickerStyle", "textFieldStyle", "textEditorStyle", "arrangementViewStyle"]
    /// What a style makes doesn't know of it.
    mutating func step(out kind: String) { let rest = (told[kind] ?? []).dropFirst(); self[told: kind] = rest.isEmpty ? nil : Array(rest) }
}

// MARK: Again, of what a style is given

extension Label where Title == LabelStyleConfiguration.Title, Icon == LabelStyleConfiguration.Icon { public nonisolated init(_ c: LabelStyleConfiguration) { self.init { c.title } icon: { c.icon } } }
extension Toggle where Label == ToggleStyleConfiguration.Label { public nonisolated init(_ c: ToggleStyleConfiguration) { self.init(isOn: c.$isOn) { c.label }; isMixed = c.isMixed } }
/// One for many: it is on where all of them are, and turns all of them.
extension Toggle {
    public nonisolated init<C: RandomAccessCollection>(sources: C, isOn: KeyPath<C.Element, Binding<Bool>>, @ViewBuilder label: () -> Label) {
        let all = sources.map { $0[keyPath: isOn] }, on = all.filter { $0.wrappedValue }.count
        self.init(isOn: Binding(get: { all.allSatisfy { $0.wrappedValue } }, set: { new in all.forEach { $0.wrappedValue = new } }), label: label)
        isMixed = on > 0 && on < all.count
    }
}
extension Toggle where Label == Text {
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ s: S, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn) { Text(s) } }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, systemImage: String, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn) { SwiftUI.Label(k, systemImage: systemImage) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ s: S, systemImage: String, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn) { SwiftUI.Label(s, systemImage: systemImage) } }
}
extension ProgressView where Label == ProgressViewStyleConfiguration.Label, CurrentValueLabel == ProgressViewStyleConfiguration.CurrentValueLabel {
    public nonisolated init(_ c: ProgressViewStyleConfiguration) { (value, total, label, now) = (c.fractionCompleted, 1, c.label, c.currentValueLabel) }
}
extension LabeledContent where Label == LabeledContentStyleConfiguration.Label, Content == LabeledContentStyleConfiguration.Content { public nonisolated init(_ c: LabeledContentStyleConfiguration) { self.init { c.content } label: { c.label } } }
extension Menu where Label == MenuStyleConfiguration.Label, Content == MenuStyleConfiguration.Content { public nonisolated init(_ c: MenuStyleConfiguration) { (content, label, primary) = (c.content, c.label, c.primary) } }

// MARK: How far something is

public struct ProgressViewStyleConfiguration { public typealias Label = Given; public typealias CurrentValueLabel = Given; public let fractionCompleted: Double?; public var label: Label?, currentValueLabel: CurrentValueLabel? }
@MainActor @preconcurrency public protocol ProgressViewStyle { associatedtype Body: View; typealias Configuration = ProgressViewStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
nonisolated public struct DefaultProgressViewStyle: ProgressViewStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { ProgressView(c).progressViewStyle(self) } }
nonisolated public struct LinearProgressViewStyle: ProgressViewStyle {
    var tint: Color?
    public nonisolated init() {}
    public nonisolated init(tint: Color) { self.tint = tint }
    public func makeBody(configuration c: Configuration) -> some View { ProgressView(c).progressViewStyle(self) }
}
nonisolated public struct CircularProgressViewStyle: ProgressViewStyle {
    var tint: Color?
    public nonisolated init() {}
    public nonisolated init(tint: Color) { self.tint = tint }
    public func makeBody(configuration c: Configuration) -> some View { ProgressView(c).progressViewStyle(self) }
}
extension ProgressViewStyle where Self == DefaultProgressViewStyle { public nonisolated static var automatic: Self { Self() } }
extension ProgressViewStyle where Self == LinearProgressViewStyle { public nonisolated static var linear: Self { Self() } }
extension ProgressViewStyle where Self == CircularProgressViewStyle { public nonisolated static var circular: Self { Self() } }

// MARK: A group that opens

public struct DisclosureGroupStyleConfiguration { public typealias Label = Given; public typealias Content = Given; public let label: Label, content: Content; @Binding public var isExpanded: Bool }
@MainActor @preconcurrency public protocol DisclosureGroupStyle { associatedtype Body: View; typealias Configuration = DisclosureGroupStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct AutomaticDisclosureGroupStyle: DisclosureGroupStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { DisclosureGroup(isExpanded: c.$isExpanded) { c.content } label: { c.label }.disclosureGroupStyle(self) }
}
extension DisclosureGroupStyle where Self == AutomaticDisclosureGroupStyle { public nonisolated static var automatic: Self { Self() } }
/// One that says nothing of being open keeps it here.
struct Folding: View {
    let given: Binding<Bool>?, style: any DisclosureGroupStyle, label: Given, content: () -> AnyView
    @State private var own = false
    init(given: Binding<Bool>?, style: any DisclosureGroupStyle, label: Given, content: @escaping () -> AnyView) { (self.given, self.style, self.label, self.content) = (given, style, label, content) }
    var body: some View { AnyView(made(style, .init(label: label, content: Given(content()), isExpanded: given ?? $own))) }
    private func made<S: DisclosureGroupStyle>(_ s: S, _ c: DisclosureGroupStyleConfiguration) -> any View { Styled(kind: "disclosureGroupStyle", style: s) { $0.makeBody(configuration: c) } }
}

// MARK: A name and what it is worth

public struct LabeledContentStyleConfiguration { public typealias Label = Given; public typealias Content = Given; public let label: Label, content: Content }
@MainActor @preconcurrency public protocol LabeledContentStyle { associatedtype Body: View; typealias Configuration = LabeledContentStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct AutomaticLabeledContentStyle: LabeledContentStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { LabeledContent(c).labeledContentStyle(self) } }
extension LabeledContentStyle where Self == AutomaticLabeledContentStyle { public nonisolated static var automatic: Self { Self() } }

// MARK: A menu

public struct MenuStyleConfiguration { public typealias Label = Given; public typealias Content = Given; let label: Label, content: Content, primary: (() -> Void)? }
@MainActor @preconcurrency public protocol MenuStyle { associatedtype Body: View; typealias Configuration = MenuStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct DefaultMenuStyle: MenuStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Menu(c).menuStyle(self) } }
/// It looks as the style of buttons says, which it does anyway.
public struct ButtonMenuStyle: MenuStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Menu(c).menuStyle(self) } }
public struct BorderlessButtonMenuStyle: MenuStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Menu(c).menuStyle(self) } }
extension MenuStyle where Self == DefaultMenuStyle { public nonisolated static var automatic: Self { Self() } }
extension MenuStyle where Self == ButtonMenuStyle { public nonisolated static var button: Self { Self() } }
extension MenuStyle where Self == BorderlessButtonMenuStyle { public nonisolated static var borderlessButton: Self { Self() } }
extension MenuStyle { var isOfSystem: Bool { self is DefaultMenuStyle || self is ButtonMenuStyle || self is BorderlessButtonMenuStyle } }

// MARK: A date

public struct DatePickerStyleConfiguration { public typealias Label = Given; public let label: Label; @Binding public var selection: Date; public var minimumDate: Date?, maximumDate: Date?, displayedComponents: DatePickerComponents }
@MainActor @preconcurrency public protocol DatePickerStyle { associatedtype Body: View; typealias Configuration = DatePickerStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
extension DatePicker where Label == DatePickerStyleConfiguration.Label {
    nonisolated init(_ c: DatePickerStyleConfiguration) { (selection, from, to, shown, label) = (c.$selection, c.minimumDate, c.maximumDate, c.displayedComponents, c.label) }
}
public struct DefaultDatePickerStyle: DatePickerStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { DatePicker(c).datePickerStyle(self) } }
public struct WheelDatePickerStyle: DatePickerStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { DatePicker(c).datePickerStyle(self) } }
public struct CompactDatePickerStyle: DatePickerStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { DatePicker(c).datePickerStyle(self) } }
public struct GraphicalDatePickerStyle: DatePickerStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { DatePicker(c).datePickerStyle(self) } }
extension DatePickerStyle where Self == DefaultDatePickerStyle { public nonisolated static var automatic: Self { Self() } }
extension DatePickerStyle where Self == WheelDatePickerStyle { public nonisolated static var wheel: Self { Self() } }
extension DatePickerStyle where Self == CompactDatePickerStyle { public nonisolated static var compact: Self { Self() } }
extension DatePickerStyle where Self == GraphicalDatePickerStyle { public nonisolated static var graphical: Self { Self() } }

extension View {
    public nonisolated func disclosureGroupStyle<S: DisclosureGroupStyle>(_ s: S) -> some View { kept("disclosureGroupStyle", s) }
    public nonisolated func labeledContentStyle<S: LabeledContentStyle>(_ s: S) -> some View { kept("labeledContentStyle", s) }
    public nonisolated func menuStyle<S: MenuStyle>(_ s: S) -> some View { kept("menuStyle", s) }
}
