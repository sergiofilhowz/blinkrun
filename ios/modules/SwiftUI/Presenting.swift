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
        var left: (() -> Void)?
        init(_ id: AnyHashable, _ v: AnyView) { self.id = id; super.init(rootView: v) }
        required init?(coder: NSCoder) { unready() }
        override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); if presentingViewController == nil || view.window != nil { let f = left; left = nil; f?() } }
    }
    override func began(after old: Doing?) { if let old = old as? Presents { over = old.over }; asked = false }
    override func again() { asked = false; if let node, let h = node.host { settle(h) } }
    override func settle(_ h: Host) {
        guard let node, !asked, h.view.window != nil else { return }
        asked = true
        let shown = reading { now() }
        if let over, over.id != shown?.id { self.over = nil; over.left = nil; over.presentingViewController?.dismiss(animated: true); gone?() }
        guard let shown else { return }
        let env = node.env, off = off, tells: (inout EnvironmentValues) -> Void = { e in
            let (scheme, wide, tall) = (e.colorScheme, e.horizontalSizeClass, e.verticalSizeClass)
            e = env
            (e.colorScheme, e.horizontalSizeClass, e.verticalSizeClass, e.isPresented) = (scheme, wide, tall, true)
            e.dismiss = DismissAction { off() }
        }
        if let over { over.tells = tells; over.rootView = AnyView(shown.view); return }
        guard let from = h.presenter, from.presentedViewController == nil else { asked = false; return }
        let c = Over(shown.id, AnyView(shown.view))
        c.tells = tells
        c.modalPresentationStyle = way == .full ? .fullScreen : way == .popover ? .popover : .pageSheet
        c.left = { [weak self] in guard let self else { return }; self.over = nil; off(); self.gone?() }
        over = c
        from.present(c, animated: true)
    }
    override func ended() { if let over { self.over = nil; over.left = nil; over.presentingViewController?.dismiss(animated: false) } }
}
extension Host {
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
        guard let from = h.presenter, from.presentedViewController == nil else { asked = false; return }
        buttons = (node as! any Growing).growOther(buttons, actions, node.env)
        words = message.map { (node as! any Growing).growOther(words, $0, node.env) }
        let c = UIAlertController(title: title, message: words.map { $0.boxes.flatMap { $0.spoken() }.compactMap(\.accessibilityLabel).joined(separator: "\n") }, preferredStyle: sheet ? .actionSheet : .alert), on = on
        var all: [any Pressed] = []
        func look(_ n: Node) { if let p = n as? any Pressed { all.append(p) } else { n.kids.forEach(look) } }
        look(buttons!)
        for p in all {
            let name = p.boxes.flatMap { $0.spoken() }.compactMap(\.accessibilityLabel).joined(separator: " ")
            let a = UIAlertAction(title: name, style: p.role == .cancel ? .cancel : p.role == .destructive ? .destructive : .default) { [weak self] _ in self?.alert = nil; on.wrappedValue = false; p.fire() }
            a.isEnabled = !p.isOff
            c.addAction(a)
        }
        if all.isEmpty { c.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in self?.alert = nil; on.wrappedValue = false }) }
        if sheet, !c.actions.contains(where: { $0.style == .cancel }) { c.addAction(UIAlertAction(title: "Cancel", style: .cancel) { [weak self] _ in self?.alert = nil; on.wrappedValue = false }) }
        alert = c
        from.present(c, animated: true)
    }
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
        guard let from = h.presenter, from.presentedViewController == nil else { asked = false; return }
        guard let c = make() else { on.wrappedValue = false; return }
        let e = Ear()
        e.done = { [weak self] in self?.done($0) }
        (ear, c.delegate, picker) = (e, e, c)
        from.present(c, animated: true)
    }
}
@MainActor protocol Growing: Node { func growOther(_ old: Node?, _ v: any View, _ env: EnvironmentValues) -> Node }
extension KeptNode: Growing { func growOther(_ old: Node?, _ v: any View, _ env: EnvironmentValues) -> Node { Self.growAny(old, v, env, self) } }
