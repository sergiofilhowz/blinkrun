@_spi(Modules) import Foundation
@_spi(Modules) import UIKit
import UniformTypeIdentifiers

// What comes over a screen: a sheet, a cover, a popover, an alert, the system's picker of files. Each is a controller that the
// one of the view presents while its binding says so.

final class Presents: Doing {
    enum Way { case sheet, full, popover }
    typealias Now = (id: AnyHashable, view: any View)
    private let way: Way, now: () -> Now?, off: () -> Void, gone: (() -> Void)?
    private var over: Over?, asked = false
    /// Which part of the view a balloon comes from, and which of its own edges has the arrow
    private nonisolated(unsafe) var anchor = PopoverAttachmentAnchor.rect(.bounds), edge: Edge?
    nonisolated func from(_ a: PopoverAttachmentAnchor, _ e: Edge?) -> Presents { (anchor, edge) = (a, e); return self }
    nonisolated init(_ way: Way, _ now: @escaping () -> Now?, off: @escaping () -> Void, gone: (() -> Void)?) { (self.way, self.now, self.off, self.gone) = (way, now, off, gone) }

    nonisolated convenience init<V: View>(_ way: Way, _ on: Binding<Bool>, _ gone: (() -> Void)?, _ content: @escaping () -> V) { self.init(way, { on.wrappedValue ? (0, content()) : nil }, off: { on.wrappedValue = false }, gone: gone) }
    nonisolated convenience init<I: Identifiable, V: View>(_ way: Way, _ item: Binding<I?>, _ gone: (() -> Void)?, _ content: @escaping (I) -> V) { self.init(way, { item.wrappedValue.map { (AnyHashable($0.id), content($0)) } }, off: { item.wrappedValue = nil }, gone: gone) }

    final class Over: UIHostingController<AnyView> {
        let id: AnyHashable
        var left: (() -> Void)?, off: () -> Void = {}
        /// What it grows out of, if that was said
        var zoom: ZoomMover?
        /// One for as long as it is there, whoever says what shows it.
        private(set) lazy var goes = DismissAction { [weak self] in self?.off() }
        init(_ id: AnyHashable, _ v: AnyView) { self.id = id; super.init(rootView: v) }
        required init?(coder: NSCoder) { unready() }
        private var said: [AnyHashable] = [], under: HostView?
        /// What the views in it say about the sheet.
        func dress() {
            guard isViewLoaded, let h = (view as? HostView)?.host, let sheet = sheetPresentationController else { return }
            let all = h.said(["presentationDetents", "presentationDragIndicator", "presentationBackground", "presentationCornerRadius", "interactiveDismissDisabled", "presentationContentInteraction", "presentationBackgroundInteraction"])
            isModalInPresentation = all["interactiveDismissDisabled"]?[0] as? Bool ?? false
            let heights = Array(all["presentationDetents"]?[0] as? Set<PresentationDetent> ?? [.large]), choice = all["presentationDetents"]?.dropFirst().first as? Binding<PresentationDetent>, chosen = choice?.wrappedValue
            let line = all["presentationDragIndicator"]?[0] as? Visibility ?? .automatic, r = (all["presentationCornerRadius"]?[0]).flatMap { number($0) }.map { CGFloat($0) }
            if let given = all["presentationBackground"] {
                let v = under ?? HostView(frame: view.bounds)
                if let s = given[0] as? any ShapeStyle { v.host.show(Rectangle().fill(AnyShapeStyle(s)).ignoresSafeArea()) }
                else if let own = given[0] as? AnyView { let at = given[1] as? Alignment ?? .center; v.host.show(ZStack(alignment: at) { own }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: at).ignoresSafeArea()); isSheetGroundOver = true; (view as? HostView)?.under = v }
                under = v
                if sheetGround !== v { sheetGround = v }
            }
            let scrolls = (all["presentationContentInteraction"]?[0] as? PresentationContentInteraction) == .scrolls, beside = all["presentationBackgroundInteraction"]?[0] as? PresentationBackgroundInteraction
            let free = beside?.always == true ? heights.filter { $0 != .large }.max { $0.uiKit.height(1000) < $1.uiKit.height(1000) } : beside?.most
            let now: [AnyHashable] = [Set(heights), chosen, line, r, scrolls, free]
            // What a finger chose is told to who keeps the choice.
            sheet.chose = choice.map { c in { id in if let to = heights.first(where: { $0.uiKit.identifier == id }), to != c.wrappedValue { c.wrappedValue = to } } }
            guard now != said else { return }
            said = now
            sheet.detents = heights.map(\.uiKit)
            if let chosen { sheet.selectedDetentIdentifier = chosen.uiKit.identifier }
            sheet.prefersGrabberVisible = line == .visible || line == .automatic && heights.count > 1
            sheet.preferredCornerRadius = r
            sheet.prefersScrollingExpandsWhenScrolledToEdge = !scrolls
            sheet.largestUndimmedDetentIdentifier = free?.uiKit.identifier
            sheet.invalidateDetents()
        }
        override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); dress() }
        /// Who showed it hears that it is gone before what was in it.
        override func isAway() { let f = left; left = nil; f?(); super.isAway() }
    }
    override func began(after old: Doing?) { if let old = old as? Presents { over = old.over }; asked = false }
    override func again() { asked = false; if let node, let h = node.host { settle(h) } }
    override func settle(_ h: Host) {
        guard let node, !asked, h.view.window != nil else { return }
        asked = true
        let shown = reading { now() }
        if let over, over.id != shown?.id { self.over = nil; over.left = gone; if let from = over.presentingViewController { from.dismiss(animated: true) } else { gone?() } }
        guard let shown else { return }
        let env = node.env, off = off, full = way == .full
        func tells(_ goes: DismissAction) -> (inout EnvironmentValues) -> Void { { e in
            let (scheme, wide, tall) = (e.colorScheme, e.horizontalSizeClass, e.verticalSizeClass)
            e = env
            // Where it comes from says nothing of what it is in.
            for name in ["inList", "inForm", "inStack", "oldStack", "column", "inBar", "largeTitle", "drawer", "onGlass"] { e[told: name] = nil }
            e[told: "barTop"] = full ? nil : [CGFloat(16)]
            (e.colorScheme, e.horizontalSizeClass, e.verticalSizeClass, e.isPresented) = (scheme, wide, tall, true)
            e.dismiss = goes
        } }
        if let over { over.off = off; over.tells = tells(over.goes); over.rootView = AnyView(shown.view); return }
        guard let from = h.free() else { asked = false; return }
        let c = Over(shown.id, AnyView(shown.view))
        c.off = off
        c.tells = tells(c.goes)
        // The views under a cover are still there, and keep the focus.
        c.modalPresentationCapturesStatusBarAppearance = true
        c.modalPresentationStyle = way == .full ? .overFullScreen : way == .popover ? .popover : .pageSheet
        c.left = { [weak self] in guard let self else { return }; self.over = nil; off(); self.gone?() }
        over = c
        // What is in it may ask to be shown otherwise on a phone. Nobody in it hears of anything before it comes.
        if way != .full { c.loadViewIfNeeded() }
        if way == .popover { c.view.layoutIfNeeded() }
        let asks = way == .full ? nil : (c.view as? HostView)?.host.said(["presentationCompactAdaptation"])["presentationCompactAdaptation"], how = asks?[env.verticalSizeClass == .compact ? 1 : 0] as? PresentationAdaptation
        if way == .sheet, how?.own == 4 { c.modalPresentationStyle = .overFullScreen }
        if way == .popover {
            // On a phone it is a sheet, unless it is to stay what it is.
            c.modalPresentationStyle = how?.own == 2 || how?.own == 1 ? .popover : how?.own == 4 ? .overFullScreen : .pageSheet
            if let p = c.popoverPresentationController {
                let all = node.followed(in: h.view), part = { [anchor] in anchor.part(of: all()) }
                (p.delegate, p.sourceView, p.sourceRect, p.follows) = (Stays.own, h.view, part(), part)
                // Where the arrow is to be, it is, however little room is left there.
                if let edge { let turned = env.layoutDirection == .rightToLeft; p.permittedArrowDirections = switch edge { case .top: .up; case .bottom: .down; case .leading: turned ? .right : .left; case .trailing: turned ? .left : .right } }
            }
        }
        if way != .popover { c.zoom = ZoomMover(h.root); c.transitioningDelegate = c.zoom }
        from.present(c, animated: true)
        c.dress()
    }
    override func ended() { if let over { self.over = nil; over.left = nil; over.presentingViewController?.dismiss(animated: false) } }
}
/// A popover stays one on a phone too.
private final class Stays: NSObject, UIPopoverPresentationControllerDelegate {
    static let own = Stays()
    func adaptivePresentationStyle(for c: UIPresentationController) -> UIModalPresentationStyle { .none }
}
extension PresentationDetent {
    @MainActor var uiKit: UISheetPresentationController.Detent {
        let v = value
        return switch own {
        case 0: .medium()
        case 1: .large()
        case 2: .custom(identifier: .init("part \(v)")) { ($0.maximumDetentValue * v * 3).rounded() / 3 }
        case 3: .custom(identifier: .init("high \(v)")) { _ in v }
        default: .custom(identifier: .init("own \(kind!.type)")) { [kind] in kind!.type.height(in: PresentationDetent.Context(maxDetentValue: $0.maximumDetentValue, env: EnvironmentValues(traits: .current))) }
        }
    }
}
extension Node {
    /// The part of a view that it takes.
    func reach(in v: UIView) -> CGRect {
        var r = CGRect.null
        for b in boxes { if let c = b.canvas?.view { r = r.union(c === v ? b.frame : c.convert(b.frame, to: v)) } }
        return r
    }
    /// The same with each edge at a pixel, which is what a balloon is told to come from.
    func edged(in v: UIView) -> CGRect {
        let r = reach(in: v), px = v.traitCollection.displayScale
        guard !r.isNull, px > 0 else { return r }
        func at(_ x: CGFloat) -> CGFloat { (x * px + 1e-4).rounded() / px }
        let (x, y) = (at(r.minX), at(r.minY))
        return CGRect(x: x, y: y, width: at(r.maxX) - x, height: at(r.maxY) - y)
    }
    /// The same, wherever that is by then.
    func followed(in v: UIView) -> () -> CGRect { { [weak self, weak v] in guard let self, let v else { return .null }; return self.edged(in: v) } }
}
extension Host {
    /// What modifiers of these names say, the outermost of each; those in the rows of a list aren't asked.
    func said(_ names: Set<String>) -> [String: [Any]] {
        var out: [String: [Any]] = [:]
        func look(_ n: Node) {
            if let t = n as? any Told, names.contains(t.toldName), out[t.toldName] == nil { out[t.toldName] = t.toldValues }
            if out.count == names.count || n is any Lazy { return }
            n.kids.forEach(look)
        }
        look(root)
        return out
    }
    /// Whether the hour and the battery are there, and how they are written, if somebody says it: for that bar, or for the bar by its older name
    var statusBar: (hidden: Bool?, style: UIStatusBarStyle?) {
        var out: (hidden: Bool?, style: UIStatusBarStyle?) = (nil, nil)
        func look(_ n: Node) {
            if let t = n as? any Told {
                func isOfIt(_ v: [Any]) -> Bool { v.count > 1 && (v[1] as? [ToolbarPlacement])?.contains(.statusBar) == true }
                switch t.toldName {
                case "statusBarHidden": if out.hidden == nil { out.hidden = t.toldValues.first as? Bool }
                case "toolbar": if out.hidden == nil, isOfIt(t.toldValues), let v = t.toldValues[0] as? Visibility, v != .automatic { out.hidden = v == .hidden }
                case "toolbarColorScheme": if out.style == nil, isOfIt(t.toldValues), let s = t.toldValues[0] as? ColorScheme { out.style = s == .dark ? .lightContent : .darkContent }
                default: break
                }
            }
            if n is any Lazy { return }
            for k in n.kids where (n as? any Covers)?.covers(k) != true { look(k) }
        }
        look(root)
        return out
    }
    /// Who presents, if nothing is over it yet: otherwise these views are asked again once that is gone.
    func free() -> UIViewController? {
        guard let from = presenter else { return nil }
        guard from.presentedViewController != nil else { return from }
        from.whenFree { [weak view] in view?.setNeedsLayout() }
        return nil
    }
    /// Who presents: the controller of these views, or the window's.
    var presenter: UIViewController? { controller ?? sequence(first: view as UIResponder) { $0.next }.lazy.compactMap { $0 as? UIViewController }.first(where: { _ in true }) ?? view.window?.rootViewController }
}

/// A question: its buttons are those that its views say.
final class Alerts: Doing {
    private let title: String, sheet: Bool, on: Binding<Bool>, actions: any View, message: (any View)?
    private var alert: UIAlertController?, asked = false, buttons: Node?, words: Node?
    nonisolated init(_ title: String, sheet: Bool = false, _ on: Binding<Bool>, _ actions: any View, _ message: (any View)?) { (self.title, self.sheet, self.on, self.actions, self.message) = (title, sheet, on, actions, message) }
    override var others: [Node] { [buttons, words].compactMap { $0 } }
    override func began(after old: Doing?) { if let old = old as? Alerts { (alert, buttons, words) = (old.alert, old.buttons, old.words) }; asked = false }
    override func again() { asked = false; if let node, let h = node.host { settle(h) } }
    override func settle(_ h: Host) {
        guard let node, !asked, h.view.window != nil else { return }
        asked = true
        let shown = reading { on.wrappedValue }
        if !shown { if let alert { self.alert = nil; alert.presentingViewController?.dismiss(animated: true) }; return }
        guard alert == nil else { return }
        guard let from = h.free() else { asked = false; return }
        buttons = (node as! any Growing).growOther(buttons, actions, node.env)
        words = message.map { (node as! any Growing).growOther(words, $0, node.env) }
        let c = UIAlertController(title: title, message: words.map { $0.boxes.flatMap { $0.spoken() }.compactMap(\.accessibilityLabel).joined(separator: "\n") }, preferredStyle: sheet ? .actionSheet : .alert), on = on
        var all: [any Pressed] = []
        func look(_ n: Node) { if let p = n as? any Pressed { all.append(p) } else { n.kids.forEach(look) } }
        look(buttons!)
        fields(buttons!).forEach { c.add($0.field) }
        if sheet, let p = c.popoverPresentationController { (p.sourceView, p.sourceRect, p.canOverlapSourceViewRect) = (h.view, node.edged(in: h.view), true); p.follows = node.followed(in: h.view) }
        for p in all {
            let name = p.boxes.flatMap { $0.spoken() }.compactMap(\.accessibilityLabel).joined(separator: " ")
            let a = UIAlertAction(title: name, style: p.role == .cancel ? .cancel : p.role == .destructive ? .destructive : .default) { [weak self] _ in self?.alert = nil; p.fire(); on.wrappedValue = false }
            a.isEnabled = !p.isOff
            c.addAction(a)
        }
        if all.isEmpty { c.addAction(UIAlertAction(title: String(system: "OK"), style: .default) { [weak self] _ in self?.alert = nil; on.wrappedValue = false }) }
        if sheet, !c.actions.contains(where: { $0.style == .cancel }) { c.addAction(UIAlertAction(title: String(system: "Cancel"), style: .cancel) { [weak self] _ in self?.alert = nil; on.wrappedValue = false }) }
        alert = c
        from.present(c, animated: true)
    }
    /// The fields among its views go into the question.
    private func fields(_ n: Node) -> [FieldNode] { (n as? FieldNode).map { [$0] } ?? n.kids.flatMap(fields) }
    override func ended() { others.forEach { $0.end() }; if let alert { self.alert = nil; alert.presentingViewController?.dismiss(animated: false) } }
}
@MainActor protocol Growing: Node { func growOther(_ old: Node?, _ v: any View, _ env: EnvironmentValues) -> Node }
extension KeptNode: Growing { func growOther(_ old: Node?, _ v: any View, _ env: EnvironmentValues) -> Node { Self.growAny(old, v, env, self) } }
extension PopoverAttachmentAnchor {
    func part(of r: CGRect) -> CGRect {
        switch self {
        case .point(let p): return CGRect(x: r.minX + p.x * r.width, y: r.minY + p.y * r.height, width: 0, height: 0)
        case .rect(let s): return (s.values.first as? CGRect)?.offsetBy(dx: r.minX, dy: r.minY) ?? r
        }
    }
}

// MARK: A height of the app's own

public protocol CustomPresentationDetent { typealias Context = PresentationDetent.Context; static func height(in context: Context) -> CGFloat? }
extension PresentationDetent {
    public static func custom<D: CustomPresentationDetent>(_ type: D.Type) -> Self { Self(own: 4, value: 0, kind: Kind(type: type)) }
    struct Kind: Hashable, Sendable {
        let type: any CustomPresentationDetent.Type
        static func == (a: Self, b: Self) -> Bool { ObjectIdentifier(a.type) == ObjectIdentifier(b.type) }
        func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(type)) }
    }
    /// How high it may be at most, and all that a view there can ask about.
    @dynamicMemberLookup public struct Context {
        public let maxDetentValue: CGFloat
        let env: EnvironmentValues
        public subscript<T>(dynamicMember path: KeyPath<EnvironmentValues, T>) -> T { env[keyPath: path] }
    }
}
