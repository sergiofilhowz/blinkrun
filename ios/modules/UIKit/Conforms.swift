// What Apple's types can be besides what they are: kept in an archive, copied, named as the place a popover comes from

import CoreGraphics

// MARK: Archives

// Nobody has asked for these yet: an app that keeps one is told so.

extension NSLayoutAnchor: NSCoding { @objc open func encode(with c: NSCoder) { unready("the edge of a view in an archive") } }
extension UIBarItem: NSCoding { @objc open func encode(with c: NSCoder) { unready("something of a bar in an archive") } }
extension UILayoutGuide: NSCoding { @objc open func encode(with c: NSCoder) { unready("a guide of a layout in an archive") } }
extension UIMotionEffect: NSCoding { @objc open func encode(with c: NSCoder) { unready("a motion effect in an archive") } }
extension UIKey: NSCoding { @objc open func encode(with c: NSCoder) { unready("a key in an archive") } }
extension UINavigationItem: NSCoding { @objc open func encode(with c: NSCoder) { unready("what a bar shows in an archive") } }
extension UIRegion: NSCoding { @objc open func encode(with c: NSCoder) { unready("a region in an archive") } }
extension UIViewController: NSCoding { @objc open func encode(with c: NSCoder) { unready("a controller in an archive") } }
extension UIMenuElement: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("an element of a menu in an archive") } }
extension UICommandAlternate: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a command in an archive") } }
extension UIMenuDisplayPreferences: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { c.encode(maximumNumberOfTitleLines, forKey: "maximumNumberOfTitleLines") } }
extension UIBarAppearance: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("how a bar looks in an archive") } }
extension UIBarButtonItemAppearance: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("how the buttons of a bar look in an archive") } }
extension UITabBarItemAppearance: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("how the tabs of a bar look in an archive") } }
extension UIVisualEffect: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("an effect in an archive") } }
extension UIPrinterDestination: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a printer's address in an archive") } }
extension UISceneActivationConditions: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a scene's conditions in an archive") } }
extension UISceneClosureConfirmation: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a question before a window closes in an archive") } }
extension NSLayoutManager: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a text layout in an archive") } }
extension NSTextContainer: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a text layout in an archive") } }
extension NSTextContentManager: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a text in an archive") } }
extension NSTextLayoutFragment: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a text layout in an archive") } }
extension NSTextLayoutManager: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a text layout in an archive") } }
extension NSTextLineFragment: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a text layout in an archive") } }
extension NSTextSelection: NSSecureCoding { @objc open class var supportsSecureCoding: Bool { true }; @objc open func encode(with c: NSCoder) { unready("a selection in an archive") } }
extension UIBarButtonItemGroup: NSCoding { public func encode(with c: NSCoder) { unready("a group of buttons in an archive") } }
extension UICubicTimingParameters: NSCoding { public func encode(with c: NSCoder) { unready("a curve of a motion in an archive") } }
extension UISpringTimingParameters: NSCoding { public func encode(with c: NSCoder) { unready("a curve of a motion in an archive") } }
extension UIActivityViewController.CollaborationModeRestriction: NSSecureCoding { public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { unready("a restriction of a collaboration in an archive") } }
extension UIImageAsset: NSSecureCoding { public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { unready("the looks of a picture in an archive") } }
extension UISceneConfiguration: NSSecureCoding { public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { unready("a scene's configuration in an archive") } }
extension UISceneSession: NSSecureCoding { public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { unready("a session of a scene in an archive") } }
extension UISymbolContentTransition: NSSecureCoding { public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { unready("how a symbol changes in an archive") } }
extension UIImage.Configuration: NSSecureCoding { @objc public class var supportsSecureCoding: Bool { true }; @objc public func encode(with c: NSCoder) { unready("how a picture is drawn in an archive") } }
extension UITextInputMode: NSSecureCoding { public static var supportsSecureCoding: Bool { true }; public func encode(with c: NSCoder) { c.encode(primaryLanguage, forKey: "primaryLanguage") } }

// MARK: Copies

extension UIAlertAction: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { let a = UIAlertAction(title: title, style: style, handler: handler); a.isEnabled = isEnabled; return a } }
extension UICollectionLayoutSectionOrthogonalScrollingProperties: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { let p = UICollectionLayoutSectionOrthogonalScrollingProperties(); (p.decelerationRate, p.bounce) = (decelerationRate, bounce); return p } }
extension UIDropProposal: NSCopying {
    /// One like it, of its own kind
    @objc func another() -> UIDropProposal { UIDropProposal(operation: operation) }
    public func copy(with zone: NSZone? = nil) -> Any { let p = another(); (p.isPrecise, p.prefersFullSizePreview) = (isPrecise, prefersFullSizePreview); return p }
}
extension UIDragPreview: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { UIDragPreview(view: view, parameters: parameters) } }
extension UIHoverStyle: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { let s = UIHoverStyle(effect: effect, shape: shape); s.isEnabled = isEnabled; return s } }
extension UIMotionEffect: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UIPointerAccessory: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { let a = UIPointerAccessory(shape, position: position); a.orientationMatchesAngle = orientationMatchesAngle; return a } }
extension UIPointerRegion: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { let r = UIPointerRegion(rect: rect, identifier: identifier); r.latchingAxes = latchingAxes; return r } }
extension UIMenuDisplayPreferences: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { let p = UIMenuDisplayPreferences(); p.maximumNumberOfTitleLines = maximumNumberOfTitleLines; return p } }
extension UITabBarItemAppearance: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { let a = UITabBarItemAppearance(); a.take(self); return a } }
extension UIViewController.Transition.ZoomOptions: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { let z = UIViewController.Transition.ZoomOptions(); (z.alignmentRectProvider, z.interactiveDismissShouldBegin, z.dimmingColor, z.dimmingVisualEffect) = (alignmentRectProvider, interactiveDismissShouldBegin, dimmingColor, dimmingVisualEffect); return z } }
/// One that goes as it does, with nothing to move yet
extension UIViewPropertyAnimator: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { let a = UIViewPropertyAnimator(duration: given, timingParameters: timingParameters ?? UICubicTimingParameters()); (a.isInterruptible, a.isUserInteractionEnabled, a.isManualHitTestingEnabled, a.scrubsLinearly, a.pausesOnCompletion, a.flushUpdates) = (isInterruptible, isUserInteractionEnabled, isManualHitTestingEnabled, scrubsLinearly, pausesOnCompletion, flushUpdates); return a } }
// Nothing of these changes: a copy is the same one.
extension NSLayoutAnchor: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension NSDataAsset: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { self } }
extension UIApplicationShortcutIcon: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UICommandAlternate: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UIPreviewTarget: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UITargetedPreview: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UIFocusEffect: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UIHinge: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { self } }
extension UIHingeInteraction.Update: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { self } }
extension UIKey: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UISceneClosureConfirmation: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UITabSidebarItem: NSCopying { @objc open func copy(with zone: NSZone? = nil) -> Any { self } }
extension UIWindowScene.Geometry: NSCopying { public func copy(with zone: NSZone? = nil) -> Any { self } }

// MARK: Where a popover comes from

extension UILayoutGuide: UIPopoverPresentationControllerSourceItem { public func frame(in v: UIView) -> CGRect? { owningView.flatMap { $0.window == nil ? nil : $0.convert(layoutFrame, to: v) } } }
extension UITabBarItem: UIPopoverPresentationControllerSourceItem { public func frame(in v: UIView) -> CGRect? { stand?.frame(in: v) } }
extension UITab: UIPopoverPresentationControllerSourceItem { public func frame(in v: UIView) -> CGRect? { item.frame(in: v) } }

// MARK: Words for a test

extension UITab: UIAccessibilityIdentification { public var accessibilityIdentifier: String? { get { item.accessibilityIdentifier } set { item.accessibilityIdentifier = newValue } } }

// MARK: In the order of their numbers

extension UILayoutPriority: Comparable { public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }
extension UIFont.Weight: Comparable { public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }
extension UIFont.Width: Comparable { public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }
extension UIBarButtonItemVisibilityPriority: Comparable { public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }

// MARK: Written down: numbers one after the other

private func numbers(_ d: any Decoder, _ n: Int) throws -> [CGFloat] { var c = try d.unkeyedContainer(); return try (0..<n).map { _ in try c.decode(CGFloat.self) } }
private func write(_ all: [CGFloat], _ e: any Encoder) throws { var c = e.unkeyedContainer(); for x in all { try c.encode(x) } }
extension UIEdgeInsets: Codable {
    public init(from d: any Decoder) throws { let n = try numbers(d, 4); self.init(top: n[0], left: n[1], bottom: n[2], right: n[3]) }
    public func encode(to e: any Encoder) throws { try write([top, left, bottom, right], e) }
}
extension NSDirectionalEdgeInsets: Codable {
    public init(from d: any Decoder) throws { let n = try numbers(d, 4); self.init(top: n[0], leading: n[1], bottom: n[2], trailing: n[3]) }
    public func encode(to e: any Encoder) throws { try write([top, leading, bottom, trailing], e) }
}
extension UIOffset: Codable {
    public init(from d: any Decoder) throws { let n = try numbers(d, 2); self.init(horizontal: n[0], vertical: n[1]) }
    public func encode(to e: any Encoder) throws { try write([horizontal, vertical], e) }
}
extension UIFloatRange: Codable {
    public init(from d: any Decoder) throws { let n = try numbers(d, 2); self.init(minimum: n[0], maximum: n[1]) }
    public func encode(to e: any Encoder) throws { try write([minimum, maximum], e) }
}

// MARK: Others

extension UIResponder: UIActivityItemsConfigurationProviding {}
extension UIViewController: NSExtensionRequestHandling { @objc open func beginRequest(with context: NSExtensionContext) {} }
extension UITextFormattingCoordinator: UIFontPickerViewControllerDelegate {}
extension UIDocument: UIUserActivityRestoring {}
extension UIPointerEffect: UIHoverEffect {}
extension UIImage: UIItemProviderPresentationSizeProviding { public var preferredPresentationSizeForItemProvider: CGSize { size } }
extension UIToolbar: UIBarPositioning { public var barPosition: UIBarPosition { (delegate as? any UIBarPositioningDelegate)?.position(for: self) ?? .any } }
/// How a search controller would come as a screen of its own, which no list or bar makes it do
extension UISearchController: UIViewControllerTransitioningDelegate, UIViewControllerAnimatedTransitioning {
    @objc open func transitionDuration(using c: (any UIViewControllerContextTransitioning)?) -> TimeInterval { unready("a search controller that moves itself") }
    @objc open func animateTransition(using c: any UIViewControllerContextTransitioning) { unready("a search controller that moves itself") }
}
/// What is dropped stands in a list before the app has it: places by what the app has, and by what is seen
extension UITableView: UIDataSourceTranslating {
    private func stands(_ s: Int) -> Int? { standing.flatMap { $0.section == s ? $0.row : nil } }
    public func presentationSectionIndex(forDataSourceSectionIndex s: Int) -> Int { s }
    public func dataSourceSectionIndex(forPresentationSectionIndex s: Int) -> Int { s }
    public func presentationIndexPath(forDataSourceIndexPath i: IndexPath?) -> IndexPath? { i.map { i in stands(i.section).map { i.row >= $0 } == true ? IndexPath(row: i.row + 1, section: i.section) : i } }
    public func dataSourceIndexPath(forPresentationIndexPath i: IndexPath?) -> IndexPath? {
        guard let i, let at = stands(i.section) else { return i }
        return i.row == at ? nil : i.row > at ? IndexPath(row: i.row - 1, section: i.section) : i
    }
    public func performUsingPresentationValues(_ f: () -> Void) { if standing != nil { unready("a table asked by the places that are seen while something is dropped") }; f() }
}
extension UICollectionView: UIDataSourceTranslating {
    public func presentationSectionIndex(forDataSourceSectionIndex s: Int) -> Int { s }
    public func dataSourceSectionIndex(forPresentationSectionIndex s: Int) -> Int { s }
    public func presentationIndexPath(forDataSourceIndexPath i: IndexPath?) -> IndexPath? { i.map { i in ghost.map { i.section == $0.at.section && i.item >= $0.at.item } == true ? IndexPath(item: i.item + 1, section: i.section) : i } }
    public func dataSourceIndexPath(forPresentationIndexPath i: IndexPath?) -> IndexPath? {
        guard let i, let at = ghost?.at, at.section == i.section else { return i }
        return i.item == at.item ? nil : i.item > at.item ? IndexPath(item: i.item - 1, section: i.section) : i
    }
    public func performUsingPresentationValues(_ f: () -> Void) { if ghost != nil { unready("a collection asked by the places that are seen while something is dropped") }; f() }
}
