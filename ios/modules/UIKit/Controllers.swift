import CoreGraphics

public nonisolated enum UIModalPresentationStyle: Int, Sendable { case automatic = -2, none, fullScreen, pageSheet, formSheet, currentContext, custom, overFullScreen, overCurrentContext, popover }
public nonisolated enum UIModalTransitionStyle: Int, Sendable { case coverVertical, flipHorizontal, crossDissolve, partialCurl }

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
    open func viewWillAppear(_ animated: Bool) {}
    open func viewIsAppearing(_ animated: Bool) {}
    open func viewDidAppear(_ animated: Bool) {}
    open func viewWillDisappear(_ animated: Bool) {}
    open func viewDidDisappear(_ animated: Bool) {}
    open func viewWillLayoutSubviews() {}
    open func viewDidLayoutSubviews() {}
    open func viewSafeAreaInsetsDidChange() {}
    open func viewWillTransition(to: CGSize, with: any UIViewControllerTransitionCoordinator) {}
    open func updateViewConstraints() {}
    open func didReceiveMemoryWarning() {}
    private var seen = false
    func appear() { guard !seen else { return }; seen = true; _ = view; viewWillAppear(false); viewIsAppearing(false); viewDidAppear(false); for one in children { one.appear() } }
    func disappear() { guard seen else { return }; seen = false; viewWillDisappear(false); viewDidDisappear(false); for one in children { one.disappear() } }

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
        if let window = view.window { c.view.frame = window.bounds; c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; window.addSubview(c.view) }
        c.appear()
        if let completion { DispatchQueue.main.async { completion() } }
    }
    open func dismiss(animated: Bool, completion: (() -> Void)? = nil) {
        guard let c = presentedViewController else { if let from = presentingViewController { from.dismiss(animated: animated, completion: completion) } else { completion?() }; return }
        c.disappear()
        c.viewIfLoaded?.removeFromSuperview()
        c.presentingViewController = nil
        presentedViewController = nil
        if let completion { DispatchQueue.main.async { completion() } }
    }
    open var modalPresentationStyle = UIModalPresentationStyle.automatic, modalTransitionStyle = UIModalTransitionStyle.coverVertical, isModalInPresentation = false, definesPresentationContext = false, preferredContentSize = CGSize.zero, transitioningDelegate: (any UIViewControllerTransitioningDelegate)?
    open private(set) lazy var presentationController: UIPresentationController? = UIPresentationController(presentedViewController: self, presenting: nil)
    open private(set) lazy var popoverPresentationController: UIPopoverPresentationController? = UIPopoverPresentationController(presentedViewController: self, presenting: nil)
    open private(set) lazy var sheetPresentationController: UISheetPresentationController? = UISheetPresentationController(presentedViewController: self, presenting: nil)
    open var title: String?, navigationItem = UINavigationItem(), toolbarItems: [UIBarButtonItem]?
    open var navigationController: UINavigationController? { sequence(first: self) { $0.parent }.lazy.compactMap { $0 as? UINavigationController }.first }
    open var additionalSafeAreaInsets = UIEdgeInsets.zero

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
@MainActor @preconcurrency open class UINavigationItem: NSObject { open var title: String?, leftBarButtonItem: UIBarButtonItem?, rightBarButtonItem: UIBarButtonItem?; public override init() { super.init() } }
@MainActor @preconcurrency open class UIBarButtonItem: NSObject {
    public nonisolated enum SystemItem: Int, Sendable { case done, cancel, edit, save, add, flexibleSpace, fixedSpace, close = 24 }
    open var title: String?, image: UIImage?, isEnabled = true, tintColor: UIColor?, target: AnyObject?, action: Selector?
    public init(title: String?, target: Any?, action: Selector?) { (self.title, self.target, self.action) = (title, target as AnyObject?, action) }
    public init(barButtonSystemItem: SystemItem, target: Any?, action: Selector?) { (self.target, self.action) = (target as AnyObject?, action) }
}
@MainActor @preconcurrency public protocol UINavigationControllerDelegate: NSObjectProtocol {}
@MainActor @preconcurrency open class UINavigationController: UIViewController {
    open var viewControllers: [UIViewController] = []
    open weak var delegate: (any UINavigationControllerDelegate)?
    open var topViewController: UIViewController? { viewControllers.last }
    open var isNavigationBarHidden = false
    open lazy var interactivePopGestureRecognizer: UIGestureRecognizer? = UIScreenEdgePanGestureRecognizer()
    public init(rootViewController c: UIViewController) { super.init(nibName: nil, bundle: nil); pushViewController(c, animated: false) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open func pushViewController(_ c: UIViewController, animated: Bool) { viewControllers.append(c); addChild(c) }
    @discardableResult open func popViewController(animated: Bool) -> UIViewController? { guard viewControllers.count > 1 else { return nil }; let c = viewControllers.removeLast(); c.removeFromParent(); return c }
}
@MainActor @preconcurrency public protocol UIAdaptivePresentationControllerDelegate: NSObjectProtocol {
    func presentationControllerDidDismiss(_ c: UIPresentationController)
    func presentationControllerWillDismiss(_ c: UIPresentationController)
    func presentationControllerShouldDismiss(_ c: UIPresentationController) -> Bool
    func presentationControllerDidAttemptToDismiss(_ c: UIPresentationController)
}
extension UIAdaptivePresentationControllerDelegate {
    public func presentationControllerDidDismiss(_ c: UIPresentationController) {}
    public func presentationControllerWillDismiss(_ c: UIPresentationController) {}
    public func presentationControllerShouldDismiss(_ c: UIPresentationController) -> Bool { true }
    public func presentationControllerDidAttemptToDismiss(_ c: UIPresentationController) {}
}
@MainActor @preconcurrency open class UIPresentationController: NSObject {
    private weak var shown: UIViewController?
    public var presentedViewController: UIViewController { shown ?? UIViewController() }
    open weak var delegate: (any UIAdaptivePresentationControllerDelegate)?
    open var containerView: UIView? { presentedViewController.viewIfLoaded?.superview }
    open var presentedView: UIView? { presentedViewController.viewIfLoaded }
    public init(presentedViewController c: UIViewController, presenting: UIViewController?) { shown = c }
}
@MainActor @preconcurrency public protocol UIPopoverPresentationControllerDelegate: UIAdaptivePresentationControllerDelegate {}
public nonisolated struct UIPopoverArrowDirection: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let up = Self(rawValue: 1), down = Self(rawValue: 2), left = Self(rawValue: 4), right = Self(rawValue: 8), any: Self = [.up, .down, .left, .right] }
@MainActor @preconcurrency open class UIPopoverPresentationController: UIPresentationController { open var sourceView: UIView?, sourceRect = CGRect.null, permittedArrowDirections = UIPopoverArrowDirection.any, barButtonItem: UIBarButtonItem?, sourceItem: AnyObject? }
@MainActor @preconcurrency open class UISheetPresentationController: UIPresentationController {
    public final class Detent: NSObject { public nonisolated struct Identifier: Hashable, Sendable { public let rawValue: String; public init(_ r: String) { rawValue = r }; public static let medium = Self("com.apple.UIKit.medium"), large = Self("com.apple.UIKit.large") }; public let identifier: Identifier; init(_ i: Identifier) { identifier = i }; public class func medium() -> Detent { Detent(.medium) }; public class func large() -> Detent { Detent(.large) } }
    open var detents: [Detent] = [.large()], selectedDetentIdentifier: Detent.Identifier?, prefersGrabberVisible = false, preferredCornerRadius: CGFloat?, prefersScrollingExpandsWhenScrolledToEdge = true, largestUndimmedDetentIdentifier: Detent.Identifier?
}

// MARK: The system's own screens: the app gets one, and nothing is drawn or chosen in it

public nonisolated enum UIAlertControllerStyle: Int, Sendable { case actionSheet, alert }
@MainActor @preconcurrency open class UIAlertAction: NSObject {
    public nonisolated enum Style: Int, Sendable { case `default`, cancel, destructive }
    public let title: String?, style: Style, handler: ((UIAlertAction) -> Void)?
    open var isEnabled = true
    public init(title: String?, style: Style, handler: ((UIAlertAction) -> Void)? = nil) { (self.title, self.style, self.handler) = (title, style, handler) }
}
@MainActor @preconcurrency open class UIAlertController: UIViewController {
    public typealias Style = UIAlertControllerStyle
    open var message: String?, preferredStyle = Style.alert, preferredAction: UIAlertAction?
    open private(set) var actions: [UIAlertAction] = [], textFields: [UITextField]?
    public convenience init(title: String?, message: String?, preferredStyle: Style) { self.init(nibName: nil, bundle: nil); (self.title, self.message, self.preferredStyle) = (title, message, preferredStyle) }
    open func addAction(_ a: UIAlertAction) { actions.append(a) }
    open func addTextField(configurationHandler: ((UITextField) -> Void)? = nil) { let f = UITextField(); configurationHandler?(f); textFields = (textFields ?? []) + [f] }
}
@MainActor @preconcurrency open class UIActivityViewController: UIViewController {
    public nonisolated struct ActivityType: Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let copyToPasteboard = Self(rawValue: "com.apple.UIKit.activity.CopyToPasteboard"), airDrop = Self(rawValue: "com.apple.UIKit.activity.AirDrop") }
    public let activityItems: [Any]
    open var excludedActivityTypes: [ActivityType]?, completionWithItemsHandler: ((ActivityType?, Bool, [Any]?, (any Error)?) -> Void)?
    public init(activityItems: [Any], applicationActivities: [UIActivity]?) { self.activityItems = activityItems; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { activityItems = []; super.init(coder: coder) }
}
@MainActor @preconcurrency open class UIActivity: NSObject {}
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
    public nonisolated enum SourceType: Int, Sendable { case photoLibrary, camera, savedPhotosAlbum }
    public nonisolated enum CameraCaptureMode: Int, Sendable { case photo, video }
    public nonisolated enum CameraDevice: Int, Sendable { case rear, front }
    public nonisolated enum QualityType: Int, Sendable { case typeHigh, typeMedium, typeLow }
    public nonisolated struct InfoKey: Hashable, Sendable { public let rawValue: String; public static let originalImage = Self(rawValue: "UIImagePickerControllerOriginalImage"), editedImage = Self(rawValue: "UIImagePickerControllerEditedImage"), mediaURL = Self(rawValue: "UIImagePickerControllerMediaURL"), mediaType = Self(rawValue: "UIImagePickerControllerMediaType"), imageURL = Self(rawValue: "UIImagePickerControllerImageURL") }
    open var sourceType = SourceType.photoLibrary, mediaTypes = [UTType.image.identifier], cameraCaptureMode = CameraCaptureMode.photo, cameraDevice = CameraDevice.rear, videoQuality = QualityType.typeMedium, allowsEditing = false, videoMaximumDuration: TimeInterval = 600
    public init() { super.init(rootViewController: UIViewController()) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public class func isSourceTypeAvailable(_ t: SourceType) -> Bool { t != .camera }
}
