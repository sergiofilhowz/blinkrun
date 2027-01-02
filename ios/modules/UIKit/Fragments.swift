import CoreGraphics

// The newer of Apple's two ways to lay out text: a text is elements, its paragraphs, and each has a fragment that says where its lines are and
// draws them. What stands where is worked out by an `NSLayoutManager` that nobody sees, which a text view has anyway.

// MARK: Places

public nonisolated protocol NSTextLocation: NSObjectProtocol { func compare(_ location: any NSTextLocation) -> ComparisonResult }
/// A place in a text of `NSTextContentStorage`: how many UTF-16 units are before it.
nonisolated final class Mark: NSObject, NSTextLocation {
    let at: Int
    init(_ i: Int) { at = i; super.init() }
    func compare(_ o: any NSTextLocation) -> ComparisonResult { guard let o = o as? Mark else { return .orderedSame }; return at < o.at ? .orderedAscending : at > o.at ? .orderedDescending : .orderedSame }
    override func isEqual(_ o: Any?) -> Bool { (o as? Mark)?.at == at }
    override var hash: Int { at }
    override var description: String { "\(at)" }
    override var debugDescription: String { "NSCountableTextLocation: \(at)" }
}
open nonisolated class NSTextRange: NSObject {
    public let location: any NSTextLocation, endLocation: any NSTextLocation
    public init?(location a: any NSTextLocation, end b: (any NSTextLocation)?) {
        let b = b ?? a
        if b.compare(a) == .orderedAscending { return nil }
        (location, endLocation) = (a, b)
        super.init()
    }
    public convenience init?(location: any NSTextLocation, endLocation: (any NSTextLocation)?) { self.init(location: location, end: endLocation) }
    public convenience init(location: any NSTextLocation) { self.init(location: location, end: nil)! }
    convenience init(_ r: NSRange) { self.init(location: Mark(r.location), end: Mark(NSMaxRange(r)))! }
    open var isEmpty: Bool { location.compare(endLocation) == .orderedSame }
    open func isEqual(to r: NSTextRange) -> Bool { location.compare(r.location) == .orderedSame && endLocation.compare(r.endLocation) == .orderedSame }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSTextRange).map { isEqual(to: $0) } ?? false }
    open override var hash: Int { location.hash ^ endLocation.hash &* 31 }
    open override var description: String { "\(location)...\(endLocation)" }
    open override var debugDescription: String { if let a = location as? Mark, let b = endLocation as? Mark { "NSCountableTextRange: {\(a.at), \(b.at - a.at)}" } else { description } }
    open func contains(_ l: any NSTextLocation) -> Bool { location.compare(l) != .orderedDescending && l.compare(endLocation) == .orderedAscending }
    open func contains(_ r: NSTextRange) -> Bool { location.compare(r.location) != .orderedDescending && r.endLocation.compare(endLocation) != .orderedDescending }
    open func intersects(_ r: NSTextRange) -> Bool { location.compare(r.endLocation) == .orderedAscending && r.location.compare(endLocation) == .orderedAscending }
    open func intersection(_ r: NSTextRange) -> NSTextRange? { NSTextRange(location: location.compare(r.location) == .orderedAscending ? r.location : location, end: endLocation.compare(r.endLocation) == .orderedAscending ? endLocation : r.endLocation) }
    open func union(_ r: NSTextRange) -> NSTextRange { NSTextRange(location: location.compare(r.location) == .orderedAscending ? location : r.location, end: endLocation.compare(r.endLocation) == .orderedAscending ? r.endLocation : endLocation)! }
}

// MARK: Elements

open nonisolated class NSTextElement: NSObject {
    public init(textContentManager m: NSTextContentManager?) { textContentManager = m; super.init() }
    open weak var textContentManager: NSTextContentManager?
    open var elementRange: NSTextRange?
    open var childElements: [NSTextElement] { [] }
    open weak var parent: NSTextElement? { nil }
    open var isRepresentedElement: Bool { true }
}
open nonisolated class NSTextParagraph: NSTextElement {
    private let words: NSAttributedString
    public init(attributedString s: NSAttributedString?) { words = s.map { NSAttributedString(attributedString: $0) } ?? NSAttributedString(); super.init(textContentManager: nil) }
    open var attributedString: NSAttributedString { words }
    open override var description: String { "<\(type(of: self)): \(whereabouts(self)) \"\(attributedString.string)\">" }
    /// How long what ends it is.
    private var ending: Int { let s = attributedString.string as NSString, n = s.length; guard n > 0 else { return 0 }; let c = s.character(at: n - 1); return c == 10 && n > 1 && s.character(at: n - 2) == 13 ? 2 : c == 10 || c == 13 || c == 0x2029 ? 1 : 0 }
    private var start: Int { (elementRange?.location as? Mark)?.at ?? 0 }
    open var paragraphContentRange: NSTextRange? { NSTextRange(NSRange(location: start, length: attributedString.length - ending)) }
    open var paragraphSeparatorRange: NSTextRange? { NSTextRange(NSRange(location: start + attributedString.length - ending, length: ending)) }
}
/// An item of a list, with the items under it.
open nonisolated class NSTextListElement: NSTextParagraph {
    public let textList: NSTextList, contents: NSAttributedString?, markerAttributes: [NSAttributedString.Key: Any]?
    private let under: [NSTextListElement]
    private weak var over: NSTextListElement?
    public init(parent: NSTextListElement?, textList l: NSTextList, contents c: NSAttributedString?, markerAttributes m: [NSAttributedString.Key: Any]? = nil, children all: [NSTextListElement]?) {
        (textList, contents, markerAttributes, under, over) = (l, c, m, all ?? [], parent)
        super.init(attributedString: c)
        for one in under { one.over = self }
    }
    public convenience init(parentElement: NSTextListElement?, textList l: NSTextList, contents c: NSAttributedString?, markerAttributes m: [NSAttributedString.Key: Any]? = nil, childElements: [NSTextListElement]?) { self.init(parent: parentElement, textList: l, contents: c, markerAttributes: m, children: childElements) }
    public convenience init(contents c: NSAttributedString, markerAttributes m: [NSAttributedString.Key: Any]? = nil, textList l: NSTextList, children all: [NSTextListElement]?) { self.init(parent: nil, textList: l, contents: c, markerAttributes: m, children: all) }
    public convenience init(contents c: NSAttributedString, markerAttributes m: [NSAttributedString.Key: Any]? = nil, textList l: NSTextList, childElements all: [NSTextListElement]?) { self.init(contents: c, markerAttributes: m, textList: l, children: all) }
    public convenience init?(children all: [NSTextListElement], textList l: NSTextList, nestingLevel: Int) { self.init(parent: nil, textList: l, contents: nil, children: all) }
    public convenience init?(childElements all: [NSTextListElement], textList l: NSTextList, nestingLevel: Int) { self.init(children: all, textList: l, nestingLevel: nestingLevel) }
    open override var childElements: [NSTextListElement] { under }
    open override weak var parent: NSTextListElement? { over }
}

@_foreign public nonisolated struct NSTextContentManagerEnumerationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let reverse = Self(rawValue: 1) }
@MainActor @preconcurrency public protocol NSTextElementProvider: NSObjectProtocol {
    var documentRange: NSTextRange { get }
    @discardableResult func enumerateTextElements(from: (any NSTextLocation)?, options: NSTextContentManager.EnumerationOptions = [], using block: (NSTextElement) -> Bool) -> (any NSTextLocation)?
    func replaceContents(in range: NSTextRange, with elements: [NSTextElement]?)
    func synchronizeToBackingStore(_ done: (@Sendable ((any Error)?) -> Void)? = nil)
    func location(_ l: any NSTextLocation, offsetBy n: Int) -> (any NSTextLocation)?
    func offset(from a: any NSTextLocation, to b: any NSTextLocation) -> Int
    func adjustedRange(from r: NSTextRange, forEditingTextSelection: Bool) -> NSTextRange?
}
@MainActor @preconcurrency public protocol NSTextContentManagerDelegate: NSObjectProtocol {
    func textContentManager(_ m: NSTextContentManager, textElementAt: any NSTextLocation) -> NSTextElement?
    func textContentManager(_ m: NSTextContentManager, shouldEnumerate: NSTextElement, options: NSTextContentManager.EnumerationOptions) -> Bool
}
extension NSTextContentManagerDelegate {
    public func textContentManager(_ m: NSTextContentManager, textElementAt: any NSTextLocation) -> NSTextElement? { nil }
    public func textContentManager(_ m: NSTextContentManager, shouldEnumerate: NSTextElement, options: NSTextContentManager.EnumerationOptions) -> Bool { true }
}
@MainActor @preconcurrency public protocol NSTextContentStorageDelegate: NSTextContentManagerDelegate { func textContentStorage(_ s: NSTextContentStorage, textParagraphWith: NSRange) -> NSTextParagraph? }
extension NSTextContentStorageDelegate { public func textContentStorage(_ s: NSTextContentStorage, textParagraphWith: NSRange) -> NSTextParagraph? { nil } }

/// A text that somebody keeps. One of an app's own says how far its places are from each other, as `NSTextContentStorage` does.
@MainActor @preconcurrency open class NSTextContentManager: NSObject, NSSecureCoding, NSTextElementProvider {
    public typealias EnumerationOptions = NSTextContentManagerEnumerationOptions
    public nonisolated static let storageUnsupportedAttributeAddedNotification = NSNotification.Name("NSTextContentStorageUnsupportedAttributeAddedNotification")
    open weak var delegate: (any NSTextContentManagerDelegate)? { didSet { changed() } }
    open private(set) var textLayoutManagers: [NSTextLayoutManager] = []
    open var primaryTextLayoutManager: NSTextLayoutManager?
    open var automaticallySynchronizesTextLayoutManagers = true { didSet { if !automaticallySynchronizesTextLayoutManagers { unready("a text whose layout is told later that it changed") as Void } } }
    open var automaticallySynchronizesToBackingStore = true { didSet { if !automaticallySynchronizesToBackingStore { unready("a text that is written back later") as Void } } }
    open private(set) var hasEditingTransaction = false
    @MainActor public override init() { super.init() }
    open nonisolated class var supportsSecureCoding: Bool { true }
    /// With those that lay out its text
    open nonisolated func encode(with c: NSCoder) {
        nonisolated(unsafe) let (c, own) = (c, self)
        MainActor.assumeIsolated { c.encode(own.textLayoutManagers as NSArray, forKey: "textLayoutManagers"); c.encodeConditionalObject(own.primaryTextLayoutManager, forKey: "primary") }
    }
    public required init?(coder c: NSCoder) {
        super.init()
        for one in c.decodeArrayOfObjects(ofClass: NSTextLayoutManager.self, forKey: "textLayoutManagers") ?? [] { addTextLayoutManager(one) }
        primaryTextLayoutManager = c.decodeObject(of: NSTextLayoutManager.self, forKey: "primary") ?? primaryTextLayoutManager
    }
    open func addTextLayoutManager(_ m: NSTextLayoutManager) { textLayoutManagers.append(m); primaryTextLayoutManager = primaryTextLayoutManager ?? m; m.textContentManager = self; m.changed() }
    open func removeTextLayoutManager(_ m: NSTextLayoutManager) { textLayoutManagers.removeAll { $0 === m }; if primaryTextLayoutManager === m { primaryTextLayoutManager = textLayoutManagers.first }; m.textContentManager = nil; m.changed() }
    open func synchronizeTextLayoutManagers(_ done: (((any Error)?) -> Void)? = nil) { changed(); done?(nil) }
    open func textElements(for r: NSTextRange) -> [NSTextElement] {
        var all: [NSTextElement] = []
        enumerateTextElements(from: r.location, options: []) { e in
            guard let own = e.elementRange, own.location.compare(r.endLocation) == .orderedAscending || r.isEmpty && own.location.compare(r.location) != .orderedDescending else { return false }
            all.append(e)
            return true
        }
        return all
    }
    open func performEditingTransaction(_ edit: () -> Void) { let was = hasEditingTransaction; hasEditingTransaction = true; edit(); hasEditingTransaction = was; if !was { changed() } }
    open func recordEditAction(in: NSTextRange, newTextRange: NSTextRange) { if !hasEditingTransaction { changed() } }
    func changed() { for one in textLayoutManagers { one.changed() } }

    open var documentRange: NSTextRange { unready("a text content manager that doesn't say how far its text goes") }
    @discardableResult open func enumerateTextElements(from: (any NSTextLocation)?, options: EnumerationOptions = [], using block: (NSTextElement) -> Bool) -> (any NSTextLocation)? { unready("a text content manager that doesn't say what is in it") }
    open func replaceContents(in range: NSTextRange, with elements: [NSTextElement]?) { unready("a text content manager that can't change its text") }
    open func synchronizeToBackingStore(_ done: (@Sendable ((any Error)?) -> Void)? = nil) { done?(nil) }
    open func location(_ l: any NSTextLocation, offsetBy n: Int) -> (any NSTextLocation)? { nil }
    open func offset(from a: any NSTextLocation, to b: any NSTextLocation) -> Int { NSNotFound }
    open func adjustedRange(from r: NSTextRange, forEditingTextSelection: Bool) -> NSTextRange? { nil }
}
@MainActor @preconcurrency public protocol NSTextStorageObserving: NSObjectProtocol {
    var textStorage: NSTextStorage? { get set }
    func processEditing(for storage: NSTextStorage, edited: NSTextStorage.EditActions, range: NSRange, changeInLength: Int, invalidatedRange: NSRange)
    func performEditingTransaction(for storage: NSTextStorage, using edit: () -> Void)
}
/// The text of an `NSTextStorage`, whose paragraphs are its elements.
@MainActor @preconcurrency open class NSTextContentStorage: NSTextContentManager, NSTextStorageObserving {
    open override weak var delegate: (any NSTextContentStorageDelegate)? { get { super.delegate as? any NSTextContentStorageDelegate } set { super.delegate = newValue } }
    private var paragraphs: [Int: NSTextElement] = [:]
    open var textStorage: NSTextStorage? { get { hasOwn ? kept : nil } set { hasOwn = true; kept = newValue } }
    var kept: NSTextStorage? = NSTextStorage() { didSet { if oldValue?.textStorageObserver === self { oldValue?.textStorageObserver = nil }; kept?.textStorageObserver = self; changed() } }
    private var hasOwn = true
    /// Whether the markers of lists are in the text itself.
    open var includesTextListMarkers = false { didSet { if includesTextListMarkers { unready("the signs of a list as part of its text") as Void } } }
    @MainActor public override init() { super.init(); kept?.textStorageObserver = self }
    open nonisolated override func encode(with c: NSCoder) {
        super.encode(with: c)
        nonisolated(unsafe) let (c, own) = (c, self)
        MainActor.assumeIsolated { c.encode(own.attributedString, forKey: "attributedString") }
    }
    public required init?(coder c: NSCoder) { super.init(coder: c); attributedString = c.decodeObject(of: NSAttributedString.self, forKey: "attributedString") }
    open var attributedString: NSAttributedString? {
        get { kept.map { NSAttributedString(attributedString: $0) } }
        // Words that are no storage are kept, and then there is no storage.
        set { hasOwn = newValue is NSTextStorage; kept = newValue as? NSTextStorage ?? newValue.map { NSTextStorage(attributedString: $0) } }
    }
    private var length: Int { kept?.length ?? 0 }
    override func changed() { paragraphs = [:]; super.changed() }
    open func processEditing(for storage: NSTextStorage, edited: NSTextStorage.EditActions, range: NSRange, changeInLength: Int, invalidatedRange: NSRange) { paragraphs = [:]; if !hasEditingTransaction { changed() } }
    open func performEditingTransaction(for storage: NSTextStorage, using edit: () -> Void) { performEditingTransaction(edit) }
    /// What the delegate makes of a paragraph, or the paragraph as it is.
    private func element(_ r: NSRange) -> NSTextElement {
        if let one = paragraphs[r.location] { return one }
        let asked = delegate?.textContentManager(self, textElementAt: Mark(r.location)) ?? delegate?.textContentStorage(self, textParagraphWith: r)
        let own = kept?.attributedSubstring(from: r), list = asked == nil && r.length > 0 ? (own?.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.textLists.last : nil
        let one = asked ?? list.map { NSTextListElement(contents: own!, markerAttributes: nil, textList: $0, children: nil) } ?? NSTextParagraph(attributedString: own)
        one.textContentManager = self
        one.elementRange = NSTextRange(r)
        paragraphs[r.location] = one
        return one
    }
    open func attributedString(for e: NSTextElement) -> NSAttributedString? { (e as? NSTextParagraph)?.attributedString }
    open func textElement(for s: NSAttributedString) -> NSTextElement? { NSTextParagraph(attributedString: s) }
    open override var documentRange: NSTextRange { NSTextRange(NSRange(location: 0, length: length)) }
    @discardableResult open override func enumerateTextElements(from: (any NSTextLocation)?, options: EnumerationOptions = [], using block: (NSTextElement) -> Bool) -> (any NSTextLocation)? {
        guard let s = kept?.string as NSString? else { return nil }
        let back = options.contains(.reverse)
        // A text with nothing in it is one paragraph.
        if s.length == 0 { _ = block(element(NSRange(location: 0, length: 0))); return Mark(0) }
        var at = (from as? Mark)?.at ?? (back ? s.length : 0)
        while back ? at > 0 : at < s.length {
            let r = s.paragraphRange(for: NSRange(location: back ? at - 1 : at, length: 0)), one = element(r)
            at = back ? r.location : NSMaxRange(r)
            if let delegate, !delegate.textContentManager(self, shouldEnumerate: one, options: options) { continue }
            if !block(one) { break }
        }
        return Mark(at)
    }
    open override func replaceContents(in range: NSTextRange, with elements: [NSTextElement]?) {
        let all = NSMutableAttributedString()
        for e in elements ?? [] { if let s = attributedString(for: e) { all.append(s) } }
        kept?.replaceCharacters(in: units(range), with: all)
    }
    open override func location(_ l: any NSTextLocation, offsetBy n: Int) -> (any NSTextLocation)? { guard let l = l as? Mark, (0...length).contains(l.at + n) else { return nil }; return Mark(l.at + n) }
    open override func offset(from a: any NSTextLocation, to b: any NSTextLocation) -> Int { guard let a = a as? Mark, let b = b as? Mark else { return NSNotFound }; return b.at - a.at }
}

// MARK: The layout

@MainActor @preconcurrency public protocol NSTextLayoutManagerDelegate: NSObjectProtocol {
    func textLayoutManager(_ m: NSTextLayoutManager, textLayoutFragmentFor: any NSTextLocation, in: NSTextElement) -> NSTextLayoutFragment
    func textLayoutManager(_ m: NSTextLayoutManager, shouldBreakLineBefore: any NSTextLocation, hyphenating: Bool) -> Bool
    func textLayoutManager(_ m: NSTextLayoutManager, renderingAttributesForLink: Any, at: any NSTextLocation, defaultAttributes: [NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]?
    func textLayoutManager(_ m: NSTextLayoutManager, cacheTextAttachmentViewProvider: NSTextAttachmentViewProvider, for: NSTextAttachment)
    func textLayoutManager(_ m: NSTextLayoutManager, retrieveCachedTextAttachmentViewProviderFor: NSTextAttachment) -> NSTextAttachmentViewProvider?
}
extension NSTextLayoutManagerDelegate {
    public func textLayoutManager(_ m: NSTextLayoutManager, textLayoutFragmentFor: any NSTextLocation, in e: NSTextElement) -> NSTextLayoutFragment { NSTextLayoutFragment(textElement: e, range: e.elementRange) }
    public func textLayoutManager(_ m: NSTextLayoutManager, shouldBreakLineBefore: any NSTextLocation, hyphenating: Bool) -> Bool { true }
    public func textLayoutManager(_ m: NSTextLayoutManager, renderingAttributesForLink: Any, at: any NSTextLocation, defaultAttributes a: [NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any]? { a }
    /// An attachment keeps its view here as long as it is, so none is ever given away.
    public func textLayoutManager(_ m: NSTextLayoutManager, cacheTextAttachmentViewProvider: NSTextAttachmentViewProvider, for: NSTextAttachment) {}
    public func textLayoutManager(_ m: NSTextLayoutManager, retrieveCachedTextAttachmentViewProviderFor: NSTextAttachment) -> NSTextAttachmentViewProvider? { nil }
}
@MainActor @preconcurrency open class NSTextLayoutManager: NSObject, NSSecureCoding, NSTextSelectionDataSource {
    @_foreign public nonisolated enum SegmentType: Int, Sendable { case standard, selection, highlight }
    @_foreign public nonisolated struct SegmentOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let rangeNotRequired = Self(rawValue: 1), middleFragmentsExcluded = Self(rawValue: 2), headSegmentExtended = Self(rawValue: 4), tailSegmentExtended = Self(rawValue: 8), upstreamAffinity = Self(rawValue: 16) }
    open weak var delegate: (any NSTextLayoutManagerDelegate)? { didSet { inner.mayEnd = delegate == nil ? nil : { [weak self] i, hyphen in self.flatMap { m in m.delegate?.textLayoutManager(m, shouldBreakLineBefore: m.place(i), hyphenating: hyphen) } ?? true }; changed() } }
    open var usesFontLeading = true { didSet { inner.usesFontLeading = usesFontLeading; changed() } }
    open var usesHyphenation = false { didSet { inner.usesDefaultHyphenation = usesHyphenation; changed() } }
    /// Whether words that say no side stand where their own direction begins, or where the phone's does.
    open var resolvesNaturalAlignmentWithBaseWritingDirection = true { didSet { inner.sidesByWords = resolvesNaturalAlignmentWithBaseWritingDirection; changed() } }
    open var limitsLayoutForSuspiciousContents = false, layoutQueue: OperationQueue?
    open internal(set) weak var textContentManager: NSTextContentManager?
    open var textContainer: NSTextContainer? { didSet { guard isOwn, oldValue !== textContainer else { return }; oldValue?.textLayoutManager = nil; textContainer?.textLayoutManager = self; inner.adopt(textContainer); changed() } }
    open var textSelections: [NSTextSelection] = []
    open lazy var textSelectionNavigation = NSTextSelectionNavigation(dataSource: self)
    open private(set) lazy var textViewportLayoutController = NSTextViewportLayoutController(textLayoutManager: self)
    open var renderingAttributesValidator: ((NSTextLayoutManager, NSTextLayoutFragment) -> Void)?
    open class var linkRenderingAttributes: [NSAttributedString.Key: Any] { [.foregroundColor: UIColor.link] }

    /// What works out the lines: one of its own, or that of a text view.
    let inner: NSLayoutManager
    private let isOwn: Bool
    /// The text as its elements show it, where somebody has a word in that.
    private var shown: NSTextStorage?
    private var fragments: [Int: NSTextLayoutFragment] = [:], isReady = false
    @MainActor public override init() { (inner, isOwn) = (NSLayoutManager(), true); inner.startsParagraphsApart = true; super.init(); inner.before = { [weak self] in self?.prepare() } }
    /// That of a text view, which has the lines already.
    init(around m: NSLayoutManager, _ c: NSTextContainer) { (inner, isOwn, textContainer) = (m, false, c); super.init(); c.textLayoutManager = self; m.before = { [weak self] in self?.prepare() } }
    open nonisolated class var supportsSecureCoding: Bool { true }
    open nonisolated func encode(with c: NSCoder) {
        nonisolated(unsafe) let (c, own) = (c, self)
        MainActor.assumeIsolated {
            for (k, v) in [("usesFontLeading", own.usesFontLeading), ("usesHyphenation", own.usesHyphenation), ("sidesByWords", own.resolvesNaturalAlignmentWithBaseWritingDirection), ("limits", own.limitsLayoutForSuspiciousContents)] { c.encode(v, forKey: k) }
            c.encode(own.textContainer, forKey: "textContainer")
        }
    }
    public required convenience init?(coder c: NSCoder) { self.init(); reads(c) }
    /// Not in the initializer, where nobody is told of what changes.
    private func reads(_ c: NSCoder) {
        (usesFontLeading, usesHyphenation) = (c.decodeBool(forKey: "usesFontLeading"), c.decodeBool(forKey: "usesHyphenation"))
        (resolvesNaturalAlignmentWithBaseWritingDirection, limitsLayoutForSuspiciousContents) = (c.decodeBool(forKey: "sidesByWords"), c.decodeBool(forKey: "limits"))
        textContainer = c.decodeObject(of: NSTextContainer.self, forKey: "textContainer")
    }
    // One container has the whole text, and its lines go across.
    open func enumerateContainerBoundaries(from: any NSTextLocation, reverse: Bool, using block: (any NSTextLocation, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); block(reverse ? documentRange.location : documentRange.endLocation, &stop) }
    open func textLayoutOrientation(at: any NSTextLocation) -> NSTextSelectionNavigation.LayoutOrientation { .horizontal }
    open func replace(_ m: NSTextContentManager) { let old = textContentManager; old?.removeTextLayoutManager(self); m.addTextLayoutManager(self) }

    private var isDrawing = false
    /// Who shows the text hears once that it has to be laid out again.
    private func asks() { let c = textViewportLayoutController; if c.isLaid { c.isLaid = false; c.delegate?.textViewportLayoutControllerReceivedSetNeedsLayout(c) } }
    func changed() { asks(); fragments = [:]; (isReady, isAsked) = (false, false); inner.invalidateLayout(forCharacterRange: NSRange(), actualCharacterRange: nil); seen() }
    private func seen() { guard !isDrawing, let v = textViewportLayoutController.surface else { return }; v.setNeedsDisplay(); if NSTextAttachment.hasOwn { v.setNeedsLayout() } }
    /// Whether an app has a word in how paragraphs are drawn.
    var isDrawnByFragments: Bool { delegate != nil || renderingAttributesValidator != nil }
    func draw(_ r: NSRange, at p: CGPoint, in ctx: CGContext) {
        isDrawing = true
        defer { isDrawing = false }
        enumerateTextLayoutFragments(from: place(words.paragraphRange(for: NSRange(location: r.location, length: 0)).location), options: .ensuresLayout) { f in
            guard index(f.rangeInElement.location) < NSMaxRange(r) else { return false }
            let c = f.layoutFragmentFrame.origin
            f.draw(at: CGPoint(x: p.x + c.x, y: p.y + c.y), in: ctx)
            return true
        }
    }
    /// The text underneath is the storage itself, unless a delegate has its own paragraphs or leaves some out, or the text is kept elsewhere.
    private func prepare() {
        guard !isReady, let m = textContentManager else { return }
        isReady = true
        inner.folds = []
        let storage = (m as? NSTextContentStorage)?.kept
        if let storage, m.delegate == nil { shown = nil; inner.textStorage = storage; return }
        let all = NSMutableAttributedString(), whole = m.documentRange
        var seen = 0
        func skip(to i: Int) { if i > seen { inner.folds.append(NSRange(location: seen, length: i - seen)); all.append(storage?.attributedSubstring(from: NSRange(location: seen, length: i - seen)) ?? NSAttributedString(string: String(repeating: " ", count: i - seen))) } }
        m.enumerateTextElements(from: whole.location, options: []) { e in
            guard let r = e.elementRange else { return true }
            let from = index(r.location), to = index(r.endLocation), s = (e as? NSTextParagraph)?.attributedString ?? NSAttributedString()
            if s.length != to - from { unready("a paragraph that is shown with more or fewer letters than it has (\(s.length) for \(to - from))") }
            skip(to: from)
            all.append(s)
            seen = to
            return true
        }
        skip(to: index(whole.endLocation))
        let made = NSTextStorage(attributedString: all)
        shown = made
        inner.textStorage = made
    }
    func index(_ l: any NSTextLocation) -> Int {
        if let l = l as? Mark { return l.at }
        guard let m = textContentManager, case let n = m.offset(from: m.documentRange.location, to: l), n != NSNotFound else { unready("places in a text whose content manager doesn't say how far they are from each other") }
        return n
    }
    func units(_ r: NSTextRange) -> NSRange { let a = index(r.location); return NSRange(location: a, length: index(r.endLocation) - a) }
    func place(_ i: Int) -> any NSTextLocation {
        guard let m = textContentManager, !(m is NSTextContentStorage) else { return Mark(i) }
        guard let l = m.location(m.documentRange.location, offsetBy: i) else { unready("places in a text whose content manager doesn't say how far they are from each other") }
        return l
    }
    func range(_ r: NSRange) -> NSTextRange { NSTextRange(location: place(r.location), end: place(NSMaxRange(r)))! }
    var words: NSString { prepare(); return (inner.textStorage?.string ?? "") as NSString }
    private func fragment(_ e: NSTextElement) -> NSTextLayoutFragment? {
        guard var r = e.elementRange else { return nil }
        let at = index(r.location), reach = inner.reach
        // What the container has no more room for has no fragment, and a paragraph that it has a part of is cut there.
        if at >= reach, reach < words.length { return nil }
        if reach < index(r.endLocation) { r = range(NSRange(location: at, length: reach - at)) }
        if let one = fragments[at], index(one.rangeInElement.endLocation) <= reach { return one }
        let one = delegate?.textLayoutManager(self, textLayoutFragmentFor: r.location, in: e) ?? NSTextLayoutFragment(textElement: e, range: r)
        (one.textLayoutManager, one.kept) = (self, e)
        fragments[at] = one
        return one
    }

    /// Nothing until somebody asked for the lines.
    open var usageBoundsForTextContainer: CGRect { prepare(); return textContainer == nil || isOwn && !isAsked ? .zero : inner.usage }
    private var isAsked = false
    open func ensureLayout(for: NSTextRange) { prepare(); isAsked = true; inner.ensureLayout(forCharacterRange: NSRange()) }
    open func ensureLayout(for: CGRect) { prepare(); isAsked = true; inner.ensureLayout(forCharacterRange: NSRange()) }
    open func invalidateLayout(for: NSTextRange) { changed() }
    open func textLayoutFragment(for p: CGPoint) -> NSTextLayoutFragment? {
        prepare()
        guard let c = textContainer, p.y >= 0, words.length > 0, p.y < inner.usage.maxY else { return nil }
        isAsked = true
        return textLayoutFragment(for: place(inner.glyphIndex(for: p, in: c)))
    }
    open func textLayoutFragment(for l: any NSTextLocation) -> NSTextLayoutFragment? {
        var found: NSTextLayoutFragment?
        textContentManager?.enumerateTextElements(from: l, options: []) { e in if e.elementRange?.contains(l) == true { found = fragment(e) }; return false }
        return found
    }
    @discardableResult open func enumerateTextLayoutFragments(from: (any NSTextLocation)?, options: NSTextLayoutFragment.EnumerationOptions = [], using block: (NSTextLayoutFragment) -> Bool) -> (any NSTextLocation)? {
        prepare()
        if options.contains(.ensuresLayout) { isAsked = true }
        return textContentManager?.enumerateTextElements(from: from, options: options.contains(.reverse) ? .reverse : []) { e in fragment(e).map { $0.isLast = options.contains(.ensuresExtraLineFragment) || $0.isLast; return block($0) } ?? true }
    }

    // MARK: Looks that change no line
    private var looks: [(range: NSRange, a: [NSAttributedString.Key: Any])] = [] { didSet { inner.overlay = looks; seen() } }
    private func look(_ r: NSTextRange, _ change: (inout [NSAttributedString.Key: Any]) -> Void) {
        let r = units(r)
        var all: [(range: NSRange, a: [NSAttributedString.Key: Any])] = [], open = [r]
        for one in looks {
            let both = NSIntersectionRange(one.range, r)
            guard both.length > 0 else { all.append(one); continue }
            if one.range.location < both.location { all.append((NSRange(location: one.range.location, length: both.location - one.range.location), one.a)) }
            var a = one.a
            change(&a)
            all.append((both, a))
            if NSMaxRange(one.range) > NSMaxRange(both) { all.append((NSRange(location: NSMaxRange(both), length: NSMaxRange(one.range) - NSMaxRange(both)), one.a)) }
            open = open.flatMap { o -> [NSRange] in let x = NSIntersectionRange(o, both); return x.length == 0 ? [o] : [NSRange(location: o.location, length: x.location - o.location), NSRange(location: NSMaxRange(x), length: NSMaxRange(o) - NSMaxRange(x))] }
        }
        for o in open where o.length > 0 { var a: [NSAttributedString.Key: Any] = [:]; change(&a); all.append((o, a)) }
        looks = all.filter { !$0.a.isEmpty }.sorted { $0.range.location < $1.range.location }
    }
    open func setRenderingAttributes(_ a: [NSAttributedString.Key: Any], for r: NSTextRange) { look(r) { $0 = a } }
    open func addRenderingAttribute(_ k: NSAttributedString.Key, value: Any?, for r: NSTextRange) { look(r) { $0[k] = value } }
    open func removeRenderingAttribute(_ k: NSAttributedString.Key, for r: NSTextRange) { look(r) { $0[k] = nil } }
    open func invalidateRenderingAttributes(for r: NSTextRange) { look(r) { $0 = [:] } }
    open func enumerateRenderingAttributes(from: any NSTextLocation, reverse: Bool, using block: (NSTextLayoutManager, [NSAttributedString.Key: Any], NSTextRange) -> Bool) {
        let at = index(from)
        for one in reverse ? looks.reversed() : looks where reverse ? one.range.location < at : NSMaxRange(one.range) > at { if !block(self, one.a, range(one.range)) { return } }
    }
    open func renderingAttributes(forLink link: Any, at l: any NSTextLocation) -> [NSAttributedString.Key: Any] { let usual = Self.linkRenderingAttributes; return delegate.map { $0.textLayoutManager(self, renderingAttributesForLink: link, at: l, defaultAttributes: usual) ?? [:] } ?? usual }

    /// A piece for each line that the range is in, with how far its baseline is under its top.
    open func enumerateTextSegments(in r: NSTextRange, type: SegmentType, options: SegmentOptions = [], using block: (NSTextRange?, CGRect, CGFloat, NSTextContainer) -> Bool) {
        prepare()
        guard let c = textContainer else { return }
        let all = inner.segments(units(r), toTheEdge: type != .standard)
        for (i, one) in all.enumerated() where !options.contains(.middleFragmentsExcluded) || i == 0 || i == all.count - 1 {
            if !block(options.contains(.rangeNotRequired) ? nil : range(one.range), one.rect, one.base, c) { return }
        }
    }
    open func replaceContents(in r: NSTextRange, with elements: [NSTextElement]) { textContentManager?.replaceContents(in: r, with: elements) }
    open func replaceContents(in r: NSTextRange, with s: NSAttributedString) { textContentManager?.replaceContents(in: r, with: [NSTextParagraph(attributedString: s)]) }

    // MARK: What a selection asks
    open var documentRange: NSTextRange { textContentManager?.documentRange ?? NSTextRange(location: Mark(0)) }
    open func enumerateSubstrings(from l: any NSTextLocation, options: NSString.EnumerationOptions = [], using block: (String?, NSTextRange, NSTextRange?, UnsafeMutablePointer<ObjCBool>) -> Void) {
        let s = words, at = index(l), back = options.contains(.reverse)
        withoutActuallyEscaping(block) { block in
            s.enumerateSubstrings(in: back ? NSRange(location: 0, length: at) : NSRange(location: at, length: s.length - at), options: options) { one, r, around, stop in block(one, self.range(r), self.range(around), stop) }
        }
    }
    open func textRange(for g: NSTextSelection.Granularity, enclosing l: any NSTextLocation) -> NSTextRange? { range(bounds(g, index(l))) }
    func bounds(_ g: NSTextSelection.Granularity, _ i: Int) -> NSRange {
        let s = words
        if g == .line { prepare(); return inner.segments(NSRange(location: i, length: 0), toTheEdge: false).first?.line ?? NSRange(location: i, length: 0) }
        return TextBits.around(s, i, g == .word ? .word : g == .sentence ? .sentence : g == .paragraph ? .paragraph : .letter, forward: i < s.length) ?? NSRange(location: i, length: 0)
    }
    open func location(_ l: any NSTextLocation, offsetBy n: Int) -> (any NSTextLocation)? { textContentManager?.location(l, offsetBy: n) }
    open func offset(from a: any NSTextLocation, to b: any NSTextLocation) -> Int { textContentManager?.offset(from: a, to: b) ?? NSNotFound }
    open func baseWritingDirection(at l: any NSTextLocation) -> NSTextSelectionNavigation.WritingDirection { prepare(); return inner.isLeftward(paragraphAt: index(l)) ? .rightToLeft : .leftToRight }
    open func enumerateCaretOffsetsInLineFragment(at l: any NSTextLocation, using block: (CGFloat, any NSTextLocation, Bool, UnsafeMutablePointer<ObjCBool>) -> Void) {
        prepare()
        guard let line = inner.segments(NSRange(location: index(l), length: 0), toTheEdge: false).first?.line else { return }
        var stop = ObjCBool(false), at = line.location
        let s = words, last = NSMaxRange(line)
        while at < last, !stop.boolValue {
            let next = min(last, NSMaxRange(s.rangeOfComposedCharacterSequence(at: at)))
            block(inner.pen(at), place(at), true, &stop)
            if !stop.boolValue { block(next < last ? inner.pen(next) : inner.pen(at) + inner.width(at: at), place(at), false, &stop) }
            at = next
        }
    }
    open func lineFragmentRange(for p: CGPoint, inContainerAt: any NSTextLocation) -> NSTextRange? { prepare(); guard let c = textContainer, words.length > 0 else { return nil }; return inner.segments(NSRange(location: inner.glyphIndex(for: p, in: c), length: 0), toTheEdge: false).first.map { range($0.line) } }
}

// MARK: Fragments

@MainActor @preconcurrency open class NSTextLayoutFragment: NSObject, NSSecureCoding, NSTextViewportRenderingSurfaceKey {
    open nonisolated class var supportsSecureCoding: Bool { true }
    open nonisolated func encode(with c: NSCoder) { unready("a paragraph of a text layout into an archive") }
    @_foreign public nonisolated struct EnumerationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let reverse = Self(rawValue: 1), estimatesSize = Self(rawValue: 2), ensuresLayout = Self(rawValue: 4), ensuresExtraLineFragment = Self(rawValue: 8) }
    @_foreign public nonisolated enum State: UInt, Sendable { case none, estimatedUsageBounds, calculatedUsageBounds, layoutAvailable }
    open internal(set) weak var textLayoutManager: NSTextLayoutManager?
    open private(set) weak var textElement: NSTextElement?
    public let rangeInElement: NSTextRange
    open var layoutQueue: OperationQueue?
    var kept: NSTextElement?, isLast = false
    public init(textElement e: NSTextElement, range r: NSTextRange?) { (textElement, kept, rangeInElement) = (e, e, r ?? e.elementRange ?? NSTextRange(location: Mark(0))); super.init() }
    public required init?(coder: NSCoder) { unready("a text layout out of an archive") }

    open nonisolated override var description: String {
        nonisolated(unsafe) let own = self
        return MainActor.assumeIsolated { "\(type(of: own)): \(whereabouts(own)) range=\(own.rangeInElement) layoutState=\(own.state == .none ? "None" : "LaidOut") frame=\(NSCoder.string(for: own.layoutFragmentFrame))" }
    }
    private var units: NSRange { textLayoutManager?.units(rangeInElement) ?? NSRange(location: 0, length: 0) }
    private var rows: [NSLayoutManager.Row] { guard let m = textLayoutManager else { return [] }; _ = m.words; return m.inner.rows(units, extra: isLast) }
    open var state: State { textLayoutManager == nil ? .none : .layoutAvailable }
    open func invalidateLayout() { textLayoutManager?.changed() }
    /// The lines, in the room of the fragment.
    open var textLineFragments: [NSTextLineFragment] {
        guard let m = textLayoutManager else { return [] }
        let all = rows, from = units.location
        var words = (kept as? NSTextParagraph)?.attributedString ?? NSAttributedString()
        guard let corner = corner(all) else { return [] }
        // What stands before an item of a list is in the lines, between two tabs.
        if let mark = all.first?.mark, words.length > 0 { let m = NSMutableAttributedString(string: "\t\(mark)\t", attributes: words.attributes(at: 0, effectiveRange: nil)); m.append(words); words = m }
        return all.map { one in NSTextLineFragment(words, one, from: from, mark: all[0].mark, in: m.inner, at: CGRect(x: one.x - corner.x, y: one.rect.minY - corner.y, width: one.width, height: one.rect.height)) }
    }
    open func textLineFragment(forVerticalOffset y: CGFloat, requiresExactMatch exact: Bool) -> NSTextLineFragment? { let all = textLineFragments; return all.first { $0.typographicBounds.minY <= y && y < $0.typographicBounds.maxY } ?? (exact ? nil : y < 0 ? all.first : all.last) }
    open func textLineFragment(for l: any NSTextLocation, isUpstreamAffinity up: Bool) -> NSTextLineFragment? {
        guard let m = textLayoutManager else { return nil }
        let i = m.index(l) - units.location, all = textLineFragments
        return all.first { up ? $0.characterRange.location < i && i <= NSMaxRange($0.characterRange) : NSLocationInRange(i, $0.characterRange) } ?? all.first { i <= NSMaxRange($0.characterRange) }
    }
    private func corner(_ all: [NSLayoutManager.Row]) -> CGPoint? { all.first.map { CGPoint(x: all.dropFirst().reduce($0.x) { min($0, $1.x) }, y: $0.top) } }
    /// Where it is in the container.
    open var layoutFragmentFrame: CGRect {
        let all = rows
        guard let c = corner(all), let last = all.last else { return .zero }
        return CGRect(x: c.x, y: c.y, width: all.reduce(0) { max($0, $1.x + $1.width) } - c.x, height: min(last.bottom, textLayoutManager?.inner.floor ?? .infinity) - c.y)
    }
    /// The fragment, and around each line the room that the widest and the highest letters of its font may take.
    open var renderingSurfaceBounds: CGRect {
        let all = rows
        guard let c = corner(all) else { return .zero }
        var out = CGRect(origin: .zero, size: layoutFragmentFrame.size)
        for one in all where one.width > 0 {
            let f = one.font ?? .bare, base = one.rect.minY - c.y + one.base
            out = out.union(CGRect(x: one.x - c.x - 0.6 * f.pointSize, y: base - 0.96 * f.pointSize, width: one.width + 3.07 * f.pointSize, height: 1.23 * f.pointSize).integral)
        }
        return out
    }
    open var leadingPadding: CGFloat { 0 }
    open var trailingPadding: CGFloat { 0 }
    open var topMargin: CGFloat { 0 }
    open var bottomMargin: CGFloat { 0 }
    open func draw(at p: CGPoint, in ctx: CGContext) {
        guard let m = textLayoutManager, let corner = corner(rows) else { return }
        m.renderingAttributesValidator?(m, self)
        m.inner.draw(units, at: CGPoint(x: p.x - corner.x, y: p.y - corner.y), in: ctx)
    }
    /// Who shows its pictures with views, each asked for once.
    open var textAttachmentViewProviders: [NSTextAttachmentViewProvider] { providers.map { $0.1 } }
    private var found: [(Int, NSTextAttachmentViewProvider)]?
    private var providers: [(Int, NSTextAttachmentViewProvider)] {
        if let found { return found }
        guard let m = textLayoutManager, let s = m.inner.textStorage else { return [] }
        var all: [(Int, NSTextAttachmentViewProvider)] = []
        s.enumerateAttribute(.attachment, in: units) { v, r, _ in if let a = v as? NSTextAttachment, let p = a.maker(m.textViewportLayoutController.surface, m.place(r.location), m.textContainer) { all.append((r.location, p)) } }
        found = all
        return all
    }
    open func frameForTextAttachment(at l: any NSTextLocation) -> CGRect {
        guard let m = textLayoutManager, case let i = m.index(l), m.inner.textStorage?.attribute(.attachment, at: i, effectiveRange: nil) is NSTextAttachment, let b = m.inner.room(i), let row = rows.first(where: { $0.range.contains(i) }), let corner = corner(rows) else { return .zero }
        return CGRect(x: m.inner.pen(i) - corner.x + b.minX, y: row.rect.minY - corner.y + row.base - b.maxY, width: b.width, height: b.height)
    }
}
@MainActor @preconcurrency open class NSTextLineFragment: NSObject, NSSecureCoding {
    open nonisolated class var supportsSecureCoding: Bool { true }
    /// As a line that stands in no text
    open nonisolated func encode(with c: NSCoder) {
        nonisolated(unsafe) let (c, own) = (c, self)
        MainActor.assumeIsolated { c.encode(own.attributedString, forKey: "attributedString"); c.encode([own.characterRange.location, own.characterRange.length] as NSArray, forKey: "characterRange") }
    }
    public let attributedString: NSAttributedString, characterRange: NSRange, typographicBounds: CGRect, glyphOrigin: CGPoint
    open nonisolated override var description: String {
        nonisolated(unsafe) let own = self
        return MainActor.assumeIsolated { "<\(type(of: own)): \(whereabouts(own)) \"\((own.attributedString.string as NSString).substring(with: own.characterRange))\">" }
    }
    /// Who has the line, and where the fragment's text begins there.
    private let inner: NSLayoutManager, from: Int, row: NSLayoutManager.Row, own: (NSTextStorage, NSTextContainer)?, marks: Int
    init(_ s: NSAttributedString, _ r: NSLayoutManager.Row, from i: Int, mark: String? = nil, in m: NSLayoutManager, at b: CGRect, own o: (NSTextStorage, NSTextContainer)? = nil) {
        marks = mark.map { $0.utf16.count + 2 } ?? 0
        (attributedString, characterRange, typographicBounds, glyphOrigin) = (s, NSRange(location: r.mark == nil ? r.range.lowerBound - i + marks : 0, length: r.range.count + (r.mark == nil ? 0 : marks)), b, CGPoint(x: 0, y: r.base))
        (inner, from, row, own) = (m, i - marks, r, o)
        super.init()
    }
    /// A line that stands in no text: as much of these words as is asked for, however wide. It can be drawn, but it says of no letter where it is, as on an iPhone.
    public convenience init(attributedString s: NSAttributedString, range r: NSRange) {
        let text = NSTextStorage(attributedString: s.attributedSubstring(from: r)), m = NSLayoutManager(), c = NSTextContainer(size: .zero)
        (c.lineFragmentPadding, c.maximumNumberOfLines) = (0, 1)
        text.addLayoutManager(m)
        m.addTextContainer(c)
        var one = m.rows(NSRange(location: 0, length: r.length), extra: true).first ?? NSLayoutManager.Row()
        one.range = 0..<r.length
        self.init(s, one, from: -r.location, in: m, at: .zero, own: (text, c))
    }
    public convenience init(string: String, attributes a: [NSAttributedString.Key: Any] = [:], range r: NSRange) { self.init(attributedString: NSAttributedString(string: string, attributes: a), range: r) }
    public required convenience init?(coder c: NSCoder) {
        guard let s = c.decodeObject(of: NSAttributedString.self, forKey: "attributedString"), let r = c.decodeArrayOfObjects(ofClass: NSNumber.self, forKey: "characterRange"), r.count == 2 else { return nil }
        self.init(attributedString: s, range: NSRange(location: r[0].intValue, length: r[1].intValue))
    }
    open func draw(at p: CGPoint, in ctx: CGContext) { inner.draw(NSRange(row.range), at: CGPoint(x: p.x - row.x, y: p.y - row.rect.minY), in: ctx) }
    open func locationForCharacter(at i: Int) -> CGPoint { own != nil ? .zero : CGPoint(x: i >= NSMaxRange(characterRange) ? row.width : i < marks && row.mark != nil ? i == 0 ? 0 : inner.pen(from + marks) - row.x - (i == marks - 1 ? 0 : 25) : inner.pen(from + i) - row.x, y: row.base) }
    private func glyph(_ p: CGPoint) -> (Int, CGFloat) {
        var part: CGFloat = 0
        guard let c = inner.textContainers.first, !row.range.isEmpty else { return (characterRange.location, 0) }
        let i = inner.glyphIndex(for: CGPoint(x: p.x + row.x, y: row.rect.midY), in: c, fractionOfDistanceThroughGlyph: &part)
        return (min(max(i, row.range.lowerBound), row.range.upperBound - 1) - from, part)
    }
    open func characterIndex(for p: CGPoint) -> Int { glyph(p).0 }
    open func fractionOfDistanceThroughGlyph(for p: CGPoint) -> CGFloat { glyph(p).1 }
}

// MARK: What is seen of it

@MainActor @preconcurrency public protocol NSTextViewportLayoutControllerDelegate: NSObjectProtocol {
    func viewportBounds(for c: NSTextViewportLayoutController) -> CGRect
    func textViewportLayoutController(_ c: NSTextViewportLayoutController, configureRenderingSurfaceFor: NSTextLayoutFragment)
    func textViewportLayoutControllerWillLayout(_ c: NSTextViewportLayoutController)
    func textViewportLayoutControllerDidLayout(_ c: NSTextViewportLayoutController)
    func textViewportLayoutControllerReceivedSetNeedsLayout(_ c: NSTextViewportLayoutController)
    func textViewportLayoutController(_ c: NSTextViewportLayoutController, cacheRenderingSurface: any NSTextViewportRenderingSurface, for key: any NSTextViewportRenderingSurfaceKey)
    func textViewportLayoutController(_ c: NSTextViewportLayoutController, retrieveCachedRenderingSurfaceFor key: any NSTextViewportRenderingSurfaceKey) -> any NSTextViewportRenderingSurface
}
extension NSTextViewportLayoutControllerDelegate {
    public func textViewportLayoutControllerWillLayout(_ c: NSTextViewportLayoutController) {}
    public func textViewportLayoutControllerDidLayout(_ c: NSTextViewportLayoutController) {}
    public func textViewportLayoutControllerReceivedSetNeedsLayout(_ c: NSTextViewportLayoutController) {}
    public func textViewportLayoutController(_ c: NSTextViewportLayoutController, cacheRenderingSurface: any NSTextViewportRenderingSurface, for key: any NSTextViewportRenderingSurfaceKey) {}
    public func textViewportLayoutController(_ c: NSTextViewportLayoutController, retrieveCachedRenderingSurfaceFor key: any NSTextViewportRenderingSurfaceKey) -> any NSTextViewportRenderingSurface { NothingShown() }
}
/// The view or layer that shows a fragment, and what it is kept under.
public protocol NSTextViewportRenderingSurface: NSObjectProtocol {}
public protocol NSTextViewportRenderingSurfaceKey: NSObjectProtocol {}
extension NSString: NSTextViewportRenderingSurfaceKey {}
private final class NothingShown: NSObject, NSTextViewportRenderingSurface {}
@MainActor @preconcurrency open class NSTextViewportLayoutController: NSObject {
    public init(textLayoutManager m: NSTextLayoutManager) { textLayoutManager = m; super.init() }
    open weak var delegate: (any NSTextViewportLayoutControllerDelegate)?
    open private(set) weak var textLayoutManager: NSTextLayoutManager?
    open private(set) var viewportBounds = CGRect.zero, viewportRange: NSTextRange?
    /// The view that views in the text are in, if somebody has one.
    weak var surface: UIView?
    open func layoutViewport() {
        guard let delegate, let m = textLayoutManager else { return }
        delegate.textViewportLayoutControllerWillLayout(self)
        viewportBounds = delegate.viewportBounds(for: self)
        viewportRange = nil
        let start = m.textLayoutFragment(for: CGPoint(x: 0, y: max(0, viewportBounds.minY)))?.rangeInElement.location
        if start != nil || viewportBounds.minY <= 0 {
            m.enumerateTextLayoutFragments(from: start, options: [.ensuresLayout, .ensuresExtraLineFragment]) { f in
                guard f.layoutFragmentFrame.minY < viewportBounds.maxY else { return false }
                viewportRange = viewportRange?.union(f.rangeInElement) ?? f.rangeInElement
                delegate.textViewportLayoutController(self, configureRenderingSurfaceFor: f)
                return true
            }
        }
        isLaid = true
        delegate.textViewportLayoutControllerDidLayout(self)
    }
    var isLaid = false
    @discardableResult open func relocateViewport(to l: any NSTextLocation) -> CGFloat { guard let f = textLayoutManager?.textLayoutFragment(for: l) else { return 0 }; viewportBounds.origin.y = f.layoutFragmentFrame.minY; return viewportBounds.minY }
    open func adjustViewport(byVerticalOffset y: CGFloat) { viewportBounds.origin.y += y }
}

/// Shows an attachment with a view. An app's own says which in `loadView`.
@MainActor @preconcurrency open class NSTextAttachmentViewProvider: NSObject {
    open private(set) weak var textAttachment: NSTextAttachment?, textLayoutManager: NSTextLayoutManager?
    public let location: any NSTextLocation
    open var tracksTextAttachmentViewBounds = false
    private weak var over: UIView?
    private var own: UIView?
    public init(textAttachment a: NSTextAttachment, parentView: UIView?, textLayoutManager m: NSTextLayoutManager?, location l: any NSTextLocation) { (textAttachment, over, textLayoutManager, location) = (a, parentView, m, l); super.init() }
    open var view: UIView? { get { if own == nil { loadView() }; return own } set { own = newValue } }
    open func loadView() { if own == nil { own = UIView() } }
    open func attachmentBounds(for: [NSAttributedString.Key: Any], location: any NSTextLocation, textContainer: NSTextContainer?, proposedLineFragment r: CGRect, position p: CGPoint) -> CGRect {
        if tracksTextAttachmentViewBounds, let view { let s = view.bounds.size; return CGRect(origin: textAttachment?.bounds.origin ?? .zero, size: s == .zero ? view.systemLayoutSizeFitting(r.size) : s) }
        return textAttachment?.attachmentBounds(for: textContainer, proposedLineFragment: r, glyphPosition: p, characterIndex: 0) ?? .zero
    }
}

// MARK: Selections

open nonisolated class NSTextSelection: NSObject, NSSecureCoding {
    open class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { unready("a selection into an archive") }
    @_foreign public enum Granularity: Int, Sendable { case character, word, paragraph, line, sentence }
    @_foreign public enum Affinity: Int, Sendable { case upstream, downstream }
    public let textRanges: [NSTextRange], granularity: Granularity, affinity: Affinity
    open internal(set) var isTransient = false
    open override var description: String {
        let by = switch granularity { case .character: "character"; case .word: "word"; case .paragraph: "paragraph"; case .line: "line"; default: "sentence" }
        return "NSTextSelection:<\(whereabouts(self))> granularity=\(by), affinity=\(affinity == .upstream ? "upstream" : "downstream"), textRanges=\(textRanges as NSArray)"
    }
    open var anchorPositionOffset: CGFloat = 0, isLogical = false, secondarySelectionLocation: (any NSTextLocation)?, typingAttributes: [NSAttributedString.Key: Any] = [:]
    public init(_ all: [NSTextRange], affinity a: Affinity, granularity g: Granularity) { (textRanges, affinity, granularity) = (all, a, g); super.init() }
    public convenience init(ranges: [NSTextRange], affinity: Affinity, granularity: Granularity) { self.init(ranges, affinity: affinity, granularity: granularity) }
    public convenience init(location: any NSTextLocation, affinity: Affinity) { self.init(location, affinity: affinity) }
    public convenience init(range: NSTextRange, affinity: Affinity, granularity: Granularity) { self.init([range], affinity: affinity, granularity: granularity) }
    public convenience init(_ l: any NSTextLocation, affinity: Affinity) { self.init([NSTextRange(location: l)], affinity: affinity, granularity: .character) }
    public required init?(coder: NSCoder) { unready("a selection out of an archive") }
    open func textSelection(_ all: [NSTextRange]) -> NSTextSelection { let s = NSTextSelection(all, affinity: affinity, granularity: granularity); (s.isLogical, s.typingAttributes) = (isLogical, typingAttributes); return s }
}
@MainActor @preconcurrency public protocol NSTextSelectionDataSource: NSObjectProtocol {
    var documentRange: NSTextRange { get }
    func enumerateSubstrings(from: any NSTextLocation, options: NSString.EnumerationOptions = [], using: (String?, NSTextRange, NSTextRange?, UnsafeMutablePointer<ObjCBool>) -> Void)
    func textRange(for: NSTextSelection.Granularity, enclosing: any NSTextLocation) -> NSTextRange?
    func location(_ l: any NSTextLocation, offsetBy: Int) -> (any NSTextLocation)?
    func offset(from: any NSTextLocation, to: any NSTextLocation) -> Int
    func baseWritingDirection(at: any NSTextLocation) -> NSTextSelectionNavigation.WritingDirection
    func enumerateCaretOffsetsInLineFragment(at: any NSTextLocation, using: (CGFloat, any NSTextLocation, Bool, UnsafeMutablePointer<ObjCBool>) -> Void)
    func lineFragmentRange(for: CGPoint, inContainerAt: any NSTextLocation) -> NSTextRange?
    func enumerateContainerBoundaries(from: any NSTextLocation, reverse: Bool, using: (any NSTextLocation, UnsafeMutablePointer<ObjCBool>) -> Void)
    func textLayoutOrientation(at: any NSTextLocation) -> NSTextSelectionNavigation.LayoutOrientation
    func convertInteractionPoint(_ p: CGPoint, toContainerAt: any NSTextLocation) -> CGPoint
}
extension NSTextSelectionDataSource {
    /// A source that says nothing of containers has one, which is its whole text.
    public func enumerateContainerBoundaries(from: any NSTextLocation, reverse: Bool, using block: (any NSTextLocation, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); block(reverse ? documentRange.location : documentRange.endLocation, &stop) }
    public func textLayoutOrientation(at: any NSTextLocation) -> NSTextSelectionNavigation.LayoutOrientation { .horizontal }
    public func convertInteractionPoint(_ p: CGPoint, toContainerAt: any NSTextLocation) -> CGPoint { p }
}
/// Where a selection goes by a key or a finger. It is worked out by a text layout manager; for another source of text it says what is missing.
@MainActor @preconcurrency open class NSTextSelectionNavigation: NSObject {
    @_foreign public nonisolated enum Direction: Int, Sendable { case forward, backward, right, left, up, down }
    @_foreign public nonisolated enum Destination: Int, Sendable { case character, word, line, sentence, paragraph, container, document }
    @_foreign public nonisolated struct Modifier: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let extend = Self(rawValue: 1), visual = Self(rawValue: 2), multiple = Self(rawValue: 4) }
    @_foreign public nonisolated enum WritingDirection: Int, Sendable { case leftToRight, rightToLeft }
    @_foreign public nonisolated enum LayoutOrientation: Int, Sendable { case horizontal, vertical }
    open private(set) weak var textSelectionDataSource: (any NSTextSelectionDataSource)?
    open var allowsNonContiguousRanges = false { didSet { if allowsNonContiguousRanges { unready("several pieces of a text chosen at once") as Void } } }
    open var rotatesCoordinateSystemForLayoutOrientation = false { didSet { if rotatesCoordinateSystemForLayoutOrientation { unready("choosing in a text that runs downwards") as Void } } }
    public init(dataSource: any NSTextSelectionDataSource) { textSelectionDataSource = dataSource; super.init() }
    open func flushLayoutCache() {}
    private var source: NSTextLayoutManager { guard let m = textSelectionDataSource as? NSTextLayoutManager else { unready("a selection in a text that no NSTextLayoutManager lays out") }; return m }

    open func destinationSelection(for s: NSTextSelection, direction d: Direction, destination to: Destination, extending: Bool, confined: Bool) -> NSTextSelection? {
        let m = source, words = m.words
        guard let first = s.textRanges.first, let last = s.textRanges.last else { return nil }
        let a = m.index(first.location), b = m.index(last.endLocation), turned = m.inner.isLeftward(paragraphAt: a)
        let onward = d == .forward || d == .down || d == (turned ? .left : .right)
        // The end that moves, and the one that stays when it is extended.
        let moves = onward ? b : a, stays = onward ? a : b
        var x: CGFloat = 0, at = moves
        switch to {
        case .character where d == .up || d == .down, .line where d == .up || d == .down:
            x = s.anchorPositionOffset != 0 ? s.anchorPositionOffset : m.inner.pen(moves)
            at = m.inner.beside(moves, d == .down ? 1 : -1, x)
        case .character: at = a != b && !extending ? moves : TextBits.onward(words, moves, .letter, forward: onward)
        case .word: at = TextBits.onward(words, moves, .word, forward: onward)
        case .sentence: at = TextBits.onward(words, moves, .sentence, forward: onward)
        case .paragraph: at = TextBits.onward(words, moves, .paragraph, forward: onward); if onward { at -= TextBits.ending(words, NSRange(location: moves, length: at - moves)) }
        // From the start of a line it is that of the one before.
        case .line: let r = m.bounds(.line, moves); at = onward ? NSMaxRange(r) - TextBits.ending(words, r) : r.location == moves && moves > 0 ? m.bounds(.line, moves - 1).location : r.location
        case .container, .document: at = onward ? words.length : 0
        }
        let r = extending ? NSRange(location: min(at, stays), length: abs(at - stays)) : NSRange(location: at, length: 0)
        let out = NSTextSelection(range: m.range(r), affinity: to == .line && onward ? .upstream : .downstream, granularity: .character)
        out.anchorPositionOffset = x
        return out
    }
    open func textSelections(interactingAt p: CGPoint, inContainerAt: any NSTextLocation, anchors: [NSTextSelection], modifiers: Modifier, selecting: Bool, bounds: CGRect) -> [NSTextSelection] {
        let m = source
        guard m.textContainer != nil else { return [] }
        let words = m.words
        // Past the end of a line it is there and not at the start of the next, though that is the same place.
        let past = m.inner.end(before: p), i = past ?? m.inner.place(p), ends = past != nil || i == words.length && i > 0
        guard let anchor = anchors.first?.textRanges.first, selecting || modifiers.contains(.extend) else { return [NSTextSelection(m.place(i), affinity: ends ? .upstream : .downstream)] }
        let a = m.units(anchor), g = anchors[0].granularity, now = g == .character ? NSRange(location: i, length: 0) : m.bounds(g, i), from = min(a.location, now.location), end = max(NSMaxRange(a), NSMaxRange(now))
        return [NSTextSelection(range: m.range(NSRange(location: a.length == 0 ? min(a.location, now.location) : from, length: end - from)), affinity: .downstream, granularity: g)]
    }
    open func textSelection(for g: NSTextSelection.Granularity, enclosing s: NSTextSelection) -> NSTextSelection {
        let m = source
        return NSTextSelection(s.textRanges.map { r in
            let own = m.units(r), a = m.bounds(g, own.location), b = own.length > 0 ? m.bounds(g, NSMaxRange(own) - 1) : a
            return m.range(NSUnionRange(a, b))
        }, affinity: s.affinity, granularity: g)
    }
    open func textSelection(for g: NSTextSelection.Granularity, enclosing p: CGPoint, inContainerAt: any NSTextLocation) -> NSTextSelection? {
        let m = source
        guard let c = m.textContainer, m.words.length > 0 else { return nil }
        return NSTextSelection(range: m.range(m.bounds(g, m.inner.glyphIndex(for: p, in: c))), affinity: .downstream, granularity: g)
    }
    open func resolvedInsertionLocation(for s: NSTextSelection, writingDirection: WritingDirection) -> (any NSTextLocation)? { s.secondarySelectionLocation ?? s.textRanges.first.flatMap { $0.isEmpty ? $0.location : nil } }
    open func deletionRanges(for s: NSTextSelection, direction d: Direction, destination to: Destination, allowsDecomposition: Bool) -> [NSTextRange] {
        if s.textRanges.contains(where: { !$0.isEmpty }) { return s.textRanges }
        let m = source
        // A mark over a letter goes alone, if it may.
        if allowsDecomposition, to == .character, d == .backward, let l = s.textRanges.first?.location, case let i = m.index(l), i > 0 {
            let c = m.words.character(at: i - 1)
            if c & 0xFC00 != 0xDC00 { return [m.range(NSRange(location: i - 1, length: 1))] }
        }
        return s.textRanges.compactMap { r in destinationSelection(for: NSTextSelection(r.location, affinity: .downstream), direction: d, destination: to, extending: true, confined: false)?.textRanges.first }
    }
}
extension NSTextContentStorage { func units(_ r: NSTextRange) -> NSRange { let a = (r.location as? Mark)?.at ?? 0; return NSRange(location: a, length: ((r.endLocation as? Mark)?.at ?? a) - a) } }

// MARK: Letters, words and the rest

/// The letter, word, sentence or paragraph around a place in a text, and where the next of them ends.
enum TextBits {
    enum Kind { case letter, word, sentence, paragraph }
    /// Of what is around a place that is between two, it is the one after it, or before it if it goes backward. There is no word between words.
    static func around(_ s: NSString, _ i: Int, _ k: Kind, forward: Bool) -> NSRange? {
        let at = forward ? i : i - 1
        guard at >= 0, at < s.length else { return nil }
        switch k {
        case .letter: return s.rangeOfComposedCharacterSequence(at: at)
        case .paragraph: return s.paragraphRange(for: NSRange(location: at, length: 0))
        default: return all(s, s.paragraphRange(for: NSRange(location: at, length: 0)), k).first { NSLocationInRange(at, $0) }
        }
    }
    static func all(_ s: NSString, _ r: NSRange, _ k: Kind) -> [NSRange] {
        var out: [NSRange] = []
        s.enumerateSubstrings(in: r, options: [k == .word ? .byWords : .bySentences, .substringNotRequired]) { _, one, around, _ in out.append(k == .word ? one : around) }
        return out
    }
    /// A word is left at its end, or at its start if it goes backward.
    static func onward(_ s: NSString, _ i: Int, _ k: Kind, forward: Bool) -> Int {
        var at = i
        while forward ? at < s.length : at > 0 {
            if k == .letter || k == .paragraph { return around(s, at, k, forward: forward).map { forward ? NSMaxRange($0) : $0.location } ?? at }
            let r = s.paragraphRange(for: NSRange(location: forward ? at : at - 1, length: 0)), some = all(s, r, k)
            if let one = forward ? some.first(where: { NSMaxRange($0) > at }) : some.last(where: { $0.location < at }) { return forward ? NSMaxRange(one) : one.location }
            at = forward ? NSMaxRange(r) : r.location
        }
        return at
    }
    /// How long the line break is that a range ends in.
    static func ending(_ s: NSString, _ r: NSRange) -> Int { guard r.length > 0 else { return 0 }; let c = s.character(at: NSMaxRange(r) - 1); return c == 10 && r.length > 1 && s.character(at: NSMaxRange(r) - 2) == 13 ? 2 : c == 10 || c == 13 || c == 0x2029 || c == 0x2028 ? 1 : 0 }
}
