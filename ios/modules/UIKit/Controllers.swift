import CoreGraphics

@_foreign public nonisolated enum UIModalPresentationStyle: Int, Sendable { case automatic = -2, none, fullScreen, pageSheet, formSheet, currentContext, custom, overFullScreen, overCurrentContext, popover }
@_foreign public nonisolated enum UIModalTransitionStyle: Int, Sendable { case coverVertical, flipHorizontal, crossDissolve, partialCurl }

@MainActor @preconcurrency open class UIViewController: UIResponder, UITraitEnvironment {
    public init(nibName: String?, bundle: Bundle?) { super.init() }
    public override convenience init() { self.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { unready("a controller out of a nib") }
    private var made: UIView?
    open var view: UIView! {
        get {
            if made == nil { loadView(); made!.controller = self; viewDidLoad() }
            return made
        }
        set { made?.controller = nil; made = newValue; newValue?.controller = self }
    }
    open var viewIfLoaded: UIView? { made }
    open var isViewLoaded: Bool { made != nil }
    open func loadView() { made = UIView(frame: UIScreen.main.bounds) }
    open func loadViewIfNeeded() { _ = view }
    open func viewDidLoad() {}
    /// Whether what it shows is edited
    open var isEditing = false
    open func setEditing(_ e: Bool, animated: Bool) { isEditing = e; if let b = edits { (b.title, b.style) = (e ? "Done" : "Edit", e ? .done : .plain) } }
    private var edits: UIBarButtonItem?
    /// The button that says "Edit", and "Done" while it is
    open var editButtonItem: UIBarButtonItem {
        if let edits { return edits }
        let b = UIBarButtonItem(title: isEditing ? "Done" : "Edit", style: isEditing ? .done : .plain, target: nil, action: nil)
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
    open func viewDidLayoutSubviews() {}
    open func viewSafeAreaInsetsDidChange() {}
    open func viewWillTransition(to: CGSize, with: any UIViewControllerTransitionCoordinator) {}
    open func updateViewConstraints() { view.updateConstraints() }
    /// What its view keeps free at the sides at least, unless it says that it doesn't want that.
    open var systemMinimumLayoutMargins: NSDirectionalEdgeInsets { let w = viewIfLoaded?.bounds.width ?? 0, n: CGFloat = w >= 414 ? 20 : 16; return NSDirectionalEdgeInsets(top: 0, leading: n, bottom: 0, trailing: n) }
    open var viewRespectsSystemMinimumLayoutMargins = true { didSet { viewIfLoaded?.layoutMarginsDidChange() } }
    open func didReceiveMemoryWarning() {}
    private var seen = false
    /// `lasts`: how long it takes to get there. Without an end, whoever brings it says `came`.
    func appear(_ moves: Bool = false, _ lasts: Double = 0) {
        guard !seen else { return }
        seen = true
        _ = view
        viewWillAppear(moves)
        viewIsAppearing(moves)
        // One that is gone again before that never says that it is there.
        if lasts == .infinity {} else if lasts > 0 { Frame.after(lasts) { [weak self] in if let self, seen { viewDidAppear(moves) } } } else { viewDidAppear(moves) }
        for one in children where one.viewIfLoaded?.window != nil { one.appear(moves, lasts) }
    }
    func came(_ moves: Bool) { guard seen else { return }; viewDidAppear(moves); for one in children { one.came(moves) } }
    /// A child whose view comes into a window later than that of its parent appears then, once all is in its place.
    func moved(in there: Bool) {
        guard let parent, parent.seen else { return }
        if !there { return disappear() }
        DispatchQueue.main.async { [weak self] in if let self, self.parent?.seen == true, viewIfLoaded?.window != nil { appear() } }
    }
    func disappear() { parts(false)() }
    /// Says that it goes; and what is to be called once it is away.
    func parts(_ moves: Bool) -> () -> Void {
        guard seen else { return {} }
        seen = false
        viewWillDisappear(moves)
        let rest = children.map { $0.parts(moves) }
        return { self.viewDidDisappear(moves); rest.forEach { $0() } }
    }

    open override var next: UIResponder? { made?.superview ?? parent }
    public private(set) weak var parent: UIViewController?
    open private(set) var children: [UIViewController] = []
    open func addChild(_ c: UIViewController) { c.removeFromParent(); c.willMove(toParent: self); children.append(c); c.parent = self }
    open func removeFromParent() { parent?.children.removeAll { $0 === self }; parent = nil }
    open func willMove(toParent: UIViewController?) {}
    open func didMove(toParent: UIViewController?) {}

    open private(set) var presentedViewController: UIViewController?
    open private(set) weak var presentingViewController: UIViewController?
    open var isBeingPresented: Bool { false }
    open var isBeingDismissed: Bool { false }
    open var isMovingToParent: Bool { false }
    open var isMovingFromParent: Bool { false }
    open func present(_ c: UIViewController, animated: Bool, completion: (() -> Void)? = nil) {
        guard presentedViewController == nil else { return }
        presentedViewController = c
        c.presentingViewController = self
        let moves = animated && UIView.areAnimationsEnabled && view.window?.isHidden == false
        var swing: Swing?
        if let window = view.window {
            if let way = c.stageWay { _ = c.view; let s = Stage(c, way, in: window); window.addSubview(s); s.place(); if moves { s.comes(); swing = way == .question ? .question : .sheet } }
            else {
                c.view.frame = window.bounds
                c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                window.addSubview(c.view)
                if moves { swing = .sheet; c.cover(swing!, goes: false) }
            }
        }
        c.appear(moves, swing?.lasts ?? 0)
        if let completion { if let swing { swing.after(completion) } else { DispatchQueue.main.async { completion() } } }
    }
    open func dismiss(animated: Bool, completion: (() -> Void)? = nil) {
        guard let c = presentedViewController else { if let from = presentingViewController { from.dismiss(animated: animated, completion: completion) } else { completion?() }; return }
        let stage = c.stage, moves = animated && UIView.areAnimationsEnabled && c.viewIfLoaded?.window?.isHidden == false
        let away = c.parts(moves)
        c.presentingViewController = nil
        presentedViewController = nil
        // What is still to be seen of it is only a picture that goes: another one can come already.
        if moves, let stage { return stage.leaves { if let v = c.viewIfLoaded, v.superview === stage.plate { v.removeFromSuperview() }; away(); completion?() } }
        if moves, let v = c.viewIfLoaded { let s = Swing.sheet; c.cover(s, goes: true); return s.after { if c.presentingViewController == nil { v.removeFromSuperview() }; away(); completion?() } }
        away()
        if let stage { return stage.leaves(now: true) { completion?() } }
        c.viewIfLoaded?.removeFromSuperview()
        if let completion { DispatchQueue.main.async { completion() } }
    }
    /// One that fills the screen comes from below, or as it says it does.
    private func cover(_ s: Swing, goes: Bool) {
        let l = view.layer
        switch modalTransitionStyle {
        case .crossDissolve: s.move(l, "opacity", goes ? 1 : 0, goes ? 0 : 1)
        case .coverVertical: let far = CGPoint(x: 0, y: l.bounds.height); s.move(l, "position", goes ? CGPoint.zero : far, goes ? far : CGPoint.zero, adds: true)
        default: unready("a screen that comes by turning over, or as a page that curls")
        }
    }
    /// Whether it is on a plate of glass, that its own ground would hide.
    @_spi(Modules) open func stands(onGlass: Bool, over ground: Bool) {}
    /// What a sheet has under this controller's view, in the place of the system's ground.
    @_spi(Modules) public var sheetGround: UIView? { get { stage?.ground } set { stage?.ground = newValue } }
    open var modalPresentationStyle = UIModalPresentationStyle.automatic, modalTransitionStyle = UIModalTransitionStyle.coverVertical, isModalInPresentation = false, definesPresentationContext = false, preferredContentSize = CGSize.zero, transitioningDelegate: (any UIViewControllerTransitioningDelegate)?
    open private(set) lazy var presentationController: UIPresentationController? = UIPresentationController(presentedViewController: self, presenting: nil)
    open private(set) lazy var popoverPresentationController: UIPopoverPresentationController? = UIPopoverPresentationController(presentedViewController: self, presenting: nil)
    open private(set) lazy var sheetPresentationController: UISheetPresentationController? = UISheetPresentationController(presentedViewController: self, presenting: nil)
    open var title: String? { didSet { navigationController?.navigationBar.changed(); tabItem?.title = title } }
    private var tabItem: UITabBarItem?
    /// What its tab says. One that has nothing of its own says what the first of its screens does.
    open var tabBarItem: UITabBarItem! {
        get { if let tabItem { return tabItem }; if let c = (self as? UINavigationController)?.viewControllers.first { return c.tabBarItem }; let i = UITabBarItem(title: title, image: nil, tag: 0); tabItem = i; return i }
        set { tabItem = newValue; tabBarController?.again() }
    }
    open var hidesBottomBarWhenPushed = false
    open private(set) lazy var navigationItem: UINavigationItem = { let i = UINavigationItem(); i.owner = self; return i }()
    open var toolbarItems: [UIBarButtonItem]? { didSet { navigationController?.viewIfLoaded?.setNeedsLayout() } }
    open var navigationController: UINavigationController? { sequence(first: self) { $0.parent }.lazy.compactMap { $0 as? UINavigationController }.first(where: { _ in true }) }
    static var someWantMore = false
    open var additionalSafeAreaInsets = UIEdgeInsets.zero { didSet { if additionalSafeAreaInsets != oldValue { Self.someWantMore = true; viewIfLoaded?.clearChanged(); viewSafeAreaInsetsDidChange() } } }

    open var supportedInterfaceOrientations: UIInterfaceOrientationMask { .allButUpsideDown }
    open var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation { .portrait }
    open var shouldAutorotate: Bool { true }
    open func setNeedsUpdateOfSupportedInterfaceOrientations() {}
    open var prefersStatusBarHidden: Bool { false }
    open var preferredStatusBarStyle: UIStatusBarStyle { .default }
    open func setNeedsStatusBarAppearanceUpdate() {}
    open var childForStatusBarStyle: UIViewController? { nil }
    open var childForStatusBarHidden: UIViewController? { nil }
    open var modalPresentationCapturesStatusBarAppearance: Bool { get { captures } set { captures = newValue } }
    private var captures = false
    open var prefersHomeIndicatorAutoHidden: Bool { false }
    open var childForHomeIndicatorAutoHidden: UIViewController? { nil }
    open func setNeedsUpdateOfHomeIndicatorAutoHidden() {}
    open var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { [] }
    open func setNeedsUpdateOfScreenEdgesDeferringSystemGestures() {}

    open var overrideUserInterfaceStyle = UIUserInterfaceStyle.unspecified { didSet { made?.traitsMayHaveChanged() } }
    open var givenTraits: UITraitCollection? {
        guard overrideUserInterfaceStyle != .unspecified || !((traitOverrides as? TraitChanges)?.all.isEmpty ?? true) else { return nil }
        let from = made?.superview?.traitCollection ?? parent?.traitCollection ?? UIScreen.main.traitCollection
        return from.modifyingTraits { t in for one in (self.traitOverrides as! TraitChanges).all.values { one(&t) }; if self.overrideUserInterfaceStyle != .unspecified { t.userInterfaceStyle = self.overrideUserInterfaceStyle } }
    }
    open lazy var traitOverrides: any UITraitOverrides = TraitChanges { [weak self] in self?.made?.traitsMayHaveChanged() }
    open var traitCollection: UITraitCollection { givenTraits ?? made?.superview?.traitCollection ?? parent?.traitCollection ?? UIScreen.main.traitCollection }
    open func traitCollectionDidChange(_ previous: UITraitCollection?) {}
}
@MainActor @preconcurrency public protocol UIViewControllerTransitionCoordinator: NSObjectProtocol {}
@MainActor @preconcurrency public protocol UIViewControllerTransitioningDelegate: NSObjectProtocol {}
@MainActor @preconcurrency open class UINavigationItem: NSObject {
    @_foreign public nonisolated enum LargeTitleDisplayMode: Int, Sendable { case automatic, always, never }
    weak var owner: UIViewController?
    func changed() { owner?.navigationController?.navigationBar.changed() }
    /// Where the field of a search is: at the bottom of the screen with the buttons there, or under the title.
    @_foreign public nonisolated enum SearchBarPlacement: Int, Sendable { case automatic, integrated, stacked, integratedCentered, integratedButton; public static let inline = Self.integrated }
    open var searchController: UISearchController? { didSet { guard searchController !== oldValue else { return }; oldValue?.item = nil; oldValue?.searchBar.place = .own; searchController?.item = self; changed() } }
    open var hidesSearchBarWhenScrolling = true { didSet { changed() } }
    /// Once the screen was seen it stays where it is.
    open var preferredSearchBarPlacement = SearchBarPlacement.automatic
    private var placed: SearchBarPlacement?
    func places(_ on: Bool) { placed = on ? placed ?? preferredSearchBarPlacement : nil }
    open var searchBarPlacement: SearchBarPlacement { searchController == nil ? .automatic : isStacked ? .stacked : .integrated }
    open var searchBarPlacementAllowsToolbarIntegration = true { didSet { changed() } }
    open var searchBarPlacementAllowsExternalIntegration = false
    /// Where the field is to be among the buttons at the bottom
    open private(set) lazy var searchBarPlacementBarButtonItem: UIBarButtonItem = { let i = UIBarButtonItem(); i.isSeat = true; return i }()
    /// Tabs at the bottom, or buttons that don't say where it goes, leave it no room there.
    var isStacked: Bool {
        guard searchController != nil else { return false }
        if (placed ?? preferredSearchBarPlacement) == .stacked || !searchBarPlacementAllowsToolbarIntegration { return true }
        guard let c = owner, let n = c.navigationController else { return false }
        if !n.isToolbarHidden, let all = c.toolbarItems, !all.isEmpty { return !all.contains { $0.isSeat } }
        return n.tabBarController != nil
    }
    open var title: String? { didSet { changed() } }
    open var titleView: UIView? { didSet { changed() } }
    /// What the button says that leads back to it
    open var backButtonTitle: String?
    open var leftBarButtonItems: [UIBarButtonItem]? { didSet { changed() } }
    open var rightBarButtonItems: [UIBarButtonItem]? { didSet { changed() } }
    open var hidesBackButton = false { didSet { changed() } }
    open var largeTitleDisplayMode = LargeTitleDisplayMode.automatic { didSet { changed() } }
    open var prompt: String?, backBarButtonItem: UIBarButtonItem?, leftItemsSupplementBackButton = false
    open var leftBarButtonItem: UIBarButtonItem? { get { leftBarButtonItems?.first } set { leftBarButtonItems = newValue.map { [$0] } } }
    open var rightBarButtonItem: UIBarButtonItem? { get { rightBarButtonItems?.first } set { rightBarButtonItems = newValue.map { [$0] } } }
    public override init() { super.init() }
    public init(title: String) { super.init(); self.title = title }
    open func setLeftBarButton(_ i: UIBarButtonItem?, animated: Bool) { leftBarButtonItem = i }
    open func setRightBarButton(_ i: UIBarButtonItem?, animated: Bool) { rightBarButtonItem = i }
    open func setLeftBarButtonItems(_ i: [UIBarButtonItem]?, animated: Bool) { leftBarButtonItems = i }
    open func setRightBarButtonItems(_ i: [UIBarButtonItem]?, animated: Bool) { rightBarButtonItems = i }
}
@MainActor @preconcurrency open class UIBarButtonItem: UIBarItem {
    @_foreign("UIBarButtonSystemItem") public nonisolated enum SystemItem: Int, Sendable { case done, cancel, edit, save, add, flexibleSpace, fixedSpace, compose, reply, action, organize, bookmarks, search, refresh, stop, camera, trash, play, pause, rewind, fastForward, undo, redo, pageCurl, close }
    @_foreign public nonisolated enum Style: Int, Sendable { case plain, done = 2, prominent = 3 }
    open var isHidden = false { didSet { changed() } }
    open var tintColor: UIColor? { didSet { changed() } }
    open var style = Style.plain { didSet { if style != oldValue { changed() } } }
    open var customView: UIView? { didSet { changed() } }
    open var target: AnyObject?, action: Selector?, menu: UIMenu?, primaryAction: UIAction?, width: CGFloat = 0
    /// What the system calls it, and whether it is only a space.
    let kind: SystemItem?
    /// It only says where a search field goes.
    var isSeat = false
    public override init() { kind = nil; super.init() }
    public init(title: String?, style: Style = .plain, target: Any?, action: Selector?) { kind = nil; super.init(); (self.title, self.style, self.target, self.action) = (title, style, target as AnyObject?, action) }
    public init(title: String? = nil, image: UIImage? = nil, primaryAction: UIAction? = nil, menu: UIMenu? = nil) { kind = nil; super.init(); (self.title, self.image, self.primaryAction, self.menu) = (title ?? primaryAction?.title, image ?? primaryAction?.image, primaryAction, menu) }
    public init(image: UIImage?, style: Style = .plain, target: Any?, action: Selector?) { kind = nil; super.init(); (self.image, self.style, self.target, self.action) = (image, style, target as AnyObject?, action) }
    public init(customView v: UIView) { kind = nil; super.init(); customView = v }
    public init(barButtonSystemItem k: SystemItem, target: Any? = nil, action: Selector? = nil) { kind = k; super.init(); (self.target, self.action) = (target as AnyObject?, action) }
    public init(systemItem k: SystemItem, primaryAction: UIAction? = nil, menu: UIMenu? = nil) { kind = k; super.init(); (self.primaryAction, self.menu) = (primaryAction, menu) }
    public class func flexibleSpace() -> UIBarButtonItem { UIBarButtonItem(barButtonSystemItem: .flexibleSpace) }
    public class func fixedSpace(_ w: CGFloat) -> UIBarButtonItem { let i = UIBarButtonItem(barButtonSystemItem: .fixedSpace); i.width = w; return i }
}
@MainActor @preconcurrency public protocol UIAdaptivePresentationControllerDelegate: NSObjectProtocol {
    func presentationControllerDidDismiss(_ c: UIPresentationController)
    func presentationControllerWillDismiss(_ c: UIPresentationController)
    func presentationControllerShouldDismiss(_ c: UIPresentationController) -> Bool
    func presentationControllerDidAttemptToDismiss(_ c: UIPresentationController)
    func adaptivePresentationStyle(for c: UIPresentationController) -> UIModalPresentationStyle
}
extension UIAdaptivePresentationControllerDelegate {
    public func presentationControllerDidDismiss(_ c: UIPresentationController) {}
    public func presentationControllerWillDismiss(_ c: UIPresentationController) {}
    public func presentationControllerShouldDismiss(_ c: UIPresentationController) -> Bool { true }
    public func presentationControllerDidAttemptToDismiss(_ c: UIPresentationController) {}
    public func adaptivePresentationStyle(for c: UIPresentationController) -> UIModalPresentationStyle { .automatic }
}
@MainActor @preconcurrency open class UIPresentationController: NSObject {
    private weak var shown: UIViewController?
    public var presentedViewController: UIViewController { shown ?? UIViewController() }
    open weak var delegate: (any UIAdaptivePresentationControllerDelegate)?
    open var containerView: UIView? { presentedViewController.stage ?? presentedViewController.viewIfLoaded?.superview }
    open var presentedView: UIView? { presentedViewController.viewIfLoaded }
    public init(presentedViewController c: UIViewController, presenting: UIViewController?) { shown = c }
}
@MainActor @preconcurrency public protocol UIPopoverPresentationControllerDelegate: UIAdaptivePresentationControllerDelegate {}
@_foreign public nonisolated struct UIPopoverArrowDirection: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let up = Self(rawValue: 1), down = Self(rawValue: 2), left = Self(rawValue: 4), right = Self(rawValue: 8), any: Self = [.up, .down, .left, .right] }
@MainActor @preconcurrency open class UIPopoverPresentationController: UIPresentationController { open var sourceView: UIView?, sourceRect = CGRect.null, permittedArrowDirections = UIPopoverArrowDirection.any, barButtonItem: UIBarButtonItem?, sourceItem: AnyObject? }
@MainActor @preconcurrency public protocol UISheetPresentationControllerDelegate: UIAdaptivePresentationControllerDelegate {
    func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ c: UISheetPresentationController)
}
extension UISheetPresentationControllerDelegate { public func sheetPresentationControllerDidChangeSelectedDetentIdentifier(_ c: UISheetPresentationController) {} }
@MainActor @preconcurrency open class UISheetPresentationController: UIPresentationController {
    /// Told of the height that a finger left it at.
    @_spi(Modules) public var chose: ((Detent.Identifier) -> Void)?
    @MainActor public protocol DetentResolutionContext { var maximumDetentValue: CGFloat { get } }
    private struct Most: DetentResolutionContext { let maximumDetentValue: CGFloat }
    /// How high it stands: a part of the screen, or what the app says.
    @MainActor public final class Detent: NSObject {
        @_foreign public nonisolated struct Identifier: Hashable, Sendable { public let rawValue: String; public init(_ r: String) { rawValue = r }; public init(rawValue r: String) { rawValue = r }; public static let medium = Self("com.apple.UIKit.medium"), large = Self("com.apple.UIKit.large") }
        public let identifier: Identifier
        private let own: (any DetentResolutionContext) -> CGFloat?
        private init(_ i: Identifier, _ f: @escaping (any DetentResolutionContext) -> CGFloat?) { (identifier, own) = (i, f) }
        public class func medium() -> Detent { Detent(.medium) { ($0.maximumDetentValue * 0.56 * 3).rounded() / 3 } }
        public class func large() -> Detent { Detent(.large) { $0.maximumDetentValue } }
        public class func custom(identifier: Identifier? = nil, resolver: @escaping (any DetentResolutionContext) -> CGFloat?) -> Detent { Detent(identifier ?? Identifier(UUID().uuidString), resolver) }
        public func resolvedValue(in c: any DetentResolutionContext) -> CGFloat? { own(c) }
        func height(_ most: CGFloat) -> CGFloat { own(Most(maximumDetentValue: most)) ?? 0 }
    }
    open var detents: [Detent] = [.large()], selectedDetentIdentifier: Detent.Identifier?, prefersGrabberVisible = false, preferredCornerRadius: CGFloat?, prefersScrollingExpandsWhenScrolledToEdge = true, largestUndimmedDetentIdentifier: Detent.Identifier?, prefersEdgeAttachedInCompactHeight = false, widthFollowsPreferredContentSizeWhenEdgeAttached = false
    open func animateChanges(_ f: () -> Void) { f(); invalidateDetents() }
    open func invalidateDetents() { presentedViewController.stage?.resized() }
}

// MARK: The system's own screens: the app gets one, and nothing is drawn or chosen in it

@_foreign public nonisolated enum UIAlertControllerStyle: Int, Sendable { case actionSheet, alert }
@MainActor @preconcurrency open class UIAlertAction: NSObject {
    @_foreign public nonisolated enum Style: Int, Sendable { case `default`, cancel, destructive }
    public let title: String?, style: Style, handler: ((UIAlertAction) -> Void)?
    open var isEnabled = true
    public init(title: String?, style: Style, handler: ((UIAlertAction) -> Void)? = nil) { (self.title, self.style, self.handler) = (title, style, handler) }
}
@MainActor @preconcurrency open class UIAlertController: UIViewController {
    public typealias Style = UIAlertControllerStyle
    open var message: String?, preferredStyle = Style.alert, preferredAction: UIAlertAction?
    open private(set) var actions: [UIAlertAction] = [], textFields: [UITextField]?
    public convenience init(title: String?, message: String?, preferredStyle: Style) { self.init(nibName: nil, bundle: nil); (self.title, self.message, self.preferredStyle) = (title, message, preferredStyle) }
    open func addAction(_ a: UIAlertAction) { actions.append(a); viewIfLoaded?.superview?.setNeedsLayout() }
    open override func loadView() { view = QuestionView(self) }
    /// The keys come with it.
    open override func viewIsAppearing(_ animated: Bool) { super.viewIsAppearing(animated); _ = textFields?.first?.becomeFirstResponder() }
    /// It goes, and then what was chosen happens.
    func answer(_ a: UIAlertAction?) { presentingViewController?.dismiss(animated: true); if let a { a.handler?(a) } }
    /// A field that somebody else made.
    @_spi(Modules) public func add(_ f: UITextField) { textFields = (textFields ?? []) + [f] }
    open func addTextField(configurationHandler: ((UITextField) -> Void)? = nil) { let f = UITextField(); configurationHandler?(f); textFields = (textFields ?? []) + [f] }
}
@MainActor @preconcurrency open class UIActivityViewController: UIViewController {
    public let activityItems: [Any]
    open var excludedActivityTypes: [UIActivity.ActivityType]?, completionWithItemsHandler: ((UIActivity.ActivityType?, Bool, [Any]?, (any Error)?) -> Void)?
    public init(activityItems: [Any], applicationActivities: [UIActivity]?) { self.activityItems = activityItems; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { activityItems = []; super.init(coder: coder) }
}
@MainActor @preconcurrency open class UIActivity: NSObject {
    @_foreign("UIActivityType") public nonisolated struct ActivityType: Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        private init(own: String) { rawValue = "com.apple.UIKit.activity." + own }
        public static let postToFacebook = Self(own: "PostToFacebook"), message = Self(own: "Message"), mail = Self(own: "Mail"), print = Self(own: "Print"), copyToPasteboard = Self(own: "CopyToPasteboard"), assignToContact = Self(own: "AssignToContact"), saveToCameraRoll = Self(own: "SaveToCameraRoll"), addToReadingList = Self(own: "AddToReadingList")
        public static let airDrop = Self(own: "AirDrop"), openInIBooks = Self(own: "OpenInIBooks"), markupAsPDF = Self(own: "MarkupAsPDF"), sharePlay = Self(own: "SharePlay"), collaborationInviteWithLink = Self(own: "CollaborationInviteWithLink"), collaborationCopyLink = Self(own: "CollaborationCopyLink"), addToHomeScreen = Self(own: "AddToHomeScreen")
    }
}
@MainActor @preconcurrency public protocol UIDocumentPickerDelegate: NSObjectProtocol { func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt: [URL]); func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) }
extension UIDocumentPickerDelegate { public func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt: [URL]) {}; public func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) {} }
@MainActor @preconcurrency open class UIDocumentPickerViewController: UIViewController {
    open weak var delegate: (any UIDocumentPickerDelegate)?
    open var allowsMultipleSelection = false, shouldShowFileExtensions = false, directoryURL: URL?
    public let types: [UTType], exported: [URL]
    public init(forOpeningContentTypes: [UTType], asCopy: Bool = false) { (types, exported) = (forOpeningContentTypes, []); super.init(nibName: nil, bundle: nil) }
    public init(forExporting: [URL], asCopy: Bool = false) { (types, exported) = ([], forExporting); super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { (types, exported) = ([], []); super.init(coder: coder) }
}
@MainActor @preconcurrency public protocol UIImagePickerControllerDelegate: NSObjectProtocol { func imagePickerController(_ c: UIImagePickerController, didFinishPickingMediaWithInfo: [UIImagePickerController.InfoKey: Any]); func imagePickerControllerDidCancel(_ c: UIImagePickerController) }
extension UIImagePickerControllerDelegate { public func imagePickerController(_ c: UIImagePickerController, didFinishPickingMediaWithInfo: [UIImagePickerController.InfoKey: Any]) {}; public func imagePickerControllerDidCancel(_ c: UIImagePickerController) {} }
@MainActor @preconcurrency open class UIImagePickerController: UINavigationController {
    @_foreign public nonisolated enum SourceType: Int, Sendable { case photoLibrary, camera, savedPhotosAlbum }
    @_foreign public nonisolated enum CameraCaptureMode: Int, Sendable { case photo, video }
    @_foreign public nonisolated enum CameraDevice: Int, Sendable { case rear, front }
    @_foreign public nonisolated enum QualityType: Int, Sendable { case typeHigh, typeMedium, typeLow }
    @_foreign public nonisolated struct InfoKey: Hashable, Sendable { public let rawValue: String; public static let originalImage = Self(rawValue: "UIImagePickerControllerOriginalImage"), editedImage = Self(rawValue: "UIImagePickerControllerEditedImage"), mediaURL = Self(rawValue: "UIImagePickerControllerMediaURL"), mediaType = Self(rawValue: "UIImagePickerControllerMediaType"), imageURL = Self(rawValue: "UIImagePickerControllerImageURL") }
    open var sourceType = SourceType.photoLibrary, mediaTypes = [UTType.image.identifier], cameraCaptureMode = CameraCaptureMode.photo, cameraDevice = CameraDevice.rear, videoQuality = QualityType.typeMedium, allowsEditing = false, videoMaximumDuration: TimeInterval = 600
    public init() { super.init(rootViewController: UIViewController()) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public class func isSourceTypeAvailable(_ t: SourceType) -> Bool { t != .camera }
}
