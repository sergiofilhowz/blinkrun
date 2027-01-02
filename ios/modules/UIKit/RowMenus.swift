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
    let previewViewController: UIViewController?
    init(_ c: UIViewController? = nil) { previewViewController = c }
    private var along: [() -> Void] = [], after: [() -> Void] = []
    func addAnimations(_ a: @escaping () -> Void) { along.append(a) }
    func addCompletion(_ c: @escaping () -> Void) { after.append(c) }
    func go() {
        let (along, after) = (along, after)
        if along.isEmpty { return after.forEach { $0() } }
        UIView.animate(withDuration: 0.3, animations: { along.forEach { $0() } }) { _ in after.forEach { $0() } }
    }
}

extension UIContextMenuConfiguration {
    /// What is to be seen over the menu, if the app makes that.
    func shows() -> UIViewController? { let c = previewProvider?(); c?.loadViewIfNeeded(); return c }
}
extension UIViewController {
    /// How it lies over a menu: as large as it says it prefers to be.
    func onPlate(_ tapped: @escaping () -> Void) -> Menus.Shown { let s = preferredContentSize; var p = Menus.Shown(self, s.width > 0 && s.height > 0 ? s : nil); p.tapped = tapped; return p }
}

extension UITargetedPreview {
    /// A menu goes back to where it came from, and to nowhere else yet.
    func isBack(of p: UITargetedPreview) { if view !== p.view, view.window != nil { unready("a context menu that goes into another view than it came out of") } }
}

/// Who has rows with menus.
@MainActor protocol Menued: Rowed {
    func rowMenu(_ i: IndexPath, at p: CGPoint) -> UIContextMenuConfiguration?
    /// The one that is lit by a finger isn't any more.
    func rowsLetGo()
    /// Those that the menu of this one is for
    func rowsChosen(with i: IndexPath) -> [IndexPath]
    func rowPreview(_ i: IndexPath, _ c: UIContextMenuConfiguration) -> UITargetedPreview?
    /// What it goes back into
    func rowLeaves(_ i: IndexPath, _ c: UIContextMenuConfiguration) -> UITargetedPreview?
    func rowMenu(_ c: UIContextMenuConfiguration, comes: Bool, _ a: MenuMoves)
    /// What the app shows over the menu was tapped.
    func rowMenu(_ c: UIContextMenuConfiguration, tapped a: MenuMoves)
    /// The old menu of a row that has no other: its words, and who is told of the one that is chosen
    func rowWords(_ i: IndexPath) -> [UIMenuElement]
    /// It stays lit as long as they are there.
    func rowStays(_ i: IndexPath, _ lit: Bool)
}
extension Menued {
    func rowsChosen(with i: IndexPath) -> [IndexPath] { [i] }
    func rowWords(_ i: IndexPath) -> [UIMenuElement] { [] }
    func rowStays(_ i: IndexPath, _ lit: Bool) {}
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
    /// What an app closes or changes the open one by
    private(set) lazy var interaction = UIContextMenuInteraction(rows: self, hold)
    var view: UIView? { table as? UIView }
    /// A finger rests on it: what has a menu is known before the row lights up.
    func touched(_ i: IndexPath, at p: CGPoint) { asked = table.rowMenu(i, at: p).map { (i, $0) } }
    func left() { if open == nil { asked = nil } }
    /// The row under the finger that may have only the old menu, and its words
    var old: IndexPath?
    private var words: [UIMenuElement] = []
    /// Where rows can be taken along, the finger that would do so asks for the menu.
    var isLed = false
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        if asked != nil { return !isLed }
        words = old.map { table.rowWords($0) } ?? []
        return !words.isEmpty
    }
    private func held() {
        guard hold.state == .began else { return }
        if let asked { return open(asked.path, asked.config) }
        guard let i = old, let cell = table.rowFace(i) else { return }
        table.rowsLetGo()
        table.rowStays(i, true)
        Menus.words(UIMenu(children: words), at: cell.bounds, of: cell, by: cell) { [weak self] in self?.table.rowStays(i, false) }
    }
    func has(_ i: IndexPath) -> Bool { asked?.path == i }
    func opens(_ i: IndexPath) { if let asked, asked.path == i { open(i, asked.config) } }
    private func open(_ i: IndexPath, _ c: UIContextMenuConfiguration) {
        guard let cell = table.rowFace(i) else { return }
        table.rowsLetGo()
        asked = nil
        // A page can stand there without a menu.
        let said = c.actionProvider?([]), own = c.shows()
        guard let m = said ?? (own == nil ? nil : UIMenu()) else { return }
        let shown = table.rowPreview(i, c) ?? UITargetedPreview(view: cell), moves = MenuMoves(own)
        open = i
        table.rowMenu(c, comes: true, moves)
        var performs: MenuMoves?
        let taps = { [weak self] in
            let moves = MenuMoves(own)
            if own != nil { moves.preferredCommitStyle = .pop }
            performs = moves
            self?.table.rowMenu(c, tapped: moves)
            Menus.close()
        }
        let gone = { [weak self] () -> Void in
            self?.open = nil
            let ends = { @MainActor () -> Void in
                guard let self else { return }
                let moves = MenuMoves(own)
                self.table.rowMenu(c, comes: false, moves)
                performs?.go()
                moves.go()
                self.table.rowLeaves(i, c)?.isBack(of: shown)
            }
            // What was chosen happens first.
            if performs != nil { ends() } else { DispatchQueue.main.async { MainActor.assumeIsolated(ends) } }
        }
        let others = own == nil ? table.rowsChosen(with: i).filter { $0 != i }.sorted() : []
        if others.isEmpty { Menus.open(m, of: shown, by: shown.view, shown: own.map { $0.onPlate(taps) }, gone: gone) } else {
            Menus.open(m, of: shown, with: others.compactMap { o in table.rowPreview(o, c) ?? table.rowFace(o).map { UITargetedPreview(view: $0) } }, number: c.badgeCount > 0 ? c.badgeCount : others.count + 1, by: shown.view, gone: gone)
        }
        moves.go()
        Menus.now?.taken = taps
    }
}
