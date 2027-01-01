import CoreGraphics
@_spi(Modules) import QuartzCore

// What something has when a finger rests on it: a menu, with the thing itself lifted over the rest. Rows of a table and cells of a
// collection are asked for theirs one by one.

@MainActor @preconcurrency public protocol UIContextMenuInteractionAnimating: NSObjectProtocol {
    var previewViewController: UIViewController? { get }
    func addAnimations(_ a: @escaping () -> Void)
    func addCompletion(_ c: @escaping () -> Void)
}
@_foreign public nonisolated enum UIContextMenuInteractionCommitStyle: Int, Sendable { case dismiss, pop }
@MainActor @preconcurrency public protocol UIContextMenuInteractionCommitAnimating: UIContextMenuInteractionAnimating { var preferredCommitStyle: UIContextMenuInteractionCommitStyle { get set } }

/// What is to happen while a menu comes or goes, and after that.
final class MenuMoves: NSObject, UIContextMenuInteractionCommitAnimating {
    var preferredCommitStyle = UIContextMenuInteractionCommitStyle.dismiss
    var previewViewController: UIViewController? { nil }
    private var along: [() -> Void] = [], after: [() -> Void] = []
    func addAnimations(_ a: @escaping () -> Void) { along.append(a) }
    func addCompletion(_ c: @escaping () -> Void) { after.append(c) }
    func go() {
        let (along, after) = (along, after)
        if along.isEmpty { return after.forEach { $0() } }
        UIView.animate(withDuration: 0.3, animations: { along.forEach { $0() } }) { _ in after.forEach { $0() } }
    }
}

/// Who has rows with menus.
@MainActor protocol Menued: Rowed {
    func rowMenu(_ i: IndexPath, at p: CGPoint) -> UIContextMenuConfiguration?
    /// The one that is lit by a finger isn't any more.
    func rowsLetGo()
    func rowPreview(_ i: IndexPath, _ c: UIContextMenuConfiguration) -> UITargetedPreview?
    func rowMenu(_ c: UIContextMenuConfiguration, comes: Bool, _ a: MenuMoves)
}
@MainActor final class RowMenus: NSObject, UIGestureRecognizerDelegate {
    private unowned let table: any Menued
    private let hold = UILongPressGestureRecognizer(target: nil, action: nil)
    private var asked: (path: IndexPath, config: UIContextMenuConfiguration)?
    /// The row whose menu is open
    private(set) var open: IndexPath?
    init(_ t: any Menued) {
        table = t
        super.init()
        hold.delegate = self
        hold.ear = { [weak self] in self?.held() }
        t.addGestureRecognizer(hold)
    }
    /// A finger rests on it: what has a menu is known before the row lights up.
    func touched(_ i: IndexPath, at p: CGPoint) { asked = table.rowMenu(i, at: p).map { (i, $0) } }
    func left() { if open == nil { asked = nil } }
    /// Where rows can be taken along, the finger that would do so asks for the menu.
    var isLed = false
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { asked != nil && !isLed }
    private func held() { if hold.state == .began, let asked { open(asked.path, asked.config) } }
    func has(_ i: IndexPath) -> Bool { asked?.path == i }
    func opens(_ i: IndexPath) { if let asked, asked.path == i { open(i, asked.config) } }
    private func open(_ i: IndexPath, _ c: UIContextMenuConfiguration) {
        guard let cell = table.rowFace(i) else { return }
        table.rowsLetGo()
        asked = nil
        let m = c.actionProvider?([])
        if c.previewProvider != nil { unready("the preview of a menu that an app makes") as Void }
        guard let m else { return }
        let shown = table.rowPreview(i, c)?.view ?? cell, moves = MenuMoves()
        open = i
        table.rowMenu(c, comes: true, moves)
        moves.go()
        Menus.open(m, at: shown.bounds, of: shown, by: shown, lift: { [weak shown] list, scale in shown?.layer.writeOwn(into: list, scale: scale) }, lifted: { [weak shown] in shown.map { [$0] } ?? [] }) { [weak self] in
            self?.open = nil
            // What was chosen happens first.
            DispatchQueue.main.async { MainActor.assumeIsolated {
                guard let self else { return }
                let moves = MenuMoves()
                self.table.rowMenu(c, comes: false, moves)
                moves.go()
            } }
        }
    }
}
