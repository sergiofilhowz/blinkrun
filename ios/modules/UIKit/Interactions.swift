import CoreGraphics

@MainActor @preconcurrency public protocol UIInteraction: NSObjectProtocol { var view: UIView? { get }; func willMove(to view: UIView?); func didMove(to view: UIView?) }
@MainActor @preconcurrency open class Interaction: NSObject, UIInteraction { public internal(set) weak var view: UIView?; open func willMove(to v: UIView?) {}; open func didMove(to v: UIView?) { view = v }; override init() { super.init() } }
@MainActor @preconcurrency public final class UISpringLoadedInteraction: Interaction {}

/// A word about something that a pointer rests on. A phone has no pointer.
@MainActor @preconcurrency public final class UIToolTipInteraction: Interaction {
    public weak var delegate: (any UIToolTipInteractionDelegate)?
    public var defaultToolTip: String?, isEnabled = true
    public init(defaultToolTip: String) { super.init(); self.defaultToolTip = defaultToolTip }
    public override init() { super.init() }
}
@MainActor @preconcurrency public final class UIToolTipConfiguration: NSObject {
    public let toolTip: String, sourceRect: CGRect?
    private init(_ t: String, _ r: CGRect?) { (toolTip, sourceRect) = (t, r) }
    public class func configuration(toolTip: String) -> UIToolTipConfiguration { UIToolTipConfiguration(toolTip, nil) }
    public class func configuration(toolTip: String, in rect: CGRect) -> UIToolTipConfiguration { UIToolTipConfiguration(toolTip, rect) }
    public convenience init(toolTip: String) { self.init(toolTip, nil) }
    public convenience init(toolTip: String, in rect: CGRect) { self.init(toolTip, rect) }
}
@MainActor @preconcurrency public protocol UIToolTipInteractionDelegate: NSObjectProtocol { func toolTipInteraction(_ i: UIToolTipInteraction, configurationAt p: CGPoint) -> UIToolTipConfiguration? }
extension UIToolTipInteractionDelegate { public func toolTipInteraction(_ i: UIToolTipInteraction, configurationAt p: CGPoint) -> UIToolTipConfiguration? { nil } }

// MARK: The pointer
@_foreign public nonisolated enum UIBehavioralStyle: UInt, Sendable { case automatic, pad, mac }
@MainActor @preconcurrency public class UIPointerEffect: NSObject, NSCopying {
    public let preview: UITargetedPreview
    public init(preview: UITargetedPreview) { self.preview = preview }
    public func copy(with zone: NSZone?) -> Any { self }
    public static func automatic(_ p: UITargetedPreview) -> UIPointerEffect { UIPointerEffect(preview: p) }
    public static func highlight(_ p: UITargetedPreview) -> UIPointerEffect { UIPointerHighlightEffect(preview: p) }
    public static func lift(_ p: UITargetedPreview) -> UIPointerEffect { UIPointerLiftEffect(preview: p) }
    public static func hover(_ p: UITargetedPreview, preferredTintMode t: TintMode = .overlay, prefersShadow: Bool = false, prefersScaledContent: Bool = true) -> UIPointerEffect { let e = UIPointerHoverEffect(preview: p); (e.preferredTintMode, e.prefersShadow, e.prefersScaledContent) = (t, prefersShadow, prefersScaledContent); return e }
    public nonisolated enum TintMode: Sendable { case none, overlay, underlay }
}
@MainActor @preconcurrency public final class UIPointerHighlightEffect: UIPointerEffect {}
@MainActor @preconcurrency public final class UIPointerLiftEffect: UIPointerEffect {}
@MainActor @preconcurrency public final class UIPointerHoverEffect: UIPointerEffect { public var preferredTintMode = TintMode.overlay, prefersShadow = false, prefersScaledContent = true }
@MainActor @preconcurrency public final class UIPointerRegion: NSObject { public let rect: CGRect, identifier: AnyHashable?; public var latchingAxes: UIAxis = []; public init(rect: CGRect, identifier: AnyHashable? = nil) { (self.rect, self.identifier) = (rect, identifier) } }
@MainActor @preconcurrency public final class UIPointerRegionRequest: NSObject { public let location: CGPoint, modifiers: UIKeyModifierFlags; public init(location: CGPoint, modifiers: UIKeyModifierFlags = []) { (self.location, self.modifiers) = (location, modifiers) } }
public enum UIPointerShape { case path(UIBezierPath), roundedRect(CGRect, radius: CGFloat = 8), verticalBeam(length: CGFloat), horizontalBeam(length: CGFloat); public static let defaultCornerRadius: CGFloat = 8 }
@MainActor @preconcurrency public final class UIPointerStyle: UIHoverStyle {
    public override func copy(with zone: NSZone? = nil) -> Any { let s = UIPointerStyle(form, axes, hides); (s.own, s.accessories) = (own, accessories); return s }
    private let form: UIPointerShape?, axes: UIAxis, hides: Bool
    private init(_ s: UIPointerShape?, _ a: UIAxis, _ h: Bool) { (form, axes, hides) = (s, a, h); super.init(effect: nil) }
    public convenience init(shape: UIPointerShape, constrainedAxes: UIAxis = []) { self.init(shape, constrainedAxes, false) }
    private var own: UIPointerEffect?
    public var accessories: [UIPointerAccessory] = []
    public convenience init(effect: UIPointerEffect, shape: UIPointerShape? = nil) { self.init(shape, [], false); own = effect }
    public class func hidden() -> UIPointerStyle { UIPointerStyle(nil, [], true) }
    public class func system() -> UIPointerStyle { UIPointerStyle(nil, [], false) }
}
@MainActor @preconcurrency public final class UIPointerAccessory: NSObject {
    public struct Position: Hashable, Sendable {
        public var offset: CGFloat, angle: CGFloat
        public static let defaultOffset: CGFloat = 14
        public init(offset: CGFloat, angle: CGFloat) { (self.offset, self.angle) = (offset, angle) }
        private static func at(_ n: CGFloat) -> Position { Position(offset: defaultOffset, angle: n * .pi / 4) }
        public static let top = at(0), topRight = at(1), right = at(2), bottomRight = at(3), bottom = at(4), bottomLeft = at(5), left = at(6), topLeft = at(7)
    }
    public let shape: UIPointerShape, position: Position
    public var orientationMatchesAngle = false
    public init(_ s: UIPointerShape, position: Position) { (shape, self.position) = (s, position) }
    public class func arrow(_ p: Position) -> UIPointerAccessory { let a = UIPointerAccessory(.path(UIBezierPath()), position: p); a.orientationMatchesAngle = true; return a }
}
@MainActor @preconcurrency public protocol UIPointerInteractionDelegate: NSObjectProtocol {
    func pointerInteraction(_ i: UIPointerInteraction, regionFor: UIPointerRegionRequest, defaultRegion: UIPointerRegion) -> UIPointerRegion?
    func pointerInteraction(_ i: UIPointerInteraction, styleFor: UIPointerRegion) -> UIPointerStyle?
    func pointerInteraction(_ i: UIPointerInteraction, willEnter r: UIPointerRegion, animator: any UIPointerInteractionAnimating)
    func pointerInteraction(_ i: UIPointerInteraction, willExit r: UIPointerRegion, animator: any UIPointerInteractionAnimating)
}
@MainActor @preconcurrency public protocol UIPointerInteractionAnimating: NSObjectProtocol { func addAnimations(_ f: @escaping () -> Void); func addCompletion(_ f: @escaping (Bool) -> Void) }
extension UIPointerInteractionDelegate {
    public func pointerInteraction(_ i: UIPointerInteraction, regionFor: UIPointerRegionRequest, defaultRegion: UIPointerRegion) -> UIPointerRegion? { defaultRegion }
    public func pointerInteraction(_ i: UIPointerInteraction, styleFor: UIPointerRegion) -> UIPointerStyle? { nil }
    public func pointerInteraction(_ i: UIPointerInteraction, willEnter r: UIPointerRegion, animator: any UIPointerInteractionAnimating) {}
    public func pointerInteraction(_ i: UIPointerInteraction, willExit r: UIPointerRegion, animator: any UIPointerInteractionAnimating) {}
}
@MainActor @preconcurrency public final class UIPointerInteraction: Interaction { public weak var delegate: (any UIPointerInteractionDelegate)?; public var isEnabled = true; public init(delegate: (any UIPointerInteractionDelegate)?) { self.delegate = delegate; super.init() }; public func invalidate() {} }

// MARK: The same in a text
@MainActor @preconcurrency public protocol UITextDraggable: UITextInput { var isTextDragActive: Bool { get }; var textDragOptions: UITextDragOptions { get set }; var textDragDelegate: (any UITextDragDelegate)? { get set }; var textDragInteraction: UIDragInteraction? { get } }
@MainActor @preconcurrency public protocol UITextDroppable: UITextInput, UITextPasteConfigurationSupporting { var isTextDropActive: Bool { get }; var textDropDelegate: (any UITextDropDelegate)? { get set }; var textDropInteraction: UIDropInteraction? { get } }
@_foreign public nonisolated struct UITextDragOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let stripTextColorFromPreviews = Self(rawValue: 1) }
/// Whether a text that nobody can write in takes words that are let go over it, and can be written in after that.
@_foreign public nonisolated enum UITextDropEditability: UInt, Sendable { case no, temporary, yes }
@MainActor @preconcurrency public protocol UITextDragRequest: NSObjectProtocol { var dragRange: UITextRange { get }; var suggestedItems: [UIDragItem] { get }; var existingItems: [UIDragItem] { get }; var isSelected: Bool { get }; var dragSession: any UIDragSession { get } }
@MainActor @preconcurrency public protocol UITextDropRequest: NSObjectProtocol { var dropPosition: UITextPosition { get }; var suggestedProposal: UITextDropProposal { get }; var isSameView: Bool { get }; var dropSession: any UIDropSession { get } }
@MainActor @preconcurrency public final class UITextDropProposal: UIDropProposal { @_foreign("UITextDropAction") public enum Action: Int, Sendable { case insert, replaceSelection, replaceAll }; @_foreign("UITextDropPerformer") public enum Performer: Int, Sendable { case view, delegate }; @_foreign("UITextDropProgressMode") public enum ProgressMode: UInt, Sendable { case system, custom }; public var dropProgressMode = ProgressMode.system, dropPerformer = Performer.view, dropAction = Action.insert, useFastSameViewOperations = false; override func another() -> UIDropProposal { let p = UITextDropProposal(operation: operation); (p.dropProgressMode, p.dropPerformer, p.dropAction, p.useFastSameViewOperations) = (dropProgressMode, dropPerformer, dropAction, useFastSameViewOperations); return p } }
@MainActor @preconcurrency public protocol UITextDragDelegate: NSObjectProtocol {
    func textDraggableView(_ v: UIView & UITextDraggable, itemsForDrag: any UITextDragRequest) -> [UIDragItem]
    func textDraggableView(_ v: UIView & UITextDraggable, dragPreviewForLiftingItem: UIDragItem, session: any UIDragSession) -> UITargetedDragPreview?
    func textDraggableView(_ v: UIView & UITextDraggable, willAnimateLiftWith: any UIDragAnimating, session: any UIDragSession)
    func textDraggableView(_ v: UIView & UITextDraggable, dragSessionWillBegin: any UIDragSession)
    func textDraggableView(_ v: UIView & UITextDraggable, dragSessionDidEnd: any UIDragSession, with: UIDropOperation)
}
extension UITextDragDelegate {
    public func textDraggableView(_ v: UIView & UITextDraggable, itemsForDrag r: any UITextDragRequest) -> [UIDragItem] { r.suggestedItems }
    public func textDraggableView(_ v: UIView & UITextDraggable, dragPreviewForLiftingItem: UIDragItem, session: any UIDragSession) -> UITargetedDragPreview? { nil }
    public func textDraggableView(_ v: UIView & UITextDraggable, willAnimateLiftWith: any UIDragAnimating, session: any UIDragSession) {}
    public func textDraggableView(_ v: UIView & UITextDraggable, dragSessionWillBegin: any UIDragSession) {}
    public func textDraggableView(_ v: UIView & UITextDraggable, dragSessionDidEnd: any UIDragSession, with: UIDropOperation) {}
}
@objc @MainActor @preconcurrency public protocol UITextDropDelegate: NSObjectProtocol {
    func textDroppableView(_ v: UIView & UITextDroppable, proposalForDrop: any UITextDropRequest) -> UITextDropProposal
    func textDroppableView(_ v: UIView & UITextDroppable, willBecomeEditableForDrop: any UITextDropRequest) -> UITextDropEditability
    func textDroppableView(_ v: UIView & UITextDroppable, willPerformDrop: any UITextDropRequest)
    func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidUpdate: any UIDropSession)
    @objc optional func textDroppableView(_ v: UIView & UITextDroppable, previewForDroppingAllItemsWithDefault: UITargetedDragPreview) -> UITargetedDragPreview?
    func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidEnter: any UIDropSession)
    func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidExit: any UIDropSession)
    func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidEnd: any UIDropSession)
}
extension UITextDropDelegate {
    public func textDroppableView(_ v: UIView & UITextDroppable, proposalForDrop r: any UITextDropRequest) -> UITextDropProposal { r.suggestedProposal }
    public func textDroppableView(_ v: UIView & UITextDroppable, willBecomeEditableForDrop: any UITextDropRequest) -> UITextDropEditability { .no }
    public func textDroppableView(_ v: UIView & UITextDroppable, willPerformDrop: any UITextDropRequest) {}
    public func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidUpdate: any UIDropSession) {}
    public func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidEnter: any UIDropSession) {}
    public func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidExit: any UIDropSession) {}
    public func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidEnd: any UIDropSession) {}
}
@MainActor @preconcurrency open class UIPasteConfiguration: NSObject, NSCopying, NSSecureCoding {
    public var acceptableTypeIdentifiers: [String]
    public func addTypeIdentifiers(forAccepting t: any NSItemProviderReading.Type) { acceptableTypeIdentifiers += t.readableTypeIdentifiersForItemProvider }
    public func addTypeIdentifiers<T>(forAccepting t: T.Type) where T: _ObjectiveCBridgeable, T._ObjectiveCType: NSItemProviderReading { addTypeIdentifiers(forAccepting: T._ObjectiveCType.self) }
    public override init() { acceptableTypeIdentifiers = []; super.init() }
    public init(acceptableTypeIdentifiers a: [String]) { acceptableTypeIdentifiers = a; super.init() }
    public convenience init(forAccepting t: any NSItemProviderReading.Type) { self.init(acceptableTypeIdentifiers: t.readableTypeIdentifiersForItemProvider) }
    public convenience init(typeIdentifiersForAcceptingClass t: any NSItemProviderReading.Type) { self.init(forAccepting: t) }
    public func addAcceptableTypeIdentifiers(_ a: [String]) { acceptableTypeIdentifiers += a }
    public nonisolated class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { acceptableTypeIdentifiers = c.decodeObject(of: [NSArray.self, NSString.self], forKey: "acceptableTypeIdentifiers") as? [String] ?? []; super.init() }
    public func encode(with c: NSCoder) { c.encode(acceptableTypeIdentifiers as NSArray, forKey: "acceptableTypeIdentifiers") }
    public func copy(with zone: NSZone? = nil) -> Any { UIPasteConfiguration(acceptableTypeIdentifiers: acceptableTypeIdentifiers) }
}
@MainActor @preconcurrency public protocol UIPasteConfigurationSupporting: NSObjectProtocol { var pasteConfiguration: UIPasteConfiguration? { get set } }
@MainActor @preconcurrency public protocol UITextPasteConfigurationSupporting: UIPasteConfigurationSupporting { var pasteDelegate: (any UITextPasteDelegate)? { get set } }
@MainActor @preconcurrency public protocol UITextPasteItem: NSObjectProtocol { var itemProvider: NSItemProvider { get }; var localObject: Any? { get }; var defaultAttributes: [NSAttributedString.Key: Any] { get }; func setResult(string: String); func setResult(attributedString: NSAttributedString); func setResult(attachment: NSTextAttachment); func setNoResult(); func setDefaultResult() }
@objc @MainActor @preconcurrency public protocol UITextPasteDelegate: NSObjectProtocol {
    func textPasteConfigurationSupporting(_ s: any UITextPasteConfigurationSupporting, transform: any UITextPasteItem)
    func textPasteConfigurationSupporting(_ s: any UITextPasteConfigurationSupporting, combineItemAttributedStrings: [NSAttributedString], for: UITextRange) -> NSAttributedString
    @objc optional func textPasteConfigurationSupporting(_ s: any UITextPasteConfigurationSupporting, performPasteOf: NSAttributedString, to: UITextRange) -> UITextRange
    func textPasteConfigurationSupporting(_ s: any UITextPasteConfigurationSupporting, shouldAnimatePasteOf: NSAttributedString, to: UITextRange) -> Bool
}
extension UITextPasteDelegate {
    public func textPasteConfigurationSupporting(_ s: any UITextPasteConfigurationSupporting, transform i: any UITextPasteItem) { i.setDefaultResult() }
    public func textPasteConfigurationSupporting(_ s: any UITextPasteConfigurationSupporting, combineItemAttributedStrings all: [NSAttributedString], for: UITextRange) -> NSAttributedString { all.reduce(into: NSMutableAttributedString()) { $0.append($1) } }
    public func textPasteConfigurationSupporting(_ s: any UITextPasteConfigurationSupporting, shouldAnimatePasteOf: NSAttributedString, to: UITextRange) -> Bool { true }
}

// MARK: Menus on a hold
@_foreign public nonisolated enum UIEditMenuArrowDirection: Int, Sendable { case automatic, up, down, left, right }
@MainActor @preconcurrency public final class UIEditMenuConfiguration: NSObject {
    public let identifier: AnyHashable, sourcePoint: CGPoint
    /// Where an arrow would be if it had one: with one that points down the menu is over what it is for.
    public var preferredArrowDirection = UIEditMenuArrowDirection.automatic
    public init(identifier: AnyHashable?, sourcePoint: CGPoint) { (self.identifier, self.sourcePoint) = (identifier ?? AnyHashable(UUID()), sourcePoint) }
}
@MainActor @preconcurrency public protocol UIEditMenuInteractionAnimating: NSObjectProtocol { func addCompletion(_ c: @escaping () -> Void); func addAnimations(_ a: @escaping () -> Void) }
/// What an app wants done along with a menu that comes or goes, and after it: both at once, since an edit menu is there without a way.
final class EditMoves: NSObject, UIEditMenuInteractionAnimating {
    private var along: [() -> Void] = [], after: [() -> Void] = []
    func addAnimations(_ a: @escaping () -> Void) { along.append(a) }
    func addCompletion(_ c: @escaping () -> Void) { after.append(c) }
    func go() { for f in along + after { f() } }
    static func tell(_ who: (EditMoves) -> Void) { let m = EditMoves(); who(m); m.go() }
}
@MainActor @preconcurrency public protocol UIEditMenuInteractionDelegate: NSObjectProtocol {
    func editMenuInteraction(_ i: UIEditMenuInteraction, menuFor: UIEditMenuConfiguration, suggestedActions: [UIMenuElement]) -> UIMenu?
    func editMenuInteraction(_ i: UIEditMenuInteraction, targetRectFor: UIEditMenuConfiguration) -> CGRect
    func editMenuInteraction(_ i: UIEditMenuInteraction, willPresentMenuFor: UIEditMenuConfiguration, animator: any UIEditMenuInteractionAnimating)
    func editMenuInteraction(_ i: UIEditMenuInteraction, willDismissMenuFor: UIEditMenuConfiguration, animator: any UIEditMenuInteractionAnimating)
}
extension UIEditMenuInteractionDelegate {
    public func editMenuInteraction(_ i: UIEditMenuInteraction, menuFor: UIEditMenuConfiguration, suggestedActions a: [UIMenuElement]) -> UIMenu? { UIMenu(children: a) }
    public func editMenuInteraction(_ i: UIEditMenuInteraction, targetRectFor: UIEditMenuConfiguration) -> CGRect { .null }
    public func editMenuInteraction(_ i: UIEditMenuInteraction, willPresentMenuFor: UIEditMenuConfiguration, animator: any UIEditMenuInteractionAnimating) {}
    public func editMenuInteraction(_ i: UIEditMenuInteraction, willDismissMenuFor: UIEditMenuConfiguration, animator: any UIEditMenuInteractionAnimating) {}
}
@MainActor @preconcurrency public final class UIEditMenuInteraction: Interaction {
    public weak var delegate: (any UIEditMenuInteractionDelegate)?
    /// The menu that is open: what the person would see.
    public private(set) var open: UIMenu?
    public init(delegate: (any UIEditMenuInteractionDelegate)?) { self.delegate = delegate; super.init() }
    public func presentEditMenu(with c: UIEditMenuConfiguration) {
        config = c
        guard let view else { return }
        let usual = Self.usual(view)
        open = delegate?.editMenuInteraction(self, menuFor: c, suggestedActions: usual) ?? UIMenu(children: usual)
        guard let open, !open.children.isEmpty else { return }
        let r = delegate?.editMenuInteraction(self, targetRectFor: c) ?? .null, comes = EditMoves()
        delegate?.editMenuInteraction(self, willPresentMenuFor: c, animator: comes)
        defer { comes.go() }
        Menus.words(open, at: r.isNull ? CGRect(origin: c.sourcePoint, size: .zero) : r, of: view, by: view, over: c.preferredArrowDirection == .down ? true : c.preferredArrowDirection == .up ? false : nil) { [weak self] in
            guard let self else { return }
            self.open = nil
            EditMoves.tell { self.delegate?.editMenuInteraction(self, willDismissMenuFor: c, animator: $0) }
        }
    }
    /// What the system suggests by itself: all that it knows and that somebody from this view on says to be able to do
    private static func usual(_ v: UIView) -> [UIMenuElement] {
        func can(_ all: (String, String, String)...) -> [UIMenuElement] {
            all.compactMap { title, symbol, name in v.target(forAction: Selector(name), withSender: nil) == nil ? nil : UICommand(title: title, image: UIImage(systemName: symbol), action: Selector(name)) }
        }
        let edits = can((String(system: "Cut"), "scissors", "cut:"), (String(system: "Copy"), "doc.on.doc", "copy:"), (String(system: "Paste"), "doc.on.clipboard", "paste:"), (String(system: "Delete"), "trash", "delete:"),
            (String(system: "Select"), "character.cursor.ibeam", "select:"), (String(system: "Select All"), "character.textbox", "selectAll:"))
        let styles = can((String(system: "Bold"), "bold", "toggleBoldface:"), (String(system: "Italic"), "italic", "toggleItalics:"), (String(system: "Underline"), "underline", "toggleUnderline:"))
        // In other languages these aren't known yet.
        let inside = Bundle.main.preferredLocalizations.first?.hasPrefix("en") != false ? styles : [UIDeferredMenuElement { _ in unready("bold and italic words in a menu, in this language") as Void }]
        return Menus.inline([edits, styles.isEmpty ? [] : [UIMenu(title: String(system: "Format"), image: UIImage(systemName: "bold.italic.underline"), children: inside)]])
    }
    public func dismissMenu() { if open != nil { Menus.close() }; open = nil }
    private var config: UIEditMenuConfiguration?
    public func reloadVisibleMenu() { if let config, open != nil { presentEditMenu(with: config) } }
    public func updateVisibleMenuPosition(animated: Bool) { reloadVisibleMenu() }
    public func location(in v: UIView?) -> CGPoint { .zero }
}
public typealias UIContextMenuContentPreviewProvider = () -> UIViewController?
public typealias UIContextMenuActionProvider = ([UIMenuElement]) -> UIMenu?
@MainActor @preconcurrency public final class UIContextMenuConfiguration: NSObject {
    @_foreign("UIContextMenuConfigurationElementOrder") public nonisolated enum ElementOrder: Int, Sendable { case automatic, priority, fixed }
    public var preferredMenuElementOrder = ElementOrder.automatic
    /// Whether keys choose by the first letters of what an element says: here as in every menu.
    public var allowsTypeSelect = true
    /// The number at what is lifted, where that is for several; one alone has none.
    public var badgeCount = 0
    public var secondaryItemIdentifiers: Set<AnyHashable> = []
    public let identifier: any NSCopying, previewProvider: (() -> UIViewController?)?, actionProvider: (([UIMenuElement]) -> UIMenu?)?
    public init(identifier: (any NSCopying)? = nil, previewProvider: (() -> UIViewController?)? = nil, actionProvider: (([UIMenuElement]) -> UIMenu?)? = nil) { (self.identifier, self.previewProvider, self.actionProvider) = (identifier ?? NSUUID(), previewProvider, actionProvider) }
}
@MainActor @preconcurrency public protocol UIContextMenuInteractionDelegate: NSObjectProtocol {
    func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation: CGPoint) -> UIContextMenuConfiguration?
    func contextMenuInteraction(_ i: UIContextMenuInteraction, willDisplayMenuFor: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?)
    func contextMenuInteraction(_ i: UIContextMenuInteraction, willEndFor: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?)
    func contextMenuInteraction(_ i: UIContextMenuInteraction, willPerformPreviewActionForMenuWith: UIContextMenuConfiguration, animator: any UIContextMenuInteractionCommitAnimating)
    func contextMenuInteraction(_ i: UIContextMenuInteraction, configuration: UIContextMenuConfiguration, highlightPreviewForItemWithIdentifier: any NSCopying) -> UITargetedPreview?
    func contextMenuInteraction(_ i: UIContextMenuInteraction, configuration: UIContextMenuConfiguration, dismissalPreviewForItemWithIdentifier: any NSCopying) -> UITargetedPreview?
    func contextMenuInteraction(_ i: UIContextMenuInteraction, previewForHighlightingMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview?
    func contextMenuInteraction(_ i: UIContextMenuInteraction, previewForDismissingMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview?
}
extension UIContextMenuInteractionDelegate {
    public func contextMenuInteraction(_ i: UIContextMenuInteraction, willDisplayMenuFor: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {}
    public func contextMenuInteraction(_ i: UIContextMenuInteraction, willEndFor: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) {}
    public func contextMenuInteraction(_ i: UIContextMenuInteraction, willPerformPreviewActionForMenuWith: UIContextMenuConfiguration, animator: any UIContextMenuInteractionCommitAnimating) {}
    // Who answers the older ones alone is asked those.
    public func contextMenuInteraction(_ i: UIContextMenuInteraction, configuration c: UIContextMenuConfiguration, highlightPreviewForItemWithIdentifier: any NSCopying) -> UITargetedPreview? { contextMenuInteraction(i, previewForHighlightingMenuWithConfiguration: c) }
    public func contextMenuInteraction(_ i: UIContextMenuInteraction, configuration c: UIContextMenuConfiguration, dismissalPreviewForItemWithIdentifier: any NSCopying) -> UITargetedPreview? { contextMenuInteraction(i, previewForDismissingMenuWithConfiguration: c) }
    public func contextMenuInteraction(_ i: UIContextMenuInteraction, previewForHighlightingMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
    public func contextMenuInteraction(_ i: UIContextMenuInteraction, previewForDismissingMenuWithConfiguration: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
}
@MainActor @preconcurrency public final class UIContextMenuInteraction: Interaction {
    public weak var delegate: (any UIContextMenuInteractionDelegate)?
    public init(delegate: any UIContextMenuInteractionDelegate) { self.delegate = delegate; super.init() }
    /// With what it is for lifted out of a blurred screen, as a phone always has it, or as a list beside a pointer
    public private(set) var menuAppearance: appearance { get { rows?.open != nil ? .rich : look } set { look = newValue } }
    private var look = appearance.unknown
    public func location(in view: UIView?) -> CGPoint { hold.location(in: view) }
    /// A button's own menu, that a long press opens too.
    private var own: (() -> UIMenu?)?
    init(own: @escaping () -> UIMenu?, _ d: (any UIContextMenuInteractionDelegate)? = nil) { (self.own, delegate) = (own, d); super.init() }
    /// That of all rows of a list, whose finger the list has
    private weak var rows: RowMenus?
    init(rows r: RowMenus, _ h: UILongPressGestureRecognizer) { rows = r; super.init(); hold = h; view = r.view }
    private lazy var hold: UILongPressGestureRecognizer = { let g = UILongPressGestureRecognizer(target: nil, action: nil); g.ear = { [weak self] in guard let self else { return }; if let takes { takes(hold) } else { held() } }; return g }()
    /// Who asks somebody else first what there is under the finger has it for itself, and says by `open` what comes of it.
    @_spi(Modules) public var takes: ((UILongPressGestureRecognizer) -> Void)?
    public override func willMove(to v: UIView?) { super.willMove(to: v); view?.removeGestureRecognizer(hold) }
    public override func didMove(to v: UIView?) { super.didMove(to: v); v?.addGestureRecognizer(hold) }
    private func held() {
        if hold.state == .began, let view, let m = own?() { return Menus.open(m, at: view.bounds, of: view, by: view, fixed: (view as? UIButton)?.preferredMenuElementOrder == .fixed) }
        if hold.state == .began, let view, let c = delegate?.contextMenuInteraction(self, configurationForMenuAtLocation: hold.location(in: view)) { open(c) }
    }
    @_spi(Modules) public func open(_ c: UIContextMenuConfiguration, _ usual: [UIMenuElement] = []) {
        guard let view else { return }
        // A page can stand there without a menu.
        let said = c.actionProvider?(usual), shown = c.shows()
        guard let m = said ?? (shown == nil ? nil : UIMenu()) else { return }
        // Apple's order: what is lifted, then that it comes.
        let lifted = delegate?.contextMenuInteraction(self, configuration: c, highlightPreviewForItemWithIdentifier: c.identifier) ?? .plain(view), moves = MenuMoves(shown)
        delegate?.contextMenuInteraction(self, willDisplayMenuFor: c, animator: moves)
        var performs: MenuMoves?
        let taps = { [weak self] in
            guard let self else { return }
            let moves = MenuMoves(shown)
            if shown != nil { moves.preferredCommitStyle = .pop }
            performs = moves
            delegate?.contextMenuInteraction(self, willPerformPreviewActionForMenuWith: c, animator: moves)
            Menus.close()
        }
        menuAppearance = .rich
        Menus.open(m, of: lifted, by: view, shown: shown.map { $0.onPlate(taps) }) { [weak self] in
            self?.menuAppearance = .unknown
            let ends = { @MainActor () -> Void in
                guard let self else { return }
                let moves = MenuMoves(shown)
                self.delegate?.contextMenuInteraction(self, willEndFor: c, animator: moves)
                performs?.go()
                moves.go()
                self.delegate?.contextMenuInteraction(self, configuration: c, dismissalPreviewForItemWithIdentifier: c.identifier)?.isBack(of: lifted)
            }
            if performs != nil { ends() } else { DispatchQueue.main.async { MainActor.assumeIsolated(ends) } }
        }
        moves.go()
        Menus.now?.taken = taps
    }
    public func dismissMenu() { if isOurs { Menus.close() } }
    /// Whether the menu that is open is of this interaction.
    private var isOurs: Bool { rows.map { $0.open != nil } ?? (view != nil && Menus.now?.who === view) }
    /// Another menu takes the place of the one that is open, or none does.
    public func updateVisibleMenu(_ f: (UIMenu) -> UIMenu) { if isOurs { Menus.now?.changes(f) } }
}

extension UIFocusSystem { public nonisolated static let didUpdateNotification = Notification.Name("UIFocusDidUpdateNotification"), movementDidFailNotification = Notification.Name("UIFocusMovementDidFailNotification"), focusUpdateContextUserInfoKey = "UIFocusUpdateContextKey", animationCoordinatorUserInfoKey = "UIFocusUpdateAnimationCoordinatorKey" }
