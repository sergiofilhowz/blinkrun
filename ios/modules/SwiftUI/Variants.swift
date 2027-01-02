@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// The other ways to make what Controls.swift has: for several values at once, with a name for what is chosen now, by the
// resource of a picture, with a format, over a stretch of time.

// MARK: A picker

/// It is for all of them: what the first has is shown, what the others have is picked too, and picking gives it to each.
private nonisolated func shared<C: RandomAccessCollection, V: Hashable>(_ all: C, _ path: KeyPath<C.Element, Binding<V>>) -> (Binding<V>, [V]) {
    let every = all.map { $0[keyPath: path] }
    guard let first = every.first else { fatalError("a Picker has no sources") }
    return (Binding(get: { first.wrappedValue }, set: { new in every.forEach { $0.wrappedValue = new } }), every.dropFirst().map(\.wrappedValue).filter { $0 != first.wrappedValue })
}
extension Picker {
    /// What it says is chosen, in the app's own words.
    public nonisolated init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> some View) {
        self.init(selection: selection, content: content, label: label); now = AnyView(currentValueLabel())
    }
    public nonisolated init<C: RandomAccessCollection>(sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        let (one, apart) = shared(sources, selection)
        self.init(selection: one, content: content, label: label); also = apart
    }
    public nonisolated init<C: RandomAccessCollection>(sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> some View) {
        self.init(sources: sources, selection: selection, content: content, label: label); now = AnyView(currentValueLabel())
    }
}
extension Picker where Label == Text {
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { Text(k) }) }
    public nonisolated init(_ k: LocalizedStringKey, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { Text(k) }, currentValueLabel: currentValueLabel) }
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { Text(k) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { Text(k) }) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { Text(k) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { Text(k) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ k: S, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { Text(k) }) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ k: S, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { Text(k) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ k: S, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { Text(k) }, currentValueLabel: currentValueLabel) }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(k, systemImage: systemImage) }) }
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(k, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(k, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(LocalizedStringKey(k), systemImage: systemImage) }) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(LocalizedStringKey(k), systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(LocalizedStringKey(k), systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ k: S, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(k, systemImage: systemImage) }) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ k: S, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(k, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ k: S, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(k, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content, label: { SwiftUI.Label(k, image: image) }) }
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(k, image: image) }) }
    public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(k, image: image) }, currentValueLabel: currentValueLabel) }
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(k, image: image) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content, label: { SwiftUI.Label(LocalizedStringKey(k), image: image) }) }
    @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(LocalizedStringKey(k), image: image) }) }
    @_disfavoredOverload public nonisolated init(_ k: LocalizedStringResource, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(LocalizedStringKey(k), image: image) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(LocalizedStringKey(k), image: image) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ k: S, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content, label: { SwiftUI.Label(k, image: image) }) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ k: S, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(k, image: image) }) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ k: S, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(k, image: image) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ k: S, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(k, image: image) }, currentValueLabel: currentValueLabel) }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringKey, image: ImageResource, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn) { SwiftUI.Label(k, image: image) } }
    @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, image: ImageResource, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn) { SwiftUI.Label(LocalizedStringKey(k), image: image) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, C: RandomAccessCollection>(_ k: S, image: ImageResource, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn) { SwiftUI.Label(k, image: image) } }
    @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, systemImage: String, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(LocalizedStringKey(k), systemImage: systemImage, sources: sources, isOn: isOn) }
}
extension Toggle where Label == Text { @_disfavoredOverload public nonisolated init<C: RandomAccessCollection>(_ k: LocalizedStringResource, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(LocalizedStringKey(k), sources: sources, isOn: isOn) } }
extension ControlGroup {
    public nonisolated init<C: View>(_ k: LocalizedStringKey, image: ImageResource, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Label<Text, Image>> { self.init(content: content) { Label(k, image: image) } }
    @_disfavoredOverload public nonisolated init<C: View>(_ k: LocalizedStringResource, image: ImageResource, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Label<Text, Image>> { self.init(content: content) { Label(LocalizedStringKey(k), image: image) } }
    @_disfavoredOverload public nonisolated init<C: View, S: StringProtocol>(_ k: S, image: ImageResource, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Label<Text, Image>> { self.init(content: content) { Label(k, image: image) } }
    @_disfavoredOverload public nonisolated init<C: View>(_ r: LocalizedStringResource, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Text> { self.init(content: content) { Text(r) } }
    @_disfavoredOverload public nonisolated init<C: View>(_ r: LocalizedStringResource, systemImage: String, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Label<Text, Image>> { self.init(content: content) { Label(r, systemImage: systemImage) } }
    /// The one that a style was given, as the styles outside of it have it.
    public nonisolated init(_ c: ControlGroupStyleConfiguration) where Content == ControlGroupStyleConfiguration.Content { self.init { c.content } }
}
extension GroupBox where Label == GroupBoxStyleConfiguration.Label, Content == GroupBoxStyleConfiguration.Content { public nonisolated init(_ c: GroupBoxStyleConfiguration) { self.init { c.content } label: { c.label } } }
// MARK: A stepper that writes its value

extension Stepper {
    public nonisolated init<F: ParseableFormatStyle>(value: Binding<F.FormatInput>, step: F.FormatInput.Stride = 1, format: F, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String {
        self.init(value: value, step: step, label: label, onEditingChanged: onEditingChanged); now = format.format(value.wrappedValue)
    }
    public nonisolated init<F: ParseableFormatStyle>(value: Binding<F.FormatInput>, in r: ClosedRange<F.FormatInput>, step: F.FormatInput.Stride = 1, format: F, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String {
        self.init(value: value, in: r, step: step, label: label, onEditingChanged: onEditingChanged); now = format.format(value.wrappedValue)
    }
}
extension Stepper where Label == Text {
    public nonisolated init<F: ParseableFormatStyle>(_ k: LocalizedStringKey, value: Binding<F.FormatInput>, step: F.FormatInput.Stride = 1, format: F, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String { self.init(value: value, step: step, format: format, label: { Text(k) }, onEditingChanged: onEditingChanged) }
    public nonisolated init<F: ParseableFormatStyle>(_ k: LocalizedStringKey, value: Binding<F.FormatInput>, in r: ClosedRange<F.FormatInput>, step: F.FormatInput.Stride = 1, format: F, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String { self.init(value: value, in: r, step: step, format: format, label: { Text(k) }, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public nonisolated init<F: ParseableFormatStyle>(_ k: LocalizedStringResource, value: Binding<F.FormatInput>, step: F.FormatInput.Stride = 1, format: F, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String { self.init(value: value, step: step, format: format, label: { Text(k) }, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public nonisolated init<F: ParseableFormatStyle>(_ k: LocalizedStringResource, value: Binding<F.FormatInput>, in r: ClosedRange<F.FormatInput>, step: F.FormatInput.Stride = 1, format: F, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String { self.init(value: value, in: r, step: step, format: format, label: { Text(k) }, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, F: ParseableFormatStyle>(_ k: S, value: Binding<F.FormatInput>, step: F.FormatInput.Stride = 1, format: F, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String { self.init(value: value, step: step, format: format, label: { Text(k) }, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, F: ParseableFormatStyle>(_ k: S, value: Binding<F.FormatInput>, in r: ClosedRange<F.FormatInput>, step: F.FormatInput.Stride = 1, format: F, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String { self.init(value: value, in: r, step: step, format: format, label: { Text(k) }, onEditingChanged: onEditingChanged) }
}

// MARK: How far a stretch of time is

/// Some times, one after the other, and none after the last
struct Until: TimelineSchedule {
    let from: Date, by: TimeInterval, to: Date
    struct Entries: Sequence, IteratorProtocol { var next_: Date?; let by: TimeInterval, to: Date; mutating func next() -> Date? { defer { next_ = next_.flatMap { $0 >= to ? nil : min(to, $0 + by) } }; return next_ } }
    func entries(from start: Date, mode: TimelineScheduleMode) -> Entries { Entries(next_: from > start ? from : from + (start.timeIntervalSince(from) / by).rounded(.down) * by, by: by, to: to) }
}
/// How much of the time is left, or is over.
public struct DefaultDateProgressLabel: View {
    let span: ClosedRange<Date>, down: Bool
    public var body: some View { Text(timerInterval: span, countsDown: down) }
}
extension ProgressView {
    public nonisolated init(timerInterval t: ClosedRange<Date>, countsDown: Bool = true, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) { (value, total, self.label, now, span) = (0, 1, label(), currentValueLabel(), (t, countsDown)) }
}
extension ProgressView where CurrentValueLabel == DefaultDateProgressLabel {
    public nonisolated init(timerInterval t: ClosedRange<Date>, countsDown: Bool = true, @ViewBuilder label: () -> Label) { self.init(timerInterval: t, countsDown: countsDown, label: label) { DefaultDateProgressLabel(span: t, down: countsDown) } }
    public nonisolated init(timerInterval t: ClosedRange<Date>, countsDown: Bool = true) where Label == EmptyView { self.init(timerInterval: t, countsDown: countsDown) {} }
}

// MARK: Other names

public typealias ContentBuilder = ViewBuilder
public typealias EmptyContent = EmptyView
public struct DefaultToggleStyle: ToggleStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Toggle(c).toggleStyle(.switch) } }
extension ToggleStyle where Self == DefaultToggleStyle { public nonisolated static var automatic: Self { Self() } }
public struct DefaultListStyle: ListStyle { public nonisolated init() {} }
extension ListStyle where Self == DefaultListStyle { public nonisolated static var automatic: Self { Self() } }
/// What a screen wants to be, light or dark, as a preference: what `preferredColorScheme(_:)` says.
public struct PreferredColorSchemeKey: PreferenceKey { public typealias Value = ColorScheme?; public static func reduce(value: inout Value, nextValue: () -> Value) { value = value ?? nextValue() } }
extension CommandGroupPlacement { public static let importExport = Self(own: "importExport"), windowArrangement = Self(own: "windowArrangement") }
extension Tab where Label == EmptyView { public nonisolated init(value: Value, @ViewBuilder content: () -> Content) { self.init(value: value, role: nil, content: content) { EmptyView() } } }
extension Tab where Value == Never, Label == EmptyView { public nonisolated init(@ViewBuilder content: () -> Content) { self.init(role: nil, content: content) { EmptyView() } } }
extension NavigationLink {
    /// Where there are two columns, whether it leads to the second one. In a stack it is the same.
    public nonisolated func isDetailLink(_ b: Bool) -> some View { kept("isDetailLink", b) }
}
/// What one may ask of how a view of UIKit's is laid out: nothing by a name of its own
public struct _PlatformViewRepresentableLayoutOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue } }
extension UIViewRepresentable { public typealias LayoutOptions = _PlatformViewRepresentableLayoutOptions }
extension UIViewControllerRepresentable { public typealias LayoutOptions = _PlatformViewRepresentableLayoutOptions }
extension TabViewCustomization { public mutating func resetSectionOrder() {} }
extension RoundedRectangularShapeCorners { public init(all: Edge.Corner.Style) { self.init(topLeading: all, topTrailing: all, bottomLeading: all, bottomTrailing: all) } }
extension View {
    /// Turned over where one reads the other way, as a whole: what is in it was made for one of the two.
    public nonisolated func layoutDirectionBehavior(_ b: LayoutDirectionBehavior) -> some View { kept("layoutDirectionBehavior", b) }
}

// MARK: Names that say nothing to a phone, or to an app that runs

/// How much care a question asks for. Only a Mac looks different for it.
public struct DialogSeverity: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), standard = Self(own: 1), critical = Self(own: 2) }
/// What Xcode's library offers of an app: the app itself never asks.
public struct LibraryItem {
    public struct Category: Hashable, Sendable { let own: Int; public static let effects = Self(own: 0), layout = Self(own: 1), controls = Self(own: 2), other = Self(own: 3) }
    public init<V: View>(_ snippet: @autoclosure @escaping () -> V, visible: Bool = true, title: String? = nil, category: Category = .other, matchingSignature: String? = nil) {}
}
@resultBuilder public struct LibraryContentBuilder {
    public static func buildExpression(_ expression: LibraryItem) -> [LibraryItem] { [expression] }
    public static func buildExpression<V: View>(_ expression: V) -> [LibraryItem] { [LibraryItem(expression)] }
    public static func buildBlock(_ items: [LibraryItem]...) -> [LibraryItem] { items.flatMap { $0 } }
}
public protocol LibraryContentProvider {
    associatedtype ModifierBase = Any
    @LibraryContentBuilder var views: [LibraryItem] { get }
    @LibraryContentBuilder func modifiers(base: ModifierBase) -> [LibraryItem]
}
extension LibraryContentProvider {
    public var views: [LibraryItem] { [] }
    public func modifiers(base: ModifierBase) -> [LibraryItem] { [] }
}
/// Several things, one after the other, of whatever kind a builder builds
@frozen public struct TupleContent<each Content> {
    public var content: (repeat each Content)
    public init(_ content: (repeat each Content)) { self.content = content }
}
