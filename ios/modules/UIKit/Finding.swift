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
    public var allFoundRanges: [UITextRange] { all.map(\.range) }
    public func foundRange(_ r: UITextRange, searchString: String, document: DocumentIdentifier?) { all.append((r, document)) }
    public func finishedSearching() { done() }
    public func invalidateFoundRange(_ r: UITextRange, document: DocumentIdentifier?) { all.removeAll { $0.range == r && $0.document == document }; changed() }
    public func invalidate() { all = []; changed() }
    fileprivate func lose(_ i: Int) { all.remove(at: i) }
}
/// What can be searched.
@MainActor @preconcurrency public protocol UITextSearching<DocumentIdentifier>: NSObjectProtocol {
    associatedtype DocumentIdentifier: Hashable = AnyHashable?
    @_alwaysThere var supportsTextReplacement: Bool { get }
    var selectedTextRange: UITextRange? { get }
    @_alwaysThere var selectedTextSearchDocument: DocumentIdentifier? { get }
    func compare(_ foundRange: UITextRange, toRange: UITextRange, document: DocumentIdentifier?) -> ComparisonResult
    @_alwaysThere func compare(document: DocumentIdentifier, toDocument: DocumentIdentifier) -> ComparisonResult
    func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator: UITextSearchAggregator<DocumentIdentifier>)
    func decorate(foundTextRange: UITextRange, document: DocumentIdentifier?, usingStyle: UITextSearchFoundTextStyle)
    func clearAllDecoratedFoundText()
    @_alwaysThere func willHighlight(foundTextRange: UITextRange, document: DocumentIdentifier?)
    @_alwaysThere func scrollRangeToVisible(_ range: UITextRange, inDocument: DocumentIdentifier?)
    @_alwaysThere func shouldReplace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText: String) -> Bool
    @_alwaysThere func replace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText: String)
    @_alwaysThere func replaceAll(queryString: String, options: UITextSearchOptions, withText: String)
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
    /// Whose words are those that are looked for
    fileprivate final weak var of: UIFindInteraction?
}
/// Goes from one place to the next in something that can say where they are. What it asks for, and in which order, is what Apple's asks.
@MainActor @preconcurrency open class UITextSearchingFindSession: UIFindSession {
    /// What it does with who is searched, whatever that one names its documents by.
    private struct Hands {
        let search: (String, UITextSearchOptions) -> Void, count: () -> Int, mark: (Int, UITextSearchFoundTextStyle) -> Void, will: (Int) -> Void, show: (Int) -> Void, clear: () -> Void
        /// The place of the first that isn't before what is chosen, nor just that; where there is none a text view's own session goes back to the first one, and every other to the last.
        let first: (Bool) -> Int?
        /// The one that was gone to last is kept, also when it is no longer one of those that were found.
        let keep: (Int?) -> Void, has: () -> Bool, may: () -> Bool, swap: (String) -> Void, lose: (Int) -> Void, swapAll: (String, UITextSearchOptions, String) -> Void, swaps: () -> Bool, forget: () -> Void
    }
    public private(set) weak var searchableObject: (any UITextSearching)?
    /// The one that a text view makes for itself
    fileprivate var isOwn = false
    private var hands: Hands!, at: Int?, next: Int?, turn = 0, waits = false, options = UITextSearchOptions.usual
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
            first: { [weak o] isOwn in
                guard let o, let now = o.selectedTextRange, let all = held.own?.all else { return nil }
                return all.firstIndex { o.compare($0.range, toRange: now, document: $0.document) != .orderedAscending && !(now.isEmpty ? false : $0.range == now) } ?? (isOwn ? 0 : all.count - 1)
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
        turn += 1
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
        else { to = hands.first(isOwn) ?? 0 }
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
        // Where somebody looks for words he sees the next one at once.
        let was = turn
        of?.looksFor(q, to: s)
        hands.swap(s)
        if turn != was { return }
        // The others stay where they are unless the text got longer or shorter, and what is still such a word stays one.
        guard s.utf16.count == q.utf16.count else { _ = searchableObject?.selectedTextRange; return performSearch(query: q, options: o) }
        if s.compare(q, options: options.stringCompareOptions) == .orderedSame { told?(); return }
        guard let i = at else { told?(); return }
        hands.lose(i)
        (at, next) = (nil, i)
        if of?.isFindNavigatorVisible == true, resultCount > 0 { return highlightNextResult(in: .forward) }
        told?()
    }
    open override func replaceAll(searchQuery q: String, replacementString s: String, options o: UITextSearchOptions?) {
        guard supportsReplacement else { return }
        of?.looksFor(q, to: s)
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
    public var optionsMenuProvider: (([UIMenuElement]) -> UIMenu?)?
    /// How words are looked for, as the menu in the bar says; none while nobody chose anything there.
    private var isExact = false, isWhole = false
    private var options: UITextSearchOptions? { isExact || isWhole ? UITextSearchOptions(isWhole ? .fullWord : .contains, isExact ? .diacriticInsensitive : [.caseInsensitive, .diacriticInsensitive]) : nil }
    /// What the bar offers, made anew each time it is opened. Whoever chooses something goes on to the next one that is found so. An app is asked with the first two and may say all.
    @_spi(Modules) public var menu: UIMenu {
        func one(_ title: String, _ id: String, _ isOn: Bool, _ f: @escaping (UIFindInteraction) -> Void) -> UIAction {
            UIAction(title: title, identifier: UIAction.Identifier(id), state: isOn ? .on : .off) { [weak self] _ in if let self { f(self) } }
        }
        func again(_ i: UIFindInteraction) { if let s = i.activeFindSession { i.search(s) } }
        let all = [one("Match Case", "matchCase", isExact) { $0.isExact.toggle(); again($0) }, one("Whole Words", "wholeWords", isWhole) { $0.isWhole.toggle(); again($0) }]
        if let own = optionsMenuProvider?(all) { return own }
        guard activeFindSession?.supportsReplacement == true else { return UIMenu(children: all) }
        let swaps = bar?.swaps == true
        return UIMenu(children: [UIMenu(options: .displayInline, children: [one("Find", "find", !swaps) { $0.bar?.swaps = false }, one("Find & Replace", "findAndReplace", swaps) { $0.bar?.swaps = true }])] + all)
    }
    /// How wide an arrow of the bar is: in SwiftUI's they stand nearer.
    @_spi(Modules) public var arrows: CGFloat = 40
    /// Heard when the bar comes and goes, by whoever it is.
    @_spi(Modules) public var turned: ((Bool) -> Void)?
    /// It keeps its session, also when the bar is gone.
    private func begin() -> UIFindSession? {
        if let s = activeFindSession, bar != nil || goes { return s }
        guard let view, let s = activeFindSession ?? delegate?.findInteraction(self, sessionFor: view) else { return nil }
        (activeFindSession, goes, s.of) = (s, true, self)
        // What is still asked for is looked for first.
        search(s)
        delegate?.findInteraction(self, didBegin: s)
        return s
    }
    private var goes = false, waits: Timer?
    public func presentFindNavigator(showingReplace: Bool) {
        // Asked for again while it is there, it goes on to the next one.
        let goesOn = bar != nil || goes
        guard let s = begin(), view?.window != nil else { return }
        let new = bar == nil, b = bar ?? FindBar(self)
        bar = b
        b.swaps = showingReplace && s.supportsReplacement
        s.told = { [weak b] in b?.tell() }
        Keyboard.lends(b)
        b.field.becomeFirstResponder()
        if goesOn { search(s) } else { b.tell() }
        if new { turned?(true) }
    }
    public func dismissFindNavigator() {
        guard let b = bar else { return }
        waits?.invalidate()
        // When nobody was writing in it, he goes on with what was found.
        let goesOn = b.isFirstResponder
        defer { bar = nil }
        b.endEditing(true)
        if let s = activeFindSession { s.told = nil; s.invalidateFoundResults(); goes = false; delegate?.findInteraction(self, didEnd: s) }
        if goesOn { view?.becomeFirstResponder() }
        turned?(false)
    }
    public func findNext() { step(.forward) }
    public func findPrevious() { step(.backward) }
    private func step(_ d: UITextStorageDirection) {
        let new = activeFindSession == nil || !goes
        guard let s = begin(), !new else { return }
        s.highlightNextResult(in: d)
    }
    public func updateResultCount() { bar?.tell() }
    /// Somebody writes in the bar. What he writes quickly is looked for once.
    fileprivate func asks(_ q: String) {
        searchText = q
        waits?.invalidate()
        waits = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.looks() } }
    }
    /// Looks for what was written, if that wasn't done yet.
    fileprivate func looks() {
        guard waits != nil else { return }
        waits?.invalidate()
        waits = nil
        if let s = activeFindSession { if searchText?.isEmpty != false { s.invalidateFoundResults() } else { search(s) } }
    }
    /// The text in the view is another. Who writes in it stays where he is.
    func changed() {
        guard bar != nil, let s = activeFindSession, let q = searchText, !q.isEmpty else { return }
        if view?.isFirstResponder == true { s.performSearch(query: q, options: options) } else { search(s) }
    }
    fileprivate func looksFor(_ q: String, to s: String) { (searchText, replacementText) = (q, s) }
    fileprivate func swaps(_ q: String, _ s: String) { activeFindSession?.performSingleReplacement(query: q, replacementString: s, options: options) }
    /// The bar is at one of them at once.
    private func search(_ s: UIFindSession) {
        guard let q = searchText, !q.isEmpty else { return }
        s.performSearch(query: q, options: options)
        if s is UITextSearchingFindSession { s.highlightNextResult(in: .forward) }
    }
}
/// The field of the words that are looked for: what is at its left opens how to look, and at its right stands how many there are, before what empties it.
private final class FindField: UISearchTextField {
    override var isOfABar: Bool { true }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (nil, text, .searchField) }
    override func leftViewRect(forBounds r: CGRect) -> CGRect { FindBar.left(r) }
    override func rightViewRect(forBounds r: CGRect) -> CGRect { FindBar.right(r, rightView) }
}
/// The button at the left of the field, which opens a menu as soon as a finger is on it.
private final class Options: UIButton { override var opensMenu: Bool { true } }
private final class SwapField: UITextField {
    override func leftViewRect(forBounds r: CGRect) -> CGRect { FindBar.left(r) }
    override func rightViewRect(forBounds r: CGRect) -> CGRect { FindBar.right(r, rightView) }
    override func textRect(forBounds r: CGRect) -> CGRect { CGRect(x: 62, y: 2, width: max(0, r.width - 69 - (rightView.map { $0.frame.width + 15 } ?? 0)), height: r.height - 4) }
    override func editingRect(forBounds r: CGRect) -> CGRect { textRect(forBounds: r) }
}
/// How many there are, and the button that empties the field.
private final class FieldEnd: UIView {
    let count = UILabel(), wipe = UIButton(type: .custom)
    init(_ name: String?, _ f: @escaping () -> Void) {
        super.init(frame: .zero)
        (count.font, count.textColor, count.accessibilityIdentifier) = (.monospacedDigitSystemFont(ofSize: FindBar.font.pointSize, weight: .regular), .secondaryLabel, name)
        wipe.setImage(UIImage(systemName: "xmark.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: FindBar.font.pointSize)), for: .normal)
        (wipe.tintColor, wipe.accessibilityLabel) = (.tertiaryLabel, "Clear text")
        wipe.addAction(UIAction { _ in f() }, for: .primaryActionTriggered)
        if name != nil { addSubview(count) }
        addSubview(wipe)
    }
    required init?(coder: NSCoder) { nil }
    /// How many there are isn't said where the words need the room.
    func says(_ s: String?, wipes: Bool, in room: CGFloat = .infinity) {
        (count.text, wipe.isHidden) = (s, !wipes)
        let fit = count.superview == nil ? .zero : count.sizeThatFits(CGSize(width: 200, height: 40)), high = (59 / 17 * FindBar.font.pointSize).rounded() / 3, size = wipes ? high : 0, w = fit.width + size > room ? 0 : fit.width
        count.isHidden = w == 0
        count.frame = CGRect(x: 0, y: 1 / 3.0, width: w, height: max(61 / 3.0, fit.height))
        wipe.frame = CGRect(x: w + (wipes && w > 0 ? 4 / 3.0 : 0), y: 0, width: size, height: size)
        frame.size = CGSize(width: wipe.frame.maxX, height: high)
    }
}
/// What stands over the keys: away, the field, one back and one on; and where words are to be others, a second line with those.
private final class FindBar: UIView, UITextFieldDelegate {
    let field: UISearchTextField = FindField(frame: .zero), other: UITextField = SwapField(frame: .zero)
    private let away = UIButton(configuration: .glass()), steps = UIVisualEffectView(effect: UIGlassEffect()), bed = UIVisualEffectView(effect: UIGlassEffect()), back = UIButton(type: .custom), on = UIButton(type: .custom), one = UIButton(configuration: .plain())
    private let grounds = [UIView(), UIView(), UIView(), UIView()], how = Options(type: .custom)
    private lazy var end = FieldEnd("find.resultLabel") { [weak self] in self?.empties() }
    private lazy var otherEnd = FieldEnd(nil) { [weak self] in if let self { other.text = ""; of?.replacementText = ""; tell() } }
    private weak var of: UIFindInteraction?
    /// It grows with the text, but not past the first of the sizes for who sees little.
    static var font: UIFont { .preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: min(UIApplication.shared.preferredContentSizeCategory, .accessibilityMedium))) }
    /// What of its signs is larger than usual: measured at 28 points.
    private static var larger: CGFloat { (font.pointSize - 17) / 11 }
    static func left(_ r: CGRect) -> CGRect { let w = 51 + 21 * larger, h = 103 / 3.0 + 13 * larger; return CGRect(x: r.minX + 4, y: r.midY - h / 2 - 0.5 + larger / 6, width: w, height: h) }
    static func right(_ r: CGRect, _ v: UIView?) -> CGRect { let s = v?.frame.size ?? .zero, wipes = (v as? FieldEnd)?.wipe.isHidden == false; return CGRect(x: r.maxX - (wipes ? 44 / 3.0 : 16) - s.width, y: r.midY - s.height / 2 - 0.5, width: s.width, height: s.height) }
    var swaps = false {
        didSet {
            (other.isHidden, one.isHidden) = (!swaps, !swaps)
            guard swaps != oldValue else { return }
            moved = swaps && window != nil ? 9 : 0
            frame.size.height = high; setNeedsLayout(); tell(); reloadInputViews(); Keyboard.update(again: true)
        }
    }
    /// Where there was one line before there are two, they begin farther from what closes it.
    private var moved: CGFloat = 0
    private var high: CGFloat { swaps ? 106 : isFirstResponder ? 65 : 191 / 3.0 }
    override var inputAccessoryView: UIView? { self }
    /// It stays when the keys go. What it doesn't know itself who is searched may know.
    override var canBecomeFirstResponder: Bool { true }
    override func becomeFirstResponder() -> Bool { if !swaps { frame.size.height = 65 }; return super.becomeFirstResponder() }
    override var next: UIResponder? { of?.view ?? super.next }
    init(_ i: UIFindInteraction) {
        of = i
        super.init(frame: CGRect(x: 0, y: 0, width: 0, height: 191 / 3.0))
        dress(field, "find.searchField", "Find", i.searchText, end)
        dress(other, "find.replaceField", "Replace", i.replacementText, otherEnd)
        other.returnKeyType = .next
        field.bed = .none
        for (symbol, size, x) in [("magnifyingglass", 17, 12), ("chevron.down", 9, 28)] as [(String, CGFloat, CGFloat)] {
            let k = Self.font.pointSize / 17, v = UIImageView(image: UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: size * k, weight: size < 10 ? .bold : .regular)))
            v.tintColor = .label
            v.frame.origin = CGPoint(x: size < 10 ? 12 + (x - 12) * k : x, y: Self.left(.zero).height / 2 - v.frame.height / 2)
            how.addSubview(v)
        }
        (how.accessibilityLabel, how.accessibilityIdentifier) = ("Search options", "find.settingsButton")
        // The menu is over what it came from: the whole field when that is a piece of glass by itself, a little larger as it is while it is touched.
        how.addAction(UIAction { [weak self] _ in
            guard let self, let m = of?.menu else { return }
            let all = field.bounds.insetBy(dx: field.bounds.width * -0.0135, dy: -0.5)
            Menus.open(m, at: swaps ? how.bounds : CGRect(x: all.minX, y: all.minY, width: 51, height: all.height), of: swaps ? how : field, by: how)
        }, for: .primaryActionTriggered)
        let pen = UIImageView(image: UIImage(systemName: "pencil", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17)))
        (pen.tintColor, pen.contentMode, field.leftView, other.leftView) = (.tertiaryLabel, .center, how, pen)
        field.addAction(UIAction { [weak self] _ in if let self { of?.asks(field.text ?? ""); tell() } }, for: .editingChanged)
        other.addAction(UIAction { [weak self] _ in if let self { of?.replacementText = other.text; tell() } }, for: .editingChanged)
        for (b, picture, name, id, f) in [(back, "chevron.up", "Previous Result", "find.previousButton", { $0.findPrevious() }), (on, "chevron.down", "Next Result", "find.nextButton", { $0.findNext() }), (away, "xmark", "Close", "find.doneButton", { $0.dismissFindNavigator() })] as [(UIButton, String, String, String, (UIFindInteraction) -> Void)] {
            let i = UIImage(systemName: picture, withConfiguration: UIImage.SymbolConfiguration(pointSize: (b === away ? 20 : 17) * Self.font.pointSize / 17, weight: .regular))
            if b === away { b.configuration?.image = i } else { b.setImage(i, for: .normal); b.tintColor = .secondaryLabel }
            (b.accessibilityLabel, b.accessibilityIdentifier) = (name, id)
            b.addAction(UIAction { [weak self] _ in if let i = self?.of { f(i) } }, for: .primaryActionTriggered)
        }
        one.configuration?.attributedTitle = AttributedString("Replace", attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 15, weight: .semibold)]))
        one.configuration?.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
        one.configuration?.baseForegroundColor = .label
        one.accessibilityIdentifier = "find.replaceButton"
        one.addAction(UIAction { [weak self] _ in if let self { of?.swaps(field.text ?? "", other.text ?? "") } }, for: .primaryActionTriggered)
        (steps.cornerConfiguration, bed.cornerConfiguration) = (.capsule(), .corners(radius: .fixed(28)))
        for g in grounds { (g.backgroundColor, g.cornerConfiguration, g.isUserInteractionEnabled) = (.tertiarySystemFill, .capsule(), false) }
        for v in [bed, grounds[0], grounds[1], grounds[2], grounds[3], steps, field, other, back, on, away, one] as [UIView] { addSubview(v) }
        (other.isHidden, one.isHidden) = (true, true)
        tell()
    }
    required init?(coder: NSCoder) { nil }
    private func dress(_ f: UITextField, _ name: String, _ words: String, _ s: String?, _ end: FieldEnd) {
        (f.accessibilityIdentifier, f.placeholder, f.text, f.delegate, f.returnKeyType, f.font, f.tintColor) = (name, words, s, self, .search, Self.font, .label)
        // Words that are looked for are written as they are.
        (f.autocapitalizationType, f.autocorrectionType, f.spellCheckingType, f.enablesReturnKeyAutomatically, f.borderStyle) = (.none, .no, .no, false, .none)
        (f.rightView, f.rightViewMode, f.clearButtonMode, f.leftViewMode) = (end, .always, .never, .always)
    }
    private func empties() { field.text = ""; of?.asks(""); tell() }
    func tell() {
        guard let s = of?.activeFindSession else { return }
        let n = s.resultCount, i = s.highlightedResultIndex, asked = !(field.text ?? "").isEmpty
        end.says(!asked || s.searchResultDisplayStyle == .none ? nil : n == 0 ? "0" : s.searchResultDisplayStyle == .total || i == NSNotFound ? "\(n)" : swaps ? "\(i + 1)/\(n)" : "\(i + 1) of \(n)", wipes: asked && field.isFirstResponder, in: field.bounds.width > 0 ? field.bounds.width - Self.left(.zero).maxX - 7 - ((field.text ?? "") as NSString).size(withAttributes: [.font: Self.font]).width - 24 : .infinity)
        otherEnd.says(nil, wipes: other.text?.isEmpty == false && other.isFirstResponder)
        field.setNeedsLayout(); other.setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, to = w - 17, arrow = swaps ? 40 : of?.arrows ?? 40
        away.frame = CGRect(x: 17, y: swaps ? 45 : 4, width: 48, height: 48)
        let room = swaps ? CGRect(x: to - 90, y: 11, width: 80, height: 32) : CGRect(x: to - 2 * arrow, y: 4, width: 2 * arrow, height: 48)
        back.frame = CGRect(x: room.minX, y: room.minY, width: arrow, height: room.height)
        on.frame = back.frame.offsetBy(dx: arrow, dy: 0)
        field.frame = CGRect(x: 74 + moved, y: room.minY, width: room.minX - 9 - 74 - moved, height: room.height)
        other.frame = field.frame.offsetBy(dx: 0, dy: 41)
        one.frame = room.offsetBy(dx: 0, dy: 41)
        bed.frame = swaps ? CGRect(x: 65, y: 2, width: to - 65, height: 91) : field.frame
        bed.cornerConfiguration = swaps ? .corners(radius: .fixed(28)) : .capsule()
        steps.frame = room
        steps.isHidden = swaps
        for (g, r) in zip(grounds, [field.frame, room, other.frame, one.frame]) { (g.frame, g.isHidden) = (r, !swaps) }
    }
    func textFieldShouldBeginEditing(_ f: UITextField) -> Bool { if !swaps { frame.size.height = 191 / 3.0 }; return true }
    func textFieldDidBeginEditing(_ f: UITextField) { tell() }
    func textFieldDidEndEditing(_ f: UITextField) { tell() }
    func textFieldShouldReturn(_ f: UITextField) -> Bool { of?.looks(); if f === other { field.becomeFirstResponder() } else { becomeFirstResponder() }; return false }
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
        looksOnce { for r in places(q, o).reversed() { replace(Span(r), withText: s) } }
        undoManager?.endUndoGrouping()
    }
}
/// It searches itself.
extension UITextView: UIFindInteractionDelegate {
    open func findInteraction(_ i: UIFindInteraction, sessionFor v: UIView) -> UIFindSession? { let s = UITextSearchingFindSession(searchableObject: self); s.isOwn = true; return s }
}
