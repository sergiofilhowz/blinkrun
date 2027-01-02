@_spi(Modules) import UIKit

// What the system's own controls look like: the plates of buttons, and drawings that UIKit's views and these share.

/// Room for a drawing. By itself it has no width, as a slider has none.
struct Sketch: Leaf, Painted {
    let width: CGFloat?, height: CGFloat?, mirrors: Bool, draw: @MainActor (CGRect, EnvironmentValues, Pen) -> Void
    /// One that mirrors has its first end where words begin.
    init(width: CGFloat? = nil, height: CGFloat? = nil, mirrors: Bool = false, _ draw: @escaping @MainActor (CGRect, EnvironmentValues, Pen) -> Void) { (self.width, self.height, self.mirrors, self.draw) = (width, height, mirrors, draw) }
    func box(_ n: Node) -> Box { let (w, h) = (width, height); return Filling(n) { CGSize(width: w ?? $0.width ?? 0, height: h ?? $0.height ?? 10) } }
    func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) {
        guard mirrors, e.isTurned else { return draw(r, e, pen) }
        pen.list.save()
        pen.list.mirror(in: pen.snap(r))
        draw(r, e, pen)
        pen.list.restore()
    }
}

extension Node {
    /// In a list or a form, where controls are set another way.
    var inList: Bool { env.told["inList"] != nil }
    /// Whether a section of the list is around it
    var isInSection: Bool { for n in ups() { if n is any Sectioned { return true }; if n is any Listing { return false } }; return false }
    var hidesLabels: Bool { env.told["labelsHidden"] != nil }
}
extension EnvironmentValues {
    /// The tint, if somebody said one.
    var ownTint: AnyShapeStyle? { (told["tint"]?.first as? any ShapeStyle).map { AnyShapeStyle($0) } }
    var tinted: AnyShapeStyle { AnyShapeStyle(tint_) }
    var tintInk: CGColor { dye(tint_).color ?? dye(Color.accentColor).color! }
    /// A colour with so much white in it.
    func lit(_ s: AnyShapeStyle, _ k: CGFloat) -> AnyShapeStyle {
        guard let c = dye(s).color?.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil), let v = c.components, v.count == 4 else { return s }
        return AnyShapeStyle(Color(red: v[0] + (1 - v[0]) * k, green: v[1] + (1 - v[1]) * k, blue: v[2] + (1 - v[2]) * k, opacity: v[3]))
    }
    static func system(_ c: UIColor, _ share: Double = 1) -> AnyShapeStyle { share == 1 ? AnyShapeStyle(Color(uiColor: c)) : AnyShapeStyle(Color(uiColor: c).opacity(share)) }
    /// The ink of what is inside, unless somebody around it chose one.
    mutating func write(in ink: AnyShapeStyle?, _ note: String? = nil) { if let ink, foregrounds.isEmpty { self[told: "foregroundStyle"] = note.map { [ink, $0] } ?? [ink] } }
    /// Whether the ink is one that a button alone gave.
    var inkOfButton: Bool { told["foregroundStyle"]?.last as? String == "button" }
}

// MARK: Buttons

/// What a style of the system puts around a button's label.
struct Plate {
    var pad = EdgeInsets(), shape = AnyShape(Capsule(style: .continuous)), ground: AnyShapeStyle?, ink: AnyShapeStyle?, dim = 1.0, small = false
    /// No more than the tint.
    var plain = false
    /// In the place of a ground.
    var glass: Glass?
    /// As wide as there is room for
    var wide = false

    /// Words alone, in the tint.
    static func bare(_ e: EnvironmentValues, _ role: ButtonRole?, down: Bool) -> Plate {
        Plate(ink: !e.isEnabled ? EnvironmentValues.system(.tertiaryLabel) : e.ownTint ?? (role == .destructive ? EnvironmentValues.system(.systemRed) : e.tinted), dim: !down ? 1 : e.colorScheme == .dark ? 0.4 : 0.2, plain: e.isEnabled && role != .destructive)
    }
    static func bordered(_ e: EnvironmentValues, _ role: ButtonRole?, prominent: Bool, down: Bool) -> Plate {
        var p = Plate()
        let round = (e.told("buttonBorderShape") as ButtonBorderShape?) ?? .automatic, small = e.controlSize == .mini || e.controlSize == .small, large = e.controlSize == .large || e.controlSize == .extraLarge
        let (x, y): (CGFloat, CGFloat) = round.own == 3 ? (large ? 15 : small ? 5 : 7, large ? 15 : small ? 5 : 7) : small ? (10, 5) : large ? (20, 15) : (12, 7)
        p.pad = EdgeInsets(top: y, leading: x, bottom: y, trailing: x)
        p.shape = round.own == 3 ? AnyShape(Circle()) : round.own == 2 ? AnyShape(RoundedRectangle(cornerRadius: round.radius ?? (small ? 5 : large ? 9 : 7), style: .continuous)) : p.shape
        p.small = small
        p.wide = e.buttonSizing == .flexible
        let red: AnyShapeStyle? = role == .destructive && e.ownTint == nil ? EnvironmentValues.system(.systemRed) : nil
        if !e.isEnabled { (p.ground, p.ink) = (EnvironmentValues.system(.secondarySystemFill), EnvironmentValues.system(.tertiaryLabel, 0.75)) }
        else if prominent { (p.ground, p.ink) = (red ?? e.tinted, AnyShapeStyle(Color.white)) }
        else { (p.ground, p.ink) = (e.ownTint.map { AnyShapeStyle($0.opacity(e.colorScheme == .dark ? 0.25 : 0.18)) } ?? (e.told["onGlass"] != nil ? AnyShapeStyle(e.colorScheme == .dark ? Color.black.opacity(0.5) : Color.white.opacity(0.6)) : EnvironmentValues.system(.secondarySystemFill)), red ?? e.tinted) }
        guard down else { return p }
        // Under a finger it lets more of what is below through; in the dark it gets lighter instead.
        let dark = e.colorScheme == .dark
        if prominent { p.ground = dark ? p.ground.map { e.lit($0, 0.2) } : p.ground.map { AnyShapeStyle($0.opacity(0.75)) } }
        else if e.told["onGlass"] == nil { p.ground = e.ownTint.map { AnyShapeStyle($0.opacity(dark ? 0.35 : 0.12)) } ?? AnyShapeStyle(Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255, opacity: dark ? 0.408 : 0.12)) }
        p.ink = p.ink.map { dark && !prominent ? e.lit($0, 0.1) : AnyShapeStyle($0.opacity(0.75)) }
        return p
    }
    /// A switch that is a button: with a ground while it is on.
    static func held(_ e: EnvironmentValues, on: Bool, down: Bool) -> Plate {
        var p = bordered(e, nil, prominent: false, down: down)
        p.wide = false
        p.ground = on ? AnyShapeStyle(e.tinted.opacity(0.18)) : nil
        p.ink = e.isEnabled ? e.tinted : EnvironmentValues.system(.tertiaryLabel)
        return p
    }
    func environment(_ e: EnvironmentValues) -> EnvironmentValues {
        var e = e
        e.write(in: ink, plain ? "button" : nil)
        if small, e.font == nil { e.font = .subheadline }
        return e
    }
    func around(_ label: some View) -> any View {
        guard pad != EdgeInsets() else { return dim == 1 ? label : label.opacity(dim) }
        let own = (wide ? AnyView(label.frame(maxWidth: .infinity)) : AnyView(label)).padding(pad)
        if let glass { return own.background(GlassPlate(glass: glass, shape: shape)).kept("glassed", "button").opacity(dim) }
        guard let ground else { return own.opacity(dim) }
        return own.background(ground, in: shape).opacity(dim)
    }
}
/// The words beside a picture in the list of a sidebar: a button's aren't in the tint, only its picture is.
struct Wording<V: View>: Made { let own: V; func made(_ n: Node) -> some View { let black = n.env.inkOfButton && n.env.told["listStyle"]?.first is SidebarListStyle; if black { own.foregroundStyle(EnvironmentValues.system(.label)) } else { own } } }
/// Of a screen with nothing on it: the picture stands over the name.
struct EmptyLabelStyle: LabelStyle {
    func makeBody(configuration c: Configuration) -> some View {
        VStack(spacing: 19) { c.icon.font(.system(size: 40)).foregroundStyle(EnvironmentValues.system(.secondaryLabel)); c.title.font(.title3.weight(.bold)) }
    }
}
/// The look of a switch that is a button.
struct HeldButtonStyle: ButtonStyle {
    let on: Bool
    func makeBody(configuration c: Configuration) -> some View { Holder(label: c.label, on: on, down: c.isPressed) }
    struct Holder: Made {
        let label: Given, on: Bool, down: Bool
        func made(_ n: Node) -> some View { let p = Plate.held(n.env, on: on, down: down), all: any View = p.around(Inked(label: label, plate: p)); return AnyView(all) }
    }
}
/// A label in the ink of its plate.
struct Inked: Basic, Grown {
    let label: Given, plate: Plate
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { InkedNode(Self.self, up, host, env) }
}
final class InkedNode: OneNode {
    override func take(_ v: Any, _ env: EnvironmentValues) { let v = v as! Inked; self.env = env; kid = grow(kid, v.label, v.plate.environment(env), self) }
}

// MARK: Small drawings

/// The small arrow at the end of a row that goes somewhere, or that opens.
struct Chevron: View {
    var open = false, black = false
    @Environment(\.dynamicTypeSize) private var words
    /// Beside larger words it is larger.
    private var size: CGSize {
        if words == .large { return CGSize(width: 10.333, height: 14) }
        let body = UIFont.preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(words))).pointSize
        return UIImage(systemName: "chevron.right", withConfiguration: UIImage.SymbolConfiguration(pointSize: body, weight: .semibold, scale: .small))?.size ?? CGSize(width: 10.333, height: 14)
    }
    var body: some View {
        let size = size, k = size.height / 14
        Sketch(width: size.width - 0.667, height: size.height, mirrors: true) { r, e, pen in
            let m = CGMutablePath(), at = open ? CGPoint(x: r.midX - 6.167 * k, y: r.midY - 2.333 * k) : CGPoint(x: black ? r.midX + 0.667 - 3.5 * k : r.minX + 0.33 * k, y: r.midY - 6 * k)
            func to(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: at.x + x * k, y: at.y + y * k) }
            m.move(to: to(1, 1))
            m.addLine(to: to(6, 6))
            m.addLine(to: open ? to(11, 1) : to(1, 11))
            pen.list.stroke(.path(m), .color(Looks.ink(black ? .label : .tertiaryLabel, e.traits)), ListLine(2 * k, cap: .round, join: .round))
        }
        .kept("sign", black ? open ? "expanded" : "collapsed" : "chevron.forward")
    }
}
/// The two arrows beside what a menu has chosen.
struct UpDown: View { var body: some View { Image(systemName: "chevron.up.chevron.down").font(.system(size: 13, weight: .medium)).frame(width: 12.333, height: 14.667).accessibilityHidden(true) } }

// MARK: Pickers

/// Those to pick from, each with the views it is shown by.
@MainActor struct Options<S: Hashable> {
    var all: [(tag: S?, nodes: [Node])] = []
    /// By the `tag` that a view has, or by its name in the `ForEach` that made it. One whose tag is of another kind is shown with the rest, and isn't ever picked.
    private let top: Node
    init(under n: Node) { top = n; look(n); if all.isEmpty { bare(n) } }
    /// One that an app says no tag of is there like the others, and isn't ever picked.
    private mutating func bare(_ n: Node) { if !(n is any Sectioned), !n.boxes.isEmpty, !n.boxes.allSatisfy({ $0 is LineBox }) { all.append((nil, [n])) } }
    /// Not within one that is a single thing of several views.
    private func isOpen(_ n: Node) -> Bool {
        guard n !== top, let up = n.up else { return true }
        let a = up.boxes, b = up.kids.flatMap(\.boxes)
        return a.count == b.count && zip(a, b).allSatisfy { $0 === $1 } && isOpen(up)
    }
    private mutating func look(_ n: Node) {
        if let t = n as? any Told, t.toldName == "tag" { all.append((t.tagged(S.self), [n])); return }
        if let e = n as? any Named {
            for i in e.ids.indices {
                guard let own = e.node(at: i) else { continue }
                let had = all.count
                look(own)
                if all.count == had { all.append((e.picked(at: i).base as? S, [own])) }
            }
            return
        }
        guard n.kids.count > 1, !(n is any Sectioned) else { return n.kids.forEach { look($0) } }
        for k in n.kids { let had = all.count; look(k); if all.count == had, isOpen(n) { bare(k) } }
    }
}
/// Of all that there is to pick, the one with this tag.
struct Only<S: Hashable, C: View>: Basic, Grown {
    let tag: S?, content: C
    /// Or the one at this place
    var at: Int?
    /// Only its first view, where it is several
    var isOne = false
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { OnlyNode<S, C>(Self.self, up, host, env) }
}
final class OnlyNode<S: Hashable, C: View>: OneNode {
    private var tag: S?, at: Int?, isOne = false
    override func passes(_ from: Node) -> Bool { false }
    override func take(_ v: Any, _ env: EnvironmentValues) { let v = v as! Only<S, C>; (self.env, isOne) = (env, v.isOne); if tag != v.tag || at != v.at { (tag, at) = (v.tag, v.at); reshaped() }; kid = grow(kid, v.content, env, self) }
    override func makeBoxes() -> [Box] {
        guard let kid, tag != nil || at != nil else { return [] }
        let all = Options<S>(under: kid).all, own = (at.map { all.indices.contains($0) ? all[$0] : nil } ?? all.first { $0.tag == tag })?.nodes.flatMap(\.boxes) ?? []
        return isOne ? Array(own.prefix(1)) : own.count > 1 ? [Stack(.horizontal, VerticalAlignment.center.id, nil, own, self)] : own
    }
}
/// Parts as wide as each other, from whole points to whole points.
struct EvenRow: Layout {
    var high: CGFloat = 31, least: CGFloat = 0
    /// Each part begins where a point does.
    var whole = true
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { CGSize(width: p.width ?? CGFloat(subviews.count) * max(least, (subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0).rounded(.up) + 11), height: high) }
    func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (i, v) in subviews.enumerated() { let s = Self.part(r, i, subviews.count, high: high + 1, whole: whole); v.place(at: CGPoint(x: s.midX, y: s.midY), anchor: .center, proposal: ProposedViewSize(s.size)) }
    }
    /// The same between two of them
    static func part(_ r: CGRect, between i: CGFloat, _ n: Int, high: CGFloat) -> CGRect {
        let i = max(0, min(CGFloat(n - 1), i)), a = part(r, Int(i), n, high: high), b = part(r, min(n - 1, Int(i) + 1), n, high: high), k = i - CGFloat(Int(i))
        return CGRect(x: a.minX + (b.minX - a.minX) * k, y: a.minY, width: a.width + (b.width - a.width) * k, height: a.height)
    }
    static func part(_ r: CGRect, _ i: Int, _ n: Int, high: CGFloat, whole: Bool = true) -> CGRect { let w = r.width / CGFloat(max(1, n)), a = whole ? (CGFloat(i) * w).rounded(.down) : CGFloat(i) * w, b = !whole ? a + w : i == n - 1 ? r.width : (CGFloat(i + 1) * w).rounded(.down); return CGRect(x: r.minX + a, y: r.minY, width: b - a, height: high) }
}
struct Segments<S: Hashable, C: View>: View {
    let selection: Binding<S>, tags: [S?], content: C
    @Environment(\.isEnabled) private var enabled
    @Environment(\.controlSize) private var size
    @Environment(\.self) private var env
    @State private var plate = Plate()
    /// They are what is searched in: on glass, and with larger words.
    private var scopes: [Any]? { env[told: "scopes"] }
    var body: some View {
        let now = tags.firstIndex(of: selection.wrappedValue), onGlass = scopes != nil, high: CGFloat = onGlass ? 35 : size == .large || size == .extraLarge ? 48 : 31
        EvenRow(high: high, least: 32).callAsFunction {
            ForEach(tags.indices, id: \.self) { i in
                Button { if let t = tags[i] { selection.wrappedValue = t } } label: { Only(tag: S?.none, content: content, at: i).lineLimit(1).padding(.horizontal, 4).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle()) }
                    .buttonStyle(QuietButtonStyle())
                    .transformEnvironment(\.self) { $0[told: "inSegment"] = [i == now] }
                    .accessibilityAddTraits(i == now ? .isSelected : [])
                    .kept("segment")
            }
        }
        .background {
            Sketch(mirrors: true) { r, e, pen in
                let r = pen.snap(CGRect(x: r.minX, y: r.minY, width: r.width, height: high + 1))
                let at = plate.place(now)
                if onGlass { return Looks.scopes(into: pen.list, in: r, on: at.map { CGRect(x: r.minX + r.width / CGFloat(tags.count) * $0, y: r.minY, width: r.width / CGFloat(tags.count), height: r.height) }, dark: e.colorScheme == .dark) }
                Looks.segments(into: pen.list, in: r, on: at.map { EvenRow.part(r, between: $0, tags.count, high: high + 1) }, ink: Stamps.ink(\UISegmentedControl.selectedSegmentTintColor, e.traits), ground: Stamps.ink(\UISegmentedControl.backgroundColor, e.traits), e.traits)
            }
        }
        .gesture(Passing(plate: plate, count: tags.count, now: now, turned: env.isTurned) { if let t = tags[$0] { selection.wrappedValue = t } }, including: enabled ? .all : .subviews)
        .frame(height: onGlass ? 36 : nil, alignment: .top)
        .opacity(enabled ? 1 : 0.5)
    }
    /// Where the plate under the chosen one is, and the finger that has it.
    @MainActor fileprivate final class Plate {
        private var at = Chase(0, 16), was: Int?
        /// The one that the finger is on, while it has the plate
        var took: Int?
        func place(_ now: Int?) -> CGFloat? {
            guard let now else { was = nil; return nil }
            let to = took ?? now
            if was == nil || !UIView.areAnimationsEnabled { at.put(CGFloat(to)) } else if was != to { at.go(CGFloat(to)) }
            was = to
            return at.now()
        }
    }
    /// A finger that goes along them chooses the one it lifts from. One that stays is for the button it is on, and one that goes up or down for who scrolls.
    fileprivate struct Passing: BasicGesture, Felt {
        typealias Value = Void
        let plate: Plate, count: Int, now: Int?, turned: Bool, choose: (Int) -> Void
        func feel() -> Feel<Void> {
            var along = false, leaves = false, first: Int?
            return Following(drags: { _ in along }) { p in
                let w = max(1, p.box.frame.width), x = p.place(p.at, .local).x, i = max(0, min(count - 1, Int((turned ? w - x : x) / w * CGFloat(count))))
                switch p.phase {
                case .down: first = i; return .waiting
                case .moved:
                    along = along || abs(p.at.x - p.start.x) > abs(p.at.y - p.start.y)
                    if along, first == now { plate.took = i; p.box.node?.host?.view.setNeedsDisplay() }
                    // From the next one on it isn't the button's any more that it began on.
                    leaves = leaves || along && i != first
                    return leaves ? .changed(()) : .waiting
                case .up:
                    plate.took = nil
                    guard leaves, p.box.frame.insetBy(dx: -70, dy: -70).contains(p.at) else { return .failed }
                    if i != now { choose(i) }
                    return .ended(())
                case .waited: return .waiting
                case .cancelled: plate.took = nil; return .failed
                }
            }
        }
    }
}
/// A button that shows nothing of its own.
struct QuietButtonStyle: ButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label } }

// MARK: Rows

/// Ends in the sign of a link, which a badge keeps clear of.
protocol LinkLike { var isLinkLike: Bool { get } }
extension NavigationLink: LinkLike { var isLinkLike: Bool { true } }
extension Kept: LinkLike { var isLinkLike: Bool { (content as? any LinkLike)?.isLinkLike == true } }
/// A view with something small at the end of its row.
struct Badged<V: View>: Made {
    let own: V, badge: Text?
    /// A number is told as it is, whatever its digits look like.
    var told: String?
    func made(_ n: Node) -> some View {
        if n.inList, let badge {
            HStack {
                own
                Spacer(minLength: 0)
                if (own as? any LinkLike)?.isLinkLike == true { Color.clear.frame(width: 2, height: 1) }
                if n.env.badgeProminence == .increased { badge.foregroundStyle(.white).padding(.horizontal, 6).frame(minWidth: 24, minHeight: 24).background(Color.red, in: Capsule(style: .continuous)).kept("kind", Kind.staticText, badge, true) }
                else { badge.foregroundStyle(Color(uiColor: .secondaryLabel)) }
            }
            .kept("badged", told ?? badge.words)
        } else { own }
    }
}
/// How much a badge in a list asks for attention: the most has a red ground.
public struct BadgeProminence: Hashable, Sendable { let own: Int; public static let decreased = Self(own: 0), standard = Self(own: 1), increased = Self(own: 2) }
/// Whether a button is as wide as its words or as its room.
public struct ButtonSizing: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), fitted = Self(own: 1), flexible = Self(own: 2) }
extension View {
    public nonisolated func badgeProminence(_ prominence: BadgeProminence) -> some View { environment(\.badgeProminence, prominence) }
    /// Only those with a ground are wider for it.
    public nonisolated func buttonSizing(_ sizing: ButtonSizing) -> some View { environment(\.buttonSizing, sizing) }
}
/// What something is called, and what it is worth, at the two ends of a row.
public struct LabeledContent<Label: View, Content: View>: Basic {
    let label: Label, content: Content
    public nonisolated init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.label, self.content) = (label(), content()) }
}
extension LabeledContent where Label == Text {
    public nonisolated init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(s) } }
}
extension LabeledContent where Label == Text, Content == Text {
    public nonisolated init<S: StringProtocol>(_ k: LocalizedStringKey, value: S) { self.init(content: { Text(value) }) { Text(k) } }
    @_disfavoredOverload public nonisolated init<A: StringProtocol, B: StringProtocol>(_ s: A, value: B) { self.init(content: { Text(value) }) { Text(s) } }
    public nonisolated init<F: FormatStyle>(_ k: LocalizedStringKey, value: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == String { self.init(content: { Text(value, format: format) }) { Text(k) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, F: FormatStyle>(_ s: S, value: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == String { self.init(content: { Text(value, format: format) }) { Text(s) } }
}
extension EnvironmentValues {
    /// A segment has words or a picture, which look as the system has them whatever they say of themselves.
    var segmentInk: UIColor { Stamps.segment(on: told("inSegment") == true, traits).map { UIColor(cgColor: $0) } ?? UIColor.label.resolvedColor(with: traits) }
    var segmentFont: UIFont? { let on: Bool? = told("inSegment"); return on.map { self[told: "scopes"] != nil ? .systemFont(ofSize: 15) : .systemFont(ofSize: 13, weight: $0 ? .medium : .regular) } }
}
extension LabeledContent: Made {
    func made(_ n: Node) -> some View {
        if let s = n.env.told["labeledContentStyle"]?.first as? any LabeledContentStyle, !(s is AutomaticLabeledContentStyle) { AnyView(erased(s, LabeledContentStyleConfiguration(label: Given(label), content: Given(content)))) }
        else if n.inColumns { NamedRow(name: label, control: content).kept("worth") }
        else { HStack { label; Spacer(); content.foregroundStyle(Color(uiColor: .secondaryLabel)) }.kept("ofControl").kept("worth") }
    }
    private func erased<S: LabeledContentStyle>(_ s: S, _ c: LabeledContentStyleConfiguration) -> any View { Styled(kind: "labeledContentStyle", style: s) { $0.makeBody(configuration: c) } }
}
