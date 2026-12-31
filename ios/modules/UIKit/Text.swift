import CoreGraphics

// What a text is written with, and the classes that lay it out. The lines and the glyphs aren't made yet.

public nonisolated enum NSTextAlignment: Int, Sendable { case left, center, right, justified, natural }
public nonisolated enum NSWritingDirection: Int, Sendable { case natural = -1, leftToRight, rightToLeft }
public nonisolated enum NSLineBreakMode: Int, Sendable { case byWordWrapping, byCharWrapping, byClipping, byTruncatingHead, byTruncatingTail, byTruncatingMiddle }
public nonisolated struct NSUnderlineStyle: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let single = Self(rawValue: 1), thick = Self(rawValue: 2), double = Self(rawValue: 9), patternDot = Self(rawValue: 0x100), patternDash = Self(rawValue: 0x200), patternDashDot = Self(rawValue: 0x300), patternDashDotDot = Self(rawValue: 0x400), byWord = Self(rawValue: 0x8000) }
public nonisolated struct NSStringDrawingOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let usesLineFragmentOrigin = Self(rawValue: 1), usesFontLeading = Self(rawValue: 2), truncatesLastVisibleLine = Self(rawValue: 32) }
public nonisolated final class NSStringDrawingContext: NSObject {}

extension NSAttributedString.Key {
    public nonisolated static let font = Self(rawValue: "NSFont"), foregroundColor = Self(rawValue: "NSColor"), backgroundColor = Self(rawValue: "NSBackgroundColor"), paragraphStyle = Self(rawValue: "NSParagraphStyle"), attachment = Self(rawValue: "NSAttachment"), link = Self(rawValue: "NSLink"), kern = Self(rawValue: "NSKern"), tracking = Self(rawValue: "CTTracking")
    public nonisolated static let ligature = Self(rawValue: "NSLigature"), strikethroughStyle = Self(rawValue: "NSStrikethrough"), underlineStyle = Self(rawValue: "NSUnderline"), strokeColor = Self(rawValue: "NSStrokeColor"), strokeWidth = Self(rawValue: "NSStrokeWidth"), shadow = Self(rawValue: "NSShadow"), underlineColor = Self(rawValue: "NSUnderlineColor"), strikethroughColor = Self(rawValue: "NSStrikethroughColor"), baselineOffset = Self(rawValue: "NSBaselineOffset"), obliqueness = Self(rawValue: "NSObliqueness"), writingDirection = Self(rawValue: "NSWritingDirection")
}

public nonisolated class NSParagraphStyle: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
    fileprivate struct Own: Hashable { var alignment = NSTextAlignment.natural, wrap = NSLineBreakMode.byWordWrapping, direction = NSWritingDirection.natural, spacing: CGFloat = 0, after: CGFloat = 0, before: CGFloat = 0, first: CGFloat = 0, head: CGFloat = 0, tail: CGFloat = 0, least: CGFloat = 0, most: CGFloat = 0, multiple: CGFloat = 0, hyphens: Float = 0, tabs: [NSTextTab]?, tab: CGFloat = 0 }
    fileprivate var own = Own()
    public override init() { super.init() }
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
}
public nonisolated final class NSMutableParagraphStyle: NSParagraphStyle, @unchecked Sendable { public func setParagraphStyle(_ s: NSParagraphStyle) { own = s.own } }
public nonisolated final class NSTextTab: NSObject, @unchecked Sendable {
    public struct OptionKey: Hashable, Sendable { public let rawValue: String }
    public let alignment: NSTextAlignment, location: CGFloat
    public init(textAlignment: NSTextAlignment, location: CGFloat, options: [OptionKey: Any] = [:]) { (alignment, self.location) = (textAlignment, location) }
    public override func isEqual(_ o: Any?) -> Bool { (o as? NSTextTab).map { $0.alignment == alignment && $0.location == location } ?? false }
    public override var hash: Int { location.hashValue }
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
    @MainActor public func size(withAttributes: [NSAttributedString.Key: Any]? = nil) -> CGSize { unready("the width of a text") }
    @MainActor public func draw(at p: CGPoint, withAttributes: [NSAttributedString.Key: Any]? = nil) { unready("drawing a text") }
    @MainActor public func draw(in r: CGRect, withAttributes: [NSAttributedString.Key: Any]? = nil) { unready("drawing a text") }
    @MainActor public func boundingRect(with: CGSize, options: NSStringDrawingOptions = [], attributes: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) -> CGRect { unready("the size of a text") }
}
extension NSAttributedString {
    @MainActor public func size() -> CGSize { unready("the width of a text") }
    @MainActor public func draw(at p: CGPoint) { unready("drawing a text") }
    @MainActor public func draw(in r: CGRect) { unready("drawing a text") }
    @MainActor public func draw(with r: CGRect, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) { unready("drawing a text") }
    @MainActor public func boundingRect(with: CGSize, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) -> CGRect { unready("the size of a text") }
}

// MARK: The storage

public nonisolated struct NSTextStorageEditActions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let editedAttributes = Self(rawValue: 1), editedCharacters = Self(rawValue: 2) }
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
    // The usual text keeps the words and the looks; every way of changing them ends in one of these.
    open override func replaceCharacters(in range: NSRange, with s: String) { beginEditing(); super.replaceCharacters(in: range, with: s); edited(.editedCharacters, range: range, changeInLength: s.utf16.count - range.length); endEditing() }
    open override func setAttributes(_ a: [NSAttributedString.Key: Any]?, range: NSRange) { beginEditing(); super.setAttributes(a, range: range); edited(.editedAttributes, range: range, changeInLength: 0); endEditing() }
    open override func addAttribute(_ name: NSAttributedString.Key, value: Any, range: NSRange) { beginEditing(); super.addAttributes([name: value], range: range); edited(.editedAttributes, range: range, changeInLength: 0); endEditing() }
    open override func addAttributes(_ a: [NSAttributedString.Key: Any], range: NSRange) { beginEditing(); super.addAttributes(a, range: range); edited(.editedAttributes, range: range, changeInLength: 0); endEditing() }
    open override func removeAttribute(_ name: NSAttributedString.Key, range: NSRange) { beginEditing(); super.removeAttribute(name, range: range); edited(.editedAttributes, range: range, changeInLength: 0); endEditing() }
    open override func replaceCharacters(in range: NSRange, with t: NSAttributedString) { beginEditing(); super.replaceCharacters(in: range, with: t); edited([.editedCharacters, .editedAttributes], range: range, changeInLength: t.length - range.length); endEditing() }
}

// MARK: The layout

@MainActor @preconcurrency open class NSTextContainer: NSObject {
    open var size: CGSize, lineFragmentPadding: CGFloat = 5, maximumNumberOfLines = 0, lineBreakMode = NSLineBreakMode.byWordWrapping, exclusionPaths: [UIBezierPath] = [], widthTracksTextView = false, heightTracksTextView = false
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
public nonisolated struct NSGlyphProperty: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let null = Self(rawValue: 1), controlCharacter = Self(rawValue: 2), elastic = Self(rawValue: 4), nonBaseCharacter = Self(rawValue: 8) }
public nonisolated struct NSControlCharacterAction: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let zeroAdvancement = Self(rawValue: 1), whitespace = Self(rawValue: 2), horizontalTab = Self(rawValue: 4), lineBreak = Self(rawValue: 8), paragraphBreak = Self(rawValue: 16), containerBreak = Self(rawValue: 32) }
@MainActor @preconcurrency open class NSLayoutManager: NSObject {
    public typealias GlyphProperty = NSGlyphProperty
    public typealias ControlCharacterAction = NSControlCharacterAction
    open weak var textStorage: NSTextStorage?
    open weak var delegate: (any NSLayoutManagerDelegate)?
    open private(set) var textContainers: [NSTextContainer] = []
    open var allowsNonContiguousLayout = false, usesFontLeading = true, showsInvisibleCharacters = false, showsControlCharacters = false, usesDefaultHyphenation = false, limitsLayoutForSuspiciousContents = false
    open var hasNonContiguousLayout: Bool { false }
    @MainActor public override init() { super.init() }
    open func addTextContainer(_ c: NSTextContainer) { textContainers.append(c); c.layoutManager = self }
    open func removeTextContainer(at i: Int) { textContainers.remove(at: i).layoutManager = nil }
    /// An edit makes the lines old, and there are none yet.
    open func processEditing(for storage: NSTextStorage, edited: NSTextStorage.EditActions, range: NSRange, changeInLength: Int, invalidatedRange: NSRange) {}
    open func invalidateLayout(forCharacterRange: NSRange, actualCharacterRange: NSRangePointer?) {}
    open func invalidateGlyphs(forCharacterRange: NSRange, changeInLength: Int, actualCharacterRange: NSRangePointer?) {}
    open func invalidateDisplay(forCharacterRange: NSRange) {}
    open func invalidateDisplay(forGlyphRange: NSRange) {}
    private func lines<T>(_ what: String = #function) -> T { unready("the lines of a text: \(what)") }
    open func ensureLayout(for: NSTextContainer) { lines() as Void }
    open func ensureLayout(forCharacterRange: NSRange) { lines() as Void }
    open func ensureLayout(forGlyphRange: NSRange) { lines() as Void }
    open func ensureLayout(forBoundingRect: CGRect, in: NSTextContainer) { lines() as Void }
    open func ensureGlyphs(forCharacterRange: NSRange) { lines() as Void }
    open var numberOfGlyphs: Int { lines() }
    open var extraLineFragmentRect: CGRect { lines() }
    open var extraLineFragmentUsedRect: CGRect { lines() }
    open var extraLineFragmentTextContainer: NSTextContainer? { lines() }
    open func setExtraLineFragmentRect(_ r: CGRect, usedRect: CGRect, textContainer: NSTextContainer) { lines() as Void }
    open func propertyForGlyph(at i: Int) -> GlyphProperty { unready("the glyphs of a text") }
    open func setGlyphs(_ g: UnsafePointer<CGGlyph>, properties: UnsafePointer<GlyphProperty>, characterIndexes: UnsafePointer<Int>, font: UIFont, forGlyphRange: NSRange) { lines() as Void }
    open func usedRect(for: NSTextContainer) -> CGRect { lines() }
    open func glyphRange(for: NSTextContainer) -> NSRange { lines() }
    open func glyphRange(forCharacterRange: NSRange, actualCharacterRange: NSRangePointer?) -> NSRange { lines() }
    open func characterRange(forGlyphRange: NSRange, actualGlyphRange: NSRangePointer?) -> NSRange { lines() }
    open func glyphRange(forBoundingRect: CGRect, in: NSTextContainer) -> NSRange { lines() }
    open func glyphRange(forBoundingRectWithoutAdditionalLayout: CGRect, in: NSTextContainer) -> NSRange { lines() }
    open func boundingRect(forGlyphRange: NSRange, in: NSTextContainer) -> CGRect { lines() }
    open func lineFragmentRect(forGlyphAt: Int, effectiveRange: NSRangePointer?) -> CGRect { lines() }
    open func lineFragmentRect(forGlyphAt: Int, effectiveRange: NSRangePointer?, withoutAdditionalLayout: Bool) -> CGRect { lines() }
    open func lineFragmentUsedRect(forGlyphAt: Int, effectiveRange: NSRangePointer?) -> CGRect { lines() }
    open func lineFragmentUsedRect(forGlyphAt: Int, effectiveRange: NSRangePointer?, withoutAdditionalLayout: Bool) -> CGRect { lines() }
    open func location(forGlyphAt: Int) -> CGPoint { lines() }
    open func glyphIndexForCharacter(at: Int) -> Int { lines() }
    open func characterIndexForGlyph(at: Int) -> Int { lines() }
    open func glyphIndex(for: CGPoint, in: NSTextContainer) -> Int { lines() }
    open func glyphIndex(for: CGPoint, in: NSTextContainer, fractionOfDistanceThroughGlyph: UnsafeMutablePointer<CGFloat>?) -> Int { lines() }
    open func characterIndex(for: CGPoint, in: NSTextContainer, fractionOfDistanceBetweenInsertionPoints: UnsafeMutablePointer<CGFloat>?) -> Int { lines() }
    open func textContainer(forGlyphAt: Int, effectiveRange: NSRangePointer?) -> NSTextContainer? { lines() }
    open func isValidGlyphIndex(_ i: Int) -> Bool { lines() }
    open func firstUnlaidCharacterIndex() -> Int { 0 }
    open func truncatedGlyphRange(inLineFragmentForGlyphAt: Int) -> NSRange { lines() }
    open func enumerateLineFragments(forGlyphRange: NSRange, using: @escaping (CGRect, CGRect, NSTextContainer, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) { lines() as Void }
    open func enumerateEnclosingRects(forGlyphRange: NSRange, withinSelectedGlyphRange: NSRange, in: NSTextContainer, using: @escaping (CGRect, UnsafeMutablePointer<ObjCBool>) -> Void) { lines() as Void }
    open func drawBackground(forGlyphRange: NSRange, at: CGPoint) {}
    open func drawGlyphs(forGlyphRange: NSRange, at: CGPoint) { unready("drawing a text") as Void }
    open func showCGGlyphs(_ g: UnsafePointer<CGGlyph>, positions: UnsafePointer<CGPoint>, count: Int, font: UIFont, textMatrix: CGAffineTransform, attributes: [NSAttributedString.Key: Any], in: CGContext) { unready("drawing a text") as Void }
    open func setTemporaryAttributes(_ a: [NSAttributedString.Key: Any], forCharacterRange: NSRange) {}
}
