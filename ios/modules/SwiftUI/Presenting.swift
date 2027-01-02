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
            if let s = all["presentationBackground"]?[0] as? any ShapeStyle {
                let v = under ?? HostView(frame: view.bounds)
                v.host.show(Rectangle().fill(AnyShapeStyle(s)).ignoresSafeArea())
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
            if let p = c.popoverPresentationController { (p.delegate, p.sourceView, p.sourceRect) = (Stays.own, h.view, node.reach(in: h.view)); p.follows = node.followed(in: h.view) }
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
        default: .custom(identifier: .init("high \(v)")) { _ in v }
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
    /// The same, wherever that is by then.
    func followed(in v: UIView) -> () -> CGRect { { [weak self, weak v] in guard let self, let v else { return .null }; return self.reach(in: v) } }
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
        if sheet, let p = c.popoverPresentationController { (p.sourceView, p.sourceRect) = (h.view, node.reach(in: h.view)); p.follows = node.followed(in: h.view) }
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

/// The system's own screen for files. A test chooses by its delegate, as a person would by a tap.
final class PicksFiles: Doing {
    private let on: Binding<Bool>, make: () -> UIDocumentPickerViewController?, picked: ([URL]) -> Void
    private var picker: UIDocumentPickerViewController?, asked = false
    private final class Ear: NSObject, UIDocumentPickerDelegate {
        var done: ([URL]?) -> Void = { _ in }
        func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt all: [URL]) { done(all) }
        func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) { done(nil) }
    }
    private var ear: Ear?
    nonisolated init(_ on: Binding<Bool>, _ make: @escaping () -> UIDocumentPickerViewController?, _ picked: @escaping ([URL]) -> Void) { (self.on, self.make, self.picked) = (on, make, picked) }
    override func began(after old: Doing?) { if let old = old as? PicksFiles { (picker, ear) = (old.picker, old.ear) }; asked = false; ear?.done = { [weak self] in self?.done($0) } }
    private func done(_ all: [URL]?) { let c = picker; picker = nil; on.wrappedValue = false; c?.presentingViewController?.dismiss(animated: true); if let all { picked(all) } }
    override func again() { asked = false; if let node, let h = node.host { settle(h) } }
    override func settle(_ h: Host) {
        guard let node, !asked, h.view.window != nil else { return }
        asked = true
        let shown = reading { on.wrappedValue }
        if !shown { if let picker { self.picker = nil; picker.presentingViewController?.dismiss(animated: true) }; return }
        guard picker == nil else { return }
        guard let from = h.free() else { asked = false; return }
        guard let c = make() else { on.wrappedValue = false; return }
        let e = Ear()
        e.done = { [weak self] in self?.done($0) }
        (ear, c.delegate, picker) = (e, e, c)
        from.present(c, animated: true)
    }
}
@MainActor protocol Growing: Node { func growOther(_ old: Node?, _ v: any View, _ env: EnvironmentValues) -> Node }
extension KeptNode: Growing { func growOther(_ old: Node?, _ v: any View, _ env: EnvironmentValues) -> Node { Self.growAny(old, v, env, self) } }
