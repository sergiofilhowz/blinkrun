import CoreGraphics
import Foundation

// What was called otherwise before: the same as the newer names do, as Apple's documentation says it of each.

public func UI_USER_INTERFACE_IDIOM() -> UIUserInterfaceIdiom { MainActor.assumeIsolated { UIDevice.current.userInterfaceIdiom } }
public func UIEdgeInsetsEqualToEdgeInsets(_ a: UIEdgeInsets, _ b: UIEdgeInsets) -> Bool { a == b }
public func UIOffsetEqualToOffset(_ a: UIOffset, _ b: UIOffset) -> Bool { a == b }
public func UIFloatRangeIsEqualToRange(_ a: UIFloatRange, _ b: UIFloatRange) -> Bool { a == b }
public typealias UIDirectionalRectEdge = NSDirectionalRectEdge

extension UIBarMetrics { public static var landscapePhone: Self { .compact }; public static var landscapePhonePrompt: Self { .compactPrompt } }
extension UIBarStyle { public static var blackOpaque: Self { .black } }
extension UIKeyCommand { public convenience init(input: String, modifierFlags: UIKeyModifierFlags, action: Selector, discoverabilityTitle: String) { self.init(title: "", action: action, input: input, modifierFlags: modifierFlags, discoverabilityTitle: discoverabilityTitle) } }
extension NSCollectionLayoutGroup {
    public class func horizontalGroup(with s: NSCollectionLayoutSize, repeatingSubitem i: NSCollectionLayoutItem, count: Int) -> Self { horizontal(layoutSize: s, repeatingSubitem: i, count: count) }
    public class func verticalGroup(with s: NSCollectionLayoutSize, repeatingSubitem i: NSCollectionLayoutItem, count: Int) -> Self { vertical(layoutSize: s, repeatingSubitem: i, count: count) }
}
extension UITabBar { public var selectedImageTintColor: UIColor? { get { tintColor } set { tintColor = newValue } } }
extension UISearchController { public var dimsBackgroundDuringPresentation: Bool { get { obscuresBackgroundDuringPresentation } set { obscuresBackgroundDuringPresentation = newValue } } }
/// What a screen leaves under the status bar
extension UIScreen { public var applicationFrame: CGRect { let top = Phone.current.statusBar; return CGRect(x: 0, y: top, width: bounds.width, height: bounds.height - top) } }

extension UIApplication {
    /// The app is told that it has to go over to the newer one, and no more: since iOS 18 Apple's opens nothing.
    @discardableResult public func openURL(_ url: URL) -> Bool { NSLog("%@", "BUG IN CLIENT OF UIKIT: The caller of UIApplication.openURL(_:) needs to migrate to the non-deprecated UIApplication.open(_:options:completionHandler:). Force returning false (NO)."); return false }
    // Fingers that come meanwhile are nobody's.
    public func beginIgnoringInteractionEvents() { deaf += 1 }
    public func endIgnoringInteractionEvents() { deaf = max(0, deaf - 1) }
    public var isIgnoringInteractionEvents: Bool { deaf > 0 }
}

extension UIViewController {
    public var isModalInPopover: Bool { get { isModalInPresentation } set { isModalInPresentation = newValue } }
    public func shouldAutomaticallyForwardRotationMethods() -> Bool { true }
    public func rotatingHeaderView() -> UIView? { nil }
    public func rotatingFooterView() -> UIView? { nil }
    /// What lay under a page that a hard press had shown
    @objc open var previewActionItems: [any UIPreviewActionItem] { [] }
}
extension UIViewControllerTransitionCoordinator { public func notifyWhenInteractionEnds(_ f: @escaping (any UIViewControllerTransitionCoordinatorContext) -> Void) { notifyWhenInteractionChanges { if !$0.isInteractive { f($0) } } } }
