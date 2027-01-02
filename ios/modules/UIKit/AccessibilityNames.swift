import CoreGraphics
import Foundation

// What an app says for readers of the screen beyond its elements: rotors, tables, guided access and places that something can be dropped at.
// VoiceOver doesn't run here, so nobody asks for it but a test.

@MainActor @preconcurrency open class UIAccessibilityCustomRotor: NSObject {
    public typealias Search = (UIAccessibilityCustomRotorSearchPredicate) -> UIAccessibilityCustomRotorItemResult?
    @_foreign public nonisolated enum Direction: Int, Sendable { case previous, next }
    @_foreign("UIAccessibilityCustomSystemRotorType") public nonisolated enum SystemRotorType: Int, Sendable { case none, link, visitedLink, heading, headingLevel1, headingLevel2, headingLevel3, headingLevel4, headingLevel5, headingLevel6, boldText, italicText, underlineText, misspelledWord, image, textField, table, list, landmark }
    open var attributedName: NSAttributedString, itemSearchBlock: Search
    open var name: String { get { attributedName.string } set { attributedName = NSAttributedString(string: newValue) } }
    public let systemRotorType: SystemRotorType
    public convenience init(name n: String, itemSearchBlock f: @escaping Search) { self.init(name: n, itemSearch: f) }
    public convenience init(attributedName n: NSAttributedString, itemSearchBlock f: @escaping Search) { self.init(attributedName: n, itemSearch: f) }
    public convenience init(systemType t: SystemRotorType, itemSearchBlock f: @escaping Search) { self.init(systemType: t, itemSearch: f) }
    public init(name n: String, itemSearch: @escaping Search) { (attributedName, itemSearchBlock, systemRotorType) = (NSAttributedString(string: n), itemSearch, .none); super.init() }
    public init(attributedName n: NSAttributedString, itemSearch: @escaping Search) { (attributedName, itemSearchBlock, systemRotorType) = (n, itemSearch, .none); super.init() }
    public init(systemType t: SystemRotorType, itemSearch: @escaping Search) { (attributedName, itemSearchBlock, systemRotorType) = (NSAttributedString(string: ""), itemSearch, t); super.init() }
}
@MainActor @preconcurrency open class UIAccessibilityCustomRotorItemResult: NSObject {
    open weak var targetElement: (any NSObjectProtocol)?
    open var targetRange: UITextRange?
    public init(targetElement e: any NSObjectProtocol, targetRange r: UITextRange?) { (targetElement, targetRange) = (e, r); super.init() }
}
@MainActor @preconcurrency open class UIAccessibilityCustomRotorSearchPredicate: NSObject {
    open var currentItem = UIAccessibilityCustomRotorItemResult(targetElement: NSObject(), targetRange: nil), searchDirection = UIAccessibilityCustomRotor.Direction.next
}

@MainActor @preconcurrency public protocol UIAccessibilityContainerDataTableCell: NSObjectProtocol { func accessibilityRowRange() -> NSRange; func accessibilityColumnRange() -> NSRange }
@MainActor @preconcurrency public protocol UIAccessibilityContainerDataTable: NSObjectProtocol {
    func accessibilityDataTableCellElement(forRow: Int, column: Int) -> (any UIAccessibilityContainerDataTableCell)?
    func accessibilityRowCount() -> Int
    func accessibilityColumnCount() -> Int
    func accessibilityHeaderElements(forRow: Int) -> [any UIAccessibilityContainerDataTableCell]?
    func accessibilityHeaderElements(forColumn: Int) -> [any UIAccessibilityContainerDataTableCell]?
}
extension UIAccessibilityContainerDataTable {
    public func accessibilityHeaderElements(forRow: Int) -> [any UIAccessibilityContainerDataTableCell]? { nil }
    public func accessibilityHeaderElements(forColumn: Int) -> [any UIAccessibilityContainerDataTableCell]? { nil }
}
/// Where something can be dragged from, or dropped
@MainActor @preconcurrency open class UIAccessibilityLocationDescriptor: NSObject {
    public let attributedName: NSAttributedString, point: CGPoint
    public private(set) weak var view: UIView?
    open var name: String { attributedName.string }
    public init(attributedName n: NSAttributedString, point p: CGPoint, in v: UIView) { (attributedName, point, view) = (n, p, v); super.init() }
    public convenience init(name n: String, point p: CGPoint, in v: UIView) { self.init(attributedName: NSAttributedString(string: n), point: p, in: v) }
    public convenience init(name n: String, view v: UIView) { self.init(name: n, point: CGPoint(x: v.bounds.midX, y: v.bounds.midY), in: v) }
}

@MainActor @preconcurrency public protocol UIAccessibilityContentSizeCategoryImageAdjusting: NSObjectProtocol { var adjustsImageSizeForAccessibilityContentSizeCategory: Bool { get set } }
extension UIImageView: UIAccessibilityContentSizeCategoryImageAdjusting {}
extension UIButton: UIAccessibilityContentSizeCategoryImageAdjusting {}
extension NSTextAttachment: UIAccessibilityContentSizeCategoryImageAdjusting {}
@MainActor @preconcurrency public protocol UIContentSizeCategoryAdjusting: NSObjectProtocol { var adjustsFontForContentSizeCategory: Bool { get set } }
extension UILabel: UIContentSizeCategoryAdjusting {}
extension UITextField: UIContentSizeCategoryAdjusting {}
extension UITextView: UIContentSizeCategoryAdjusting {}

/// What of an app somebody who watches over it can turn off
@MainActor @preconcurrency public protocol UIGuidedAccessRestrictionDelegate: NSObjectProtocol {
    var guidedAccessRestrictionIdentifiers: [String]? { get }
    func guidedAccessRestriction(withIdentifier: String, didChange: UIAccessibility.GuidedAccessRestrictionState)
    func textForGuidedAccessRestriction(withIdentifier: String) -> String?
    func detailTextForGuidedAccessRestriction(withIdentifier: String) -> String?
}
extension UIGuidedAccessRestrictionDelegate { public func detailTextForGuidedAccessRestriction(withIdentifier: String) -> String? { nil } }
@_foreign public nonisolated struct UIGuidedAccessAccessibilityFeature: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let voiceOver = Self(rawValue: 1), zoom = Self(rawValue: 2), assistiveTouch = Self(rawValue: 4), invertColors = Self(rawValue: 8), grayscaleDisplay = Self(rawValue: 16) }
extension UIAccessibility {
    @_foreign("UIGuidedAccessRestrictionState") public nonisolated enum GuidedAccessRestrictionState: Int, Sendable { case allow, deny }
    public static func guidedAccessRestrictionState(forIdentifier: String) -> GuidedAccessRestrictionState { .allow }
    /// Only a phone that somebody set up for it lets an app do this.
    public static func requestGuidedAccessSession(enabled: Bool, completionHandler: @escaping (Bool) -> Void) { DispatchQueue.main.async { completionHandler(false) } }
    public static func configureForGuidedAccess(features: UIGuidedAccessAccessibilityFeature, enabled: Bool, completionHandler: @escaping (Bool, (any Error)?) -> Void) { DispatchQueue.main.async { completionHandler(false, NSError(domain: "UIGuidedAccessErrorDomain", code: 0)) } }
}
extension UIImage {
    /// As large as it is with the largest sizes of text, where whoever shows it lets it grow: by as much as lines do, to whole points. Signs go by the text anyway.
    func grown(_ t: UITraitCollection) -> UIImage {
        guard t.preferredContentSizeCategory.isAccessibilityCategory, symbolName == nil, size.width > 0, let c = cgImage else { return self }
        let k = UIFontMetrics.default.scaledValue(for: size.width, compatibleWith: t).rounded(.up) / size.width, i = UIImage(cgImage: c, scale: scale / k, orientation: imageOrientation)
        return renderingMode == .automatic ? i : i.withRenderingMode(renderingMode)
    }
}
