import CoreGraphics

// Controllers of a storyboard, those that have a nib for their view, and the segues that lead from one to another.

/// What a controller keeps of the file that it is from, until its view is made and for the segues that start at it.
@MainActor final class BoardSeat {
    let file: BoardFile, board: UIStoryboard?, id: String
    fileprivate(set) weak var controller: UIViewController?
    /// What else is in its scene by its id, and the lines where its bars end
    fileprivate(set) var known: [String: AnyObject] = [:], guides: [String: BoardGuide] = [:]
    fileprivate var view: BoardNode?, refresh: BoardNode?
    /// What ties something in the scene to something in the view
    fileprivate var rest: [(tie: BoardNode, from: NSObject)] = []
    fileprivate var segues: [BoardSegue] = []
    init(_ f: BoardFile, _ b: UIStoryboard?, _ n: BoardNode, _ c: UIViewController) { (file, board, id, controller) = (f, b, n.id, c) }
    fileprivate var views: String? { view.map { "\(id)-view-\($0.id)" } }
}

extension BoardCoder {
    /// A controller with all that is in its scene, and with those that it is nothing without
    func first(_ id: String, _ creator: UIStoryboard.Creator?) -> UIViewController {
        let c = controller(id, creator)
        finish { tie, from, seat in seat?.rest.append((tie, from)) }
        return c
    }
    private func controller(_ id: String, _ creator: UIStoryboard.Creator? = nil) -> UIViewController {
        if let c = known[id] as? UIViewController { return c }
        guard let scene = file.scenes[id] else { unready("a way to \(id), which \(file.name) has no scene for") }
        let all = scene.opened.all("objects"), up = seat
        defer { seat = up }
        guard let n = all.first(where: { $0.id == id }) else { unready("the scene of \(id) in \(file.name)") }
        if n.tag == "viewControllerPlaceholder" { return elsewhere(n, creator) }
        guard let c = object(n, creator) as? UIViewController else { fatalError("the class of a controller in \(file.name) isn't one") }
        for o in all where o.id != id {
            if o.tag == "exit" { known[o.id] = BoardExit() } else if o.tag != "placeholder" { object(o) }
        }
        for s in n.all("connections") where s.tag == "segue" && s["kind"] == "relationship" { relate(c, s) }
        return c
    }
    /// A controller of another storyboard
    private func elsewhere(_ n: BoardNode, _ creator: UIStoryboard.Creator?) -> UIViewController {
        guard let name = n["storyboardName"] else { unready("a storyboard without a name in \(file.name)") }
        let b = UIStoryboard(name: name, bundle: n["bundleIdentifier"].flatMap { Bundle(identifier: $0) } ?? file.bundle)
        if let i = n["referencedIdentifier"] { return b.named(i, creator) }
        return b.initial(creator) ?? { fatalError("Storyboard (\(b)) has no initial view controller") }()
    }
    private func relate(_ c: UIViewController, _ s: BoardNode) {
        let to = controller(s["destination"] ?? "")
        switch (c, s["relationship"]) {
        case (let n as UINavigationController, _): n.viewControllers = [to]
        // The first one's view is loaded at once, which has to find its outlets.
        case (let t as UITabBarController, _): later.append { t.viewControllers = (t.viewControllers ?? []) + [to] }
        case (let p as UISplitViewController, let r):
            if p.style == .unspecified { p.viewControllers += [to] }
            else if let k = pick(r, ["masterViewController", "supplementaryViewController", "detailViewController", "compactViewController", "inspectorViewController"]) { p.setViewController(to, for: [.primary, .supplementary, .secondary, .compact, .inspector][k]) }
        default: unready("a relationship \(s["relationship"] ?? "") of \(type(of: c)) in \(file.name)")
        }
    }

    // MARK: What a file says of a controller

    private static let ways = ["none", "fullScreen", "pageSheet", "formSheet", "currentContext", "custom", "overFullScreen", "overCurrentContext", "popover"]
    func way(_ n: BoardNode) -> UIModalPresentationStyle? { n["modalPresentationStyle"] == "automatic" ? .automatic : pick(n["modalPresentationStyle"], Self.ways, from: -1).flatMap { UIModalPresentationStyle(rawValue: $0) } }
    func change(_ n: BoardNode) -> UIModalTransitionStyle? { pick(n["modalTransitionStyle"], ["coverVertical", "flipHorizontal", "crossDissolve", "partialCurl"]).flatMap { UIModalTransitionStyle(rawValue: $0) } }
    func read(_ c: UIViewController) {
        stands(c)
        let n = at, s = BoardSeat(file, board, n, c)
        seat = s
        c.scene = s
        s.view = n.kid("view")
        for g in n.all("layoutGuides") { s.guides[g.id] = BoardGuide(top: g["type"] == "top") }
        if let r = n.bool("useStoryboardIdentifierAsRestorationIdentifier") == true ? n["storyboardIdentifier"] : n["restorationIdentifier"] { c.restorationIdentifier = r }
        if let t = words(n, "title") { c.title = t }
        if let w = way(n) { c.modalPresentationStyle = w }
        if let w = change(n) { c.modalTransitionStyle = w }
        if let b = n.bool("definesPresentationContext") { c.definesPresentationContext = b }
        if let b = n.bool("modalInPresentation") { c.isModalInPresentation = b }
        if let b = n.bool("hidesBottomBarWhenPushed") { c.hidesBottomBarWhenPushed = b }
        if let b = n.bool("extendedLayoutIncludesOpaqueBars") { c.extendedLayoutIncludesOpaqueBars = b }
        if let b = n.bool("automaticallyAdjustsScrollViewInsets") { c.automaticallyAdjustsScrollViewInsets = b }
        if let e = n.kid("edgesForExtendedLayout") { c.edgesForExtendedLayout = [e.bool("top") == true ? .top : [], e.bool("left") == true ? .left : [], e.bool("bottom") == true ? .bottom : [], e.bool("right") == true ? .right : []] }
        if let z = n.kid("preferredContentSize") ?? n.kid("contentSizeForViewInPopover") { c.preferredContentSize = size(z) }
        if let i = n.kid("navigationItem"), let o = object(i) as? UINavigationItem { c.navigationItem = o; o.owner = c }
        if let i = n.kid("tabBarItem"), let o = object(i) as? UITabBarItem { c.tabBarItem = o }
        let tools = n.all("toolbarItems").compactMap { object($0) as? UIBarButtonItem }
        if !tools.isEmpty { c.toolbarItems = tools }
    }
    func read(_ c: UINavigationController) {
        if let b = at.bool("navigationBarHidden") { c.isNavigationBarHidden = b }
        if let b = at.bool("toolbarHidden") { c.isToolbarHidden = b }
        if let b = at.bool("hidesBarsOnTap") { c.hidesBarsOnTap = b }
        if let b = at.kid("navigationBar"), let o = object(b) as? UINavigationBar { c.navigationBar = o }
        if let b = at.kid("toolbar"), let o = object(b) as? UIToolbar { c.toolbar = o }
    }
    func read(_ c: UITabBarController) { if let b = at.kid("tabBar"), let o = object(b) as? UITabBar { c.tabBar = c.takes(o); if b.kid("tintColor") != nil { o.tintColor = nil } } }
    func read(_ c: UITableViewController) {
        if let b = at.bool("clearsSelectionOnViewWillAppear") { c.clearsSelectionOnViewWillAppear = b }
        seat?.refresh = at.kid("refreshControl")
    }
    func read(_ c: UICollectionViewController) {
        if let b = at.bool("clearsSelectionOnViewWillAppear") { c.clearsSelectionOnViewWillAppear = b }
    }
    func read(_ c: UISplitViewController) {
        if let m = pick(at["preferredDisplayMode"], ["automatic", "primaryHidden", "allVisible", "primaryOverlay", "twoBesideSecondary", "twoOverSecondary", "twoDisplaceSecondary"]) { c.preferredDisplayMode = UISplitViewController.DisplayMode(rawValue: m)! }
        if let b = pick(at["behavior"], ["automatic", "tile", "overlay", "displace"]) { c.preferredSplitBehavior = UISplitViewController.SplitBehavior(rawValue: b)! }
    }
    var columns: UISplitViewController.Style { pick(at["style"], ["unspecified", "doubleColumn", "tripleColumn"]).flatMap { UISplitViewController.Style(rawValue: $0) } ?? .unspecified }
    var turns: (UIPageViewController.TransitionStyle, UIPageViewController.NavigationOrientation, CGFloat) {
        let s = UIPageViewController.TransitionStyle(rawValue: pick(at["transitionStyle"], ["pageCurl", "scroll"]) ?? 0)!
        if s == .pageCurl { unready("pages that curl (UIPageViewController's .pageCurl)") as Void }
        return (s, UIPageViewController.NavigationOrientation(rawValue: pick(at["navigationOrientation"], ["horizontal", "vertical"]) ?? 0)!, at.number("pageSpacing") ?? 0)
    }

    // MARK: Its view

    fileprivate func view(of c: UIViewController, _ n: BoardNode) {
        guard let seat, let v = object(n.opened) as? UIView else { unready("the view of \(type(of: c)) in \(file.name)") }
        c.view = v
        if let r = seat.refresh, let t = c as? UITableViewController { t.refreshControl = object(r) as? UIRefreshControl }
        rest = seat.rest
        (seat.view, seat.refresh, seat.rest) = (nil, nil, [])
        finish()
    }

    // MARK: Segues

    func segue(_ c: BoardNode, _ from: NSObject, _ seat: BoardSeat) {
        guard c["kind"] != "relationship" else { return }
        let s = BoardSegue(c, seat)
        if c["kind"] == "embed" {
            guard let room = from as? UIView else { return }
            return later.append { s.embed(in: room) }
        }
        let go = Selector("perform:")
        switch from {
        case is UIViewController: return
        case let cell as UITableViewCell: if c["trigger"] == "accessoryAction" { cell.asks = s } else { cell.leads = s }; return
        case let cell as UICollectionViewCell: cell.leads = s; return
        case let v as UIControl: v.addTarget(s, action: go, for: Self.events[c["eventType"] ?? c["trigger"] ?? ""] ?? (v is UIButton ? .touchUpInside : .primaryActionTriggered))
        case let b as UIBarButtonItem: (b.target, b.action) = (s, go)
        case let g as UIGestureRecognizer: g.addTarget(s, action: go)
        default: unready("a segue that starts at \(type(of: from)) in \(file.name)") as Void
        }
        seat.segues.append(s)
    }
}
/// Where a scene says that the way leads back
final class BoardExit: NSObject {}

@MainActor @preconcurrency open class UIStoryboardSegue: NSObject {
    public let identifier: String?, source: UIViewController, destination: UIViewController
    private var own: (() -> Void)?
    public init(identifier i: String?, source s: UIViewController, destination d: UIViewController) { (identifier, source, destination) = (i, s, d); super.init() }
    public convenience init(identifier i: String?, source s: UIViewController, destination d: UIViewController, performHandler f: @escaping () -> Void) { self.init(identifier: i, source: s, destination: d); own = f }
    fileprivate func does(_ f: @escaping () -> Void) { own = f }
    open func perform() {
        guard let own else { fatalError("Subclasses of UIStoryboardSegue must override -perform.") }
        own()
    }
}
@MainActor @preconcurrency open class UIStoryboardUnwindSegueSource: NSObject {
    public let source: UIViewController, sender: Any?, unwindAction: Selector
    init(_ s: UIViewController, _ w: Any?, _ a: Selector) { (source, sender, unwindAction) = (s, w, a) }
}

/// A way out of a scene, as the file has it. Something in the scene sets it off, or the app does by its name.
@MainActor final class BoardSegue: NSObject {
    private let node: BoardNode, seat: BoardSeat
    init(_ n: BoardNode, _ s: BoardSeat) { (node, seat) = (n, s) }
    private var name: String? { node["identifier"] }
    @objc func perform(_ sender: Any?) {
        guard let c = seat.controller else { return }
        if let g = sender as? UIGestureRecognizer, g.state != .ended && g.state != .began { return }
        if node["kind"] != "unwind", !c.shouldPerformSegue(withIdentifier: name ?? "", sender: sender) { return }
        go(from: c, sender)
    }
    private func to(_ c: UIViewController, _ sender: Any?) -> UIViewController {
        guard let board = seat.board, let id = node["destination"] else { unready("a segue that leads nowhere in \(seat.file.name)") }
        // The app may make it itself, out of what is known by then.
        guard let maker = node["destinationCreationSelector"] else { return board.make(id) }
        return board.make(id) { [name] coder in
            guard let f = _message3(c, maker) else { fatalError("-[\(NSStringFromClass(type(of: c))) \(maker)]: unrecognized selector sent to instance \(Unmanaged.passUnretained(c).toOpaque())") }
            return f(c, coder, sender, name) as? UIViewController
        }
    }
    private func segue(_ c: UIViewController, _ d: UIViewController, _ usual: @escaping () -> Void) -> UIStoryboardSegue {
        guard let own = node["customClass"] else { return UIStoryboardSegue(identifier: name, source: c, destination: d, performHandler: usual) }
        guard let t = BoardCoder(seat.file, seat.board).named(own, node) as? UIStoryboardSegue.Type else { fatalError("Cannot find segue class named \(own)") }
        let s = t.init(identifier: name, source: c, destination: d)
        if node["kind"] != "custom" { s.does(usual) }
        return s
    }
    func go(from c: UIViewController, _ sender: Any?) {
        guard node["kind"] != "unwind" else { return back(from: c, sender) }
        let d = to(c, sender), coder = BoardCoder(seat.file, seat.board), moves = node["animates"] != "NO", by = sender
        let s = segue(c, d) { [node] in
            if let w = coder.way(node) { d.modalPresentationStyle = w }
            if let w = coder.change(node) { d.modalTransitionStyle = w }
            switch node["kind"] {
            case "show": c.show(d, sender: by)
            case "showDetail", "replace": c.showDetailViewController(d, sender: by)
            case "push": if let n = c.navigationController { n.pushViewController(d, animated: moves) } else { fatalError("Push segues can only be used when the source controller is managed by an instance of UINavigationController.") }
            case "presentation", "modal": c.present(d, animated: moves)
            case "popoverPresentation", "popover":
                d.modalPresentationStyle = .popover
                if let p = d.popoverPresentationController {
                    if let b = by as? UIBarButtonItem { p.barButtonItem = b } else if let v = by as? UIView { (p.sourceView, p.sourceRect) = (v, v.bounds) }
                    if let arrows = node.kid("popoverArrowDirection") {
                        var all: UIPopoverArrowDirection = []
                        for (n, one) in [("up", UIPopoverArrowDirection.up), ("down", .down), ("left", .left), ("right", .right)] where arrows.bool(n) == true { all.insert(one) }
                        p.permittedArrowDirections = all
                    }
                }
                c.present(d, animated: moves)
            default: unready("a segue that is a \(node["kind"] ?? "nothing")")
            }
        }
        c.prepare(for: s, sender: sender)
        if moves { s.perform() } else { UIView.performWithoutAnimation { s.perform() } }
    }
    /// The child that a container of the view has from the beginning
    func embed(in room: UIView) {
        guard let c = seat.controller, c.shouldPerformSegue(withIdentifier: name ?? "", sender: room) else { return }
        let d = to(c, room)
        let s = segue(c, d) {
            c.addChild(d)
            let v = d.view!
            v.frame = room.bounds
            v.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            room.addSubview(v)
            d.didMove(toParent: c)
        }
        c.prepare(for: s, sender: room)
        s.perform()
    }

    // MARK: The way back

    private func back(from c: UIViewController, _ sender: Any?) {
        guard let a = node["unwindAction"] else { return }
        let action = Selector(a), way = UIStoryboardUnwindSegueSource(c, sender, action)
        guard let d = Self.target(way) else { return }
        guard c.shouldPerformSegue(withIdentifier: name ?? "", sender: sender) else { return }
        let moves = node["animates"] != "NO"
        let s = segue(c, d) { d.lies(over: c, moves) }
        c.prepare(for: s, sender: sender)
        action.send(to: d, s)
        s.perform()
    }
    /// The nearest one that says it can be gone back to: within what holds the one that is left, and then in what that came from.
    private static func target(_ w: UIStoryboardUnwindSegueSource) -> UIViewController? {
        func within(_ c: UIViewController, _ not: UIViewController?) -> UIViewController? {
            for k in c.allowedChildrenForUnwinding(from: w) where k !== not { if let t = within(k, nil) { return t } }
            return c !== w.source && c.canPerformUnwindSegueAction(w.unwindAction, from: w.source, sender: w.sender) ? c : nil
        }
        var at: UIViewController? = w.source, was: UIViewController?
        while let c = at {
            if let t = within(c, was) { return t }
            (at, was) = (c.parent ?? c.presentingViewController, c)
        }
        return nil
    }
}

extension UIViewController {
    public var storyboard: UIStoryboard? { scene?.board }
    /// What of its view is made by a file: a scene has it, or a nib that is called like the controller or as it was told.
    func boards() -> Bool {
        if let s = scene, let n = s.view {
            BoardCoder(s.file, s.board, s).view(of: self, n)
            return true
        }
        guard scene == nil, let name = nibName else { return false }
        UINib(nibName: name, bundle: nibBundle).instantiate(withOwner: self)
        if !isViewLoaded { fatalError("-[UIViewController _loadViewFromNibNamed:bundle:] loaded the \"\(name)\" nib but the view outlet was not set.") }
        return true
    }
    private static var nibs: [ObjectIdentifier: String] = [:]
    public var nibName: String? {
        if let n = nib.name ?? scene?.views { return n }
        guard scene == nil, let known = Self.nibs[ObjectIdentifier(type(of: self))] ?? look() else { return nil }
        return known.isEmpty ? nil : known
    }
    private func look() -> String? {
        let whole = NSStringFromClass(type(of: self)), b = nibBundle ?? .main
        var found = ""
        if let dot = whole.lastIndex(of: ".") {
            let n = String(whole[whole.index(after: dot)...])
            for one in (n.hasSuffix("Controller") ? [String(n.dropLast(10))] : []) + [n] where found.isEmpty && (b.path(forResource: one, ofType: "xib") ?? b.path(forResource: one, ofType: "nib")) != nil { found = one }
        }
        Self.nibs[ObjectIdentifier(type(of: self))] = found
        return found
    }
    public var nibBundle: Bundle? { nib.bundle ?? scene?.file.bundle ?? Bundle(for: type(of: self)) }

    @objc open func performSegue(withIdentifier i: String, sender: Any?) {
        guard let s = scene, s.board != nil, let n = s.file.scenes[s.id]?.segues.first(where: { $0["identifier"] == i }) else { fatalError("Receiver (\(self)) has no segue with identifier '\(i)'") }
        BoardSegue(n, s).go(from: self, sender)
    }
    @objc open func shouldPerformSegue(withIdentifier i: String, sender: Any?) -> Bool { true }
    @objc open func prepare(for segue: UIStoryboardSegue, sender: Any?) {}
    @objc open func allowedChildrenForUnwinding(from w: UIStoryboardUnwindSegueSource) -> [UIViewController] { children.reversed() }
    @objc open func childContaining(_ w: UIStoryboardUnwindSegueSource) -> UIViewController? { children.first { c in sequence(first: w.source) { $0.parent }.contains { $0 === c } } }
    @objc open func canPerformUnwindSegueAction(_ a: Selector, from c: UIViewController, sender: Any?) -> Bool { responds(to: a) }
    @objc open func unwind(for segue: UIStoryboardSegue, towards c: UIViewController) {
        if let n = self as? UINavigationController, n.viewControllers.contains(where: { $0 === c }) { n.popToViewController(c, animated: true) } else if let t = self as? UITabBarController { t.selectedViewController = c }
    }
    /// Everything that is over it goes, and what it is in shows it again.
    fileprivate func lies(over c: UIViewController, _ moves: Bool) {
        let up = Array(sequence(first: self as UIViewController) { $0.parent })
        if let over = up.lazy.compactMap({ $0.presentedViewController }).first(where: { _ in true }), sequence(first: c, next: { $0.parent ?? $0.presentingViewController }).contains(where: { $0 === over }) { up.last!.dismiss(animated: moves) }
        let s = UIStoryboardSegue(identifier: nil, source: c, destination: self)
        for (child, holder) in zip(up, up.dropFirst()) { holder.unwind(for: s, towards: child) }
    }
}
