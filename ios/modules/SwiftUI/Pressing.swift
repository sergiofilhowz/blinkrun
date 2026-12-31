@_spi(Modules) import UIKit

// Buttons, switches and the other controls: what they are made of, by the style that the environment has.

/// What a finger does something to. The box says where, the node says what.
@MainActor protocol Pressed: Node { var isOff: Bool { get }; var role: ButtonRole? { get }; func press(_ down: Bool); func fire() }
final class PressBox: Around { var pressed: (any Pressed)? { node as? any Pressed } }

extension Button: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { ButtonNode<Label>(Self.self, up, host, env) } }
final class ButtonNode<L: View>: OneNode, Pressed {
    private(set) var view: Button<L>?
    private var slots: [AnyObject?] = [], down = false, byStyle = false
    var isOff: Bool { !env.isEnabled || byStyle }
    var role: ButtonRole? { view?.role }
    override func take(_ v: Any, _ env: EnvironmentValues) { view = (v as! Button<L>); self.env = env; waiting = false; again() }
    override func again() {
        guard let view else { return }
        let was = byStyle
        var inner = env
        inner[told: "buttonStyle"] = nil
        let label = Given(view.label)
        byStyle = false
        switch env[told: "buttonStyle"]?.first {
        case let s as any ButtonStyle: kid = growAny(kid, styled(s, ButtonStyleConfiguration(role: view.role, label: label, isPressed: down)), inner)
        case is BorderedButtonStyle, is BorderedProminentButtonStyle:
            let i: (CGFloat, CGFloat) = switch env.controlSize { case .mini, .small: (10, 4); case .large, .extraLarge: (20, 15); default: (12, 7) }
            kid = growAny(kid, label.padding(EdgeInsets(top: i.1, leading: i.0, bottom: i.1, trailing: i.0)), inner)
        case let s as any PrimitiveButtonStyle where !(s is DefaultButtonStyle || s is PlainButtonStyle || s is BorderlessButtonStyle):
            byStyle = true
            kid = growAny(kid, styled(s, PrimitiveButtonStyleConfiguration(role: view.role, label: label, run: view.action)), inner)
        default: kid = growAny(kid, label, inner)
        }
        if was != byStyle { reshaped() }
    }
    private func styled<S: ButtonStyle>(_ s: S, _ c: ButtonStyleConfiguration) -> any View { var s = s; return ask(&s, &slots) { $0.makeBody(configuration: c) } }
    private func styled<S: PrimitiveButtonStyle>(_ s: S, _ c: PrimitiveButtonStyleConfiguration) -> any View { var s = s; return ask(&s, &slots) { $0.makeBody(configuration: c) } }
    override func makeBoxes() -> [Box] { let all = kid?.boxes ?? []; return byStyle ? all : all.map { PressBox($0, self) } }
    func press(_ d: Bool) { if d != down { down = d; if env[told: "buttonStyle"]?.first is any ButtonStyle { changed() } } }
    func fire() { view?.action() }
    override func ended() { view = nil; slots = [] }
}
/// A view that is made of others, by what is around it.
@MainActor protocol Made: Basic, Grown { associatedtype Made_: View; @ViewBuilder func made(_ n: Node) -> Made_ }
extension Made { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { PassNode<Self>(up, host, env) { v, n in v.made(n) } } }

extension Label: Made {
    func made(_ n: Node) -> some View {
        let c = LabelStyleConfiguration(title: Given(title), icon: Given(icon))
        let s: any LabelStyle = n.env[told: "labelStyle"]?.first as? any LabelStyle ?? DefaultLabelStyle()
        return AnyView(erased(s, c)).kept("labelled", title)
    }
    private func erased<S: LabelStyle>(_ s: S, _ c: LabelStyleConfiguration) -> any View { s.makeBody(configuration: c) }
}
extension Toggle: Made {
    func made(_ n: Node) -> some View {
        let c = ToggleStyleConfiguration(label: Given(label), own: isOn), hidden = n.env[told: "labelsHidden"] != nil
        let s = n.env[told: "toggleStyle"]?.first as? any ToggleStyle
        let own: any View = switch s {
        case nil, is SwitchToggleStyle: HStack { if !hidden { label; Spacer() }; Switch(isOn: isOn) }
        case is ButtonToggleStyle: Button(action: { isOn.wrappedValue.toggle() }) { label }
        case let s?: erased(s, c)
        }
        return AnyView(own).kept("toggled", isOn)
    }
    private func erased<S: ToggleStyle>(_ s: S, _ c: ToggleStyleConfiguration) -> any View { s.makeBody(configuration: c) }
}
private struct Switch: UIViewRepresentable {
    let isOn: Binding<Bool>
    final class Ear { var isOn: Binding<Bool>; init(_ b: Binding<Bool>) { isOn = b } }
    func makeCoordinator() -> Ear { Ear(isOn) }
    func makeUIView(context c: Context) -> UISwitch { let v = UISwitch(), ear = c.coordinator; v.addAction(UIAction { a in ear.isOn.wrappedValue = (a.sender as! UISwitch).isOn }, for: .valueChanged); return v }
    func updateUIView(_ v: UISwitch, context c: Context) { c.coordinator.isOn = isOn; v.isOn = isOn.wrappedValue; v.isEnabled = c.environment.isEnabled }
    func sizeThatFits(_ p: ProposedViewSize, uiView: UISwitch, context: Context) -> CGSize? { CGSize(width: 63, height: 28) }
}
extension Link: Made { func made(_ n: Node) -> some View { let open = n.env.openURL; return Button(action: { open(url) }) { label } } }
extension ShareLink: Made { func made(_ n: Node) -> some View { Button(action: { unready("the sheet that shares") as Void }) { label } } }
extension NavigationLink: Made { func made(_ n: Node) -> some View { Button(action: { unready("going to another screen by a NavigationLink") as Void }) { label } } }
extension Menu: Made { func made(_ n: Node) -> some View { Button(action: { if let primary { primary() } else { unready("opening a menu") as Void } }) { label } } }
extension PasteButton: Made { func made(_ n: Node) -> some View { let f = given; return Button(action: { f([]) }) { SwiftUI.Label("Paste", systemImage: "doc.on.clipboard").padding(EdgeInsets(top: 7, leading: 12, bottom: 7, trailing: 12)) } } }
extension GroupBox: Made { func made(_ n: Node) -> some View { VStack(alignment: .leading) { label; content }.padding(16) } }
extension ContentUnavailableView: Made { func made(_ n: Node) -> some View { VStack(spacing: 16) { label; about; actions }.frame(maxWidth: .infinity, maxHeight: .infinity) } }
extension DisclosureGroup: Made {
    func made(_ n: Node) -> some View { let c = content, l = label, o = open; return Disclosing(given: o, label: AnyView(l)) { AnyView(c()) } }
}
private struct Disclosing: View {
    let given: Binding<Bool>?, label: AnyView, content: () -> AnyView
    @State private var own = false
    init(given: Binding<Bool>?, label: AnyView, content: @escaping () -> AnyView) { (self.given, self.label, self.content) = (given, label, content) }
    var body: some View { let on = given ?? $own; VStack(alignment: .leading) { Button(action: { on.wrappedValue.toggle() }) { HStack { label; Spacer(); Image(systemName: "chevron.right") } }; if on.wrappedValue { content() } } }
}
extension TabView: Holding { var said: [Any] { [] }; func box(_ all: [Box], _ n: Node) -> Box { Filling_(all, n) } }
/// All the room there is, with the first of them in it.
final class Filling_: Box {
    let all: [Box]
    init(_ a: [Box], _ n: Node) { all = a; super.init(n) }
    override var inside: [Box] { all }
    override func measure(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    override func place(_ g: Ground) { all.first?.put(frame.origin, ProposedViewSize(frame.size), g, by: self) }
}
/// Controls that are Apple's own drawings: their room, and the value that a test can move.
extension ProgressView: Made { func made(_ n: Node) -> some View { VStack { if let value { Room(width: nil, height: 4).accessibilityValue("\(Int(value / total * 100))%") } else { Room(width: 20, height: 20) }; if let label { label } } } }
struct Room: Leaf { let width: CGFloat?, height: CGFloat?; func box(_ n: Node) -> Box { let (w, h) = (width, height); return Filling(n) { CGSize(width: w ?? $0.width ?? 10, height: h ?? $0.height ?? 10) } } }
extension Slider: Made { func made(_ n: Node) -> some View { Room(width: nil, height: 31) } }
extension Stepper: Made { func made(_ n: Node) -> some View { HStack { label; Spacer(); HStack(spacing: 0) { Button(action: { down?() }) { Room(width: 47, height: 32) }; Button(action: { up?() }) { Room(width: 47, height: 32) } } } } }
extension Picker: Made { func made(_ n: Node) -> some View { let hidden = n.env[told: "labelsHidden"] != nil; let style = n.env[told: "pickerStyle"]?.first; return HStack { if !hidden { label; Spacer() }; if style is WheelPickerStyle { RowWheel(selection: selection, tags: Tags.of(content, n)) } else { Room(width: style is SegmentedPickerStyle ? nil : 100, height: 32) } } } }
extension ColorPicker: Made { func made(_ n: Node) -> some View { let hidden = n.env[told: "labelsHidden"] != nil; return HStack { if !hidden { label; Spacer() }; Room(width: 28, height: 28) } } }
extension DatePicker: Made {
    func made(_ n: Node) -> some View {
        let hidden = n.env[told: "labelsHidden"] != nil, style = n.env[told: "datePickerStyle"]?.first
        let size: (CGFloat?, CGFloat) = style is WheelDatePickerStyle ? (320, 216) : style is GraphicalDatePickerStyle ? (nil, shown == .hourAndMinute ? 34 : 390) : (shown == [.hourAndMinute, .date] ? 208 : shown == .date ? 123 : 77, 34)
        return HStack { if !hidden { label; Spacer() }; if style is WheelDatePickerStyle { DateWheels(selection: selection, from: from, to: to, shown: shown) } else { Room(width: size.0, height: size.1) } }
    }
}
