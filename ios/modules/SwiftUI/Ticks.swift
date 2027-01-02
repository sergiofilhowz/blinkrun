import Foundation

// The dots under a slider, where its colour begins, and the part of it that may be used.

public struct SliderTick<V: BinaryFloatingPoint>: SliderTickContent, Identifiable {
    public struct ID: Hashable { let value: V }
    public typealias Value = V
    let value: V, label: AnyView?
    public var id: ID { ID(value: value) }
    public var body: CollectionOfOne<SliderTick<V>> { CollectionOfOne(self) }
    /// What it is called shows on no phone.
    public init(_ value: V) { (self.value, label) = (value, nil) }
    public init(_ value: V, @ViewBuilder label: () -> some View) { (self.value, self.label) = (value, AnyView(label())) }
    public init(_ titleKey: LocalizedStringKey, _ value: V) { self.init(value) { Text(titleKey) } }
    public init(_ titleResource: LocalizedStringResource, _ value: V) { self.init(value) { Text(titleResource) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, _ value: V) { self.init(value) { Text(title) } }
}
/// By where they are on the slider.
extension SliderTick: Comparable {
    public static func == (a: Self, b: Self) -> Bool { a.value == b.value }
    public static func < (a: Self, b: Self) -> Bool { a.value < b.value }
}
public protocol SliderTickContent<Value> {
    associatedtype Value: BinaryFloatingPoint
    associatedtype Body: RandomAccessCollection where Body.Element == SliderTick<Value>
    var body: Body { get }
}
struct SliderTicks<V: BinaryFloatingPoint>: SliderTickContent {
    typealias Value = V
    let body: [SliderTick<V>]
    init(_ all: some Sequence<SliderTick<V>>) { body = Array(all) }
}
@resultBuilder public struct SliderTickBuilder<V: BinaryFloatingPoint> {
    public static func buildExpression(_ content: some SliderTickContent<V>) -> some SliderTickContent<V> { content }
    public static func buildBlock() -> some SliderTickContent<V> { SliderTicks<V>([]) }
    public static func buildBlock(_ content: some SliderTickContent<V>) -> some SliderTickContent<V> { content }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent>(_ c0: C0, _ c1: C1) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body)) }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent, C2: SliderTickContent>(_ c0: C0, _ c1: C1, _ c2: C2) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V, C2.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body) + Array(c2.body)) }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent, C2: SliderTickContent, C3: SliderTickContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V, C2.Value == V, C3.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body) + Array(c2.body) + Array(c3.body)) }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent, C2: SliderTickContent, C3: SliderTickContent, C4: SliderTickContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V, C2.Value == V, C3.Value == V, C4.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body) + Array(c2.body) + Array(c3.body) + Array(c4.body)) }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent, C2: SliderTickContent, C3: SliderTickContent, C4: SliderTickContent, C5: SliderTickContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V, C2.Value == V, C3.Value == V, C4.Value == V, C5.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body) + Array(c2.body) + Array(c3.body) + Array(c4.body) + Array(c5.body)) }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent, C2: SliderTickContent, C3: SliderTickContent, C4: SliderTickContent, C5: SliderTickContent, C6: SliderTickContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V, C2.Value == V, C3.Value == V, C4.Value == V, C5.Value == V, C6.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body) + Array(c2.body) + Array(c3.body) + Array(c4.body) + Array(c5.body) + Array(c6.body)) }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent, C2: SliderTickContent, C3: SliderTickContent, C4: SliderTickContent, C5: SliderTickContent, C6: SliderTickContent, C7: SliderTickContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V, C2.Value == V, C3.Value == V, C4.Value == V, C5.Value == V, C6.Value == V, C7.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body) + Array(c2.body) + Array(c3.body) + Array(c4.body) + Array(c5.body) + Array(c6.body) + Array(c7.body)) }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent, C2: SliderTickContent, C3: SliderTickContent, C4: SliderTickContent, C5: SliderTickContent, C6: SliderTickContent, C7: SliderTickContent, C8: SliderTickContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V, C2.Value == V, C3.Value == V, C4.Value == V, C5.Value == V, C6.Value == V, C7.Value == V, C8.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body) + Array(c2.body) + Array(c3.body) + Array(c4.body) + Array(c5.body) + Array(c6.body) + Array(c7.body) + Array(c8.body)) }
    public static func buildBlock<C0: SliderTickContent, C1: SliderTickContent, C2: SliderTickContent, C3: SliderTickContent, C4: SliderTickContent, C5: SliderTickContent, C6: SliderTickContent, C7: SliderTickContent, C8: SliderTickContent, C9: SliderTickContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9) -> some SliderTickContent<V> where C0.Value == V, C1.Value == V, C2.Value == V, C3.Value == V, C4.Value == V, C5.Value == V, C6.Value == V, C7.Value == V, C8.Value == V, C9.Value == V { SliderTicks<V>(Array(c0.body) + Array(c1.body) + Array(c2.body) + Array(c3.body) + Array(c4.body) + Array(c5.body) + Array(c6.body) + Array(c7.body) + Array(c8.body) + Array(c9.body)) }
    public static func buildIf(_ content: (some SliderTickContent<V>)?) -> some SliderTickContent<V> { SliderTicks<V>(content.map { Array($0.body) } ?? []) }
    public static func buildEither(first: some SliderTickContent<V>) -> some SliderTickContent<V> { SliderTicks<V>(first.body) }
    public static func buildEither(second: some SliderTickContent<V>) -> some SliderTickContent<V> { SliderTicks<V>(second.body) }
}
public struct SliderTickContentForEach<Data: RandomAccessCollection, ID: Hashable, Content: SliderTickContent>: SliderTickContent {
    public typealias Value = Content.Value
    let data: Data, content: (Data.Element) -> Content
    public nonisolated init<V>(_ data: Data, @SliderTickBuilder<V> content: @escaping (Data.Element) -> Content) where ID == V.ID, V: Identifiable, V == Data.Element, Data.Element == Content.Value { (self.data, self.content) = (data, content) }
    public nonisolated init<V>(_ data: Data, id: KeyPath<Data.Element, ID>, @SliderTickBuilder<V> content: @escaping (Data.Element) -> Content) where V == Data.Element, Data.Element == Content.Value { (self.data, self.content) = (data, content) }
    public var body: [SliderTick<Value>] { data.flatMap { Array(content($0).body) } }
}
extension SliderTickContentForEach where Data == Range<Int>, ID == Int {
    public nonisolated init<V>(_ data: Range<Int>, @SliderTickBuilder<V> content: @escaping (Int) -> Content) where V == Content.Value { (self.data, self.content) = (data, content) }
}

/// What a slider has beyond its value and its ends, each as a part of its length.
struct SliderMarks: Sendable {
    var ticks: [Double] = [], from: Double?, usable = 0.0...1.0
    init() {}
    init<V: BinaryFloatingPoint>(_ r: ClosedRange<V>, _ neutral: V?, _ usable: ClosedRange<V>?, _ ticks: [V]) {
        let a = Double(r.lowerBound), long = Double(r.upperBound) - a
        func part(_ v: V) -> Double { long > 0 ? max(0, min(1, (Double(v) - a) / long)) : 0 }
        (from, self.ticks) = (neutral.map(part), ticks.map(part))
        if let usable { self.usable = part(usable.lowerBound)...part(usable.upperBound) }
    }
    /// One at every step.
    static func steps(_ long: Double, _ step: Double) -> [Double] {
        guard long > 0, step > 0, long / step < 1000 else { return [] }
        return (0...Int((long / step + 1e-9).rounded(.down))).map { Double($0) * step / long }
    }
}
extension Slider {
    @_disfavoredOverload public nonisolated init<V: BinaryFloatingPoint>(
        value: Binding<V>, in bounds: ClosedRange<V> = 0...1, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> some View = { EmptyView() },
        @ViewBuilder minimumValueLabel: () -> ValueLabel = { EmptyView() }, @ViewBuilder maximumValueLabel: () -> ValueLabel = { EmptyView() }, onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, nil, onEditingChanged, label(), minimumValueLabel(), maximumValueLabel(), SliderMarks(bounds, neutralValue, enabledBounds, []))
    }
    @_disfavoredOverload public nonisolated init<V: BinaryFloatingPoint>(
        value: Binding<V>, in bounds: ClosedRange<V> = 0...1, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> some View = { EmptyView() },
        @ViewBuilder minimumValueLabel: () -> ValueLabel = { EmptyView() }, @ViewBuilder maximumValueLabel: () -> ValueLabel = { EmptyView() }, @SliderTickBuilder<V> ticks: () -> some SliderTickContent<V>, onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, nil, onEditingChanged, label(), minimumValueLabel(), maximumValueLabel(), SliderMarks(bounds, neutralValue, enabledBounds, ticks().body.map(\.value)))
    }
    /// Every step has its dot, whatever `tick` says of it.
    @_disfavoredOverload public nonisolated init<V: BinaryFloatingPoint>(
        value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> some View = { EmptyView() },
        @ViewBuilder minimumValueLabel: () -> ValueLabel = { EmptyView() }, @ViewBuilder maximumValueLabel: () -> ValueLabel = { EmptyView() }, tick: (V) -> SliderTick<V>? = { _ in nil }, onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where V.Stride: BinaryFloatingPoint {
        var marks = SliderMarks(bounds, neutralValue, enabledBounds, [])
        marks.ticks = SliderMarks.steps(Double(bounds.upperBound) - Double(bounds.lowerBound), Double(step))
        self.init(value, bounds, Double(step), onEditingChanged, label(), minimumValueLabel(), maximumValueLabel(), marks)
    }
}
extension View {
    public nonisolated func sliderThumbVisibility(_ visibility: Visibility) -> some View { kept("sliderThumbVisibility", visibility) }
}
