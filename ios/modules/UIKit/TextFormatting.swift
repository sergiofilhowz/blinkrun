import Foundation

// The panel of iOS 18 that changes how words look, and what it is told of them. What it says and takes is all here; the panel itself isn't drawn
// yet, and says so when it is shown.

@MainActor @preconcurrency open class UITextFormattingViewController: UIViewController {
    public nonisolated struct ComponentKey: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        private static func of(_ s: String) -> Self { Self(rawValue: "UITextFormattingViewController\(s)Component") }
        public static let fontAttributes = of("FontAttributes"), fontPicker = of("FontPicker"), fontSize = of("FontSize"), fontPointSize = of("FontPointSize"), textAlignment = of("TextAlignment"), textAlignmentAndJustification = of("TextAlignmentAndJustification")
        public static let textIndentation = of("TextIndentation"), lineHeight = of("LineHeight"), listStyles = of("ListStyles"), textColor = of("TextColor"), formattingStyles = of("FormattingStyles"), highlight = of("Highlight"), highlightPicker = of("HighlightPicker")
    }
    @_foreign("UITextFormattingViewControllerComponentSize") public nonisolated enum ComponentSize: Int, Sendable { case automatic, mini, small, regular, large, extraLarge }
    public nonisolated struct Highlight: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let `default` = Self(rawValue: "UITextFormattingViewControllerHighlightDefault"), purple = Self(rawValue: "UITextFormattingViewControllerHighlightPurple"), pink = Self(rawValue: "UITextFormattingViewControllerHighlightPink"), orange = Self(rawValue: "UITextFormattingViewControllerHighlightOrange"), mint = Self(rawValue: "UITextFormattingViewControllerHighlightMint"), blue = Self(rawValue: "UITextFormattingViewControllerHighlightBlue")
    }
    public nonisolated struct TextList: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let disc = Self(rawValue: "UITextFormattingViewControllerTextListDisc"), hyphen = Self(rawValue: "UITextFormattingViewControllerTextListHyphen"), decimal = Self(rawValue: "UITextFormattingViewControllerTextListDecimal"), other = Self(rawValue: "UITextFormattingViewControllerTextListOther")
    }
    public nonisolated struct TextAlignment: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let left = Self(rawValue: "UITextFormattingViewControllerTextAlignmentLeft"), center = Self(rawValue: "UITextFormattingViewControllerTextAlignmentCenter"), right = Self(rawValue: "UITextFormattingViewControllerTextAlignmentRight"), justified = Self(rawValue: "UITextFormattingViewControllerTextAlignmentJustified"), natural = Self(rawValue: "UITextFormattingViewControllerTextAlignmentNatural")
        private static let all = [(NSTextAlignment.left, left), (.center, center), (.right, right), (.justified, justified), (.natural, natural)]
        public init(nsTextAlignment a: NSTextAlignment) { self = Self.all.first { $0.0 == a }?.1 ?? .natural }
        public var nsTextAlignment: NSTextAlignment { Self.all.first { $0.1 == self }?.0 ?? .natural }
    }

    open nonisolated class Component: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        open class var supportsSecureCoding: Bool { true }
        public let componentKey: ComponentKey, preferredSize: ComponentSize
        public init(componentKey: ComponentKey, preferredSize: ComponentSize) { (self.componentKey, self.preferredSize) = (componentKey, preferredSize); super.init() }
        public static func component(_ k: ComponentKey, _ s: ComponentSize) -> Component { Component(componentKey: k, preferredSize: s) }
        public required init?(coder c: NSCoder) { (componentKey, preferredSize) = (ComponentKey(rawValue: c.decodeObject(forKey: "componentKey") as? String ?? ""), ComponentSize(rawValue: c.decodeInteger(forKey: "preferredSize")) ?? .automatic); super.init() }
        open func encode(with c: NSCoder) { c.encode(componentKey.rawValue, forKey: "componentKey"); c.encode(preferredSize.rawValue, forKey: "preferredSize") }
        open func copy(with zone: NSZone? = nil) -> Any { self }
    }
    open nonisolated class ComponentGroup: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        open class var supportsSecureCoding: Bool { true }
        public let components: [Component]
        public init(components: [Component]) { self.components = components; super.init() }
        public static func group(_ all: [Component]) -> ComponentGroup { ComponentGroup(components: all) }
        public required init?(coder c: NSCoder) { components = c.decodeArrayOfObjects(ofClass: Component.self, forKey: "components") ?? []; super.init() }
        open func encode(with c: NSCoder) { c.encode(components as NSArray, forKey: "components") }
        open func copy(with zone: NSZone? = nil) -> Any { self }
    }
    /// A style that an app gives a name, as "Title".
    public struct FormattingStyle: Equatable {
        public let styleKey: String, title: LocalizedStringResource, attributes: AttributeContainer
        public init(styleKey: String, title: LocalizedStringResource, attributes: AttributeContainer) { (self.styleKey, self.title, self.attributes) = (styleKey, title, attributes) }
        public init(styleKey: String, title: LocalizedStringResource, attributes: [NSAttributedString.Key: Any]) { self.init(styleKey: styleKey, title: title, attributes: AttributeContainer(attributes)) }
    }
    open class Configuration: NSObject, NSCopying, NSSecureCoding {
        public nonisolated class var supportsSecureCoding: Bool { true }
        public let groups: [ComponentGroup]
        open var fontPickerConfiguration: UIFontPickerViewController.Configuration?, formattingStyles: [FormattingStyle]?
        /// What most texts need.
        @MainActor public override convenience init() {
            self.init(groups: [
                .group([.component(.formattingStyles, .extraLarge)]),
                .group([.component(.fontAttributes, .extraLarge), .component(.textColor, .mini), .component(.fontPicker, .regular), .component(.fontSize, .small), .component(.highlight, .mini), .component(.textAlignment, .regular), .component(.listStyles, .regular)]),
            ])
        }
        public init(groups: [ComponentGroup]) { self.groups = groups; super.init() }
        public required init?(coder c: NSCoder) { groups = c.decodeArrayOfObjects(ofClass: ComponentGroup.self, forKey: "groups") ?? []; super.init() }
        open func encode(with c: NSCoder) { c.encode(groups as NSArray, forKey: "groups") }
        open func copy(with zone: NSZone? = nil) -> Any { let c = Configuration(groups: groups); (c.fontPickerConfiguration, c.formattingStyles) = (fontPickerConfiguration, formattingStyles); return c }
    }

    /// How the chosen words look, for the panel to show.
    public struct FormattingDescriptor {
        public var fonts: [UIFont] = [], textColors: [UIColor] = [], lineHeight: Double?, underlinePresent = false, strikethroughPresent = false
        public var textAlignments: Set<TextAlignment> = [], textLists: Set<TextList> = [], highlights: Set<Highlight> = [], formattingStyleKey: String?
        public init() {}
        public init(attributes a: [NSAttributedString.Key: Any]) { take(a) }
        public init(attributes a: AttributeContainer) { take(NSAttributedString(AttributedString("x", attributes: a)).attributes(at: 0, effectiveRange: nil)) }
        public init(string s: some AttributedStringProtocol) { let all = NSAttributedString(AttributedString(s[s.startIndex..<s.endIndex])); self.init(string: all, range: NSRange(location: 0, length: all.length)) }
        public init(string s: NSAttributedString, range r: NSRange) { s.enumerateAttributes(in: r, options: []) { a, _, _ in take(a) } }
        private mutating func take(_ a: [NSAttributedString.Key: Any]) {
            if let f = a[.font] as? UIFont, !fonts.contains(f) { fonts.append(f) }
            if let c = a[.foregroundColor] as? UIColor, !textColors.contains(c) { textColors.append(c) }
            underlinePresent = underlinePresent || (a[.underlineStyle] as? Int ?? 0) != 0
            strikethroughPresent = strikethroughPresent || (a[.strikethroughStyle] as? Int ?? 0) != 0
            guard let p = a[.paragraphStyle] as? NSParagraphStyle else { return }
            textAlignments.insert(TextAlignment(nsTextAlignment: p.alignment))
            if let l = p.textLists.last { textLists.insert(l.markerFormat == .disc ? .disc : l.markerFormat == .hyphen ? .hyphen : l.markerFormat == .decimal ? .decimal : .other) }
            if p.minimumLineHeight > 0 { lineHeight = Double(p.minimumLineHeight) }
        }
    }
    public enum ChangeValue {
        case undefined, bold(Bool), italic(Bool), underline(Bool), strikethrough(Bool), font(UIFont), fontSize(Double), increaseFontSize, decreaseFontSize, textColor(UIColor), textAlignment(TextAlignment), textList(TextList?)
        case increaseIndentation, decreaseIndentation, lineHeightPointSize(Double), formattingStyle(String), highlight(Highlight?)
    }
    @MainActor public protocol Delegate: AnyObject {
        func textFormattingViewController(_ c: UITextFormattingViewController, didChangeValue: ChangeValue)
        func textFormattingViewController(_ c: UITextFormattingViewController, shouldPresentFontPicker: UIFontPickerViewController) -> Bool
        func textFormattingViewController(_ c: UITextFormattingViewController, shouldPresentColorPicker: UIColorPickerViewController) -> Bool
        func textFormattingDidFinish(_ c: UITextFormattingViewController)
    }

    open private(set) var configuration: Configuration
    open weak var delegate: (any Delegate)?
    open var formattingDescriptor: FormattingDescriptor?
    public init(configuration: Configuration) { self.configuration = configuration.copy() as! Configuration; super.init(nibName: nil, bundle: nil); preferredContentSize = CGSize(width: 375, height: 196) }
    public convenience init() { self.init(configuration: Configuration()) }
    public required init?(coder: NSCoder) { configuration = Configuration(); super.init(coder: coder) }
    open override func loadView() { unready("the panel that changes how words look (UITextFormattingViewController)") }
}
extension UITextFormattingViewController.Delegate {
    public func textFormattingViewController(_ c: UITextFormattingViewController, shouldPresentFontPicker: UIFontPickerViewController) -> Bool { true }
    public func textFormattingViewController(_ c: UITextFormattingViewController, shouldPresentColorPicker: UIColorPickerViewController) -> Bool { true }
    public func textFormattingDidFinish(_ c: UITextFormattingViewController) {}
}

/// The panel of fonts of a Mac, for an app that came there from the iPad. An iPhone has none, and there it is never shown.
@MainActor @preconcurrency public protocol UITextFormattingCoordinatorDelegate: NSObjectProtocol { func updateTextAttributes(conversionHandler: ([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]) }
@MainActor @preconcurrency open class UITextFormattingCoordinator: NSObject, UIFontPickerViewControllerDelegate {
    private static var all: [ObjectIdentifier: UITextFormattingCoordinator] = [:]
    open weak var delegate: (any UITextFormattingCoordinatorDelegate)?
    open class var isFontPanelVisible: Bool { false }
    public required init(windowScene: UIWindowScene) { super.init() }
    public convenience init(for windowScene: UIWindowScene) { self.init(windowScene: windowScene) }
    public convenience init(forWindowScene windowScene: UIWindowScene) { self.init(windowScene: windowScene) }
    open func setSelectedAttributes(_ a: [NSAttributedString.Key: Any], isMultiple: Bool) {}
    open class func toggleFontPanel(_ sender: Any) {}
}
/// Whether a view that stands in a text is kept when the text goes away from it, or is written in.
@_foreign public nonisolated struct UITextAttachmentViewProviderReusePolicy: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let onScrollingOutOfViewport = Self(rawValue: 1), onEditingInlineParagraphs = Self(rawValue: 2)
}
