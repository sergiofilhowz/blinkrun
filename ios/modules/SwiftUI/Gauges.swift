import UIKit

// A value in its range, things in a box, a few controls that belong together, and how a form is made: each by a style that an app can
// write itself.

// MARK: A gauge

/// Sizes, places and inks of the styles aren't measured yet.
public struct Gauge<Label: View, CurrentValueLabel: View, BoundsLabel: View, MarkedValueLabels: View>: Basic {
    let value: Double, label: Label, now: CurrentValueLabel?, least: BoundsLabel?, most: BoundsLabel?, marked: MarkedValueLabels?
    private nonisolated static func part<V: BinaryFloatingPoint>(_ v: V, _ r: ClosedRange<V>) -> Double { r.upperBound > r.lowerBound ? max(0, min(1, Double((v - r.lowerBound) / (r.upperBound - r.lowerBound)))) : 0 }
}
extension Gauge {
    public nonisolated init<V: BinaryFloatingPoint>(value: V, in r: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label) where CurrentValueLabel == EmptyView, BoundsLabel == EmptyView, MarkedValueLabels == EmptyView { (self.value, self.label, now, least, most, marked) = (Self.part(value, r), label(), nil, nil, nil, nil) }
    public nonisolated init<V: BinaryFloatingPoint>(value: V, in r: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) where BoundsLabel == EmptyView, MarkedValueLabels == EmptyView { (self.value, self.label, now, least, most, marked) = (Self.part(value, r), label(), currentValueLabel(), nil, nil, nil) }
    public nonisolated init<V: BinaryFloatingPoint>(value: V, in r: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel, @ViewBuilder markedValueLabels: () -> MarkedValueLabels) where BoundsLabel == EmptyView { (self.value, self.label, now, least, most, marked) = (Self.part(value, r), label(), currentValueLabel(), nil, nil, markedValueLabels()) }
    public nonisolated init<V: BinaryFloatingPoint>(value: V, in r: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel, @ViewBuilder minimumValueLabel: () -> BoundsLabel, @ViewBuilder maximumValueLabel: () -> BoundsLabel) where MarkedValueLabels == EmptyView { (self.value, self.label, now, least, most, marked) = (Self.part(value, r), label(), currentValueLabel(), minimumValueLabel(), maximumValueLabel(), nil) }
    public nonisolated init<V: BinaryFloatingPoint>(value: V, in r: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel, @ViewBuilder minimumValueLabel: () -> BoundsLabel, @ViewBuilder maximumValueLabel: () -> BoundsLabel, @ViewBuilder markedValueLabels: () -> MarkedValueLabels) { (self.value, self.label, now, least, most, marked) = (Self.part(value, r), label(), currentValueLabel(), minimumValueLabel(), maximumValueLabel(), markedValueLabels()) }
}
extension Gauge: Made {
    func made(_ n: Node) -> some View {
        let s = n.env[told: "gaugeStyle"]?.first as? any GaugeStyle ?? DefaultGaugeStyle(), hidden = n.env[told: "labelsHidden"] != nil
        let c = GaugeStyleConfiguration(value: value, label: Given(hidden ? AnyView(EmptyView()) : AnyView(label)), currentValueLabel: now.map { Given($0) }, minimumValueLabel: least.map { Given($0) }, maximumValueLabel: most.map { Given($0) }, markedValueLabels: marked.map { Given($0) })
        return AnyView(erased(s, c)).kept("gauge", label, now as Any, "\(Int((value * 100).rounded()))%")
    }
    private func erased<S: GaugeStyle>(_ s: S, _ c: GaugeStyleConfiguration) -> any View { s.makeBody(configuration: c) }
}
public struct GaugeStyleConfiguration {
    public typealias Label = Given; public typealias CurrentValueLabel = Given; public typealias MinimumValueLabel = Given; public typealias MaximumValueLabel = Given; public typealias MarkedValueLabel = Given
    /// Between 0 and 1, whatever the gauge's range is
    public var value: Double
    public var label: Label, currentValueLabel: CurrentValueLabel?, minimumValueLabel: MinimumValueLabel?, maximumValueLabel: MaximumValueLabel?, markedValueLabels: MarkedValueLabel?
}
@MainActor @preconcurrency public protocol GaugeStyle { associatedtype Body: View; typealias Configuration = GaugeStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct DefaultGaugeStyle: GaugeStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { LinearCapacityGaugeStyle().makeBody(configuration: c) } }
public struct LinearCapacityGaugeStyle: GaugeStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View {
        VStack {
            c.label
            HStack { c.minimumValueLabel; GaugeBar(part: c.value, high: 4, track: EnvironmentValues.system(.systemFill)); c.maximumValueLabel }
            c.currentValueLabel
        }
    }
}
public struct AccessoryLinearCapacityGaugeStyle: GaugeStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            c.label.font(.headline)
            HStack(spacing: 4) { c.minimumValueLabel; GaugeBar(part: c.value, high: 6, track: nil); c.maximumValueLabel }
            c.currentValueLabel.font(.caption)
        }
    }
}
public struct AccessoryLinearGaugeStyle: GaugeStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { HStack(spacing: 4) { c.minimumValueLabel; GaugeBar(part: c.value, high: 6, track: nil, marker: true); c.maximumValueLabel }.font(.system(.caption, design: .rounded, weight: .semibold)) }
}
public struct AccessoryCircularGaugeStyle: GaugeStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View {
        ZStack {
            GaugeRing(part: c.value, open: true)
            (c.currentValueLabel ?? c.label).font(.system(size: 22, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.5).padding(12)
            VStack {
                Spacer(minLength: 0)
                if c.minimumValueLabel != nil || c.maximumValueLabel != nil { HStack(spacing: 6) { c.minimumValueLabel; c.maximumValueLabel }.font(.system(size: 10, weight: .semibold, design: .rounded)) }
                else if c.currentValueLabel != nil { c.label.font(.system(size: 11, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.5).frame(maxWidth: 24) }
            }
        }.frame(width: 58, height: 58)
    }
}
public struct AccessoryCircularCapacityGaugeStyle: GaugeStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View {
        ZStack {
            GaugeRing(part: c.value, open: false)
            (c.currentValueLabel ?? c.label).font(.system(size: 22, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.5).padding(12)
        }.frame(width: 58, height: 58)
    }
}
extension GaugeStyle where Self == DefaultGaugeStyle { public nonisolated static var automatic: Self { Self() } }
extension GaugeStyle where Self == LinearCapacityGaugeStyle { public nonisolated static var linearCapacity: Self { Self() } }
extension GaugeStyle where Self == AccessoryLinearGaugeStyle { public nonisolated static var accessoryLinear: Self { Self() } }
extension GaugeStyle where Self == AccessoryLinearCapacityGaugeStyle { public nonisolated static var accessoryLinearCapacity: Self { Self() } }
extension GaugeStyle where Self == AccessoryCircularGaugeStyle { public nonisolated static var accessoryCircular: Self { Self() } }
extension GaugeStyle where Self == AccessoryCircularCapacityGaugeStyle { public nonisolated static var accessoryCircularCapacity: Self { Self() } }

/// A bar that is full up to the value, or one that is full everywhere with a mark at it.
private struct GaugeBar: View {
    let part: Double, high: CGFloat, track: AnyShapeStyle?
    var marker = false
    @Environment(\.self) private var around
    var body: some View {
        let ink = around.tint_, whole = (ink as? Gradient).map { AnyShapeStyle(LinearGradient(gradient: $0, startPoint: .leading, endPoint: .trailing)) } ?? AnyShapeStyle(ink)
        GeometryReader { g in
            let long = g.size.width, at = (long - high) * part
            if marker {
                ZStack(alignment: .leading) {
                    Capsule().fill(whole)
                    Circle().frame(width: high + 4, height: high + 4).blendMode(.destinationOut).offset(x: at - 2)
                    Circle().fill(.primary).frame(width: high, height: high).offset(x: at)
                }.compositingGroup()
            } else {
                ZStack(alignment: .leading) {
                    Capsule().fill(track ?? AnyShapeStyle(whole.opacity(0.3)))
                    if part > 0 { Capsule().fill(whole).frame(width: max(high, long * part)) }
                }
            }
        }.frame(height: high)
    }
}
/// A ring that is full up to the value, or one that is open below with a mark at it.
private struct GaugeRing: View {
    let part: Double, open: Bool
    @Environment(\.self) private var around
    var body: some View {
        let ink = around.tint_, from = open ? 135.0 : -90.0, long = open ? 270.0 : 360.0, wide: CGFloat = 6, line = StrokeStyle(lineWidth: wide, lineCap: .round)
        let whole = (ink as? Gradient).map { AnyShapeStyle(AngularGradient(gradient: $0, center: .center, startAngle: .degrees(from), endAngle: .degrees(from + long))) } ?? AnyShapeStyle(ink)
        GeometryReader { g in
            let d = min(g.size.width, g.size.height), r = (d - wide) / 2, a = (from + long * part) * .pi / 180
            ZStack {
                if open {
                    Arc(from: from, to: from + long, inset: wide / 2).stroke(whole, style: line)
                    Circle().frame(width: wide + 4, height: wide + 4).blendMode(.destinationOut).offset(x: r * cos(a), y: r * sin(a))
                    Circle().fill(.primary).frame(width: wide, height: wide).offset(x: r * cos(a), y: r * sin(a))
                } else {
                    Arc(from: from, to: from + 360, inset: wide / 2).stroke(whole.opacity(0.3), lineWidth: wide)
                    if part > 0 { Arc(from: from, to: from + 360 * part, inset: wide / 2).stroke(whole, style: line) }
                }
            }.compositingGroup().frame(width: g.size.width, height: g.size.height)
        }
    }
}
private struct Arc: Shape {
    let from: Double, to: Double, inset: CGFloat
    nonisolated func path(in r: CGRect) -> Path { var p = Path(); p.addArc(center: CGPoint(x: r.midX, y: r.midY), radius: min(r.width, r.height) / 2 - inset, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false); return p }
}

// MARK: A box with a name

public struct GroupBoxStyleConfiguration { public typealias Label = Given; public typealias Content = Given; public let label: Label, content: Content }
@MainActor @preconcurrency public protocol GroupBoxStyle { associatedtype Body: View; typealias Configuration = GroupBoxStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct DefaultGroupBoxStyle: GroupBoxStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { VStack { c.label.font(.headline).frame(maxWidth: .infinity, alignment: .leading); c.content }.padding(16).modifier(BoxGround()) }
}
/// One in another is on a ground of the next level.
private struct BoxGround: ViewModifier {
    @Environment(\.self) private var around
    func body(content: Content) -> some View {
        let deep: Int = around.told("boxes") ?? 0
        content.kept("boxes", deep + 1).background((around.told["backgroundStyle"]?.first as? any ShapeStyle).map { AnyShapeStyle($0) } ?? EnvironmentValues.system(deep == 0 ? .secondarySystemBackground : .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
extension GroupBoxStyle where Self == DefaultGroupBoxStyle { public nonisolated static var automatic: Self { Self() } }
extension GroupBox: Made {
    func made(_ n: Node) -> some View { let s = n.env[told: "groupBoxStyle"]?.first as? any GroupBoxStyle ?? DefaultGroupBoxStyle(); return AnyView(erased(s, GroupBoxStyleConfiguration(label: Given(label), content: Given(content)))) }
    private func erased<S: GroupBoxStyle>(_ s: S, _ c: GroupBoxStyleConfiguration) -> any View { s.makeBody(configuration: c) }
}

// MARK: Controls that belong together

public struct ControlGroupStyleConfiguration { public struct Content: View { let own: Given; public var body: some View { own } }; public struct Label: View { let own: Given; public var body: some View { own } }; public let content: Content, label: Label }
@MainActor @preconcurrency public protocol ControlGroupStyle { associatedtype Body: View; typealias Configuration = ControlGroupStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
/// The buttons are the parts of one control, as wide as there is room for; in a bar they stand in a row.
public struct AutomaticControlGroupStyle: ControlGroupStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { Parts(content: c.content) }
    private struct Parts<C: View>: View {
        let content: C
        @Environment(\.self) private var around
        @Environment(\.isEnabled) private var enabled
        var body: some View {
            if around.told["inBar"] != nil { HStack { content } }
            else {
                EvenRow().callAsFunction { content.buttonStyle(PartButtonStyle()).toggleStyle(PartToggleStyle()).labelStyle(.iconOnly) }
                    .background { Sketch(mirrors: true) { r, e, pen in Looks.segments(into: pen.list, in: pen.snap(CGRect(x: r.minX, y: r.minY, width: r.width, height: 32)), on: nil, e.traits) } }
                    .opacity(enabled ? 1 : 0.5)
            }
        }
    }
}
/// Fills its part, which a plate is under as long as it is held.
private struct PartButtonStyle: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View { Part(own: c.label, held: c.isPressed) }
    struct Part<L: View>: View {
        let own: L, held: Bool
        @Environment(\.isEnabled) private var enabled
        var body: some View {
            own.font(.system(size: 13)).imageScale(.large).foregroundStyle(Color(uiColor: enabled ? .label : .tertiaryLabel)).lineLimit(1).padding(.horizontal, 4).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
                .background { if held { Sketch(mirrors: true) { r, e, pen in Looks.segments(into: pen.list, in: pen.snap(r), on: pen.snap(r), e.traits) } } }
        }
    }
}
/// One that can be on and off isn't a part that does something: its picture is there, pale, and two empty parts for its words and its switch.
private struct PartToggleStyle: ToggleStyle {
    func makeBody(configuration c: Configuration) -> some View { Button {} label: { c.label }.disabled(true); Button {} label: {}.disabled(true); Button {} label: {}.disabled(true) }
}
public struct NavigationControlGroupStyle: ControlGroupStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { HStack { c.content } } }
/// For a menu. Elsewhere there is nothing of it.
public struct PaletteControlGroupStyle: ControlGroupStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Color.clear.frame(width: 0, height: 0) } }
/// The group is a button that opens a menu of what is in it.
public struct MenuControlGroupStyle: ControlGroupStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Menu { c.content } label: { c.label } } }
public struct CompactMenuControlGroupStyle: ControlGroupStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Menu { c.content } label: { c.label } } }
extension ControlGroupStyle where Self == AutomaticControlGroupStyle { public nonisolated static var automatic: Self { Self() } }
extension ControlGroupStyle where Self == NavigationControlGroupStyle { public nonisolated static var navigation: Self { Self() } }
extension ControlGroupStyle where Self == PaletteControlGroupStyle { public nonisolated static var palette: Self { Self() } }
extension ControlGroupStyle where Self == MenuControlGroupStyle { public nonisolated static var menu: Self { Self() } }
extension ControlGroupStyle where Self == CompactMenuControlGroupStyle { public nonisolated static var compactMenu: Self { Self() } }
/// The controls and what they are called together, which shows where they are put away in a menu.
public struct LabeledControlGroupContent<Content: View, Label: View>: View { let content: Content, label: Label; public var body: some View { content } }
@MainActor protocol HasName { var name: AnyView { get } }
extension LabeledControlGroupContent: HasName { var name: AnyView { AnyView(label) } }
extension ControlGroup {
    public nonisolated init<C: View, L: View>(@ViewBuilder content: () -> C, @ViewBuilder label: () -> L) where Content == LabeledControlGroupContent<C, L> { self.init { LabeledControlGroupContent(content: content(), label: label()) } }
    public nonisolated init<C: View>(_ k: LocalizedStringKey, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Text> { self.init(content: content) { Text(k) } }
    @_disfavoredOverload public nonisolated init<C: View, S: StringProtocol>(_ s: S, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Text> { self.init(content: content) { Text(s) } }
    public nonisolated init<C: View>(_ k: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Label<Text, Image>> { self.init(content: content) { Label(k, systemImage: systemImage) } }
    @_disfavoredOverload public nonisolated init<C: View, S: StringProtocol>(_ s: S, systemImage: String, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Label<Text, Image>> { self.init(content: content) { Label(s, systemImage: systemImage) } }
}
extension ControlGroup: Made {
    func made(_ n: Node) -> some View {
        if n.inMenu { return AnyView(VStack { content.kept("menuInside") }.kept("menuPart", MenuPart.small)) }
        let s = n.env[told: "controlGroupStyle"]?.first as? any ControlGroupStyle ?? AutomaticControlGroupStyle()
        return AnyView(AnyView(erased(s, ControlGroupStyleConfiguration(content: .init(own: Given(content)), label: .init(own: Given((content as? any HasName)?.name ?? AnyView(Image(systemName: "ellipsis"))))))).accessibilityElement(children: .contain).kept("kind", Kind.segmentedControl))
    }
    private func erased<S: ControlGroupStyle>(_ s: S, _ c: ControlGroupStyleConfiguration) -> any View { s.makeBody(configuration: c) }
}

// MARK: A form

public struct FormStyleConfiguration { public struct Content: View { let own: Given; public var body: some View { own } }; public let content: Content }
@MainActor @preconcurrency public protocol FormStyle { associatedtype Body: View; typealias Configuration = FormStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
public struct AutomaticFormStyle: FormStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Form(c).formStyle(self) } }
public struct GroupedFormStyle: FormStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Form(c).formStyle(self) } }
/// Its rows one under the other, without a list: what controls are called ends where all that isn't a name begins.
public struct ColumnsFormStyle: FormStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Columns().callAsFunction { c.content }.kept("inColumns") } }
/// Each has the room that the names before it leave, and begins where they end.
private struct Columns: Layout {
    private func all(_ p: ProposedViewSize, _ views: Subviews) -> (edge: CGFloat, rows: [(x: CGFloat, y: CGFloat, size: CGSize, p: ProposedViewSize)], size: CGSize) {
        let names = views.map { $0.dimensions(in: ProposedViewSize(width: p.width, height: nil))[.formEdge] }, edge = names.max() ?? 0
        var rows: [(x: CGFloat, y: CGFloat, size: CGSize, p: ProposedViewSize)] = [], y: CGFloat = 0, wide: CGFloat = 0
        for (i, v) in views.enumerated() {
            let x = edge - names[i], room = ProposedViewSize(width: p.width.map { max(0, $0 - x) }, height: nil), s = v.sizeThatFits(room)
            if i > 0 { y += views[i - 1].spacing.distance(to: v.spacing, along: .vertical) }
            rows.append((x, y, s, room))
            (y, wide) = (y + s.height, max(wide, x + s.width))
        }
        return (edge, rows, CGSize(width: wide, height: y))
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { all(p, subviews).size }
    func placeSubviews(in r: CGRect, proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, o) in zip(subviews, all(ProposedViewSize(width: r.width, height: nil), subviews).rows) { v.place(at: CGPoint(x: r.minX + o.x, y: r.minY + o.y), anchor: .topLeading, proposal: o.p) }
    }
}
extension HorizontalAlignment {
    private enum FormEdge: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d[.leading] } }
    static let formEdge = HorizontalAlignment(FormEdge.self)
}
/// A control in such a form, with its name before it
struct NamedRow<L: View, C: View>: View {
    let name: L, control: C
    var body: some View { HStack(alignment: .firstTextBaseline) { name; control.alignmentGuide(.formEdge) { $0[.leading] } } }
}
extension Node { var inColumns: Bool { env.told["inColumns"] != nil && !inList && !hidesLabels } }
extension FormStyle where Self == AutomaticFormStyle { public nonisolated static var automatic: Self { Self() } }
extension FormStyle where Self == GroupedFormStyle { public nonisolated static var grouped: Self { Self() } }
extension FormStyle where Self == ColumnsFormStyle { public nonisolated static var columns: Self { Self() } }
extension Form { public nonisolated init(_ c: FormStyleConfiguration) where Content == FormStyleConfiguration.Content { self.init { c.content } } }

/// A list, unless the style is another one's, which says what it is made of.
extension Form: Grown {
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node {
        guard let s = env[told: "formStyle"]?.first as? any FormStyle, !(s is AutomaticFormStyle), !(s is GroupedFormStyle) else { return ListNode(Self.self, up, host, env, { ($0 as! Self).content }) { _ in (.vertical, true) } }
        return PassNode<Self>(up, host, env) { v, _ in AnyView(erased(s, FormStyleConfiguration(content: .init(own: Given(v.content))))) }
    }
    private static func erased<S: FormStyle>(_ s: S, _ c: FormStyleConfiguration) -> any View { s.makeBody(configuration: c) }
}

// MARK: The ink of a list's pictures

public struct ListItemTint: Sendable {
    let color: Color?, least: Bool
    public static func fixed(_ c: Color) -> ListItemTint { ListItemTint(color: c, least: false) }
    /// Gives way to what the system wants.
    public static func preferred(_ c: Color) -> ListItemTint { ListItemTint(color: c, least: true) }
    public static let monochrome = ListItemTint(color: nil, least: false)
}
extension View {
    public nonisolated func gaugeStyle<S: GaugeStyle>(_ s: S) -> some View { kept("gaugeStyle", s) }
    public nonisolated func groupBoxStyle<S: GroupBoxStyle>(_ s: S) -> some View { kept("groupBoxStyle", s) }
    public nonisolated func controlGroupStyle<S: ControlGroupStyle>(_ s: S) -> some View { kept("controlGroupStyle", s) }
    public nonisolated func formStyle<S: FormStyle>(_ s: S) -> some View { kept("formStyle", s) }
    public nonisolated func listItemTint(_ t: ListItemTint?) -> some View { kept("listItemTint", t as Any) }
    public nonisolated func listItemTint(_ c: Color?) -> some View { kept("listItemTint", c.map { ListItemTint.fixed($0) } as Any) }
}
