import CoreGraphics
import Foundation

// What an app says of a view for who can't see it, beyond its name: most views have nothing of it. Each of these may be said by a closure
// too, which is asked each time; it goes before what was said without one.
// A test finds the elements, what hides others, actions, places and words. Only VoiceOver, Voice Control and braille hear the rest, which a phone
// shows nothing of: rotors, language, kind of text, containers, grouping, headers, navigation, expanded, drag and drop points, other names.

@MainActor public typealias AXStringReturnBlock = () -> String?
@MainActor public typealias AXAttributedStringReturnBlock = () -> NSAttributedString?
@MainActor public typealias AXStringArrayReturnBlock = () -> [String]?
@MainActor public typealias AXAttributedStringArrayReturnBlock = () -> [NSAttributedString]?
@MainActor public typealias AXArrayReturnBlock = () -> [Any]?
@MainActor public typealias AXObjectReturnBlock = () -> Any?
@MainActor public typealias AXBoolReturnBlock = () -> Bool
@MainActor public typealias AXVoidReturnBlock = () -> Void
@MainActor public typealias AXRectReturnBlock = () -> CGRect
@MainActor public typealias AXPointReturnBlock = () -> CGPoint
@MainActor public typealias AXPathReturnBlock = () -> UIBezierPath?
@MainActor public typealias AXTraitsReturnBlock = () -> UIAccessibilityTraits
@MainActor public typealias AXContainerTypeReturnBlock = () -> UIAccessibilityContainerType
@MainActor public typealias AXNavigationStyleReturnBlock = () -> UIAccessibilityNavigationStyle
@MainActor public typealias AXTextualContextReturnBlock = () -> UIAccessibilityTextualContext?
@MainActor public typealias AXCustomActionsReturnBlock = () -> [UIAccessibilityCustomAction]?
@MainActor public typealias AXCustomRotorsReturnBlock = () -> [UIAccessibilityCustomRotor]?
@MainActor public typealias AXUITextInputReturnBlock = () -> (any UITextInput)?
extension UIAccessibility { @_foreign("UIAccessibilityExpandedStatus") public nonisolated enum ExpandedStatus: Int, Sendable { case unsupported, expanded, collapsed } }

@MainActor final class Heard {
    var elements: [Any]? = nil, elementsBlock: AXArrayReturnBlock?
    var elementsHidden: Bool = false, elementsHiddenBlock: AXBoolReturnBlock?
    var viewIsModal: Bool = false, viewIsModalBlock: AXBoolReturnBlock?
    var shouldGroupAccessibilityChildren: Bool = false, shouldGroupAccessibilityChildrenBlock: AXBoolReturnBlock?
    var customActions: [UIAccessibilityCustomAction]? = nil, customActionsBlock: AXCustomActionsReturnBlock?
    var customRotors: [UIAccessibilityCustomRotor]? = nil, customRotorsBlock: AXCustomRotorsReturnBlock?
    var path: UIBezierPath? = nil, pathBlock: AXPathReturnBlock?
    var containerType: UIAccessibilityContainerType = .none, containerTypeBlock: AXContainerTypeReturnBlock?
    var language: String? = nil, languageBlock: AXStringReturnBlock?
    var userInputLabels: [String]! = nil, userInputLabelsBlock: AXStringArrayReturnBlock?
    var respondsToUserInteraction: Bool = true, respondsToUserInteractionBlock: AXBoolReturnBlock?
    var textualContext: UIAccessibilityTextualContext? = nil, textualContextBlock: AXTextualContextReturnBlock?
    var navigationStyle: UIAccessibilityNavigationStyle = .automatic, navigationStyleBlock: AXNavigationStyleReturnBlock?
    var headerElements: [Any]? = nil, headerElementsBlock: AXArrayReturnBlock?
    var expandedStatus: UIAccessibility.ExpandedStatus = .unsupported, expandedStatusBlock: (@MainActor @Sendable () -> UIAccessibility.ExpandedStatus)?
    var nextTextNavigationElement: Any? = nil, nextTextNavigationElementBlock: AXObjectReturnBlock?
    var previousTextNavigationElement: Any? = nil, previousTextNavigationElementBlock: AXObjectReturnBlock?
    var automationElements: [Any]? = nil, automationElementsBlock: AXArrayReturnBlock?
    var dragSourceDescriptors: [UIAccessibilityLocationDescriptor]? = nil
    var dropPointDescriptors: [UIAccessibilityLocationDescriptor]? = nil
    var ignoresInvertColors: Bool = false
    var frame: CGRect?, activationPoint: CGPoint?, textInputBlock: AXUITextInputReturnBlock?
    weak var textInput: (any UITextInput)?
    var isAccessibilityElementBlock: AXBoolReturnBlock?
    var labelBlock: AXStringReturnBlock?
    var valueBlock: AXStringReturnBlock?
    var hintBlock: AXStringReturnBlock?
    var identifierBlock: AXStringReturnBlock?
    var traitsBlock: AXTraitsReturnBlock?
    var attributedLabelBlock: AXAttributedStringReturnBlock?
    var attributedValueBlock: AXAttributedStringReturnBlock?
    var attributedHintBlock: AXAttributedStringReturnBlock?
    var attributedUserInputLabelsBlock: AXAttributedStringArrayReturnBlock?
    var frameBlock: AXRectReturnBlock?
    var activationPointBlock: AXPointReturnBlock?
    var activateBlock: AXBoolReturnBlock?
    var incrementBlock: AXVoidReturnBlock?
    var decrementBlock: AXVoidReturnBlock?
    var performEscapeBlock: AXBoolReturnBlock?
    var magicTapBlock: AXBoolReturnBlock?
}
/// Every object of an app may be asked, and told; one that is no view keeps it beside itself.
extension NSObjectProtocol {
    @MainActor private var hearing: Heard? { (self as? UIResponder)?.hearing ?? Told.of(self)?.more }
    @MainActor private func hears<T>(_ k: ReferenceWritableKeyPath<Heard, T>, _ v: T) {
        if let r = self as? UIResponder { return r.hears(k, v) }
        Told.say(self) { t in
            if t.more == nil { t.more = Heard() }
            t.more![keyPath: k] = v
        }
    }
    @MainActor public var shouldGroupAccessibilityChildren: Bool { get { (self as? UIResponder)?.shouldGroupAccessibilityChildren ?? hearing?.shouldGroupAccessibilityChildren ?? false } set { if let r = self as? UIResponder { r.shouldGroupAccessibilityChildren = newValue } else { hears(\.shouldGroupAccessibilityChildren, newValue) } } }
    @MainActor public var accessibilityCustomRotors: [UIAccessibilityCustomRotor]? { get { (self as? UIResponder)?.accessibilityCustomRotors ?? hearing?.customRotors } set { if let r = self as? UIResponder { r.accessibilityCustomRotors = newValue } else { hears(\.customRotors, newValue) } } }
    @MainActor public var accessibilityPath: UIBezierPath? { get { (self as? UIResponder)?.accessibilityPath ?? hearing?.path } set { if let r = self as? UIResponder { r.accessibilityPath = newValue } else { hears(\.path, newValue) } } }
    @MainActor public var accessibilityLanguage: String? { get { (self as? UIResponder)?.accessibilityLanguage ?? hearing?.language } set { if let r = self as? UIResponder { r.accessibilityLanguage = newValue } else { hears(\.language, newValue) } } }
    @MainActor public var accessibilityUserInputLabels: [String]! { get { (self as? UIResponder)?.accessibilityUserInputLabels ?? hearing?.userInputLabels } set { if let r = self as? UIResponder { r.accessibilityUserInputLabels = newValue } else { hears(\.userInputLabels, newValue) } } }
    @MainActor public var accessibilityTextualContext: UIAccessibilityTextualContext? { get { (self as? UIResponder)?.accessibilityTextualContext ?? hearing?.textualContext } set { if let r = self as? UIResponder { r.accessibilityTextualContext = newValue } else { hears(\.textualContext, newValue) } } }
    @MainActor public var accessibilityNavigationStyle: UIAccessibilityNavigationStyle { get { if let r = self as? UIResponder { return r.accessibilityNavigationStyle }; return hearing?.navigationStyleBlock?() ?? hearing?.navigationStyle ?? .automatic } set { if let r = self as? UIResponder { r.accessibilityNavigationStyle = newValue } else { hears(\.navigationStyle, newValue) } } }
    @MainActor public var accessibilityHeaderElements: [Any]? { get { if let r = self as? UIResponder { return r.accessibilityHeaderElements }; return hearing?.headerElementsBlock?() ?? hearing?.headerElements } set { if let r = self as? UIResponder { r.accessibilityHeaderElements = newValue } else { hears(\.headerElements, newValue) } } }
    @MainActor public var accessibilityExpandedStatus: UIAccessibility.ExpandedStatus { get { if let r = self as? UIResponder { return r.accessibilityExpandedStatus }; return hearing?.expandedStatusBlock?() ?? hearing?.expandedStatus ?? .unsupported } set { if let r = self as? UIResponder { r.accessibilityExpandedStatus = newValue } else { hears(\.expandedStatus, newValue) } } }
    @MainActor public var accessibilityNextTextNavigationElement: Any? { get { if let r = self as? UIResponder { return r.accessibilityNextTextNavigationElement }; return hearing?.nextTextNavigationElementBlock?() ?? hearing?.nextTextNavigationElement } set { if let r = self as? UIResponder { r.accessibilityNextTextNavigationElement = newValue } else { hears(\.nextTextNavigationElement, newValue) } } }
    @MainActor public var accessibilityPreviousTextNavigationElement: Any? { get { if let r = self as? UIResponder { return r.accessibilityPreviousTextNavigationElement }; return hearing?.previousTextNavigationElementBlock?() ?? hearing?.previousTextNavigationElement } set { if let r = self as? UIResponder { r.accessibilityPreviousTextNavigationElement = newValue } else { hears(\.previousTextNavigationElement, newValue) } } }
    @MainActor public var automationElements: [Any]? { get { if let r = self as? UIResponder { return r.automationElements }; return hearing?.automationElementsBlock?() ?? hearing?.automationElements } set { if let r = self as? UIResponder { r.automationElements = newValue } else { hears(\.automationElements, newValue) } } }
    @MainActor public var accessibilityDragSourceDescriptors: [UIAccessibilityLocationDescriptor]? { get { if let r = self as? UIResponder { return r.accessibilityDragSourceDescriptors }; return hearing?.dragSourceDescriptors } set { if let r = self as? UIResponder { r.accessibilityDragSourceDescriptors = newValue } else { hears(\.dragSourceDescriptors, newValue) } } }
    @MainActor public var accessibilityDropPointDescriptors: [UIAccessibilityLocationDescriptor]? { get { if let r = self as? UIResponder { return r.accessibilityDropPointDescriptors }; return hearing?.dropPointDescriptors } set { if let r = self as? UIResponder { r.accessibilityDropPointDescriptors = newValue } else { hears(\.dropPointDescriptors, newValue) } } }
    @MainActor public var accessibilityElementsBlock: AXArrayReturnBlock? { get { hearing?.elementsBlock } set { hears(\.elementsBlock, newValue) } }
    @MainActor public var accessibilityElementsHiddenBlock: AXBoolReturnBlock? { get { hearing?.elementsHiddenBlock } set { hears(\.elementsHiddenBlock, newValue) } }
    @MainActor public var accessibilityViewIsModalBlock: AXBoolReturnBlock? { get { hearing?.viewIsModalBlock } set { hears(\.viewIsModalBlock, newValue) } }
    @MainActor public var accessibilityShouldGroupAccessibilityChildrenBlock: AXBoolReturnBlock? { get { hearing?.shouldGroupAccessibilityChildrenBlock } set { hears(\.shouldGroupAccessibilityChildrenBlock, newValue) } }
    @MainActor public var accessibilityCustomActionsBlock: AXCustomActionsReturnBlock? { get { hearing?.customActionsBlock } set { hears(\.customActionsBlock, newValue) } }
    @MainActor public var accessibilityCustomRotorsBlock: AXCustomRotorsReturnBlock? { get { hearing?.customRotorsBlock } set { hears(\.customRotorsBlock, newValue) } }
    @MainActor public var accessibilityPathBlock: AXPathReturnBlock? { get { hearing?.pathBlock } set { hears(\.pathBlock, newValue) } }
    @MainActor public var accessibilityContainerTypeBlock: AXContainerTypeReturnBlock? { get { hearing?.containerTypeBlock } set { hears(\.containerTypeBlock, newValue) } }
    @MainActor public var accessibilityLanguageBlock: AXStringReturnBlock? { get { hearing?.languageBlock } set { hears(\.languageBlock, newValue) } }
    @MainActor public var accessibilityUserInputLabelsBlock: AXStringArrayReturnBlock? { get { hearing?.userInputLabelsBlock } set { hears(\.userInputLabelsBlock, newValue) } }
    @MainActor public var accessibilityRespondsToUserInteractionBlock: AXBoolReturnBlock? { get { hearing?.respondsToUserInteractionBlock } set { hears(\.respondsToUserInteractionBlock, newValue) } }
    @MainActor public var accessibilityTextualContextBlock: AXTextualContextReturnBlock? { get { hearing?.textualContextBlock } set { hears(\.textualContextBlock, newValue) } }
    @MainActor public var accessibilityNavigationStyleBlock: AXNavigationStyleReturnBlock? { get { hearing?.navigationStyleBlock } set { hears(\.navigationStyleBlock, newValue) } }
    @MainActor public var accessibilityHeaderElementsBlock: AXArrayReturnBlock? { get { hearing?.headerElementsBlock } set { hears(\.headerElementsBlock, newValue) } }
    @MainActor public var accessibilityExpandedStatusBlock: (@MainActor @Sendable () -> UIAccessibility.ExpandedStatus)? { get { hearing?.expandedStatusBlock } set { hears(\.expandedStatusBlock, newValue) } }
    @MainActor public var accessibilityNextTextNavigationElementBlock: AXObjectReturnBlock? { get { hearing?.nextTextNavigationElementBlock } set { hears(\.nextTextNavigationElementBlock, newValue) } }
    @MainActor public var accessibilityPreviousTextNavigationElementBlock: AXObjectReturnBlock? { get { hearing?.previousTextNavigationElementBlock } set { hears(\.previousTextNavigationElementBlock, newValue) } }
    @MainActor public var automationElementsBlock: AXArrayReturnBlock? { get { hearing?.automationElementsBlock } set { hears(\.automationElementsBlock, newValue) } }
    @MainActor public var isAccessibilityElementBlock: AXBoolReturnBlock? { get { hearing?.isAccessibilityElementBlock } set { hears(\.isAccessibilityElementBlock, newValue) } }
    @MainActor public var accessibilityLabelBlock: AXStringReturnBlock? { get { hearing?.labelBlock } set { hears(\.labelBlock, newValue) } }
    @MainActor public var accessibilityValueBlock: AXStringReturnBlock? { get { hearing?.valueBlock } set { hears(\.valueBlock, newValue) } }
    @MainActor public var accessibilityHintBlock: AXStringReturnBlock? { get { hearing?.hintBlock } set { hears(\.hintBlock, newValue) } }
    @MainActor public var accessibilityIdentifierBlock: AXStringReturnBlock? { get { hearing?.identifierBlock } set { hears(\.identifierBlock, newValue) } }
    @MainActor public var accessibilityTraitsBlock: AXTraitsReturnBlock? { get { hearing?.traitsBlock } set { hears(\.traitsBlock, newValue) } }
    @MainActor public var accessibilityAttributedLabelBlock: AXAttributedStringReturnBlock? { get { hearing?.attributedLabelBlock } set { hears(\.attributedLabelBlock, newValue) } }
    @MainActor public var accessibilityAttributedValueBlock: AXAttributedStringReturnBlock? { get { hearing?.attributedValueBlock } set { hears(\.attributedValueBlock, newValue) } }
    @MainActor public var accessibilityAttributedHintBlock: AXAttributedStringReturnBlock? { get { hearing?.attributedHintBlock } set { hears(\.attributedHintBlock, newValue) } }
    @MainActor public var accessibilityAttributedUserInputLabelsBlock: AXAttributedStringArrayReturnBlock? { get { hearing?.attributedUserInputLabelsBlock } set { hears(\.attributedUserInputLabelsBlock, newValue) } }
    @MainActor public var accessibilityFrameBlock: AXRectReturnBlock? { get { hearing?.frameBlock } set { hears(\.frameBlock, newValue) } }
    @MainActor public var accessibilityActivationPointBlock: AXPointReturnBlock? { get { hearing?.activationPointBlock } set { hears(\.activationPointBlock, newValue) } }
    @MainActor public var accessibilityActivateBlock: AXBoolReturnBlock? { get { hearing?.activateBlock } set { hears(\.activateBlock, newValue) } }
    @MainActor public var accessibilityIncrementBlock: AXVoidReturnBlock? { get { hearing?.incrementBlock } set { hears(\.incrementBlock, newValue) } }
    @MainActor public var accessibilityDecrementBlock: AXVoidReturnBlock? { get { hearing?.decrementBlock } set { hears(\.decrementBlock, newValue) } }
    @MainActor public var accessibilityPerformEscapeBlock: AXBoolReturnBlock? { get { hearing?.performEscapeBlock } set { hears(\.performEscapeBlock, newValue) } }
    @MainActor public var accessibilityMagicTapBlock: AXBoolReturnBlock? { get { hearing?.magicTapBlock } set { hears(\.magicTapBlock, newValue) } }
    @MainActor public var accessibilityTextInputResponderBlock: AXUITextInputReturnBlock? { get { hearing?.textInputBlock } set { hears(\.textInputBlock, newValue) } }
    @MainActor public var accessibilityTextInputResponder: (any UITextInput)? { get { if let r = self as? UIResponder { return r.accessibilityTextInputResponder }; return hearing?.textInputBlock?() ?? hearing?.textInput } set { if let r = self as? UIResponder { r.accessibilityTextInputResponder = newValue } else { hears(\.textInput, newValue) } } }
    @MainActor public var accessibilityAttributedLabel: NSAttributedString? { get { if let r = self as? UIResponder { return r.accessibilityAttributedLabel }; return hearing?.attributedLabelBlock?() ?? accessibilityLabel.map { NSAttributedString(string: $0) } } set { if let r = self as? UIResponder { r.accessibilityAttributedLabel = newValue } else { accessibilityLabel = newValue?.string } } }
    @MainActor public var accessibilityAttributedValue: NSAttributedString? { get { if let r = self as? UIResponder { return r.accessibilityAttributedValue }; return hearing?.attributedValueBlock?() ?? accessibilityValue.map { NSAttributedString(string: $0) } } set { if let r = self as? UIResponder { r.accessibilityAttributedValue = newValue } else { accessibilityValue = newValue?.string } } }
    @MainActor public var accessibilityAttributedHint: NSAttributedString? { get { if let r = self as? UIResponder { return r.accessibilityAttributedHint }; return hearing?.attributedHintBlock?() ?? accessibilityHint.map { NSAttributedString(string: $0) } } set { if let r = self as? UIResponder { r.accessibilityAttributedHint = newValue } else { accessibilityHint = newValue?.string } } }
    @MainActor public var accessibilityAttributedUserInputLabels: [NSAttributedString]! { get { if let r = self as? UIResponder { return r.accessibilityAttributedUserInputLabels }; return hearing?.attributedUserInputLabelsBlock?() ?? accessibilityUserInputLabels.map { $0.map { NSAttributedString(string: $0) } } } set { if let r = self as? UIResponder { r.accessibilityAttributedUserInputLabels = newValue } else { accessibilityUserInputLabels = newValue.map { $0.map(\.string) } } } }
    // Nobody who helps ever stands on anything here, or asks for it to be larger.
    @MainActor public func accessibilityAssistiveTechnologyFocusedIdentifiers() -> Set<UIAccessibility.AssistiveTechnologyIdentifier>? { nil }
    @MainActor public func accessibilityZoomIn(at point: CGPoint) -> Bool { (self as? UIResponder)?.accessibilityZoomIn(at: point) ?? false }
    @MainActor public func accessibilityZoomOut(at point: CGPoint) -> Bool { (self as? UIResponder)?.accessibilityZoomOut(at: point) ?? false }
}
