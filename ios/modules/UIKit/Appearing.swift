import CoreGraphics

// What an app says once of all views of a kind: `UINavigationBar.appearance().tintColor = .red`. What it is given is a view that is never shown.
// Each view of that kind takes over what was changed in it as it comes into a window, if nobody said anything else to that view itself.

@MainActor @preconcurrency public protocol UIAppearanceContainer: NSObjectProtocol {}
@MainActor @preconcurrency public protocol UIAppearance: NSObjectProtocol {
    static func appearance() -> Self
    static func appearance(whenContainedInInstancesOf kinds: [any UIAppearanceContainer.Type]) -> Self
    static func appearance(for t: UITraitCollection) -> Self
    static func appearance(for t: UITraitCollection, whenContainedInInstancesOf kinds: [any UIAppearanceContainer.Type]) -> Self
}
extension UIView: UIAppearance, UIAppearanceContainer {
    public static func appearance() -> Self { Stamps.of(self, [], nil) as! Self }
    public static func appearance(whenContainedInInstancesOf kinds: [any UIAppearanceContainer.Type]) -> Self { Stamps.of(self, kinds, nil) as! Self }
    public static func appearance(for t: UITraitCollection) -> Self { Stamps.of(self, [], t) as! Self }
    public static func appearance(for t: UITraitCollection, whenContainedInInstancesOf kinds: [any UIAppearanceContainer.Type]) -> Self { Stamps.of(self, kinds, t) as! Self }
}
extension UIViewController: UIAppearanceContainer {}
extension UIPresentationController: UIAppearanceContainer {}

@_spi(Modules) @MainActor public enum Stamps {
    private final class Stamp {
        let kind: UIView.Type, within: [any UIAppearanceContainer.Type], traits: UITraitCollection?, view: UIView, depth: Int
        init(_ k: UIView.Type, _ w: [any UIAppearanceContainer.Type], _ t: UITraitCollection?) {
            (kind, within, traits, view) = (k, w, t, k.init(frame: .zero))
            var n = 0, m: Mirror? = Mirror(reflecting: view)
            while let one = m { n += 1; m = one.superclassMirror }
            depth = n
        }
        /// Whether it speaks of a view: of its kind, and in what it names, from the inside out
        func fits(_ v: UIView) -> Bool {
            guard v.isKind(of: kind) else { return false }
            if let traits, !v.traitCollection.containsTraits(in: traits) { return false }
            var left = within[...], at: UIResponder? = v.next
            while let next = left.first, let one = at { if (one as? NSObject)?.isKind(of: next as! AnyClass) == true { left = left.dropFirst() }; at = one.next }
            return left.isEmpty
        }
    }
    private static var all: [Stamp] = [], plain: [ObjectIdentifier: UIView] = [:]
    /// The first of a kind is as all of it are that nobody spoke of.
    private static func fresh(_ k: UIView.Type) -> UIView { if let v = plain[ObjectIdentifier(k)] { return v }; let v = k.init(frame: .zero); plain[ObjectIdentifier(k)] = v; return v }
    static func of(_ k: UIView.Type, _ w: [any UIAppearanceContainer.Type], _ t: UITraitCollection?) -> UIView {
        if let one = all.first(where: { s in s.kind == k && s.traits == t && s.within.count == w.count && zip(s.within, w).allSatisfy { ObjectIdentifier($0) == ObjectIdentifier($1) } }) { return one.view }
        let one = Stamp(k, w, t)
        all.append(one)
        // What is said of a narrower kind, or of a narrower place, counts for more.
        all = all.enumerated().sorted { ($0.element.depth, $0.element.within.count, $0.offset) < ($1.element.depth, $1.element.within.count, $1.offset) }.map(\.element)
        return one.view
    }
    static func press(_ v: UIView) {
        guard !all.isEmpty else { return }
        for s in all where s.fits(v) { let f = fresh(s.kind); for (i, one) in looks.enumerated() { one(i, s.view, f, v) }; own(s.view, f, v) }
    }
    /// What a kind that is drawn by somebody else was given for all of its kind, wherever they are
    public static func said<V: UIView>(_ k: V.Type) -> V? { all.last { $0.kind == k && $0.within.isEmpty && $0.traits == nil }?.view as? V }

    /// A colour that an app gave to all of a kind, for SwiftUI's controls, which aren't views but look as these do at Apple's
    public static func ink<V: UIView>(_ k: KeyPath<V, UIColor?>, _ t: UITraitCollection) -> CGColor? {
        guard let v = said(V.self), let c = v[keyPath: k], !same(c, (fresh(V.self) as? V)?[keyPath: k]) else { return nil }
        return Looks.ink(c, t)
    }
    /// The words of what is beside each other to choose from. They are labels too.
    public static func segment(on: Bool, _ t: UITraitCollection) -> CGColor? {
        let c = said(UISegmentedControl.self), a = on ? c?.titleTextAttributes(for: .selected) ?? c?.titleTextAttributes(for: .normal) : c?.titleTextAttributes(for: .normal)
        return (a?[.foregroundColor] as? UIColor).map { Looks.ink($0, t) } ?? ink(\UILabel.textColor, t)
    }
    /// The tab that shows takes the colour of its picture for its words too; what is said of the others counts for nothing there.
    public static func tab(_ t: UITraitCollection) -> CGColor? {
        guard let b = said(UITabBar.self) else { return nil }
        return (b.scrollEdgeAppearance ?? b.standardAppearance).stackedLayoutAppearance.selected.iconColor.map { Looks.ink($0, t) } ?? ink(\UITabBar.tintColor, t)
    }

    static func same(_ a: Any?, _ b: Any?) -> Bool {
        guard let a = open(a), let b = open(b) else { return open(a) == nil && open(b) == nil }
        if let a = a as? NSObject, let b = b as? NSObject { return a === b || a.isEqual(b) }
        if let a = a as? [NSAttributedString.Key: Any], let b = b as? [NSAttributedString.Key: Any] { return a.count == b.count && a.allSatisfy { same($0.value, b[$0.key]) } }
        if let a = a as? AnyHashable, let b = b as? AnyHashable { return a == b }
        return false
    }
    private static func open(_ v: Any?) -> Any? { guard let v else { return nil }; let m = Mirror(reflecting: v); return m.displayStyle == .optional ? m.children.first.flatMap { open($0.value) } : v }

    private typealias Look = (Int, UIView, UIView, UIView) -> Void
    private static func one<V: UIView, T>(_ k: ReferenceWritableKeyPath<V, T>) -> Look { two(V.self, { (v: V) -> T in v[keyPath: k] }, { (v: V, x: T) -> Void in v[keyPath: k] = x }) }
    private static func two<V: UIView, T>(_ kind: V.Type, _ get: @escaping (V) -> T, _ set: @escaping (V, T) -> Void) -> Look {
        { i, s, f, v in
            guard let s = s as? V, let f = f as? V, let v = v as? V else { return }
            let new = get(s), none = get(f)
            guard !same(new, none) else { return }
            let now = get(v)
            guard same(now, none) || v.rare?.stamped[i].map({ same(now, $0) }) == true else { return }
            set(v, new)
            if v.rare == nil { v.rare = Rare() }
            v.rare!.stamped[i] = new
        }
    }
    /// What an app's own kind has besides, by the names that are known outside of Swift: what it keeps, and what it only says through others,
    /// as `@objc dynamic var ink: UIColor? { get { label.textColor } set { label.textColor = newValue } }`.
    private static func own(_ s: UIView, _ f: UIView, _ v: UIView) {
        func one(_ name: String, _ new: Any?, _ none: Any?) {
            guard !same(new, none) else { return }
            let now = v.value(forKey: name)
            guard same(now, none) || v.rare?.named[name].map({ same(now, $0) }) == true else { return }
            v.setValue(open(new), forKey: name)
            if v.rare == nil { v.rare = Rare() }
            v.rare!.named[name] = .some(new)
        }
        let names = Set(_written(s))
        for name in names { one(name, s.value(forKey: name), f.value(forKey: name)) }
        var m: Mirror? = Mirror(reflecting: s), n: Mirror? = Mirror(reflecting: f)
        while let a = m, let b = n, let kind = a.subjectType as? AnyClass, !String(reflecting: kind).hasPrefix("UIKit.") {
            for (x, y) in zip(a.children, b.children) { if let name = x.label, !names.contains(name), v.responds(to: Selector(name)) { one(name, x.value, y.value) } }
            (m, n) = (a.superclassMirror, b.superclassMirror)
        }
    }
    /// What holds for some traits alone is asked anew when they are others.
    static func turned(_ v: UIView) { if all.contains(where: { $0.traits != nil }), v.window != nil { press(v) } }
    private static let states: [UIControl.State] = [.normal, .highlighted, .disabled, .selected]
    private static let looks: [Look] = [
        one(\UIView.backgroundColor), two(UIView.self, { (v: UIView) -> UIColor? in v.givenTint }, { (v: UIView, c: UIColor?) -> Void in v.tintColor = c }), one(\UIView.semanticContentAttribute), one(\UIView.overrideUserInterfaceStyle), one(\UIView.isExclusiveTouch), one(\UIView.alpha), one(\UIView.isHidden), one(\UIView.isUserInteractionEnabled), one(\UIView.tintAdjustmentMode),
        one(\UILabel.font), two(UILabel.self, { (l: UILabel) -> UIColor? in l.textColor }, { (l: UILabel, c: UIColor?) -> Void in if !l.isOfCell { l.textColor = c } }), one(\UILabel.textAlignment), one(\UILabel.numberOfLines), one(\UILabel.adjustsFontSizeToFitWidth), one(\UILabel.minimumScaleFactor), one(\UILabel.shadowColor), one(\UILabel.shadowOffset), one(\UILabel.highlightedTextColor), one(\UILabel.adjustsFontForContentSizeCategory),
        one(\UIScrollView.bounces), one(\UIScrollView.alwaysBounceVertical), one(\UIScrollView.keyboardDismissMode), one(\UIScrollView.showsVerticalScrollIndicator), one(\UIScrollView.showsHorizontalScrollIndicator), one(\UIScrollView.isPagingEnabled), one(\UIScrollView.isScrollEnabled), one(\UIScrollView.delaysContentTouches), one(\UIScrollView.contentInsetAdjustmentBehavior), one(\UIScrollView.indicatorStyle), one(\UIScrollView.scrollsToTop), one(\UIScrollView.contentInset),
        one(\UITableView.separatorColor), one(\UITableView.separatorStyle), one(\UITableView.separatorInset), one(\UITableView.sectionHeaderTopPadding), one(\UITableView.rowHeight), one(\UITableView.sectionHeaderHeight), one(\UITableView.sectionFooterHeight), one(\UITableView.tableFooterView), one(\UITableView.tableHeaderView), one(\UITableView.allowsSelection), one(\UITableView.estimatedRowHeight),
        one(\UITableViewCell.selectionStyle), one(\UITableViewCell.separatorInset), one(\UITableViewCell.accessoryType),
        one(\UITextField.font), one(\UITextField.textColor), one(\UITextField.borderStyle), one(\UITextField.clearButtonMode), one(\UITextField.keyboardAppearance), one(\UITextField.textAlignment),
        one(\UITextView.font), one(\UITextView.textColor), one(\UITextView.textContainerInset), one(\UITextView.keyboardAppearance), one(\UITextView.linkTextAttributes),
        one(\UISwitch.onTintColor), one(\UISwitch.thumbTintColor), one(\UISlider.minimumTrackTintColor), one(\UISlider.maximumTrackTintColor), one(\UISlider.thumbTintColor), one(\UIProgressView.progressTintColor), one(\UIProgressView.trackTintColor),
        one(\UIPageControl.pageIndicatorTintColor), one(\UIPageControl.currentPageIndicatorTintColor), one(\UIActivityIndicatorView.color), one(\UIActivityIndicatorView.style), one(\UISegmentedControl.selectedSegmentTintColor),
        one(\UINavigationBar.standardAppearance), one(\UINavigationBar.scrollEdgeAppearance), one(\UINavigationBar.compactAppearance), one(\UINavigationBar.prefersLargeTitles), one(\UINavigationBar.titleTextAttributes), one(\UINavigationBar.largeTitleTextAttributes), one(\UINavigationBar.barTintColor), one(\UINavigationBar.isTranslucent),
        one(\UIToolbar.standardAppearance), one(\UIToolbar.scrollEdgeAppearance), one(\UIToolbar.barTintColor), one(\UIToolbar.isTranslucent),
        one(\UITabBar.standardAppearance), one(\UITabBar.scrollEdgeAppearance), one(\UITabBar.barTintColor), one(\UITabBar.isTranslucent), one(\UITabBar.unselectedItemTintColor),
        one(\UISearchBar.searchBarStyle), one(\UISearchBar.barTintColor), one(\UIVisualEffectView.effect),
    ] + states.flatMap { s -> [Look] in [
        two(UIButton.self, { (b: UIButton) -> UIColor? in b.titleColor(for: s) }, { (b: UIButton, c: UIColor?) -> Void in b.setTitleColor(c, for: s) }), two(UIButton.self, { (b: UIButton) -> UIImage? in b.backgroundImage(for: s) }, { (b: UIButton, i: UIImage?) -> Void in b.setBackgroundImage(i, for: s) }),
        two(UISegmentedControl.self, { (c: UISegmentedControl) -> [NSAttributedString.Key: Any]? in c.titleTextAttributes(for: s) }, { (c: UISegmentedControl, a: [NSAttributedString.Key: Any]?) -> Void in c.setTitleTextAttributes(a, for: s) }),
    ] }
}
