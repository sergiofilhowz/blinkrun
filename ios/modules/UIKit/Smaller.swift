import CoreGraphics
import Foundation
import Symbols

// Names that an app seldom has, each of a few words: what C calls them, what belongs to a large screen or a Mac, and short ways to what is elsewhere.

public typealias NSDataAssetName = String
public func UIDeviceOrientationIsPortrait(_ o: UIDeviceOrientation) -> Bool { o.isPortrait }
public func UIDeviceOrientationIsLandscape(_ o: UIDeviceOrientation) -> Bool { o.isLandscape }
public func UIDeviceOrientationIsValidInterfaceOrientation(_ o: UIDeviceOrientation) -> Bool { o.isValidInterfaceOrientation }
public func UIInterfaceOrientationIsPortrait(_ o: UIInterfaceOrientation) -> Bool { o.isPortrait }
public func UIInterfaceOrientationIsLandscape(_ o: UIInterfaceOrientation) -> Bool { o.isLandscape }

/// What a wheel does: in steps, or as a finger on a pad does
@_foreign public nonisolated enum UIScrollType: Int, Sendable { case discrete, continuous }
private final class Kept: NSObject { var all: [String: Any] = [:]; subscript(_ k: String) -> Any? { get { all[k] } set { all[k] = newValue } } }
nonisolated(unsafe) private var kept = NSMapTable<AnyObject, Kept>.weakToStrongObjects()
private func own(_ o: AnyObject) -> Kept { if let k = kept.object(forKey: o) { return k }; let k = Kept(); kept.setObject(k, forKey: o); return k }
extension UINavigationBar {
    /// Where its items stand in the bar of a Mac's window
    @_foreign public nonisolated enum NSToolbarSection: Int, Sendable { case none, sidebar, supplementary, content }
    public var currentNSToolbarSection: NSToolbarSection { .none }
    public var behavioralStyle: UIBehavioralStyle { .pad }
    public var preferredBehavioralStyle: UIBehavioralStyle { get { own(self)["style"] as? UIBehavioralStyle ?? .automatic } set { own(self)["style"] = newValue } }
}
extension UISlider {
    public var behavioralStyle: UIBehavioralStyle { .pad }
    public var preferredBehavioralStyle: UIBehavioralStyle { get { own(self)["style"] as? UIBehavioralStyle ?? .automatic } set { own(self)["style"] = newValue } }
}
extension UIWindow {
    /// Of a window on a Mac
    public var canResizeToFitContent: Bool { get { own(self)["fits"] as? Bool ?? false } set { own(self)["fits"] = newValue } }
}
extension UIWindowScene.GeometryPreferences {
    public final class Mac: UIWindowScene.GeometryPreferences {
        public var systemFrame: CGRect?
        public override init() { super.init() }
        public init(systemFrame: CGRect) { self.systemFrame = systemFrame; super.init() }
    }
}
/// The place by which a window is carried, on a screen that has room for several
@MainActor @preconcurrency public final class UIWindowSceneDragInteraction: Interaction {
    public override init() { super.init() }
    public let gestureForFailureRelationships: UIGestureRecognizer = UIPanGestureRecognizer(target: nil, action: nil)
}
extension UIControl.Event {
    public static let applicationReserved = Self(rawValue: 0x0F00_0000), systemReserved = Self(rawValue: 0xF000_0000)
}
extension UIFont.Weight {
    public func symbolWeight() -> UIImage.SymbolWeight { (1...9).compactMap(UIImage.SymbolWeight.init).min { abs($0.fontWeight().rawValue - rawValue) < abs($1.fontWeight().rawValue - rawValue) }! }
}
extension UIFont.TextStyle { public var metrics: UIFontMetrics { UIFontMetrics(forTextStyle: self) } }
extension UIFontDescriptor {
    public typealias Class = Int
    public var matrix: CGAffineTransform { fontAttributes[.matrix] as? CGAffineTransform ?? .identity }
}
extension UIButton {
    public convenience init(frame: CGRect, primaryAction: UIAction?) { self.init(type: .system, primaryAction: primaryAction); self.frame = frame }
    public class func systemButton(with image: UIImage, target: Any?, action: Selector?) -> Self {
        let b = self.init(type: .system)
        b.setImage(image, for: .normal)
        if let action { b.addTarget(target, action: action, for: .touchUpInside) }
        b.sizeToFit()
        return b
    }
}
extension UIImage {
    /// What a picture like this one is drawn with
    public var imageRendererFormat: UIGraphicsImageRendererFormat {
        let f = UIGraphicsImageRendererFormat()
        f.scale = scale
        f.opaque = cgImage.map { [.none, .noneSkipFirst, .noneSkipLast].contains($0.alphaInfo) } ?? false
        return f
    }
}
extension UICollectionView { public typealias LayoutInteractiveTransitionCompletion = (Bool, Bool) -> Void }
/// How one symbol of a button becomes the next
@MainActor @preconcurrency public final class UISymbolContentTransition: NSObject, NSCopying {
    public let contentTransition: any ContentTransitionSymbolEffect & SymbolEffect, options: SymbolEffectOptions
    public init(_ t: any ContentTransitionSymbolEffect & SymbolEffect, options o: SymbolEffectOptions = .default) { (contentTransition, options) = (t, o); super.init() }
    public required init?(coder: NSCoder) { unready("how a symbol changes out of an archive") }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    func go(_ v: UIImageView, _ i: UIImage) { go(v, i, contentTransition) }
    private func go<T: ContentTransitionSymbolEffect & SymbolEffect>(_ v: UIImageView, _ i: UIImage, _ t: T) { v.setSymbolImage(i, contentTransition: t, options: options) }
}
@MainActor @preconcurrency public protocol UILayoutGuideAspectFitting: NSObjectProtocol { var aspectRatio: CGFloat { get set } }
/// The largest room of a shape in the middle of what is free
@MainActor @preconcurrency final class ShapedGuide: UILayoutGuide, UILayoutGuideAspectFitting {
    var aspectRatio: CGFloat = 1 { didSet { owningView?.setNeedsLayout() } }
    fileprivate func insets(_ v: UIView) -> UIEdgeInsets {
        let s = v.safeAreaInsets, r = v.bounds.inset(by: s), k = max(0.0001, aspectRatio), w = min(r.width, r.height * k), h = w / k
        return UIEdgeInsets(top: s.top + (r.height - h) / 2, left: s.left + (r.width - w) / 2, bottom: s.bottom + (r.height - h) / 2, right: s.right + (r.width - w) / 2)
    }
}
extension UIWindow { public var safeAreaAspectFitLayoutGuide: any UILayoutGuide & UILayoutGuideAspectFitting { guide("UIWindowSafeAreaAspectFitLayoutGuide", of: ShapedGuide.self) { ($0 as? UIWindow).map { ($0.safeAreaAspectFitLayoutGuide as! ShapedGuide).insets($0) } ?? .zero } as! ShapedGuide } }
extension UIPasteboard { public static let typeAutomatic = "com.apple.uikit.type-automatic" }
extension NSLayoutConstraint { public var shouldBeArchived: Bool { get { own(self)["archived"] as? Bool ?? false } set { own(self)["archived"] = newValue } } }
extension UITableView {
    public var contentHuggingElements: UITableViewContentHuggingElements { get { [] } set { if !newValue.isEmpty { unready("headers that are only as wide as their words: contentHuggingElements") } } }
}
public struct UITableViewContentHuggingElements: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let sectionHeaders = Self(rawValue: 1) }
extension UIContextMenuInteraction {
    @_foreign("UIContextMenuInteractionAppearance") public nonisolated enum appearance: Int, Sendable { case unknown, rich, compact }
}

/// How high letters that are larger than others of their font have it
@_foreign public nonisolated enum UILetterformAwareSizingRule: Int, Sendable { case typographic, oversize }
@MainActor @preconcurrency public protocol UILetterformAwareAdjusting: NSObjectProtocol { var sizingRule: UILetterformAwareSizingRule { get set } }
extension UILetterformAwareAdjusting {
    public var sizingRule: UILetterformAwareSizingRule { get { .typographic } set { if newValue == .oversize { unready("room for letters that are larger than their line: sizingRule") } } }
}
extension UILabel: UILetterformAwareAdjusting {}
extension UITextField: UILetterformAwareAdjusting {}
extension UITextView: UILetterformAwareAdjusting {}

// MARK: What a provider is told of a place, and what is made of it

@MainActor @preconcurrency public protocol UIItemProviderPresentationSizeProviding: NSObjectProtocol { var preferredPresentationSizeForItemProvider: CGSize { get } }
public protocol UIItemProviderReadingAugmentationProviding: NSObjectProtocol {
    static var additionalLeadingReadableTypeIdentifiersForItemProvider: [String] { get }
    static var additionalTrailingReadableTypeIdentifiersForItemProvider: [String] { get }
    static func object(withItemProviderData data: Data, typeIdentifier: String, requestedClass: AnyClass) throws -> Any
}
public protocol UIItemProviderReadingAugmentationDesignating: NSItemProviderReading { static var _wantsAugmentation: Bool { get } }

/// A video with handles at its ends, to make it shorter
@MainActor @preconcurrency public protocol UIVideoEditorControllerDelegate: NSObjectProtocol {
    func videoEditorController(_ editor: UIVideoEditorController, didSaveEditedVideoToPath editedVideoPath: String)
    func videoEditorController(_ editor: UIVideoEditorController, didFailWithError error: any Error)
    func videoEditorControllerDidCancel(_ editor: UIVideoEditorController)
}
extension UIVideoEditorControllerDelegate {
    public func videoEditorController(_ editor: UIVideoEditorController, didSaveEditedVideoToPath editedVideoPath: String) {}
    public func videoEditorController(_ editor: UIVideoEditorController, didFailWithError error: any Error) {}
    public func videoEditorControllerDidCancel(_ editor: UIVideoEditorController) {}
}
@MainActor @preconcurrency open class UIVideoEditorController: UINavigationController {
    /// An app that asks goes on without it.
    public class func canEditVideo(atPath: String) -> Bool { false }
    open var videoPath = "", videoMaximumDuration: TimeInterval = 600, videoQuality = UIImagePickerController.QualityType.typeMedium
    open override func viewDidLoad() { super.viewDidLoad(); unready("the screen that makes a video shorter: UIVideoEditorController") as Void }
}

/// The ground of a popover of an app's own, and its arrow
@MainActor @preconcurrency public protocol UIPopoverBackgroundViewMethods { static func arrowBase() -> CGFloat; static func contentViewInsets() -> UIEdgeInsets; static func arrowHeight() -> CGFloat }
@MainActor @preconcurrency open class UIPopoverBackgroundView: UIView, UIPopoverBackgroundViewMethods {
    private func unsaid(_ n: String) -> Never { preconditionFailure("*** Terminating app due to uncaught exception 'NSInternalInconsistencyException', reason: '\(type(of: self)) must override \(n)'") }
    open var arrowOffset: CGFloat { get { unsaid("arrowOffset") } set { unsaid("arrowOffset") } }
    open var arrowDirection: UIPopoverArrowDirection { get { unsaid("arrowDirection") } set { unsaid("arrowDirection") } }
    open class var wantsDefaultContentAppearance: Bool { true }
    open class func arrowBase() -> CGFloat { 0 }
    open class func arrowHeight() -> CGFloat { 0 }
    open class func contentViewInsets() -> UIEdgeInsets { .zero }
}
extension UIPopoverArrowDirection { public static let unknown = Self(rawValue: .max) }
extension UIImagePickerController {
    /// Of a camera, which this phone doesn't have: an app that asks for one has ended before.
    public var cameraViewTransform: CGAffineTransform { get { .identity } set {} }
}
@MainActor @preconcurrency public protocol NSExtensionRequestHandling: NSObjectProtocol { func beginRequest(with context: NSExtensionContext) }

extension CTTextAlignment {
    public init(_ a: NSTextAlignment) { self = switch a { case .left: .left; case .center: .center; case .right: .right; case .justified: .justified; default: .natural } }
}
@MainActor @preconcurrency public protocol UILookToDictateCapable: NSObjectProtocol { var isLookToDictateEnabled: Bool { get set } }
extension UISearchBar: UILookToDictateCapable {}
