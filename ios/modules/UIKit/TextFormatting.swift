import Foundation

// The panel in which somebody says how the words that are chosen look. What it is told, and what it tells, is here; its screen isn't.

@MainActor @preconcurrency open class UITextFormattingViewController: UIViewController {
    public nonisolated struct ComponentKey: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let formattingStyles = Self(rawValue: "UITextFormattingViewControllerFormattingStylesComponent"), fontAttributes = Self(rawValue: "UITextFormattingViewControllerFontAttributesComponent"), fontPicker = Self(rawValue: "UITextFormattingViewControllerFontPickerComponent"), fontSize = Self(rawValue: "UITextFormattingViewControllerFontSizeComponent"), fontPointSize = Self(rawValue: "UITextFormattingViewControllerFontPointSizeComponent"), lineHeight = Self(rawValue: "UITextFormattingViewControllerLineHeightComponent")
        public static let listStyles = Self(rawValue: "UITextFormattingViewControllerListStylesComponent"), textAlignment = Self(rawValue: "UITextFormattingViewControllerTextAlignmentComponent"), textAlignmentAndJustification = Self(rawValue: "UITextFormattingViewControllerTextAlignmentAndJustificationComponent"), textIndentation = Self(rawValue: "UITextFormattingViewControllerTextIndentationComponent"), textColor = Self(rawValue: "UITextFormattingViewControllerTextColorComponent"), highlight = Self(rawValue: "UITextFormattingViewControllerHighlightComponent"), highlightPicker = Self(rawValue: "UITextFormattingViewControllerHighlightPickerComponent")
    }
    @_foreign public nonisolated enum ComponentSize: Int, Sendable { case automatic, mini, small, regular, large, extraLarge }
    public nonisolated struct Highlight: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let `default` = Self(rawValue: "UITextFormattingViewControllerHighlightDefault"), purple = Self(rawValue: "UITextFormattingViewControllerHighlightPurple"), pink = Self(rawValue: "UITextFormattingViewControllerHighlightPink"), orange = Self(rawValue: "UITextFormattingViewControllerHighlightOrange"), mint = Self(rawValue: "UITextFormattingViewControllerHighlightMint"), blue = Self(rawValue: "UITextFormattingViewControllerHighlightBlue")
    }
    public nonisolated struct TextAlignment: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let left = Self(rawValue: "UITextFormattingViewControllerTextAlignmentLeft"), center = Self(rawValue: "UITextFormattingViewControllerTextAlignmentCenter"), right = Self(rawValue: "UITextFormattingViewControllerTextAlignmentRight"), justified = Self(rawValue: "UITextFormattingViewControllerTextAlignmentJustified"), natural = Self(rawValue: "UITextFormattingViewControllerTextAlignmentNatural")
        public init(nsTextAlignment a: NSTextAlignment) { self = switch a { case .left: .left; case .center: .center; case .right: .right; case .justified: .justified; default: .natural } }
        public var nsTextAlignment: NSTextAlignment { switch self { case .left: .left; case .center: .center; case .right: .right; case .justified: .justified; default: .natural } }
    }
    public nonisolated struct TextList: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let disc = Self(rawValue: "UITextFormattingViewControllerTextListDisc"), hyphen = Self(rawValue: "UITextFormattingViewControllerTextListHyphen"), decimal = Self(rawValue: "UITextFormattingViewControllerTextListDecimal"), other = Self(rawValue: "UITextFormattingViewControllerTextListOther")
    }
    @MainActor @preconcurrency public final class Component: NSObject, NSCopying {
        public let componentKey: ComponentKey, preferredSize: ComponentSize
        public init(componentKey: ComponentKey, preferredSize: ComponentSize) { (self.componentKey, self.preferredSize) = (componentKey, preferredSize); super.init() }
        public required init?(coder: NSCoder) { unready("a part of a formatting panel out of an archive") }
        public static func component(_ k: ComponentKey, _ s: ComponentSize) -> Component { Component(componentKey: k, preferredSize: s) }
        public func copy(with zone: NSZone? = nil) -> Any { self }
    }
    @MainActor @preconcurrency public final class ComponentGroup: NSObject, NSCopying {
        public let components: [Component]
        public init(components: [Component]) { self.components = components; super.init() }
        public required init?(coder: NSCoder) { unready("a part of a formatting panel out of an archive") }
        public static func group(_ c: [Component]) -> ComponentGroup { ComponentGroup(components: c) }
        public func copy(with zone: NSZone? = nil) -> Any { self }
    }
    @MainActor @preconcurrency public final class Configuration: NSObject, NSCopying {
        public let groups: [ComponentGroup]
        public var formattingStyles: [FormattingStyle]?, fontPickerConfiguration: UIFontPickerViewController.Configuration?
        /// Unmeasured: which parts there are when an app says none
        public override convenience init() { self.init(groups: [.group([.component(.fontAttributes, .regular), .component(.fontPicker, .regular), .component(.fontSize, .small), .component(.textColor, .mini)]), .group([.component(.textAlignment, .regular), .component(.listStyles, .regular), .component(.textIndentation, .mini)])]) }
        public init(groups: [ComponentGroup]) { self.groups = groups; super.init() }
        public required init?(coder: NSCoder) { unready("a formatting panel out of an archive") }
        public func copy(with zone: NSZone? = nil) -> Any { let c = Configuration(groups: groups); (c.formattingStyles, c.fontPickerConfiguration) = (formattingStyles, fontPickerConfiguration); return c }
    }
    public struct FormattingStyle: @unchecked Sendable {
        public let styleKey: String, title: LocalizedStringResource, attributes: AttributeContainer
        public init(styleKey: String, title: LocalizedStringResource, attributes: AttributeContainer) { (self.styleKey, self.title, self.attributes) = (styleKey, title, attributes) }
        public init(styleKey: String, title: LocalizedStringResource, attributes: [NSAttributedString.Key: Any]) { self.init(styleKey: styleKey, title: title, attributes: AttributeContainer(attributes)) }
    }
    /// How the words that are chosen look now, all of them
    public struct FormattingDescriptor: @unchecked Sendable {
        public var fonts: [UIFont] = [], textColors: [UIColor] = [], lineHeight: Double?, underlinePresent = false, strikethroughPresent = false
        public var textAlignments: Set<TextAlignment> = [], textLists: Set<TextList> = [], highlights: Set<Highlight> = [], formattingStyleKey: String?
        public init() {}
        public init(attributes a: [NSAttributedString.Key: Any]) { take(a) }
        public init(attributes a: AttributeContainer) { take(Dictionary(a)) }
        public init(string s: NSAttributedString, range r: NSRange) { s.enumerateAttributes(in: r) { a, _, _ in take(a) } }
        public init(string s: some AttributedStringProtocol) { let n = NSAttributedString((s as? AttributedString) ?? (s as? AttributedSubstring).map { AttributedString($0) } ?? AttributedString()); self.init(string: n, range: NSRange(location: 0, length: n.length)) }
        private mutating func take(_ a: [NSAttributedString.Key: Any]) {
            if let f = a[.font] as? UIFont, !fonts.contains(f) { fonts.append(f) }
            if let c = a[.foregroundColor] as? UIColor, !textColors.contains(c) { textColors.append(c) }
            if let n = a[.underlineStyle] as? Int, n != 0 { underlinePresent = true }
            if let n = a[.strikethroughStyle] as? Int, n != 0 { strikethroughPresent = true }
            guard let p = a[.paragraphStyle] as? NSParagraphStyle else { return }
            textAlignments.insert(TextAlignment(nsTextAlignment: p.alignment))
            if p.minimumLineHeight > 0 { lineHeight = p.minimumLineHeight }
            for l in p.textLists { textLists.insert(l.markerFormat == .disc ? .disc : l.markerFormat == .hyphen ? .hyphen : l.markerFormat == .decimal ? .decimal : .other) }
        }
    }
    public enum ChangeValue: @unchecked Sendable {
        case undefined, increaseFontSize, decreaseFontSize, increaseIndentation, decreaseIndentation
        case bold(Bool), italic(Bool), underline(Bool), strikethrough(Bool), font(UIFont), fontSize(Double), lineHeightPointSize(Double), textColor(UIColor), textAlignment(TextAlignment), textList(TextList?), highlight(Highlight?), formattingStyle(String)
    }
    @MainActor @preconcurrency public protocol Delegate: NSObjectProtocol {
        func textFormattingViewController(_ c: UITextFormattingViewController, didChangeValue: ChangeValue)
        func textFormattingViewController(_ c: UITextFormattingViewController, shouldPresentFontPicker: UIFontPickerViewController) -> Bool
        func textFormattingViewController(_ c: UITextFormattingViewController, shouldPresentColorPicker: UIColorPickerViewController) -> Bool
        func textFormattingDidFinish(_ c: UITextFormattingViewController)
    }
    open weak var delegate: (any Delegate)?
    open var formattingDescriptor: FormattingDescriptor?
    public let configuration: Configuration
    public init(configuration: Configuration) { self.configuration = configuration; super.init(nibName: nil, bundle: nil) }
    public convenience init() { self.init(configuration: Configuration()) }
    public required init?(coder: NSCoder) { configuration = Configuration(); super.init(coder: coder) }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the panel that says how words look: UITextFormattingViewController") as Void }
}
extension UITextFormattingViewController.Delegate {
    public func textFormattingViewController(_ c: UITextFormattingViewController, didChangeValue: UITextFormattingViewController.ChangeValue) {}
    public func textFormattingViewController(_ c: UITextFormattingViewController, shouldPresentFontPicker: UIFontPickerViewController) -> Bool { true }
    public func textFormattingViewController(_ c: UITextFormattingViewController, shouldPresentColorPicker: UIColorPickerViewController) -> Bool { true }
    public func textFormattingDidFinish(_ c: UITextFormattingViewController) {}
}

/// The Mac's panel of fonts, which no phone has
@MainActor @preconcurrency public protocol UITextFormattingCoordinatorDelegate: NSObjectProtocol { func updateTextAttributes(conversionHandler: ([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]) }
@MainActor @preconcurrency public final class UITextFormattingCoordinator: NSObject {
    public weak var delegate: (any UITextFormattingCoordinatorDelegate)?
    private static let all = NSMapTable<UIWindowScene, UITextFormattingCoordinator>.weakToStrongObjects()
    public init(windowScene: UIWindowScene) { super.init() }
    public class func textFormattingCoordinator(for s: UIWindowScene) -> UITextFormattingCoordinator { if let c = all.object(forKey: s) { return c }; let c = UITextFormattingCoordinator(windowScene: s); all.setObject(c, forKey: s); return c }
    public convenience init(for s: UIWindowScene) { self.init(windowScene: s) }
    public class var isFontPanelVisible: Bool { false }
    public class func toggleFontPanel(_ sender: Any) {}
    public func setSelectedAttributes(_ a: [NSAttributedString.Key: Any], isMultiple: Bool) {}
}
