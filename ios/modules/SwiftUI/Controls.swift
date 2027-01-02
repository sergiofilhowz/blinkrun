@_spi(Modules) import Foundation
public struct ButtonRole: Equatable, Sendable { let own: Int; public static let destructive = Self(own: 0), cancel = Self(own: 1), confirm = Self(own: 2), close = Self(own: 3) }
public struct Button<Label: View>: Basic {
    let role: ButtonRole?, action: @MainActor () -> Void, label: Label
    /// In a row of a list only its label hears a finger, whatever its style.
    var isApart = false
    /// It opens a menu and does nothing else: a finger that rests doesn't have to lift for that.
    var opensMenu = false
    /// How much its row is marked while no finger is on it: where it led to is there, or has just gone.
    var open: (@MainActor () -> CGFloat)?
    public nonisolated init(role: ButtonRole? = nil, action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) { (self.role, self.action, self.label) = (role, action, label()) }
}
extension Button { var forMenu: Self { var b = self; b.opensMenu = true; return b }; func opened(_ f: @escaping @MainActor () -> CGFloat) -> Self { var b = self; b.open = f; return b } }
extension Button where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { Text(s) } }
}
extension Button where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(k, systemImage: systemImage) } }
    public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(k, image: image) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(s, systemImage: systemImage) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: ImageResource, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(s, image: image) } }
}
/// What the system itself writes on a button that has only a role: a word, and a sign in a bar.
nonisolated public struct DefaultButtonLabel: View {
    let role: ButtonRole
    @Environment(\.self) private var around
    public var body: some View {
        let (word, sign) = switch role { case .cancel: (String(system: "Cancel"), "xmark"); case .close: (String(system: "Close"), "xmark"); case .confirm: (String(system: "Done"), "checkmark"); default: (String(system: "Delete"), "trash") }
        if around.told("inBar") as ToolbarItemPlacement.Own? != nil { Label(word, systemImage: sign) } else { Text(word) }
    }
}
extension Button where Label == DefaultButtonLabel { public nonisolated init(role: ButtonRole, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { DefaultButtonLabel(role: role) } } }
extension Button where Label == PrimitiveButtonStyleConfiguration.Label { public nonisolated init(_ c: PrimitiveButtonStyleConfiguration) { self.init(role: c.role, action: c.run) { c.label } } }
/// What a style is given to draw a control with. The view itself is wrapped away from its kind.
public struct Given: Basic { let own: AnyView; nonisolated init(_ v: some View) { own = AnyView(v) } }
public struct ButtonStyleConfiguration { public typealias Label = Given; public let role: ButtonRole?, label: Label, isPressed: Bool }
public struct PrimitiveButtonStyleConfiguration { public typealias Label = Given; public let role: ButtonRole?, label: Label; let run: @MainActor () -> Void; @MainActor public func trigger() { run() } }
@MainActor @preconcurrency public protocol ButtonStyle { associatedtype Body: View; typealias Configuration = ButtonStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
@MainActor @preconcurrency public protocol PrimitiveButtonStyle { associatedtype Body: View; typealias Configuration = PrimitiveButtonStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct DefaultButtonStyle: PrimitiveButtonStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.label } }
public struct PlainButtonStyle: PrimitiveButtonStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.label } }
public struct BorderlessButtonStyle: PrimitiveButtonStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.label } }
public struct BorderedButtonStyle: PrimitiveButtonStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.label } }
public struct BorderedProminentButtonStyle: PrimitiveButtonStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.label } }
extension PrimitiveButtonStyle where Self == DefaultButtonStyle { public nonisolated static var automatic: Self { Self() } }
extension PrimitiveButtonStyle where Self == PlainButtonStyle { public nonisolated static var plain: Self { Self() } }
extension PrimitiveButtonStyle where Self == BorderlessButtonStyle { public nonisolated static var borderless: Self { Self() } }
extension PrimitiveButtonStyle where Self == BorderedButtonStyle { public nonisolated static var bordered: Self { Self() } }
extension PrimitiveButtonStyle where Self == BorderedProminentButtonStyle { public nonisolated static var borderedProminent: Self { Self() } }
public struct ButtonBorderShape: Equatable, InsettableShape, Sendable { let own: Int, radius: CGFloat?; public static let automatic = Self(own: 0, radius: nil), capsule = Self(own: 1, radius: nil), roundedRectangle = Self(own: 2, radius: nil), circle = Self(own: 3, radius: nil); public static func roundedRectangle(radius: CGFloat) -> Self { Self(own: 2, radius: radius) } }
public enum ControlSize: Int, CaseIterable, Comparable, Sendable { case mini, small, regular, large, extraLarge; public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }

public struct Label<Title: View, Icon: View>: Basic { let title: Title, icon: Icon; public nonisolated init(@ViewBuilder title: () -> Title, @ViewBuilder icon: () -> Icon) { (self.title, self.icon) = (title(), icon()) } }
extension Label where Title == Text, Icon == Image {
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String) { self.init { Text(k) } icon: { Image(systemName: systemImage) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String) { self.init { Text(s) } icon: { Image(systemName: systemImage) } }
    public nonisolated init(_ k: LocalizedStringKey, image: String) { self.init { Text(k) } icon: { Image(image) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: String) { self.init { Text(s) } icon: { Image(image) } }
    public nonisolated init(_ k: LocalizedStringKey, image: ImageResource) { self.init { Text(k) } icon: { Image(image) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: ImageResource) { self.init { Text(s) } icon: { Image(image) } }
}
public struct LabelStyleConfiguration { public typealias Title = Given; public typealias Icon = Given; public let title: Title, icon: Icon }
@MainActor @preconcurrency public protocol LabelStyle { associatedtype Body: View; typealias Configuration = LabelStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct DefaultLabelStyle: LabelStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Pair(icon: c.icon, title: c.title) } }
public struct IconOnlyLabelStyle: LabelStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.icon } }
public struct TitleOnlyLabelStyle: LabelStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.title } }
public struct TitleAndIconLabelStyle: LabelStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Pair(icon: c.icon, title: c.title) } }
extension LabelStyle where Self == DefaultLabelStyle { public nonisolated static var automatic: Self { Self() } }
extension LabelStyle where Self == IconOnlyLabelStyle { public nonisolated static var iconOnly: Self { Self() } }
extension LabelStyle where Self == TitleOnlyLabelStyle { public nonisolated static var titleOnly: Self { Self() } }
extension LabelStyle where Self == TitleAndIconLabelStyle { public nonisolated static var titleAndIcon: Self { Self() } }

public struct Toggle<Label: View>: Basic { let isOn: Binding<Bool>, label: Label; var isMixed = false; public nonisolated init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) { (self.isOn, self.label) = (isOn, label()) } }
extension Toggle where Label == SwiftUI.Label<Text, Image> { public nonisolated init(_ k: LocalizedStringKey, systemImage: String, isOn: Binding<Bool>) { self.init(isOn: isOn) { SwiftUI.Label(k, systemImage: systemImage) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, isOn: Binding<Bool>) { self.init(isOn: isOn) { SwiftUI.Label(s, systemImage: systemImage) } } }
extension Toggle where Label == SwiftUI.Label<Text, Image> { public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, isOn: Binding<Bool>) { self.init(isOn: isOn) { SwiftUI.Label(k, image: image) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: ImageResource, isOn: Binding<Bool>) { self.init(isOn: isOn) { SwiftUI.Label(s, image: image) } } }
extension Toggle where Label == Text { public nonisolated init(_ k: LocalizedStringKey, isOn: Binding<Bool>) { self.init(isOn: isOn) { Text(k) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, isOn: Binding<Bool>) { self.init(isOn: isOn) { Text(s) } } }
public struct ToggleStyleConfiguration { public typealias Label = Given; public let label: Label; @Binding public var isOn: Bool; public var isMixed = false }
@MainActor @preconcurrency public protocol ToggleStyle { associatedtype Body: View; typealias Configuration = ToggleStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct SwitchToggleStyle: ToggleStyle { let tint: Color?; public nonisolated init() { tint = nil }; public nonisolated init(tint: Color) { self.tint = tint }; public func makeBody(configuration c: Configuration) -> some View { c.label } }
public struct ButtonToggleStyle: ToggleStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.label } }
extension ToggleStyle where Self == SwitchToggleStyle { public nonisolated static var `switch`: Self { Self() } }
extension ToggleStyle where Self == ButtonToggleStyle { public nonisolated static var button: Self { Self() } }

public struct Picker<Label: View, SelectionValue: Hashable, Content: View>: Basic { let selection: Binding<SelectionValue>, content: Content, label: Label; var now: AnyView? = nil, also: [SelectionValue] = []; public nonisolated init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.selection, self.content, self.label) = (selection, content(), label()) } }
extension Picker where Label == Text { public nonisolated init(_ k: LocalizedStringKey, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { Text(k) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { Text(s) } } }
public protocol PickerStyle {}
public struct DefaultPickerStyle: PickerStyle { public nonisolated init() {} }; public struct SegmentedPickerStyle: PickerStyle { public nonisolated init() {} }; public struct MenuPickerStyle: PickerStyle { public nonisolated init() {} }; public struct WheelPickerStyle: PickerStyle { public nonisolated init() {} }; public struct InlinePickerStyle: PickerStyle { public nonisolated init() {} }
extension Shape where Self == ButtonBorderShape { public nonisolated static var buttonBorder: Self { .automatic } }
extension ButtonBorderShape {
    /// What a button has where it is drawn, if it says none itself: what was said around it, or round ends.
    private nonisolated func real(_ r: CGRect) -> any InsettableShape {
        var s = self, large = false, small = false
        if let now = Within.now {
            MainActor.assumeIsolated {
                let e = now.box.env
                (small, large) = (e.controlSize == .mini || e.controlSize == .small, e.controlSize == .large || e.controlSize == .extraLarge)
                if s == .automatic, let said: ButtonBorderShape = e.told("buttonBorderShape") { s = said }
            }
        }
        return s.own == 3 ? Circle() : s.own == 2 ? RoundedRectangle(cornerRadius: s.radius ?? (small ? 5 : large ? 9 : 7), style: .continuous) : Capsule()
    }
    public nonisolated func path(in r: CGRect) -> Path { real(r).path(in: r) }
    public nonisolated func inset(by n: CGFloat) -> some InsettableShape { Less(of: self, by: n) }
    private struct Less: InsettableShape {
        let of: ButtonBorderShape, by: CGFloat
        nonisolated func path(in r: CGRect) -> Path { of.real(r).inset(by: by).path(in: r) }
        nonisolated func inset(by n: CGFloat) -> Less { Less(of: of, by: by + n) }
    }
}
extension PickerStyle where Self == DefaultPickerStyle { public static var automatic: Self { Self() } }
extension PickerStyle where Self == SegmentedPickerStyle { public static var segmented: Self { Self() } }
extension PickerStyle where Self == MenuPickerStyle { public static var menu: Self { Self() } }
extension PickerStyle where Self == WheelPickerStyle { public static var wheel: Self { Self() } }
extension PickerStyle where Self == InlinePickerStyle { public static var inline: Self { Self() } }
public struct NavigationLinkPickerStyle: PickerStyle { public nonisolated init() {} }
extension PickerStyle where Self == NavigationLinkPickerStyle { public static var navigationLink: Self { Self() } }
public struct TabsPickerStyle: PickerStyle { public nonisolated init() {} }
extension PickerStyle where Self == TabsPickerStyle { public static var tabs: Self { Self() } }
/// Pictures next to one another in a menu; elsewhere it is segmented.
public struct PalettePickerStyle: PickerStyle { public nonisolated init() {} }
extension PickerStyle where Self == PalettePickerStyle { public static var palette: Self { Self() } }
/// How a palette shows what is picked: on a ground, as another variant of its symbol, or not at all.
public struct PaletteSelectionEffect: Sendable, Equatable {
    enum Own: Sendable, Equatable { case automatic, custom, variant(SymbolVariants) }
    let own: Own
    public static var automatic: Self { Self(own: .automatic) }
    public static var custom: Self { Self(own: .custom) }
    public static func symbolVariant(_ v: SymbolVariants) -> Self { Self(own: .variant(v)) }
}
extension View { public nonisolated func paletteSelectionEffect(_ e: PaletteSelectionEffect) -> some View { kept("paletteSelectionEffect", e) } }

public struct DatePickerComponents: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let hourAndMinute = Self(rawValue: 1), date = Self(rawValue: 2) }
public struct DatePicker<Label: View>: Basic {
    public typealias Components = DatePickerComponents
    let selection: Binding<Date>, from: Date?, to: Date?, shown: Components, label: Label
    public nonisolated init(selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) { (self.selection, from, to, shown, self.label) = (selection, nil, nil, displayedComponents, label()) }
    public nonisolated init(selection: Binding<Date>, in r: ClosedRange<Date>, displayedComponents: Components = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) { (self.selection, from, to, shown, self.label) = (selection, r.lowerBound, r.upperBound, displayedComponents, label()) }
    public nonisolated init(selection: Binding<Date>, in r: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) { (self.selection, from, to, shown, self.label) = (selection, r.lowerBound, nil, displayedComponents, label()) }
    public nonisolated init(selection: Binding<Date>, in r: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) { (self.selection, from, to, shown, self.label) = (selection, nil, r.upperBound, displayedComponents, label()) }
}
extension DatePicker where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(selection: selection, displayedComponents: displayedComponents) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(selection: selection, displayedComponents: displayedComponents) { Text(s) } }
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Date>, in r: ClosedRange<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(selection: selection, in: r, displayedComponents: displayedComponents) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Date>, in r: ClosedRange<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(selection: selection, in: r, displayedComponents: displayedComponents) { Text(s) } }
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Date>, in r: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(selection: selection, in: r, displayedComponents: displayedComponents) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Date>, in r: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(selection: selection, in: r, displayedComponents: displayedComponents) { Text(s) } }
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Date>, in r: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(selection: selection, in: r, displayedComponents: displayedComponents) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Date>, in r: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(selection: selection, in: r, displayedComponents: displayedComponents) { Text(s) } }
}

public struct Slider<Label: View, ValueLabel: View>: Basic { let value: Binding<Double>, range: ClosedRange<Double>, step: Double?, editing: (Bool) -> Void, label: Label, least: ValueLabel?, most: ValueLabel?, marks: SliderMarks }
extension Slider {
    nonisolated init<V: BinaryFloatingPoint>(_ value: Binding<V>, _ r: ClosedRange<V>, _ step: Double?, _ editing: @escaping (Bool) -> Void, _ label: Label, _ least: ValueLabel?, _ most: ValueLabel?, _ marks: SliderMarks = SliderMarks()) {
        var marks = marks
        if let step { marks.ticks = SliderMarks.steps(Double(r.upperBound) - Double(r.lowerBound), step) }
        self.init(value: Binding(get: { Double(value.wrappedValue) }, set: { value.wrappedValue = V($0) }), range: Double(r.lowerBound)...Double(r.upperBound), step: step, editing: editing, label: label, least: least, most: most, marks: marks)
    }
    public nonisolated init<V: BinaryFloatingPoint>(value: Binding<V>, in r: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder minimumValueLabel: () -> ValueLabel, @ViewBuilder maximumValueLabel: () -> ValueLabel, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint { self.init(value, r, nil, onEditingChanged, label(), minimumValueLabel(), maximumValueLabel()) }
    public nonisolated init<V: BinaryFloatingPoint>(value: Binding<V>, in r: ClosedRange<V>, step: V.Stride, @ViewBuilder label: () -> Label, @ViewBuilder minimumValueLabel: () -> ValueLabel, @ViewBuilder maximumValueLabel: () -> ValueLabel, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint { self.init(value, r, Double(step), onEditingChanged, label(), minimumValueLabel(), maximumValueLabel()) }
}
extension Slider where ValueLabel == EmptyView {
    public nonisolated init<V: BinaryFloatingPoint>(value: Binding<V>, in r: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint { self.init(value, r, nil, onEditingChanged, label(), nil, nil) }
    public nonisolated init<V: BinaryFloatingPoint>(value: Binding<V>, in r: ClosedRange<V>, step: V.Stride, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint { self.init(value, r, Double(step), onEditingChanged, label(), nil, nil) }
}
extension Slider where ValueLabel == EmptyView, Label == EmptyView {
    public nonisolated init<V: BinaryFloatingPoint>(value: Binding<V>, in r: ClosedRange<V> = 0...1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint { self.init(value, r, nil, onEditingChanged, EmptyView(), nil, nil) }
    public nonisolated init<V: BinaryFloatingPoint>(value: Binding<V>, in r: ClosedRange<V>, step: V.Stride, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint { self.init(value, r, Double(step), onEditingChanged, EmptyView(), nil, nil) }
}
public struct Stepper<Label: View>: Basic {
    let up: (() -> Void)?, down: (() -> Void)?, label: Label, editing: (Bool) -> Void
    var now: String?
    public nonisolated init(@ViewBuilder label: () -> Label, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { (up, down, self.label, editing) = (onIncrement, onDecrement, label(), onEditingChanged) }
}
extension Stepper {
    public nonisolated init<V: Strideable>(value: Binding<V>, step: V.Stride = 1, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(label: label, onIncrement: { value.wrappedValue = value.wrappedValue.advanced(by: step) }, onDecrement: { value.wrappedValue = value.wrappedValue.advanced(by: -step) }, onEditingChanged: onEditingChanged); self.now = String(systemNumber: value.wrappedValue) }
    /// At an end of the range there is no further.
    public nonisolated init<V: Strideable>(value: Binding<V>, in r: ClosedRange<V>, step: V.Stride = 1, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {
        let now = value.wrappedValue
        self.init(label: label, onIncrement: now < r.upperBound ? { value.wrappedValue = min(r.upperBound, value.wrappedValue.advanced(by: step)) } : nil, onDecrement: now > r.lowerBound ? { value.wrappedValue = max(r.lowerBound, value.wrappedValue.advanced(by: -step)) } : nil, onEditingChanged: onEditingChanged)
        self.now = String(systemNumber: now)
    }
    // The label last, as it was said before.
    public nonisolated init(onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }, @ViewBuilder label: () -> Label) { self.init(label: label, onIncrement: onIncrement, onDecrement: onDecrement, onEditingChanged: onEditingChanged) }
    public nonisolated init<V: Strideable>(value: Binding<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void, @ViewBuilder label: () -> Label) { self.init(value: value, step: step, label: label, onEditingChanged: onEditingChanged) }
    public nonisolated init<V: Strideable>(value: Binding<V>, in r: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void, @ViewBuilder label: () -> Label) { self.init(value: value, in: r, step: step, label: label, onEditingChanged: onEditingChanged) }
}
extension Stepper where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(label: { Text(k) }, onIncrement: onIncrement, onDecrement: onDecrement, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(label: { Text(s) }, onIncrement: onIncrement, onDecrement: onDecrement, onEditingChanged: onEditingChanged) }
    public nonisolated init<V: Strideable>(_ k: LocalizedStringKey, value: Binding<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(value: value, step: step, label: { Text(k) }, onEditingChanged: onEditingChanged) }
    public nonisolated init<V: Strideable>(_ k: LocalizedStringKey, value: Binding<V>, in r: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(value: value, in: r, step: step, label: { Text(k) }, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, V: Strideable>(_ s: S, value: Binding<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(value: value, step: step, label: { Text(s) }, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, V: Strideable>(_ s: S, value: Binding<V>, in r: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(value: value, in: r, step: step, label: { Text(s) }, onEditingChanged: onEditingChanged) }
}

/// What a field told once: that somebody began or ended, and that return was pressed.
struct FieldTold { var editing: (Bool) -> Void = { _ in }, commit: () -> Void = {}, worth: FieldWorth? }
/// What a field writes of a value that is no text: the value in words, and what the words that were typed make of it.
struct FieldWorth { let words: () -> String, take: (String) -> Void; var atOnce = true }
public struct TextField<Label: View>: Basic { let text: Binding<String>, selection: Binding<TextSelection?>?, prompt: Text?, axis: Axis, label: Label; var told: FieldTold?, isSecret = false; public nonisolated init(text: Binding<String>, prompt: Text? = nil, axis: Axis = .horizontal, @ViewBuilder label: () -> Label) { (self.text, selection, self.prompt, self.axis, self.label) = (text, nil, prompt, axis, label()) } }
extension TextField { nonisolated init(text: Binding<String>, picks: Binding<TextSelection?>?, prompt: Text?, axis: Axis = .horizontal, @ViewBuilder label: () -> Label) { (self.text, selection, self.prompt, self.axis, self.label) = (text, picks, prompt, axis, label()) } }
extension TextField { public nonisolated init(text: Binding<String>, selection: Binding<TextSelection?>, prompt: Text? = nil, axis: Axis? = nil, @ViewBuilder label: () -> Label) { (self.text, self.selection, self.prompt, self.axis, self.label) = (text, selection, prompt, axis ?? .horizontal, label()) } }
extension TextField where Label == Text {
    private nonisolated init(_ label: Text, _ text: Binding<String>, _ selection: Binding<TextSelection?>?, _ prompt: Text?, _ axis: Axis) { (self.text, self.selection, self.prompt, self.axis, self.label) = (text, selection, prompt, axis, label) }
    public nonisolated init(_ k: LocalizedStringKey, text: Binding<String>, prompt: Text? = nil, axis: Axis = .horizontal) { self.init(Text(k), text, nil, prompt, axis) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, text: Binding<String>, prompt: Text? = nil, axis: Axis = .horizontal) { self.init(Text(s), text, nil, prompt, axis) }
    public nonisolated init(_ k: LocalizedStringKey, text: Binding<String>, selection: Binding<TextSelection?>, prompt: Text? = nil, axis: Axis? = nil) { self.init(Text(k), text, selection, prompt, axis ?? .horizontal) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, text: Binding<String>, selection: Binding<TextSelection?>, prompt: Text? = nil, axis: Axis? = nil) { self.init(Text(s), text, selection, prompt, axis ?? .horizontal) }
}
public struct SecureField<Label: View>: Basic { let text: Binding<String>, prompt: Text?, label: Label; var told: FieldTold?; public nonisolated init(text: Binding<String>, prompt: Text? = nil, @ViewBuilder label: () -> Label) { (self.text, self.prompt, self.label) = (text, prompt, label()) } }
extension SecureField where Label == Text { public nonisolated init(_ k: LocalizedStringKey, text: Binding<String>, prompt: Text? = nil) { self.init(text: text, prompt: prompt) { Text(k) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, text: Binding<String>, prompt: Text? = nil) { self.init(text: text, prompt: prompt) { Text(s) } } }
public struct TextEditor: Basic {
    let text: Binding<String>, selection: Binding<TextSelection?>?, rich: RichWords?
    public nonisolated init(text: Binding<String>) { (self.text, selection, rich) = (text, nil, nil) }
    public nonisolated init(text: Binding<String>, selection: Binding<TextSelection?>) { (self.text, self.selection, rich) = (text, selection, nil) }
    nonisolated init(rich r: RichWords) { let t = r.text; (text, selection, rich) = (Binding(get: { String(t.wrappedValue.characters) }, set: { _ in }), nil, r) }
}
public struct SubmitLabel: Sendable { let own: UIReturnKeyType; public static let done = Self(own: .done), go = Self(own: .go), send = Self(own: .send), join = Self(own: .join), route = Self(own: .route), search = Self(own: .search), `return` = Self(own: .default), next = Self(own: .next), `continue` = Self(own: .continue) }
public struct SubmitTriggers: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let text = Self(rawValue: 1), search = Self(rawValue: 2) }
public struct TextInputAutocapitalization: Sendable { let own: UITextAutocapitalizationType; init(own t: UITextAutocapitalizationType) { own = t }; public init?(_ t: UITextAutocapitalizationType) { own = t }; public static var never: Self { Self(own: .none) }; public static var words: Self { Self(own: .words) }; public static var sentences: Self { Self(own: .sentences) }; public static var characters: Self { Self(own: .allCharacters) } }
public struct WritingToolsBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), complete = Self(own: 1), limited = Self(own: 2), disabled = Self(own: 3) }

public struct Menu<Label: View, Content: View>: Basic { let content: Content, label: Label, primary: (() -> Void)?; public nonisolated init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label, primary) = (content(), label(), nil) }; public nonisolated init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, primaryAction: @escaping () -> Void) { (self.content, self.label, primary) = (content(), label(), primaryAction) } }
extension Menu where Label == SwiftUI.Label<Text, Image> { public nonisolated init(_ k: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(k, systemImage: systemImage) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(s, systemImage: systemImage) } } }
extension Menu where Label == SwiftUI.Label<Text, Image> { public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(k, image: image) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: ImageResource, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(s, image: image) } } }
extension Menu where Label == Text { public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(k) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(s) } } }
extension Menu {
    public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == Text { self.init(content: content, label: { Text(k) }, primaryAction: primaryAction) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == Text { self.init(content: content, label: { Text(s) }, primaryAction: primaryAction) }
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == SwiftUI.Label<Text, Image> { self.init(content: content, label: { SwiftUI.Label(k, systemImage: systemImage) }, primaryAction: primaryAction) }
    public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == SwiftUI.Label<Text, Image> { self.init(content: content, label: { SwiftUI.Label(k, image: image) }, primaryAction: primaryAction) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == SwiftUI.Label<Text, Image> { self.init(content: content, label: { SwiftUI.Label(s, systemImage: systemImage) }, primaryAction: primaryAction) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: ImageResource, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) where Label == SwiftUI.Label<Text, Image> { self.init(content: content, label: { SwiftUI.Label(s, image: image) }, primaryAction: primaryAction) }
}
@MainActor @preconcurrency public struct Link<Label: View>: Basic { let url: URL, label: Label; public nonisolated init(destination: URL, @ViewBuilder label: () -> Label) { (url, self.label) = (destination, label()) } }
extension Link where Label == Text { public nonisolated init(_ k: LocalizedStringKey, destination: URL) { self.init(destination: destination) { Text(k) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, destination: URL) { self.init(destination: destination) { Text(s) } } }
public struct ShareLink<Label: View>: Basic { let items: [Shared], label: Label; fileprivate nonisolated init(all: [Shared], label l: Label) { (items, label) = (all, l) } }
/// One thing that is shared: as it is, as what carries it, and what the sheet shows of it. Its subject and its words are for mail and messages, which nobody has here.
struct Shared {
    let it: Any, carried: () -> NSItemProvider
    var title: Text?, picture: (() -> NSItemProvider)?
    init<T: Transferable>(_ v: T) { (it, carried) = (v, carries(v)) }
    init<T: Transferable, I, J>(_ v: T, _ p: SharePreview<I, J>) { self.init(v); (title, picture) = (p.title, p.image ?? p.icon) }
}
extension ShareLink {
    public nonisolated init<T: Transferable>(item: T, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) { self.init(all: [Shared(item)], label: label()) }
    public nonisolated init<T: Transferable, I: Transferable, J: Transferable>(item: T, subject: Text? = nil, message: Text? = nil, preview: SharePreview<I, J>, @ViewBuilder label: () -> Label) { self.init(all: [Shared(item, preview)], label: label()) }
    public nonisolated init<D: RandomAccessCollection>(items: D, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) where D.Element: Transferable { self.init(all: items.map { Shared($0) }, label: label()) }
    public nonisolated init<D: RandomAccessCollection, I: Transferable, J: Transferable>(items: D, subject: Text? = nil, message: Text? = nil, preview: @escaping (D.Element) -> SharePreview<I, J>, @ViewBuilder label: () -> Label) where D.Element: Transferable { self.init(all: items.map { Shared($0, preview($0)) }, label: label()) }
}
extension ShareLink where Label == DefaultShareLinkLabel {
    private nonisolated init(_ t: Text?, _ all: [Shared]) { self.init(all: all, label: t.map { DefaultShareLinkLabel(title: $0) } ?? DefaultShareLinkLabel()) }
    public nonisolated init<T: Transferable>(item: T, subject: Text? = nil, message: Text? = nil) { self.init(nil, [Shared(item)]) }
    public nonisolated init<T: Transferable, I: Transferable, J: Transferable>(item: T, subject: Text? = nil, message: Text? = nil, preview: SharePreview<I, J>) { self.init(nil, [Shared(item, preview)]) }
    public nonisolated init<D: RandomAccessCollection>(items: D, subject: Text? = nil, message: Text? = nil) where D.Element: Transferable { self.init(nil, items.map { Shared($0) }) }
    public nonisolated init<D: RandomAccessCollection, I: Transferable, J: Transferable>(items: D, subject: Text? = nil, message: Text? = nil, preview: @escaping (D.Element) -> SharePreview<I, J>) where D.Element: Transferable { self.init(nil, items.map { Shared($0, preview($0)) }) }
    public nonisolated init<T: Transferable>(_ k: LocalizedStringKey, item: T, subject: Text? = nil, message: Text? = nil) { self.init(Text(k), [Shared(item)]) }
    public nonisolated init<T: Transferable, I: Transferable, J: Transferable>(_ k: LocalizedStringKey, item: T, subject: Text? = nil, message: Text? = nil, preview: SharePreview<I, J>) { self.init(Text(k), [Shared(item, preview)]) }
    public nonisolated init<D: RandomAccessCollection>(_ k: LocalizedStringKey, items: D, subject: Text? = nil, message: Text? = nil) where D.Element: Transferable { self.init(Text(k), items.map { Shared($0) }) }
    public nonisolated init<D: RandomAccessCollection, I: Transferable, J: Transferable>(_ k: LocalizedStringKey, items: D, subject: Text? = nil, message: Text? = nil, preview: @escaping (D.Element) -> SharePreview<I, J>) where D.Element: Transferable { self.init(Text(k), items.map { Shared($0, preview($0)) }) }
    @_disfavoredOverload public nonisolated init<T: Transferable>(_ k: LocalizedStringResource, item: T, subject: Text? = nil, message: Text? = nil) { self.init(Text(LocalizedStringKey(k)), [Shared(item)]) }
    @_disfavoredOverload public nonisolated init<T: Transferable, I: Transferable, J: Transferable>(_ k: LocalizedStringResource, item: T, subject: Text? = nil, message: Text? = nil, preview: SharePreview<I, J>) { self.init(Text(LocalizedStringKey(k)), [Shared(item, preview)]) }
    @_disfavoredOverload public nonisolated init<D: RandomAccessCollection>(_ k: LocalizedStringResource, items: D, subject: Text? = nil, message: Text? = nil) where D.Element: Transferable { self.init(Text(LocalizedStringKey(k)), items.map { Shared($0) }) }
    @_disfavoredOverload public nonisolated init<D: RandomAccessCollection, I: Transferable, J: Transferable>(_ k: LocalizedStringResource, items: D, subject: Text? = nil, message: Text? = nil, preview: @escaping (D.Element) -> SharePreview<I, J>) where D.Element: Transferable { self.init(Text(LocalizedStringKey(k)), items.map { Shared($0, preview($0)) }) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, T: Transferable>(_ s: S, item: T, subject: Text? = nil, message: Text? = nil) { self.init(Text(s), [Shared(item)]) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, T: Transferable, I: Transferable, J: Transferable>(_ s: S, item: T, subject: Text? = nil, message: Text? = nil, preview: SharePreview<I, J>) { self.init(Text(s), [Shared(item, preview)]) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, D: RandomAccessCollection>(_ s: S, items: D, subject: Text? = nil, message: Text? = nil) where D.Element: Transferable { self.init(Text(s), items.map { Shared($0) }) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, D: RandomAccessCollection, I: Transferable, J: Transferable>(_ s: S, items: D, subject: Text? = nil, message: Text? = nil, preview: @escaping (D.Element) -> SharePreview<I, J>) where D.Element: Transferable { self.init(Text(s), items.map { Shared($0, preview($0)) }) }
    public nonisolated init<T: Transferable>(_ t: Text, item: T, subject: Text? = nil, message: Text? = nil) { self.init(t, [Shared(item)]) }
    public nonisolated init<T: Transferable, I: Transferable, J: Transferable>(_ t: Text, item: T, subject: Text? = nil, message: Text? = nil, preview: SharePreview<I, J>) { self.init(t, [Shared(item, preview)]) }
    public nonisolated init<D: RandomAccessCollection>(_ t: Text, items: D, subject: Text? = nil, message: Text? = nil) where D.Element: Transferable { self.init(t, items.map { Shared($0) }) }
    public nonisolated init<D: RandomAccessCollection, I: Transferable, J: Transferable>(_ t: Text, items: D, subject: Text? = nil, message: Text? = nil, preview: @escaping (D.Element) -> SharePreview<I, J>) where D.Element: Transferable { self.init(t, items.map { Shared($0, preview($0)) }) }
}
public struct DefaultShareLinkLabel: View { var title = Text(verbatim: String(system: "Share…")); public var body: some View { SwiftUI.Label { title } icon: { Image(systemName: "square.and.arrow.up") } } }
/// What the sheet that shares shows of an item.
public struct SharePreview<Image, Icon> {
    let title: Text
    var image: (() -> NSItemProvider)?, icon: (() -> NSItemProvider)?
}
private func carries<T: Transferable>(_ v: T) -> () -> NSItemProvider { nonisolated(unsafe) let v = v; return { let p = NSItemProvider(); p.register(v); return p } }
extension SharePreview where Image == Never, Icon == Never { public init(_ k: LocalizedStringKey) { self.init(title: Text(k)) }; public init(_ t: Text) { self.init(title: t) }; @_disfavoredOverload public init(_ k: LocalizedStringResource) { self.init(title: Text(LocalizedStringKey(k))) }; @_disfavoredOverload public init<S: StringProtocol>(_ s: S) { self.init(title: Text(s)) } }
extension SharePreview where Image: Transferable, Icon == Never { public init(_ k: LocalizedStringKey, image: Image) { self.init(title: Text(k), image: carries(image)) }; public init(_ t: Text, image: Image) { self.init(title: t, image: carries(image)) }; @_disfavoredOverload public init(_ k: LocalizedStringResource, image: Image) { self.init(title: Text(LocalizedStringKey(k)), image: carries(image)) }; @_disfavoredOverload public init<S: StringProtocol>(_ s: S, image: Image) { self.init(title: Text(s), image: carries(image)) } }
extension SharePreview where Image == Never, Icon: Transferable { public init(_ k: LocalizedStringKey, icon: Icon) { self.init(title: Text(k), icon: carries(icon)) }; public init(_ t: Text, icon: Icon) { self.init(title: t, icon: carries(icon)) }; @_disfavoredOverload public init(_ k: LocalizedStringResource, icon: Icon) { self.init(title: Text(LocalizedStringKey(k)), icon: carries(icon)) }; @_disfavoredOverload public init<S: StringProtocol>(_ s: S, icon: Icon) { self.init(title: Text(s), icon: carries(icon)) } }
extension SharePreview where Image: Transferable, Icon: Transferable { public init(_ k: LocalizedStringKey, image: Image, icon: Icon) { self.init(title: Text(k), image: carries(image), icon: carries(icon)) }; public init(_ t: Text, image: Image, icon: Icon) { self.init(title: t, image: carries(image), icon: carries(icon)) }; @_disfavoredOverload public init(_ k: LocalizedStringResource, image: Image, icon: Icon) { self.init(title: Text(LocalizedStringKey(k)), image: carries(image), icon: carries(icon)) }; @_disfavoredOverload public init<S: StringProtocol>(_ s: S, image: Image, icon: Icon) { self.init(title: Text(s), image: carries(image), icon: carries(icon)) } }
public struct ProgressView<Label: View, CurrentValueLabel: View>: Basic {
    let value: Double?, total: Double, label: Label?, now: CurrentValueLabel?
    /// One that says itself how far it is, and in which words
    var own: Progress?
    /// It goes by the clock.
    var isTimed = false
    /// From one time to another, and whether it gets emptier
    var span: (ClosedRange<Date>, Bool)?
}
extension ProgressView {
    public nonisolated init<V: BinaryFloatingPoint>(value: V?, total: V = 1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) { (self.value, self.total, self.label, now) = (value.map { Double($0) }, Double(total), label(), currentValueLabel()) }
}
extension ProgressView where CurrentValueLabel == EmptyView {
    public nonisolated init() where Label == EmptyView { (value, total, label, now) = (nil, 1, nil, nil) }
    public nonisolated init(_ p: Progress) where Label == EmptyView { self.init(); own = p }
    public nonisolated init(@ViewBuilder label: () -> Label) { (value, total, self.label, now) = (nil, 1, label(), nil) }
    public nonisolated init<V: BinaryFloatingPoint>(value: V?, total: V = 1) where Label == EmptyView { (self.value, self.total, label, now) = (value.map { Double($0) }, Double(total), nil, nil) }
    public nonisolated init<V: BinaryFloatingPoint>(value: V?, total: V = 1, @ViewBuilder label: () -> Label) { (self.value, self.total, self.label, now) = (value.map { Double($0) }, Double(total), label(), nil) }
    public nonisolated init(_ k: LocalizedStringKey) where Label == Text { (value, total, label, now) = (nil, 1, Text(k), nil) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S) where Label == Text { (value, total, label, now) = (nil, 1, Text(s), nil) }
    public nonisolated init<V: BinaryFloatingPoint>(_ k: LocalizedStringKey, value: V?, total: V = 1) where Label == Text { (self.value, self.total, label, now) = (value.map { Double($0) }, Double(total), Text(k), nil) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, V: BinaryFloatingPoint>(_ s: S, value: V?, total: V = 1) where Label == Text { (self.value, self.total, label, now) = (value.map { Double($0) }, Double(total), Text(s), nil) }
}
public struct DisclosureGroup<Label: View, Content: View>: Basic { let open: Binding<Bool>?, content: () -> Content, label: Label; public nonisolated init(isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) { (open, self.content, self.label) = (isExpanded, content, label()) }; public nonisolated init(@ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) { (open, self.content, self.label) = (nil, content, label()) } }
public struct GroupBox<Label: View, Content: View>: Basic { let content: Content, label: Label; public nonisolated init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label) = (content(), label()) } }
extension GroupBox where Label == EmptyView { public nonisolated init(@ViewBuilder content: () -> Content) { self.init(content: content) { EmptyView() } } }
extension GroupBox where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(s) } }
}
extension DisclosureGroup where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(k) } }
    public nonisolated init(_ k: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(s) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(s) } }
}
public struct ControlGroup<Content: View>: Basic { let content: Content; public nonisolated init(@ViewBuilder content: () -> Content) { self.content = content() } }

public struct Section<Parent, Content, Footer> { let header: Parent, content: Content, footer: Footer; var open: Binding<Bool>? = nil }
extension Section: View where Parent: View, Content: View, Footer: View { public typealias Body = Never; public var body: Never { unready("the body of a section") }; public nonisolated init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent, @ViewBuilder footer: () -> Footer) { self.init(header: header(), content: content(), footer: footer()) } }
extension Section where Parent == EmptyView, Footer == EmptyView, Content: View { public nonisolated init(@ViewBuilder content: () -> Content) { self.init(header: EmptyView(), content: content(), footer: EmptyView()) } }
extension Section where Footer == EmptyView, Parent: View, Content: View { public nonisolated init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) { self.init(header: header(), content: content(), footer: EmptyView()) } }
extension Section where Parent == EmptyView, Footer: View, Content: View { public nonisolated init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) { self.init(header: EmptyView(), content: content(), footer: footer()) } }
extension Section where Parent == Text, Footer == EmptyView, Content: View { public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(header: Text(k), content: content(), footer: EmptyView()) }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @ViewBuilder content: () -> Content) { self.init(header: Text(s), content: content(), footer: EmptyView()) } }
public struct List<SelectionValue, Content: View>: Basic { let choice: Choice?, content: Content }
extension List: Choosing {}
extension List where SelectionValue == Never {
    public nonisolated init(@ViewBuilder content: () -> Content) { (choice, self.content) = (nil, content()) }
    @_disfavoredOverload public nonisolated init<D: RandomAccessCollection, R: View>(_ d: D, @ViewBuilder rowContent: @escaping (D.Element) -> R) where D.Element: Identifiable, Content == ForEach<D, D.Element.ID, R> { (choice, content) = (nil, ForEach(d, content: rowContent)) }
    @_disfavoredOverload public nonisolated init<D: RandomAccessCollection, ID: Hashable, R: View>(_ d: D, id: KeyPath<D.Element, ID>, @ViewBuilder rowContent: @escaping (D.Element) -> R) where Content == ForEach<D, ID, R> { (choice, content) = (nil, ForEach(d, id: id, content: rowContent)) }
    public nonisolated init<R: View>(_ r: Range<Int>, @ViewBuilder rowContent: @escaping (Int) -> R) where Content == ForEach<Range<Int>, Int, R> { (choice, content) = (nil, ForEach(r, content: rowContent)) }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, R: View>(_ d: Binding<D>, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Element: Identifiable, D.Index: Hashable, Content == ForEach<LazyMapSequence<D.Indices, (D.Index, D.Element.ID)>, D.Element.ID, R> { (choice, content) = (nil, ForEach(d, content: rowContent)) }
    public nonisolated init<D: MutableCollection & RandomAccessCollection, ID: Hashable, R: View>(_ d: Binding<D>, id: KeyPath<D.Element, ID>, @ViewBuilder rowContent: @escaping (Binding<D.Element>) -> R) where D.Index: Hashable, Content == ForEach<LazyMapSequence<D.Indices, (D.Index, ID)>, ID, R> { (choice, content) = (nil, ForEach(d, id: id, content: rowContent)) }
}
public protocol ListStyle {}
public struct PlainListStyle: ListStyle { public nonisolated init() {} }; public struct InsetGroupedListStyle: ListStyle { public nonisolated init() {} }; public struct GroupedListStyle: ListStyle { public nonisolated init() {} }; public struct SidebarListStyle: ListStyle { public nonisolated init() {} }; public struct InsetListStyle: ListStyle { public nonisolated init() {} }
extension ListStyle where Self == PlainListStyle { public nonisolated static var plain: Self { Self() } }
extension ListStyle where Self == InsetGroupedListStyle { public nonisolated static var insetGrouped: Self { Self() } }
extension ListStyle where Self == GroupedListStyle { public nonisolated static var grouped: Self { Self() } }
extension ListStyle where Self == SidebarListStyle { public nonisolated static var sidebar: Self { Self() } }
extension ListStyle where Self == InsetListStyle { public nonisolated static var inset: Self { Self() } }
public struct Form<Content: View>: Basic { let content: Content; public nonisolated init(@ViewBuilder content: () -> Content) { self.content = content() } }
/// A `Form` of anything, for the list that it is made as.
protocol Filled {}
extension Form: Filled {}
/// To a view of its own, or to the one that the stack has for a value.
public struct NavigationLink<Label: View, Destination: View>: Basic {
    let to: Destination?, value: AnyHashable?, label: Label
    /// Whether it is open, where the app keeps that.
    var open: Binding<Bool>?
    public nonisolated init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) { (to, value, self.label) = (destination(), nil, label()) }
    public nonisolated init(isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) { (to, value, self.label, open) = (destination(), nil, label(), isActive) }
    public nonisolated init(destination: Destination, isActive: Binding<Bool>, @ViewBuilder label: () -> Label) { self.init(isActive: isActive, destination: { destination }, label: label) }
    public nonisolated init<V: Hashable>(tag: V, selection: Binding<V?>, @ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) { self.init(isActive: Binding(get: { selection.wrappedValue == tag }, set: { if $0 { selection.wrappedValue = tag } else if selection.wrappedValue == tag { selection.wrappedValue = nil } }), destination: destination, label: label) }
    public nonisolated init<V: Hashable>(destination: Destination, tag: V, selection: Binding<V?>, @ViewBuilder label: () -> Label) { self.init(tag: tag, selection: selection, destination: { destination }, label: label) }
}
extension NavigationLink where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination) { self.init(isActive: isActive, destination: destination) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination) { self.init(isActive: isActive, destination: destination) { Text(s) } }
    public nonisolated init(_ k: LocalizedStringKey, destination: Destination, isActive: Binding<Bool>) { self.init(destination: destination, isActive: isActive) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, destination: Destination, isActive: Binding<Bool>) { self.init(destination: destination, isActive: isActive) { Text(s) } }
    public nonisolated init<V: Hashable>(_ k: LocalizedStringKey, tag: V, selection: Binding<V?>, @ViewBuilder destination: () -> Destination) { self.init(tag: tag, selection: selection, destination: destination) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, V: Hashable>(_ s: S, tag: V, selection: Binding<V?>, @ViewBuilder destination: () -> Destination) { self.init(tag: tag, selection: selection, destination: destination) { Text(s) } }
    public nonisolated init<V: Hashable>(_ k: LocalizedStringKey, destination: Destination, tag: V, selection: Binding<V?>) { self.init(destination: destination, tag: tag, selection: selection) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, V: Hashable>(_ s: S, destination: Destination, tag: V, selection: Binding<V?>) { self.init(destination: destination, tag: tag, selection: selection) { Text(s) } }
}
extension NavigationLink where Destination == Never {
    public nonisolated init<P: Hashable>(value: P?, @ViewBuilder label: () -> Label) { (to, self.value, self.label) = (nil, value.map { AnyHashable($0) }, label()) }
}
extension NavigationLink where Label == Text, Destination == Never {
    public nonisolated init<P: Hashable>(_ k: LocalizedStringKey, value: P?) { self.init(value: value) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, P: Hashable>(_ s: S, value: P?) { self.init(value: value) { Text(s) } }
}
extension NavigationLink where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(s) } }
}
public struct ContentUnavailableView<Label: View, Description: View, Actions: View>: Basic { let label: Label, about: Description, actions: Actions; public nonisolated init(@ViewBuilder label: () -> Label, @ViewBuilder description: () -> Description = { EmptyView() }, @ViewBuilder actions: () -> Actions = { EmptyView() }) { (self.label, about, self.actions) = (label(), description(), actions()) } }

extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, description: Text? = nil) { self.init { SwiftUI.Label(k, systemImage: systemImage) } description: { description } }
    public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, description: Text? = nil) { self.init { SwiftUI.Label(k, image: image) } description: { description } }
    public nonisolated init(_ k: LocalizedStringKey, image: String, description: Text? = nil) { self.init { SwiftUI.Label(k, image: image) } description: { description } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, description: Text? = nil) { self.init { SwiftUI.Label(s, systemImage: systemImage) } description: { description } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: ImageResource, description: Text? = nil) { self.init { SwiftUI.Label(s, image: image) } description: { description } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: String, description: Text? = nil) { self.init { SwiftUI.Label(s, image: image) } description: { description } }
}

public enum SearchUnavailableContent {
    nonisolated public struct Label: View { let text: String?; public var body: some View { SwiftUI.Label { Text(verbatim: text.map { String(system: "No Results for “{0}”", $0) } ?? String(system: "No Results", as: "view")) } icon: { Image(systemName: "magnifyingglass").accessibilityLabel(Text(verbatim: "Magnifying glass")) } } }
    nonisolated public struct Description: View { public var body: some View { Text(verbatim: String(system: "Check the spelling or try a new search.")) } }
    nonisolated public struct Actions: View { public var body: some View { EmptyView() } }
}
extension ContentUnavailableView where Label == SearchUnavailableContent.Label, Description == SearchUnavailableContent.Description, Actions == SearchUnavailableContent.Actions {
    /// Nothing was found. What was searched for, without what is empty around it, is said if there is any.
    public nonisolated static func search(text: String) -> Self {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return Self { SearchUnavailableContent.Label(text: t.isEmpty ? nil : t) } description: { SearchUnavailableContent.Description() } actions: { SearchUnavailableContent.Actions() }
    }
    public nonisolated static var search: Self { search(text: "") }
}

/// The system's button that reads the clipboard without asking.
public struct PasteButton: Basic { let types: [UTType], given: ([NSItemProvider]) -> Void
    public nonisolated init(supportedContentTypes: [UTType], payloadAction: @escaping ([NSItemProvider]) -> Void) { (types, given) = (supportedContentTypes, payloadAction) }
    public nonisolated init<T: Transferable>(payloadType: T.Type, onPaste: @escaping ([T]) -> Void) { types = T.importedTypes; given = { Loading($0.filter { $0.carries(T.self) }, onPaste).start() } }
}
public struct ColorPicker<Label: View>: Basic { let selection: Binding<Color>, supportsOpacity: Bool, label: Label; public nonisolated init(selection: Binding<Color>, supportsOpacity: Bool = true, @ViewBuilder label: () -> Label) { (self.selection, self.supportsOpacity, self.label) = (selection, supportsOpacity, label()) } }
extension ColorPicker {
    public nonisolated init(selection: Binding<CGColor>, supportsOpacity: Bool = true, @ViewBuilder label: () -> Label) { self.init(selection: Binding<Color>(get: { Color(cgColor: selection.wrappedValue) }, set: { selection.wrappedValue = UIColor($0).cgColor }), supportsOpacity: supportsOpacity, label: label) }
}
extension ColorPicker where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<CGColor>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(k) } }
    @_disfavoredOverload public nonisolated init(_ r: LocalizedStringResource, selection: Binding<CGColor>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(r) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<CGColor>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(s) } }
}
extension ColorPicker where Label == Text { public nonisolated init(_ k: LocalizedStringKey, selection: Binding<Color>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(k) } }; @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, selection: Binding<Color>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(s) } } }
