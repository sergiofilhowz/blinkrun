@_spi(Modules) import SwiftUI

// What is written beside the plot: lines, ticks and words, one of each for some of the values.

@MainActor @preconcurrency public protocol AxisContent {
    associatedtype Body: AxisContent
    @AxisContentBuilder @MainActor @preconcurrency var body: Self.Body { get }
}
@MainActor @preconcurrency public protocol AxisMark {
    associatedtype Body: AxisMark
    @AxisMarkBuilder @MainActor @preconcurrency var body: Self.Body { get }
}
extension Never: AxisContent, AxisMark {}
extension AxisContent where Body == Never { public var body: Never { unready("the body of \(Self.self)") } }
extension AxisMark where Body == Never { public var body: Never { unready("the body of \(Self.self)") } }
@MainActor protocol KnownAxis: AxisContent { func add(_ to: inout [Marking], _ look: AxisLook) }
@MainActor protocol KnownAxisMark: AxisMark { func add(_ to: inout [Part], _ look: AxisLook) }

/// What is said of the marks of an axis.
struct AxisLook { var ink: (any ShapeStyle)?, font: Font?, shift = CGSize.zero }
/// The marks for one choice of values.
struct Marking { let preset: AxisMarkPreset, position: AxisMarkPosition, values: AxisMarkValues, parts: (AxisValue) -> [Part], look: AxisLook }
/// One thing that is drawn for a value.
struct Part {
    enum Kind { case grid(StrokeStyle?), tick(AxisTick.Length, StrokeStyle?), label(Label) }
    struct Label {
        enum Own { case usual, view(AnyView), words((Datum) -> String?) }
        var own = Own.usual, anchor: UnitPoint?, several: Alignment?, collision = AxisValueLabelCollisionResolution.automatic, offsets: Bool?, turn = AxisValueLabelOrientation.automatic, x: CGFloat?, y: CGFloat?
    }
    var kind: Kind, centred: Bool?, look = AxisLook()
}
@MainActor func partsOf(_ m: any AxisMark, _ look: AxisLook, _ to: inout [Part]) {
    if let m = m as? any KnownAxisMark { return m.add(&to, look) }
    func open<M: AxisMark>(_ m: M, _ to: inout [Part]) { partsOf(m.body, look, &to) }
    open(m, &to)
}
@MainActor func markingsOf(_ a: any AxisContent, _ look: AxisLook, _ to: inout [Marking]) {
    if let a = a as? any KnownAxis { return a.add(&to, look) }
    func open<A: AxisContent>(_ a: A, _ to: inout [Marking]) { markingsOf(a.body, look, &to) }
    open(a, &to)
}

@resultBuilder public struct AxisContentBuilder {
    public static func buildExpression<C: AxisContent>(_ c: C) -> C { c }
    public static func buildBlock() -> _SeveralAxes { _SeveralAxes(all: []) }
    public static func buildBlock<C: AxisContent>(_ c: C) -> C { c }
    public static func buildBlock<each C: AxisContent>(_ c: repeat each C) -> _SeveralAxes { var all: [any AxisContent] = []; repeat all.append(each c); return _SeveralAxes(all: all) }
    public static func buildIf<C: AxisContent>(_ c: C?) -> _SeveralAxes { _SeveralAxes(all: c.map { [$0] } ?? []) }
    public static func buildEither<C: AxisContent>(first: C) -> AnyAxisContent { AnyAxisContent(first) }
    public static func buildEither<C: AxisContent>(second: C) -> AnyAxisContent { AnyAxisContent(second) }
    public static func buildLimitedAvailability<C: AxisContent>(_ c: C) -> AnyAxisContent { AnyAxisContent(c) }
}
public struct _SeveralAxes: AxisContent, KnownAxis { public typealias Body = Never; let all: [any AxisContent]; func add(_ to: inout [Marking], _ look: AxisLook) { for one in all { markingsOf(one, look, &to) } } }
public struct AnyAxisContent: AxisContent, KnownAxis {
    public typealias Body = Never
    let own: any AxisContent
    public nonisolated init(_ c: some AxisContent) { own = c }
    public nonisolated init(erasing c: some AxisContent) { own = c }
    func add(_ to: inout [Marking], _ look: AxisLook) { markingsOf(own, look, &to) }
}
@resultBuilder public struct AxisMarkBuilder {
    public static func buildExpression<C: AxisMark>(_ c: C) -> C { c }
    public static func buildBlock() -> _SeveralAxisMarks { _SeveralAxisMarks(all: []) }
    public static func buildBlock<C: AxisMark>(_ c: C) -> C { c }
    public static func buildBlock<each C: AxisMark>(_ c: repeat each C) -> _SeveralAxisMarks { var all: [any AxisMark] = []; repeat all.append(each c); return _SeveralAxisMarks(all: all) }
    public static func buildIf<C: AxisMark>(_ c: C?) -> _SeveralAxisMarks { _SeveralAxisMarks(all: c.map { [$0] } ?? []) }
    public static func buildEither<C: AxisMark>(first: C) -> AnyAxisMark { AnyAxisMark(first) }
    public static func buildEither<C: AxisMark>(second: C) -> AnyAxisMark { AnyAxisMark(second) }
    public static func buildLimitedAvailability<C: AxisMark>(_ c: C) -> AnyAxisMark { AnyAxisMark(c) }
}
public struct _SeveralAxisMarks: AxisMark, KnownAxisMark { public typealias Body = Never; let all: [any AxisMark]; func add(_ to: inout [Part], _ look: AxisLook) { for one in all { partsOf(one, look, &to) } } }
public struct AnyAxisMark: AxisMark, KnownAxisMark {
    public typealias Body = Never
    let own: any AxisMark
    public nonisolated init(_ m: some AxisMark) { own = m }
    public nonisolated init(erasing m: some AxisMark) { own = m }
    func add(_ to: inout [Part], _ look: AxisLook) { partsOf(own, look, &to) }
}
extension Optional: AxisMark, KnownAxisMark where Wrapped: AxisMark { func add(_ to: inout [Part], _ look: AxisLook) { if let self { partsOf(self, look, &to) } } }
extension Optional: AxisContent, KnownAxis where Wrapped: AxisContent { func add(_ to: inout [Marking], _ look: AxisLook) { if let self { markingsOf(self, look, &to) } } }

// MARK: Said of them

public struct _ChangedAxis<Content: AxisContent>: AxisContent, KnownAxis { public typealias Body = Never; let content: Content, change: (inout AxisLook) -> Void; func add(_ to: inout [Marking], _ look: AxisLook) { var l = look; change(&l); markingsOf(content, l, &to) } }
public struct _ChangedAxisMark<Content: AxisMark>: AxisMark, KnownAxisMark { public typealias Body = Never; let content: Content, change: (inout AxisLook) -> Void; func add(_ to: inout [Part], _ look: AxisLook) { var l = look; change(&l); partsOf(content, l, &to) } }
extension AxisContent {
    public nonisolated func foregroundStyle<S: ShapeStyle>(_ s: S) -> some AxisContent { _ChangedAxis(content: self) { $0.ink = s } }
    public nonisolated func font(_ f: Font?) -> some AxisContent { _ChangedAxis(content: self) { $0.font = f } }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> some AxisContent { _ChangedAxis(content: self) { $0.shift.width += x; $0.shift.height += y } }
    public nonisolated func offset(_ s: CGSize) -> some AxisContent { _ChangedAxis(content: self) { $0.shift.width += s.width; $0.shift.height += s.height } }
    /// An axis is one layer as it is, and nothing can be done to one that would show it.
    public nonisolated func compositingLayer() -> some AxisContent { _ChangedAxis(content: self) { _ in } }
    public nonisolated func compositingLayer<V: View>(@ViewBuilder style: @escaping (PlaceholderContentView<Self>) -> V) -> some AxisContent { let _: Never = unready("a style for the layer of an axis"); return _ChangedAxis(content: self) { _ in } }
}
extension AxisMark {
    public nonisolated func foregroundStyle<S: ShapeStyle>(_ s: S) -> some AxisMark { _ChangedAxisMark(content: self) { $0.ink = s } }
    public nonisolated func font(_ f: Font?) -> some AxisMark { _ChangedAxisMark(content: self) { $0.font = f } }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> some AxisMark { _ChangedAxisMark(content: self) { $0.shift.width += x; $0.shift.height += y } }
    public nonisolated func offset(_ s: CGSize) -> some AxisMark { _ChangedAxisMark(content: self) { $0.shift.width += s.width; $0.shift.height += s.height } }
    public nonisolated func compositingLayer() -> some AxisMark { _ChangedAxisMark(content: self) { _ in } }
}

// MARK: Which values, and where

public struct AxisMarkPosition: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), leading = Self(own: 1), trailing = Self(own: 2), top = Self(own: 3), bottom = Self(own: 4) }
public struct AxisMarkPreset: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), extended = Self(own: 1), aligned = Self(own: 2), inset = Self(own: 3) }
/// The values that an axis has marks for.
public struct AxisMarkValues {
    enum Own { case automatic(Int?, Double?), stride(Double), steps(Calendar.Component, Int, Calendar?), these([Datum]) }
    let own: Own
    var low: Bool?, high: Bool?
    public static var automatic: Self { Self(own: .automatic(nil, nil)) }
    public static func automatic(desiredCount: Int? = nil, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> Self { Self(own: .automatic(desiredCount, nil), low: roundLowerBound, high: roundUpperBound) }
    public static func automatic<P: Plottable & BinaryInteger>(minimumStride: P, desiredCount: Int? = nil, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> Self { Self(own: .automatic(desiredCount, Double(minimumStride)), low: roundLowerBound, high: roundUpperBound) }
    @_disfavoredOverload public static func automatic<P: Plottable & BinaryFloatingPoint>(minimumStride: P, desiredCount: Int? = nil, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> Self { Self(own: .automatic(desiredCount, Double(minimumStride)), low: roundLowerBound, high: roundUpperBound) }
    public static func stride<P: Plottable & BinaryInteger>(by s: P, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> Self { Self(own: .stride(Double(s)), low: roundLowerBound, high: roundUpperBound) }
    @_disfavoredOverload public static func stride<P: Plottable & BinaryFloatingPoint>(by s: P, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> Self { Self(own: .stride(Double(s)), low: roundLowerBound, high: roundUpperBound) }
    public static func stride(by c: Calendar.Component, count: Int = 1, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil, calendar: Calendar? = nil) -> Self { Self(own: .steps(c, count, calendar), low: roundLowerBound, high: roundUpperBound) }
}
/// A value that an axis has marks for, and which one of them it is.
public struct AxisValue {
    public let index: Int, count: Int
    let own: Datum
    public func `as`<P: Plottable>(_ type: P.Type) -> P? { P(own) }
}
public struct AxisValueLabelOrientation: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), horizontal = Self(own: 1), vertical = Self(own: 2), verticalReversed = Self(own: 3) }
/// What becomes of words that would lie over each other.
public struct AxisValueLabelCollisionResolution: Hashable, Sendable {
    enum Own: Hashable, Sendable { case automatic, greedy(Int, CGFloat?), truncate, disabled }
    let own: Own
    public static let automatic = Self(own: .automatic), greedy = Self(own: .greedy(0, nil)), truncate = Self(own: .truncate), disabled = Self(own: .disabled)
    public static func greedy(priority: Int = 0, minimumSpacing: CGFloat? = nil) -> Self { Self(own: .greedy(priority, minimumSpacing)) }
}

public struct AxisMarks<Content: AxisMark>: AxisContent, KnownAxis {
    public typealias Body = Never
    let preset: AxisMarkPreset, position: AxisMarkPosition, values: AxisMarkValues, content: (AxisValue) -> Content
    func add(_ to: inout [Marking], _ look: AxisLook) { to.append(Marking(preset: preset, position: position, values: values, parts: { [content] v in var all: [Part] = []; partsOf(content(v), look, &all); return all }, look: look)) }
    public nonisolated init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, @AxisMarkBuilder content: @escaping (AxisValue) -> Content) { (self.preset, self.position, self.values, self.content) = (preset, position, values, content) }
    public nonisolated init<V: Plottable>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [V], @AxisMarkBuilder content: @escaping (AxisValue) -> Content) { self.init(preset: preset, position: position, values: AxisMarkValues(own: .these(values.map(\.datum))), content: content) }
    /// The same marks for every value
    public nonisolated init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, @AxisMarkBuilder content: @escaping () -> Content) { self.init(preset: preset, position: position, values: values) { _ in content() } }
    public nonisolated init<V: Plottable>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [V], @AxisMarkBuilder content: @escaping () -> Content) { self.init(preset: preset, position: position, values: values) { _ in content() } }
}
/// The line, the tick and the words that an axis has when nobody says which.
public struct _UsualMarks: AxisMark, KnownAxisMark {
    public typealias Body = Never
    let stroke: StrokeStyle?, words: ((Datum) -> String?)?
    func add(_ to: inout [Part], _ look: AxisLook) { to.append(Part(kind: .grid(stroke), look: look)); to.append(Part(kind: .tick(AxisTick.Length(own: .usual), stroke), look: look)); var l = Part.Label(); if let words { l.own = .words(words) }; to.append(Part(kind: .label(l), look: look)) }
}
extension AxisMarks where Content == _UsualMarks {
    public nonisolated init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, stroke: StrokeStyle? = nil) { self.init(preset: preset, position: position, values: values) { _ in _UsualMarks(stroke: stroke, words: nil) } }
    public nonisolated init<V: Plottable>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [V], stroke: StrokeStyle? = nil) { self.init(preset: preset, position: position, values: values) { _ in _UsualMarks(stroke: stroke, words: nil) } }
    public nonisolated init<F: FormatStyle>(format: F, preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, stroke: StrokeStyle? = nil) where F.FormatInput: Plottable, F.FormatOutput == String { self.init(preset: preset, position: position, values: values) { _ in _UsualMarks(stroke: stroke) { F.FormatInput($0).map(format.format) } } }
    public nonisolated init<F: FormatStyle, V: Plottable>(format: F, preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [V], stroke: StrokeStyle? = nil) where F.FormatInput: Plottable, F.FormatOutput == String { self.init(preset: preset, position: position, values: values) { _ in _UsualMarks(stroke: stroke) { F.FormatInput($0).map(format.format) } } }
}
public struct AxisGridLine: AxisMark, KnownAxisMark {
    public typealias Body = Never
    let centred: Bool?, stroke: StrokeStyle?
    public nonisolated init(centered: Bool? = nil, stroke: StrokeStyle? = nil) { (centred, self.stroke) = (centered, stroke) }
    func add(_ to: inout [Part], _ look: AxisLook) { to.append(Part(kind: .grid(stroke), centred: centred, look: look)) }
}
public struct AxisTick: AxisMark, KnownAxisMark {
    public typealias Body = Never
    public struct Length: Hashable, Sendable {
        /// `usual` is that of an axis that nobody said anything of: it has ticks only for some scales.
        enum Own: Hashable, Sendable { case automatic, usual, label(CGFloat), longest(CGFloat), points(CGFloat) }
        let own: Own
        public static let automatic = Self(own: .automatic), label = Self(own: .label(0)), longestLabel = Self(own: .longest(0))
        public static func label(extendPastBy n: CGFloat = 0) -> Self { Self(own: .label(n)) }
        public static func longestLabel(extendPastBy n: CGFloat = 0) -> Self { Self(own: .longest(n)) }
    }
    let centred: Bool?, length: Length, stroke: StrokeStyle?
    public nonisolated init(centered: Bool? = nil, length: CGFloat, stroke: StrokeStyle? = nil) { (centred, self.length, self.stroke) = (centered, Length(own: .points(length)), stroke) }
    public nonisolated init(centered: Bool? = nil, length: Length = .automatic, stroke: StrokeStyle? = nil) { (centred, self.length, self.stroke) = (centered, length, stroke) }
    func add(_ to: inout [Part], _ look: AxisLook) { to.append(Part(kind: .tick(length, stroke), centred: centred, look: look)) }
}
public struct AxisValueLabel<Content: View>: AxisMark, KnownAxisMark {
    public typealias Body = Never
    let centred: Bool?, label: Part.Label
    func add(_ to: inout [Part], _ look: AxisLook) { to.append(Part(kind: .label(label), centred: centred, look: look)) }
    private nonisolated init(_ own: Part.Label.Own, _ c: Bool?, _ a: UnitPoint?, _ m: Alignment?, _ r: AxisValueLabelCollisionResolution, _ o: Bool?, _ t: AxisValueLabelOrientation, _ x: CGFloat?, _ y: CGFloat?) { (centred, label) = (c, Part.Label(own: own, anchor: a, several: m, collision: r, offsets: o, turn: t, x: x, y: y)) }
    public nonisolated init(centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.init(.view(AnyView(content())), centered, anchor, multiLabelAlignment, collisionResolution, offsetsMarks, orientation, horizontalSpacing, verticalSpacing)
    }
}
extension AxisValueLabel where Content == Text {
    public nonisolated init(centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) {
        self.init(.usual, centered, anchor, multiLabelAlignment, collisionResolution, offsetsMarks, orientation, horizontalSpacing, verticalSpacing)
    }
    public nonisolated init(_ title: LocalizedStringKey, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) {
        self.init(.view(AnyView(Text(title))), centered, anchor, multiLabelAlignment, collisionResolution, offsetsMarks, orientation, horizontalSpacing, verticalSpacing)
    }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ title: S, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) {
        let s = String(title)
        self.init(.words { _ in s }, centered, anchor, multiLabelAlignment, collisionResolution, offsetsMarks, orientation, horizontalSpacing, verticalSpacing)
    }
    public nonisolated init<F: FormatStyle>(format: F, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) where F.FormatInput: Plottable, F.FormatOutput == String {
        self.init(.words { F.FormatInput($0).map(format.format) }, centered, anchor, multiLabelAlignment, collisionResolution, offsetsMarks, orientation, horizontalSpacing, verticalSpacing)
    }
}
