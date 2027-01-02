@_spi(Modules) import Foundation
import CoreGraphics

@_foreign public nonisolated enum UIModalPresentationStyle: Int, Sendable { case automatic = -2, none, fullScreen, pageSheet, formSheet, currentContext, custom, overFullScreen, overCurrentContext, popover }
@_foreign public nonisolated enum UIStatusBarAnimation: Int, Sendable { case none, fade, slide }
@_foreign public nonisolated enum UIModalTransitionStyle: Int, Sendable { case coverVertical, flipHorizontal, crossDissolve, partialCurl }

@MainActor @preconcurrency open class UIViewController: UIResponder, UITraitEnvironment {
    public init(nibName: String?, bundle: Bundle?) { super.init(); if nibName != nil || bundle != nil { nib = (nibName, bundle) } }
    /// What it was told of a nib, and where it is in a storyboard
    var nib: (name: String?, bundle: Bundle?), scene: BoardSeat?
    /// Nothing is kept of a screen from one time to the next.
    open var restorationIdentifier: String?
    public override convenience init() { self.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { super.init(); coder.nib?.read(self) }
    private var made: UIView?
    var blank: Blank?
    open var view: UIView! {
        get {
            if made == nil { UIView.cradled(traitCollection, inherited) { loadView(); made!.controller = self; viewDidLoad() } }
            return made
        }
        set { made?.controller = nil; made = newValue; newValue?.controller = self }
    }
    open var viewIfLoaded: UIView? { made }
    open var isViewLoaded: Bool { made != nil }
    open func loadView() { if !boards() { made = UIView(frame: UIScreen.main.bounds).follows() } }
    open func loadViewIfNeeded() { _ = view }
    open func viewDidLoad() {}
    /// Whether what it shows is edited
    open var isEditing: Bool { get { isEdited } set { setEditing(newValue, animated: false) } }
    private var isEdited = false
    open func setEditing(_ e: Bool, animated: Bool) { isEdited = e; if let b = edits { says(b) } }
    /// While it is edited it is the system's button that ends that, a tick.
    private func says(_ b: UIBarButtonItem) { (b.kind, b.title, b.style) = isEditing ? (.done, String(system: "Done"), .done) : (nil, String(system: "Edit"), .plain) }
    private var edits: UIBarButtonItem?
    /// The button that says "Edit", and "Done" while it is
    open var editButtonItem: UIBarButtonItem {
        if let edits { return edits }
        let b = UIBarButtonItem()
        says(b)
        b.primaryAction = UIAction(title: b.title ?? "") { [weak self] _ in self.map { $0.setEditing(!$0.isEditing, animated: true) } }
        edits = b
        return b
    }
    open func viewWillAppear(_ animated: Bool) {}
    open func viewIsAppearing(_ animated: Bool) {}
    open func viewDidAppear(_ animated: Bool) {}
    open func viewWillDisappear(_ animated: Bool) {}
    open func viewDidDisappear(_ animated: Bool) {}
    open func viewWillLayoutSubviews() {}
    /// What it shows where there is nothing to show is for the app to say here.
    open func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {}
    /// What it shows is brought up to what there is, before anything is laid out.
    open func updateProperties() {}
    open func setNeedsUpdateProperties() { viewIfLoaded?.setNeedsUpdateProperties() }
    open func updatePropertiesIfNeeded() { viewIfLoaded?.updatePropertiesIfNeeded() }
    open func viewDidLayoutSubviews() {}
    open func viewSafeAreaInsetsDidChange() {}
    /// The window turns, or the view gets another size otherwise. Those that it has hear it from here.
    @objc(viewWillTransitionToSize:withTransitionCoordinator:) open func viewWillTransition(to size: CGSize, with c: any UIViewControllerTransitionCoordinator) { for one in children { one.viewWillTransition(to: size, with: c) }; turnsAsBefore(c) }
    @objc(willTransitionToTraitCollection:withTransitionCoordinator:) open func willTransition(to t: UITraitCollection, with c: any UIViewControllerTransitionCoordinator) { for one in children { one.willTransition(to: t, with: c) } }
    open func updateViewConstraints() { view.updateConstraints() }
    /// What its view keeps free at the sides at least, unless it says that it doesn't want that. A phone that lies keeps what it keeps when it stands.
    open var systemMinimumLayoutMargins: NSDirectionalEdgeInsets { let b = viewIfLoaded?.bounds.size ?? .zero, s = (viewIfLoaded?.window?.bounds ?? UIScreen.main.bounds).size, n: CGFloat = min(b.width, s.width, s.height) >= 414 ? 20 : 16; return NSDirectionalEdgeInsets(top: 0, leading: n, bottom: 0, trailing: n) }
    open var viewRespectsSystemMinimumLayoutMargins = true { didSet { viewIfLoaded?.layoutMarginsDidChange() } }
    open func didReceiveMemoryWarning() {}
    private(set) var seen = false
    var watches: [TraitWatch] = []
    /// Tells its children before it is told itself, but for the first time that it comes, unless it does so then too.
    var tellsFirst: Bool { false }
    var tellsFirstAtOnce: Bool { false }
    private var cameOnce = false
    /// Its view is being put where it is seen: those that it has hear of it from here, and not from their views.
    private var arrives = false
    /// Whether those in it hear from here that they come and go. An app that says no tells them itself.
    open var shouldAutomaticallyForwardAppearanceMethods: Bool { true }
    private var byHand: (() -> Void)?
    open func beginAppearanceTransition(_ comes: Bool, animated: Bool) { if comes, seen { seen = false }; byHand = comes ? coming(animated) : parts(animated) }
    open func endAppearanceTransition() { let end = byHand; byHand = nil; end?() }
    /// Its parent is taking it in, or letting it go, and says so once it is there, or away.
    var moving: Bool?
    /// It comes back to where it was before it was away, and its parent has nothing to say to that.
    var stays = false
    /// `lasts`: how long it takes to get there.
    func appear(_ moves: Bool = false, _ lasts: Double = 0) { let there = coming(moves); if lasts > 0 { Frame.after(lasts, there) } else { Frame.over(later: true, there) } }
    /// Its view is where it is to be seen, and hasn't been laid out there: it is told so in the view's turn.
    private var due: Bool?, comings = 0
    /// Those in it that came after it was told that it comes, and before it is there itself
    var arriving: [() -> Void]?
    func appears() { if let m = due { due = nil; traitCollection.performAsCurrent { viewIsAppearing(m) } } }
    /// Says that it comes, `enters` being what puts its view into the window; and what is to be called once it is there.
    func coming(_ moves: Bool, enters: () -> Void = {}) -> () -> Void {
        guard !seen else { enters(); return {} }
        let again = cameOnce, late = tellsFirst && (again || tellsFirstAtOnce)
        (seen, cameOnce, arriving) = (true, true, [])
        comings += 1
        let now = comings
        _ = view
        var rest: [() -> Void] = []
        func others() { guard shouldAutomaticallyForwardAppearanceMethods else { return }; rest = children.filter { $0.viewIfLoaded?.isDescendant(of: view) == true }.map { $0.coming(moves) } }
        if late { others() }
        inherited.performAsCurrent { viewWillAppear(moves) }
        // Those of one that was there before hear it before their views come into the window: measured.
        if again, !late { others() }
        due = moves
        view.layer.isDue = true
        arrives = true
        enters()
        arrives = false
        if !again, !late { others() }
        // One that is gone again before that never says that it is there.
        return { [weak self] in
            if let self, comings == now { rest += arriving ?? []; arriving = nil }
            if self?.tellsFirst == true { rest.forEach { $0() } }
            if let self, seen, comings == now { appears(); traitCollection.performAsCurrent { self.viewDidAppear(moves) }; moved() }
            if self?.tellsFirst != true { rest.forEach { $0() } }
        }
    }
    /// Its parent lets it go at once.
    func leaves() { willMove(toParent: nil); moving = false; let gone = parts(false); viewIfLoaded?.removeFromSuperview(); gone(); moved() }
    /// It is where its parent wanted it, or away from it.
    func moved() {
        guard let way = moving, !stays else { return }
        moving = nil
        if !way { quits() }
        didMove(toParent: parent)
    }
    /// A child whose view comes into a window later than that of its parent is told at once that it comes, and a turn later that it is there; so is one that goes.
    func moved(in there: Bool) {
        guard let parent, parent.seen, !parent.arrives, !sequence(first: self, next: { $0.parent }).contains(where: \.isCarried), parent.shouldAutomaticallyForwardAppearanceMethods else { return }
        Frame.over(there ? coming(false) : parts(false))
    }
    func disappear() { parts(false)() }
    /// Says that it goes; and what is to be called once it is away, which one that isn't the last of many is told as if it hadn't moved.
    func parts(_ moves: Bool, last: Bool = true) -> () -> Void {
        guard seen else { return {} }
        (seen, due) = (false, nil)
        var rest: [() -> Void] = []
        let own = shouldAutomaticallyForwardAppearanceMethods ? children : []
        if tellsFirst { rest = own.map { $0.parts(moves, last: last) } }
        viewWillDisappear(moves)
        if !tellsFirst { rest = own.map { $0.parts(moves, last: last) } }
        return { [self] in
            if tellsFirst { rest.forEach { $0() } }
            viewDidDisappear(moves && last)
            if moving == false { moved() }
            if !tellsFirst { rest.forEach { $0() } }
        }
    }

    /// Who was presented is followed by who presented it, and not by what it stands on.
    open override var next: UIResponder? { (parent == nil ? from : nil) ?? made?.superview ?? parent ?? covering }
    /// One whose view is out, as another covers the whole screen, goes on with the window of that one.
    private var covering: UIWindow? { sequence(first: over, next: { $0?.over }).lazy.prefix { $0 != nil }.compactMap { $0?.made?.window }.first { _ in true } }
    public private(set) weak var parent: UIViewController?
    open private(set) var children: [UIViewController] = []
    /// Who takes one in while it is seen itself makes it come: that is said once more when it is there.
    open func addChild(_ c: UIViewController) { takesIn(c); if seen { c.moving = true } }
    final func takesIn(_ c: UIViewController) { if c.parent != nil { c.removeFromParent() }; c.willMove(toParent: self); children.append(c); c.parent = self }
    open func removeFromParent() { guard parent != nil else { return }; quits(); didMove(toParent: nil) }
    final func quits() { parent?.children.removeAll { $0 === self }; parent = nil }
    open func willMove(toParent p: UIViewController?) { if p == nil, seen { moving = false } }
    open func didMove(toParent: UIViewController?) {}

    // MARK: One over another

    private enum Passage { case stands, comes, goes }
    private var passage = Passage.stands
    /// What was asked for while it came or went, which has to wait until it has.
    private var then: [() -> Void] = []
    private(set) var over: UIViewController?
    private weak var from: UIViewController?
    private var scrolled: [(edge: NSDirectionalRectEdge, view: () -> UIScrollView?)] = []
    /// What the bars at these edges go with, where it isn't the one that they find.
    open func setContentScrollView(_ s: UIScrollView?, for e: NSDirectionalRectEdge) {
        scrolled = scrolled.compactMap { let left = $0.edge.subtracting(e); return left.isEmpty ? nil : (left, $0.view) } + (s == nil ? [] : [(e, { [weak s] in s })])
        navigationController?.outermost.viewIfLoaded?.setNeedsLayout()
    }
    open func setContentScrollView(_ s: UIScrollView?) { setContentScrollView(s, for: [.top, .bottom]) }
    open func contentScrollView(for e: NSDirectionalRectEdge) -> UIScrollView? { scrolled.first { $0.edge.contains(e) }?.view() }
    open var splitViewController: UISplitViewController? { sequence(first: self as UIViewController) { $0.parent }.dropFirst().lazy.compactMap { $0 as? UISplitViewController }.first { _ in true } }
    /// The nearest one that it is in and that has a way to show another one does it; else it lies over this one.
    @objc(showViewController:sender:) open func show(_ c: UIViewController, sender: Any?) {
        if let p = sequence(first: self as UIViewController, next: { $0.parent }).dropFirst().first(where: { $0 is UINavigationController || $0 is UISplitViewController }) { p.show(c, sender: sender) } else { present(c, animated: true) }
    }
    open func showDetailViewController(_ c: UIViewController, sender: Any?) { if let s = splitViewController { s.showDetailViewController(c, sender: sender) } else { present(c, animated: true) } }
    /// The one that is over this one, or over one that this is in; or what searches in it.
    open var presentedViewController: UIViewController? { over ?? seeks ?? parent?.presentedViewController }
    private var covers: UIViewController? { over ?? parent?.covers }
    weak var seeks: UISearchController?
    open var presentingViewController: UIViewController? { from ?? parent?.presentingViewController }
    open var isBeingPresented: Bool { passage == .comes }
    open var isBeingDismissed: Bool { passage == .goes }
    /// What goes along while this one comes or goes, or one that it is in
    open var transitionCoordinator: (any UIViewControllerTransitionCoordinator)? { going ?? passing ?? passes ?? parent?.transitionCoordinator }
    var going: Coordinator?
    open var isMovingToParent: Bool { moving == true }
    open var isMovingFromParent: Bool { moving == false }
    /// Its view is about to leave the window for good.
    @_spi(Modules) open func isAway() {}
    /// Once nothing is over it any more, or what is there has come: who wants to show something looks again then.
    @_spi(Modules) public func whenFree(_ f: @escaping () -> Void) { if let c = covers { c.then.append(f) } else { f() } }

    @objc(presentViewController:animated:completion:) open func present(_ c: UIViewController, animated: Bool, completion: (() -> Void)? = nil) {
        // It is over all that this one is in, unless it is to stay within one of them.
        let all = sequence(first: self) { $0.parent }, within = c.modalPresentationStyle == .currentContext || c.modalPresentationStyle == .overCurrentContext
        ((within ? all.first { $0.definesPresentationContext } : nil) ?? Array(all).last!).takes(c, by: self, animated, completion)
    }
    private func takes(_ c: UIViewController, by source: UIViewController, _ animated: Bool, _ completion: (() -> Void)?) {
        if let busy = [over, c].compactMap({ $0 }).first(where: { $0.passage == .goes }) { return busy.then.append { self.takes(c, by: source, animated, completion) } }
        if let over { return NSLog("%@", "Attempt to present \(c) on \(self), which is already presenting \(over)") }
        guard c.from == nil else { fatalError("Application tried to present modally a view controller \(c) that is already being presented by \(c.from!)") }
        guard let window = view.window else { return NSLog("%@", "Attempt to present \(c) on \(self), whose view is not in the window hierarchy") }
        c.settlesHow()
        // One that takes its place where there is as little room as on a phone
        if let other = c.adapts(in: traitCollection) { return takes(other, by: source, animated, completion) }
        (over, c.from, c.passage) = (c, self, .comes)
        // Who moves it is asked at once, its view is made at once, and it comes with the next layout.
        let moves = animated && UIView.areAnimationsEnabled && !window.isHidden, own = c.ownWay(over: self, source, moves, in: window)
        c.wanted = source
        if let own { (c.passing, passing) = (own, own) } else { let p = Coordinator(window, lasts: 0, moves, from: self, to: c, style: c.standing); (c.passes, passes) = (p, p) }
        c.tellsHow()
        c.loadViewIfNeeded()
        Frame.first { self.enters(c, own, moves, completion) }
    }
    private func enters(_ c: UIViewController, _ own: Passing?, _ moves: Bool, _ completion: (() -> Void)?) {
        let window = view.window
        c.tellsPopover()
        if let own, let window {
            c.hadFocus = window.first
            return c.enters(own, in: window, over: self) { ok in
                c.passage = .stands
                if !ok { (self.over, c.from, c.ownHow) = (nil, nil, nil) }
                completion?()
                c.passed()
            }
        }
        var swing: Swing?
        // It may ask for the phone to be held another way.
        if c.fills, window?.windowScene != nil { Turning.settle() }
        // What a whole screen hides has the focus no more, and doesn't get it back.
        if c.fills { _ = window?.first?.resignFirstResponder() } else { c.hadFocus = window?.first }
        // What fills the screen leaves nothing to be seen of this one.
        let left = c.fills ? parts(moves) : {}
        let there = c.coming(moves) {
            c.adaptsAgain()
            guard let window else { return }
            if let way = c.stageWay { _ = c.view; if way == .popover { c.popoverPresentationController?.repositions() }; let s = Stage(c, way, in: window); s.place(); window.addSubview(s); if moves { s.comes(); swing = way == .question ? .question : .sheet } }
            else {
                c.view.frame = window.bounds
                c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                window.addSubview(c.view)
                if moves { swing = c.coverSwing; c.cover(swing!, goes: false) }
            }
        }
        // Who is let go by all on the way isn't kept for the rest of it.
        let done = { [weak self, weak c] in
            if let c, c.fills { self?.stepsOut() }
            there(); left()
            c?.passage = .stands
            let pass = c?.passes
            if self?.passes === pass { self?.passes = nil }
            c?.passes = nil
            completion?()
            pass?.ends()
            c?.passed()
        }
        c.passes?.goesAlong(with: swing)
        if let swing { swing.after(in: window, done) } else { Frame.over(later: true, done) }
    }
    /// What a whole screen hides is out of the window until that goes: measured.
    private var ground: (view: UIView, size: CGSize)?
    func stepsOut(into room: UIView? = nil) {
        guard let v = viewIfLoaded, let s = v.superview else { return }
        if ground == nil { ground = (s, s.bounds.size) }
        isCarried = true
        if let room { room.addSubview(v) } else { v.removeFromSuperview() }
        isCarried = false
    }
    /// Its view is taken elsewhere, which says nothing of whether it is there.
    var isCarried = false
    func stepsIn() {
        guard let g = ground, let v = viewIfLoaded else { return }
        ground = nil
        // The phone may have been turned meanwhile.
        if g.view.bounds.size != g.size { v.frame = CGRect(x: v.frame.minX, y: v.frame.minY, width: v.frame.width + g.view.bounds.width - g.size.width, height: v.frame.height + g.view.bounds.height - g.size.height) }
        isCarried = true
        if v.superview !== g.view { g.view.insertSubview(v, at: 0) }
        isCarried = false
    }
    /// It stands over a whole screen that is still there below: a snapshot has nothing of that one.
    var hidesAll: Bool { from != nil && stageWay == nil && passage != .goes }
    var fills: Bool { standing == .fullScreen || standing == .currentContext }
    private func passed() { let all = then; then = []; all.forEach { $0() } }

    @objc(dismissViewControllerAnimated:completion:) open func dismiss(animated: Bool, completion: (() -> Void)? = nil) {
        if covers == nil, let s = seeks ?? sequence(first: self as UIViewController, next: { $0.parent }).lazy.compactMap({ $0 as? UISearchController }).first(where: { _ in true }), s.isActive { return s.ends(atOnce: !animated, completion) }
        // What is over it, or else itself.
        guard let c = covers ?? presentingViewController?.over, let from = c.from else { completion?(); return }
        from.sends(c, animated, completion)
    }
    /// A finger begins to take it away. Its screens are told at once; and that they are there again, if it lets them be: measured.
    final func isTaken(_ t: Taking) -> Bool {
        guard let from, from.over === self, over == nil, passage == .stands, let w = viewIfLoaded?.window else { return false }
        passage = .goes
        let p = Coordinator(w, lasts: 0.506, from: self, to: from, taking: t, style: standing)
        (passes, from.passes) = (p, p)
        t.told = parts(true)
        Frame.over { p.goesAlong(with: t) }
        return true
    }
    /// The finger has let go of it, and it goes on by itself.
    final func goesOn(_ t: Taking, _ speed: CGFloat, _ completion: @escaping () -> Void) {
        guard let from else { return }
        t.goes = true
        passes?.letsGo(speed)
        givesFocusBack(from: [self])
        from.leave([self], nil, true, by: t) { t.ends(); completion() }
    }
    final func staysAfterAll(_ t: Taking, _ speed: CGFloat) { t.goes = false; passes?.letsGo(speed) }
    /// It stands again where it stood.
    final func standsAgain(_ t: Taking) {
        t.ends()
        passage = .comes
        coming(true)()
        passage = .stands
        let pass = passes
        passes = nil
        from?.passes = nil
        pass?.ends()
        passed()
    }
    /// It goes, and all that is over it.
    private func sends(_ c: UIViewController, _ animated: Bool, _ completion: (() -> Void)?) {
        guard over === c else { completion?(); return }
        let all = Array(sequence(first: c) { $0.over })
        if let busy = all.first(where: { $0.passage != .stands }) { return busy.then.append { self.sends(c, animated, completion) } }
        all.forEach { $0.passage = .goes }
        c.givesFocusBack(from: all)
        let window = all.last!.viewIfLoaded?.window, moves = animated && UIView.areAnimationsEnabled && window?.isHidden == false
        let own = all.count == 1 && window != nil ? c.ownWay(back: self, moves, in: window!) : nil
        if let own { (c.passing, passing) = (own, own) } else if let window { let p = Coordinator(window, lasts: 0, moves, from: c, to: self, style: c.standing); (c.passes, passes) = (p, p) }
        Frame.first { self.leave(all, own, moves, completion) }
    }
    private func leave(_ all: [UIViewController], _ own: Passing?, _ moves: Bool, by hand: Taking? = nil, _ completion: (() -> Void)?) {
        if let own, let c = all.first {
            return c.leaves(own, over: self) { ok in
                c.passage = .stands
                if ok { c.isAway(); (c.from, c.over, c.ownHow, self.over) = (nil, nil, nil, nil) }
                completion?()
                c.passed()
            }
        }
        let away = hand.map { [$0.told] } ?? all.reversed().map { $0.parts(moves, last: $0 === all.last) }, window = (ground?.view ?? view).window, back = all[0].fills && window != nil ? coming(moves) { stepsIn() } : {}
        var left = all.count
        func gone() {
            left -= 1
            guard left == 0 else { return }
            away.dropLast().forEach { $0() }
            back()
            away.last!()
            over = nil
            for c in all { (c.passage, c.from, c.over) = (.stands, nil, nil) }
            if all[0].fills, window?.windowScene != nil { Turning.settle() }
            let pass = passes
            (passes, all[0].passes) = (nil, nil)
            completion?()
            pass?.ends()
            all.forEach { $0.passed() }
        }
        passes?.goesAlong(with: moves ? all.last!.stageWay == .question ? .question : .sheet : nil)
        for c in all.reversed() {
            let out = { c.isAway(); c.viewIfLoaded?.layer.away = false; c.ownHow?.room?.removeFromSuperview(); c.ownHow = nil; c.viewIfLoaded?.removeFromSuperview(); gone() }
            if let stage = c.stage, moves { stage.leaves(now: false, out) } else if moves, c.isViewLoaded { let s = c.coverSwing; c.cover(s, goes: true); s.after(in: window, out) } else { Frame.over(later: true) { if let stage = c.stage { stage.leaves(now: true, out) } else { out() } } }
        }
    }
    /// Who had the focus before it was presented, or had it in its view when that went from a stack: it gets it again after this.
    private weak var hadFocus: UIResponder?
    func givesFocusBack(from all: [UIViewController] = []) {
        if let one = hadFocus { hadFocus = nil; _ = one.becomeFirstResponder() }
        else if let f = viewIfLoaded?.window?.first as? UIView, all.contains(where: { $0.viewIfLoaded.map(f.isDescendant(of:)) == true }) { _ = f.resignFirstResponder() }
    }
    func leavesItsPlace() {
        guard let v = viewIfLoaded else { return }
        if let f = v.window?.first as? UIView, f.isDescendant(of: v) { hadFocus = f }
        v.removeFromSuperview()
    }
    /// One that fills the screen comes from below, or as it says it does.
    private func cover(_ s: Swing, goes: Bool) {
        let l = view.layer
        switch change {
        case .crossDissolve: s.move(l, "opacity", goes ? 1 : 0, goes ? 0 : 1)
        case .coverVertical: let far = CGPoint(x: 0, y: l.bounds.height); s.move(l, "position", goes ? CGPoint.zero : far, goes ? far : CGPoint.zero, adds: true)
        // What goes is the picture of it only.
        case .flipHorizontal: if let room = view.superview { s.turns(room.layer, back: goes); if goes { l.away = true } }
        default: unready("a screen that comes as a page that curls")
        }
    }
    private var coverSwing: Swing { change == .flipHorizontal ? .turn : .sheet }
    /// Whether it is on a plate of glass, that its own ground would hide.
    @_spi(Modules) open func stands(onGlass: Bool, over ground: Bool) {}
    /// What a sheet has under this controller's view, in the place of the system's ground.
    @_spi(Modules) public var sheetGround: UIView? { get { stage?.lining } set { stage?.lining = newValue } }
    @_spi(Modules) public var isSheetGroundOver: Bool { get { stage?.isLiningOver == true } set { stage?.isLiningOver = newValue } }
    /// Who presents it hears of another size, or else who it is in.
    open var preferredContentSize = CGSize.zero { didSet {
        guard preferredContentSize != oldValue else { return }
        if from != nil { (ownHow ?? presentationController)?.preferredContentSizeDidChange(forChildContentContainer: self); stage?.setNeedsLayout() } else { parent?.preferredContentSizeDidChange(forChildContentContainer: self) }
    } }
    /// Shown over whatever is seen in a window.
    @_spi(Modules) public final func opens(in w: UIWindow?) {
        var from = w?.rootViewController
        while let next = from?.presentedViewController { from = next }
        from?.present(self, animated: true)
    }
    /// A finger took its sheet away.
    func leftByHand() {}
    final var zoomHand: ZoomHand?
    /// How it comes, if the older word for that says too little
    open var preferredTransition: Transition?
    /// Who asked for it, which needn't be the one that it lies over
    weak var wanted: UIViewController?
    /// As it was told; `automatic` is said to be a form sheet.
    var toldStyle = UIModalPresentationStyle.automatic
    open var modalPresentationStyle: UIModalPresentationStyle { get { toldStyle == .automatic ? .formSheet : toldStyle } set { toldStyle = newValue } }
    private var isPlace: Bool?
    /// Those that have screens in them are a place for others unless they are told otherwise.
    open var definesPresentationContext: Bool { get { isPlace ?? (self is UINavigationController || self is UITabBarController) } set { isPlace = newValue } }
    /// Whether what scrolls in it keeps clear of bars even if it has no need to scroll
    open var automaticallyAdjustsScrollViewInsets = true { didSet { if automaticallyAdjustsScrollViewInsets != oldValue { viewIfLoaded?.setNeedsLayout() } } }
    open var modalTransitionStyle = UIModalTransitionStyle.coverVertical, isModalInPresentation = false, transitioningDelegate: (any UIViewControllerTransitioningDelegate)?
    /// What becomes of its style where there is as little room as on a phone, once it is presented
    var adapted: UIModalPresentationStyle?
    /// It comes in the place of another, and nobody is asked again.
    final var isStandIn = false
    /// Made when it is first asked for, by what the style is then, and the same one from then on: as on a phone, a style that is told later doesn't change it.
    open var presentationController: UIPresentationController? {
        if let ownHow { return ownHow }
        if let how { return how }
        let style = modalPresentationStyle
        how = switch style {
        case .popover: UIPopoverPresentationController(presentedViewController: self, presenting: nil)
        // A sheet's own is the one that `sheetPresentationController` gives: whoever hears of the one hears of the other.
        case .automatic, .pageSheet, .formSheet: sheet
        case .none: nil
        case .custom where !(self is UIAlertController || self is UISearchController): nil
        default: UIPresentationController(presentedViewController: self, presenting: nil)
        }
        how?.told = style
        return how
    }
    private var how: UIPresentationController?
    /// One that was asked for before it was told how it comes is of no use once it does.
    func settlesHow() { if let told = how?.told, told != modalPresentationStyle { how = nil } }
    /// That of the nearest of its parents which is presented
    private var nearestHow: UIPresentationController? { (sequence(first: self) { $0.parent }.first { $0.from != nil } ?? self).presentationController }
    /// As the app itself presents it
    var ownHow: UIPresentationController?
    /// What goes on while one takes the place of another
    var passing: Passing?
    /// The same where the system itself moves them
    private var passes: Coordinator?
    func presented(as t: UITraitCollection?) { imposed = t }
    func presented(by t: TraitChanges?) { around = t; traitsTurn() }
    open var popoverPresentationController: UIPopoverPresentationController? { nearestHow as? UIPopoverPresentationController }
    /// A popover has none to show: what it is where there is little room, its own controller tells.
    open var sheetPresentationController: UISheetPresentationController? { nearestHow as? UISheetPresentationController }
    final lazy var sheet: UISheetPresentationController = UISheetPresentationController(presentedViewController: self, presenting: nil)
    open var title: String? { didSet { navigationItem.said = nil; navigationController?.outermost.navigationBar.changed(); tabItem?.title = title } }
    private var tabItem: UITabBarItem?
    /// What its tab says. One that has nothing of its own says what the first of its screens does.
    open var tabBarItem: UITabBarItem! {
        get { if let tabItem { return tabItem }; if let c = (self as? UINavigationController)?.viewControllers.first { return c.tabBarItem }; let i = UITabBarItem(title: title, image: nil, tag: 0); tabItem = i; return i }
        set { guard tabItem !== newValue else { return }; tabItem = newValue; tabBarController?.again() }
    }
    open var hidesBottomBarWhenPushed = false
    /// It said so as it was pushed: what it says later changes nothing, measured.
    final var wantsNoBar = false
    /// It is on its way out, and hears no more of what is clear in the room that it leaves.
    final var isLeaving = false
    open func setToolbarItems(_ all: [UIBarButtonItem]?, animated: Bool) { toolbarItems = all }
    open internal(set) lazy var navigationItem: UINavigationItem = { let i = UINavigationItem(); i.owner = self; return i }()
    open var toolbarItems: [UIBarButtonItem]? { didSet { navigationController?.viewIfLoaded?.setNeedsLayout() } }
    /// The stack of SwiftUI's that it is in
    @_spi(Modules) public final weak var stack: UINavigationController?
    open var navigationController: UINavigationController? { sequence(first: self) { $0.parent }.lazy.compactMap { $0 as? UINavigationController ?? $0.stack }.first(where: { _ in true }) }
    static var someWantMore = false
    /// How far its view goes where bars are, and whether that goes for bars that nobody sees through too
    open var edgesForExtendedLayout = UIRectEdge.all { didSet { if edgesForExtendedLayout != oldValue { edgesChanged() } } }
    open var extendedLayoutIncludesOpaqueBars = false { didSet { if extendedLayoutIncludesOpaqueBars != oldValue { edgesChanged() } } }
    open var additionalSafeAreaInsets = UIEdgeInsets.zero { didSet { if additionalSafeAreaInsets != oldValue { Self.someWantMore = true; viewIfLoaded?.clearChanged(); viewSafeAreaInsetsDidChange() } } }

    open var activePresentationController: UIPresentationController? { presentingViewController == nil ? nil : presentationController }
    open var restorationClass: (any UIViewControllerRestoration.Type)?
    open func encodeRestorableState(with c: NSCoder) {}
    open func decodeRestorableState(with c: NSCoder) {}
    open func applicationFinishedRestoringState() {}
    open var restoresFocusAfterTransition = true, providesPresentationContextTransitionStyle = false, focusGroupIdentifier: String?, interactionActivityTrackingBaseName: String?
    /// The nearest one around it that does this, or itself
    open func targetViewController(forAction a: Selector, sender: Any?) -> UIViewController? { sequence(first: self as UIViewController) { $0.parent }.first { $0.canPerformAction(a, withSender: sender) } }
    open var disablesAutomaticKeyboardDismissal: Bool { toldStyle == .formSheet }
    private(set) var ownCommands: [UIKeyCommand] = []
    open func addKeyCommand(_ k: UIKeyCommand) { ownCommands.append(k) }
    open func removeKeyCommand(_ k: UIKeyCommand) { ownCommands.removeAll { $0 === k } }

    open var interfaceOrientation: UIInterfaceOrientation { Turning.from ?? viewIfLoaded?.window?.windowScene?.interfaceOrientation ?? .portrait }
    open var prefersInterfaceOrientationLocked: Bool { false }
    open var childViewControllerForInterfaceOrientationLock: UIViewController? { nil }
    open func setNeedsUpdateOfPrefersInterfaceOrientationLocked() { if seen { Turning.asksWhetherItStays() } }
    open var supportedInterfaceOrientations: UIInterfaceOrientationMask { .allButUpsideDown }
    open var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation { .portrait }
    open var shouldAutorotate: Bool { true }
    open func setNeedsUpdateOfSupportedInterfaceOrientations() { if seen { Turning.settle() } }
    public class func attemptRotationToDeviceOrientation() { Turning.settle() }
    open var prefersStatusBarHidden: Bool { false }
    open var preferredStatusBarStyle: UIStatusBarStyle { .default }
    /// It is asked for with each frame, and this asks for one.
    open func setNeedsStatusBarAppearanceUpdate() { Frame.ask() }
    open var preferredStatusBarUpdateAnimation: UIStatusBarAnimation { .fade }
    // A phone has no pointer.
    open var prefersPointerLocked: Bool { false }
    open var childViewControllerForPointerLock: UIViewController? { nil }
    open func setNeedsUpdateOfPrefersPointerLocked() {}
    open var childForScreenEdgesDeferringSystemGestures: UIViewController? { nil }
    open var childForStatusBarStyle: UIViewController? { nil }
    open var childForStatusBarHidden: UIViewController? { nil }
    open var modalPresentationCapturesStatusBarAppearance: Bool { get { captures } set { captures = newValue } }
    private var captures = false
    open var prefersHomeIndicatorAutoHidden: Bool { false }
    open var childForHomeIndicatorAutoHidden: UIViewController? { nil }
    open func setNeedsUpdateOfHomeIndicatorAutoHidden() { Frame.ask() }
    open var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { [] }
    open func setNeedsUpdateOfScreenEdgesDeferringSystemGestures() {}

    open var overrideUserInterfaceStyle = UIUserInterfaceStyle.unspecified { didSet { if oldValue != overrideUserInterfaceStyle { traitsTurn() } } }
    /// What the one that presents it says of it
    private var around: TraitChanges?
    /// What its parent says of it
    private var imposed: UITraitCollection? { didSet { traitsTurn() } }
    open func setOverrideTraitCollection(_ t: UITraitCollection?, forChild c: UIViewController) { c.imposed = t }
    open func overrideTraitCollection(forChild c: UIViewController) -> UITraitCollection? { c.imposed }
    final var givenTraits: UITraitCollection? {
        guard overrideUserInterfaceStyle != .unspecified || imposed != nil || around?.all.isEmpty == false || overrides?.all.isEmpty == false else { return nil }
        let of = made?.outer ?? UIScreen.main.traitCollection
        if let mixed, mixed.of === of { return mixed.to }
        let to = (imposed.map { UITraitCollection(traitsFrom: [of, $0]) } ?? of).modifyingTraits { t in
            for one in around?.all.values ?? [:].values { one(&t) }
            for one in overrides?.all.values ?? [:].values { one(&t) }
            if overrideUserInterfaceStyle != .unspecified { t.userInterfaceStyle = overrideUserInterfaceStyle }
        }
        mixed = (of, to)
        return to
    }
    /// What that gives, for as long as what is around its view is the same
    private var mixed: (of: UITraitCollection, to: UITraitCollection)?
    private var overrides: TraitChanges?
    open var traitOverrides: any UITraitOverrides {
        get { overrides ?? { let o = TraitChanges { [weak self] in self?.traitsTurn() }; overrides = o; return o }() }
        set { overrides = newValue as? TraitChanges }
    }
    /// Its own, and then those of the place that its view is in. What its parent is like counts for it from where that is: measured.
    open var traitCollection: UITraitCollection { givenTraits ?? made?.outer ?? UIScreen.main.traitCollection }
    /// What is current while its view is made and told that it comes
    private var inherited: UITraitCollection { givenTraits ?? made?.superview?.traitCollection ?? parent?.inherited ?? traitCollection }
    /// It hears at once that something else was said of it, and its view before the next layout: measured.
    private func traitsTurn() { mixed = nil; traitsTurned(first: false); made?.traitsTurn() }
    private var lastTraits: UITraitCollection?
    func traitsTurned(first: Bool) {
        let was = lastTraits ?? UIScreen.main.traitCollection, now = traitCollection
        guard first || !was.isEqual(now) else { return }
        lastTraits = now
        now.performAsCurrent {
            for one in watches where one.traits.contains(where: { now.says($0, otherThan: was) }) { one.told(self, was) }
            traitCollectionDidChange(was)
        }
        (ownHow ?? how)?.hears()
    }
    open func traitCollectionDidChange(_ previous: UITraitCollection?) {}
}
@MainActor @preconcurrency open class UINavigationItem: NSObject {
    @_foreign public nonisolated enum LargeTitleDisplayMode: Int, Sendable { case automatic, always, never, inline }
    weak var owner: UIViewController?
    func changed() { owner?.navigationController?.outermost.navigationBar.changed() }
    /// Where the field of a search is: at the bottom of the screen with the buttons there, or under the title.
    @_foreign public nonisolated enum SearchBarPlacement: Int, Sendable { case automatic, integrated, stacked, integratedCentered, integratedButton; public static let inline = Self.integrated }
    open var searchController: UISearchController? { didSet { guard searchController !== oldValue else { return }; oldValue?.item = nil; oldValue?.searchBar.place = .own; searchController?.item = self; changed() } }
    open var hidesSearchBarWhenScrolling = true { didSet { changed() } }
    /// Once the screen was seen it stays where it is.
    open var preferredSearchBarPlacement = SearchBarPlacement.automatic { didSet { if preferredSearchBarPlacement == .integratedButton { unready("a search that is only a button until somebody searches: preferredSearchBarPlacement = .integratedButton") as Void } } }
    private var placed: SearchBarPlacement?
    func places(_ on: Bool) { placed = on ? placed ?? preferredSearchBarPlacement : nil }
    open var searchBarPlacement: SearchBarPlacement { searchController == nil || isStacked && !isSqueezed ? .stacked : .integrated }
    open var searchBarPlacementAllowsToolbarIntegration = true { didSet { changed() } }
    open var searchBarPlacementAllowsExternalIntegration = false { didSet { if searchBarPlacementAllowsExternalIntegration { unready("the field of a search in somebody else's bar") as Void } } }
    /// Where the field is to be among the buttons at the bottom
    open private(set) lazy var searchBarPlacementBarButtonItem: UIBarButtonItem = { let i = UIBarButtonItem(); i.isSeat = true; return i }()
    /// Tabs at the bottom leave it no room there.
    var isStacked: Bool {
        guard searchController != nil, !isSqueezed else { return false }
        if (placed ?? preferredSearchBarPlacement) == .stacked || !searchBarPlacementAllowsToolbarIntegration { return true }
        guard let c = owner, let n = c.navigationController else { return false }
        return n.tabBarController.map { $0.sought !== searchController } ?? false
    }
    /// Buttons at the bottom that don't say where the field goes leave it no room at all.
    var isSqueezed: Bool {
        guard (placed ?? preferredSearchBarPlacement) != .stacked, searchBarPlacementAllowsToolbarIntegration, let c = owner, let n = c.navigationController, n.tabBarController == nil, !n.isToolbarHidden, let all = c.toolbarItems, !all.isEmpty else { return false }
        return !all.contains { $0.isSeat }
    }
    /// That of its screen, unless it has one of its own
    /// How much of the bar was folded away when it was last seen
    var folded: CGFloat?
    open var title: String? { get { said ?? owner?.title } set { said = newValue; changed() } }
    fileprivate var said: String?
    open var titleView: UIView? { didSet { changed() } }
    /// What the button says that leads back to it
    open var backButtonTitle: String?
    open var leftBarButtonItems: [UIBarButtonItem]? { didSet { changed() } }
    open var rightBarButtonItems: [UIBarButtonItem]? { didSet { changed() } }
    open var hidesBackButton = false { didSet { changed() } }
    open var largeTitleDisplayMode = LargeTitleDisplayMode.automatic { didSet { if largeTitleDisplayMode == .inline { unready("a large title beside the buttons of its bar: LargeTitleDisplayMode.inline") as Void }; changed() } }
    var more: More?
    open var prompt: String? { didSet { if prompt != oldValue { changed() } } }
    open var backBarButtonItem: UIBarButtonItem?, leftItemsSupplementBackButton = false
    open var leftBarButtonItem: UIBarButtonItem? { get { leftBarButtonItems?.first } set { leftBarButtonItems = newValue.map { [$0] } } }
    open var rightBarButtonItem: UIBarButtonItem? { get { rightBarButtonItems?.first } set { rightBarButtonItems = newValue.map { [$0] } } }
    public override init() { super.init() }
    public init(title: String) { super.init(); self.title = title }
    public required init?(coder: NSCoder) { super.init(); coder.nib?.read(self) }
    open func setLeftBarButton(_ i: UIBarButtonItem?, animated: Bool) { leftBarButtonItem = i }
    open func setRightBarButton(_ i: UIBarButtonItem?, animated: Bool) { rightBarButtonItem = i }
    open func setLeftBarButtonItems(_ i: [UIBarButtonItem]?, animated: Bool) { leftBarButtonItems = i }
    open func setRightBarButtonItems(_ i: [UIBarButtonItem]?, animated: Bool) { rightBarButtonItems = i }
}
@MainActor @preconcurrency open class UIBarButtonItem: UIBarItem {
    @_foreign("UIBarButtonSystemItem") public nonisolated enum SystemItem: Int, Sendable { case done, cancel, edit, save, add, flexibleSpace, fixedSpace, compose, reply, action, organize, bookmarks, search, refresh, stop, camera, trash, play, pause, rewind, fastForward, undo, redo, pageCurl, close, writingTools }
    @_foreign public nonisolated enum Style: Int, Sendable { case plain, prominent = 2; public static let done = Self.prominent }
    open var isHidden = false { didSet { changed() } }
    open var tintColor: UIColor? { didSet { changed() } }
    open var style = Style.plain { didSet { if style != oldValue { changed() } } }
    open var customView: UIView? { didSet { changed() } }
    open var target: AnyObject?, action: Selector?, menu: UIMenu?
    open var primaryAction: UIAction? { didSet { if let a = primaryAction { if title == nil { title = a.title }; if image == nil { image = a.image } } } }
    open var width: CGFloat = 0 { didSet { if width != oldValue { changed() } } }
    var more: More?, stands: UIMenuElement?, moving: SymbolMoving?
    /// What the system calls it, and whether it is only a space.
    fileprivate(set) var kind: SystemItem?
    /// It only says where a search field goes.
    var isSeat = false
    public override init() { kind = nil; super.init() }
    public required init?(coder: NSCoder) { kind = coder.nib?.barButton; super.init(); coder.nib?.read(self) }
    public init(title: String?, style: Style = .plain, target: Any?, action: Selector?) { kind = nil; super.init(); (self.title, self.style, self.target, self.action) = (title, style, target as AnyObject?, action) }
    public init(title: String? = nil, image: UIImage? = nil, primaryAction: UIAction? = nil, menu: UIMenu? = nil) { kind = nil; super.init(); (self.title, self.image, self.primaryAction, self.menu) = (title ?? primaryAction?.title, image ?? primaryAction?.image, primaryAction, menu) }
    public init(image: UIImage?, style: Style = .plain, target: Any?, action: Selector?) { kind = nil; super.init(); (self.image, self.style, self.target, self.action) = (image, style, target as AnyObject?, action) }
    public init(customView v: UIView) { kind = nil; super.init(); customView = v }
    public init(barButtonSystemItem k: SystemItem, target: Any? = nil, action: Selector? = nil) { kind = k; super.init(); if k == .writingTools { unready("the button of Writing Tools") }; if k == .done || k == .save { style = .done }; (self.target, self.action) = (target as AnyObject?, action) }
    public init(systemItem k: SystemItem, primaryAction: UIAction? = nil, menu: UIMenu? = nil) { kind = k; super.init(); if k == .done || k == .save { style = .done }; (self.primaryAction, self.menu) = (primaryAction, menu) }
    public class func flexibleSpace() -> UIBarButtonItem { UIBarButtonItem(barButtonSystemItem: .flexibleSpace) }
    public class func fixedSpace(_ w: CGFloat) -> UIBarButtonItem { let i = UIBarButtonItem(barButtonSystemItem: .fixedSpace); i.width = w; return i }
}
@MainActor @preconcurrency public protocol UIAdaptivePresentationControllerDelegate: NSObjectProtocol {
    func presentationControllerDidDismiss(_ c: UIPresentationController)
    func presentationControllerWillDismiss(_ c: UIPresentationController)
    func presentationControllerShouldDismiss(_ c: UIPresentationController) -> Bool
    func presentationControllerDidAttemptToDismiss(_ c: UIPresentationController)
    func adaptivePresentationStyle(for c: UIPresentationController) -> UIModalPresentationStyle
    func adaptivePresentationStyle(for c: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle
    func presentationController(_ c: UIPresentationController, prepare adaptive: UIPresentationController)
    func presentationController(_ c: UIPresentationController, viewControllerForAdaptivePresentationStyle style: UIModalPresentationStyle) -> UIViewController?
    func presentationController(_ c: UIPresentationController, willPresentWithAdaptiveStyle style: UIModalPresentationStyle, transitionCoordinator t: (any UIViewControllerTransitionCoordinator)?)
}
extension UIAdaptivePresentationControllerDelegate {
    public func presentationControllerDidDismiss(_ c: UIPresentationController) {}
    public func presentationControllerWillDismiss(_ c: UIPresentationController) {}
    public func presentationControllerShouldDismiss(_ c: UIPresentationController) -> Bool { true }
    public func presentationControllerDidAttemptToDismiss(_ c: UIPresentationController) {}
    public func adaptivePresentationStyle(for c: UIPresentationController) -> UIModalPresentationStyle { .automatic }
    public func adaptivePresentationStyle(for c: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle { adaptivePresentationStyle(for: c) }
    public func presentationController(_ c: UIPresentationController, prepare adaptive: UIPresentationController) {}
    public func presentationController(_ c: UIPresentationController, viewControllerForAdaptivePresentationStyle style: UIModalPresentationStyle) -> UIViewController? { nil }
    public func presentationController(_ c: UIPresentationController, willPresentWithAdaptiveStyle style: UIModalPresentationStyle, transitionCoordinator t: (any UIViewControllerTransitionCoordinator)?) {}
}
@MainActor @preconcurrency public protocol UIPopoverPresentationControllerDelegate: UIAdaptivePresentationControllerDelegate {
    func prepareForPopoverPresentation(_ p: UIPopoverPresentationController)
    func popoverPresentationController(_ p: UIPopoverPresentationController, willRepositionPopoverTo r: UnsafeMutablePointer<CGRect>, in v: AutoreleasingUnsafeMutablePointer<UIView>)
    /// What came before the questions that all presentations ask.
    func popoverPresentationControllerShouldDismissPopover(_ p: UIPopoverPresentationController) -> Bool
    func popoverPresentationControllerDidDismissPopover(_ p: UIPopoverPresentationController)
}
extension UIPopoverPresentationControllerDelegate {
    public func prepareForPopoverPresentation(_ p: UIPopoverPresentationController) {}
    public func popoverPresentationController(_ p: UIPopoverPresentationController, willRepositionPopoverTo r: UnsafeMutablePointer<CGRect>, in v: AutoreleasingUnsafeMutablePointer<UIView>) {}
    public func popoverPresentationControllerShouldDismissPopover(_ p: UIPopoverPresentationController) -> Bool { true }
    public func popoverPresentationControllerDidDismissPopover(_ p: UIPopoverPresentationController) {}
}
@_foreign public nonisolated struct UIPopoverArrowDirection: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let up = Self(rawValue: 1), down = Self(rawValue: 2), left = Self(rawValue: 4), right = Self(rawValue: 8), any: Self = [.up, .down, .left, .right] }
@MainActor @preconcurrency open class UIPopoverPresentationController: UIPresentationController {
    @_nonoverride open weak var delegate: (any UIPopoverPresentationControllerDelegate)? { get { super.delegate as? any UIPopoverPresentationControllerDelegate } set { super.delegate = newValue } }
    /// Where what it comes from is now, if that is known better than the rectangle it was given
    @_spi(Modules) public var follows: (() -> CGRect)?
    open var sourceView: UIView?, sourceRect = CGRect.null, permittedArrowDirections = UIPopoverArrowDirection.any, barButtonItem: UIBarButtonItem?
    /// Where its arrow points to, once it stands
    open internal(set) var arrowDirection = UIPopoverArrowDirection(rawValue: .max)
    /// Views that hear of fingers although it is over them
    open var passthroughViews: [UIView]?
    /// Nowhere, where it is a sheet
    open override var containerView: UIView? { let c = presentedViewController; return !(c is UIAlertController) && c.stageWay == .sheet ? nil : super.containerView }
    /// It stays 10 points off the edges by itself, without saying so.
    open var popoverLayoutMargins = UIEdgeInsets.zero, canOverlapSourceViewRect = false
    open override var adaptivePresentationStyle: UIModalPresentationStyle { .formSheet }
    /// Where it is about to hang, which who hears of it may change
    func repositions() {
        guard let d = delegate as? any UIPopoverPresentationControllerDelegate, var v = sourceView else { return }
        let was = v, from = sourceRect.isNull ? v.bounds : sourceRect
        var r = from
        d.popoverPresentationController(self, willRepositionPopoverTo: &r, in: &v)
        if r != from { sourceRect = r }
        if v !== was { sourceView = v }
    }
    open var backgroundColor: UIColor? { didSet { containerView?.setNeedsDisplay() } }
    /// The sheet that it is where there is too little room for an arrow.
    open var adaptiveSheetPresentationController: UISheetPresentationController { presentedViewController.sheet }
    open var popoverBackgroundViewClass: (any UIPopoverBackgroundViewMethods.Type)? { didSet { if popoverBackgroundViewClass != nil { unready("a popover's ground of the app's own") } } }
    open var sourceItem: (any UIPopoverPresentationControllerSourceItem)? { didSet { if let v = sourceItem as? UIView { sourceView = v } else if let b = sourceItem as? UIBarButtonItem { barButtonItem = b } } }
}
@MainActor @preconcurrency public protocol UIPopoverPresentationControllerSourceItem: NSObjectProtocol { func frame(in v: UIView) -> CGRect? }
extension UIView: UIPopoverPresentationControllerSourceItem { public func frame(in v: UIView) -> CGRect? { window == nil ? nil : convert(bounds, to: v) } }
extension UIBarButtonItem: UIPopoverPresentationControllerSourceItem { public func frame(in v: UIView) -> CGRect? { stand?.frame(in: v) } }
@MainActor @preconcurrency public protocol UISheetPresentationControllerDelegate: UIAdaptivePresentationControllerDelegate {
    func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ c: UISheetPresentationController)
}
extension UISheetPresentationControllerDelegate { public func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ c: UISheetPresentationController) {} }
/// What a height of a sheet may go by: the most that there is, and what the place that it comes up in is like
@MainActor @preconcurrency public protocol UISheetPresentationControllerDetentResolutionContext: NSObjectProtocol { var containerTraitCollection: UITraitCollection { get }; var maximumDetentValue: CGFloat { get } }
@MainActor @preconcurrency open class UISheetPresentationController: UIPresentationController {
    @_nonoverride open weak var delegate: (any UISheetPresentationControllerDelegate)? { get { super.delegate as? any UISheetPresentationControllerDelegate } set { super.delegate = newValue } }
    /// Told of the height that a finger left it at.
    @_spi(Modules) public var chose: ((Detent.Identifier) -> Void)?
    private final class Most: NSObject, UISheetPresentationControllerDetentResolutionContext { let maximumDetentValue: CGFloat, containerTraitCollection: UITraitCollection; init(_ m: CGFloat, _ t: UITraitCollection) { (maximumDetentValue, containerTraitCollection) = (m, t) } }
    /// How high it stands: a part of the screen, or what the app says.
    @MainActor public final class Detent: NSObject {
        @_foreign public nonisolated struct Identifier: NamedText, Hashable, Sendable { public let rawValue: String; public init(_ r: String) { rawValue = r }; public init(rawValue r: String) { rawValue = r }; public static let medium = Self("com.apple.UIKit.medium"), large = Self("com.apple.UIKit.large") }
        public let identifier: Identifier
        /// What is behind it at this height
        public var backgroundEffect: UIVisualEffect?
        private let own: (any UISheetPresentationControllerDetentResolutionContext) -> CGFloat?
        private init(_ i: Identifier, _ f: @escaping (any UISheetPresentationControllerDetentResolutionContext) -> CGFloat?) { (identifier, own) = (i, f) }
        public class func medium() -> Detent { Detent(.medium) { ($0.maximumDetentValue * 0.56 * 3).rounded() / 3 } }
        public class func large() -> Detent { Detent(.large) { $0.maximumDetentValue } }
        public class func custom(identifier: Identifier? = nil, resolver: @escaping (any UISheetPresentationControllerDetentResolutionContext) -> CGFloat?) -> Detent { Detent(identifier ?? Identifier(UUID().uuidString), resolver) }
        public func resolvedValue(in c: any UISheetPresentationControllerDetentResolutionContext) -> CGFloat? { own(c) }
        @_spi(Modules) public func height(_ most: CGFloat, in t: UITraitCollection? = nil) -> CGFloat { own(Most(most, t ?? UIScreen.main.traitCollection)) ?? 0 }
    }
    // What an app says while it is there shows at once, and moves only within `animateChanges`.
    open var detents: [Detent] = [.large()] { didSet { again() } }
    open var selectedDetentIdentifier: Detent.Identifier? { didSet { if selectedDetentIdentifier != oldValue { again() } } }
    open var prefersGrabberVisible = false { didSet { if prefersGrabberVisible != oldValue { again() } } }
    open var preferredCornerRadius: CGFloat? { didSet { if preferredCornerRadius != oldValue { again() } } }
    open var largestUndimmedDetentIdentifier: Detent.Identifier? { didSet { if largestUndimmedDetentIdentifier != oldValue { again() } } }
    open var prefersEdgeAttachedInCompactHeight = false { didSet { if prefersEdgeAttachedInCompactHeight != oldValue { again() } } }
    open var prefersScrollingExpandsWhenScrolledToEdge = true, widthFollowsPreferredContentSizeWhenEdgeAttached = false
    private func again() { presentedViewController.stage?.setNeedsLayout() }
    @_foreign("UISheetPresentationControllerPlacement") public nonisolated enum Placement: Int, Sendable { case automatic, leading, center, trailing }
    // Where it floats on a large screen. On a phone it is at the lower edge, as wide as that.
    open weak var sourceView: UIView? { didSet { if sourceView != nil, Phone.current.idiom == .pad { unready("a sheet over a view: sourceView") as Void } } }
    open var preferredPlacement = Placement.automatic { didSet { if preferredPlacement != .automatic, Phone.current.idiom == .pad { unready("a sheet at a side: preferredPlacement") as Void } } }
    open var prefersPageSizing = true { didSet { if !prefersPageSizing, Phone.current.idiom == .pad { unready("a sheet as large as its screen wants to be: prefersPageSizing") as Void } } }
    open func animateChanges(_ f: () -> Void) { f(); invalidateDetents() }
    open func invalidateDetents() { presentedViewController.stage?.resized() }
}

// MARK: The system's own screens: the app gets one, and nothing is drawn or chosen in it

@_foreign public nonisolated enum UIAlertControllerSeverity: Int, Sendable { case `default`, critical }
@_foreign public nonisolated enum UIAlertControllerStyle: Int, Sendable { case actionSheet, alert }
@MainActor @preconcurrency open class UIAlertAction: NSObject {
    @_foreign public nonisolated enum Style: Int, Sendable { case `default`, cancel, destructive }
    public let title: String?, style: Style, handler: ((UIAlertAction) -> Void)?
    open var isEnabled = true
    public init(title: String?, style: Style, handler: ((UIAlertAction) -> Void)? = nil) { (self.title, self.style, self.handler) = (title, style, handler) }
}
@MainActor @preconcurrency open class UIAlertController: UIViewController {
    public typealias Style = UIAlertControllerStyle
    /// Only a Mac shows it.
    open var severity = UIAlertControllerSeverity.default
    open var message: String?, preferredStyle = Style.alert, preferredAction: UIAlertAction?
    open private(set) var actions: [UIAlertAction] = [], textFields: [UITextField]?
    public convenience init(title: String?, message: String?, preferredStyle: Style) { self.init(nibName: nil, bundle: nil); (self.title, self.message, self.preferredStyle, modalPresentationStyle) = (title, message, preferredStyle, preferredStyle == .alert ? .custom : .popover) }
    open func addAction(_ a: UIAlertAction) { actions.append(a); viewIfLoaded?.superview?.setNeedsLayout() }
    open override func loadView() { view = QuestionView(self) }
    /// The keys come with it.
    open override func viewIsAppearing(_ animated: Bool) { super.viewIsAppearing(animated); _ = textFields?.first?.becomeFirstResponder() }
    /// It goes, and then what was chosen happens.
    func answer(_ a: UIAlertAction?) { presentingViewController?.dismiss(animated: true) { if let a { a.handler?(a) } } }
    /// A field that somebody else made.
    @_spi(Modules) public func add(_ f: UITextField) { textFields = (textFields ?? []) + [f] }
    open func addTextField(configurationHandler: ((UITextField) -> Void)? = nil) { let f = UITextField(); configurationHandler?(f); textFields = (textFields ?? []) + [f] }
}
