@_spi(Modules) import Foundation
import CoreGraphics

// UISearchBar and its field, and UISearchController: a field at the bottom of the screen that goes over the keys, or under a
// title, and what it finds over what was there. Measured on Apple's simulator (iOS 27.2).

@_foreign public nonisolated enum UIBarPosition: Int, Sendable { case any, bottom, top, topAttached }
@MainActor @preconcurrency public protocol UIBarPositioning: NSObjectProtocol { var barPosition: UIBarPosition { get } }
@MainActor @preconcurrency public protocol UIBarPositioningDelegate: NSObjectProtocol { func position(for bar: any UIBarPositioning) -> UIBarPosition }
extension UIBarPositioningDelegate { public func position(for bar: any UIBarPositioning) -> UIBarPosition { .any } }
@MainActor @preconcurrency public protocol UIToolbarDelegate: UIBarPositioningDelegate {}
@MainActor @preconcurrency public protocol UISearchBarDelegate: UIBarPositioningDelegate {
    func searchBarShouldBeginEditing(_ b: UISearchBar) -> Bool
    func searchBarTextDidBeginEditing(_ b: UISearchBar)
    func searchBarShouldEndEditing(_ b: UISearchBar) -> Bool
    func searchBarTextDidEndEditing(_ b: UISearchBar)
    func searchBar(_ b: UISearchBar, textDidChange t: String)
    func searchBar(_ b: UISearchBar, shouldChangeTextIn r: NSRange, replacementText t: String) -> Bool
    /// The same of several places at once. Who doesn't say it is asked of the first.
    func searchBar(_ b: UISearchBar, shouldChangeTextInRanges ranges: [NSValue], replacementText t: String) -> Bool
    func searchBarSearchButtonClicked(_ b: UISearchBar)
    func searchBarBookmarkButtonClicked(_ b: UISearchBar)
    func searchBarCancelButtonClicked(_ b: UISearchBar)
    func searchBarResultsListButtonClicked(_ b: UISearchBar)
    func searchBar(_ b: UISearchBar, selectedScopeButtonIndexDidChange i: Int)
}
extension UISearchBarDelegate {
    public func searchBarShouldBeginEditing(_ b: UISearchBar) -> Bool { true }
    public func searchBarTextDidBeginEditing(_ b: UISearchBar) {}
    public func searchBarShouldEndEditing(_ b: UISearchBar) -> Bool { true }
    public func searchBarTextDidEndEditing(_ b: UISearchBar) {}
    public func searchBar(_ b: UISearchBar, textDidChange t: String) {}
    public func searchBar(_ b: UISearchBar, shouldChangeTextIn r: NSRange, replacementText t: String) -> Bool { true }
    public func searchBar(_ b: UISearchBar, shouldChangeTextInRanges ranges: [NSValue], replacementText t: String) -> Bool { searchBar(b, shouldChangeTextIn: ranges.first?.rangeValue ?? NSRange(), replacementText: t) }
    public func searchBarSearchButtonClicked(_ b: UISearchBar) {}
    public func searchBarBookmarkButtonClicked(_ b: UISearchBar) {}
    public func searchBarCancelButtonClicked(_ b: UISearchBar) {}
    public func searchBarResultsListButtonClicked(_ b: UISearchBar) {}
    public func searchBar(_ b: UISearchBar, selectedScopeButtonIndexDidChange i: Int) {}
}

// MARK: The field

@MainActor @preconcurrency open class UISearchTextField: UITextField {
    /// Glass of its own; only a ground, as it comes out under a title; or nothing, where its bar was told of pictures.
    enum Ground { case glass, flat, none }
    var bed = Ground.glass { didSet { if bed != oldValue { setNeedsDisplay() } } }
    /// In a bar its words and its glass are heavier than by itself.
    weak var bar: UISearchBar? { didSet {
        guard let v = leftView as? UIImageView, v.image?.symbolName == "magnifyingglass" else { return }
        v.frame.size.width = (bar == nil ? 61 : 62) / 3.0
        if bar != nil { font = .systemFont(ofSize: 17, weight: .medium); v.image = v.image!.with(look: Symbol.Look(size: 17, weight: UIFont.Weight.medium.rawValue, scale: .medium)) }
    } }
    /// How much of its words is seen, while it gets its height.
    var clear: CGFloat = 1 { didSet { if clear != oldValue { setNeedsDisplay(); leftView?.alpha = clear; rightView?.alpha = clear } } }
    public override init(frame: CGRect) { super.init(frame: frame); sets() }
    public required init?(coder: NSCoder) { super.init(coder: coder); sets() }
    private func sets() {
        let glass = UIImageView(image: UIImage(systemName: "magnifyingglass")!.with(look: Symbol.Look(size: 17, scale: .medium)).withRenderingMode(.alwaysTemplate))
        glass.tintColor = .label
        glass.frame.size = CGSize(width: 61 / 3.0, height: 58 / 3.0)
        glass.accessibilityLabel = String(system: "Search", as: "image")
        (leftView, leftViewMode, clearButtonMode) = (glass, .always, .whileEditing)
        borderStyle = .roundedRect
        returnKeyType = .search
        enablesReturnKeyAutomatically = true
    }
    private var size = UIContentSizeCategory.large
    /// As large as the text around the bar
    func fit(_ t: UITraitCollection) {
        let now = t.preferredContentSizeCategory
        guard now != size else { return }
        size = now
        adjustsFontForContentSizeCategory = true
        font = .own(.body, .medium, size: UIFont.preferredFont(forTextStyle: .body, compatibleWith: t).pointSize)
        if let v = leftView as? UIImageView, v.image?.symbolName == "magnifyingglass" { v.image = v.image!.with(look: RowSizes(t).glass); v.frame.size = v.image!.size; setNeedsLayout() }
    }
    open var allowsDeletingTokens = true, allowsCopyingTokens = true
    open override var text: String? { didSet { bar?.seeker?.typed() } }
    open var tokenBackgroundColor: UIColor! { didSet { setNeedsDisplay() } }
    override var keepsHeads: Bool { !allowsDeletingTokens }
    /// Those of who searches with it. A field that stands by itself has nowhere to show them.
    open var searchSuggestions: [any UISearchSuggestion]? {
        get { bar?.seeker?.searchSuggestions }
        set { if let s = bar?.seeker { s.searchSuggestions = newValue } else if newValue?.isEmpty == false { unready("the suggestions of a search field without a search controller") } }
    }
    open override func copy(_ sender: Any?) {
        let all = copies()
        guard !all.isEmpty else { return super.copy(sender) }
        let words = selectedTextRange.flatMap { text(in: $0) } ?? ""
        UIPasteboard.general.itemProviders = all + (words.isEmpty ? [] : [NSItemProvider(object: words as NSString)])
    }

    private func down(_ h: CGFloat) -> CGFloat { bounds.height / 2 - (h + 2 / 3.0) / 2 }
    private var moved: (left: UIOffset, clear: UIOffset, words: UIOffset) { bar.map { ($0.shift(.search), $0.shift(.clear), $0.searchTextPositionAdjustment) } ?? (.zero, .zero, .zero) }
    open override func leftViewRect(forBounds r: CGRect) -> CGRect { let s = leftView?.frame.size ?? .zero, m = moved.left; return mirrored(CGRect(x: r.minX + 12 + m.horizontal, y: r.minY + down(s.height) + m.vertical, width: s.width, height: s.height), in: r) }
    open override func rightViewRect(forBounds r: CGRect) -> CGRect { let s = rightView?.frame.size ?? .zero; return mirrored(CGRect(x: r.maxX - (bar?.rightEnd ?? 8) - s.width, y: r.minY + (r.height - s.height) / 2, width: s.width, height: s.height), in: r) }
    open override func clearButtonRect(forBounds r: CGRect) -> CGRect { let m = moved.clear; return mirrored(CGRect(x: r.maxX - (bar?.place == .low ? 100 : 103) / 3.0 + m.horizontal, y: r.minY + down(20) + m.vertical, width: 20, height: 20), in: r) }
    private var isLow: Bool { bar?.place == .low }
    override func inner(_ r: CGRect) -> CGRect {
        let left = (leftView == nil || leftViewMode == .never ? r.minX + 12 : mirrored(leftViewRect(forBounds: r), in: r).maxX + (isLow ? 8 : 7)) + moved.words.horizontal
        let right = rightView != nil && shows(rightViewMode) ? mirrored(rightViewRect(forBounds: r), in: r).minX : clears ? mirrored(clearButtonRect(forBounds: r), in: r).minX - (isLow ? 8 : 29) / 3.0 : r.maxX - 7, edge: CGFloat = isLow ? 0 : 2
        return mirrored(CGRect(x: left, y: r.minY + edge + moved.words.vertical, width: max(0, right - left + moved.words.horizontal), height: r.height - 2 * edge), in: r)
    }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: 28) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize {
        // As wide as its words or what it asks for, whichever is wider, and its tokens count for nothing.
        let f = font ?? .systemFont(ofSize: 17), room = CGRect(x: 0, y: 0, width: 300, height: 34), held = mirrored(inner(room), in: room)
        func wide(_ s: String?) -> CGFloat { ((s.map { NSAttributedString(string: $0, attributes: [.font: f]).size().width } ?? 0) * 3).rounded(.up) / 3 }
        return CGSize(width: held.minX + max(wide(text), wide(prompted)) + (isLow ? 0 : 14) + room.maxX - held.maxX, height: 34)
    }
    override var wipeLook: (Symbol.Look, UIColor) { bar == nil ? super.wipeLook : (Symbol.Look(size: 17), .label) }

    override func bed(into list: DisplayList) {
        let dark = traitCollection.userInterfaceStyle == .dark
        switch bed {
        case .glass: Looks.glass(into: list, Looks.capsule(bounds), dark: dark)
        case .flat: list.fill(Looks.capsule(bounds), .color(Looks.ink(backgroundColor ?? .tertiarySystemFill, traitCollection)))
        case .none: break
        }
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        // On glass the prompt is made of what is under it.
        vibrance = bed == .glass || bar?.place == .low ? traitCollection.userInterfaceStyle == .dark ? 0.35 : 0.44 : nil
        if clear < 1 { list.layer(opacity: clear) }
        super.paint(layer, into: list, scale: scale)
        if clear < 1 { list.restore() }
    }
    open override var part: AskedPart? {
        // By itself a test takes it for any other field.
        func there(_ v: UIView?) -> [NSObject] { v?.superview === self ? [v!] : [] }
        var p = AskedPart(isOfABar ? .searchField : .textField, there(leftView) + marks + there(rightView) + there(wipe))
        (p.placeholder, p.hasFocus) = (prompted, isFirstResponder)
        return p
    }
    private var prompted: String? { placeholder ?? attributedPlaceholder?.string }
    /// One that stands by itself is found as any other field.
    var isOfABar: Bool { bar != nil }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (prompted, heads.isEmpty ? text : (tokens.map(\.text) + [whole as String]).joined(separator: ", "), .searchField) }

    // What happens to it, its bar hears before anybody else.
    @discardableResult open override func becomeFirstResponder() -> Bool {
        if isFirstResponder { return true }
        guard bar?.mayBegin() != false, super.becomeFirstResponder() else { return false }
        bar?.began()
        return true
    }
    @discardableResult open override func resignFirstResponder() -> Bool {
        guard isFirstResponder else { return true }
        guard bar?.mayEnd() != false, super.resignFirstResponder() else { return false }
        bar?.ended()
        return true
    }
    override func may(_ s: String, in r: NSRange) -> Bool { bar?.may(s, in: r) != false && super.may(s, in: r) }
    override func changedByHand() { super.changedByHand(); bar?.changed() }
    // So often does Apple's say it: that there is nothing in it, that it changed, and that somebody writes again.
    /// Nothing is in it, and nobody hears of that.
    func clean() { super.empties() }
    override func empties() { super.empties(); if bar?.seeker?.isActive == true { bar?.seeker?.updates() } }
    open override func insertText(_ s: String) { if s == "\n", bar?.may(s, in: chosen) == false { return }; super.insertText(s); if s == "\n" { bar?.searched() } }
}

// MARK: The bar

/// The round button that ends a search.
final class EndButton: UIControl {
    let lift = Looks.Lift()
    var name = String(system: "Close")
    override var isHighlighted: Bool { didSet { if oldValue != isHighlighted { lift.press(isHighlighted); setNeedsDisplay() } } }
    override var isEnabled: Bool { didSet { setNeedsDisplay() } }
    override func touchesBegan(_ t: Set<UITouch>, with event: UIEvent?) { if let one = t.first { lift.at = one.location(in: self) }; super.touchesBegan(t, with: event) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let dark = traitCollection.userInterfaceStyle == .dark, look = Symbol.Look(size: 17, weight: UIFont.Weight.medium.rawValue, scale: .large), s = Symbol("xmark").size(look)
        lift.paint(bounds, dark: dark, tinted: false, bar: true, into: list) {
            Looks.glass(into: list, Looks.capsule(bounds), dark: dark)
            if isHighlighted { list.layer(opacity: dark ? 0.4 : 0.2) }
            Symbol("xmark").write(into: list, in: CGRect(x: ((bounds.width - s.width) / 2 * scale).rounded() / scale, y: ((bounds.height - s.height) / 2 * scale).rounded() / scale, width: s.width, height: s.height), look: look, .color(isEnabled ? Looks.ink(.label, traitCollection) : Looks.offItemInk(loud: false, dark: dark)))
            if isHighlighted { list.restore() }
        }
    }
    /// In a bar of buttons it is said as they are.
    override var part: AskedPart? { AskedPart(.button, [], frame: bounds.height == 48 ? convert(bounds.insetBy(dx: 5, dy: 5), to: nil) : Phone.current.isLying && superview is LowSeat ? convert(bounds.insetBy(dx: 4, dy: 4), to: nil) : nil) }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (name, nil, isEnabled ? .button : [.button, .notEnabled]) }
}

@MainActor @preconcurrency open class UISearchBar: UIView, UIBarPositioning, UITextInputTraits {
    @_foreign("UISearchBarStyle") public nonisolated enum Style: Int, Sendable { case `default`, prominent, minimal }
    @_foreign("UISearchBarIcon") public nonisolated enum Icon: Int, Sendable { case search, clear, bookmark, resultsList }
    public let searchTextField = UISearchTextField()
    open weak var delegate: (any UISearchBarDelegate)?
    /// Who searches with it
    weak var seeker: UISearchController?
    let end = EndButton()
    private let scopes = UISegmentedControl(), asks = UILabel()
    private lazy var book = icon("book", String(system: "bookmark")) { [weak self] in guard let self else { return }; delegate?.searchBarBookmarkButtonClicked(self) }
    private lazy var found = icon("list.bullet.circle", "results list") { [weak self] in guard let self else { return }; delegate?.searchBarResultsListButtonClicked(self) }

    public override init(frame: CGRect) { super.init(frame: frame); sets() }
    public required init?(coder: NSCoder) { super.init(coder: coder); sets(); coder.nib?.read(self) }
    private func sets() {
        (searchTextField.bar, searchTextField.bed, searchTextField.clearButtonMode) = (self, .glass, .always)
        addSubview(searchTextField)
        end.addAction(UIAction { [weak self] _ in self?.cancelled() }, for: .primaryActionTriggered)
        scopes.isScopes = true
        scopes.accessibilityIdentifier = "scopeBar"
        scopes.addAction(UIAction { [weak self] _ in guard let self else { return }; delegate?.searchBar(self, selectedScopeButtonIndexDidChange: scopes.selectedSegmentIndex); seeker?.updates() }, for: .valueChanged)
        // The blue of bars of long ago, on a light ground.
        (asks.font, asks.textColor) = (.systemFont(ofSize: 14), UIColor { $0.userInterfaceStyle == .dark ? .white : UIColor(red: 43 / 255, green: 62 / 255, blue: 90 / 255, alpha: 1) })
        asks.textAlignment = .center
    }
    private func icon(_ n: String, _ name: String, _ tap: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .custom), i = UIImage(systemName: n)!.with(look: Symbol.Look(size: 17, scale: .medium)).withRenderingMode(.alwaysTemplate)
        b.setImage(i, for: .normal)
        b.tintColor = .label
        b.frame.size = CGSize(width: i.size.width, height: 22)
        b.accessibilityLabel = name
        b.addAction(UIAction { _ in tap() }, for: .touchUpInside)
        return b
    }

    // MARK: What it says
    open var text: String? { get { searchTextField.text } set { searchTextField.text = newValue } }
    open var placeholder: String? { get { searchTextField.placeholder } set { searchTextField.placeholder = newValue } }
    open var prompt: String? { didSet { asks.text = prompt; shaped() } }
    open var barPosition: UIBarPosition { delegate?.position(for: self) ?? .any }
    open var barStyle = UIBarStyle.default { didSet { overrideUserInterfaceStyle = barStyle == .black ? .dark : .unspecified } }
    open var searchBarStyle = Style.default { didSet { setNeedsDisplay() } }
    open var barTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var isTranslucent = true, isLookToDictateEnabled = false
    open var isEnabled: Bool { get { searchTextField.isEnabled } set { searchTextField.isEnabled = newValue; end.isEnabled = newValue && ends; scopes.isEnabled = newValue } }
    open var backgroundImage: UIImage? { didSet { setNeedsDisplay() } }
    open var scopeBarBackgroundImage: UIImage? { didSet { if let i = scopeBarBackgroundImage, i.size != .zero { unready("a picture under the scopes of a search bar") } } }
    private var pictures: [UIBarPosition: UIImage] = [:]
    open func setBackgroundImage(_ i: UIImage?, for p: UIBarPosition, barMetrics: UIBarMetrics) { pictures[p] = i; backgroundImage = i }
    open func backgroundImage(for p: UIBarPosition, barMetrics: UIBarMetrics) -> UIImage? { pictures[p] }
    private var fieldPicture: UIImage?
    open func setSearchFieldBackgroundImage(_ i: UIImage?, for s: UIControl.State) { if s == .normal { fieldPicture = i; searchTextField.bed = i == nil ? .glass : .none; if let i, i.size != .zero { unready("a picture under the field of a search bar") } } }
    open func searchFieldBackgroundImage(for s: UIControl.State) -> UIImage? { s == .normal ? fieldPicture : nil }
    private var icons: [Icon: UIImage] = [:]
    open func setImage(_ i: UIImage?, for k: Icon, state: UIControl.State) {
        guard state == .normal else { return }
        icons[k] = i
        switch k {
        case .search: if let v = searchTextField.leftView as? UIImageView { v.image = i ?? UIImage(systemName: "magnifyingglass")!.with(look: Symbol.Look(size: 17, scale: .medium)).withRenderingMode(.alwaysTemplate); v.frame.size = v.image!.size }
        case .bookmark: book.setImage(i ?? UIImage(systemName: "book"), for: .normal); book.frame.size = CGSize(width: i?.size.width ?? 68 / 3.0, height: 22)
        case .resultsList: found.setImage(i ?? UIImage(systemName: "list.bullet.circle"), for: .normal); found.frame.size = CGSize(width: i?.size.width ?? 59 / 3.0, height: 22)
        case .clear: if i != nil { unready("another picture for what empties a search field") }
        }
        searchTextField.setNeedsLayout()
    }
    open func image(for k: Icon, state: UIControl.State) -> UIImage? { state == .normal ? icons[k] : nil }
    private var shifts: [Icon: UIOffset] = [:]
    func shift(_ k: Icon) -> UIOffset { shifts[k] ?? .zero }
    open func setPositionAdjustment(_ o: UIOffset, for k: Icon) { shifts[k] = o; searchTextField.setNeedsLayout(); searchTextField.setNeedsDisplay() }
    open func positionAdjustment(for k: Icon) -> UIOffset { shift(k) }
    open var searchTextPositionAdjustment = UIOffset.zero { didSet { searchTextField.setNeedsDisplay() } }
    open var searchFieldBackgroundPositionAdjustment = UIOffset.zero { didSet { setNeedsLayout() } }
    private var barOver: UIView?
    open override var inputAccessoryView: UIView? { get { barOver } set { barOver = newValue; searchTextField.inputAccessoryView = newValue } }

    // MARK: Its buttons
    private var ends = false
    open var showsCancelButton: Bool { get { ends } set { setShowsCancelButton(newValue, animated: false) } }
    open func setShowsCancelButton(_ on: Bool, animated: Bool) {
        guard on != ends else { return }
        let was = end.frame
        ends = on
        guard animated, window != nil, UIView.areAnimationsEnabled else { setNeedsLayout(); return }
        if on, was.width == 0 { end.frame = CGRect(x: bounds.width, y: searchTextField.frame.minY, width: searchTextField.bounds.height, height: searchTextField.bounds.height); end.alpha = 0 }
        setNeedsLayout()
        UIView.animate(withDuration: 0.3) { self.layoutIfNeeded() }
    }
    open var showsBookmarkButton = false { didSet { right() } }
    open var showsSearchResultsButton = false { didSet { right() } }
    open var isSearchResultsButtonSelected = false { didSet { found.isSelected = isSearchResultsButtonSelected } }
    /// What stands at the end of the field as long as nothing is in it.
    private func right() {
        let v = showsSearchResultsButton ? found : showsBookmarkButton ? book : nil
        (searchTextField.rightView, searchTextField.rightViewMode) = (v, v == nil ? .never : .always)
        searchTextField.setNeedsLayout()
        searchTextField.setNeedsDisplay()
    }
    var rightEnd: CGFloat { showsSearchResultsButton ? 8 : showsBookmarkButton ? 18 : 16 }
    open var scopeButtonTitles: [String]? {
        didSet {
            guard scopeButtonTitles != oldValue else { return }
            let was = max(0, scopes.selectedSegmentIndex)
            scopes.removeAllSegments()
            for (i, t) in (scopeButtonTitles ?? []).enumerated() { scopes.insertSegment(withTitle: t, at: i, animated: false) }
            scopes.selectedSegmentIndex = min(was, scopes.numberOfSegments - 1)
            shaped()
        }
    }
    private var picked = 0
    open var selectedScopeButtonIndex: Int { get { scopes.numberOfSegments > 0 ? scopes.selectedSegmentIndex : picked } set { picked = newValue; scopes.selectedSegmentIndex = newValue } }
    open var showsScopeBar = false { didSet { if showsScopeBar != oldValue { shaped() } } }
    open func setShowsScope(_ on: Bool, animated: Bool) { showsScopeBar = on }
    open func setScopeBarButtonTitleTextAttributes(_ a: [NSAttributedString.Key: Any]?, for s: UIControl.State) { scopes.setTitleTextAttributes(a, for: s) }
    open func scopeBarButtonTitleTextAttributes(for s: UIControl.State) -> [NSAttributedString.Key: Any]? { scopes.titleTextAttributes(for: s) }
    open func setScopeBarButtonBackgroundImage(_ i: UIImage?, for s: UIControl.State) { if i != nil { unready("the pictures of a search bar's scopes") } }
    open func setScopeBarButtonDividerImage(_ i: UIImage?, forLeftSegmentState l: UIControl.State, rightSegmentState r: UIControl.State) { if i != nil { unready("the pictures of a search bar's scopes") } }
    open func scopeBarButtonBackgroundImage(for s: UIControl.State) -> UIImage? { nil }
    open func scopeBarButtonDividerImage(forLeftSegmentState l: UIControl.State, rightSegmentState r: UIControl.State) -> UIImage? { nil }
    private func shaped() { invalidateIntrinsicContentSize(); setNeedsLayout(); setNeedsDisplay(); seeker?.reshaped() }

    // MARK: Where all is
    /// By itself; in a bar with a title; or nowhere, its field being at the bottom of the screen.
    enum Place { case own, bar, low }
    var place = Place.own { didSet { if place != oldValue { if oldValue == .low { addSubview(searchTextField); scopes.removeFromSuperview() }; if place == .low { frame.size.height = BarSize.field }; setNeedsLayout(); setNeedsDisplay() } } }
    /// Those of a field at the bottom are in the bar at the top.
    var lowScopes: UISegmentedControl? { place == .low && hasScopes ? scopes : nil }
    var hasScopes: Bool { showsScopeBar && scopes.numberOfSegments > 0 }
    /// In a bar: how much of the field's room there is, and how high the whole is.
    var open_: CGFloat = 54 { didSet { if open_ != oldValue { setNeedsLayout() } } }
    /// As high as it is in a bar
    var barHigh: CGFloat { BarSize.field + (hasScopes ? BarSize.scopes : 0) }
    /// What it leaves free at its sides where it stands for a title, for the buttons beside it
    var beside: (left: CGFloat, right: CGFloat)? { didSet { setNeedsLayout(); setNeedsDisplay() } }
    /// How high the field is by itself: with the size of the text
    private var tall: CGFloat { RowSizes(traitCollection).field }
    private var high: CGFloat { place == .bar ? barHigh : 20 + tall + (prompt == nil ? 0 : 34) + (hasScopes ? 47 : 0) }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: high) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: s.width, height: high) }
    open override func layoutSubviews() {
        super.layoutSubviews()
        guard place != .low else { return }
        if place == .own { searchTextField.fit(traitCollection) }
        let bar = place == .bar, side: CGFloat = bar ? 16 : 8, (left, right) = beside ?? (side, side), own = self.tall, top: CGFloat = bar ? 0 : seeker?.isSoughtInPlace == true ? 4 : prompt != nil ? 44 : hasScopes ? 10 : (bounds.height - own) / 2, w = bounds.width, tall = bar ? max(0, min(44, open_ - 10)) : own, m = searchFieldBackgroundPositionAdjustment
        if ends { if end.superview !== self { addSubview(end) }; end.alpha = 1; end.frame = mirrored(CGRect(x: w - right - 44, y: top, width: 44, height: 44)); end.isEnabled = bar || searchTextField.isEditing } else { end.removeFromSuperview(); end.frame = .zero }
        searchTextField.frame = mirrored(CGRect(x: left + m.horizontal, y: top + m.vertical, width: max(0, w - left - right - (ends ? 55 : 0)), height: tall))
        searchTextField.clear = max(0, min(1, (tall - 34) / 10))
        if hasScopes {
            if scopes.superview !== self { addSubview(scopes) }
            scopes.frame = CGRect(x: side, y: bar ? BarSize.field : top + own + 17, width: w - 2 * side, height: bar ? BarSize.scopes : 32)
        } else { scopes.removeFromSuperview() }
        if prompt != nil, !bar {
            if asks.superview !== self { addSubview(asks) }
            let s = asks.intrinsicContentSize
            asks.frame = CGRect(x: (w - 16 - s.width) / 2, y: 8, width: s.width, height: s.height)
        } else { asks.removeFromSuperview() }
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard place == .own, beside == nil else { return }
        if let i = backgroundImage { if i.size != .zero { i.write(into: list, in: bounds, tint: nil) }; return }
        guard searchBarStyle != .minimal else { return }
        let px = 1 / scale, line = traitCollection.userInterfaceStyle == .dark ? CGColor(red: 84 / 255, green: 84 / 255, blue: 88 / 255, alpha: 0.477) : CGColor(red: 60 / 255, green: 60 / 255, blue: 67 / 255, alpha: 0.113)
        if let c = barTintColor { list.fill(.rect(bounds), .color(Looks.ink(c, traitCollection))) }
        for y in hasScopes ? [0] : [0, bounds.height - px] { list.fill(.rect(CGRect(x: 0, y: y, width: bounds.width, height: px)), .color(line)) }
    }

    open override var part: AskedPart? {
        guard place == .own else { return nil }
        // What is behind it is a picture, and so is what is behind its scopes.
        let bed = AskedPiece(self, .image, bounds, in: [])
        return AskedPart(.other, hasScopes ? subviews.filter { $0 !== scopes } + [bed, AskedPiece(self, .image, CGRect(x: 0, y: bounds.height - 47, width: bounds.width, height: 47), in: []), scopes] : [bed, AskedPiece(self, .other, bounds, in: subviews)])
    }

    // MARK: What happens to it
    func mayBegin() -> Bool { delegate?.searchBarShouldBeginEditing(self) != false }
    func began() { if !isLow { end.isEnabled = true }; delegate?.searchBarTextDidBeginEditing(self); seeker?.begins(byHand: true) }
    func mayEnd() -> Bool { delegate?.searchBarShouldEndEditing(self) != false }
    func ended() { if place == .own { end.isEnabled = false }; delegate?.searchBarTextDidEndEditing(self) }
    func may(_ s: String, in r: NSRange) -> Bool { delegate?.searchBar(self, shouldChangeTextInRanges: [NSValue(range: r)], replacementText: s) != false }
    func changed() { delegate?.searchBar(self, textDidChange: text ?? ""); seeker?.typed() }
    /// The keys go with it in a search of a screen, and stay with a bar that is by itself.
    func searched() { delegate?.searchBarSearchButtonClicked(self); if seeker?.isActive == true { searchTextField.resignFirstResponder() } }
    func cancelled() { delegate?.searchBarCancelButtonClicked(self); seeker?.ends() }
    private var isLow: Bool { place == .low }
    open override var canBecomeFirstResponder: Bool { searchTextField.canBecomeFirstResponder }
    @discardableResult open override func becomeFirstResponder() -> Bool { searchTextField.becomeFirstResponder() }
    @discardableResult open override func resignFirstResponder() -> Bool { searchTextField.resignFirstResponder() }
    open override var isFirstResponder: Bool { searchTextField.isFirstResponder }

    open var autocapitalizationType: UITextAutocapitalizationType { get { searchTextField.autocapitalizationType } set { searchTextField.autocapitalizationType = newValue } }
    open var autocorrectionType: UITextAutocorrectionType { get { searchTextField.autocorrectionType } set { searchTextField.autocorrectionType = newValue } }
    open var spellCheckingType: UITextSpellCheckingType { get { searchTextField.spellCheckingType } set { searchTextField.spellCheckingType = newValue } }
    open var smartQuotesType: UITextSmartQuotesType { get { searchTextField.smartQuotesType } set { searchTextField.smartQuotesType = newValue } }
    open var smartDashesType: UITextSmartDashesType { get { searchTextField.smartDashesType } set { searchTextField.smartDashesType = newValue } }
    open var smartInsertDeleteType: UITextSmartInsertDeleteType { get { searchTextField.smartInsertDeleteType } set { searchTextField.smartInsertDeleteType = newValue } }
    open var keyboardType: UIKeyboardType { get { searchTextField.keyboardType } set { searchTextField.keyboardType = newValue } }
    open var keyboardAppearance: UIKeyboardAppearance { get { searchTextField.keyboardAppearance } set { searchTextField.keyboardAppearance = newValue } }
    open var returnKeyType: UIReturnKeyType { get { searchTextField.returnKeyType } set { searchTextField.returnKeyType = newValue } }
    open var enablesReturnKeyAutomatically: Bool { get { searchTextField.enablesReturnKeyAutomatically } set { searchTextField.enablesReturnKeyAutomatically = newValue } }
    open var isSecureTextEntry: Bool { get { searchTextField.isSecureTextEntry } set { searchTextField.isSecureTextEntry = newValue } }
    open var textContentType: UITextContentType! { get { searchTextField.textContentType } set { searchTextField.textContentType = newValue } }
}

/// The field at the bottom of the screen, on glass of its own, with what ends the search.
final class LowSeat: UIView {
    let bar: UISearchBar
    init(_ b: UISearchBar) { bar = b; super.init(frame: .zero) }
    required init?(coder: NSCoder) { nil }
    override func layoutSubviews() {
        super.layoutSubviews()
        guard bar.place == .low else { return }
        let f = bar.searchTextField, sought = bar.showsCancelButton, h = bounds.height, inTabs = bar.seeker?.isInTabs == true, high = inTabs ? h : 28
        if f.superview !== self { addSubview(f) }
        f.bed = .none
        f.clear = 1
        f.frame = mirrored(CGRect(x: 0, y: (h - high) / 2, width: bounds.width - (sought ? h + (inTabs ? 8 : 12) : 0), height: high))
        if sought {
            let end = mirrored(CGRect(x: bounds.width - h, y: 0, width: h, height: h))
            if bar.end.superview !== self { bar.end.frame = end; addSubview(bar.end) }
            (bar.end.name, bar.end.isEnabled, bar.end.alpha) = ("close", true, 1)
            bar.end.accessibilityLabel = inTabs ? String(system: "Close") : nil
            bar.end.frame = end
        } else { bar.end.removeFromSuperview() }
        setNeedsDisplay()
    }
    private var pill: CGRect { CGRect(x: bar.searchTextField.frame.minX, y: 0, width: bar.searchTextField.frame.width, height: bounds.height) }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { Looks.glass(into: list, Looks.capsule(pill), dark: traitCollection.userInterfaceStyle == .dark) }
    /// All of the glass leads to the field.
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let v = super.hitTest(p, with: event); return v === self ? pill.contains(p) ? bar.searchTextField : nil : v }
    override var part: AskedPart? {
        let f = bar.searchTextField
        if bar.seeker?.isInTabs == true {
            func box(_ r: CGRect, _ one: NSObject) -> NSObject { AskedPiece(self, .other, r, in: [AskedPiece(self, .other, r, in: []), AskedPiece(self, .other, r, in: []), one]) }
            return AskedPart(.other, [box(pill, f)] + (bar.end.superview === self ? [box(bar.end.frame, bar.end)] : []))
        }
        var all: [NSObject] = [AskedPiece(self, .other, pill, in: [AskedPiece(self, .other, pill, in: [AskedPiece(self, .other, f.frame, in: [f])])])]
        if bar.end.superview === self { let e = bar.end.frame, i = e.insetBy(dx: 5, dy: 5); all.append(AskedPiece(self, .other, e, in: [AskedPiece(self, .other, e, in: [AskedPiece(self, .other, i, in: [AskedPiece(self, .other, i, in: [bar.end])])])])) }
        return AskedPart(.other, all, frame: convert(CGRect(x: 0, y: 0, width: 0, height: 0), to: nil))
    }
}

// MARK: Who searches

@MainActor @preconcurrency public protocol UISearchResultsUpdating: NSObjectProtocol {
    func updateSearchResults(for c: UISearchController)
    func updateSearchResults(for c: UISearchController, selecting s: any UISearchSuggestion)
}
extension UISearchResultsUpdating { public func updateSearchResults(for c: UISearchController, selecting s: any UISearchSuggestion) {} }
@MainActor @preconcurrency public protocol UISearchControllerDelegate: NSObjectProtocol {
    func willPresentSearchController(_ c: UISearchController)
    func didPresentSearchController(_ c: UISearchController)
    func willDismissSearchController(_ c: UISearchController)
    func didDismissSearchController(_ c: UISearchController)
    func presentSearchController(_ c: UISearchController)
    func searchController(_ c: UISearchController, willChangeTo p: UINavigationItem.SearchBarPlacement)
    func searchController(_ c: UISearchController, didChangeFrom p: UINavigationItem.SearchBarPlacement)
}
extension UISearchControllerDelegate {
    public func willPresentSearchController(_ c: UISearchController) {}
    public func didPresentSearchController(_ c: UISearchController) {}
    public func willDismissSearchController(_ c: UISearchController) {}
    public func didDismissSearchController(_ c: UISearchController) {}
    public func presentSearchController(_ c: UISearchController) {}
    public func searchController(_ c: UISearchController, willChangeTo p: UINavigationItem.SearchBarPlacement) {}
    public func searchController(_ c: UISearchController, didChangeFrom p: UINavigationItem.SearchBarPlacement) {}
}
@MainActor @preconcurrency open class UISearchController: UIViewController {
    @_foreign public nonisolated enum ScopeBarActivation: Int, Sendable { case automatic, manual, onTextEntry, onSearchActivation }
    public init(searchResultsController c: UIViewController?) { searchResultsController = c; super.init(nibName: nil, bundle: nil); sets() }
    public override init(nibName: String?, bundle: Bundle?) { searchResultsController = nil; super.init(nibName: nibName, bundle: bundle); sets() }
    public required init?(coder: NSCoder) { unready("a search controller out of a storyboard") }
    private func sets() { modalPresentationStyle = .custom; searchBar.seeker = self; searchBar.frame.size = CGSize(width: UIScreen.main.bounds.width, height: 64); searchBar.placeholder = String(system: "Search") }
    public let searchBar = UISearchBar()
    public let searchResultsController: UIViewController?
    open weak var searchResultsUpdater: (any UISearchResultsUpdating)?
    open weak var delegate: (any UISearchControllerDelegate)?
    open var obscuresBackgroundDuringPresentation = false, hidesNavigationBarDuringPresentation = true, automaticallyShowsCancelButton = true
    open var automaticallyShowsSearchResultsController = true
    open var automaticallyShowsScopeBar = true { didSet { scopeBarActivation = automaticallyShowsScopeBar ? .automatic : .manual } }
    open var showsSearchResultsController = false { didSet { automaticallyShowsSearchResultsController = false; shows() } }
    open var scopeBarActivation = ScopeBarActivation.automatic
    open var ignoresSearchSuggestionsForSearchBarPlacementStacked = false { didSet { shows() } }
    /// They are over what is found, until one is taken or there are none.
    open var searchSuggestions: [any UISearchSuggestion]? { didSet { taken = nil; hints.all = searchSuggestions ?? []; shows() } }
    private lazy var hints = Hints { [weak self] s in self?.takes(s) }
    /// What was written when one was taken: there are none until somebody writes on.
    private var taken: String?
    private func takes(_ s: any UISearchSuggestion) {
        searchResultsUpdater?.updateSearchResults(for: self, selecting: s)
        taken = searchBar.text ?? ""
        shows()
    }
    open var searchBarPlacement: UINavigationItem.SearchBarPlacement { item?.searchBarPlacement ?? .stacked }

    private(set) lazy var seat = LowSeat(searchBar)
    /// It has the place of the row of tabs that it is in.
    var isInTabs: Bool { item?.owner?.tabBarController?.sought === self }
    /// Whose navigation item it is, if any's.
    weak var item: UINavigationItem?
    private var on = false
    /// The tabs that it is one of go back to the one before.
    var whenOver: ((UISearchController) -> Void)?
    open var isActive: Bool { get { on } set { if newValue { begins(byHand: false) } else { ends() } } }
    /// The screen that it is searched in
    private var home: UIViewController? { item?.owner ?? sequence(first: searchBar as UIResponder, next: \.next).lazy.compactMap { $0 as? UIViewController }.first { _ in true } }
    private var isMoving: Bool { home?.viewIfLoaded?.window?.isHidden == false && UIView.areAnimationsEnabled }
    private func moves(_ change: () -> Void, _ after: @escaping () -> Void) {
        guard isMoving else { change(); return after() }
        let all = (home?.navigationController ?? home)!.view!
        all.layoutIfNeeded()
        // As the keys come.
        UIView.animate(springDuration: 0.344, bounce: 0, animations: { change(); all.layoutIfNeeded() }) { _ in after() }
    }
    func begins(byHand: Bool) {
        if on, byHand { return updates() }
        guard !on else { return }
        delegate?.presentSearchController(self)
        delegate?.willPresentSearchController(self)
        on = true
        let there = enters()
        // The first time it is asked before there are scopes.
        updates()
        moves { dresses() } _: { [weak self] in there(); guard let self, on else { return }; delegate?.didPresentSearchController(self) }
    }
    func ends(atOnce: Bool = false, _ completion: (() -> Void)? = nil) {
        guard on else { completion?(); return }
        // Measured: a tab that was only for this goes first.
        if let back = whenOver { whenOver = nil; back(self) }
        guard on else { completion?(); return }
        on = false
        delegate?.willDismissSearchController(self)
        searchBar.searchTextField.clean()
        // So often does Apple's say it.
        if !atOnce { for _ in 0..<(searchBar.place == .low ? 3 : 2) { updates() } }
        let gone = parts(isMoving)
        moves { _ = searchBar.searchTextField.resignFirstResponder(); updates(); dresses() } _: { [weak self] in
            if let self, !on {
                viewIfLoaded?.removeFromSuperview()
                gone()
                if home?.seeks === self { home?.seeks = nil }
                delegate?.didDismissSearchController(self)
            }
            completion?()
        }
    }
    func updates() { searchResultsUpdater?.updateSearchResults(for: self); if on { shows() } }
    func typed() { if scopeBarActivation != .manual { scopes() }; updates() }
    /// What the field is in may have another height.
    func reshaped() { item?.changed() }
    private func scopes() {
        guard scopeBarActivation != .manual, searchBar.scopeButtonTitles?.isEmpty == false else { return }
        // Once there they stay until the search ends, whatever is erased.
        let now = on && (searchBar.showsScopeBar || scopeBarActivation == .onSearchActivation || searchBar.text?.isEmpty == false)
        if searchBar.showsScopeBar != now { searchBar.showsScopeBar = now }
    }
    private func dresses() {
        if automaticallyShowsCancelButton { searchBar.setShowsCancelButton(on, animated: false) }
        scopes()
        shows()
        item?.changed()
        home?.navigationController?.toolbar.changed()
        if item == nil, hidesNavigationBarDuringPresentation, let n = home?.navigationController { n.navigationBar.isSought = on; n.viewIfLoaded?.setNeedsLayout() }
        searchBar.setNeedsLayout()
    }

    // MARK: What is found
    private final class Veil: UIControl {
        var shades = false
        override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let v = super.hitTest(p, with: event); return v === self && !shades ? nil : v }
        override var part: AskedPart? { AskedPart(.other, subviews) }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { Asked.isOn && shades ? (String(system: "Activate to dismiss"), nil, []) : nil }
    }
    open override func loadView() { let v = Veil(frame: UIScreen.main.bounds); v.addAction(UIAction { [weak self] _ in self?.ends() }, for: .touchUpInside); view = v }
    /// It is over the screen that is searched, under its bars, as one that is presented there. What is found is in it from the beginning.
    private func enters() -> () -> Void {
        guard let home, let over = home.navigationController.map({ $0.seat(of: home) }) ?? home.viewIfLoaded else { return {} }
        home.seeks = self
        let found = searchResultsController
        if let found, found.parent !== self { takesIn(found); found.moving = true }
        func lies() {
            view.frame = over.bounds
            view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            if let found, found.view.superview !== view { found.view.frame = view.bounds; found.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(found.view) }
            shows()
            over.addSubview(view)
        }
        guard over.window != nil else { lies(); found?.moved(); return {} }
        return coming(isMoving, enters: lies)
    }
    /// Another screen comes over the one that is searched, and goes again.
    func goes() { guard on else { return }; let gone = parts(false); viewIfLoaded?.removeFromSuperview(); gone() }
    func isBack() { if on { enters()() } }
    /// As long as nothing is typed it is a shade at most, and then what was found.
    private func shows() {
        guard let v = viewIfLoaded as? Veil else { return }
        let sees = on && searchResultsController != nil && (automaticallyShowsSearchResultsController ? searchBar.text?.isEmpty == false : showsSearchResultsController)
        v.shades = on && obscuresBackgroundDuringPresentation
        if taken != nil, taken != searchBar.text { taken = nil }
        let hinted = on && !hints.all.isEmpty && taken == nil && !(ignoresSearchSuggestionsForSearchBarPlacementStacked && searchBarPlacement == .stacked)
        if hinted { hints.frame = v.bounds; hints.autoresizingMask = [.flexibleWidth, .flexibleHeight]; v.addSubview(hints) } else { hints.removeFromSuperview() }
        v.isHidden = !sees && !v.shades && !hinted
        searchResultsController?.viewIfLoaded?.isHidden = !sees
    }
    /// Its bar is in the page, and the bar over that is away.
    var isSoughtInPlace: Bool { on && item == nil && hidesNavigationBarDuringPresentation }
    open override var presentingViewController: UIViewController? { home.flatMap { $0.seeks === self ? $0 : nil } ?? super.presentingViewController }
}
