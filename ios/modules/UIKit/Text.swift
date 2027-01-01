import CoreGraphics

// What a text is written with, and the classes that lay it out.

@_foreign public nonisolated enum NSTextAlignment: Int, Sendable { case left, center, right, justified, natural }
@_foreign public nonisolated enum NSWritingDirection: Int, Sendable { case natural = -1, leftToRight, rightToLeft }
@_foreign public nonisolated enum NSLineBreakMode: Int, Sendable { case byWordWrapping, byCharWrapping, byClipping, byTruncatingHead, byTruncatingTail, byTruncatingMiddle }
@_foreign public nonisolated struct NSUnderlineStyle: OptionSet, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let single = Self(rawValue: 1), thick = Self(rawValue: 2), double = Self(rawValue: 9), patternDot = Self(rawValue: 0x100), patternDash = Self(rawValue: 0x200), patternDashDot = Self(rawValue: 0x300), patternDashDotDot = Self(rawValue: 0x400), byWord = Self(rawValue: 0x8000) }
@_foreign public nonisolated struct NSStringDrawingOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let usesLineFragmentOrigin = Self(rawValue: 1), usesFontLeading = Self(rawValue: 2), truncatesLastVisibleLine = Self(rawValue: 32) }
public nonisolated final class NSStringDrawingContext: NSObject {}

extension NSAttributedString.Key {
    public nonisolated static let font = Self(rawValue: "NSFont"), foregroundColor = Self(rawValue: "NSColor"), backgroundColor = Self(rawValue: "NSBackgroundColor"), paragraphStyle = Self(rawValue: "NSParagraphStyle"), attachment = Self(rawValue: "NSAttachment"), link = Self(rawValue: "NSLink"), kern = Self(rawValue: "NSKern"), tracking = Self(rawValue: "CTTracking")
    public nonisolated static let ligature = Self(rawValue: "NSLigature"), strikethroughStyle = Self(rawValue: "NSStrikethrough"), underlineStyle = Self(rawValue: "NSUnderline"), strokeColor = Self(rawValue: "NSStrokeColor"), strokeWidth = Self(rawValue: "NSStrokeWidth"), shadow = Self(rawValue: "NSShadow"), underlineColor = Self(rawValue: "NSUnderlineColor"), strikethroughColor = Self(rawValue: "NSStrikethroughColor"), baselineOffset = Self(rawValue: "NSBaselineOffset"), obliqueness = Self(rawValue: "NSObliqueness"), writingDirection = Self(rawValue: "NSWritingDirection")
}

public nonisolated class NSParagraphStyle: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
    fileprivate struct Own: Hashable { var alignment = NSTextAlignment.natural, wrap = NSLineBreakMode.byWordWrapping, direction = NSWritingDirection.natural, spacing: CGFloat = 0, after: CGFloat = 0, before: CGFloat = 0, first: CGFloat = 0, head: CGFloat = 0, tail: CGFloat = 0, least: CGFloat = 0, most: CGFloat = 0, multiple: CGFloat = 0, hyphens: Float = 0, usual = false, tabs: [NSTextTab]?, tab: CGFloat = 0, strategy = LineBreakStrategy.none, lists: [NSTextList] = [], tightens = false }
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
    public var allowsDefaultTighteningForTruncation: Bool { get { own.tightens } set { own.tightens = newValue } }
}
public nonisolated final class NSMutableParagraphStyle: NSParagraphStyle, @unchecked Sendable {
    public func setParagraphStyle(_ s: NSParagraphStyle) { own = s.own }
    public func addTabStop(_ t: NSTextTab) { tabStops = (tabStops + [t]).sorted { $0.location < $1.location } }
    public func removeTabStop(_ t: NSTextTab) { tabStops.removeAll { $0 == t } }
}
public nonisolated final class NSTextTab: NSObject, @unchecked Sendable {
    @_foreign public struct OptionKey: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let columnTerminators = Self(rawValue: "NSTabColumnTerminatorsAttributeName") }
    public let alignment: NSTextAlignment, location: CGFloat, options: [OptionKey: Any]
    public init(textAlignment: NSTextAlignment, location: CGFloat, options: [OptionKey: Any] = [:]) { (alignment, self.location, self.options) = (textAlignment, location, options) }
    /// What a number has before its fraction.
    public class func columnTerminators(for l: Locale?) -> CharacterSet { CharacterSet(charactersIn: l?.decimalSeparator ?? ".") }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSTextTab).map { $0.alignment == alignment && $0.location == location } ?? false }
    public override var hash: Int { location.hashValue }
}
/// How the paragraphs of a list are marked.
open nonisolated class NSTextList: NSObject, @unchecked Sendable {
    @_foreign("NSTextListMarkerFormat") public struct MarkerFormat: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ s: String) { rawValue = s }
        public static let box = Self("{box}"), check = Self("{check}"), circle = Self("{circle}"), diamond = Self("{diamond}"), disc = Self("{disc}"), hyphen = Self("{hyphen}"), square = Self("{square}"), lowercaseHexadecimal = Self("{lower-hexadecimal}"), uppercaseHexadecimal = Self("{upper-hexadecimal}"), octal = Self("{octal}")
        public static let lowercaseAlpha = Self("{lower-alpha}"), uppercaseAlpha = Self("{upper-alpha}"), lowercaseLatin = Self("{lower-latin}"), uppercaseLatin = Self("{upper-latin}"), lowercaseRoman = Self("{lower-roman}"), uppercaseRoman = Self("{upper-roman}"), decimal = Self("{decimal}")
    }
    @_foreign("NSTextListOptions") public struct Options: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let prependEnclosingMarker = Self(rawValue: 1) }
    public let markerFormat: MarkerFormat, listOptions: Options
    open var startingItemNumber = 1
    public init(markerFormat f: MarkerFormat, options: Int) { (markerFormat, listOptions) = (f, Options(rawValue: options)) }
    public convenience init(markerFormat f: MarkerFormat, startingItemNumber n: Int) { self.init(markerFormat: f, options: 0); startingItemNumber = n }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSTextList).map { $0.markerFormat == markerFormat && $0.listOptions == listOptions && $0.startingItemNumber == startingItemNumber } ?? false }
    public override var hash: Int { markerFormat.hashValue }
    private static let signs = ["box": "\u{25A1}", "check": "\u{2713}", "circle": "\u{25E6}", "diamond": "\u{25C6}", "disc": "\u{2022}", "hyphen": "\u{2043}", "square": "\u{25A0}"]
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
            // a … z, aa, ab …
            guard n > 0 else { return String(n) }
            var left = n, out = ""
            while left > 0 { left -= 1; out = String(UnicodeScalar(UInt8(97 + left % 26))) + out; left /= 26 }
            return kind.hasPrefix("upper") ? out.uppercased() : out
        }
    }
}
public nonisolated final class NSShadow: NSObject, @unchecked Sendable { public var shadowOffset = CGSize.zero, shadowBlurRadius: CGFloat = 0, shadowColor: Any?; public override init() { super.init() } }

@MainActor @preconcurrency open class NSTextAttachment: NSObject {
    open var image: UIImage?, bounds = CGRect.zero, contents: Data?, fileType: String?, lineLayoutPadding: CGFloat = 0, allowsTextAttachmentView = true
    @MainActor public override convenience init() { self.init(data: nil, ofType: nil) }
    public init(data: Data?, ofType type: String?) { (contents, fileType) = (data, type) }
    public required init?(coder: NSCoder) { unready("an attachment out of an archive") }
    public convenience init(image: UIImage) { self.init(data: nil, ofType: nil); self.image = image }
    open func image(forBounds: CGRect, textContainer: NSTextContainer?, characterIndex: Int) -> UIImage? { image }
    open func attachmentBounds(for container: NSTextContainer?, proposedLineFragment: CGRect, glyphPosition: CGPoint, characterIndex: Int) -> CGRect { bounds != .zero ? bounds : CGRect(origin: .zero, size: image?.size ?? .zero) }
    public nonisolated static let character = 0xFFFC
}
extension NSAttributedString { @MainActor public convenience init(attachment: NSTextAttachment) { self.init(string: "\u{FFFC}", attributes: [.attachment: attachment]) } }

extension NSString {
    @MainActor public func size(withAttributes a: [NSAttributedString.Key: Any]? = nil) -> CGSize { NSAttributedString(string: self as String, attributes: a).lines(font: a?[.font] as? UIFont ?? .bare).whole }
    @MainActor public func draw(at p: CGPoint, withAttributes a: [NSAttributedString.Key: Any]? = nil) { NSAttributedString(string: self as String, attributes: a).draw(at: p) }
    @MainActor public func draw(in r: CGRect, withAttributes a: [NSAttributedString.Key: Any]? = nil) { NSAttributedString(string: self as String, attributes: a).draw(in: r) }
    @MainActor public func draw(with r: CGRect, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) { NSAttributedString(string: self as String, attributes: a).draw(with: r, options: options, context: context) }
    @MainActor public func boundingRect(with s: CGSize, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) -> CGRect { NSAttributedString(string: self as String, attributes: a).rect(s, options, a?[.font] as? UIFont ?? .bare) }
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
    @MainActor public func size() -> CGSize { lines().whole }
    @MainActor public func draw(at p: CGPoint) { draw(in: CGRect(origin: p, size: size())) }
    /// Lines that don't fit into the room aren't drawn.
    @MainActor public func draw(in r: CGRect) {
        guard UIGraphicsGetCurrentContext() != nil, length > 0 else { return }
        let mode = (attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.lineBreakMode ?? .byWordWrapping, cut = mode != .byWordWrapping && mode != .byCharWrapping
        var t = lines(width: r.width > 0 ? r.width : .infinity, atMost: cut ? 1 : 0)
        if r.height > 0, let fit = Optional(t.lines.prefix { $0.top + $0.height <= r.height + 0.5 }.count), fit < t.lines.count, fit > 0 { t = lines(width: r.width, atMost: fit); return drawLines(t, at: r.origin, mode: cut ? mode : .byWordWrapping, room: r.width) }
        drawLines(t, at: r.origin, mode: mode, room: r.width)
    }
    @MainActor public func draw(with r: CGRect, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) {
        guard options.contains(.usesLineFragmentOrigin) else {
            // One line, that stands on the point.
            let one = lines(atMost: 1)
            return drawLines(one, at: CGPoint(x: r.minX, y: r.minY - (one.lines.first?.baseline ?? 0)), mode: .byClipping)
        }
        guard options.contains(.truncatesLastVisibleLine), r.height > 0 else { return draw(in: r) }
        let all = lines(width: r.width), fit = max(1, all.lines.prefix { $0.top + $0.height <= r.height + 0.5 }.count)
        drawLines(fit < all.lines.count ? lines(width: r.width, atMost: fit) : all, at: r.origin, mode: .byTruncatingTail, room: r.width)
    }
    @MainActor public func boundingRect(with s: CGSize, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) -> CGRect { rect(s, options, .bare) }
    @MainActor fileprivate func rect(_ s: CGSize, _ options: NSStringDrawingOptions, _ font: UIFont) -> CGRect {
        // Without the lines' own origin it is one line, above and below its baseline: that of the first paragraph.
        guard options.contains(.usesLineFragmentOrigin) else {
            let first = string.utf16.firstIndex { [10, 13, 0x2028, 0x2029].contains($0) }.map { string.utf16.distance(from: string.utf16.startIndex, to: $0) }
            let one = (first.map { attributedSubstring(from: NSRange(location: 0, length: $0)) } ?? self).lines(font: font)
            return CGRect(origin: CGPoint(x: 0, y: -(one.lines.first?.descent ?? 0)), size: one.whole)
        }
        return CGRect(origin: .zero, size: lines(width: s.width > 0 ? s.width : .infinity, font: font) { $0.leads = options.contains(.usesFontLeading) }.whole)
    }
}

// MARK: The storage

@_foreign public nonisolated struct NSTextStorageEditActions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let editedAttributes = Self(rawValue: 1), editedCharacters = Self(rawValue: 2) }
@MainActor @preconcurrency public protocol NSTextStorageDelegate: NSObjectProtocol {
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
    @MainActor open var delegate: (any NSTextStorageDelegate)? { get { told } set { told = newValue } }
    nonisolated(unsafe) private weak var told: (any NSTextStorageDelegate)?
    @MainActor open private(set) var layoutManagers: [NSLayoutManager] { get { layouts } set { layouts = newValue } }
    nonisolated(unsafe) private var layouts: [NSLayoutManager] = []
    private var open = 0, processing = false
    public private(set) var editedMask: EditActions = [], editedRange = NSRange(location: NSNotFound, length: 0), changeInLength = 0
    @MainActor open func addLayoutManager(_ m: NSLayoutManager) { layouts.append(m); m.textStorage = self }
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
            own.told?.textStorage(own, willProcessEditing: own.editedMask, range: own.editedRange, changeInLength: own.changeInLength)
            own.told?.textStorage(own, didProcessEditing: own.editedMask, range: own.editedRange, changeInLength: own.changeInLength)
            for one in own.layouts { one.processEditing(for: own, edited: own.editedMask, range: own.editedRange, changeInLength: own.changeInLength, invalidatedRange: own.editedRange) }
            own.processing = false
        }
        (editedMask, editedRange, changeInLength) = ([], NSRange(location: NSNotFound, length: 0), 0)
    }
    open func ensureAttributesAreFixed(in: NSRange) {}
    // The usual text keeps the words and the looks; every way of changing them ends in one of these two.
    open override func replaceCharacters(in range: NSRange, with s: String) { beginEditing(); super.replaceCharacters(in: range, with: s); edited(.editedCharacters, range: range, changeInLength: s.utf16.count - range.length); endEditing() }
    open override func setAttributes(_ a: [NSAttributedString.Key: Any]?, range: NSRange) { beginEditing(); super.setAttributes(a, range: range); edited(.editedAttributes, range: range, changeInLength: 0); endEditing() }
}

// MARK: The layout

@MainActor @preconcurrency open class NSTextContainer: NSObject {
    open var size: CGSize, lineFragmentPadding: CGFloat = 5, maximumNumberOfLines = 0, lineBreakMode = NSLineBreakMode.byWordWrapping, widthTracksTextView = false, heightTracksTextView = false
    open var exclusionPaths: [UIBezierPath] = [] { didSet { layoutManager?.invalidateLayout(forCharacterRange: NSRange(), actualCharacterRange: nil) } }
    open weak var layoutManager: NSLayoutManager?
    public init(size: CGSize) { self.size = size }
    @MainActor public override convenience init() { self.init(size: .zero) }
    open var isSimpleRectangular: Bool { exclusionPaths.isEmpty }
    open func lineFragmentRect(forProposedRect r: CGRect, at i: Int, writingDirection: NSWritingDirection, remaining: UnsafeMutablePointer<CGRect>?) -> CGRect { CGRect(x: 0, y: r.minY, width: min(size.width, r.width), height: r.height) }
}
@MainActor @preconcurrency public protocol NSLayoutManagerDelegate: NSObjectProtocol {
    func layoutManager(_ m: NSLayoutManager, shouldGenerateGlyphs: UnsafePointer<CGGlyph>, properties: UnsafePointer<NSLayoutManager.GlyphProperty>, characterIndexes: UnsafePointer<Int>, font: UIFont, forGlyphRange: NSRange) -> Int
    func layoutManager(_ m: NSLayoutManager, shouldSetLineFragmentRect: UnsafeMutablePointer<CGRect>, lineFragmentUsedRect: UnsafeMutablePointer<CGRect>, baselineOffset: UnsafeMutablePointer<CGFloat>, in: NSTextContainer, forGlyphRange: NSRange) -> Bool
    func layoutManager(_ m: NSLayoutManager, shouldUse: NSLayoutManager.ControlCharacterAction, forControlCharacterAt: Int) -> NSLayoutManager.ControlCharacterAction
}
extension NSLayoutManagerDelegate {
    public func layoutManager(_ m: NSLayoutManager, shouldGenerateGlyphs: UnsafePointer<CGGlyph>, properties: UnsafePointer<NSLayoutManager.GlyphProperty>, characterIndexes: UnsafePointer<Int>, font: UIFont, forGlyphRange: NSRange) -> Int { 0 }
    public func layoutManager(_ m: NSLayoutManager, shouldSetLineFragmentRect: UnsafeMutablePointer<CGRect>, lineFragmentUsedRect: UnsafeMutablePointer<CGRect>, baselineOffset: UnsafeMutablePointer<CGFloat>, in: NSTextContainer, forGlyphRange: NSRange) -> Bool { false }
    public func layoutManager(_ m: NSLayoutManager, shouldUse a: NSLayoutManager.ControlCharacterAction, forControlCharacterAt: Int) -> NSLayoutManager.ControlCharacterAction { a }
}
@_foreign public nonisolated struct NSGlyphProperty: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let null = Self(rawValue: 1), controlCharacter = Self(rawValue: 2), elastic = Self(rawValue: 4), nonBaseCharacter = Self(rawValue: 8) }
@_foreign public nonisolated struct NSControlCharacterAction: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let zeroAdvancement = Self(rawValue: 1), whitespace = Self(rawValue: 2), horizontalTab = Self(rawValue: 4), lineBreak = Self(rawValue: 8), paragraphBreak = Self(rawValue: 16), containerBreak = Self(rawValue: 32) }
@MainActor @preconcurrency open class NSLayoutManager: NSObject {
    public typealias GlyphProperty = NSGlyphProperty
    public typealias ControlCharacterAction = NSControlCharacterAction
    open weak var textStorage: NSTextStorage?
    open weak var delegate: (any NSLayoutManagerDelegate)?
    open private(set) var textContainers: [NSTextContainer] = []
    open var usesFontLeading = true { didSet { laid = nil } }
    open var allowsNonContiguousLayout = false, showsInvisibleCharacters = false, showsControlCharacters = false, usesDefaultHyphenation = false, limitsLayoutForSuspiciousContents = false
    open var hasNonContiguousLayout: Bool { false }
    @MainActor public override init() { super.init() }
    open func addTextContainer(_ c: NSTextContainer) { textContainers.append(c); c.layoutManager = self }
    open func removeTextContainer(at i: Int) { textContainers.remove(at: i).layoutManager = nil }
    // MARK: The lines. A glyph for each UTF-16 unit, and one container.

    private struct Laid { var text: TextLines, rects: [CGRect], used: [CGRect], bases: [CGFloat], size: CGSize, whole: CGRect, count: Int }
    private var laid: Laid?, properties: [GlyphProperty]?
    /// Around shapes, whether a paragraph begins under the one before it, as in the newer of Apple's two ways to lay out text.
    var startsParagraphsApart = false
    open func processEditing(for storage: NSTextStorage, edited: NSTextStorage.EditActions, range: NSRange, changeInLength: Int, invalidatedRange: NSRange) { laid = nil }
    open func invalidateLayout(forCharacterRange: NSRange, actualCharacterRange a: NSRangePointer?) { laid = nil; a?.pointee = forCharacterRange }
    open func invalidateGlyphs(forCharacterRange: NSRange, changeInLength: Int, actualCharacterRange a: NSRangePointer?) { laid = nil; a?.pointee = forCharacterRange }
    open func invalidateDisplay(forCharacterRange: NSRange) {}
    open func invalidateDisplay(forGlyphRange: NSRange) {}
    /// Whether it lays out what somebody writes: what is read from the right then stands there.
    var writes = false
    private var lines: Laid {
        let size = textContainers.first?.size ?? .zero
        if let laid, laid.size == size { return laid }
        guard let c = textContainers.first else { return Laid(text: NSAttributedString().lines(), rects: [], used: [], bases: [], size: .zero, whole: .zero, count: 0) }
        let storage = textStorage ?? NSTextStorage(), pad = c.lineFragmentPadding, endless = size.width <= 0 || size.width > 1e6, count = storage.length
        let text = storage.lines(width: endless ? .infinity : max(0, size.width - 2 * pad), atMost: c.maximumNumberOfLines, font: .bare, hidden: hidden(storage)) { way in
            (way.sides, way.leads, way.isNewer, way.usualHyphens) = (writes, usesFontLeading, startsParagraphsApart, usesDefaultHyphenation ? 1 : 0)
            if c.exclusionPaths.isEmpty { return }
            let shapes = c.exclusionPaths.map { Obstacle($0.cgPath, evenOdd: $0.usesEvenOddFillRule) }
            (way.pad, way.sharesRows) = (pad, !startsParagraphsApart)
            way.around = { c.around(shapes, $0, $1, endless ? 1e7 : size.width) }
        }
        var out = Laid(text: text, rects: [], used: [], bases: [], size: size, whole: .null, count: count), down: CGFloat = 0
        for (i, line) in text.lines.enumerated() {
            let next = i + 1 < text.lines.count ? line.space == nil ? text.lines[i + 1].top : line.top + line.height + (text.lines.last!.top > line.top ? line.gap : 0) : line.top + line.height + line.under
            var rect = CGRect(x: 0, y: line.top + down, width: endless ? text.size.width + 2 * pad : size.width, height: next - line.top)
            if let s = line.space { (rect.origin.x, rect.size.width) = (s.from, s.to - s.from) }
            var used = CGRect(x: line.x, y: rect.minY, width: line.space == nil ? line.full + 2 * pad : min(line.full + 2 * pad, rect.maxX - line.x), height: rect.height), base = line.baseline - line.top
            let was = rect.height
            if let delegate, !line.range.isEmpty { laid = Laid(text: text, rects: [], used: [], bases: [], size: size, whole: .zero, count: count); _ = delegate.layoutManager(self, shouldSetLineFragmentRect: &rect, lineFragmentUsedRect: &used, baselineOffset: &base, in: c, forGlyphRange: NSRange(line.range)) }
            down += rect.height - was
            out.rects.append(rect); out.used.append(used); out.bases.append(base)
            out.whole = out.whole.union(used)
        }
        laid = out
        return out
    }
    /// The units that a delegate says take no room.
    private func hidden(_ storage: NSTextStorage) -> [Bool]? {
        guard let delegate, storage.length > 0 else { return nil }
        let count = storage.length
        properties = nil
        var glyphs = [CGGlyph](repeating: 1, count: count), usual = [GlyphProperty](repeating: [], count: count)
        let units = Array(storage.string.utf16), chars = Array(0..<count)
        for (i, u) in units.enumerated() { if u == 0x20 { usual[i] = .elastic } else if u < 0x20 { usual[i] = .controlCharacter }; glyphs[i] = u }
        guard delegate.layoutManager(self, shouldGenerateGlyphs: glyphs, properties: usual, characterIndexes: chars, font: storage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont ?? .bare, forGlyphRange: NSRange(location: 0, length: count)) > 0, let said = properties else { return nil }
        return said.enumerated().map { i, p in p.contains(.null) || p.contains(.controlCharacter) && units[i] >= 0x20 && delegate.layoutManager(self, shouldUse: .whitespace, forControlCharacterAt: i).contains(.zeroAdvancement) }
    }
    open func setGlyphs(_ g: UnsafePointer<CGGlyph>, properties p: UnsafePointer<GlyphProperty>, characterIndexes: UnsafePointer<Int>, font: UIFont, forGlyphRange r: NSRange) {
        var all = properties ?? [GlyphProperty](repeating: [], count: textStorage?.length ?? 0)
        for i in 0..<r.length where characterIndexes[i] < all.count { all[characterIndexes[i]] = p[i] }
        properties = all
    }
    private func line(of i: Int, _ l: Laid) -> Int {
        var (low, high) = (0, l.text.lines.count - 1)
        while low < high { let mid = (low + high + 1) / 2; if l.text.lines[mid].range.lowerBound <= i { low = mid } else { high = mid - 1 } }
        return max(0, low)
    }
    private func line(at y: CGFloat, _ l: Laid) -> Int {
        var (low, high) = (0, l.rects.count - 1)
        while low < high { let mid = (low + high) / 2; if l.rects[mid].maxY > y { high = mid } else { low = mid + 1 } }
        return max(0, low)
    }
    private var pad: CGFloat { textContainers.first?.lineFragmentPadding ?? 0 }
    /// Where the letter at `i` starts, across the container: its right end if it is read from there.
    func pen(_ i: Int) -> CGFloat { let l = lines; guard !l.rects.isEmpty else { return pad }; let one = l.text.lines[line(of: i, l)]; return pad + one.x + l.text.caret(i, in: one) }
    /// The caret before the letter at `i`.
    func caret(_ i: Int) -> CGRect {
        let l = lines
        guard !l.rects.isEmpty else { return CGRect(x: pad, y: 0, width: 2, height: 0) }
        let n = line(of: i, l), one = l.text.lines[n]
        return CGRect(x: pen(i), y: l.rects[n].minY + l.bases[n] - one.ascent, width: 2, height: one.ascent + one.descent + one.under)
    }
    /// The place between two letters that is closest to a point.
    func place(_ p: CGPoint) -> Int { var part: CGFloat = 0; let i = characterIndex(for: p, in: textContainers[0], fractionOfDistanceBetweenInsertionPoints: &part); return part > 0.5 && i < lines.count && !ends(i) ? i + units(i) : i }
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
    open var extraLineFragmentTextContainer: NSTextContainer? { extra == nil ? nil : textContainers.first }
    open func setExtraLineFragmentRect(_ r: CGRect, usedRect: CGRect, textContainer: NSTextContainer) { _ = lines; if let extra { laid?.rects[extra] = r; laid?.used[extra] = usedRect } }
    open func propertyForGlyph(at i: Int) -> GlyphProperty { _ = lines; if let properties, properties.indices.contains(i) { return properties[i] }; let u = ((textStorage?.string ?? "") as NSString).character(at: i); return u == 0x20 ? .elastic : u < 0x20 ? .controlCharacter : [] }
    open func usedRect(for c: NSTextContainer) -> CGRect { let w = lines.whole; return w.isNull ? .zero : w }
    open func glyphRange(for: NSTextContainer) -> NSRange { NSRange(location: 0, length: lines.count) }
    open func glyphRange(forCharacterRange r: NSRange, actualCharacterRange a: NSRangePointer?) -> NSRange { a?.pointee = r; return r }
    open func characterRange(forGlyphRange r: NSRange, actualGlyphRange a: NSRangePointer?) -> NSRange { a?.pointee = r; return r }
    open func glyphRange(forBoundingRect r: CGRect, in: NSTextContainer) -> NSRange {
        let l = lines
        guard !l.rects.isEmpty, l.count > 0, r.maxY > 0, r.minY < l.rects.last!.maxY else { return NSRange(location: 0, length: 0) }
        var end = line(at: max(r.minY, r.maxY - 0.001), l)
        while end + 1 < l.rects.count, l.rects[end + 1].minY == l.rects[end].minY { end += 1 }
        let a = l.text.lines[line(at: r.minY, l)].range.lowerBound, b = l.text.lines[end].range.upperBound
        return NSRange(location: a, length: b - a)
    }
    open func glyphRange(forBoundingRectWithoutAdditionalLayout r: CGRect, in c: NSTextContainer) -> NSRange { glyphRange(forBoundingRect: r, in: c) }
    /// A piece for each line that the range is in.
    private func pieces(_ r: NSRange, toTheEdge: Bool) -> [CGRect] {
        let l = lines
        guard !l.rects.isEmpty else { return [] }
        return (line(of: r.location, l)...line(of: max(r.location, NSMaxRange(r) - 1), l)).flatMap { n -> [CGRect] in
            let one = l.text.lines[n], from = max(one.range.lowerBound, r.location), to = min(one.range.upperBound, NSMaxRange(r)), x = pen(from), onward = toTheEdge && to == one.range.upperBound && (NSMaxRange(r) > to || to > from && ends(to - 1))
            if let ways = l.text.ways, from < to {
                // Words of both kinds are in parts, and those that touch are one.
                var all = l.text.parts(from..<to).map { (from: pad + one.x + $0.from, to: pad + one.x + $0.to) }.sorted { $0.from < $1.from }
                let leftward = ways.level(ofParagraphAt: one.range.lowerBound) & 1 == 1
                if onward, !leftward { all.append((pad + one.x + one.width, l.rects[n].maxX - pad)) }
                var out: [CGRect] = []
                for a in all where a.to > a.from { if let b = out.last, a.from <= b.maxX + 0.01 { out[out.count - 1].size.width = max(b.maxX, a.to) - b.minX } else { out.append(CGRect(x: a.from, y: l.rects[n].minY, width: a.to - a.from, height: l.rects[n].height)) } }
                if onward, leftward, one.x > 0 { out.insert(CGRect(x: pad, y: l.rects[n].minY, width: one.x, height: l.rects[n].height), at: 0) }
                return out
            }
            let last = to == one.range.upperBound, end = onward ? l.rects[n].maxX - pad : last && (to == 0 || ends(to - 1) || toTheEdge == false) ? max(x, pad + one.x + one.width) : max(x, last ? pad + one.x + one.width : pen(to))
            return [CGRect(x: x, y: l.rects[n].minY, width: max(0, end - x), height: l.rects[n].height)]
        }
    }
    open func boundingRect(forGlyphRange r: NSRange, in: NSTextContainer) -> CGRect { let all = pieces(r, toTheEdge: false); return all.dropFirst().reduce(all.first ?? .zero) { $0.union($1) } }
    open func enumerateEnclosingRects(forGlyphRange r: NSRange, withinSelectedGlyphRange: NSRange, in: NSTextContainer, using f: @escaping (CGRect, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for one in pieces(r, toTheEdge: true) { f(one, &stop); if stop.boolValue { return } } }
    open func lineFragmentRect(forGlyphAt i: Int, effectiveRange r: NSRangePointer?) -> CGRect { let l = lines; guard !l.rects.isEmpty else { return .zero }; let n = line(of: i, l); r?.pointee = NSRange(l.text.lines[n].range); return l.rects[n] }
    open func lineFragmentRect(forGlyphAt i: Int, effectiveRange r: NSRangePointer?, withoutAdditionalLayout: Bool) -> CGRect { lineFragmentRect(forGlyphAt: i, effectiveRange: r) }
    open func lineFragmentUsedRect(forGlyphAt i: Int, effectiveRange r: NSRangePointer?) -> CGRect { let l = lines; guard !l.rects.isEmpty else { return .zero }; let n = line(of: i, l); r?.pointee = NSRange(l.text.lines[n].range); return l.used[n] }
    open func lineFragmentUsedRect(forGlyphAt i: Int, effectiveRange r: NSRangePointer?, withoutAdditionalLayout: Bool) -> CGRect { lineFragmentUsedRect(forGlyphAt: i, effectiveRange: r) }
    /// Where a letter sits on its baseline, from the corner of its line.
    open func location(forGlyphAt i: Int) -> CGPoint { let l = lines; guard !l.rects.isEmpty else { return .zero }; let n = line(of: i, l); return CGPoint(x: l.text.ways == nil ? pen(i) : pad + l.text.lines[n].x + l.text.pens[min(i, l.text.pens.count - 1)], y: l.bases[n]) }
    open func glyphIndexForCharacter(at i: Int) -> Int { i }
    open func characterIndexForGlyph(at i: Int) -> Int { i }
    open func glyphIndex(for p: CGPoint, in c: NSTextContainer) -> Int { glyphIndex(for: p, in: c, fractionOfDistanceThroughGlyph: nil) }
    open func glyphIndex(for p: CGPoint, in: NSTextContainer, fractionOfDistanceThroughGlyph part: UnsafeMutablePointer<CGFloat>?) -> Int {
        let l = lines
        part?.pointee = 0
        guard !l.rects.isEmpty, l.count > 0 else { return 0 }
        var n = line(at: p.y, l)
        while n + 1 < l.rects.count, l.rects[n + 1].minY == l.rects[n].minY, l.rects[n + 1].minX <= p.x { n += 1 }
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
        if let extra, p.y >= l.rects[extra].minY { return l.count }
        return glyphIndex(for: p, in: c, fractionOfDistanceThroughGlyph: part)
    }
    open func textContainer(forGlyphAt: Int, effectiveRange r: NSRangePointer?) -> NSTextContainer? { r?.pointee = NSRange(location: 0, length: lines.count); return textContainers.first }
    open func isValidGlyphIndex(_ i: Int) -> Bool { (0..<numberOfGlyphs).contains(i) }
    open func firstUnlaidCharacterIndex() -> Int { numberOfGlyphs }
    open func truncatedGlyphRange(inLineFragmentForGlyphAt: Int) -> NSRange { NSRange(location: NSNotFound, length: 0) }
    open func enumerateLineFragments(forGlyphRange r: NSRange, using f: @escaping (CGRect, CGRect, NSTextContainer, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        let l = lines
        guard r.length > 0, !l.rects.isEmpty, let c = textContainers.first else { return }
        var stop = ObjCBool(false)
        for n in line(of: r.location, l)...line(of: NSMaxRange(r) - 1, l) where !l.text.lines[n].range.isEmpty { f(l.rects[n], l.used[n], c, NSRange(l.text.lines[n].range), &stop); if stop.boolValue { return } }
    }
    open func drawBackground(forGlyphRange r: NSRange, at p: CGPoint) {
        guard let ctx = UIGraphicsGetCurrentContext(), let storage = textStorage, r.length > 0 else { return }
        storage.enumerateAttribute(.backgroundColor, in: r) { v, part, _ in
            guard let c = v as? UIColor else { return }
            ctx.saveGState()
            ctx.setFillColor(c.cgColor)
            for one in self.pieces(part, toTheEdge: false) { ctx.fill(one.offsetBy(dx: p.x, dy: p.y)) }
            ctx.restoreGState()
        }
    }
    open func drawGlyphs(forGlyphRange r: NSRange, at p: CGPoint) {
        guard let ctx = UIGraphicsGetCurrentContext(), let storage = textStorage, r.length > 0 else { return }
        let l = lines, list = DisplayList()
        guard !l.rects.isEmpty else { return }
        let px = max(1, UITraitCollection.current.displayScale)
        for n in line(of: r.location, l)...line(of: max(r.location, NSMaxRange(r) - 1), l) {
            let one = l.text.lines[n], from = max(one.range.lowerBound, r.location), to = min(one.range.upperBound, NSMaxRange(r))
            guard to > from else { continue }
            var y = p.y + l.rects[n].minY + l.bases[n]
            if startsParagraphsApart {
                // The newer text layout has a view for each paragraph, which begins on a whole px, and letters in it stand on the next one.
                var k = n
                while k > 0, !l.text.lines[k].range.isEmpty, (storage.string as NSString).character(at: l.text.lines[k].range.lowerBound - 1) != 10 { k -= 1 }
                let top = (p.y + l.rects[k].minY) * px
                y = ((top + 0.01).rounded(.down) + y * px - top + 0.02).rounded(.up) / px
            }
            storage.write(l.text, one, from..<to, at: CGPoint(x: p.x + pad + one.x, y: y), room: l.size.width - 2 * pad, mode: textContainers.first?.lineBreakMode == .byWordWrapping ? .byTruncatingTail : textContainers.first?.lineBreakMode ?? .byTruncatingTail, hides: properties, into: list)
        }
        ctx.add(.list(list))
    }
    open func showCGGlyphs(_ g: UnsafePointer<CGGlyph>, positions p: UnsafePointer<CGPoint>, count: Int, font: UIFont, textMatrix: CGAffineTransform, attributes: [NSAttributedString.Key: Any], in ctx: CGContext) { CTFontDrawGlyphs(font, g, p, count, ctx) }
    open func setTemporaryAttributes(_ a: [NSAttributedString.Key: Any], forCharacterRange: NSRange) {}
}
