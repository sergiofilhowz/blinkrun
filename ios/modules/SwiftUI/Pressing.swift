@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// Buttons, switches and the other controls: what they are made of, by the style that the environment has.

/// What a finger does something to. The box says where, the node says what.
@MainActor protocol Pressed: Node { var isOff: Bool { get }; var isApart: Bool { get }; var opensMenu: Bool { get }; var role: ButtonRole? { get }; var mark: CGFloat { get }; var lift: Looks.Lift { get }; func press(_ down: Bool); func fire() }
final class PressBox: Around, Drawn {
    var pressed: (any Pressed)? { node as? any Pressed }
    /// It is the row of the list that it is in: that hears the finger, and shows it.
    var isRow: Bool { env.told["inList"] != nil && pressed?.isApart != true && (env.told["buttonStyle"].map { $0.first is RowButtonStyle || $0.first is DefaultButtonStyle || $0.first is PickButtonStyle } ?? true) }
    var showsRow: Bool { isRow && !(env.told["buttonStyle"]?.first is PickButtonStyle) }
    func look(_ pen: Pen) {
        guard let s = env.told["buttonStyle"]?.first, s is GlassButtonStyle || s is GlassProminentButtonStyle, let n = pressed else { return own.write(pen) }
        n.lift.paint(frame, dark: env.colorScheme == .dark, tinted: s is GlassProminentButtonStyle, into: pen.list) { own.write(pen) }
    }
}
/// Of the links in a list.
struct RowButtonStyle: PrimitiveButtonStyle { var fades = true; func makeBody(configuration c: Configuration) -> some View { c.label } }
/// Of what opens the values to pick from.
struct PickButtonStyle: ButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label } }

extension Button: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ButtonNode<Label>(Self.self, up, host, env) } }
final class ButtonNode<L: View>: OneNode, Pressed {
    private(set) var view: Button<L>?
    private var slots: [AnyObject?] = [], down = false, byStyle = false
    var mark: CGFloat { down ? 1 : view?.open?() ?? 0 }
    let lift = Looks.Lift()
    var isOff: Bool { !env.isEnabled || byStyle }
    var isApart: Bool { view?.isApart == true }
    var opensMenu: Bool { view?.opensMenu == true }
    var role: ButtonRole? { view?.role }
    override func take(_ v: Any, _ env: EnvironmentValues) { view = (v as! Button<L>); self.env = env; waiting = false; again() }
    override func again() {
        guard let view else { return }
        let was = byStyle
        var inner = env
        inner[told: "buttonStyle"] = nil
        if env.told["inList"] != nil, !view.isApart, env.told["linkSign"] == nil { inner[told: "linkSign"] = [Visibility.visible] }
        let label = Given(view.label)
        byStyle = false
        // Its lines are centred, whatever was said outside; not where a row of a list is the button.
        func centred() { inner.multilineTextAlignment = .center }
        func plate(_ p: Plate) { kid = growAny(kid, p.around(Inked(label: label, plate: p)), inner) }
        switch env[told: "buttonStyle"]?.first {
        case is HeldButtonStyle, is BorderlessButtonStyle, is BorderedButtonStyle, is BorderedProminentButtonStyle, is GlassButtonStyle, is GlassProminentButtonStyle: centred()
        case nil, is DefaultButtonStyle:
            if env.told["inList"] == nil || view.isApart { centred() }
            // Over or under the rows of a list it looks as it does in one.
            if env.told["inHead"] != nil { (inner.font, inner[told: "foregroundStyle"]) = (.body, nil) }
        default: break
        }
        switch env[told: "buttonStyle"]?.first {
        case let s as any ButtonStyle: kid = growAny(kid, styled(s, ButtonStyleConfiguration(role: view.role, label: label, isPressed: down)), inner)
        case is BorderedButtonStyle: plate(.bordered(env, view.role, prominent: false, down: down))
        case is BorderedProminentButtonStyle: plate(.bordered(env, view.role, prominent: true, down: down))
        case let s as GlassButtonStyle: plate(.glassy(env, view.role, s.glass, prominent: false, down: down))
        case is GlassProminentButtonStyle: plate(.glassy(env, view.role, .regular, prominent: true, down: down))
        case is PlainButtonStyle: kid = growAny(kid, label.opacity(env.isEnabled ? down ? 0.75 : 1 : 0.5), inner)
        case let s as RowButtonStyle: kid = growAny(kid, label.opacity(env.isEnabled || !s.fades ? 1 : 0.5), inner)
        case let s as any PrimitiveButtonStyle where !(s is DefaultButtonStyle || s is BorderlessButtonStyle):
            byStyle = true
            inner[told: "buttonStyle"] = env.told["buttonStyle"]
            inner.step(out: "buttonStyle")
            kid = growAny(kid, styled(s, PrimitiveButtonStyleConfiguration(role: view.role, label: label, run: view.action)), inner)
        default:
            if let at: ToolbarItemPlacement.Own = env.told("inBar"), view.role == .confirm || at == .confirm, inner.font == env.barFont { inner.font = .system(size: env.barWords, weight: .semibold) }
            plate(env.told["inBar"] != nil ? .inBar(env, view.role, words: view.label is Text, down: down) : .bare(env, view.role, down: down && (env.told["inList"] == nil || view.isApart || env.told["buttonStyle"]?.first is BorderlessButtonStyle)))
        }
        if was != byStyle { reshaped() }
    }
    private func styled<S: ButtonStyle>(_ s: S, _ c: ButtonStyleConfiguration) -> any View { var s = s; return ask(&s, &slots) { $0.makeBody(configuration: c) } }
    private func styled<S: PrimitiveButtonStyle>(_ s: S, _ c: PrimitiveButtonStyleConfiguration) -> any View { var s = s; return ask(&s, &slots) { $0.makeBody(configuration: c) } }
    override func makeBoxes() -> [Box] { let all = kid?.boxes ?? []; return byStyle ? all : all.map { PressBox($0, self) } }
    func press(_ d: Bool) {
        guard d != down else { return }
        down = d
        lift.press(d)
        changed()
        held += 1
        if d, env.told("buttonRepeatBehavior") == ButtonRepeatBehavior.enabled, !boxes.contains(where: { ($0 as? PressBox)?.isRow == true }) { repeats(held) } else if !d, hasRepeated { Frame.after(0) { [weak self] in self?.hasRepeated = false } }
    }
    /// One that repeats does what it is for twice a second for as long as the finger stays on it, and then not once more as that goes.
    private var held = 0, hasRepeated = false
    private func repeats(_ n: Int) {
        Frame.after(0.5) { [weak self] in
            guard let self, down, held == n, !isOff, !gone else { return }
            hasRepeated = true
            view?.action()
            repeats(n)
        }
    }
    func fire() { if hasRepeated { hasRepeated = false } else { view?.action() } }
    override func ended() { view = nil; slots = [] }
}
/// A view that is made of others, by what is around it.
@MainActor protocol Made: Basic, Grown { associatedtype Made_: View; @ViewBuilder func made(_ n: Node) -> Made_ }
extension Made { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, n in v.made(n) } } }

extension Label: Made {
    func made(_ n: Node) -> some View {
        let c = LabelStyleConfiguration(title: Given(title), icon: Given(icon))
        let s: any LabelStyle = n.env[told: "labelStyle"]?.first as? any LabelStyle ?? DefaultLabelStyle()
        if n.env[told: "inSegment"] != nil { return s is IconOnlyLabelStyle ? AnyView(AnyView(icon).kept("labelled", title)) : AnyView(title.accessibilityIdentifier((icon as? Image)?.symbolName ?? "")) }
        // In a list the pictures stand in a column of their own, in the tint, but not over its sections; where a search suggests something they are smaller.
        let small = n.env.completes != nil
        let own: any View = s is DefaultLabelStyle && n.inList && n.env.told["inHead"] == nil ? HStack(spacing: n.env.labelIconToTitleSpacing ?? 16) { Tinted(own: icon, list: true).imageScale(small ? .medium : .large).frame(width: n.env.labelReservedIconWidth ?? (small ? 22 : 24), height: small ? 20.667 : 20).alignmentGuide(VerticalAlignment.center) { $0.height / 2 + (small ? 0.833 : 0) }; Wording(own: title) } : erased(s, c)
        return AnyView(AnyView(own).kept("labelled", title))
    }
    private func erased<S: LabelStyle>(_ s: S, _ c: LabelStyleConfiguration) -> any View { Styled(kind: "labelStyle", style: s) { $0.makeBody(configuration: c) } }
}
extension Toggle: Made {
    func made(_ n: Node) -> some View {
        if n.inMenu { return AnyView(VStack { label.kept("menuTitle") }.kept("menuPart", MenuPart.toggle(isOn))) }
        let c = ToggleStyleConfiguration(label: Given(label), isOn: isOn, isMixed: isMixed), hidden = n.env[told: "labelsHidden"] != nil
        var s = n.env[told: "toggleStyle"]?.first as? any ToggleStyle
        if s is DefaultToggleStyle { s = nil }
        // In a group of controls it is some parts, and none of them is one to turn on.
        if let s = s as? PartToggleStyle { return AnyView(erased(s, c)) }
        let own: any View = switch s {
        // A switch has no words: it hangs from the line that they stand on.
        case nil where n.inColumns, is SwitchToggleStyle where n.inColumns: NamedRow(name: label, control: Hanging().callAsFunction { Switch(isOn: isOn, tint: (s as? SwitchToggleStyle)?.tint) }.alignmentGuide(.firstTextBaseline) { _ in 0 })
        case nil, is SwitchToggleStyle: HStack { if !hidden { VStack(alignment: .leading) { label }; Spacer() }; Switch(isOn: isOn, tint: (s as? SwitchToggleStyle)?.tint).padding(.vertical, n.inList && !hidden ? -4 : 0) }.kept("ofControl")
        case is ButtonToggleStyle: Button(action: { isOn.wrappedValue.toggle() }) { label }.buttonStyle(HeldButtonStyle(on: isOn.wrappedValue))
        case let s?: erased(s, c)
        }
        return AnyView(AnyView(own).kept("toggled", isOn, label))
    }
    private func erased<S: ToggleStyle>(_ s: S, _ c: ToggleStyleConfiguration) -> any View { Styled(kind: "toggleStyle", style: s) { $0.makeBody(configuration: c) } }
}
/// In the tint, unless somebody chose an ink.
struct Tinted<V: View>: Made {
    let own: V
    /// A picture in a list, which has an ink of its own if somebody says it: grey, for one in a single colour. The tint of the row is not for it.
    var list = false
    func made(_ n: Node) -> some View {
        let said = list ? n.env[told: "listItemTint"]?.first as? ListItemTint : nil
        let bare = n.env.foregrounds.isEmpty || said != nil, tint = said.map { $0.color.map { AnyShapeStyle($0) } ?? EnvironmentValues.system(.secondaryLabel) } ?? (list ? (n.env.told("listTint") as (any ShapeStyle)?).map { AnyShapeStyle($0) } ?? AnyShapeStyle(Color.accentColor) : n.env.tinted)
        if bare { own.foregroundStyle(tint) } else { own }
    }
}
private struct Switch: UIViewRepresentable {
    let isOn: Binding<Bool>, tint: Color?
    final class Ear { var isOn: Binding<Bool>; init(_ b: Binding<Bool>) { isOn = b } }
    func makeCoordinator() -> Ear { Ear(isOn) }
    func makeUIView(context c: Context) -> UISwitch { let v = UISwitch(), ear = c.coordinator; v.addAction(UIAction { a in ear.isOn.wrappedValue = (a.sender as! UISwitch).isOn }, for: .valueChanged); return v }
    func updateUIView(_ v: UISwitch, context c: Context) { c.coordinator.isOn = isOn; v.setOn(isOn.wrappedValue, animated: true); v.isEnabled = c.environment.isEnabled; v.onTintColor = (tint.map { AnyShapeStyle($0) } ?? c.environment.ownTint).flatMap { c.environment.dye($0).color }.map { UIColor(cgColor: $0) } }
    /// It takes two points less than it shows.
    func sizeThatFits(_ p: ProposedViewSize, uiView: UISwitch, context: Context) -> CGSize? { CGSize(width: 61, height: 28) }
}
extension Link: Made { func made(_ n: Node) -> some View { let open = n.env.openURL; return Button(action: { open(url) }) { label }.kept("kind", Kind.link) } }
extension ShareLink: Made {
    func made(_ n: Node) -> some View {
        Button(action: { [weak n] in
            let all: [Any] = items.compactMap { i in
                guard i.title == nil else { return nil }
                return switch i.it { case is String, is URL: i.it; case let s as AttributedString: NSAttributedString(s); default: nil }
            }
            guard all.count != items.count else { return UIActivityViewController(activityItems: all, applicationActivities: nil).opens(in: n?.host?.view.window) }
            // What a type of its own becomes, and what the app shows of it, comes once it is made.
            let c = UIActivityItemsConfiguration(itemProviders: items.map { $0.carried() }), titles = items.map { i in n.flatMap { n in i.title?.attributed(n.env).string } }, pictures = items.map(\.picture)
            c.perItemMetadataProvider = { $1 == .title ? titles[$0] : nil }
            c.previewProvider = { i, _, _ in pictures[i]?() }
            UIActivityViewController(activityItemsConfiguration: c).opens(in: n?.host?.view.window)
        }) { label }
    }
}
/// The screen of a link whose being open the app keeps.
private struct Led<D: View>: ViewModifier {
    let open: Binding<Bool>?, to: D?
    func body(content: Content) -> some View { if let open, let to { content.navigationDestination(isPresented: open) { to } } else { content } }
}
extension NavigationLink: Made {
    /// Outside of a stack there is nowhere to go.
    func made(_ n: Node) -> some View {
        let to = to, value = value, kept = self.open, still = n.env.told["inStack"] == nil || to == nil && value == nil
        let stack: @MainActor () -> (any Navigates)? = { [weak n] in n?.ups().lazy.compactMap { $0 as? any Navigates }.first { _ in true } }
        let go: @MainActor () -> Void = { [weak n] in
            if let kept { kept.wrappedValue = true; return }
            guard let n, let stack = stack() else { return }
            if let to { stack.go(from: n, nil) { [weak n] in ((n as? any MadeOf)?.held as? Self)?.to ?? to } } else { stack.go(from: n, value, nil) }
        }
        let _ = to != nil && kept == nil ? stack()?.looksAgain(n) : nil
        let open: @MainActor () -> CGFloat = { [weak n] in n.flatMap { stack()?.leads($0, to == nil ? value : nil) } ?? 0 }
        Group { if n.inList { Button(action: go) { HStack { label; Spacer(minLength: n.env.told("linkSign") != Visibility.hidden ? 12 : 0); if n.env.told("linkSign") != Visibility.hidden { Chevron() } }.contentShape(Rectangle()) }.opened(open).buttonStyle(RowButtonStyle()).disabled(still).kept("leads", value as Any) } else { Button(action: go) { label }.disabled(still) } }
            .modifier(Led(open: kept, to: to))
    }
}
/// One plate in the tint with white on it, as UIKit's own, and pale while there is nothing for it. A test finds no more of it than a button.
extension PasteButton: Made {
    func made(_ n: Node) -> some View {
        let f = given, types = types
        func there() -> [NSItemProvider] { UIPasteboard.general.itemProviders.filter { p in types.contains { p.hasItemConforming(to: $0) } } }
        return Button(action: { f(there()) }) { PasteLook(has: { !there().isEmpty }).accessibilityHidden(true) }.accessibilityLabel(Text(verbatim: String(system: "Paste")))
    }
}
private struct PasteLook: View {
    let has: () -> Bool
    @State private var turn = 0
    var body: some View {
        let on = turn >= 0 && has()
        HStack(spacing: 4) { Image(systemName: "doc.on.clipboard").imageScale(.small); Text(verbatim: String(system: "Paste")) }
            .foregroundStyle(.white).padding(.horizontal, 12).frame(height: 103 / 3) // in every language
            .background(.tint.opacity(on ? 1 : 0.25), in: .rect(cornerRadius: 5.95))
            .onReceive(NotificationCenter.default.publisher(for: UIPasteboard.changedNotification)) { _ in turn += 1 }
    }
}
extension ContentUnavailableView: Made { func made(_ n: Node) -> some View {
        // Where there is no room for it, it scrolls, and goes without its picture.
        ViewThatFits(in: .vertical) {
            what(label.labelStyle(EmptyLabelStyle())).padding(.vertical, 16)
            ScrollView { what(label.labelStyle(.titleOnly).font(.title3.weight(.bold))).padding(.vertical, 16).frame(maxWidth: .infinity) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    private func what(_ label: some View) -> some View {
        VStack(spacing: 0) {
            label.padding(.bottom, 3)
            about.font(.title3).foregroundStyle(EnvironmentValues.system(.secondaryLabel)).padding(.bottom, 30)
            VStack(spacing: 15.333) { actions.font(.subheadline) }.controlSize(.small)
        }
        .multilineTextAlignment(.center).padding(.horizontal, 32)
    }
}
extension DisclosureGroup: Made {
    func made(_ n: Node) -> some View {
        let c = content, l = label, o = open
        if let s = n.env.told["disclosureGroupStyle"]?.first as? any DisclosureGroupStyle, !(s is AutomaticDisclosureGroupStyle) { Folding(given: o, style: s, label: Given(l)) { AnyView(c()) } }
        else { Disclosing(given: o, rows: n.inList, chooses: n.env.told["chooses"] != nil, label: AnyView(l)) { AnyView(c()) } }
    }
}
private struct Disclosing: View {
    let given: Binding<Bool>?, rows: Bool, chooses: Bool, label: AnyView, content: () -> AnyView
    @State private var own = false
    @Environment(\.tableDepth) private var depth
    init(given: Binding<Bool>?, rows: Bool, chooses: Bool, label: AnyView, content: @escaping () -> AnyView) { (self.given, self.rows, self.chooses, self.label, self.content) = (given, rows, chooses, label, content) }
    /// What opens it, and each thing in it: in a list, rows of the list.
    private func parts(_ on: Binding<Bool>) -> some View {
        Group {
            let arrow = Chevron(open: on.wrappedValue, black: true), open = { on.wrappedValue.toggle() }
            // Of a table's only the arrow opens it, which takes no room of the columns.
            if rows, depth != nil { label.overlay(alignment: .trailing) { Button(action: open) { arrow.contentShape(Rectangle()) }.buttonStyle(QuietButtonStyle()) } }
            // A row that can be chosen is chosen by a finger on it, and only its arrow opens it.
            else if rows, chooses { Button(action: open) { HStack { label; Spacer(minLength: 0); arrow.contentShape(Rectangle()).onTapGesture(perform: open) }.contentShape(Rectangle()) }.buttonStyle(RowButtonStyle()).springLoadingBehavior(.disabled) }
            else {
                let what = HStack { label; Spacer(minLength: 0); arrow }.contentShape(Rectangle())
                // Whatever the app says, nothing that is carried opens it.
                Group { if rows { Button(action: open) { what }.buttonStyle(QuietButtonStyle()) } else { Button(action: open) { what.padding(.vertical, 4).kept("opens") } } }.springLoadingBehavior(.disabled)
            }
            if rows { Inside(open: on.wrappedValue) { depth.map { AnyView(content().environment(\.tableDepth, $0 + 1)) } ?? AnyView(content().padding(.leading, 20)) } } else if on.wrappedValue { VStack { content() } }
        }
    }
    var body: some View { let on = given ?? $own; if rows { parts(on) } else { VStack(spacing: 0) { parts(on) } } }
}
/// All the room there is, with the first of them in it.
final class Filling_: Box {
    let all: [Box]
    init(_ a: [Box], _ n: Node) { all = a; super.init(n) }
    override var inside: [Box] { all }
    override func measure(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    override func place(_ g: Ground) { all.first?.put(frame.origin, ProposedViewSize(frame.size), g, by: self) }
}
/// Controls that are drawings, and the values that fingers and a voice move.
/// Goes by a `Progress`, and is drawn again as that goes on, on whatever thread it does.
private struct GoesOn: View {
    let of: Progress
    @State private var times = 0
    @State private var eyes: [NSKeyValueObservation] = []
    var body: some View {
        _ = times
        let words = (of.localizedDescription ?? "", of.localizedAdditionalDescription ?? "")
        return ProgressView(value: of.isIndeterminate ? nil : of.fractionCompleted) { if !words.0.isEmpty { Text(verbatim: words.0) } } currentValueLabel: { if !words.1.isEmpty { Text(verbatim: words.1) } }
            .onAppear {
                let again: @Sendable () -> Void = { DispatchQueue.main.async { times += 1 } }
                eyes = [of.observe(\.fractionCompleted) { _, _ in again() }, of.observe(\.localizedDescription) { _, _ in again() }, of.observe(\.localizedAdditionalDescription) { _, _ in again() }]
                times += 1
            }
            .onDisappear { eyes = [] }
    }
}
extension ProgressView: Made {
    func made(_ n: Node) -> some View {
        if let own { return AnyView(GoesOn(of: own)) }
        if let span { return AnyView(goes(from: span.0.lowerBound, to: span.0.upperBound, emptier: span.1)) }
        return AnyView(drawn(n))
    }
    /// As often as it is another px long, until it is over.
    private func goes(from: Date, to: Date, emptier: Bool) -> some View {
        let long = max(to.timeIntervalSince(from), .leastNonzeroMagnitude)
        return TimelineView(Until(from: from, by: min(1, max(1 / 30, long / 1000)), to: to)) { c in
            let part = max(0, min(1, c.date.timeIntervalSince(from) / long))
            Self(value: emptier ? 1 - part : part, total: 1, label: label, now: now, isTimed: true)
        }
    }
    @ViewBuilder private func drawn(_ n: Node) -> some View {
        let size = n.env.controlSize, style = n.env.told["progressViewStyle"]?.first, circle = value == nil || style is CircularProgressViewStyle
        let tint = ((style as? CircularProgressViewStyle)?.tint ?? (style as? LinearProgressViewStyle)?.tint).map { AnyShapeStyle($0) }
        if let s = style as? any ProgressViewStyle, !(s is DefaultProgressViewStyle || s is LinearProgressViewStyle || s is CircularProgressViewStyle) {
            let part = value.map { max(0, min(1, $0 / max(total, .leastNonzeroMagnitude))) }
            AnyView(erased(s, ProgressViewStyleConfiguration(fractionCompleted: part, label: label.map { Given($0) }, currentValueLabel: now.map { Given($0) }))).kept("one", part == nil ? Kind.activityIndicator : .progressIndicator, label as Any, part.map { String(systemPercent: Int($0 * 100)) } as Any, "styled")
        } else if circle {
            let d: CGFloat = size == .mini || size == .small ? 14 : size == .large || size == .extraLarge ? 37 : 20
            VStack { Sketch(width: d, height: d) { r, e, pen in Looks.spinner(into: pen.list, in: pen.snap(r), (tint ?? e.ownTint).flatMap { e.dye($0).color } ?? Looks.ink(.secondaryLabel, e.traits)) }.kept("sign", "bar"); if let label { label.foregroundStyle(Color(uiColor: .secondaryLabel)) } }.kept("one", Kind.activityIndicator, label as Any, "1", value != nil)
        } else {
            let part = (value ?? 0) / max(total, .leastNonzeroMagnitude)
            VStack(alignment: .leading, spacing: 4) {
                if let label { label }
                Sketch(height: 4, mirrors: true) { r, e, pen in Looks.progress(into: pen.list, in: pen.snap(r), part: part, tint: tint.flatMap { e.dye($0).color } ?? Stamps.ink(\UIProgressView.progressTintColor, e.traits) ?? e.tintInk, track: Stamps.ink(\UIProgressView.trackTintColor, e.traits), e.traits) }.accessibilityValue(String(systemPercent: said(part))).kept("sign", "bar")
                if let now { now.font(.caption).foregroundStyle(Color(uiColor: .secondaryLabel)) }
            }
            .kept("one", Kind.progressIndicator, label as Any, String(systemPercent: said(part)), isTimed ? "timed" : "counted")
        }
    }
    /// Time is told to the nearest percent, and what an app counts to the last that is full.
    private func said(_ part: Double) -> Int { isTimed ? Int((part * 100).rounded()) : Int(part * 100) }
    private func erased<S: ProgressViewStyle>(_ s: S, _ c: ProgressViewStyleConfiguration) -> any View { Styled(kind: "progressViewStyle", style: s) { $0.makeBody(configuration: c) } }
}
extension Slider: Made {
    func made(_ n: Node) -> some View {
        let long = range.upperBound - range.lowerBound, part = long > 0 ? max(0, min(1, (value.wrappedValue - range.lowerBound) / long)) : 0
        func go(to p: Double) {
            // The phone's own knows it as a Float, and with marks but no steps it stands at one of those.
            var v = range.lowerBound + Double(Float(max(marks.usable.lowerBound, min(marks.usable.upperBound, p)))) * long
            if step == nil, let m = marks.ticks.min(by: { abs($0 - p) < abs($1 - p) }) { v = range.lowerBound + m * long }
            if let step, step > 0 { v = min(range.upperBound, range.lowerBound + ((v - range.lowerBound) / step).rounded() * step) }
            if v != value.wrappedValue { value.wrappedValue = v }
        }
        return HStack {
            if let least { least }
            SliderTrack(part: part, marks: marks, go: go, editing: editing)
                .accessibilityValue(range == 0...1 || range == 0...100 ? String(systemPercent: Int((part * 100).rounded()), bare: true) : value.wrappedValue.formatted(.number.precision(.fractionLength(0...3))))
                .accessibilityAdjustableAction { d in go(to: part + (d == .increment ? 0.1 : -0.1)) }
                .kept("kind", Kind.slider, label)
                .kept("along", CGFloat(part))
                // In a row of a list it takes less room than it is high, and in a form it doesn't.
                .padding(.vertical, n.inList && n.env.told["inForm"] == nil ? -4.5 : 0)
            if let most { most }
        }
    }
}
private struct SliderTrack: View {
    let part: Double, marks: SliderMarks, go: (Double) -> Void, editing: (Bool) -> Void
    @State private var thumb = Thumb()
    @Environment(\.layoutDirection) private var way
    var body: some View {
        thumb.told = { go(Double($0)) }
        thumb.begins = { editing(true) }
        thumb.rests = { editing(false) }
        return Sketch(height: 31, mirrors: true) { r, e, pen in
            let bare = e.told("sliderThumbVisibility") == Visibility.hidden
            Looks.dots(into: pen.list, in: r, at: marks.ticks.map { CGFloat($0) }, e.displayScale, e.traits)
            Looks.slider(into: pen.list, in: pen.snap(r), from: marks.from.map { CGFloat($0) }, part: part, bare: bare, enabled: e.isEnabled, tint: Stamps.ink(\UISlider.minimumTrackTintColor, e.traits) ?? e.tintInk, rest: Stamps.ink(\UISlider.maximumTrackTintColor, e.traits), thumb: bare ? nil : Stamps.ink(\UISlider.thumbTintColor, e.traits) ?? .white, e.traits)
        }
            .contentShape(Rectangle())
            .gesture(Sliding(thumb: thumb, part: CGFloat(part), turned: way == .rightToLeft))
    }
}
/// A finger on the thumb of a slider, which tells by itself what comes of that.
private struct Sliding: BasicGesture, Felt {
    typealias Value = Void
    let thumb: Thumb, part: CGFloat, turned: Bool
    func feel() -> Feel<Void> {
        var long = false, beside = false, along = false
        // Who scrolls has the finger only as long as nobody rests on the thumb; and one that goes along the line beside it is nobody's.
        return Following(drags: { _ in thumb.goes || long || along }) { p in
            let w = p.box.frame.width, at = p.place(p.at, .local), x = turned ? w - at.x : at.x, t = p.time.timeIntervalSinceReferenceDate
            if beside {
                along = along || abs(p.at.x - p.start.x) > abs(p.at.y - p.start.y)
                return p.phase == .up || p.phase == .cancelled ? .failed : .waiting
            }
            switch p.phase {
            case .down:
                beside = !Thumb.isOn(CGPoint(x: x, y: at.y), part, CGRect(origin: .zero, size: p.box.frame.size))
                if beside { return .waiting }
                thumb.down(x, t, part: part, width: w)
                return .waiting
            case .moved:
                long = long || p.time.timeIntervalSince(p.began) >= 0.15
                thumb.move(x, t)
                return thumb.goes ? .changed(()) : .waiting
            case .up:
                guard thumb.goes else { return .failed }
                thumb.up(t)
                return .ended(())
            case .waited: return .waiting
            case .cancelled: if thumb.goes { thumb.rests() }; return .failed
            }
        }
    }
}
extension Stepper: Made {
    func made(_ n: Node) -> some View {
        let hidden = n.hidesLabels, less = down != nil, more = up != nil
        if n.inMenu { return AnyView(VStack { label.kept("menuTitle") }.kept("menuPart", MenuPart.step(less: down, more: up))) }
        return AnyView(HStack {
            if !hidden { label; Spacer() }
            HStack(spacing: 0) {
                Button(action: { editing(true); down?(); editing(false) }) { Color.clear.frame(width: 47, height: 32).contentShape(Rectangle()) }.accessibilityLabel(String(system: "Decrement")).disabled(!less)
                Button(action: { editing(true); up?(); editing(false) }) { Color.clear.frame(width: 47, height: 32).contentShape(Rectangle()) }.accessibilityLabel(String(system: "Increment")).disabled(!more)
            }
            .buttonStyle(QuietButtonStyle())
            .background { Sketch(mirrors: true) { r, e, pen in Looks.stepper(into: pen.list, at: pen.snap(r).origin, less: less, more: more, e.traits) } }
            .padding(.vertical, n.inList && !hidden ? -6 : 0)
        }
        .kept("ofControl")
        .kept("stepper", label, now as Any))
    }
}
extension Node {
    /// The button in it, that a menu comes out of: the name beside that isn't part of it.
    fileprivate var button: Node {
        func look(_ b: Box) -> Node? { b is PressBox ? b.node : b.inside.lazy.compactMap(look).first }
        return boxes.lazy.compactMap(look).first ?? self
    }
}
extension Picker: Made {
    func made(_ n: Node) -> some View {
        let style = n.env.told["pickerStyle"]?.first, tags: [SelectionValue?] = Tags.of(content, n), row = n.inList, shown = row && !n.hidesLabels
        let part = MenuPart.pick(now: ([selection.wrappedValue] + also).map { AnyHashable($0) }, as: style is MenuPickerStyle ? .apart : style is PalettePickerStyle ? .palette : .rows, set: { if let v = $0.base as? SelectionValue { selection.wrappedValue = v } }, rows: { Options<SelectionValue>(under: $0).all.map { ($0.tag.map { AnyHashable($0) } ?? AnyHashable(ObjectIdentifier(Options<SelectionValue>.self)), $0.nodes) } })
        if n.inMenu { VStack { label.kept("menuTitle"); content.kept("menuInside") }.kept("menuPart", part) }
        else if style is SegmentedPickerStyle || style is TabsPickerStyle || style is PalettePickerStyle { Segments(selection: selection, tags: tags, content: content).accessibilityElement(children: .contain).kept("kind", Kind.segmentedControl)}
        else if style is WheelPickerStyle || style is InlinePickerStyle && !row { RowWheel(selection: selection, tags: tags, content: content).kept("kind", Kind.picker, label) }
        else if style is InlinePickerStyle {
            // All that there is to pick are rows, and in a list they are a section, whose title is the label. In a section of the app's that is a row before them.
            if n.isInSection { if shown { label }; rows } else if shown { Section { rows } header: { Group(subviews: label) { if let one = $0.first { one } } } } else { Section { rows } }
        } else if style is NavigationLinkPickerStyle {
            // Its words are its name and what is picked now its value. Outside of a list a test finds no button there.
            let title = Tags.words(label, n), list = n.env.told["listStyle"]?.first, tint = n.env.ownTint
            let link = NavigationLink { PickScreen(of: self, title: title ?? "", list: list, tint: tint) } label: { HStack { label; Spacer(); chosen.foregroundStyle(Color(uiColor: .secondaryLabel)).kept("value") } }
            if row { link } else { link.kept("kind", Kind.staticText) }
        } else {
            HStack(alignment: n.inColumns ? .firstTextBaseline : .center) {
                if shown { label; Spacer() } else if n.inColumns { label }
                Button(action: { [weak n] in n?.button.open(VStack { content.kept("menuInside") }.kept("menuPart", part), fixed: true) }) {
                    HStack(spacing: 4) { ZStack { chosen }.frame(minHeight: now != nil || tags.contains(selection.wrappedValue) ? (n.env.font ?? .body).line(n.env) : 0); UpDown() }
                        .font((n.env.font ?? .body).leading(.tight))
                        .foregroundStyle(row ? EnvironmentValues.system(.secondaryLabel) : n.env.isEnabled ? n.env.tinted : EnvironmentValues.system(.tertiaryLabel))
                        .padding(EdgeInsets(top: 7, leading: 12, bottom: 7, trailing: row ? 0 : 12))
                }
                .forMenu
                .buttonStyle(PickButtonStyle())
                .kept("choice", label)
                .padding(.vertical, row ? -7 : 0)
                .alignmentGuide(.formEdge) { $0[.leading] }
            }
            .kept("pick")
        }
    }
}
/// All there is to pick, on a screen of its own, which goes as soon as one is picked.
private struct PickScreen<L: View, V: Hashable, C: View>: View {
    let of: Picker<L, V, C>, title: String, list: Any?, tint: AnyShapeStyle?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.self) private var env
    var body: some View {
        List {
            Group(sections: of.content) { all in
                if all.allSatisfy({ $0.header.isEmpty && $0.footer.isEmpty }), all.count < 2 { rows(of.content) }
                else { ForEach(all) { s in Section { rows(s.content) } header: { s.header } footer: { s.footer.frame(minHeight: Font.body.line(env), alignment: .top) } } }
            }
        }
        .kept("listStyle", list ?? DefaultListStyle())
        .navigationTitle(Text(verbatim: title)).navigationBarTitleDisplayMode(.inline)
    }
    private func rows(_ all: some View) -> some View { of.rows(all, tint: tint) { dismiss() } }
}
extension Picker {
    /// What is picked now: in words of the app's own, or as it says it among the others.
    @ViewBuilder private var chosen: some View { if let now { now } else { Only(tag: selection.wrappedValue, content: content) } }
    private var rows: some View { rows(content, tint: nil) {} }
    /// Each of them a row, with a sign on the one that is picked, in the colour of the app whatever the tint is, but on a screen of its own. What has no tag is a row too, and can't be picked. Where several are picked all are said to be, and none has the sign.
    fileprivate func rows(_ all: some View, tint: AnyShapeStyle?, then: @escaping () -> Void) -> some View {
        ForEach(subviews: all) { one in
            if let t = one.containerValues.stands(for: SelectionValue.self) {
                let now = t == selection.wrappedValue || also.contains(t)
                Button { selection.wrappedValue = t; then() } label: { PickRow(now: now && also.isEmpty, one: one, tint: tint) }.buttonStyle(RowButtonStyle(fades: false)).accessibilityAddTraits(now ? .isSelected : [])
            } else { PickRow(now: false, one: one, tint: tint) }
        }
    }
}
private struct PickRow: View {
    let now: Bool, one: Subview, tint: AnyShapeStyle?
    @Environment(\.isEnabled) private var enabled
    var body: some View {
        HStack {
            one.foregroundStyle(EnvironmentValues.system(enabled ? .label : .tertiaryLabel))
            Spacer(minLength: 0)
            if now { Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(tint ?? AnyShapeStyle(Color.accentColor)).accessibilityHidden(true) }
        }
        .contentShape(Rectangle())
    }
}
extension ColorPicker: Made {
    func made(_ n: Node) -> some View {
        let hidden = n.hidesLabels, chosen = selection.wrappedValue
        return HStack {
            if !hidden { label; Spacer() }
            Sketch(width: 28, height: 28) { r, e, pen in Looks.well(into: pen.list, in: pen.snap(r), chosen.seen(in: e)) }.padding(.vertical, n.inList ? -4 : 0).contentShape(Rectangle()).onTapGesture { [weak n] in
                guard let n, n.env.isEnabled else { return }
                let c = UIColorPickerViewController()
                (c.supportsAlpha, c.selectedColor) = (supportsOpacity, UIColor(selection.wrappedValue))
                if let t = label as? Text { c.title = t.words }
                c.chose = { selection.wrappedValue = Color($0) }
                c.ofAWell()
                c.opens(in: n.host?.view.window)
            }
        }
        .kept("ofControl")
        .kept("well", label, chosen)
    }
}
extension DatePicker: Made {
    func made(_ n: Node) -> some View {
        let hidden = n.hidesLabels, style = n.env.told["datePickerStyle"]?.first, both = shown == [.hourAndMinute, .date], month = style is GraphicalDatePickerStyle && shown != .hourAndMinute
        if let s = style as? any DatePickerStyle, !(s is DefaultDatePickerStyle || s is WheelDatePickerStyle || s is CompactDatePickerStyle || s is GraphicalDatePickerStyle) {
            return AnyView(erased(s, DatePickerStyleConfiguration(label: Given(label), selection: selection, minimumDate: from, maximumDate: to, displayedComponents: shown)))
        }
        return AnyView(HStack {
            // A month says nothing of what it is for.
            if !hidden, !month { label; Spacer() }
            if style is WheelDatePickerStyle { DateWheels(selection: selection, from: from, to: to, shown: shown).kept("kind", Kind.datePicker, label) }
            else if month { DateWheels(selection: selection, from: from, to: to, shown: shown, style: .inline).kept("kind", Kind.datePicker, label).padding(.leading, hidden ? 0 : 8) }
            else { DateWheels(selection: selection, from: from, to: to, shown: shown, style: .compact, high: both ? nil : 34.333 + UIFont.room(.body)).padding(.top, n.inList ? 0.1665 : 0).padding(.bottom, n.inList ? 0.1668 : 0) }
        }.kept("ofControl"))
    }
    private func erased<S: DatePickerStyle>(_ s: S, _ c: DatePickerStyleConfiguration) -> any View { Styled(kind: "datePickerStyle", style: s) { $0.makeBody(configuration: c) } }
}
