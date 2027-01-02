@_spi(Modules) import Foundation
import CoreGraphics

// What the items of bars can say besides their words, pictures and places: badges, groups, subtitles, looks for each state, and what an app says once of all of them.

// MARK: How a bar looks

@MainActor @preconcurrency public final class UIBarButtonItemStateAppearance: NSObject {
    public var titleTextAttributes: [NSAttributedString.Key: Any] = [:], titlePositionAdjustment = UIOffset.zero, backgroundImage: UIImage?, backgroundImagePositionAdjustment = UIOffset.zero
    override init() { super.init() }
    public override func isEqual(_ o: Any?) -> Bool { guard let o = o as? UIBarButtonItemStateAppearance else { return false }; return o === self || Stamps.same(o.titleTextAttributes, titleTextAttributes) && o.titlePositionAdjustment == titlePositionAdjustment && o.backgroundImage === backgroundImage && o.backgroundImagePositionAdjustment == backgroundImagePositionAdjustment }
    func take(_ o: UIBarButtonItemStateAppearance) { (titleTextAttributes, titlePositionAdjustment, backgroundImage, backgroundImagePositionAdjustment) = (o.titleTextAttributes, o.titlePositionAdjustment, o.backgroundImage, o.backgroundImagePositionAdjustment) }
}
@MainActor @preconcurrency open class UIBarButtonItemAppearance: NSObject, NSCopying {
    public required init(coder: NSCoder) { unready("how the buttons of a bar look out of an archive") }
    public let normal = UIBarButtonItemStateAppearance(), highlighted = UIBarButtonItemStateAppearance(), disabled = UIBarButtonItemStateAppearance(), focused = UIBarButtonItemStateAppearance()
    public init(style: UIBarButtonItem.Style = .plain) { super.init() }
    public override convenience init() { self.init(style: .plain) }
    open func configureWithDefault(for style: UIBarButtonItem.Style) { let new = UIBarButtonItemAppearance(style: style); for (a, b) in zip(all, new.all) { a.take(b) } }
    private var all: [UIBarButtonItemStateAppearance] { [normal, highlighted, disabled, focused] }
    public nonisolated func copy(with zone: NSZone?) -> Any { MainActor.assumeIsolated { let new = UIBarButtonItemAppearance(style: .plain); for (a, b) in zip(new.all, all) { a.take(b) }; return new } }
    open override func isEqual(_ o: Any?) -> Bool { (o as? UIBarButtonItemAppearance).map { o in zip(all, o.all).allSatisfy { $0.isEqual($1) } } == true }
    /// What isn't said for a state is as it is for all of them.
    func of(_ s: UIControl.State) -> [UIBarButtonItemStateAppearance] { s.contains(.disabled) ? [disabled, normal] : s.contains(.highlighted) ? [highlighted, normal] : [normal] }
}

// MARK: What a button in a bar says besides

extension UIBarButtonItem {
    /// A mark at the corner of a button
    public struct Badge: Equatable, Sendable {
        enum Kind: Equatable { case count(Int), words(String), dot }
        let kind: Kind
        public var backgroundColor: UIColor?, foregroundColor: UIColor?, font: UIFont?
        public static func count(_ n: Int) -> Badge { Badge(kind: .count(n)) }
        public static func string(_ s: String) -> Badge { Badge(kind: .words(s)) }
        public static func indicator() -> Badge { Badge(kind: .dot) }
        public var stringValue: String? { switch kind { case .count(let n): n.formatted(); case .words(let s): s; case .dot: nil } }
        /// A voice says how many of what.
        var said: String { switch kind { case .count(let n): String(system: "{0} items", one: "{0} item", n); case .words(let s): s; case .dot: String(system: "New items") } }
    }
    /// What few of them say
    final class More {
        var badge: Badge?, possible: Set<String>?, selected = false, turns = false, order = UIContextMenuConfiguration.ElementOrder.automatic, name: String?, bare = false, shares = true, moves = true, priority = UIBarButtonItemVisibilityPriority.standard, axis = AxisBehavior.automatic
        var grounds: [[Int]: UIImage] = [:], shifts: [Int: UIOffset] = [:], lifts: [Int: CGFloat] = [:], backGrounds: [[Int]: UIImage] = [:], backShifts: [Int: UIOffset] = [:], backLifts: [Int: CGFloat] = [:]
        weak var group: UIBarButtonItemGroup?
    }
    private var own: More { if more == nil { more = More() }; return more! }
    func says<T: Equatable>(_ k: ReferenceWritableKeyPath<More, T>, _ v: T) { if own[keyPath: k] != v { own[keyPath: k] = v; changed() } }
    public var badge: Badge? { get { more?.badge } set { says(\.badge, newValue) } }
    /// Any of these fit in it, so that it doesn't change its width as its words change.
    public var possibleTitles: Set<String>? { get { more?.possible } set { says(\.possible, newValue) } }
    public var isSelected: Bool { get { more?.selected ?? false } set { says(\.selected, newValue) } }
    public var changesSelectionAsPrimaryAction: Bool { get { more?.turns ?? false } set { says(\.turns, newValue) } }
    public var preferredMenuElementOrder: UIContextMenuConfiguration.ElementOrder { get { more?.order ?? .automatic } set { says(\.order, newValue) } }
    /// The same button on another screen goes over into this one.
    public var identifier: String? { get { more?.name } set { says(\.name, newValue) } }
    /// It lies on no glass.
    public var hidesSharedBackground: Bool { get { more?.bare ?? false } set { says(\.bare, newValue) } }
    /// It may lie on one piece of glass with those beside it.
    public var sharesBackground: Bool { get { more?.shares ?? true } set { says(\.shares, newValue) } }
    public var isSymbolAnimationEnabled: Bool { get { more?.moves ?? true } set { says(\.moves, newValue) } }

    public func setBackgroundImage(_ i: UIImage?, for s: UIControl.State, barMetrics m: UIBarMetrics) { own.grounds[[Int(s.rawValue), m.rawValue]] = i; changed() }
    public func setBackgroundImage(_ i: UIImage?, for s: UIControl.State, style: Style, barMetrics m: UIBarMetrics) { own.grounds[[Int(s.rawValue), m.rawValue, style.rawValue]] = i; changed() }
    public func backgroundImage(for s: UIControl.State, barMetrics m: UIBarMetrics) -> UIImage? { more?.grounds[[Int(s.rawValue), m.rawValue]] }
    public func backgroundImage(for s: UIControl.State, style: Style, barMetrics m: UIBarMetrics) -> UIImage? { more?.grounds[[Int(s.rawValue), m.rawValue, style.rawValue]] ?? backgroundImage(for: s, barMetrics: m) }
    public func setBackgroundVerticalPositionAdjustment(_ y: CGFloat, for m: UIBarMetrics) { own.lifts[m.rawValue] = y; changed() }
    public func backgroundVerticalPositionAdjustment(for m: UIBarMetrics) -> CGFloat { more?.lifts[m.rawValue] ?? 0 }
    public func setTitlePositionAdjustment(_ o: UIOffset, for m: UIBarMetrics) { own.shifts[m.rawValue] = o; changed() }
    public func titlePositionAdjustment(for m: UIBarMetrics) -> UIOffset { more?.shifts[m.rawValue] ?? .zero }
    public func setBackButtonBackgroundImage(_ i: UIImage?, for s: UIControl.State, barMetrics m: UIBarMetrics) { own.backGrounds[[Int(s.rawValue), m.rawValue]] = i; changed() }
    public func backButtonBackgroundImage(for s: UIControl.State, barMetrics m: UIBarMetrics) -> UIImage? { more?.backGrounds[[Int(s.rawValue), m.rawValue]] }
    public func setBackButtonTitlePositionAdjustment(_ o: UIOffset, for m: UIBarMetrics) { own.backShifts[m.rawValue] = o; changed() }
    public func backButtonTitlePositionAdjustment(for m: UIBarMetrics) -> UIOffset { more?.backShifts[m.rawValue] ?? .zero }
    public func setBackButtonBackgroundVerticalPositionAdjustment(_ y: CGFloat, for m: UIBarMetrics) { own.backLifts[m.rawValue] = y; changed() }
    public func backButtonBackgroundVerticalPositionAdjustment(for m: UIBarMetrics) -> CGFloat { more?.backLifts[m.rawValue] ?? 0 }

    public internal(set) var buttonGroup: UIBarButtonItemGroup? { get { more?.group } set { own.group = newValue } }
    public func creatingFixedGroup() -> UIBarButtonItemGroup { .fixedGroup(items: [self]) }
    public func creatingMovableGroup(customizationIdentifier s: String) -> UIBarButtonItemGroup { .movableGroup(customizationIdentifier: s, items: [self]) }
    public func creatingOptionalGroup(customizationIdentifier s: String, isInDefaultCustomization on: Bool = true) -> UIBarButtonItemGroup { .optionalGroup(customizationIdentifier: s, isInDefaultCustomization: on, items: [self]) }
    /// What it is in a menu of those that have no room
    public var menuRepresentation: UIMenuElement? { get { stands ?? menu ?? primaryAction ?? UIAction(title: title ?? "", image: image, attributes: isEnabled ? [] : .disabled) { [weak self] _ in self?.fires() } } set { stands = newValue } }
    func fires() { if let primaryAction { primaryAction.from = self; primaryAction.handler(primaryAction) }; if let action { UIApplication.shared.sendAction(action, to: target, from: self, for: nil) } }
}

/// Buttons that stay together
@MainActor @preconcurrency public final class UIBarButtonItemGroup: NSObject {
    public init?(coder: NSCoder) { unready("a group of buttons out of an archive") }
    public var barButtonItems: [UIBarButtonItem] { didSet { tells() } }
    /// Shown in their place where there isn't room for all
    public var representativeItem: UIBarButtonItem?
    public var isDisplayingRepresentativeItem: Bool { false }
    public var isHidden = false { didSet { shows?() } }
    public var alwaysAvailable = false
    public var menuRepresentation: UIMenuElement?
    /// Whoever edits a bar may take it out, or move it.
    let name: String?, isOn: Bool
    var shows: (() -> Void)?
    public convenience init(barButtonItems b: [UIBarButtonItem], representativeItem r: UIBarButtonItem?) { self.init(b, r, nil, true) }
    init(_ b: [UIBarButtonItem], _ r: UIBarButtonItem?, _ n: String?, _ on: Bool) { (barButtonItems, representativeItem, name, isOn) = (b, r, n, on); super.init(); tells() }
    private func tells() { for b in barButtonItems { b.buttonGroup = self }; shows?() }
    public static func fixedGroup(representativeItem r: UIBarButtonItem? = nil, items: [UIBarButtonItem]) -> UIBarButtonItemGroup { UIBarButtonItemGroup(items, r, nil, true) }
    public static func movableGroup(customizationIdentifier s: String, representativeItem r: UIBarButtonItem? = nil, items: [UIBarButtonItem]) -> UIBarButtonItemGroup { UIBarButtonItemGroup(items, r, s, true) }
    public static func optionalGroup(customizationIdentifier s: String, isInDefaultCustomization on: Bool = true, representativeItem r: UIBarButtonItem? = nil, items: [UIBarButtonItem]) -> UIBarButtonItemGroup { UIBarButtonItemGroup(items, r, s, on) }
}

// MARK: What an app says once of all of them

/// Nothing of it is taken over by the items: a bar asks here for what they don't say.
@MainActor enum ItemStamps {
    private static var all: [(kind: UIBarItem.Type, within: [any UIAppearanceContainer.Type], traits: UITraitCollection?, item: UIBarItem)] = []
    static func of(_ k: UIBarItem.Type, _ w: [any UIAppearanceContainer.Type], _ t: UITraitCollection? = nil) -> UIBarItem {
        if let one = all.first(where: { $0.kind == k && $0.traits == t && $0.within.map { ObjectIdentifier($0) } == w.map { ObjectIdentifier($0) } }) { return one.item }
        let i: UIBarItem = k == UIBarButtonItem.self ? UIBarButtonItem() : k == UITabBarItem.self ? UITabBarItem() : k == UIBarItem.self ? UIBarItem() : unready("the appearance of \(k)")
        all.append((k, w, t, i))
        return i
    }
    /// What speaks of an item in a bar, the narrowest first
    static func said(_ i: UIBarItem, in v: UIView?) -> [UIBarItem] {
        guard !all.isEmpty else { return [] }
        return all.filter { s in
            guard i.isKind(of: s.kind), s.traits.map({ (v?.traitCollection ?? .current).containsTraits(in: $0) }) != false else { return false }
            var left = s.within[...], at: UIResponder? = v
            while let next = left.first, let one = at { if (one as? NSObject)?.isKind(of: next as! AnyClass) == true { left = left.dropFirst() }; at = one.next }
            return left.isEmpty
        }.sorted { $0.within.count > $1.within.count }.map(\.item)
    }
}
extension UIBarItem: UIAppearance {
    public static func appearance() -> Self { ItemStamps.of(self, []) as! Self }
    public static func appearance(whenContainedInInstancesOf kinds: [any UIAppearanceContainer.Type]) -> Self { ItemStamps.of(self, kinds) as! Self }
    public static func appearance(for t: UITraitCollection) -> Self { ItemStamps.of(self, [], t) as! Self }
    public static func appearance(for t: UITraitCollection, whenContainedInInstancesOf kinds: [any UIAppearanceContainer.Type]) -> Self { ItemStamps.of(self, kinds, t) as! Self }
}

// MARK: What a screen says of its bar

/// What a screen shows is a document: the title has its picture, its kind and its size.
@MainActor @preconcurrency public final class UIDocumentProperties: NSObject {
    @_spi(Modules) public let url: URL?
    /// What the metadata of a link say: LinkPresentation gives them their kind.
    @_spi(Modules) public var said: AnyObject?
    public var dragItemsProvider: ((any UIDragSession) -> [UIDragItem])? { didSet { if dragItemsProvider != nil { unready("a document that is dragged out of the menu of a title") as Void } } }
    public var activityViewControllerProvider: (() -> UIActivityViewController)? { didSet { if activityViewControllerProvider != nil { unready("a document that is shared out of the menu of a title") as Void } } }
    public var wantsIconRepresentation = true
    public init(url: URL) { self.url = url; super.init() }
    /// Of a document that is in no file
    @_spi(Modules) public init(said m: AnyObject) { let told = (m as? any Introduces)?.introduced; url = told?.from ?? URL(fileURLWithPath: "/" + (told?.title ?? "")); super.init(); said = m }
}
@MainActor @preconcurrency public protocol UINavigationItemRenameDelegate: AnyObject {
    func navigationItem(_ i: UINavigationItem, didEndRenamingWith title: String)
    func navigationItemShouldBeginRenaming(_ i: UINavigationItem) -> Bool
    func navigationItem(_ i: UINavigationItem, willBeginRenamingWith title: String, selectedRange: Range<String.Index>) -> (String, Range<String.Index>)
    func navigationItem(_ i: UINavigationItem, shouldEndRenamingWith title: String) -> Bool
}
extension UINavigationItemRenameDelegate {
    public func navigationItemShouldBeginRenaming(_ i: UINavigationItem) -> Bool { true }
    public func navigationItem(_ i: UINavigationItem, willBeginRenamingWith title: String, selectedRange: Range<String.Index>) -> (String, Range<String.Index>) { (title, selectedRange) }
    public func navigationItem(_ i: UINavigationItem, shouldEndRenamingWith title: String) -> Bool { true }
}
@MainActor @preconcurrency public protocol UINavigationBarNSToolbarSection {}

extension UINavigationItem {
    @_foreign("UINavigationItemBackButtonDisplayMode") public nonisolated enum BackButtonDisplayMode: Int, Sendable { case `default`, generic, minimal }
    @_foreign("UINavigationItemStyle") public nonisolated enum ItemStyle: Int, Sendable { case navigator, browser, editor }
    final class More {
        var style = ItemStyle.navigator, back = BackButtonDisplayMode.default, standard: UINavigationBarAppearance?, edge: UINavigationBarAppearance?, low: UINavigationBarAppearance?, lowEdge: UINavigationBarAppearance?
        var name: String?, leading: [UIBarButtonItemGroup]?, center: [UIBarButtonItemGroup] = [], trailing: [UIBarButtonItemGroup]?, pinned: UIBarButtonItemGroup?, over: UIDeferredMenuElement?
        var titles: (([UIMenuElement]) -> UIMenu?)?, document: UIDocumentProperties?, goesBack: UIAction?
        weak var renames: (any UINavigationItemRenameDelegate)?
        var subtitle: String?, largeSubtitle: String?, largeTitle: String?, rich: AttributedString?, richUnder: AttributedString?, richLargeUnder: AttributedString?, under: UIView?, largeUnder: UIView?, shrinks: UIBarMinimization?, squeezes: UIVerticalBarCompressionBehavior?, stands: UINavigationItem.TitleAlignment?
    }
    private var own: More { if more == nil { more = More() }; return more! }
    func says<T>(_ k: ReferenceWritableKeyPath<More, T>, _ v: T) { own[keyPath: k] = v; changed() }
    public var style: ItemStyle { get { more?.style ?? .navigator } set { says(\.style, newValue) } }
    public var backButtonDisplayMode: BackButtonDisplayMode { get { more?.back ?? .default } set { says(\.back, newValue) } }
    public func setHidesBackButton(_ h: Bool, animated: Bool) { hidesBackButton = h }
    public var standardAppearance: UINavigationBarAppearance? { get { more?.standard } set { says(\.standard, newValue) } }
    public var scrollEdgeAppearance: UINavigationBarAppearance? { get { more?.edge } set { says(\.edge, newValue) } }
    public var compactAppearance: UINavigationBarAppearance? { get { more?.low } set { says(\.low, newValue) } }
    public var compactScrollEdgeAppearance: UINavigationBarAppearance? { get { more?.lowEdge } set { says(\.lowEdge, newValue) } }

    public var customizationIdentifier: String? { get { more?.name } set { says(\.name, newValue) } }
    /// Buttons in groups. Those that were given one by one are one group.
    public var leadingItemGroups: [UIBarButtonItemGroup] { get { more?.leading ?? Self.one(leftBarButtonItems) } set { says(\.leading, newValue) } }
    public var centerItemGroups: [UIBarButtonItemGroup] { get { more?.center ?? [] } set { says(\.center, newValue) } }
    public var trailingItemGroups: [UIBarButtonItemGroup] { get { more?.trailing ?? Self.one(rightBarButtonItems) } set { says(\.trailing, newValue) } }
    public var pinnedTrailingGroup: UIBarButtonItemGroup? { get { more?.pinned } set { says(\.pinned, newValue) } }
    /// What a menu of those without room came out of. There always is room.
    public var overflowPresentationSource: (any UIPopoverPresentationControllerSourceItem)? { nil }
    public var additionalOverflowItems: UIDeferredMenuElement? { get { more?.over } set { says(\.over, newValue) } }
    private static func one(_ all: [UIBarButtonItem]?) -> [UIBarButtonItemGroup] { all.map { $0.isEmpty ? [] : [$0[0].buttonGroup ?? .fixedGroup(items: $0)] } ?? [] }

    public var titleMenuProvider: (([UIMenuElement]) -> UIMenu?)? { get { more?.titles } set { says(\.titles, newValue) } }
    public var documentProperties: UIDocumentProperties? { get { more?.document } set { says(\.document, newValue) } }
    public var renameDelegate: (any UINavigationItemRenameDelegate)? { get { more?.renames } set { says(\.renames, newValue) } }
    /// In the place of going back
    public var backAction: UIAction? { get { more?.goesBack } set { says(\.goesBack, newValue) } }
    public var subtitle: String? { get { more?.subtitle } set { says(\.subtitle, newValue) } }
    public var largeSubtitle: String? { get { more?.largeSubtitle } set { says(\.largeSubtitle, newValue) } }
    public var largeTitle: String? { get { more?.largeTitle } set { says(\.largeTitle, newValue) } }
    public var attributedTitle: AttributedString? { get { more?.rich } set { says(\.rich, newValue) } }
    public var attributedSubtitle: AttributedString? { get { more?.richUnder } set { says(\.richUnder, newValue) } }
    public var largeAttributedSubtitle: AttributedString? { get { more?.richLargeUnder } set { says(\.richLargeUnder, newValue) } }
    public var subtitleView: UIView? { get { more?.under } set { says(\.under, newValue) } }
    public var largeSubtitleView: UIView? { get { more?.largeUnder } set { says(\.largeUnder, newValue) } }
}
