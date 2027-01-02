import CoreGraphics

// What a text is written with, and the classes that lay it out.

@_foreign public nonisolated enum NSTextAlignment: Int, Sendable { case left, center, right, justified, natural }
extension NSTextAlignment { public nonisolated init(_ a: CTTextAlignment) { self = switch a { case .left: .left; case .right: .right; case .center: .center; case .justified: .justified; default: .natural } } }
extension CTTextAlignment { public nonisolated init(_ a: NSTextAlignment) { self = switch a { case .left: .left; case .right: .right; case .center: .center; case .justified: .justified; default: .natural } } }
@_foreign public nonisolated enum NSWritingDirection: Int, Sendable { case natural = -1, leftToRight, rightToLeft }
@_foreign public nonisolated enum NSLineBreakMode: Int, Sendable { case byWordWrapping, byCharWrapping, byClipping, byTruncatingHead, byTruncatingTail, byTruncatingMiddle }
@_foreign public nonisolated struct NSUnderlineStyle: OptionSet, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let single = Self(rawValue: 1), thick = Self(rawValue: 2), double = Self(rawValue: 9), patternDot = Self(rawValue: 0x100), patternDash = Self(rawValue: 0x200), patternDashDot = Self(rawValue: 0x300), patternDashDotDot = Self(rawValue: 0x400), byWord = Self(rawValue: 0x8000) }
@_foreign public nonisolated struct NSStringDrawingOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let usesLineFragmentOrigin = Self(rawValue: 1), usesFontLeading = Self(rawValue: 2), truncatesLastVisibleLine = Self(rawValue: 32), usesDeviceMetrics = Self(rawValue: 8), optionsResolvesNaturalAlignmentWithBaseWritingDirection = Self(rawValue: 512) }
/// How much smaller words may be drawn than they are where there is too little room, and what came of it.
open nonisolated class NSStringDrawingContext: NSObject {
    open var minimumScaleFactor: CGFloat = 0
    open fileprivate(set) var actualScaleFactor: CGFloat = 0, totalBounds = CGRect.zero
    open override var description: String { "<NSStringDrawingContext: \(whereabouts(self))>\n" + [("minimumScaleFactor", minimumScaleFactor), ("minimumTrackingAdjustment", 0), ("actualScaleFactor", actualScaleFactor), ("actualTrackingAdjustment", 0)].map { String(format: "\($0):%f ", Double($1)) }.joined() + "totalBounds:\(NSCoder.string(for: totalBounds))" }
}
/// Where an object is, as descriptions have it.
nonisolated func whereabouts(_ o: AnyObject) -> String { "0x" + String(UInt(bitPattern: ObjectIdentifier(o)), radix: 16) }
nonisolated func short(_ v: CGFloat) -> String { String(format: "%g", Double(v)) }

extension NSAttributedString.Key {
    public nonisolated static let font = Self(rawValue: "NSFont"), foregroundColor = Self(rawValue: "NSColor"), backgroundColor = Self(rawValue: "NSBackgroundColor"), paragraphStyle = Self(rawValue: "NSParagraphStyle"), attachment = Self(rawValue: "NSAttachment"), link = Self(rawValue: "NSLink"), kern = Self(rawValue: "NSKern"), tracking = Self(rawValue: "CTTracking")
    public nonisolated static let ligature = Self(rawValue: "NSLigature"), strikethroughStyle = Self(rawValue: "NSStrikethrough"), underlineStyle = Self(rawValue: "NSUnderline"), strokeColor = Self(rawValue: "NSStrokeColor"), strokeWidth = Self(rawValue: "NSStrokeWidth"), shadow = Self(rawValue: "NSShadow"), underlineColor = Self(rawValue: "NSUnderlineColor"), strikethroughColor = Self(rawValue: "NSStrikethroughColor"), baselineOffset = Self(rawValue: "NSBaselineOffset"), obliqueness = Self(rawValue: "NSObliqueness"), writingDirection = Self(rawValue: "NSWritingDirection")
    public nonisolated static let expansion = Self(rawValue: "NSExpansion"), textEffect = Self(rawValue: "NSTextEffect"), verticalGlyphForm = Self(rawValue: "CTVerticalForms"), textItemTag = Self(rawValue: "UITextItemTagAttribute")
    /// The font of letters that lean or are stretched by their attributes.
    /// How far letters stand over their line: as far as they are told, and half as high as their font goes up for each step of a superscript, on whole points.
    nonisolated static func lift(_ a: [NSAttributedString.Key: Any], _ f: UIFont) -> CGFloat { CGFloat(number(a[.baselineOffset]) ?? 0) + (number(a[.superscript]).map { (CGFloat($0) * f.ascentOfFile / 2).rounded(.up) } ?? 0) }
    nonisolated static func shaped(_ f: UIFont, _ a: [NSAttributedString.Key: Any]) -> UIFont {
        let lean = CoreGraphics.number(a[.obliqueness]) ?? 0, wide = CoreGraphics.number(a[.expansion]) ?? 0
        return lean == 0 && wide == 0 ? f : UIFont(descriptor: f.fontDescriptor.withMatrix(CGAffineTransform(a: CGFloat(exp(wide)), b: 0, c: CGFloat(lean), d: 1, tx: 0, ty: 0)), size: f.pointSize)
    }
}
extension NSAttributedString {
    @_foreign("NSTextEffectStyle") public nonisolated struct TextEffectStyle: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let letterpressStyle = Self(rawValue: "_UIKitNewLetterpressStyle") }
}

public nonisolated class NSParagraphStyle: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    public class var supportsSecureCoding: Bool { true }
    /// By the names that Apple's archives have.
    private static let sizes: [(String, WritableKeyPath<Own, CGFloat>)] = [("NSLineSpacing", \.spacing), ("NSParagraphSpacing", \.after), ("NSParagraphSpacingBefore", \.before), ("NSFirstLineHeadIndent", \.first), ("NSHeadIndent", \.head), ("NSTailIndent", \.tail), ("NSMinLineHeight", \.least), ("NSMaxLineHeight", \.most), ("NSLineHeightMultiple", \.multiple), ("NSDefaultTabInterval", \.tab)]
    public func encode(with c: NSCoder) {
        for (k, p) in Self.sizes where own[keyPath: p] != 0 { c.encode(Double(own[keyPath: p]), forKey: k) }
        for (k, v) in [("NSAlignment", own.alignment.rawValue), ("NSLineBreakMode", own.wrap.rawValue), ("NSWritingDirection", own.direction.rawValue), ("NSLineBreakStrategy", Int(own.strategy.rawValue))] { c.encode(v, forKey: k) }
        if own.hyphens != 0 { c.encode(own.hyphens, forKey: "NSHyphenationFactor") }
        if own.usual { c.encode(true, forKey: "NSUsesDefaultHyphenation") }
        if own.tightens { c.encode(true, forKey: "NSAllowsTighteningForTruncation") }
        if let tabs = own.tabs { c.encode(tabs, forKey: "NSTabStops") }
        if !own.lists.isEmpty { c.encode(own.lists, forKey: "NSTextLists") }
        if !own.blocks.isEmpty { c.encode(own.blocks, forKey: "NSTextBlocks") }
    }
    public required init?(coder c: NSCoder) {
        super.init()
        for (k, p) in Self.sizes { own[keyPath: p] = CGFloat(c.decodeDouble(forKey: k)) }
        own.alignment = NSTextAlignment(rawValue: c.decodeInteger(forKey: "NSAlignment")) ?? .natural
        own.wrap = NSLineBreakMode(rawValue: c.decodeInteger(forKey: "NSLineBreakMode")) ?? .byWordWrapping
        own.direction = NSWritingDirection(rawValue: c.decodeInteger(forKey: "NSWritingDirection")) ?? .natural
        own.strategy = LineBreakStrategy(rawValue: UInt(c.decodeInteger(forKey: "NSLineBreakStrategy")))
        (own.hyphens, own.usual, own.tightens) = (c.decodeFloat(forKey: "NSHyphenationFactor"), c.decodeBool(forKey: "NSUsesDefaultHyphenation"), c.decodeBool(forKey: "NSAllowsTighteningForTruncation"))
        own.tabs = c.decodeObject(of: [NSArray.self, NSTextTab.self], forKey: "NSTabStops") as? [NSTextTab]
        own.lists = c.decodeObject(of: [NSArray.self, NSTextList.self], forKey: "NSTextLists") as? [NSTextList] ?? []
        own.blocks = c.decodeObject(of: [NSArray.self, NSTextBlock.self, NSTextTable.self, NSTextTableBlock.self], forKey: "NSTextBlocks") as? [NSTextBlock] ?? []
    }
    fileprivate struct Own: Hashable { var alignment = NSTextAlignment.natural, wrap = NSLineBreakMode.byWordWrapping, direction = NSWritingDirection.natural, spacing: CGFloat = 0, after: CGFloat = 0, before: CGFloat = 0, first: CGFloat = 0, head: CGFloat = 0, tail: CGFloat = 0, least: CGFloat = 0, most: CGFloat = 0, multiple: CGFloat = 0, hyphens: Float = 0, usual = false, tabs: [NSTextTab]?, tab: CGFloat = 0, strategy = LineBreakStrategy.none, lists: [NSTextList] = [], blocks: [NSTextBlock] = [], tightens = false }
    fileprivate var own = Own()
    /// Where a line may end besides the usual places, and where it had better not
    @_foreign("NSLineBreakStrategy") public struct LineBreakStrategy: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; static let none = Self([]); public static let pushOut = Self(rawValue: 1), hangulWordPriority = Self(rawValue: 2), standard = Self(rawValue: 0xFFFF) }
    public override init() { super.init() }
    /// Which way a language is read, in the script that it is usually written in.
    public class func defaultWritingDirection(forLanguage l: String?) -> NSWritingDirection { Locale.Language(identifier: l ?? Locale.preferredLanguages.first ?? "en").characterDirection == .rightToLeft ? .rightToLeft : .leftToRight }
    public class var `default`: NSParagraphStyle { NSParagraphStyle() }
    fileprivate func with<T: NSParagraphStyle>(_ t: T) -> T { t.own = own; return t }
    public func copy(with zone: NSZone? = nil) -> Any { with(NSParagraphStyle()) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { with(NSMutableParagraphStyle()) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSParagraphStyle)?.own == own }
    public override var hash: Int { own.hashValue }
    public var alignment: NSTextAlignment { get { own.alignment } set { own.alignment = newValue } }
    public var lineBreakMode: NSLineBreakMode { get { own.wrap } set { own.wrap = newValue } }
    public var baseWritingDirection: NSWritingDirection { get { own.direction } set { own.direction = newValue } }
    public var lineSpacing: CGFloat { get { own.spacing } set { own.spacing = newValue } }
    public var paragraphSpacing: CGFloat { get { own.after } set { own.after = newValue } }
    public var paragraphSpacingBefore: CGFloat { get { own.before } set { own.before = newValue } }
    public var firstLineHeadIndent: CGFloat { get { own.first } set { own.first = newValue } }
    public var headIndent: CGFloat { get { own.head } set { own.head = newValue } }
    public var tailIndent: CGFloat { get { own.tail } set { own.tail = newValue } }
    public var minimumLineHeight: CGFloat { get { own.least } set { own.least = newValue } }
    public var maximumLineHeight: CGFloat { get { own.most } set { own.most = newValue } }
    public var lineHeightMultiple: CGFloat { get { own.multiple } set { own.multiple = newValue } }
    public var hyphenationFactor: Float { get { own.hyphens } set { own.hyphens = newValue } }
    public var tabStops: [NSTextTab]! { get { own.tabs ?? (1...12).map { NSTextTab(textAlignment: .left, location: CGFloat($0) * 28) } } set { own.tabs = newValue } }
    public var defaultTabInterval: CGFloat { get { own.tab } set { own.tab = newValue } }
    /// The tabs that were said, where that isn't what all have.
    var ownTabs: [NSTextTab]? { own.tabs }
    public var usesDefaultHyphenation: Bool { get { own.usual } set { own.usual = newValue } }
    public var lineBreakStrategy: LineBreakStrategy { get { own.strategy } set { own.strategy = newValue } }
    public var textLists: [NSTextList] { get { own.lists } set { own.lists = newValue } }
    /// The cell of a table that it is in, or another block, after those around that one.
    public var textBlocks: [NSTextBlock] { get { own.blocks } set { own.blocks = newValue } }
    var cells: [NSTextTableBlock] { own.blocks.map(\.cell) }
    public var allowsDefaultTighteningForTruncation: Bool { get { own.tightens } set { own.tightens = newValue } }
    public override var description: String {
        let side = switch own.alignment { case .left: "Left"; case .center: "Center"; case .right: "Right"; case .justified: "Justified"; default: "Natural" }
        let wrap = switch own.wrap { case .byCharWrapping: "CharWrapping"; case .byClipping: "Clipping"; case .byTruncatingHead: "TruncatingHead"; case .byTruncatingTail: "TruncatingTail"; case .byTruncatingMiddle: "TruncatingMiddle"; default: "WordWrapping" }
        let way = switch own.direction { case .leftToRight: "LeftToRight"; case .rightToLeft: "RightToLeft"; default: "Natural" }
        let sizes = [("LineSpacing", own.spacing), ("ParagraphSpacing", own.after), ("ParagraphSpacingBefore", own.before), ("HeadIndent", own.head), ("TailIndent", own.tail), ("FirstLineHeadIndent", own.first)].map { "\($0) \(short($1))" }.joined(separator: ", ")
        return "Alignment \(side), \(sizes), LineHeight \(short(own.least))/\(short(own.most)), LineHeightMultiple \(short(own.multiple)) LineBreakMode \(wrap), Tabs \(tabStops! as NSArray), DefaultTabInterval \(short(own.tab)), Blocks \(own.blocks as NSArray), Lists \(own.lists as NSArray), BaseWritingDirection \(way), HyphenationFactor \(short(CGFloat(own.hyphens))), TighteningForTruncation \(own.tightens ? "YES" : "NO"), HeaderLevel 0 LineBreakStrategy \(own.strategy.rawValue)\(own.usual ? ", UsesDefaultHyphenation YES" : "") PresentationIntents (\n) ListIntentOrdinal 0 CodeBlockIntentLanguageHint ''"
    }
}
public nonisolated final class NSMutableParagraphStyle: NSParagraphStyle, @unchecked Sendable {
    public func setParagraphStyle(_ s: NSParagraphStyle) { own = s.own }
    public func addTabStop(_ t: NSTextTab) { tabStops = (tabStops + [t]).sorted { $0.location < $1.location } }
    public func removeTabStop(_ t: NSTextTab) { tabStops.removeAll { $0 == t } }
}
public nonisolated final class NSTextTab: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public func encode(with c: NSCoder) { c.encode(alignment.rawValue, forKey: "NSAlignment"); c.encode(Double(location), forKey: "NSLocation") }
    public init?(coder c: NSCoder) { (alignment, location, options) = (NSTextAlignment(rawValue: c.decodeInteger(forKey: "NSAlignment")) ?? .left, CGFloat(c.decodeDouble(forKey: "NSLocation")), [:]) }
    @_foreign public struct OptionKey: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let columnTerminators = Self(rawValue: "NSTabColumnTerminatorsAttributeName") }
    public let alignment: NSTextAlignment, location: CGFloat, options: [OptionKey: Any]
    public init(textAlignment: NSTextAlignment, location: CGFloat, options: [OptionKey: Any] = [:]) { (alignment, self.location, self.options) = (textAlignment, location, options) }
    /// What a number has before its fraction.
    public class func columnTerminators(for l: Locale?) -> CharacterSet { CharacterSet(charactersIn: l?.decimalSeparator ?? ".") }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSTextTab).map { $0.alignment == alignment && $0.location == location } ?? false }
    public override var hash: Int { location.hashValue }
    public override var description: String {
        let side = switch alignment { case .left: "L"; case .center: "C"; case .right: "R"; case .justified: "J"; default: "N" }
        return short(location) + side + (options.isEmpty ? "" : "\(Dictionary(uniqueKeysWithValues: options.map { ($0.key.rawValue, $0.value) }) as NSDictionary)")
    }
}
/// How the paragraphs of a list are marked.
open nonisolated class NSTextList: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open class var supportsSecureCoding: Bool { true }
    open override var description: String { "NSTextList \(whereabouts(self)) format <\(markerFormat.rawValue)>" + (listOptions.isEmpty ? "" : " options 0x\(String(listOptions.rawValue, radix: 16))") + (startingItemNumber == 1 ? "" : " start at \(startingItemNumber)") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open func encode(with c: NSCoder) { c.encode(markerFormat.rawValue, forKey: "NSMarkerFormat"); c.encode(listOptions.rawValue, forKey: "NSOptions"); c.encode(startingItemNumber, forKey: "NSStartingItemNumber") }
    public required init?(coder c: NSCoder) {
        (markerFormat, listOptions) = (MarkerFormat(c.decodeObject(forKey: "NSMarkerFormat") as? String ?? ""), Options(rawValue: UInt(bitPattern: c.decodeInteger(forKey: "NSOptions"))))
        super.init()
        if c.containsValue(forKey: "NSStartingItemNumber") { startingItemNumber = c.decodeInteger(forKey: "NSStartingItemNumber") }
    }
    @_foreign("NSTextListMarkerFormat") public struct MarkerFormat: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ s: String) { rawValue = s }
        public static let box = Self("{box}"), check = Self("{check}"), circle = Self("{circle}"), diamond = Self("{diamond}"), disc = Self("{disc}"), hyphen = Self("{hyphen}"), square = Self("{square}"), lowercaseHexadecimal = Self("{lower-hexadecimal}"), uppercaseHexadecimal = Self("{upper-hexadecimal}"), octal = Self("{octal}")
        public static let lowercaseAlpha = Self("{lower-alpha}"), uppercaseAlpha = Self("{upper-alpha}"), lowercaseLatin = Self("{lower-latin}"), uppercaseLatin = Self("{upper-latin}"), lowercaseRoman = Self("{lower-roman}"), uppercaseRoman = Self("{upper-roman}"), decimal = Self("{decimal}")
    }
    @_foreign("NSTextListOptions") public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let prependEnclosingMarker = Self(rawValue: 1) }
    public let markerFormat: MarkerFormat, listOptions: Options
    open var startingItemNumber = 1
    public init(markerFormat f: MarkerFormat, options: Options = [], startingItemNumber n: Int) { (markerFormat, listOptions, startingItemNumber) = (f, options, n) }
    public convenience init(markerFormat f: MarkerFormat, options: Int) { self.init(markerFormat: f, options: Options(rawValue: UInt(bitPattern: options)), startingItemNumber: 1) }
    /// Whether the signs are in the text itself: a list's own words are all there is.
    open class var includesTextListMarkers: Bool { false }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSTextList).map { $0.markerFormat == markerFormat && $0.listOptions == listOptions && $0.startingItemNumber == startingItemNumber } ?? false }
    public override var hash: Int { markerFormat.hashValue }
    private static let signs = ["box": "\u{25AB}", "check": "\u{2713}", "circle": "\u{25E6}", "diamond": "\u{25C6}", "disc": "\u{2022}", "hyphen": "\u{2043}", "square": "\u{25AA}"]
    open var isOrdered: Bool { Self.counters.contains { markerFormat.rawValue.contains("{\($0)}") } }
    private static let counters = ["lower-hexadecimal", "upper-hexadecimal", "octal", "lower-alpha", "upper-alpha", "lower-latin", "upper-latin", "lower-roman", "upper-roman", "decimal"]
    /// What stands before an item: the format with its words in braces filled in.
    open func marker(forItemNumber n: Int) -> String {
        var s = markerFormat.rawValue
        for (k, v) in Self.signs { s = s.replacingOccurrences(of: "{\(k)}", with: v) }
        for k in Self.counters where s.contains("{\(k)}") { s = s.replacingOccurrences(of: "{\(k)}", with: Self.count(n, k)) }
        return s
    }
    private static func count(_ n: Int, _ kind: String) -> String {
        switch kind {
        case "lower-hexadecimal": return String(n, radix: 16)
        case "upper-hexadecimal": return String(n, radix: 16).uppercased()
        case "octal": return String(n, radix: 8)
        case "lower-roman", "upper-roman":
            guard n > 0, n < 4000 else { return String(n) }
            var left = n, out = ""
            for (v, r) in [(1000, "m"), (900, "cm"), (500, "d"), (400, "cd"), (100, "c"), (90, "xc"), (50, "l"), (40, "xl"), (10, "x"), (9, "ix"), (5, "v"), (4, "iv"), (1, "i")] { while left >= v { out += r; left -= v } }
            return kind == "upper-roman" ? out.uppercased() : out
        case "decimal": return String(n)
        default:
            // a … z, and a again; what is before the a stands for none.
            return String(UnicodeScalar(UInt8((kind.hasPrefix("upper") ? 65 : 97) + (n > 0 ? (n - 1) % 26 : -1))))
        }
    }
}
public nonisolated final class NSShadow: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public var shadowOffset = CGSize.zero, shadowBlurRadius: CGFloat = 0, shadowColor: Any?
    public override var description: String { "NSShadow {\(short(shadowOffset.width)), \(short(shadowOffset.height))}" + (shadowBlurRadius == 0 && shadowColor == nil ? "" : " blur = \(short(shadowBlurRadius)) color = {\(shadowColor.map { "\($0)" } ?? "null")}") }
    public override init() { super.init() }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { let s = NSShadow(); (s.shadowOffset, s.shadowBlurRadius, s.shadowColor) = (shadowOffset, shadowBlurRadius, shadowColor); return s }
    public func encode(with c: NSCoder) { c.encode(shadowOffset, forKey: "NSShadowOffset"); c.encode(Double(shadowBlurRadius), forKey: "NSShadowBlurRadius"); c.encode(shadowColor, forKey: "NSShadowColor") }
    public init?(coder c: NSCoder) { super.init(); (shadowOffset, shadowBlurRadius, shadowColor) = (c.decodeCGSize(forKey: "NSShadowOffset"), CGFloat(c.decodeDouble(forKey: "NSShadowBlurRadius")), c.decodeObject(of: [NSObject.self], forKey: "NSShadowColor")) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSShadow).map { $0.shadowOffset == shadowOffset && $0.shadowBlurRadius == shadowBlurRadius && ($0.shadowColor as? NSObject) == (shadowColor as? NSObject) } ?? false }
    public override var hash: Int { shadowBlurRadius.hashValue }
}

/// What a text layout asks of something that stands among letters: the older one by the first, the newer one by the second.
public protocol NSTextAttachmentContainer: NSObjectProtocol {
    func image(forBounds b: CGRect, textContainer: NSTextContainer?, characterIndex: Int) -> UIImage?
    func attachmentBounds(for: NSTextContainer?, proposedLineFragment: CGRect, glyphPosition: CGPoint, characterIndex: Int) -> CGRect
}
public protocol NSTextAttachmentLayout: NSObjectProtocol {
    func image(for b: CGRect, attributes: [NSAttributedString.Key: Any] = [:], location: any NSTextLocation, textContainer: NSTextContainer?) -> UIImage?
    func attachmentBounds(for: [NSAttributedString.Key: Any], location: any NSTextLocation, textContainer: NSTextContainer?, proposedLineFragment: CGRect, position: CGPoint) -> CGRect
    func viewProvider(for parent: UIView?, location: any NSTextLocation, textContainer: NSTextContainer?) -> NSTextAttachmentViewProvider?
}
open class NSTextAttachment: NSObject, NSSecureCoding, NSTextAttachmentContainer, NSTextAttachmentLayout {
    open nonisolated class var supportsSecureCoding: Bool { true }
    open nonisolated func encode(with c: NSCoder) {
        nonisolated(unsafe) let c = c
        MainActor.assumeIsolated {
            c.encode(bounds, forKey: "NSAttachmentBounds")
            if let contents { c.encode(contents, forKey: "NSAttachmentContents") }
            if let fileType { c.encode(fileType, forKey: "NSAttachmentFileType") }
            if let image { c.encode(image.pngData(), forKey: "NSAttachmentImage"); c.encode(Double(image.scale), forKey: "NSAttachmentImageScale") }
        }
    }
    /// What it holds as a file, which has a name.
    open var fileWrapper: FileWrapper? { get { file ?? contents.map { FileWrapper(regularFileWithContents: $0) } } set { file = newValue; known = nil } }
    private var file: FileWrapper?
    /// The picture that its file has, for which `image` stays empty.
    private var known: UIImage??
    /// Whether it grows with the largest sizes of text.
    open var adjustsImageSizeForAccessibilityContentSizeCategory = false
    private var picture: UIImage? { adjustsImageSizeForAccessibilityContentSizeCategory ? plain?.grown(.current) : plain }
    private var plain: UIImage? {
        if let image { return image }
        if known == nil { known = .some((contents ?? file?.regularFileContents).flatMap { UIImage(data: $0) }) }
        return known!
    }
    open var contents: Data? { didSet { known = nil } }
    open var image: UIImage?, bounds = CGRect.zero, fileType: String?, lineLayoutPadding: CGFloat = 0, allowsTextAttachmentView = true
    /// Whether a view shows it, which a class that is registered for its type says how to make.
    open var usesTextAttachmentView: Bool { allowsTextAttachmentView && fileType.flatMap { Self.textAttachmentViewProviderClass(forFileType: $0) } != nil }
    private static var makers: [String: AnyClass] = [:]
    open class func registerViewProviderClass(_ c: AnyClass, forFileType t: String) { makers[t] = c }
    open class func textAttachmentViewProviderClass(forFileType t: String) -> AnyClass? { makers[t] }
    static var hasViews: Bool { !makers.isEmpty }
    /// Who makes its view, which one attachment has one of.
    private var maker: NSTextAttachmentViewProvider?
    func maker(_ parent: UIView?, _ l: any NSTextLocation, _ c: NSTextContainer?) -> NSTextAttachmentViewProvider? {
        if maker == nil { maker = (c?.textLayoutManager).flatMap { m in m.delegate?.textLayoutManager(m, retrieveCachedTextAttachmentViewProviderFor: self) } ?? viewProvider(for: parent, location: l, textContainer: c) }
        return maker
    }
    /// Whether what it answers may go by where it stands: an app's own class does, or who makes its view.
    var isAsked: Bool { type(of: self) != NSTextAttachment.self || maker != nil }
    /// How much room it has in a line of a container, which a text in a width has for this and one without an end has not. It hears of a line as high as one of its font, and where it stands there; with a `top` the
    /// older way, by the whole width of its container and by the line's upper edge.
    func room(_ a: [NSAttributedString.Key: Any], _ i: Int, _ width: CGFloat, in own: NSTextContainer? = nil, font: CTFont, x: CGFloat = 0, top: CGFloat? = nil) -> CGRect {
        let wide = width.isFinite ? width : 40000, l = Mark(i), c = own ?? (width.isFinite ? NSTextContainer(size: CGSize(width: wide, height: 40000)) : nil)
        if own == nil { c?.lineFragmentPadding = 0 }
        let r = CGRect(x: 0, y: top ?? 0, width: top == nil ? wide : c.map { $0.size.width > 0 ? $0.size.width : wide } ?? wide, height: font.lineHeight), p = CGPoint(x: x, y: top ?? font.ascender)
        return maker(nil, l, own)?.attachmentBounds(for: a, location: l, textContainer: c, proposedLineFragment: r, position: p) ?? attachmentBounds(for: a, location: l, textContainer: c, proposedLineFragment: r, position: p)
    }
    open func viewProvider(for parent: UIView?, location: any NSTextLocation, textContainer: NSTextContainer?) -> NSTextAttachmentViewProvider? {
        guard usesTextAttachmentView, let c = fileType.flatMap({ Self.textAttachmentViewProviderClass(forFileType: $0) }) as? NSTextAttachmentViewProvider.Type else { return nil }
        return c.init(textAttachment: self, parentView: parent, textLayoutManager: textContainer?.textLayoutManager, location: location)
    }
    /// Draws it among the letters.
    @MainActor func draws(into list: DisplayList, in r: CGRect, _ a: [NSAttributedString.Key: Any], at i: Int, _ b: CGRect, tint: CGColor?) { image(for: b, attributes: a, location: Mark(i), textContainer: nil)?.write(into: list, in: r, tint: tint) }
    open func image(for b: CGRect, attributes: [NSAttributedString.Key: Any] = [:], location: any NSTextLocation, textContainer c: NSTextContainer?) -> UIImage? { image(forBounds: b, textContainer: c, characterIndex: 0) }
    open func attachmentBounds(for: [NSAttributedString.Key: Any], location: any NSTextLocation, textContainer c: NSTextContainer?, proposedLineFragment r: CGRect, position p: CGPoint) -> CGRect { attachmentBounds(for: c, proposedLineFragment: r, glyphPosition: p, characterIndex: (location as? Mark)?.at ?? 0) }
    @MainActor public override convenience init() { self.init(data: nil, ofType: nil) }
    public init(data: Data?, ofType type: String?) { (contents, fileType) = (data, type); super.init(); note() }
    /// Whether there is one of an app's own class, or any that a view shows.
    nonisolated(unsafe) private(set) static var hasOwn = false
    private func note() { if !Self.hasOwn, type(of: self) != NSTextAttachment.self || Self.hasViews { Self.hasOwn = true } }
    public required init?(coder c: NSCoder) {
        super.init()
        (bounds, contents, fileType) = (c.decodeCGRect(forKey: "NSAttachmentBounds"), c.decodeObject(of: [NSData.self], forKey: "NSAttachmentContents") as? Data, c.decodeObject(forKey: "NSAttachmentFileType") as? String)
        image = (c.decodeObject(of: [NSData.self], forKey: "NSAttachmentImage") as? Data).flatMap { UIImage(data: $0, scale: CGFloat(c.decodeDouble(forKey: "NSAttachmentImageScale"))) }
        note()
    }
    public convenience init(image: UIImage) { self.init(data: nil, ofType: nil); self.image = image }
    open func image(forBounds: CGRect, textContainer: NSTextContainer?, characterIndex: Int) -> UIImage? { picture }
    open func attachmentBounds(for container: NSTextContainer?, proposedLineFragment: CGRect, glyphPosition: CGPoint, characterIndex: Int) -> CGRect { bounds != .zero ? bounds : CGRect(origin: .zero, size: picture?.size ?? .zero) }
    public nonisolated static let character = 0xFFFC
}
extension NSAttributedString {
    @MainActor public convenience init(attachment: NSTextAttachment) { self.init(string: "\u{FFFC}", attributes: [.attachment: attachment]) }
    @MainActor public convenience init(attachment: NSTextAttachment, attributes: [NSAttributedString.Key: Any]) { self.init(string: "\u{FFFC}", attributes: attributes.merging([.attachment: attachment]) { $1 }) }
}

extension NSString {
    @MainActor public func size(withAttributes a: [NSAttributedString.Key: Any]? = nil) -> CGSize { NSAttributedString(string: self as String, attributes: a).lines(font: a?[.font] as? UIFont ?? .bare).whole }
    @MainActor public func draw(at p: CGPoint, withAttributes a: [NSAttributedString.Key: Any]? = nil) { NSAttributedString(string: self as String, attributes: a).draw(at: p) }
    @MainActor public func draw(in r: CGRect, withAttributes a: [NSAttributedString.Key: Any]? = nil) { NSAttributedString(string: self as String, attributes: a).draw(in: r) }
    @MainActor public func draw(with r: CGRect, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) { NSAttributedString(string: self as String, attributes: a).draw(with: r, options: options, context: context) }
    @MainActor public func boundingRect(with s: CGSize, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) -> CGRect { NSAttributedString(string: self as String, attributes: a).rect(s, options, a?[.font] as? UIFont ?? .bare, context) }
}
/// A `String` has what Objective-C gives its `NSString`.
extension String {
    @MainActor public func size(withAttributes a: [NSAttributedString.Key: Any]? = nil) -> CGSize { (self as NSString).size(withAttributes: a) }
    @MainActor public func draw(at p: CGPoint, withAttributes a: [NSAttributedString.Key: Any]? = nil) { (self as NSString).draw(at: p, withAttributes: a) }
    @MainActor public func draw(in r: CGRect, withAttributes a: [NSAttributedString.Key: Any]? = nil) { (self as NSString).draw(in: r, withAttributes: a) }
    @MainActor public func draw(with r: CGRect, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) { (self as NSString).draw(with: r, options: options, attributes: a, context: context) }
    @MainActor public func boundingRect(with s: CGSize, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) -> CGRect { (self as NSString).boundingRect(with: s, options: options, attributes: a, context: context) }
}
extension NSAttributedString {
    @MainActor public func size() -> CGSize { let t = lines(); return CGSize(width: t.bare, height: t.whole.height) }
    @MainActor public func draw(at p: CGPoint) { draw(in: CGRect(origin: p, size: size())) }
    /// Lines that don't fit into the room aren't drawn.
    @MainActor public func draw(in r: CGRect) { draw(in: r, sides: false) }
    /// With `sides` words that are read from the right stand there, if their style says no side.
    @MainActor private func draw(in r: CGRect, sides: Bool) {
        guard UIGraphicsGetCurrentContext() != nil, length > 0 else { return }
        let mode = (attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.lineBreakMode ?? .byWordWrapping, cut = mode != .byWordWrapping && mode != .byCharWrapping
        var t = lines(width: r.width > 0 ? r.width : .infinity, atMost: cut ? 1 : 0) { ($0.cutting, $0.sides) = (mode, sides) }
        if r.height > 0, let fit = Optional(t.lines.prefix { $0.top + $0.height <= r.height + 0.5 }.count), fit < t.lines.count, fit > 0 { t = lines(width: r.width, atMost: fit) { ($0.cutting, $0.sides) = (.byWordWrapping, sides) }; return drawLines(t, at: r.origin) }
        drawLines(t, at: r.origin)
    }
    @MainActor public func draw(with r: CGRect, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) {
        if let context { context.totalBounds = rect(r.size, options, .bare, context) }
        let sides = options.contains(.optionsResolvesNaturalAlignmentWithBaseWritingDirection)
        guard options.contains(.usesLineFragmentOrigin) else {
            // One line, that stands on the point.
            let one = lines(atMost: 1) { $0.cutting = .byClipping }
            return drawLines(one, at: CGPoint(x: r.minX, y: r.minY - (one.lines.first?.baseline ?? 0)))
        }
        guard options.contains(.truncatesLastVisibleLine), r.height > 0 else { return draw(in: r, sides: sides) }
        let all = lines(width: r.width, { $0.sides = sides }), fit = max(1, all.lines.prefix { $0.top + $0.height <= r.height + 0.5 }.count)
        drawLines(fit < all.lines.count ? lines(width: r.width, atMost: fit) { $0.sides = sides } : all, at: r.origin)
    }
    @MainActor public func boundingRect(with s: CGSize, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) -> CGRect { rect(s, options, .bare, context) }
    @MainActor fileprivate func rect(_ s: CGSize, _ options: NSStringDrawingOptions, _ font: UIFont, _ context: NSStringDrawingContext?) -> CGRect {
        // No text is made smaller for it, whatever its `minimumScaleFactor` is.
        if let context { let own = rect(s, options, font, nil); (context.actualScaleFactor, context.totalBounds) = (1, own); return own }
        let first = string.utf16.firstIndex { [10, 13, 0x2028, 0x2029].contains($0) }.map { string.utf16.distance(from: string.utf16.startIndex, to: $0) }, isLines = options.contains(.usesLineFragmentOrigin)
        // As large as the ink of its letters is, when it is one line.
        if options.contains(.usesDeviceMetrics), !isLines || first == nil {
            let ink = CTLineGetImageBounds(CTLineCreateWithAttributedString(first.map { attributedSubstring(from: NSRange(location: 0, length: $0)) } ?? self), nil)
            if !isLines || s.width <= 0 || ink.width <= s.width { return isLines ? CGRect(x: ink.minX, y: 0, width: ink.width, height: ink.height) : ink }
        }
        // Without the lines' own origin it is one line, above and below its baseline: that of the first paragraph.
        guard isLines else {
            let own = first.map { attributedSubstring(from: NSRange(location: 0, length: $0)) } ?? self, one = own.lines(font: font), mode = length > 0 ? (attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.lineBreakMode ?? .byWordWrapping : .byWordWrapping
            // Cut off, it is as wide as what is left of it.
            let isCut = s.width > 0 && one.whole.width > s.width && [.byTruncatingHead, .byTruncatingTail, .byTruncatingMiddle].contains(mode)
            return CGRect(x: 0, y: -(one.lines.first?.descent ?? 0), width: isCut ? own.lines(width: s.width, atMost: 1, font: font) { $0.cutting = mode }.whole.width : s.width > 0 ? min(s.width, one.whole.width) : one.whole.width, height: one.whole.height)
        }
        return CGRect(origin: .zero, size: {
            func laid(_ most: Int) -> TextLines { lines(width: s.width > 0 ? s.width : .infinity, atMost: most, font: font) { $0.leading = options.contains(.usesFontLeading) ? .all : .between } }
            let t = laid(0), fit = max(1, s.height > 0 ? t.lines.prefix { $0.top + $0.height <= s.height + 0.5 }.count : .max)
            guard fit < t.lines.count else { return CGSize(width: t.bare, height: t.whole.height) }
            // Only the lines count that there is room for.
            if options.contains(.truncatesLastVisibleLine) { let t = laid(fit); return CGSize(width: t.bare, height: t.whole.height) }
            let units = Array(string.utf16), end = units[..<t.lines[fit - 1].range.upperBound].lastIndex { ![10, 13, 0x20, 0x2028, 0x2029].contains($0) }.map { $0 + 1 } ?? 0
            let some = attributedSubstring(from: NSRange(location: 0, length: end)).lines(width: s.width > 0 ? s.width : .infinity, font: font)
            return CGSize(width: some.bare, height: t.lines[fit - 1].top + t.lines[fit - 1].height)
        }())
    }
}

nonisolated extension NSAttributedString {
    /// Whether there is a picture in a part of it.
    /// Pictures and files don't go into plain RTF.
    public func prefersRTFD(in r: NSRange) -> Bool { containsAttachments(in: r) }
    public func containsAttachments(in r: NSRange) -> Bool {
        var has = false
        enumerateAttribute(.attachment, in: r) { a, one, stop in
            guard a != nil else { return }
            has = has || (string as NSString).range(of: "\u{FFFC}", range: one).length > 0
            stop.pointee = ObjCBool(has)
        }
        return has
    }
}
nonisolated extension NSMutableAttributedString {
    /// What a part has of a paragraph gets the style that it begins with all along, and only its own letter a picture.
    @objc open func fixAttributes(in r: NSRange) {
        guard r.length > 0 else { return }
        let all = string as NSString
        beginEditing()
        fixFonts(in: r)
        fixStyles(in: r)
        fixPictures(in: r)
        endEditing()
    }
    fileprivate func fixPictures(in r: NSRange) {
        let all = string as NSString
        var bare: [NSRange] = []
        enumerateAttribute(.attachment, in: r) { a, one, _ in if a != nil { for i in one.location..<NSMaxRange(one) where all.character(at: i) != 0xFFFC { bare.append(NSRange(location: i, length: 1)) } } }
        for one in bare { removeAttribute(.attachment, range: one) }
    }
    fileprivate func fixStyles(in r: NSRange) {
        let all = string as NSString
        var at = r.location
        while at < NSMaxRange(r) {
            let one = all.paragraphRange(for: NSRange(location: at, length: 0)), first = attribute(.paragraphStyle, at: at, effectiveRange: nil), same = NSRange(location: at, length: min(NSMaxRange(one), NSMaxRange(r)) - at)
            var has = NSRange()
            _ = attribute(.paragraphStyle, at: at, longestEffectiveRange: &has, in: same)
            if has.length < same.length { if let first { addAttribute(.paragraphStyle, value: first, range: same) } else { removeAttribute(.paragraphStyle, range: same) } }
            at = NSMaxRange(one)
        }
    }
    /// Words of no font get the usual one. (For words that a font doesn't have Apple's looks for another, which isn't done: here those are other fonts.)
    fileprivate func fixFonts(in r: NSRange) {
        guard let font = UIFont(name: "Helvetica", size: 12) else { return }
        var bare: [NSRange] = []
        enumerateAttribute(.font, in: r) { f, one, _ in if f == nil { bare.append(one) } }
        for one in bare { addAttribute(.font, value: font, range: one) }
    }
}

// MARK: The storage

@_foreign public nonisolated struct NSTextStorageEditActions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let editedAttributes = Self(rawValue: 1), editedCharacters = Self(rawValue: 2) }
public protocol NSTextStorageDelegate: NSObjectProtocol {
    func textStorage(_ s: NSTextStorage, willProcessEditing: NSTextStorage.EditActions, range: NSRange, changeInLength: Int)
    func textStorage(_ s: NSTextStorage, didProcessEditing: NSTextStorage.EditActions, range: NSRange, changeInLength: Int)
}
extension NSTextStorageDelegate {
    public func textStorage(_ s: NSTextStorage, willProcessEditing: NSTextStorage.EditActions, range: NSRange, changeInLength: Int) {}
    public func textStorage(_ s: NSTextStorage, didProcessEditing: NSTextStorage.EditActions, range: NSRange, changeInLength: Int) {}
}
/// A text that tells its layouts and its delegate of each edit, once, when the last `endEditing` comes.
open nonisolated class NSTextStorage: NSMutableAttributedString, @unchecked Sendable {
    public typealias EditActions = NSTextStorageEditActions
    public convenience init() { self.init(string: "") }
    open var delegate: (any NSTextStorageDelegate)? { get { told } set { told = newValue } }
    nonisolated(unsafe) private weak var told: (any NSTextStorageDelegate)?
    open private(set) var layoutManagers: [NSLayoutManager] { get { layouts } set { layouts = newValue } }
    nonisolated(unsafe) private var layouts: [NSLayoutManager] = []
    private var open = 0, processing = false
    /// Whether the newer layout has it, which takes words of no font as they are.
    private var isNewer: Bool { watcher != nil || layouts.contains { l in nonisolated(unsafe) let l = l; return MainActor.assumeIsolated { l.startsParagraphsApart } } }
    public override init(string s: String, attributes a: [NSAttributedString.Key: Any]? = nil) { super.init(string: s, attributes: a); made() }
    public override init(attributedString t: NSAttributedString) { super.init(attributedString: t); made() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    private func made() { (processing, editedRange) = (true, NSRange(location: 0, length: length)); fix(); (processing, editedRange, editedMask, changeInLength) = (false, NSRange(location: NSNotFound, length: 0), [], 0) }
    /// The newer text layout's text, which hears of every edit too.
    @MainActor open var textStorageObserver: (any NSTextStorageObserving)? { get { watcher } set { watcher = newValue } }
    nonisolated(unsafe) private weak var watcher: (any NSTextStorageObserving)?
    public private(set) var editedMask: EditActions = [], editedRange = NSRange(location: NSNotFound, length: 0), changeInLength = 0
    open func addLayoutManager(_ m: NSLayoutManager) { layouts.append(m); m.textStorage = self }
    /// From where the last of a view is let go too, which says no actor.
    open func removeLayoutManager(_ m: NSLayoutManager) { nonisolated(unsafe) let (own, m) = (self, m); MainActor.assumeIsolated { own.layouts.removeAll { $0 === m }; if m.textStorage === own { m.textStorage = nil } } }

    open override func beginEditing() { open += 1 }
    open override func endEditing() { open -= 1; if open == 0, !processing, !editedMask.isEmpty { processEditing() } }
    open func edited(_ mask: EditActions, range: NSRange, changeInLength delta: Int) {
        let new = NSRange(location: range.location, length: range.length + delta)
        if editedMask.isEmpty { editedRange = new } else {
            // The range so far, in the text as it is now, and the new one together.
            let end = max(NSMaxRange(editedRange) + (range.location <= NSMaxRange(editedRange) ? delta : 0), NSMaxRange(new)), start = min(editedRange.location, new.location)
            editedRange = NSRange(location: start, length: end - start)
        }
        editedMask.formUnion(mask)
        changeInLength += delta
        if open == 0, !processing { processEditing() }
    }
    open func processEditing() {
        nonisolated(unsafe) let own = self
        MainActor.assumeIsolated {
            own.processing = true
            NotificationCenter.default.post(name: Self.willProcessEditingNotification, object: own)
            own.told?.textStorage(own, willProcessEditing: own.editedMask, range: own.editedRange, changeInLength: own.changeInLength)
            // An app's own kind of text says itself what it does with what has changed.
            if own.fixesAttributesLazily { own.fix() } else { own.invalidateAttributes(in: own.editedRange) }
            NotificationCenter.default.post(name: Self.didProcessEditingNotification, object: own)
            own.told?.textStorage(own, didProcessEditing: own.editedMask, range: own.editedRange, changeInLength: own.changeInLength)
            for one in own.layouts { one.processEditing(for: own, edited: own.editedMask, range: own.editedRange, changeInLength: own.changeInLength, invalidatedRange: own.editedRange) }
            own.watcher?.processEditing(for: own, edited: own.editedMask, range: own.editedRange, changeInLength: own.changeInLength, invalidatedRange: own.editedRange)
            own.processing = false
        }
        (editedMask, editedRange, changeInLength) = ([], NSRange(location: NSNotFound, length: 0), 0)
    }
    public static let willProcessEditingNotification = NSNotification.Name("NSTextStorageWillProcessEditingNotification"), didProcessEditingNotification = NSNotification.Name("NSTextStorageDidProcessEditingNotification")
    /// Looks are mended at once here, whenever a text says it does it.
    open var fixesAttributesLazily: Bool { type(of: self) == NSTextStorage.self }
    open func invalidateAttributes(in r: NSRange) { fixAttributes(in: r) }
    open func ensureAttributesAreFixed(in: NSRange) {}
    /// What has changed is fixed for the older layout, which wants a font for all words; the newer one takes them as they are. Paragraphs are always of one style.
    open override func fixAttributes(in r: NSRange) { if processing { fix(r) } else { super.fixAttributes(in: r) } }
    private func fix() { fix(editedRange) }
    private func fix(_ given: NSRange) {
        let r = NSRange(location: min(given.location, length), length: max(0, min(NSMaxRange(given), length) - given.location))
        guard r.length > 0 else { return }
        if !isNewer { fixFonts(in: r) }
        fixPictures(in: r)
        let all = (string as NSString).paragraphRange(for: r)
        var has = NSRange()
        _ = attribute(.paragraphStyle, at: all.location, longestEffectiveRange: &has, in: all)
        if has.length < all.length { fixStyles(in: all) }
    }
    // The usual text keeps the words and the looks; every way of changing them ends in one of these two.
    open override func replaceCharacters(in range: NSRange, with s: String) { beginEditing(); super.replaceCharacters(in: range, with: s); edited(.editedCharacters, range: range, changeInLength: s.utf16.count - range.length); endEditing() }
    open override func setAttributes(_ a: [NSAttributedString.Key: Any]?, range: NSRange) { beginEditing(); super.setAttributes(a, range: range); edited(.editedAttributes, range: range, changeInLength: 0); endEditing() }
}

// MARK: The layout

@_foreign public nonisolated enum NSTextLayoutOrientation: Int, Sendable { case horizontal, vertical }
/// Who says whether lines stand under each other or beside each other.
public protocol NSTextLayoutOrientationProvider { var layoutOrientation: NSLayoutManager.TextLayoutOrientation { get } }
open class NSTextContainer: NSObject, NSSecureCoding, NSTextLayoutOrientationProvider {
    open var layoutOrientation: NSLayoutManager.TextLayoutOrientation { .horizontal }
    open var size: CGSize, widthTracksTextView = false, heightTracksTextView = false
    open var lineFragmentPadding: CGFloat = 5 { didSet { if lineFragmentPadding != oldValue { changed() } } }
    open var maximumNumberOfLines = 0 { didSet { if maximumNumberOfLines != oldValue { changed() } } }
    open var lineBreakMode = NSLineBreakMode.byWordWrapping { didSet { if lineBreakMode != oldValue { changed() } } }
    open var exclusionPaths: [UIBezierPath] = [] { didSet { changed() } }
    private func changed() { layoutManager?.invalidateLayout(forCharacterRange: NSRange(), actualCharacterRange: nil); textLayoutManager?.changed() }
    /// The view that shows it is told of words and looks that change, whoever changes them.
    var reshaped: (() -> Void)?
    open weak var layoutManager: NSLayoutManager?
    open internal(set) weak var textLayoutManager: NSTextLayoutManager?
    open func replaceLayoutManager(_ m: NSLayoutManager) {
        guard let old = layoutManager, old !== m else { return }
        if let s = old.textStorage { s.removeLayoutManager(old); s.addLayoutManager(m) }
        while let c = old.textContainers.first { old.removeTextContainer(at: 0); m.addTextContainer(c) }
    }
    public init(size: CGSize) { self.size = size }
    @MainActor public override convenience init() { self.init(size: .zero) }
    open nonisolated override var description: String {
        nonisolated(unsafe) let own = self
        return MainActor.assumeIsolated { "<NSTextContainer: \(whereabouts(own)) size = (\(String(format: "%f,%f", Double(own.size.width), Double(own.size.height)))); widthTracksTextView = \(own.widthTracksTextView ? "YES" : "NO"); heightTracksTextView = \(own.heightTracksTextView ? "YES" : "NO")>; exclusionPaths = \(whereabouts(own.exclusionPaths as NSArray)); lineBreakMode = \(own.lineBreakMode.rawValue)" }
    }
    open nonisolated class var supportsSecureCoding: Bool { true }
    open nonisolated func encode(with c: NSCoder) {
        nonisolated(unsafe) let (c, own) = (c, self)
        MainActor.assumeIsolated {
            c.encode(own.size, forKey: "NSSize")
            for (k, v) in [("NSWidthTracks", own.widthTracksTextView), ("NSHeightTracks", own.heightTracksTextView)] { c.encode(v, forKey: k) }
            c.encode(Double(own.lineFragmentPadding), forKey: "NSLineFragmentPadding")
            c.encode(own.maximumNumberOfLines, forKey: "NSMaximumNumberOfLines")
            c.encode(own.lineBreakMode.rawValue, forKey: "NSLineBreakMode")
            c.encode(own.exclusionPaths as NSArray, forKey: "NSExclusionPaths")
        }
    }
    public required init(coder c: NSCoder) {
        size = c.decodeCGSize(forKey: "NSSize")
        super.init()
        (widthTracksTextView, heightTracksTextView) = (c.decodeBool(forKey: "NSWidthTracks"), c.decodeBool(forKey: "NSHeightTracks"))
        (lineFragmentPadding, maximumNumberOfLines) = (CGFloat(c.decodeDouble(forKey: "NSLineFragmentPadding")), c.decodeInteger(forKey: "NSMaximumNumberOfLines"))
        lineBreakMode = NSLineBreakMode(rawValue: c.decodeInteger(forKey: "NSLineBreakMode")) ?? .byWordWrapping
        exclusionPaths = c.decodeArrayOfObjects(ofClass: UIBezierPath.self, forKey: "NSExclusionPaths") ?? []
    }
    open var isSimpleRectangularTextContainer: Bool { exclusionPaths.isEmpty && maximumNumberOfLines == 0 }
    open func lineFragmentRect(forProposedRect r: CGRect, at i: Int, writingDirection: NSWritingDirection, remaining: UnsafeMutablePointer<CGRect>?) -> CGRect { CGRect(x: 0, y: r.minY, width: min(size.width, r.width), height: r.height) }
}
public protocol NSLayoutManagerDelegate: NSObjectProtocol {
    func layoutManager(_ m: NSLayoutManager, shouldGenerateGlyphs: UnsafePointer<CGGlyph>, properties: UnsafePointer<NSLayoutManager.GlyphProperty>, characterIndexes: UnsafePointer<Int>, font: UIFont, forGlyphRange: NSRange) -> Int
    func layoutManager(_ m: NSLayoutManager, shouldSetLineFragmentRect: UnsafeMutablePointer<CGRect>, lineFragmentUsedRect: UnsafeMutablePointer<CGRect>, baselineOffset: UnsafeMutablePointer<CGFloat>, in: NSTextContainer, forGlyphRange: NSRange) -> Bool
    func layoutManager(_ m: NSLayoutManager, shouldUse: NSLayoutManager.ControlCharacterAction, forControlCharacterAt: Int) -> NSLayoutManager.ControlCharacterAction
    func layoutManager(_ m: NSLayoutManager, boundingBoxForControlGlyphAt: Int, for: NSTextContainer, proposedLineFragment: CGRect, glyphPosition: CGPoint, characterIndex: Int) -> CGRect
    func layoutManager(_ m: NSLayoutManager, lineSpacingAfterGlyphAt: Int, withProposedLineFragmentRect: CGRect) -> CGFloat
    func layoutManager(_ m: NSLayoutManager, paragraphSpacingBeforeGlyphAt: Int, withProposedLineFragmentRect: CGRect) -> CGFloat
    func layoutManager(_ m: NSLayoutManager, paragraphSpacingAfterGlyphAt: Int, withProposedLineFragmentRect: CGRect) -> CGFloat
    func layoutManager(_ m: NSLayoutManager, shouldBreakLineByWordBeforeCharacterAt: Int) -> Bool
    func layoutManager(_ m: NSLayoutManager, shouldBreakLineByHyphenatingBeforeCharacterAt: Int) -> Bool
    func layoutManagerDidInvalidateLayout(_ m: NSLayoutManager)
    func layoutManager(_ m: NSLayoutManager, didCompleteLayoutFor: NSTextContainer?, atEnd: Bool)
    func layoutManager(_ m: NSLayoutManager, textContainer: NSTextContainer, didChangeGeometryFrom: CGSize)
}
extension NSLayoutManagerDelegate {
    public func layoutManager(_ m: NSLayoutManager, shouldGenerateGlyphs: UnsafePointer<CGGlyph>, properties: UnsafePointer<NSLayoutManager.GlyphProperty>, characterIndexes: UnsafePointer<Int>, font: UIFont, forGlyphRange: NSRange) -> Int { 0 }
    public func layoutManager(_ m: NSLayoutManager, shouldSetLineFragmentRect: UnsafeMutablePointer<CGRect>, lineFragmentUsedRect: UnsafeMutablePointer<CGRect>, baselineOffset: UnsafeMutablePointer<CGFloat>, in: NSTextContainer, forGlyphRange: NSRange) -> Bool { false }
    public func layoutManager(_ m: NSLayoutManager, shouldUse a: NSLayoutManager.ControlCharacterAction, forControlCharacterAt: Int) -> NSLayoutManager.ControlCharacterAction { a }
    public func layoutManager(_ m: NSLayoutManager, boundingBoxForControlGlyphAt: Int, for: NSTextContainer, proposedLineFragment: CGRect, glyphPosition: CGPoint, characterIndex: Int) -> CGRect { .zero }
    // No number is: as the paragraph's style says.
    public func layoutManager(_ m: NSLayoutManager, lineSpacingAfterGlyphAt: Int, withProposedLineFragmentRect: CGRect) -> CGFloat { .nan }
    public func layoutManager(_ m: NSLayoutManager, paragraphSpacingBeforeGlyphAt: Int, withProposedLineFragmentRect: CGRect) -> CGFloat { .nan }
    public func layoutManager(_ m: NSLayoutManager, paragraphSpacingAfterGlyphAt: Int, withProposedLineFragmentRect: CGRect) -> CGFloat { .nan }
    public func layoutManager(_ m: NSLayoutManager, shouldBreakLineByWordBeforeCharacterAt: Int) -> Bool { true }
    public func layoutManager(_ m: NSLayoutManager, shouldBreakLineByHyphenatingBeforeCharacterAt: Int) -> Bool { true }
    public func layoutManagerDidInvalidateLayout(_ m: NSLayoutManager) {}
    public func layoutManager(_ m: NSLayoutManager, didCompleteLayoutFor: NSTextContainer?, atEnd: Bool) {}
    public func layoutManager(_ m: NSLayoutManager, textContainer: NSTextContainer, didChangeGeometryFrom: CGSize) {}
}
@_foreign public nonisolated struct NSGlyphProperty: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let null = Self(rawValue: 1), controlCharacter = Self(rawValue: 2), elastic = Self(rawValue: 4), nonBaseCharacter = Self(rawValue: 8) }
@_foreign public nonisolated struct NSControlCharacterAction: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let zeroAdvancement = Self(rawValue: 1), whitespace = Self(rawValue: 2), horizontalTab = Self(rawValue: 4), lineBreak = Self(rawValue: 8), paragraphBreak = Self(rawValue: 16), containerBreak = Self(rawValue: 32) }
open class NSLayoutManager: NSObject, NSSecureCoding {
    public typealias GlyphProperty = NSGlyphProperty
    public typealias TextLayoutOrientation = NSTextLayoutOrientation
    public typealias ControlCharacterAction = NSControlCharacterAction
    open weak var textStorage: NSTextStorage?
    open weak var delegate: (any NSLayoutManagerDelegate)?
    open private(set) var textContainers: [NSTextContainer] = []
    open var usesFontLeading = true { didSet { laid = nil } }
    /// An iPhone shows only blanks by a sign, and not tabs or the ends of lines; and letters that control something as one types them.
    open var showsInvisibleCharacters = false { didSet { if showsInvisibleCharacters != oldValue { laid = nil } } }
    open var showsControlCharacters = false { didSet { if showsControlCharacters != oldValue { laid = nil } } }
    private func sign(for u: UInt16) -> String? {
        if u == 0x20 { return showsInvisibleCharacters ? "\u{25CA}" : nil }
        return showsControlCharacters && u < 0x20 && !(9...13 ~= u) ? "^\(Character(UnicodeScalar(UInt8(u + 0x40))))" : nil
    }
    open var allowsNonContiguousLayout = false, usesDefaultHyphenation = false, limitsLayoutForSuspiciousContents = false
    open var hasNonContiguousLayout: Bool { false }
    /// Whether a paragraph that is read from the right stands there, in the newer layout.
    var sidesByWords = true { didSet { laid = nil } }
    @MainActor public override init() { super.init() }
    open nonisolated class var supportsSecureCoding: Bool { true }
    /// With its containers, and with its text if that is in the archive too.
    open nonisolated func encode(with c: NSCoder) {
        nonisolated(unsafe) let (c, own) = (c, self)
        MainActor.assumeIsolated {
            for (k, v) in [("NSUsesFontLeading", own.usesFontLeading), ("NSNonContiguous", own.allowsNonContiguousLayout), ("NSHyphenation", own.usesDefaultHyphenation), ("NSLimits", own.limitsLayoutForSuspiciousContents)] { c.encode(v, forKey: k) }
            c.encode(own.textContainers as NSArray, forKey: "NSTextContainers")
            c.encodeConditionalObject(own.textStorage, forKey: "NSTextStorage")
        }
    }
    public required init?(coder c: NSCoder) {
        super.init()
        (usesFontLeading, allowsNonContiguousLayout) = (c.decodeBool(forKey: "NSUsesFontLeading"), c.decodeBool(forKey: "NSNonContiguous"))
        (usesDefaultHyphenation, limitsLayoutForSuspiciousContents) = (c.decodeBool(forKey: "NSHyphenation"), c.decodeBool(forKey: "NSLimits"))
        for one in c.decodeArrayOfObjects(ofClass: NSTextContainer.self, forKey: "NSTextContainers") ?? [] { addTextContainer(one) }
        if textStorage == nil { c.decodeObject(of: NSTextStorage.self, forKey: "NSTextStorage")?.addLayoutManager(self) }
    }
    /// The letters around one that stand where their font's widths put them: those of one look, up to where two stand nearer to each other than that or farther.
    open func range(ofNominallySpacedGlyphsContaining i: Int) -> NSRange {
        var r = NSRange(location: i, length: 1)
        guard let s = textStorage, i < s.length else { return NSRange(location: i, length: 0) }
        let a = s.attributes(at: i, longestEffectiveRange: &r, in: lineFragmentGlyphRange(i)), way = lines.text.ways
        if CoreGraphics.number(a[.kern]) ?? 0 != 0 || CoreGraphics.number(a[.tracking]) ?? 0 != 0 || way?.isLeftward(i) == true { return NSRange(location: i, length: 1) }
        guard a[.kern] == nil, let f = a[.font] as? UIFont else { return r }
        let units = s.string as NSString
        func isApart(_ i: Int) -> Bool { way?.isLeftward(i) == true || f.kern(UInt32(units.character(at: i - 1)), UInt32(units.character(at: i))) != 0 }
        var from = i, to = i + 1
        while from > r.location, !isApart(from) { from -= 1 }
        while to < NSMaxRange(r), !isApart(to) { to += 1 }
        return NSRange(location: from, length: to - from)
    }
    private func lineFragmentGlyphRange(_ i: Int) -> NSRange { var r = NSRange(); _ = lineFragmentRect(forGlyphAt: i, effectiveRange: &r); return r }
    /// Words go on into the next container where one is full.
    open func addTextContainer(_ c: NSTextContainer) { textContainers.append(c); c.layoutManager = self; laid = nil }
    open func insertTextContainer(_ c: NSTextContainer, at i: Int) { textContainers.insert(c, at: i); c.layoutManager = self; laid = nil }
    open func removeTextContainer(at i: Int) { textContainers.remove(at: i).layoutManager = nil; laid = nil }
    open func textContainerChangedGeometry(_ c: NSTextContainer) { laid = nil; laysAtOnce() }
    /// A container of the newer text layout, which isn't told of this one.
    func adopt(_ c: NSTextContainer?) { textContainers = c.map { [$0] } ?? [] }
    // MARK: The lines. A glyph for each UTF-16 unit.

    /// What no line has to do with: how letters look only as long as somebody says so, and paragraphs that aren't shown.
    var overlay: [(range: NSRange, a: [NSAttributedString.Key: Any])] = [] { didSet { painted = nil } }
    /// How a text view has its links.
    var links: [NSAttributedString.Key: Any] = [:] { didSet { if !(links as NSDictionary).isEqual(oldValue as NSDictionary) { painted = nil; if Self.takesRoom(links) != Self.takesRoom(oldValue) || Self.takesRoom(links) { laid = nil } } } }
    /// The newer way to lay out text has links as wide as they are drawn.
    private static func takesRoom(_ a: [NSAttributedString.Key: Any]) -> Bool { a[.font] != nil || a[.kern] != nil || a[.tracking] != nil || a[.paragraphStyle] != nil || a[.baselineOffset] != nil }
    /// The colours of words that are marked as with a pen.
    var marks: [(range: NSRange, a: [NSAttributedString.Key: Any])] = [] { didSet { if !marks.elementsEqual(oldValue, by: { $0.range == $1.range && ($0.a as NSDictionary).isEqual($1.a as NSDictionary) }) { painted = nil } } }
    /// Dates, places and the like that a text view found have a pale line under them, and not the looks of links.
    private static let paleLine: [NSAttributedString.Key: Any] = [.underlineStyle: 1, .underlineColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.459) : UIColor(white: 0, alpha: 0.259) }]
    private var painted: NSTextStorage?
    var folds: [NSRange] = []
    private var looks: NSTextStorage? {
        guard !overlay.isEmpty || !links.isEmpty || !marks.isEmpty, let s = textStorage else { return textStorage }
        if let painted { return painted }
        let whole = NSRange(location: 0, length: s.length)
        var at: [NSRange] = [], pale: [NSRange] = []
        s.enumerateAttribute(.link, in: whole) { v, r, _ in if let v { if (v as? URL)?.scheme == "x-apple-data-detectors" { pale.append(r) } else if !links.isEmpty { at.append(r) } } }
        if overlay.isEmpty, at.isEmpty, pale.isEmpty, marks.isEmpty { painted = s; return s }
        let all = NSTextStorage(attributedString: s)
        for one in marks { all.addAttributes(one.a, range: NSIntersectionRange(one.range, whole)) }
        for r in at { all.addAttributes(links, range: r) }
        for r in pale { all.addAttributes(Self.paleLine, range: r) }
        for one in overlay { all.addAttributes(one.a, range: NSIntersectionRange(one.range, whole)) }
        painted = all
        return all
    }
    /// `tops` is where the letters of each line begin, under what a paragraph keeps free over it.
    private struct Laid { var text: TextLines, rects: [CGRect] = [], used: [CGRect] = [], bases: [CGFloat] = [], tops: [CGFloat] = [], sizes: [CGSize], whole: [CGRect] = [], count: Int }
    /// The one before is kept, for who asks how high a text is in turns with who draws it.
    private var laid: Laid? { didSet { if laid == nil { spare = nil } } }
    private var spare: Laid?, properties: [GlyphProperty]?
    /// Around shapes, whether a paragraph begins under the one before it, as in the newer of Apple's two ways to lay out text.
    var startsParagraphsApart = false
    open func processEditing(for storage: NSTextStorage, edited: NSTextStorage.EditActions, range: NSRange, changeInLength: Int, invalidatedRange: NSRange) { (laid, painted) = (nil, nil); for c in textContainers { c.reshaped?() }; if !startsParagraphsApart { laysAtOnce() } }
    /// Text is laid out when somebody looks at it, but for those of an app's who would hear of it at once: its own attachments, and the delegate of the older text layout.
    func laysAtOnce() {
        guard !textContainers.isEmpty, let textStorage else { return }
        if delegate != nil && !startsParagraphsApart { _ = lines; return }
        guard NSTextAttachment.hasOwn else { return }
        var some = false
        textStorage.enumerateAttribute(.attachment, in: NSRange(location: 0, length: textStorage.length)) { v, _, stop in if (v as? NSTextAttachment)?.isAsked == true { some = true; stop.pointee = true } }
        if some { _ = lines }
    }
    open func invalidateLayout(forCharacterRange: NSRange, actualCharacterRange a: NSRangePointer?) { let was = laid != nil; (laid, painted) = (nil, nil); a?.pointee = forCharacterRange; if was { delegate?.layoutManagerDidInvalidateLayout(self); for c in textContainers { c.reshaped?() } } }
    open func invalidateGlyphs(forCharacterRange: NSRange, changeInLength: Int, actualCharacterRange a: NSRangePointer?) { laid = nil; a?.pointee = forCharacterRange }
    open func invalidateDisplay(forCharacterRange: NSRange) {}
    open func invalidateDisplay(forGlyphRange: NSRange) {}
    /// Whether it lays out what somebody writes: what is read from the right then stands there.
    var writes = false
    /// The newer text layout sees to it that the text is there.
    var before: (() -> Void)?
    private var lines: Laid {
        before?()
        let sizes = textContainers.map(\.size)
        if let laid, laid.sizes == sizes { return laid }
        if let one = spare, one.sizes == sizes { spare = laid; laid = one; return one }
        let last = delegate == nil ? laid : nil
        guard let c = textContainers.first else { return Laid(text: NSAttributedString().lines(), sizes: [], count: 0) }
        func isEndless(_ c: NSTextContainer) -> Bool { c.size.width <= 0 || c.size.width > 1e6 }
        let size = c.size, storage = (startsParagraphsApart && Self.takesRoom(links) ? looks : textStorage) ?? NSTextStorage(), pad = c.lineFragmentPadding, endless = isEndless(c), count = storage.length
        func around(_ c: NSTextContainer) -> ((CGFloat, CGFloat) -> (top: CGFloat, spaces: [TextLines.Space]))? {
            if c.exclusionPaths.isEmpty { return nil }
            let shapes = c.exclusionPaths.map { Obstacle($0.cgPath, evenOdd: $0.usesEvenOddFillRule) }
            return { c.around(shapes, $0, $1, isEndless(c) ? 1e7 : c.size.width) }
        }
        func cutting(_ c: NSTextContainer) -> NSLineBreakMode { startsParagraphsApart && c.lineBreakMode == .byClipping ? .byWordWrapping : c.lineBreakMode }
        let isPaged = (textContainers.count > 1 || size.height > 0 && size.height < 1e6)
        let pages = !isPaged ? [] : textContainers.map { c in
            TextLines.Page(width: isEndless(c) ? .infinity : max(0, c.size.width - 2 * c.lineFragmentPadding), height: c.size.height > 0 ? c.size.height : .infinity, pad: c.lineFragmentPadding, lines: c.maximumNumberOfLines, cutting: cutting(c), around: around(c))
        }
        func set(_ hidden: [CGFloat?]?) -> TextLines { storage.lines(width: endless ? .infinity : max(0, size.width - 2 * pad), atMost: c.maximumNumberOfLines, font: .bare, hidden: hidden) { way in
            (way.sides, way.isNewer, way.usualHyphens) = (startsParagraphsApart && sidesByWords, startsParagraphsApart, usesDefaultHyphenation ? 1 : 0)
            (way.isOlder, way.asLettersAre, way.leading) = (!startsParagraphsApart, !writes, usesFontLeading ? .all : .none)
            (way.cutting, way.pad, way.container) = (cutting(c), pad, c)
            if let delegate {
                way.mayEnd = { $1 ? delegate.layoutManager(self, shouldBreakLineByHyphenatingBeforeCharacterAt: $0) : delegate.layoutManager(self, shouldBreakLineByWordBeforeCharacterAt: $0) }
                let units = Array(storage.string.utf16)
                // It is asked over the first line of a paragraph and under the one that its end is in.
                way.gaps = { r, rect in
                    func told(_ v: CGFloat) -> CGFloat? { v.isNaN ? nil : v }
                    let starts = r.lowerBound == 0 || Self.isEnd(units[r.lowerBound - 1]), ends = !r.isEmpty && Self.isEnd(units[r.upperBound - 1]), last = max(r.lowerBound, r.upperBound - 1)
                    let line = told(delegate.layoutManager(self, lineSpacingAfterGlyphAt: max(r.lowerBound, last - (ends ? 1 : 0)), withProposedLineFragmentRect: rect))
                    return (line, starts ? told(delegate.layoutManager(self, paragraphSpacingBeforeGlyphAt: r.lowerBound, withProposedLineFragmentRect: rect)) : nil, ends ? told(delegate.layoutManager(self, paragraphSpacingAfterGlyphAt: last, withProposedLineFragmentRect: rect)) : nil)
                }
            }
            if let mayEnd { way.mayEnd = mayEnd }
            way.pages = pages
            if textContainers.contains(where: { !$0.exclusionPaths.isEmpty }) { (way.sharesRows, way.around) = (!startsParagraphsApart, around(c)) }
        } }
        var hidden = hidden(storage)
        if let delegate, var all = hidden, case let boxes = all.indices.filter({ all[$0] == -1 }), !boxes.isEmpty {
            // How wide these are is asked with the line that they come into.
            for i in boxes { all[i] = 0 }
            let first = set(all)
            var line = -1, more: CGFloat = 0
            for i in boxes {
                guard let n = first.lines.firstIndex(where: { $0.range.contains(i) }) else { continue }
                if n != line { (line, more) = (n, 0) }
                let l = first.lines[n], w = delegate.layoutManager(self, boundingBoxForControlGlyphAt: i, for: c, proposedLineFragment: CGRect(x: 0, y: l.top, width: c.size.width, height: l.height), glyphPosition: CGPoint(x: l.x + first.pens[i] + more, y: 0), characterIndex: i).width
                all[i] = w
                more += w
            }
            hidden = all
        }
        let text = set(hidden)
        var out = Laid(text: text, sizes: sizes, whole: textContainers.map { _ in .null }, count: count), down: CGFloat = 0, end: CGFloat = 0
        for (i, line) in text.lines.enumerated() {
            let c = textContainers[line.page], size = c.size, pad = c.lineFragmentPadding, endless = isEndless(c)
            if i > 0, text.lines[i - 1].page != line.page { (down, end) = (0, 0) }
            // What is under a line is there where the text goes on, in another container too.
            let more = (i + 1 < text.lines.count || text.unlaid < count) && (line.space == nil || text.unlaid < count || text.lines.last!.top > line.top || text.lines.last!.page != line.page), top = line.edge ?? (line.space == nil ? end : line.top)
            end = line.top + line.height + (more ? line.gap : 0)
            var rect = CGRect(x: 0, y: top + down, width: endless ? text.size.width + 2 * pad : size.width, height: end - top)
            if let s = line.space { (rect.origin.x, rect.size.width) = (s.from, s.to - s.from) }
            // What is free over a paragraph and under it isn't used.
            var used = CGRect(x: line.x, y: line.top + down, width: line.space == nil ? line.full + 2 * pad : min(line.full + 2 * pad, rect.maxX - line.x), height: end - line.top - (more ? line.after : 0)), base = line.baseline - top
            // What is read from the right has its blanks at the left.
            if text.ways?.level(ofParagraphAt: line.range.lowerBound) ?? 0 & 1 == 1 { used.origin.x -= line.hang; used.size.width = line.width + line.hang + 2 * pad }
            let was = rect.height
            if let delegate, !line.range.isEmpty { laid = Laid(text: text, sizes: sizes, count: count); _ = delegate.layoutManager(self, shouldSetLineFragmentRect: &rect, lineFragmentUsedRect: &used, baselineOffset: &base, in: c, forGlyphRange: NSRange(line.range)) }
            if folds.contains(where: { NSLocationInRange(line.range.lowerBound, $0) }) { rect.size.height = 0; used.size.height = 0 }
            out.tops.append(line.top + down)
            down += rect.height - was
            out.rects.append(rect); out.used.append(used); out.bases.append(base)
            // What a container uses has room for the line as it was before it got its dots.
            if line.gone != nil { used.size.width = max(used.width, line.uncut + 2 * pad) }
            out.whole[line.page] = out.whole[line.page].union(used)
        }
        for one in text.boxes { if let all = one.whole { out.whole[0] = out.whole[0].union(all.offsetBy(dx: pad, dy: 0)) } }
        (laid, spare) = (out, last)
        if let delegate { for (i, c) in textContainers.enumerated() where !isPaged || i == 0 || text.lines.contains(where: { $0.page == i }) { delegate.layoutManager(self, didCompleteLayoutFor: c, atEnd: text.unlaid == count && text.lines.last?.page ?? 0 <= i) } }
        return out
    }
    /// Whether the newer text layout's delegate lets a line end before a letter, with a hyphen or without.
    var mayEnd: ((Int, Bool) -> Bool)?
    /// How wide the units are that a delegate says something of: what it has no sign for takes no room, or as much as it says (-1 here), or goes to the next tab (.nan).
    private func hidden(_ storage: NSTextStorage) -> [CGFloat?]? {
        var all = told(storage)
        guard showsInvisibleCharacters || showsControlCharacters else { return all }
        for (i, u) in storage.string.utf16.enumerated() where all?[i] == nil {
            guard let s = sign(for: u) else { continue }
            if all == nil { all = Array(repeating: nil, count: storage.length) }
            all![i] = NSAttributedString(string: s, attributes: storage.attributes(at: i, effectiveRange: nil)).lines(font: .bare).lines.first?.width ?? 0
        }
        return all
    }
    private func told(_ storage: NSTextStorage) -> [CGFloat?]? {
        guard let delegate, storage.length > 0 else { return nil }
        let count = storage.length
        properties = nil
        var glyphs = [CGGlyph](repeating: 1, count: count), usual = [GlyphProperty](repeating: [], count: count)
        let units = Array(storage.string.utf16), chars = Array(0..<count)
        for (i, u) in units.enumerated() { if u == 0x20 { usual[i] = .elastic } else if u < 0x20 { usual[i] = .controlCharacter }; glyphs[i] = u }
        // It is asked for each stretch of letters that are written alike, of which it may look at the first only.
        var some = false
        storage.enumerateAttributes(in: NSRange(location: 0, length: count)) { a, r, _ in
            glyphs.withUnsafeBufferPointer { g in usual.withUnsafeBufferPointer { p in chars.withUnsafeBufferPointer { c in
                if delegate.layoutManager(self, shouldGenerateGlyphs: g.baseAddress! + r.location, properties: p.baseAddress! + r.location, characterIndexes: c.baseAddress! + r.location, font: a[.font] as? UIFont ?? .bare, forGlyphRange: r) > 0 { some = true }
            } } }
        }
        guard some, let said = properties else { return nil }
        return said.enumerated().map { i, p -> CGFloat? in
            if p.contains(.null) { return 0 }
            guard p.contains(.controlCharacter), units[i] >= 0x20 else { return nil }
            let does = delegate.layoutManager(self, shouldUse: .zeroAdvancement, forControlCharacterAt: i)
            return does.contains(.whitespace) ? -1 : does.contains(.horizontalTab) ? .nan : 0
        }
    }
    open func setGlyphs(_ g: UnsafePointer<CGGlyph>, properties p: UnsafePointer<GlyphProperty>, characterIndexes: UnsafePointer<Int>, font: UIFont, forGlyphRange r: NSRange) {
        var all = properties ?? [GlyphProperty](repeating: [], count: textStorage?.length ?? 0)
        for i in 0..<r.length where characterIndexes[i] < all.count { all[characterIndexes[i]] = p[i] }
        properties = all
    }
    /// A line, as the newer text layout tells of it.
    struct Row { var range = 0..<0, mark: String?, rect = CGRect.zero, x: CGFloat = 0, width: CGFloat = 0, base: CGFloat = 0, top: CGFloat = 0, bottom: CGFloat = 0, font: UIFont? }
    /// The lines of a paragraph; with `extra` the empty one under the last line break is the last paragraph's.
    func rows(_ r: NSRange, extra wanted: Bool) -> [Row] {
        let l = lines
        guard !l.rects.isEmpty else { return [] }
        return (line(of: r.location, l)...line(of: max(r.location, NSMaxRange(r) - (wanted && NSMaxRange(r) == l.count ? 0 : 1)), l)).map { row($0, l) }
    }
    /// A line there is as high as its letters. What its paragraph keeps free under it goes with that one, as what its font does where that counts, and what the paragraph has between lines with the next.
    /// The room that the attachment wants that stands there.
    func room(_ i: Int) -> CGRect? { lines.text.rooms[i] }
    private func row(_ n: Int, _ l: Laid) -> Row {
        let one = l.text.lines[n], high = l.rects[n].height > 0 ? one.height : 0
        func end(_ n: Int) -> CGFloat { let one = l.text.lines[n]; return l.tops[n] + (l.rects[n].height > 0 ? one.height + (n + 1 < l.rects.count ? one.after + (usesFontLeading ? one.lead : 0) : 0) : 0) }
        // The first line of a list's item begins where what stands before it has its room.
        let mark = one.range.isEmpty ? nil : l.text.marks[one.range.lowerBound], lead = mark == nil ? 0 : one.indent
        return Row(range: one.range, mark: mark, rect: CGRect(x: l.rects[n].minX, y: l.tops[n], width: l.rects[n].width, height: high), x: pad + one.x - one.hang - lead, width: max(0, l.used[n].width - 2 * pad) + lead, base: l.bases[n] - (l.tops[n] - l.rects[n].minY), top: n == 0 ? l.rects[0].minY : end(n - 1), bottom: end(n), font: one.range.isEmpty ? nil : textStorage?.attribute(.font, at: one.range.lowerBound, effectiveRange: nil) as? UIFont)
    }
    /// What the paragraphs take of the container.
    var usage: CGRect {
        let l = lines
        guard !l.rects.isEmpty else { return .zero }
        let all = l.rects.indices.map { row($0, l) }, from = all.reduce(.infinity) { min($0, $1.x) }
        return CGRect(x: from, y: 0, width: all.reduce(0) { max($0, $1.x + $1.width) } - from, height: min(floor, all.last!.bottom))
    }
    /// How far from the top a text begins that has a table there whose cells have one border together: that is where a view has its top.
    var head: CGFloat { guard !startsParagraphsApart, case let l = lines, !l.text.boxes.isEmpty else { return 0 }; return max(0, l.whole[0].minY) }
    /// How low the first container goes, and the first letter that there is no room for.
    var floor: CGFloat { textContainers.first.map { $0.size.height > 0 && $0.size.height < 1e6 ? $0.size.height : .infinity } ?? .infinity }
    var reach: Int { lines.text.unlaid }
    var isWhole: Bool { let l = lines; return l.text.unlaid >= l.count && !l.text.truncated }
    /// A piece for each line that the range is in, with the letters it has.
    func segments(_ r: NSRange, toTheEdge: Bool) -> [(range: NSRange, rect: CGRect, base: CGFloat, line: NSRange)] {
        let l = lines
        guard !l.rects.isEmpty else { return [] }
        if toTheEdge, r.length > 0 {
            return chosen(r).map { a, n in let one = l.text.lines[n].range, from = max(one.lowerBound, r.location); return (NSRange(location: from, length: max(0, min(one.upperBound, NSMaxRange(r)) - from)), a, l.bases[n] - (l.tops[n] - l.rects[n].minY), NSRange(one)) }
        }
        return (line(of: r.location, l)...line(of: max(r.location, NSMaxRange(r) - 1), l)).flatMap { n -> [(range: NSRange, rect: CGRect, base: CGFloat, line: NSRange)] in
            let whole = l.text.lines[n], one = whole.range, from = max(one.lowerBound, r.location), own = NSRange(location: from, length: max(0, min(one.upperBound, NSMaxRange(r)) - from))
            let row = row(n, l)
            if own.length == 0 { return [(own, CGRect(x: pen(from), y: row.rect.minY, width: 0, height: row.rect.height), row.base, NSRange(one))] }
            return pieces(own, to: pad(n, l) + whole.x + max(whole.width, whole.whole)).map { (own, CGRect(x: $0.minX, y: row.rect.minY, width: $0.width, height: row.rect.height), row.base, NSRange(one)) }
        }
    }
    func isLeftward(paragraphAt i: Int) -> Bool { let l = lines; return l.text.ways.map { l.count > 0 && $0.level(ofParagraphAt: min(i, l.count - 1)) & 1 == 1 } ?? false }
    func width(at i: Int) -> CGFloat { let l = lines; return l.text.advances.indices.contains(i) ? l.text.advances[i] : 0 }
    /// The place so many lines under another, that far across.
    func beside(_ i: Int, _ more: Int, _ x: CGFloat) -> Int {
        let l = lines
        guard !l.rects.isEmpty else { return i }
        let n = line(of: i, l) + more
        return n < 0 ? 0 : n >= l.rects.count ? l.count : place(CGPoint(x: x, y: l.rects[n].midY))
    }
    func draw(_ r: NSRange, at p: CGPoint, in ctx: CGContext) {
        UIGraphicsPushContext(ctx)
        drawBackground(forGlyphRange: r, at: p)
        drawGlyphs(forGlyphRange: r, at: p)
        UIGraphicsPopContext()
    }
    private func line(of i: Int, _ l: Laid) -> Int {
        var (low, high) = (0, l.text.lines.count - 1)
        while low < high { let mid = (low + high + 1) / 2; if l.text.lines[mid].range.lowerBound <= i { low = mid } else { high = mid - 1 } }
        return max(0, low)
    }
    private func line(at y: CGFloat, _ l: Laid, _ of: Range<Int>, x: CGFloat = 0) -> Int {
        // Cells stand beside each other: it is the line that is nearest, above all from top to bottom.
        if !l.text.boxes.isEmpty {
            func far(_ n: Int) -> (CGFloat, CGFloat) { let r = l.rects[n]; return (max(r.minY - y, y - r.maxY + 0.001, 0), max(r.minX - x, x - r.maxX, 0)) }
            return of.min { far($0) < far($1) } ?? 0
        }
        var (low, high) = (of.lowerBound, of.upperBound - 1)
        while low < high { let mid = (low + high) / 2; if l.rects[mid].maxY > y { high = mid } else { low = mid + 1 } }
        return max(0, low)
    }
    private var pad: CGFloat { textContainers.first?.lineFragmentPadding ?? 0 }
    private func pad(_ n: Int, _ l: Laid) -> CGFloat { textContainers[l.text.lines[n].page].lineFragmentPadding }
    /// The lines that a container has. One that isn't said is the first.
    private func own(_ c: NSTextContainer?, _ l: Laid) -> Range<Int> {
        guard textContainers.count > 1, let c, let page = textContainers.firstIndex(where: { $0 === c }) else { return 0..<(l.text.lines.firstIndex { $0.page > 0 } ?? l.text.lines.count) }
        let from = l.text.lines.firstIndex { $0.page == page } ?? l.text.lines.count
        return from..<(l.text.lines[from...].firstIndex { $0.page != page } ?? l.text.lines.count)
    }
    /// Where the letter at `i` starts, across the container: its right end if it is read from there.
    func pen(_ i: Int) -> CGFloat { let l = lines; guard !l.rects.isEmpty else { return pad }; let n = line(of: i, l), one = l.text.lines[n]; return pad(n, l) + one.x + edge(i, l, one) }
    /// Where a letter of a line begins. In the newer layout two that come nearer to each other each give half of that.
    private func edge(_ i: Int, _ l: Laid, _ line: TextLines.Line) -> CGFloat {
        let x = l.text.caret(whole(i), in: line)
        guard startsParagraphsApart, i > line.range.lowerBound, i < line.range.upperBound, line.gone.map({ i < $0.lowerBound || i > $0.upperBound }) ?? true, let s = textStorage, i < s.length else { return x }
        let units = s.mutableString, (a, b) = (units.character(at: i - 1), units.character(at: i))
        guard a > 0x20, b > 0x20, a < 0x590, b < 0x590, l.text.ways.map({ !$0.isLeftward(i) && !$0.isLeftward(i - 1) }) ?? true else { return x }
        let looks = s.attributes(at: i, effectiveRange: nil), f = looks[.font] as? UIFont ?? .bare, before = s.attribute(.font, at: i - 1, effectiveRange: nil) as? UIFont ?? .bare
        guard f === before || f == before, looks[.tracking] != nil || (looks[.kern] as? NSNumber)?.doubleValue != 0 else { return x }
        return x - f.kern(UInt32(a), UInt32(b)) / 2
    }
    /// In the newer layout a place in the middle of a letter is where that begins.
    private func whole(_ i: Int) -> Int {
        let s = (textStorage?.string ?? "") as NSString
        guard startsParagraphsApart, i > 0, i < s.length else { return i }
        var i = s.rangeOfComposedCharacterSequence(at: i).location
        // Consonants that are written as one are one there.
        while i > 0, (0x900..<0xE00).contains(s.character(at: i)), [0x4D, 0x0D].contains(s.character(at: i - 1) & 0x7F) { i = s.rangeOfComposedCharacterSequence(at: i - 1).location }
        return i
    }
    /// The caret before the letter at `i`. In the older layout it goes down to where the next paragraph begins.
    func caret(_ i: Int) -> CGRect {
        let l = lines
        guard !l.rects.isEmpty else { return CGRect(x: pad, y: 0, width: 2, height: 0) }
        let n = line(of: i, l), one = l.text.lines[n]
        let top = l.rects[n].minY + l.bases[n] - one.ascent
        guard startsParagraphsApart else { return CGRect(x: pen(i), y: top, width: 2, height: max(one.ascent + one.descent + one.named, l.rects[n].maxY - top)) }
        // It reaches over what the font of a text style keeps free under it, but not over what the paragraph does.
        return CGRect(x: pen(i), y: top, width: 2, height: one.ascent + one.descent + max(one.named, min(one.gap - one.after, one.lead)))
    }
    /// How high the line is that a letter stands in, with what its paragraph keeps free under it or without.
    func height(at i: Int, whole: Bool) -> CGFloat { let l = lines; guard !l.rects.isEmpty else { return 0 }; let n = line(of: i, l); return whole ? l.rects[n].height : l.used[n].maxY - l.rects[n].minY }
    /// The place between two letters that is closest to a point.
    func place(_ p: CGPoint, in c: NSTextContainer? = nil) -> Int {
        let l = lines, some = own(c, l)
        guard !some.isEmpty else { return l.rects.isEmpty ? 0 : l.text.unlaid }
        let n = line(at: p.y, l, some, x: p.x), one = l.text.lines[n], x = p.x - pad(n, l) - one.x
        var i = one.range.lowerBound, best = i, far = abs(edge(i, l, one) - x)
        // Beside the line it is where the line begins or ends.
        if let ways = l.text.ways, !one.range.isEmpty, x < 0 || x > one.width { let end = one.range.upperBound; return (x < 0) == (ways.level(ofParagraphAt: i) & 1 == 1) ? ends(end - 1) ? end - 1 : end : i }
        while i < one.range.upperBound, !ends(i) { i = min(one.range.upperBound, i + units(i)); let d = abs(edge(i, l, one) - x); if d < far { (best, far) = (i, d) } }
        return best
    }
    /// The same for who asks for a place and not for a letter: under the text is its end, and a line ends after its blanks.
    func closest(_ p: CGPoint, in c: NSTextContainer? = nil) -> Int {
        let l = lines, some = own(c, l)
        guard let last = some.last, p.y < l.rects[last].maxY else { return place(p, in: c) == 0 && l.count == 0 ? 0 : l.text.unlaid }
        let i = place(p, in: c), n = line(at: p.y, l, some, x: p.x), one = l.text.lines[n], end = one.range.upperBound
        guard !one.range.isEmpty, l.text.ways == nil, i < end, !ends(end - 1) else { return i }
        let x = p.x - pad(n, l) - one.x
        return abs(l.text.pens[end - 1] + l.text.advances[end - 1] - x) < abs(l.text.caret(i, in: one) - x) ? end : i
    }
    /// Where a line ends that a point is past the end of.
    func end(before p: CGPoint) -> Int? {
        let l = lines
        guard !l.rects.isEmpty, case let n = line(at: p.y, l, own(nil, l), x: p.x), case let r = l.text.lines[n].range, !r.isEmpty, !isLeftward(paragraphAt: r.lowerBound), p.x > l.used[n].maxX - pad(n, l) else { return nil }
        return ends(r.upperBound - 1) ? place(p) : r.upperBound
    }
    private func ends(_ i: Int) -> Bool { let s = (textStorage?.string ?? "") as NSString; return i < s.length && (s.character(at: i) == 10 || s.character(at: i) == 13) }
    private func units(_ i: Int) -> Int { max(1, NSMaxRange(((textStorage?.string ?? "") as NSString).rangeOfComposedCharacterSequence(at: i)) - i) }

    open func ensureLayout(for: NSTextContainer) { _ = lines }
    open func ensureLayout(forCharacterRange: NSRange) { _ = lines }
    open func ensureLayout(forGlyphRange: NSRange) { _ = lines }
    open func ensureLayout(forBoundingRect: CGRect, in: NSTextContainer) { _ = lines }
    open func ensureGlyphs(forCharacterRange: NSRange) {}
    open func ensureGlyphs(forGlyphRange: NSRange) {}
    open var numberOfGlyphs: Int { textStorage?.length ?? 0 }
    /// The empty line after a last line break, or the only one of an empty text.
    private var extra: Int? { let l = lines; return l.text.lines.last.flatMap { $0.range.isEmpty && !l.text.truncated ? l.rects.count - 1 : nil } }
    open var extraLineFragmentRect: CGRect { extra.map { lines.rects[$0] } ?? .zero }
    open var extraLineFragmentUsedRect: CGRect { extra.map { lines.used[$0] } ?? .zero }
    open var extraLineFragmentTextContainer: NSTextContainer? { extra.map { textContainers[lines.text.lines[$0].page] } }
    open func setExtraLineFragmentRect(_ r: CGRect, usedRect: CGRect, textContainer: NSTextContainer) { _ = lines; if let extra { laid?.rects[extra] = r; laid?.used[extra] = usedRect } }
    open func propertyForGlyph(at i: Int) -> GlyphProperty { _ = lines; if let properties, properties.indices.contains(i) { return properties[i] }; let u = ((textStorage?.string ?? "") as NSString).character(at: i); return u == 0x20 ? .elastic : u < 0x20 ? .controlCharacter : [] }
    open func usedRect(for c: NSTextContainer) -> CGRect { let w = lines.whole; return textContainers.firstIndex { $0 === c }.map { w[$0].isNull ? .zero : w[$0] } ?? .zero }
    open func glyphRange(for c: NSTextContainer) -> NSRange {
        let l = lines, some = own(c, l)
        return some.isEmpty ? NSRange(location: l.rects.isEmpty ? 0 : l.text.unlaid, length: 0) : NSRange(l.text.lines[some.lowerBound].range.lowerBound..<l.text.lines[some.upperBound - 1].range.upperBound)
    }
    open func glyphRange(forCharacterRange r: NSRange, actualCharacterRange a: NSRangePointer?) -> NSRange { a?.pointee = r; return r }
    open func characterRange(forGlyphRange r: NSRange, actualGlyphRange a: NSRangePointer?) -> NSRange { a?.pointee = r; return r }
    open func glyphRange(forBoundingRect r: CGRect, in c: NSTextContainer) -> NSRange {
        let l = lines
        let some = own(c, l)
        guard !some.isEmpty, l.count > 0, r.maxY > 0, r.minY < l.rects[some.upperBound - 1].maxY else { return NSRange(location: 0, length: 0) }
        if !l.text.boxes.isEmpty {
            let all = some.filter { l.rects[$0].maxY > r.minY && l.rects[$0].minY < r.maxY }
            guard let first = all.first, let last = all.last else { return NSRange(location: 0, length: 0) }
            return NSRange(l.text.lines[first].range.lowerBound..<l.text.lines[last].range.upperBound)
        }
        var end = line(at: max(r.minY, r.maxY - 0.001), l, some)
        while end + 1 < some.upperBound, l.rects[end + 1].minY == l.rects[end].minY { end += 1 }
        let a = l.text.lines[line(at: r.minY, l, some)].range.lowerBound, b = l.text.lines[end].range.upperBound
        return NSRange(location: a, length: b - a)
    }
    open func glyphRange(forBoundingRectWithoutAdditionalLayout r: CGRect, in c: NSTextContainer) -> NSRange { glyphRange(forBoundingRect: r, in: c) }
    /// A piece for each line that the range is in.
    private func pieces(_ r: NSRange, to end: CGFloat? = nil, in c: NSTextContainer? = nil) -> [CGRect] {
        let l = lines, some = c.map { own($0, l) } ?? l.rects.indices
        guard !some.isEmpty, r.location < l.text.unlaid || l.text.unlaid == l.count else { return [] }
        return (line(of: r.location, l)...line(of: max(r.location, NSMaxRange(r) - 1), l)).flatMap { n -> [CGRect] in
            guard some.contains(n) else { return [] }
            let pad = pad(n, l), one = l.text.lines[n], from = max(one.range.lowerBound, r.location), to = min(one.range.upperBound, NSMaxRange(r)), x = pen(from)
            if l.text.ways != nil, from < to {
                // Words of both kinds are in parts, and those that touch are one.
                // The blanks that a line ends in go out past its edge, and aren't seen there.
                let all = l.text.parts(from..<to).map { (from: max(pad, pad + one.x + $0.from), to: pad + one.x + $0.to) }.sorted { $0.from < $1.from }
                var out: [CGRect] = []
                for a in all where a.to > a.from { if let b = out.last, a.from <= b.maxX + 0.01 { out[out.count - 1].size.width = max(b.maxX, a.to) - b.minX } else { out.append(CGRect(x: a.from, y: l.rects[n].minY, width: a.to - a.from, height: l.rects[n].height)) } }
                return out
            }
            let end = to == one.range.upperBound ? max(x, end ?? pad + one.x + one.width) : max(x, pen(to))
            return [CGRect(x: x, y: l.rects[n].minY, width: max(0, end - x), height: l.rects[n].height)]
        }
    }
    /// What is seen of a choice, and the line of each: one that begins above a line and goes on under it has all of the container's width there, wherever the
    /// letters are. In the newer layout the space over a line belongs to it and shapes take nothing away, in the older one whole lines are one piece.
    func chosen(_ r: NSRange, in c: NSTextContainer? = nil) -> [(rect: CGRect, line: Int)] {
        let l = lines, some = c.map { own($0, l) } ?? l.rects.indices
        guard !some.isEmpty, r.length > 0, r.location < l.text.unlaid || l.text.unlaid == l.count else { return [] }
        let (first, last) = (line(of: r.location, l), line(of: NSMaxRange(r) - 1, l)), isNewer = startsParagraphsApart, isTable = !l.text.boxes.isEmpty
        var out: [(rect: CGRect, line: Int)] = [], low: CGFloat = 0, under: CGFloat = 0, top = -CGFloat.infinity
        for n in first...last where some.contains(n) {
            let one = l.text.lines[n], box = textContainers[one.page], pad = box.lineFragmentPadding, whole = isNewer && !isTable
            let left = whole ? pad : l.rects[n].minX + pad, right = whole ? box.size.width - pad : l.rects[n].maxX - pad, from = max(one.range.lowerBound, r.location), to = min(one.range.upperBound, NSMaxRange(r))
            let isFirst = n == first, isNewline = to > from && to == one.range.upperBound && ends(to - 1), isLast = n == last && !isNewline && NSMaxRange(r) <= one.range.upperBound, leftward = isLeftward(paragraphAt: one.range.lowerBound), x = pad + one.x
            var all: [(from: CGFloat, to: CGFloat)]
            if !isFirst, !isLast {
                all = isNewer && leftward && isNewline && one.x > 0 ? [(left, x), (x, right)] : [(left, right)]
                if isNewer, !isTable, to - from == 1, isNewline, one.x == 0 { out.append((CGRect(x: left, y: 0, width: 0, height: 0), n)) }
            } else if l.text.ways != nil, from < to {
                // Words of both kinds are in parts, and those that touch are one.
                all = l.text.parts(from..<to).map { (max(left, x + $0.from), min(right, x + $0.to)) }.sorted { $0.0 < $1.0 }
                if isLast, !isFirst { if leftward { all[all.count - 1].to = right } else { all[0].from = left } }
                if !isLast { if leftward { all.insert((left, max(left, x)), at: 0) } else { all.append((x + one.width, right)) } }
            } else { all = [(isFirst ? pen(from) : left, !isLast ? right : to == one.range.upperBound ? min(right, x + max(one.width, one.full)) : pen(to))] }
            let y = l.rects[n].minY
            if y > top { (low, top, under) = (under, y, y) }
            let high = isNewer && !isTable ? (l.rects[n].height > 0 ? l.tops[n] + row(n, l).rect.height : y) : n == last ? l.used[n].maxY : l.rects[n].maxY, up = isNewer && !isTable ? isFirst || out.isEmpty ? l.tops[n] : low : y
            under = max(under, high)
            for (i, a) in all.enumerated() {
                let own = CGRect(x: a.from, y: up, width: max(0, a.to - a.from), height: high - up)
                if i > 0, a.to <= a.from { continue }
                if i > 0, !(isNewer && leftward && isNewline && i == 1), let b = out.last, a.from <= b.rect.maxX + 0.01 { out[out.count - 1].rect.size.width = max(b.rect.maxX, a.to) - b.rect.minX; continue }
                if !isNewer, !isTable, let b = out.last, b.rect.minX == own.minX, b.rect.width == own.width, abs(b.rect.maxY - own.minY) < 0.01 { out[out.count - 1] = (b.rect.union(own), b.line); continue }
                out.append((own, n))
            }
        }
        return out
    }
    /// What goes on past a line takes that one up to its edge, and what goes to the end of a text the empty line there too.
    open func boundingRect(forGlyphRange r: NSRange, in c: NSTextContainer) -> CGRect {
        let l = lines, some = own(c, l), all = pieces(r, in: c)
        var out = all.dropFirst().reduce(all.first ?? .zero) { $0.union($1) }
        // One that hangs under the letters' feet and has no picture is said to stand as much lower than its line: an editor puts its views there.
        if r.length == 1, !startsParagraphsApart, let b = room(r.location), (textStorage?.attribute(.attachment, at: r.location, effectiveRange: nil) as? NSTextAttachment)?.image == nil { out.origin.y -= b.minY }
        guard !all.isEmpty, r.length > 0, let storage = textStorage else { return out }
        for n in line(of: r.location, l)...line(of: NSMaxRange(r) - 1, l) where some.contains(n) {
            let one = l.text.lines[n], at = l.rects[n], pad = pad(n, l)
            if NSMaxRange(r) > one.range.upperBound { out = out.union(CGRect(x: at.minX + pad, y: at.minY, width: max(0, at.width - 2 * pad), height: 0)) }
            // What ends with a line break goes to the edge behind it.
            else if NSMaxRange(r) == one.range.upperBound, l.text.ways == nil, [10, 13, 0x2028, 0x2029].contains(storage.mutableString.character(at: one.range.upperBound - 1)) { out.size.width = max(out.width, at.maxX - pad - out.minX) }
            else if NSMaxRange(r) == one.range.upperBound, l.text.ways == nil { out.size.width = max(out.width, pad + one.x + one.full - out.minX) }
        }
        if let extra, NSMaxRange(r) >= l.count, some.contains(extra) { out = out.union(CGRect(x: 0, y: l.rects[extra].minY, width: l.rects[extra].maxX - c.lineFragmentPadding, height: l.rects[extra].height)) }
        return out
    }
    /// A paragraph's words with the blanks at the ends of its lines, which may go over the edge.
    func words(of r: NSRange) -> CGRect {
        let l = lines
        guard !l.rects.isEmpty, r.length > 0 else { return .zero }
        return (line(of: r.location, l)...line(of: NSMaxRange(r) - 1, l)).reduce(.null) { all, n in let one = l.text.lines[n]; return all.union(CGRect(x: l.rects[n].minX + pad(n, l) + one.x, y: l.rects[n].minY, width: one.whole, height: l.rects[n].height)) }
    }
    open func enumerateEnclosingRects(forGlyphRange r: NSRange, withinSelectedGlyphRange: NSRange, in c: NSTextContainer, using f: @escaping (CGRect, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for one in chosen(r, in: c) { f(one.rect, &stop); if stop.boolValue { return } } }
    /// Whether no container had room for a letter; all those that have none are told of then.
    private func isLeftOut(_ i: Int, _ l: Laid, _ r: NSRangePointer?) -> Bool {
        if l.rects.isEmpty { return true }
        guard i >= l.text.unlaid, l.text.unlaid < l.count else { return false }
        r?.pointee = NSRange(location: l.text.unlaid, length: l.count - l.text.unlaid)
        return true
    }
    open func lineFragmentRect(forGlyphAt i: Int, effectiveRange r: NSRangePointer?) -> CGRect { let l = lines; guard !isLeftOut(i, l, r) else { return .zero }; let n = line(of: i, l); r?.pointee = NSRange(l.text.lines[n].range); return l.rects[n] }
    open func lineFragmentRect(forGlyphAt i: Int, effectiveRange r: NSRangePointer?, withoutAdditionalLayout: Bool) -> CGRect { lineFragmentRect(forGlyphAt: i, effectiveRange: r) }
    open func lineFragmentUsedRect(forGlyphAt i: Int, effectiveRange r: NSRangePointer?) -> CGRect { let l = lines; guard !isLeftOut(i, l, r) else { return .zero }; let n = line(of: i, l); r?.pointee = NSRange(l.text.lines[n].range); return l.used[n] }
    open func lineFragmentUsedRect(forGlyphAt i: Int, effectiveRange r: NSRangePointer?, withoutAdditionalLayout: Bool) -> CGRect { lineFragmentUsedRect(forGlyphAt: i, effectiveRange: r) }
    /// Where a letter sits on its baseline, from the corner of its line.
    open func location(forGlyphAt i: Int) -> CGPoint {
        let l = lines
        guard !l.rects.isEmpty else { return .zero }
        // Those that no container had room for stand in one row.
        if isLeftOut(i, l, nil) { return CGPoint(x: l.text.advances[l.text.unlaid..<min(i, l.text.advances.count)].reduce(0, +), y: 0) }
        let n = line(of: i, l)
        return CGPoint(x: (l.text.ways == nil ? pen(i) : pad(n, l) + l.text.lines[n].x + l.text.pens[min(i, l.text.pens.count - 1)]) - l.rects[n].minX, y: l.bases[n] - feet(i))
    }
    /// How far over its line a letter that is raised stands, or an attachment's lower edge.
    private func feet(_ i: Int) -> CGFloat {
        guard !startsParagraphsApart, let s = textStorage, i < s.length else { return 0 }
        if let b = room(i) { return b.minY }
        let a = s.attributes(at: i, effectiveRange: nil)
        return a[.baselineOffset] == nil && a[.superscript] == nil ? 0 : NSAttributedString.Key.lift(a, a[.font] as? UIFont ?? .systemFont(ofSize: 12))
    }
    open func glyphIndexForCharacter(at i: Int) -> Int { i }
    open func characterIndexForGlyph(at i: Int) -> Int { i }
    open func glyphIndex(for p: CGPoint, in c: NSTextContainer) -> Int { glyphIndex(for: p, in: c, fractionOfDistanceThroughGlyph: nil) }
    open func glyphIndex(for p: CGPoint, in c: NSTextContainer, fractionOfDistanceThroughGlyph part: UnsafeMutablePointer<CGFloat>?) -> Int {
        let l = lines, some = own(c, l)
        part?.pointee = 0
        guard !some.isEmpty, l.count > 0 else { return max(0, l.count - 1) }
        // Under the last line is its last letter.
        if p.y >= l.rects[some.upperBound - 1].maxY { part?.pointee = 1; return max(0, (l.text.lines[some.upperBound - 1].range.isEmpty ? l.count : l.text.lines[some.upperBound - 1].range.upperBound) - 1) }
        var n = line(at: p.y, l, some, x: p.x)
        let pad = pad(n, l)
        while n + 1 < some.upperBound, l.rects[n + 1].minY == l.rects[n].minY, l.rects[n + 1].minX <= p.x { n += 1 }
        let r = l.text.lines[n].range
        guard !r.isEmpty else { return max(0, l.count - 1) }
        if let ways = l.text.ways {
            let x = p.x - pad - l.text.lines[n].x, t = l.text, leftward = ways.level(ofParagraphAt: r.lowerBound) & 1 == 1
            // Beside the line is its start or its end.
            if x < 0 || x > l.text.lines[n].width {
                guard leftward == (x < 0) else { return r.lowerBound }
                part?.pointee = 1
                return r.upperBound - 1
            }
            let i = r.min { a, b in func far(_ i: Int) -> CGFloat { t.advances[i] == 0 ? .infinity : max(t.pens[i] - x, x - t.pens[i] - t.advances[i], 0) }; return far(a) < far(b) } ?? r.lowerBound
            let share = t.advances[i] > 0 ? max(0, min(1, (x - t.pens[i]) / t.advances[i])) : 0
            part?.pointee = ways.isLeftward(i) ? 1 - share : share
            return i
        }
        var (low, high) = (r.lowerBound, r.upperBound - 1)
        while low < high { let mid = (low + high + 1) / 2; if pen(mid) <= p.x { low = mid } else { high = mid - 1 } }
        while low > r.lowerBound, pen(low) == pen(low - 1) { low -= 1 }
        let from = pen(low), wide = l.text.advances[low]
        part?.pointee = wide > 0 ? max(0, min(1, (p.x - from) / wide)) : 0
        return low
    }
    open func characterIndex(for p: CGPoint, in c: NSTextContainer, fractionOfDistanceBetweenInsertionPoints part: UnsafeMutablePointer<CGFloat>?) -> Int {
        let l = lines
        part?.pointee = 0
        // Under a last line break is the end of the text.
        if let extra, own(c, l).contains(extra), p.y >= l.rects[extra].minY, p.y < l.rects[extra].maxY { return l.count }
        return glyphIndex(for: p, in: c, fractionOfDistanceThroughGlyph: part)
    }
    open func textContainer(forGlyphAt i: Int, effectiveRange r: NSRangePointer?) -> NSTextContainer? {
        let l = lines
        guard !isLeftOut(i, l, r) else { return nil }
        let c = textContainers[l.text.lines[line(of: i, l)].page]
        r?.pointee = glyphRange(for: c)
        return c
    }
    open func textContainer(forGlyphAt i: Int, effectiveRange r: NSRangePointer?, withoutAdditionalLayout: Bool) -> NSTextContainer? { textContainer(forGlyphAt: i, effectiveRange: r) }
    open func isValidGlyphIndex(_ i: Int) -> Bool { (0..<numberOfGlyphs).contains(i) }
    /// Every letter has been laid out once it was asked for, also where no container had room for it.
    open func firstUnlaidCharacterIndex() -> Int { laid?.text.unlaid ?? 0 }
    open func getFirstUnlaidCharacterIndex(_ char: UnsafeMutablePointer<Int>?, glyphIndex: UnsafeMutablePointer<Int>?) { char?.pointee = firstUnlaidCharacterIndex(); glyphIndex?.pointee = firstUnlaidGlyphIndex() }
    open func truncatedGlyphRange(inLineFragmentForGlyphAt i: Int) -> NSRange { let l = lines; return (l.rects.isEmpty ? nil : l.text.lines[line(of: i, l)]).flatMap { one in one.gone.flatMap { $0.upperBound == one.range.upperBound ? NSRange($0) : nil } } ?? NSRange(location: NSNotFound, length: 0) }
    open func enumerateLineFragments(forGlyphRange r: NSRange, using f: @escaping (CGRect, CGRect, NSTextContainer, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        let l = lines
        guard r.length > 0, !l.rects.isEmpty, r.location < l.text.unlaid else { return }
        var stop = ObjCBool(false)
        for n in line(of: r.location, l)...line(of: NSMaxRange(r) - 1, l) where !l.text.lines[n].range.isEmpty { f(l.rects[n], l.used[n], textContainers[l.text.lines[n].page], NSRange(l.text.lines[n].range), &stop); if stop.boolValue { return } }
    }
    open func drawBackground(forGlyphRange r: NSRange, at p: CGPoint) {
        guard let ctx = UIGraphicsGetCurrentContext(), let storage = looks, r.length > 0 else { return }
        for one in lines.text.boxes { one.draw(at: CGPoint(x: p.x + pad, y: p.y), in: ctx) }
        storage.enumerateAttribute(.backgroundColor, in: r) { v, part, _ in
            guard let c = v as? UIColor else { return }
            ctx.saveGState()
            ctx.setFillColor(c.cgColor)
            let all = self.chosen(part).map { $0.rect.offsetBy(dx: p.x, dy: p.y) }
            self.fillBackgroundRectArray(all, count: all.count, forCharacterRange: part, color: c)
            ctx.restoreGState()
        }
    }
    open func fillBackgroundRectArray(_ all: UnsafePointer<CGRect>, count: Int, forCharacterRange: NSRange, color: UIColor) { guard let ctx = UIGraphicsGetCurrentContext() else { return }; for i in 0..<count { ctx.fill(all[i]) } }
    /// An app's own manager may draw the lines under words, and those through them, in its own way.
    private func rules(_ r: NSRange, _ storage: NSTextStorage, at p: CGPoint, under: Bool) {
        storage.enumerateAttributes(in: r) { a, part, _ in
            let v = a[under ? .underlineStyle : .strikethroughStyle]
            guard let style = CoreGraphics.number(v).map({ Int($0) }) ?? (v as? NSUnderlineStyle)?.rawValue, style & 0xF != 0 else { return }
            for one in self.segments(part, toTheEdge: false) {
                let rect = self.lineFragmentRect(forGlyphAt: one.line.location, effectiveRange: nil)
                if under { self.underlineGlyphRange(one.range, underlineType: NSUnderlineStyle(rawValue: style), lineFragmentRect: rect, lineFragmentGlyphRange: one.line, containerOrigin: p) }
                else { self.strikethroughGlyphRange(one.range, strikethroughType: NSUnderlineStyle(rawValue: style), lineFragmentRect: rect, lineFragmentGlyphRange: one.line, containerOrigin: p) }
            }
        }
    }
    private func rule(_ r: NSRange, _ k: NSAttributedString.Key, _ style: NSUnderlineStyle, at p: CGPoint) {
        guard let storage = looks, r.length > 0 else { return }
        // The line alone: the letters over it can't be seen.
        let own = NSTextStorage(attributedString: storage), color: NSAttributedString.Key = k == .underlineStyle ? .underlineColor : .strikethroughColor
        storage.enumerateAttributes(in: r) { a, part, _ in
            own.addAttributes([color: a[color] ?? a[.foregroundColor] ?? UIColor.black, .foregroundColor: UIColor.clear, k: style.rawValue], range: part)
            own.removeAttribute(k == .underlineStyle ? .strikethroughStyle : .underlineStyle, range: part)
        }
        write(r, own, at: p)
    }
    /// How high its baseline is over the bottom of its line.
    private func base(_ r: NSRange) -> CGFloat { let l = lines; guard !l.rects.isEmpty else { return 0 }; let n = line(of: r.location, l); return l.rects[n].height - l.bases[n] }
    /// The blanks at the end of a line have no line under them or through them.
    private func bare(_ r: NSRange, _ line: NSRange) -> NSRange {
        var r = r
        guard NSMaxRange(r) == NSMaxRange(line), let units = textStorage.map({ Array($0.string.utf16) }) else { return r }
        while r.length > 0, case let c = units[NSMaxRange(r) - 1], c == 0x20 || c == 9 || Self.isEnd(c) { r.length -= 1 }
        return r
    }
    private static func isEnd(_ c: UInt16) -> Bool { c == 10 || c == 13 || c == 0x2029 }
    open func underlineGlyphRange(_ r: NSRange, underlineType t: NSUnderlineStyle, lineFragmentRect: CGRect, lineFragmentGlyphRange: NSRange, containerOrigin p: CGPoint) { let r = bare(r, lineFragmentGlyphRange); if r.length > 0 { drawUnderline(forGlyphRange: r, underlineType: t, baselineOffset: base(r), lineFragmentRect: lineFragmentRect, lineFragmentGlyphRange: lineFragmentGlyphRange, containerOrigin: p) } }
    open func strikethroughGlyphRange(_ r: NSRange, strikethroughType t: NSUnderlineStyle, lineFragmentRect: CGRect, lineFragmentGlyphRange: NSRange, containerOrigin p: CGPoint) { let r = bare(r, lineFragmentGlyphRange); if r.length > 0 { drawStrikethrough(forGlyphRange: r, strikethroughType: t, baselineOffset: base(r), lineFragmentRect: lineFragmentRect, lineFragmentGlyphRange: lineFragmentGlyphRange, containerOrigin: p) } }
    open func drawUnderline(forGlyphRange r: NSRange, underlineType t: NSUnderlineStyle, baselineOffset: CGFloat, lineFragmentRect: CGRect, lineFragmentGlyphRange: NSRange, containerOrigin p: CGPoint) { rule(r, .underlineStyle, t, at: p) }
    open func drawStrikethrough(forGlyphRange r: NSRange, strikethroughType t: NSUnderlineStyle, baselineOffset: CGFloat, lineFragmentRect: CGRect, lineFragmentGlyphRange: NSRange, containerOrigin p: CGPoint) { rule(r, .strikethroughStyle, t, at: p) }
    open func drawGlyphs(forGlyphRange r: NSRange, at p: CGPoint) {
        guard let storage = looks, r.length > 0 else { return }
        guard type(of: self) != NSLayoutManager.self else { return write(r, storage, at: p) }
        let bare = NSTextStorage(attributedString: storage)
        bare.beginEditing()
        bare.removeAttribute(.underlineStyle, range: r)
        bare.removeAttribute(.strikethroughStyle, range: r)
        bare.endEditing()
        rules(r, storage, at: p, under: true)
        write(r, bare, at: p)
        rules(r, storage, at: p, under: false)
    }
    private func write(_ r: NSRange, _ storage: NSTextStorage, at p: CGPoint) {
        guard let ctx = UIGraphicsGetCurrentContext(), r.length > 0 else { return }
        let l = lines, list = DisplayList()
        guard !l.rects.isEmpty, r.location < l.text.unlaid || l.text.unlaid == l.count else { return }
        let px = max(1, UITraitCollection.current.displayScale)
        for n in line(of: r.location, l)...line(of: max(r.location, NSMaxRange(r) - 1), l) {
            let one = l.text.lines[n], from = max(one.range.lowerBound, r.location), to = min(one.range.upperBound, NSMaxRange(r))
            guard to > from, l.rects[n].height > 0 else { continue }
            var y = p.y + l.rects[n].minY + l.bases[n]
            if startsParagraphsApart {
                // The newer text layout has a view for each paragraph, which begins on a whole px, and letters in it stand on the next one.
                var k = n
                while k > 0, !l.text.lines[k].range.isEmpty, (storage.string as NSString).character(at: l.text.lines[k].range.lowerBound - 1) != 10 { k -= 1 }
                let top = (p.y + row(k, l).top) * px
                y = ((top + 0.01).rounded(.down) + y * px - top + 0.02).rounded(.up) / px
            }
            storage.write(l.text, one, from..<to, at: CGPoint(x: p.x + pad(n, l) + one.x, y: y), hides: unshown.isEmpty ? properties : (0..<storage.length).map { i in unshown.contains(i) ? .null : properties?[i] ?? [] }, into: list)
            guard showsInvisibleCharacters || showsControlCharacters else { continue }
            let units = storage.string as NSString
            for i in from..<to {
                guard let s = sign(for: units.character(at: i)) else { continue }
                let m = NSAttributedString(string: s, attributes: storage.attributes(at: i, effectiveRange: nil)), t = m.lines(font: .bare)
                if let own = t.lines.first { m.write(t, own, own.range, at: CGPoint(x: p.x + pad(n, l) + one.x + l.text.pens[i], y: y), hides: nil, into: list) }
            }
        }
        ctx.add(.list(list))
    }
    open func showCGGlyphs(_ g: UnsafePointer<CGGlyph>, positions p: UnsafePointer<CGPoint>, count: Int, font: UIFont, textMatrix: CGAffineTransform, attributes: [NSAttributedString.Key: Any] = [:], in ctx: CGContext) { CTFontDrawGlyphs(font, g, p, count, ctx) }
    open func setTemporaryAttributes(_ a: [NSAttributedString.Key: Any], forCharacterRange: NSRange) {}

    // MARK: What an app asks of one letter, or says of it
    private var unshown: Set<Int> = [], outside: Set<Int> = []
    private func unit(_ i: Int) -> UInt16 { let s = (textStorage?.string ?? "") as NSString; return i >= 0 && i < s.length ? s.character(at: i) : 0 }
    open func cgGlyph(at i: Int, isValidIndex v: UnsafeMutablePointer<ObjCBool>?) -> CGGlyph {
        v?.pointee = ObjCBool(isValidGlyphIndex(i))
        guard isValidGlyphIndex(i), let f = textStorage?.attribute(.font, at: i, effectiveRange: nil) as? UIFont ?? Optional(.bare) else { return 0 }
        var g: [CGGlyph] = [0]
        CTFontGetGlyphsForCharacters(f, [unit(i)], &g, 1)
        return g[0]
    }
    open func getGlyphs(in r: NSRange, glyphs: UnsafeMutablePointer<CGGlyph>?, properties: UnsafeMutablePointer<GlyphProperty>?, characterIndexes: UnsafeMutablePointer<Int>?, bidiLevels: UnsafeMutablePointer<UInt8>?) -> Int {
        let ways = bidiLevels == nil ? nil : lines.text.ways
        for n in 0..<r.length { let i = r.location + n; glyphs?[n] = cgGlyph(at: i); properties?[n] = propertyForGlyph(at: i); characterIndexes?[n] = i; bidiLevels?[n] = ways.map { i < $0.levels.count ? $0.levels[i] : 0 } ?? 0 }
        return r.length
    }
    open func cgGlyph(at i: Int) -> CGGlyph { cgGlyph(at: i, isValidIndex: nil) }
    open func notShownAttribute(forGlyphAt i: Int) -> Bool { unshown.contains(i) || unit(i) < 0x20 || propertyForGlyph(at: i).contains(.null) }
    open func setNotShownAttribute(_ b: Bool, forGlyphAt i: Int) { if b { unshown.insert(i) } else { unshown.remove(i) } }
    open func drawsOutsideLineFragment(forGlyphAt i: Int) -> Bool { outside.contains(i) }
    open func setDrawsOutsideLineFragment(_ b: Bool, forGlyphAt i: Int) { if b { outside.insert(i) } else { outside.remove(i) } }
    /// Less than nothing for what is no attachment.
    open func attachmentSize(forGlyphAt i: Int) -> CGSize { let a = textStorage?.attributes(at: i, effectiveRange: nil) ?? [:]; return a[.attachment] is NSTextAttachment ? room(i)?.size ?? .zero : CGSize(width: -1, height: -1) }
    open func fractionOfDistanceThroughGlyph(for p: CGPoint, in c: NSTextContainer) -> CGFloat { var part: CGFloat = 0; _ = glyphIndex(for: p, in: c, fractionOfDistanceThroughGlyph: &part); return part }
    open func firstUnlaidGlyphIndex() -> Int { firstUnlaidCharacterIndex() }
    /// Each place in a letter's line that a caret may be at, and where that is from the line's left end.
    open func getLineFragmentInsertionPoints(forCharacterAt i: Int, alternatePositions: Bool, inDisplayOrder: Bool, positions: UnsafeMutablePointer<CGFloat>?, characterIndexes: UnsafeMutablePointer<Int>?) -> Int {
        let l = lines
        guard !l.rects.isEmpty else { return 0 }
        let r = l.text.lines[line(of: i, l)].range, s = (textStorage?.string ?? "") as NSString
        var all: [(CGFloat, Int)] = [], at = r.lowerBound
        while at < r.upperBound { all.append((pen(at), at)); at = max(at + 1, NSMaxRange(s.rangeOfComposedCharacterSequence(at: at))) }
        if r.isEmpty || !ends(r.upperBound - 1) {
            let line = l.text.lines[line(of: i, l)]
            all.append((r.isEmpty ? pen(r.upperBound) : l.text.ways == nil ? pen(r.upperBound - 1) + l.text.advances[r.upperBound - 1] : pad + line.x + l.text.caret(r.upperBound, in: line), r.upperBound))
        }
        if inDisplayOrder { all.sort { $0.0 < $1.0 } }
        for (k, one) in all.enumerated() { positions?[k] = one.0; characterIndexes?[k] = one.1 }
        return all.count
    }
    open func setLineFragmentRect(_ r: CGRect, forGlyphRange g: NSRange, usedRect: CGRect) { let l = lines; guard !l.rects.isEmpty else { return }; let n = line(of: g.location, l); laid?.rects[n] = r; laid?.used[n] = usedRect }
    open func setLocation(_ p: CGPoint, forStartOfGlyphRange: NSRange) { unready("letters that an app puts into their places itself") }
    open func setAttachmentSize(_ s: CGSize, forGlyphRange: NSRange) { unready("the size of an attachment that an app says to the layout") }
    open func setTextContainer(_ c: NSTextContainer, forGlyphRange: NSRange) { if c !== textContainers.first { unready("a text in more than one container") } }
}
