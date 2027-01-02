import CoreGraphics
@_spi(Modules) import QuartzCore

// Finding words: who is searched says where they are and marks them, a session goes from one to the next, and a bar over the
// keyboard asks for them.
// A guess from Apple's documentation until it is measured: how the bar and the marks look, which options a search has that says
// none, where it begins, what is chosen once the bar is away, and what a changed text does to what was found.

@_foreign public nonisolated enum UITextSearchFoundTextStyle: Int, Sendable { case normal, found, highlighted }
@MainActor @preconcurrency public final class UITextSearchOptions: NSObject {
    @_foreign public nonisolated enum WordMatchMethod: Int, Sendable { case contains, startsWith, fullWord }
    public let wordMatchMethod: WordMatchMethod, stringCompareOptions: NSString.CompareOptions
    /// What is meant where none are said: letters are as good large, small or without their marks.
    static var usual: UITextSearchOptions { UITextSearchOptions(.contains) }
    public override convenience init() { self.init(.contains, []) }
    init(_ m: WordMatchMethod, _ o: NSString.CompareOptions = [.caseInsensitive, .diacriticInsensitive]) { (wordMatchMethod, stringCompareOptions) = (m, o); super.init() }
}
/// Gathers what is found, at once or by and by.
@MainActor @preconcurrency public final class UITextSearchAggregator<DocumentIdentifier: Hashable>: NSObject {
    private(set) var all: [(range: UITextRange, document: DocumentIdentifier?)] = []
    private let changed: () -> Void, done: () -> Void
    init(changed: @escaping () -> Void, done: @escaping () -> Void) { (self.changed, self.done) = (changed, done); super.init() }
    public var allFoundRanges: NSOrderedSet { NSOrderedSet(array: all.map(\.range)) }
    public func foundRange(_ r: UITextRange, searchString: String, document: DocumentIdentifier?) { all.append((r, document)) }
    public func finishedSearching() { done() }
    public func invalidateFoundRange(_ r: UITextRange, document: DocumentIdentifier?) { all.removeAll { $0.range == r && $0.document == document }; changed() }
    public func invalidate() { all = []; changed() }
    fileprivate func lose(_ i: Int) { all.remove(at: i) }
}
/// What can be searched.
@MainActor @preconcurrency public protocol UITextSearching<DocumentIdentifier>: NSObjectProtocol {
    associatedtype DocumentIdentifier: Hashable = AnyHashable?
    var supportsTextReplacement: Bool { get }
    var selectedTextRange: UITextRange? { get }
    var selectedTextSearchDocument: DocumentIdentifier? { get }
    func compare(_ foundRange: UITextRange, toRange: UITextRange, document: DocumentIdentifier?) -> ComparisonResult
    func compare(document: DocumentIdentifier, toDocument: DocumentIdentifier) -> ComparisonResult
    func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator: UITextSearchAggregator<DocumentIdentifier>)
    func decorate(foundTextRange: UITextRange, document: DocumentIdentifier?, usingStyle: UITextSearchFoundTextStyle)
    func clearAllDecoratedFoundText()
    func willHighlight(foundTextRange: UITextRange, document: DocumentIdentifier?)
    func scrollRangeToVisible(_ range: UITextRange, inDocument: DocumentIdentifier?)
    func shouldReplace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText: String) -> Bool
    func replace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText: String)
    func replaceAll(queryString: String, options: UITextSearchOptions, withText: String)
}
extension UITextSearching {
    public var supportsTextReplacement: Bool { false }
    public var selectedTextSearchDocument: DocumentIdentifier? { nil }
    public func compare(document: DocumentIdentifier, toDocument: DocumentIdentifier) -> ComparisonResult { .orderedSame }
    public func willHighlight(foundTextRange: UITextRange, document: DocumentIdentifier?) {}
    public func scrollRangeToVisible(_ range: UITextRange, inDocument: DocumentIdentifier?) {}
    public func shouldReplace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText: String) -> Bool { true }
    public func replace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText: String) {}
    public func replaceAll(queryString: String, options: UITextSearchOptions, withText: String) {}
}

/// An app that searches something else than text makes its own.
@MainActor @preconcurrency open class UIFindSession: NSObject {
    @_foreign public nonisolated enum SearchResultDisplayStyle: Int, Sendable { case currentAndTotal, total, none }
    @MainActor public override init() { super.init() }
    open var resultCount: Int { 0 }
    /// None is `NSNotFound`.
    open var highlightedResultIndex: Int { NSNotFound }
    open var searchResultDisplayStyle = SearchResultDisplayStyle.currentAndTotal { didSet { told?() } }
    open var supportsReplacement: Bool { false }
    open var allowsReplacementForCurrentlyHighlightedResult: Bool { supportsReplacement }
    open func performSearch(query: String, options: UITextSearchOptions?) {}
    open func performSingleReplacement(query: String, replacementString: String, options: UITextSearchOptions?) {}
    open func replaceAll(searchQuery: String, replacementString: String, options: UITextSearchOptions?) {}
    open func highlightNextResult(in direction: UITextStorageDirection) {}
    open func invalidateFoundResults() {}
    /// The bar, which says how many there are.
    final var told: (() -> Void)?
}
/// Goes from one place to the next in something that can say where they are. What it asks for, and in which order, is what Apple's asks.
@MainActor @preconcurrency open class UITextSearchingFindSession: UIFindSession {
    /// What it does with who is searched, whatever that one names its documents by.
    private struct Hands {
        let search: (String, UITextSearchOptions) -> Void, count: () -> Int, mark: (Int, UITextSearchFoundTextStyle) -> Void, will: (Int) -> Void, show: (Int) -> Void, clear: () -> Void
        /// The place of the first that isn't before what is chosen; where there is none a text view goes back to its first one, and everybody else to the last.
        let first: () -> Int?
        /// The one that was gone to last is kept, also when it is no longer one of those that were found.
        let keep: (Int?) -> Void, has: () -> Bool, may: () -> Bool, swap: (String) -> Void, lose: (Int) -> Void, swapAll: (String, UITextSearchOptions, String) -> Void, swaps: () -> Bool, forget: () -> Void
    }
    public private(set) weak var searchableObject: (any UITextSearching)?
    private var hands: Hands!, at: Int?, next: Int?, waits = false, options = UITextSearchOptions.usual
    public init(searchableObject o: any UITextSearching) { super.init(); searchableObject = o; hands = Self.hands(o) { [weak self] in self?.found($0) } }
    private final class Held<D: Hashable> { var own: UITextSearchAggregator<D>?, now: (range: UITextRange, document: D?)? }
    private static func hands<S: UITextSearching>(_ o: S, _ found: @escaping (Bool) -> Void) -> Hands {
        let held = Held<S.DocumentIdentifier>()
        func one(_ i: Int) -> (range: UITextRange, document: S.DocumentIdentifier?)? { held.own.flatMap { $0.all.indices.contains(i) ? $0.all[i] : nil } }
        return Hands(
            search: { [weak o] q, how in
                // What an older search still finds is for nobody.
                var mine: UITextSearchAggregator<S.DocumentIdentifier>?
                let a = UITextSearchAggregator<S.DocumentIdentifier>(changed: { if held.own === mine { found(false) } }, done: { if held.own === mine { found(true) } })
                (mine, held.own, held.now) = (a, a, nil)
                o?.performTextSearch(queryString: q, options: how, resultAggregator: a)
            },
            count: { held.own?.all.count ?? 0 },
            mark: { [weak o] i, s in if let r = one(i) { o?.decorate(foundTextRange: r.range, document: r.document, usingStyle: s) } },
            will: { [weak o] i in if let r = one(i) { o?.willHighlight(foundTextRange: r.range, document: r.document) } },
            show: { [weak o] i in if let r = one(i) { o?.scrollRangeToVisible(r.range, inDocument: r.document) } },
            clear: { [weak o] in o?.clearAllDecoratedFoundText() },
            first: { [weak o] in
                guard let o, let now = o.selectedTextRange, let all = held.own?.all else { return nil }
                return all.firstIndex { o.compare($0.range, toRange: now, document: $0.document) != .orderedAscending } ?? (o is UITextView ? 0 : all.count - 1)
            },
            keep: { held.now = $0.flatMap(one) },
            has: { held.now != nil },
            may: { [weak o] in held.now.map { o?.shouldReplace(foundTextRange: $0.range, document: $0.document, withText: "") ?? false } ?? false },
            swap: { [weak o] s in if let r = held.now { o?.replace(foundTextRange: r.range, document: r.document, withText: s) } },
            lose: { [weak o] i in if let r = one(i) { held.own?.lose(i); o?.decorate(foundTextRange: r.range, document: r.document, usingStyle: .normal) } },
            swapAll: { [weak o] q, how, s in o?.replaceAll(queryString: q, options: how, withText: s) },
            swaps: { [weak o] in o?.supportsTextReplacement ?? false },
            forget: { (held.own, held.now) = (nil, nil) })
    }
    open override var resultCount: Int { hands.count() }
    open override var highlightedResultIndex: Int { at ?? NSNotFound }
    /// It always says both, whatever it is told.
    open override var searchResultDisplayStyle: SearchResultDisplayStyle { get { .currentAndTotal } set {} }
    open override var supportsReplacement: Bool { hands.swaps() }
    open override var allowsReplacementForCurrentlyHighlightedResult: Bool { supportsReplacement && hands.may() }
    open override func performSearch(query q: String, options o: UITextSearchOptions?) {
        guard !q.isEmpty else { return invalidateFoundResults() }
        // Who is searched may need a while, and until then it is at none.
        (options, at, next) = (o ?? .usual, nil, nil)
        hands.clear()
        hands.search(q, options)
    }
    private func found(_ isNew: Bool) {
        if !isNew { hands.clear(); (at, next) = (nil, nil); hands.keep(nil) }
        for i in 0..<resultCount { hands.mark(i, .found) }
        if waits, resultCount > 0 { highlightNextResult(in: .forward) } else { told?() }
    }
    open override func highlightNextResult(in d: UITextStorageDirection) {
        let n = resultCount
        // Asked for before there is any, it is the first that will be found.
        waits = n == 0
        if waits { return }
        let to: Int
        if let at { to = (at + (d == .forward ? 1 : n - 1)) % n }
        // Beside one that was replaced stands the one that came after it.
        else if let next { to = d == .forward ? next % n : (next + n - 1) % n }
        // The first that isn't before what is chosen, whichever way it is to go.
        else { to = hands.first() ?? 0 }
        hands.will(to)
        if let at, at != to { hands.mark(at, .found) }
        (at, next) = (to, nil)
        hands.keep(to)
        hands.mark(to, .highlighted)
        hands.show(to)
        told?()
    }
    open override func performSingleReplacement(query q: String, replacementString s: String, options o: UITextSearchOptions?) {
        if resultCount == 0 { performSearch(query: q, options: o) }
        // The one that was gone to last is it again, also when it was replaced before.
        if !hands.has() { highlightNextResult(in: .forward) }
        guard hands.has() else { return }
        hands.swap(s)
        // The others stay where they are unless the text got longer or shorter, and what is still such a word stays one.
        guard s.utf16.count == q.utf16.count else { _ = searchableObject?.selectedTextRange; return performSearch(query: q, options: o) }
        if s.compare(q, options: options.stringCompareOptions) == .orderedSame { told?(); return }
        guard let i = at else { told?(); return }
        hands.lose(i)
        (at, next) = (nil, i)
        told?()
    }
    open override func replaceAll(searchQuery q: String, replacementString s: String, options o: UITextSearchOptions?) {
        guard supportsReplacement else { return }
        hands.swapAll(q, o ?? UITextSearchOptions(), s)
        performSearch(query: s, options: o)
    }
    open override func invalidateFoundResults() { hands.forget(); hands.clear(); (at, next) = (nil, nil); told?() }
}

// MARK: The bar

@MainActor @preconcurrency public protocol UIFindInteractionDelegate: NSObjectProtocol {
    func findInteraction(_ interaction: UIFindInteraction, sessionFor view: UIView) -> UIFindSession?
    func findInteraction(_ interaction: UIFindInteraction, didBegin session: UIFindSession)
    func findInteraction(_ interaction: UIFindInteraction, didEnd session: UIFindSession)
}
extension UIFindInteractionDelegate {
    public func findInteraction(_ interaction: UIFindInteraction, didBegin session: UIFindSession) {}
    public func findInteraction(_ interaction: UIFindInteraction, didEnd session: UIFindSession) {}
}
@MainActor @preconcurrency public final class UIFindInteraction: NSObject, UIInteraction {
    public private(set) weak var view: UIView?
    public func willMove(to v: UIView?) { if v == nil { dismissFindNavigator() } }
    public func didMove(to v: UIView?) { view = v }
    public private(set) weak var delegate: (any UIFindInteractionDelegate)?
    public init(sessionDelegate: any UIFindInteractionDelegate) { super.init(); delegate = sessionDelegate }
    public private(set) var activeFindSession: UIFindSession?
    private var bar: FindBar?
    public var isFindNavigatorVisible: Bool { bar != nil }
    public var searchText: String? { didSet { if let bar, bar.field.text != searchText { bar.field.text = searchText } } }
    public var replacementText: String? { didSet { if let bar, bar.other.text != replacementText { bar.other.text = replacementText } } }
    public var optionsMenuProvider: (([UIMenuElement]) -> UIMenu?)? { didSet { if optionsMenuProvider != nil { unready("an app's own menu in the bar that finds words") as Void } } }
    /// Heard when the bar comes and goes, by whoever it is.
    @_spi(Modules) public var turned: ((Bool) -> Void)?
    private func begin() -> UIFindSession? {
        if let s = activeFindSession { return s }
        guard let view, let s = delegate?.findInteraction(self, sessionFor: view) else { return nil }
        activeFindSession = s
        delegate?.findInteraction(self, didBegin: s)
        return s
    }
    public func presentFindNavigator(showingReplace: Bool) {
        guard let s = begin(), view?.window != nil else { return }
        let new = bar == nil, b = bar ?? FindBar(self)
        bar = b
        b.swaps = showingReplace && s.supportsReplacement
        s.told = { [weak b] in b?.tell() }
        Keyboard.lends(b)
        b.field.becomeFirstResponder()
        b.field.selectAll(nil)
        if new { search(s); turned?(true) }
    }
    public func dismissFindNavigator() {
        guard let b = bar else { return }
        bar = nil
        b.endEditing(true)
        if let s = activeFindSession { s.told = nil; s.invalidateFoundResults(); activeFindSession = nil; delegate?.findInteraction(self, didEnd: s) }
        turned?(false)
    }
    public func findNext() { step(.forward) }
    public func findPrevious() { step(.backward) }
    private func step(_ d: UITextStorageDirection) {
        let new = activeFindSession == nil
        guard let s = begin() else { return }
        if new { search(s) } else { s.highlightNextResult(in: d) }
    }
    public func updateResultCount() { bar?.tell() }
    /// Somebody wrote in the bar.
    fileprivate func asks(_ q: String) { searchText = q; if let s = activeFindSession { if q.isEmpty { s.invalidateFoundResults() } else { search(s) } } }
    /// The bar is at one of them at once.
    private func search(_ s: UIFindSession) {
        guard let q = searchText, !q.isEmpty else { return }
        s.performSearch(query: q, options: nil)
        if s is UITextSearchingFindSession { s.highlightNextResult(in: .forward) }
    }
}
/// What stands over the keys: the field, how many there are, one back, one on, and away.
private final class FindBar: UIView, UITextFieldDelegate {
    let field = UISearchTextField(frame: .zero), other = UITextField(frame: .zero)
    private let count = UILabel(), back = UIButton(configuration: .glass()), on = UIButton(configuration: .glass()), away = UIButton(configuration: .glass()), one = UIButton(configuration: .glass()), all = UIButton(configuration: .glass())
    private weak var of: UIFindInteraction?
    var swaps = false { didSet { other.isHidden = !swaps; one.isHidden = !swaps; all.isHidden = !swaps; if swaps != oldValue { frame.size.height = high; setNeedsLayout(); reloadInputViews(); Keyboard.update(again: true) } } }
    private var high: CGFloat { swaps ? 112 : 60 }
    override var inputAccessoryView: UIView? { self }
    init(_ i: UIFindInteraction) {
        of = i
        super.init(frame: CGRect(x: 0, y: 0, width: 0, height: 60))
        (field.bed, field.placeholder, field.text, field.delegate, field.returnKeyType) = (.glass, "Find", i.searchText, self, .search)
        (other.borderStyle, other.placeholder, other.text, other.delegate) = (.roundedRect, "Replace", i.replacementText, self)
        (count.font, count.textColor) = (.systemFont(ofSize: 15), .secondaryLabel)
        field.rightView = count
        (field.rightViewMode, field.clearButtonMode) = (.always, .never)
        field.addAction(UIAction { [weak self] _ in if let self { of?.asks(field.text ?? "") } }, for: .editingChanged)
        other.addAction(UIAction { [weak self] _ in if let self { of?.replacementText = other.text } }, for: .editingChanged)
        for (b, picture, name, f) in [(back, "chevron.up", "Previous", { $0.findPrevious() }), (on, "chevron.down", "Next", { $0.findNext() }), (away, "checkmark", "Done", { $0.dismissFindNavigator() })] as [(UIButton, String, String, (UIFindInteraction) -> Void)] {
            b.configuration?.image = UIImage(systemName: picture)
            b.accessibilityLabel = name
            b.addAction(UIAction { [weak self] _ in if let i = self?.of { f(i) } }, for: .primaryActionTriggered)
        }
        one.configuration?.title = "Replace"
        all.configuration?.title = "All"
        one.addAction(UIAction { [weak self] _ in if let self { of?.activeFindSession?.performSingleReplacement(query: field.text ?? "", replacementString: other.text ?? "", options: nil) } }, for: .primaryActionTriggered)
        all.addAction(UIAction { [weak self] _ in if let self { of?.activeFindSession?.replaceAll(searchQuery: field.text ?? "", replacementString: other.text ?? "", options: nil) } }, for: .primaryActionTriggered)
        for v in [field, other, back, on, away, one, all] as [UIView] { addSubview(v) }
        (other.isHidden, one.isHidden, all.isHidden) = (true, true, true)
        tell()
    }
    required init?(coder: NSCoder) { nil }
    func tell() {
        guard let s = of?.activeFindSession else { return }
        let n = s.resultCount, i = s.highlightedResultIndex, asked = !(field.text ?? "").isEmpty
        count.text = !asked || s.searchResultDisplayStyle == .none ? nil : n == 0 ? "Not Found" : s.searchResultDisplayStyle == .total || i == NSNotFound ? "\(n)" : "\(i + 1) of \(n)"
        count.sizeToFit()
        count.frame.size.width += count.text == nil ? 0 : 12
        (back.isEnabled, on.isEnabled) = (n > 0, n > 0)
        (one.isEnabled, all.isEnabled) = (s.allowsReplacementForCurrentlyHighlightedResult, n > 0)
        field.setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, side: CGFloat = 16
        away.frame = CGRect(x: w - side - 44, y: 8, width: 44, height: 44)
        on.frame = CGRect(x: away.frame.minX - 52, y: 8, width: 44, height: 44)
        back.frame = CGRect(x: on.frame.minX - 48, y: 8, width: 44, height: 44)
        field.frame = CGRect(x: side, y: 8, width: back.frame.minX - 8 - side, height: 44)
        let a = all.intrinsicContentSize.width, o = one.intrinsicContentSize.width
        all.frame = CGRect(x: w - side - a, y: 60, width: a, height: 44)
        one.frame = CGRect(x: all.frame.minX - 8 - o, y: 60, width: o, height: 44)
        other.frame = CGRect(x: side, y: 60, width: one.frame.minX - 8 - side, height: 44)
    }
    func textFieldShouldReturn(_ f: UITextField) -> Bool { if f === field { of?.findNext() }; return false }
}

extension UITextView: UITextSearching {
    public typealias DocumentIdentifier = AnyHashable?
    /// One that no app asked to be searched finds nothing, whoever asks.
    public var supportsTextReplacement: Bool { isFindInteractionEnabled && isEditable && !keepsWords }
    private func place(_ r: UITextRange) -> NSRange { let a = offset(from: beginningOfDocument, to: r.start); return NSRange(location: a, length: offset(from: r.start, to: r.end)) }
    public func compare(_ found: UITextRange, toRange: UITextRange, document: AnyHashable??) -> ComparisonResult { let a = place(found).location, b = place(toRange).location; return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame }
    /// Where the words are, one after the other.
    private func places(_ q: String, _ o: UITextSearchOptions) -> [NSRange] {
        let s = textStorage.string as NSString
        var out: [NSRange] = [], from = 0
        func ends(_ i: Int) -> Bool { i <= 0 || i >= s.length || !(CharacterSet.alphanumerics.contains(Unicode.Scalar(s.character(at: i - 1)) ?? " ") && CharacterSet.alphanumerics.contains(Unicode.Scalar(s.character(at: i)) ?? " ")) }
        while from < s.length, !q.isEmpty {
            let r = s.range(of: q, options: o.stringCompareOptions, range: NSRange(location: from, length: s.length - from))
            guard r.location != NSNotFound, r.length > 0 else { break }
            if o.wordMatchMethod == .contains || ends(r.location) && (o.wordMatchMethod == .startsWith || ends(NSMaxRange(r))) { out.append(r); from = NSMaxRange(r) } else { from = r.location + 1 }
        }
        return out
    }
    public func performTextSearch(queryString q: String, options o: UITextSearchOptions, resultAggregator a: UITextSearchAggregator<AnyHashable?>) {
        if isFindInteractionEnabled { for r in places(q, o) { a.foundRange(Span(r), searchString: q, document: nil) } }
        a.finishedSearching()
    }
    public func decorate(foundTextRange r: UITextRange, document: AnyHashable??, usingStyle s: UITextSearchFoundTextStyle) {
        let r = place(r)
        found.removeAll { $0.range == r }
        if s != .normal { found.append((r, s == .highlighted)) }
        setNeedsDisplay()
    }
    public func clearAllDecoratedFoundText() { if !found.isEmpty { found = []; setNeedsDisplay() } }
    public func scrollRangeToVisible(_ r: UITextRange, inDocument: AnyHashable??) { if isFindInteractionEnabled { selectedRange = place(r); scrollRangeToVisible(place(r)) } }
    public func replace(foundTextRange r: UITextRange, document: AnyHashable??, withText s: String) { replace(r, withText: s) }
    public func replaceAll(queryString q: String, options o: UITextSearchOptions, withText s: String) {
        undoManager?.beginUndoGrouping()
        for r in places(q, o).reversed() { replace(Span(r), withText: s) }
        undoManager?.endUndoGrouping()
    }
}
/// The session of a text view that searches itself.
final class OwnFinds: NSObject, UIFindInteractionDelegate {
    func findInteraction(_ i: UIFindInteraction, sessionFor v: UIView) -> UIFindSession? { (v as? any UITextSearching).map { UITextSearchingFindSession(searchableObject: $0) } }
}
