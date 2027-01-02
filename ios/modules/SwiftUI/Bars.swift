@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// The bars around a screen: the title and the buttons over it, those under it, and the row of tabs. The buttons lie on
// glass, and what scrolls goes on under all of it.

// MARK: What an app says

public struct ToolbarItemPlacement: Hashable, Sendable {
    enum Own: Sendable { case automatic, principal, leading, trailing, bottom, keyboard, confirm, cancel, status, subtitle, largeSubtitle, title, largeTitle, pinned, more, last }
    let own: Own
    public static let automatic = Self(own: .automatic), principal = Self(own: .principal), navigation = Self(own: .leading), status = Self(own: .status), keyboard = Self(own: .keyboard), bottomBar = Self(own: .bottom)
    public static let subtitle = Self(own: .subtitle), largeSubtitle = Self(own: .largeSubtitle), largeTitle = Self(own: .largeTitle)
    public static var title: Self { Self(own: .title) }
    public static let topBarLeading = Self(own: .leading), topBarTrailing = Self(own: .trailing), navigationBarLeading = Self(own: .leading), navigationBarTrailing = Self(own: .trailing), topBarPinnedTrailing = Self(own: .pinned)
    public static let primaryAction = Self(own: .trailing), /* in the menu at the end */ secondaryAction = Self(own: .more), /* after the others */ destructiveAction = Self(own: .last), confirmationAction = Self(own: .confirm), cancellationAction = Self(own: .cancel)
}
/// Here they are views like all others, which only a bar shows.
public protocol ToolbarContent: View {}
/// What somebody may put elsewhere in a bar, where a bar can be changed: on a phone none can.
public protocol CustomizableToolbarContent: ToolbarContent {}
public struct ToolbarCustomizationBehavior: Sendable { let own: Int; public static let `default` = Self(own: 0), reorderable = Self(own: 1), disabled = Self(own: 2) }
extension CustomizableToolbarContent { public nonisolated func customizationBehavior(_ b: ToolbarCustomizationBehavior) -> Self { self } }
public typealias ToolbarContentBuilder = ViewBuilder
extension TupleView: ToolbarContent {}
extension _ConditionalContent: ToolbarContent {}
extension Optional: ToolbarContent where Wrapped: ToolbarContent {}
extension Optional: CustomizableToolbarContent where Wrapped: CustomizableToolbarContent {}
extension EmptyView: CustomizableToolbarContent {}
extension Group: ToolbarContent where Content: ToolbarContent {}
extension Group: CustomizableToolbarContent where Content: CustomizableToolbarContent {}
extension ForEach: ToolbarContent where Content: ToolbarContent {}
extension ForEach: CustomizableToolbarContent where Content: CustomizableToolbarContent {}
extension Never: CustomizableToolbarContent {}

/// `ID` is a name for one that somebody may put elsewhere, and nothing for all others.
public struct ToolbarItem<ID, Content: View>: ToolbarContent, Basic {
    public let id: ID
    let at: ToolbarItemPlacement, content: Content
}
extension ToolbarItem where ID == () { public nonisolated init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) { (id, at, self.content) = ((), placement, content()) } }
extension ToolbarItem where ID == String {
    public nonisolated init(id: String, placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) { (self.id, at, self.content) = (id, placement, content()) }
}
extension ToolbarItem: CustomizableToolbarContent where ID == String {}
extension ToolbarItem: Identifiable where ID: Hashable {}
public struct ToolbarItemGroup<Content: View>: CustomizableToolbarContent, Basic {
    let at: ToolbarItemPlacement, content: Content
    public nonisolated init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) { (at, self.content) = (placement, content()) }
}
public struct SpacerSizing: Equatable, Sendable { let own: Int; public static let flexible = Self(own: 0), fixed = Self(own: 1) }
/// Parts the glass of the buttons on both sides of it.
public struct ToolbarSpacer: CustomizableToolbarContent, Basic {
    let at: ToolbarItemPlacement, sizing: SpacerSizing
    public nonisolated init(_ s: SpacerSizing = .flexible, placement: ToolbarItemPlacement = .automatic) { (sizing, at) = (s, placement) }
}
/// A few buttons that have one name together, which shows where there is no room for them. At the bottom of a phone they are all there.
public struct LabeledToolbarItemGroupContent<Content: View, Label: View>: Basic { let content: Content, label: Label }
extension LabeledToolbarItemGroupContent: Made { func made(_ n: Node) -> some View { content } }
extension ToolbarItemGroup {
    public nonisolated init<C: View, L: View>(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> C, @ViewBuilder label: () -> L) where Content == LabeledToolbarItemGroupContent<C, L> { (at, self.content) = (placement, LabeledToolbarItemGroupContent(content: content(), label: label())) }
}
/// What is in the menu at the end of the bar at the top, whether there is room for it or not.
public struct ToolbarOverflowMenu<Content: View>: CustomizableToolbarContent, Basic {
    let content: Content
    public nonisolated init(@ViewBuilder content: () -> Content) { self.content = content() }
}
extension ToolbarOverflowMenu: Made { func made(_ n: Node) -> some View { EmptyView().kept("toolbarItem", ToolbarItemPlacement(own: .more)) } }
/// What has views for a bar, which a menu may show instead.
private protocol Itemed { var parts: AnyView { get } }
extension ToolbarItem: Itemed { var parts: AnyView { AnyView(content) } }
extension ToolbarItemGroup: Itemed { var parts: AnyView { AnyView(content) } }
extension ToolbarOverflowMenu: Itemed { var parts: AnyView { AnyView(content) } }
/// A view of a bar that has no room there: which one of its item it is.
struct Spill: Equatable { let of: ObjectIdentifier, at: Int }
/// What a bar has no room for, and then what is always in that menu.
struct SpillMenu: View {
    let all: [AnyView]
    var body: some View { ForEach(0..<all.count, id: \.self) { all[$0] }.kept("ofBar") }
}
extension ToolbarItem: Made { func made(_ n: Node) -> some View { content.kept("toolbarItem", at) } }
extension ToolbarItemGroup: Made { func made(_ n: Node) -> some View { content.kept("toolbarItem", at) } }
extension ToolbarSpacer: Made { func made(_ n: Node) -> some View { Spacer().kept("toolbarItem", at, sizing) } }

/// A screen that comes while something says so.
final class Leads: Doing {
    private let now: () -> (any View)?, off: () -> Void
    private weak var stack: (any Navigates)?
    nonisolated init(_ now: @escaping () -> (any View)?, off: @escaping () -> Void) { (self.now, self.off) = (now, off) }
    override func settle(_ h: Host) {
        guard let node, stack == nil else { return }
        let shown = reading { now() }
        stack = node.ups().lazy.compactMap { $0 as? any Navigates }.first(where: { _ in true })
        stack?.lead(node, shown.map { v in { v } }, off: off)
    }
    override func again() { stack = nil; if let node, let h = node.host { settle(h) } }
    override func ended() { if let node { stack?.lead(node, nil, off: nil) } }
}

/// Which screen there is for a value of some kind.
final class Knows: Doing {
    let of: (AnyHashable) -> (any View)?
    nonisolated init(_ of: @escaping (AnyHashable) -> (any View)?) { self.of = of }
    /// What is said now may make another screen of a value that is there already.
    override func began(after old: Doing?) { if old != nil { node?.ups().lazy.compactMap { $0 as? any Navigates }.first(where: { _ in true })?.looksAgain(nil) } }
}

/// What the views of a screen say for its bars, the outermost first.
@MainActor struct Notes {
    /// `isFlush`: it has no room at its sides. `rank`: the less, the sooner it goes where there is no room for all.
    struct Item {
        let at: ToolbarItemPlacement.Own, node: Node
        var isBare = false, isFlush = false, rank = 0.0, /* in the menu as well */ isAlways = false
        /// What of it a menu is to show
        func parts(_ k: Int?) -> AnyView {
            if let own = (node.up as? any MadeOf)?.held as? any Itemed { return k.map { AnyView(own.parts.kept("spilled", $0)) } ?? own.parts }
            return AnyView(EmptyView().kept("shown", WeakNode(node: node)))
        }
        var isSeek: Bool { (node as? any Told)?.toldValues.last is ToolbarDefaultItemKind }
    }
    var seek: (ask: Seek, node: Node)?
    /// It is in the tab to search in, which stands apart from the others: the field is beside the row then, or over the keys.
    var isApart = false
    /// What the bar at the top lies on, whether that is there before anything scrolled under it, and whether the bar is light or dark.
    var ground: (any ShapeStyle)?, grounds: Visibility?, scheme: ColorScheme?
    /// The title goes by another name, or has a menu: who said so.
    var rename: (to: Binding<String>, turn: Int)?, menu: (view: AnyView, node: Node, turn: Int)?, noTitle = false
    var hasUnder: Bool { under != nil || items.contains { $0.at == .subtitle } }
    var named: Called? {
        guard !noTitle, let title, !title.isEmpty, rename != nil || menu != nil else { return nil }
        return Called(words: title, name: rename?.to, menu: menu?.view, turn: (rename?.turn ?? 0) + (menu?.turn ?? 0))
    }
    /// The title is beside the first buttons, as an editor or a browser has it.
    var leads: Bool?, aligned: ToolbarTitleAlignment?
    /// The bar stays as it is while one searches under its title.
    var keeps: Bool?
    /// The line under it.
    var under: String?
    /// How the bar goes as one scrolls, when it is back, and whether what it had is free then.
    var goes: ToolbarMinimizationBehavior?, returns: ToolbarMinimizationRestoration?, frees: ToolbarMinimizationSafeAreaAdjustment?
    var slides: Slides? {
        // Where the field stands below the title this goes by itself, and the field takes its place: back only where all begins, and no finger has to take it all the way.
        if climbs, (goes?.own ?? 0) == 0 { return Slides(up: false, stays: true, frees: frees?.own != 2, rests: true) }
        guard !hidden, let goes, goes.own > 1 else { return nil }
        return Slides(up: goes.own == 3, stays: returns?.own == 1, frees: frees?.own != 2)
    }
    /// The field to search in stands where the title does, once that is gone.
    var climbs: Bool { !isSought && !hidden && seek?.ask.place == .middle }
    var title: String?, mode: NavigationBarItem.TitleDisplayMode?, /* a large title stands in the row of the buttons */ inRow = false, hidden = false, noBack = false, noBottom = false, items: [Item] = []
    init(under n: Node?) { if let n { look(n); size = n.firstScroll.flatMap { $0.axes_.contains(.vertical) ? $0.env.textSize : nil } } }
    /// How large the text is of what scrolls under the bar: a large title is as large, whatever the rest of the bar goes by.
    var size: UITraitCollection?
    /// Only those that go over the keys, of all that is on the screen.
    init(keysOf n: Node) { keys(n) }
    private mutating func keys(_ n: Node) {
        if let t = n as? any Told, t.toldName == "toolbar", !(t.toldValues.first is Visibility), let s = n as? any Sided {
            var own: [Item] = []
            for one in s.sides { Self.gather(one, &own) }
            items.insert(contentsOf: own.filter { $0.at == .keyboard }.map { Item(at: .bottom, node: $0.node) }, at: 0)
            if let k = s.inner { keys(k) }
            return
        }
        for k in n.kids where (n as? any Covers)?.covers(k) != true { keys(k) }
    }
    private mutating func look(_ n: Node) {
        // It has bars of its own.
        if n is any Tabbed || n is any Navigates && n.split == nil { return }
        guard let t = n as? any Told else { return n.kids.forEach { look($0) } }
        let v = t.toldValues
        switch t.toldName {
        case "navigationTitle": if title == nil { title = (v[0] as? Text)?.words ?? ""; if v.count > 1, let to = v[1] as? Binding<String> { rename = (to, t.toldTurn) } }
        case "navigationSubtitle": if under == nil, let w = (v[0] as? Text)?.words, !w.isEmpty { under = w }
        case "toolbarTitleMenu": if menu == nil, let view = v[0] as? AnyView { menu = (view, n, t.toldTurn) }
        case "toolbarRemoving": if let k = v[0] as? ToolbarDefaultItemKind, k == .title { noTitle = true }
        case "toolbarRole": if leads == nil { leads = (v[0] as? ToolbarRole)?.leads }
        case "toolbarTitleAlignment": if aligned == nil, let a = v[0] as? ToolbarTitleAlignment, a != .automatic { aligned = a }
        case "searchPresentationToolbarBehavior": if keeps == nil { keeps = (v[0] as? SearchPresentationToolbarBehavior)?.keeps }
        case "navigationBarTitleDisplayMode": if mode == nil { (mode, inRow) = (v[0] as? NavigationBarItem.TitleDisplayMode, v.count > 1 && v[1] as? Bool == true) }
        case "toolbarMinimizationBehavior": if goes == nil { goes = v[0] as? ToolbarMinimizationBehavior }
        case "toolbarMinimizationRestoration": if returns == nil { returns = v[0] as? ToolbarMinimizationRestoration }
        case "toolbarMinimizationSafeAreaAdjustment": if frees == nil { frees = v[0] as? ToolbarMinimizationSafeAreaAdjustment }
        case "navigationBarHidden": hidden = hidden || v[0] as? Bool == true
        case "navigationBarBackButtonHidden": noBack = noBack || v[0] as? Bool == true
        case "toolbar":
            if let show = v[0] as? Visibility {
                let all = v.dropFirst().compactMap { $0 as? [ToolbarPlacement] }.flatMap { $0 }.map(\.own)
                if show == .hidden { if all.contains(0) || all.contains(3) { hidden = true }; if all.contains(2) || all.contains(3) { noBottom = true } }
            } else if let s = n as? any Sided {
                // Those said nearer to the screen come first.
                var own: [Item] = []
                for one in s.sides { Self.gather(one, &own); menus(one) }
                items.insert(contentsOf: own, at: 0)
            }
        case "toolbarBackground":
            let all = (v[1] as? [ToolbarPlacement] ?? []).map(\.own)
            if all.contains(0) || all.contains(3) { if let shown = v[0] as? Visibility { if grounds == nil { grounds = shown } } else if ground == nil { ground = v[0] as? any ShapeStyle } }
            // A ground of the bar at the bottom changes nothing that is seen, on Apple's too: its buttons have glass of their own.
        case "toolbarColorScheme":
            let all = (v[1] as? [ToolbarPlacement] ?? []).map(\.own)
            if scheme == nil, all.contains(0) || all.contains(3) { scheme = v[0] as? ColorScheme }
        case "searchable": if seek == nil, let ask = v[1] as? Seek, let field = (n as? any Sided)?.sides.first { seek = (ask, field) }
        default: break
        }
        if let s = n as? any Sided { if let k = s.inner { look(k) } } else { n.kids.forEach { look($0) } }
    }
    /// The menu of the title may stand among the buttons.
    private mutating func menus(_ n: Node) {
        guard let t = n as? any Told, t.toldName == "toolbarTitleMenu" else { return n.kids.forEach { menus($0) } }
        if menu == nil, let view = t.toldValues[0] as? AnyView { menu = (view, n, t.toldTurn) }
    }
    private static func gather(_ n: Node, _ all: inout [Item], _ look: PartLook = PartLook()) {
        func item(_ at: ToolbarItemPlacement.Own) -> Item { Item(at: at, node: n, isBare: look.glass == .hidden, isFlush: look.isFlush == true, rank: look.rank ?? 0, isAlways: look.always == true) }
        if let t = n as? any Told, t.toldName == "toolbarItem" {
            let at = (t.toldValues[0] as! ToolbarItemPlacement).own
            // Of what is hidden until somebody wants it, a phone hides only what would be in the menu.
            if at != .more || look.visible != .hidden || look.always == true { all.append(item(at)) }
            return
        }
        let inner = (n as? any Told).flatMap { $0.toldName == "toolbarPart" ? $0.toldValues[0] as? PartLook : nil }?.within(look) ?? look
        func has(_ n: Node) -> Bool { (n as? any Told)?.toldName == "toolbarItem" || n.kids.contains(where: has) }
        if has(n) { n.kids.forEach { gather($0, &all, inner) } } else if !n.boxes.isEmpty { all.append(item(.automatic)) }
    }
}

extension Notes {
    /// How much higher a large title is with a line under it.
    func more(_ t: UITraitCollection) -> CGFloat { let all = items.filter { $0.at == .largeSubtitle }.flatMap { $0.node.boxes }; return all.first.map { $0.size(.unspecified).height + 6 } ?? (under == nil ? 0 : BarSize.moreRoom(t, full: true)) }
    /// Where the field to search in is, of the screens of this stack. Who doesn't say has it at the bottom, if nothing else is there.
    func seeks(in n: Node) -> Seek.At? {
        guard let seek else { return nil }
        if isApart, seek.ask.on { return .bottom }
        switch seek.ask.place {
        case .drawer(let always): return always || !isScrolled || keeps == true && seek.ask.on ? .under : .pulled
        case .middle: return .under
        default:
            if items.contains(where: \.isSeek) { return .bottom }
            if !noBottom, items.contains(where: { $0.at == .bottom || $0.at == .status }) { return isScrolled ? .pulled : .under }
            return n.ups().contains { ($0 as? any Tabbed)?.hasRow == true } ? isScrolled ? .pulled : .under : .bottom
        }
    }
    /// Only what scrolls can take the field along; over anything else it stays.
    private var isScrolled: Bool { seek?.node.up?.firstScroll.map { $0.axes_.contains(.vertical) } == true }
    /// Somebody searches, and the bar makes room for that.
    var isSought: Bool { seek.map { $0.ask.on && !(keeps == true && $0.ask.isUp) } == true }
}

// MARK: A stack of screens

/// Has screens one over the other, and shows the last.
@MainActor protocol Navigates: Node {
    func go(from n: Node, _ v: Any?, _ to: (() -> any View)?)
    /// How much the row of a link is marked: all of it while what it leads to lies over it, or comes, and less and less once that has begun to go.
    func leads(_ n: Node, _ v: Any?) -> CGFloat
    func back()
    /// This link may lead to something else now, or whoever knows what there is for a value.
    func looksAgain(_ link: Node?)
    /// While something says so, a screen of its own over the others.
    func lead(_ by: AnyObject, _ to: (() -> any View)?, off: (() -> Void)?)
}
/// Parts of a tree that aren't the one that shows.
@MainActor protocol Covers: Node {
    func covers(_ n: Node) -> Bool
    /// It is covered, and still to be seen on its way out.
    func lingers(_ n: Node) -> Bool
    /// The screen of its own that a view is in.
    func screen(of n: Node) -> Node?
}

public struct NavigationPath: Equatable {
    var all: [AnyHashable] = []
    public init() {}
    public init<S: Sequence>(_ s: S) where S.Element: Hashable { all = s.map { AnyHashable($0) } }
    public var count: Int { all.count }
    public var isEmpty: Bool { all.isEmpty }
    @_disfavoredOverload public mutating func append<V: Hashable>(_ v: V) { all.append(AnyHashable(v)) }
    public mutating func append<V: Hashable & Codable>(_ v: V) { all.append(AnyHashable(v)) }
    public mutating func removeLast(_ n: Int = 1) { all.removeLast(n) }
}
extension Covers { func lingers(_ n: Node) -> Bool { false } }
/// The values that lead to the screens, wherever the app keeps them.
struct Way { let get: () -> [AnyHashable], set: ([AnyHashable]) -> Void }
public struct NavigationStack<Data, Root: View>: Basic {
    let content: Root, way: Way?, columns: Columns?
    nonisolated init(content: Root, way: Way?, columns: Columns?) { (self.content, self.way, self.columns) = (content, way, columns) }
    public nonisolated init(path: Binding<Data>, @ViewBuilder root: () -> Root) where Data: MutableCollection & RandomAccessCollection & RangeReplaceableCollection, Data.Element: Hashable {
        self.init(content: root(), way: Way(get: { path.wrappedValue.map { AnyHashable($0) } }, set: { path.wrappedValue = Data($0.compactMap { $0.base as? Data.Element }) }), columns: nil)
    }
}
extension NavigationStack where Data == NavigationPath {
    public nonisolated init(@ViewBuilder root: () -> Root) { self.init(content: root(), way: nil, columns: nil) }
    public nonisolated init(path: Binding<NavigationPath>, @ViewBuilder root: () -> Root) { self.init(content: root(), way: Way(get: { path.wrappedValue.all }, set: { path.wrappedValue.all = $0 }), columns: nil) }
}
extension NavigationStack: Grown {
    static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node {
        StackNode<Root>(Self.self, up, host, env) { let v = $0 as! Self; return NavigationStack<NavigationPath, Root>(content: v.content, way: v.way, columns: v.columns) }
    }
}

/// A bar at the top that goes as one scrolls: up instead of down; back only where all begins; what it had is free; and it may rest half way.
struct Slides: Equatable { let up: Bool, stays: Bool, frees: Bool; var rests = false }
@MainActor protocol Turns: Node {
    /// How much of the bar is gone, and how much of it somebody sees gone.
    var slid: CGFloat { get }
    var seenSlid: CGFloat { get }
    var turn: PageTurn? { get }
    var rest: Rest? { get }
    /// What the screen that goes came out of
    var zoomed: ZoomKey? { get }
    /// How the titles of the screen with that in it change places.
    func handover(of n: Node?) -> Handover
}
/// What a search takes from the screen as it begins or ends, as it looked: a title goes up as it fades.
@MainActor final class Rest {
    private let list: DisplayList, far: CGFloat, began = Frame.time
    init(_ l: DisplayList, far: CGFloat) { (list, self.far) = (l, far) }
    func look(into l: DisplayList) {
        let p = min(1, (Frame.time - began) / 0.2)
        guard p < 1 else { return }
        Frame.moves = true
        l.layer(opacity: 1 - p, filters: [.blur(4 * p)])
        l.transform(CGAffineTransform(translationX: 0, y: -far * p))
        l.append(list)
        l.restore()
    }
}

/// Has a bar whose buttons may have no room.
@MainActor protocol Overflows: Node { func refits() }

final class StackNode<C: View>: Node, Navigates, Covers, Turns, Flows, Splits, Stacked, Shrinking, Overflows {
    private let of: (Any) -> NavigationStack<NavigationPath, C>
    init(_ t: Any.Type, _ up: Node?, _ host: Host?, _ env: EnvironmentValues, _ of: @escaping (Any) -> NavigationStack<NavigationPath, C>) { self.of = of; super.init(t, up, host, env) }
    private(set) var turn: PageTurn?, rest: Rest?, zoomed: ZoomKey?
    private var titles: (of: WeakNode, hand: Handover)?
    func handover(of n: Node?) -> Handover {
        if let titles, titles.of.node === n { return titles.hand }
        titles = (WeakNode(node: n), Handover())
        return titles!.hand
    }
    private var screen: ScreenBox?
    /// Keeps how the screen looks, before another one comes.
    private func turns(back: Bool) {
        // A finger has drawn it away already; or it did so far, and the app goes somewhere else.
        if let p = pull {
            pull = nil
            if p.goes == true, !p.isOver { return }
            p.stops()
            turn = nil
        }
        settles()
        guard let host, let screen, screen.canvas != nil, host.view.window != nil, !host.isStill, UIView.areAnimationsEnabled else { return }
        var page = DisplayList(), buttons = PageTurn.Buttons()
        let scale = host.view.traitCollection.displayScale
        host.view.seen { Box.drawn { (page, buttons) = screen.picture(scale) } }
        turn = PageTurn(page: page, buttons: buttons, back: back)
        zoomed = back ? screen.own.first?.node?.zooms : nil
        if zoomed != nil { turn!.isZoom = true }
        turn?.marks()
    }
    // MARK: A bar that goes as one scrolls
    /// How much of the bar of each screen is gone, where the scroll view stood the last time, and since when it goes on by itself.
    private var slids: [CGFloat] = [], last: (of: ObjectIdentifier, y: CGFloat)?, slide: (from: CGFloat, at: Double)?
    /// A finger has come down and not moved it yet, and how much was gone then.
    private var held: (waits: Bool, slid: CGFloat) = (false, 0)
    var slid: CGFloat { deep < slids.count ? slids[deep] : 0 }
    var seenSlid: CGFloat {
        guard let slide else { return slid }
        let p = min(1, (Frame.time - slide.at) / 0.35)
        if p < 1 { Frame.moves = true }
        return slide.from + (slid - slide.from) * (1 - pow(1 - p, 3))
    }
    private func slides(_ v: UIScrollView) -> Slides? { deep < heads.count && v === screen?.own.first?.node?.firstScroll?.scroll ? heads[deep].slides : nil }
    /// Goes with what is under it, but for the first step of a finger. Measured on Apple's simulator (iOS 27.2).
    func scrolled(_ v: UIScrollView) {
        guard let how = slides(v), let v = v as? HostingScrollView, v.contentSize.height > 0 else { return }
        v.row = how.rests ? ScreenBox.high : 0
        // Where all is at its start, under a bar that is all there
        let start = v.tall - v.contentInset.top - v.slid, most = max(start, v.contentSize.height + v.contentInset.bottom - v.bounds.height), y = min(most, max(start, v.contentOffset.y))
        let was = last.flatMap { $0.of == ObjectIdentifier(v) ? $0.y : nil } ?? y, d = y - was
        last = (ObjectIdentifier(v), y)
        var now = slid
        // What an app, or the hour, has it scroll to takes the bar with it as a finger does, if it goes there step by step.
        let isMoved = v.isTracking || v.isDecelerating || v.going == .glides
        if isMoved, held.waits, d != 0 { held.waits = false }
        else if isMoved, d != 0 { now = max(0, min(ScreenBox.high, now + (how.up ? -d : how.stays ? max(0, d) : d))) }
        // It is there as soon as what is under it would leave its room.
        if !how.up { now = min(now, y - start) } else if y <= start { return slides(to: 0, by: true) }
        if now != slid { slides(to: now, by: false) }
    }
    /// Once nobody moves it any more, it goes all the way, or comes back.
    func goes(_ v: UIScrollView, _ now: UIScrollView.Going) {
        if now == .held || now == .glides { held = (true, slid) }
        guard now == .stands, let how = slides(v), slid > 0, slid < ScreenBox.high else { return }
        // It came to rest where the row ends, without the first step of the finger.
        if how.rests { if let v = v as? HostingScrollView, abs(v.contentOffset.y + v.contentInset.top + slid - v.tall - ScreenBox.high) < 0.5 { slides(to: ScreenBox.high, by: false) }; return }
        // A quarter of the way is enough, whichever way it was. But what is under it has to go on up there.
        let high = ScreenBox.high, goes = held.slid < high / 2 ? slid > high / 4 : slid > high * 3 / 4, away = how.up || v.contentOffset.y + v.contentInset.top + slid - ((v as? HostingScrollView)?.tall ?? 0) >= high
        slides(to: how.stays || goes && away ? high : 0, by: true)
    }
    private func slides(to now: CGFloat, by itself: Bool) {
        guard now != slid, deep < heads.count else { return }
        slide = itself && host?.view.window != nil && UIView.areAnimationsEnabled ? (seenSlid, Frame.time) : nil
        while slids.count <= deep { slids.append(0) }
        slids[deep] = now
        host?.unplaced()
    }
    /// The upper screen goes away under a finger, or comes back from there: the one below it is what there is until then.
    private var pull: PagePull?, finger: PageFinger?
    /// The screen that it has: it hears that it went once it is away, and nothing if it comes back.
    private var drawnAway: Node?
    private func settles() {
        guard let n = drawnAway else { return }
        drawnAway = nil
        leaving.removeAll { $0 === n }
        if !over.contains(where: { $0.node === n }) { n.end() }
    }
    /// How many lie over the first one, but for that.
    private var deep: Int { over.count - (pull == nil ? 0 : 1) }
    private func draws(_ grip: PagePull.Grip?) -> PagePull? {
        // An app that decides itself whether a finger may, may say so at any time.
        guard let host, let screen, deep > 0, pull == nil, turn?.isMoving != true else { return nil }
        let p = PagePull(width: screen.frame.width, grip: grip) { [weak self] in
            guard let self else { return }
            // The path is shorter from here on, and the row that led there goes back to how it was.
            if pull?.goes == true { if let last = over.last { marked = (over.count - 1, last.id, Frame.time - 0.06) }; back() }
            if pull?.goes != nil { self.host?.redrawn() }
            self.screen?.canvas?.view.setNeedsDisplay()
        } over: { [weak self] _ in self?.drawn() }
        var page = DisplayList(), buttons = PageTurn.Buttons()
        let scale = host.view.traitCollection.displayScale
        host.pass()
        host.view.seen { Box.drawn { (page, buttons) = (self.screen ?? screen).picture(scale) } }
        zoomed = grip == nil ? nil : screen.own.first?.node?.zooms
        drawnAway = top
        if let drawnAway { leaving.append(drawnAway) }
        (turn, pull) = (PageTurn(page: page, buttons: buttons, back: true, pull: p), p)
        bar()
        reshaped()
        return p
    }
    private func drawn() {
        turn = nil
        settles()
        // The app may want it to stay all the same.
        pull = nil
        bar()
        reshaped()
    }
    /// Whether a finger there may draw the upper screen away.
    private func may(_ p: CGPoint) -> Bool {
        guard let host, deep > 0, pull == nil, turn?.isMoving != true, let screen, host.shows(self), !host.drags(10) else { return false }
        return screen.hasBack && screen.frame.contains(p)
    }
    private var view: NavigationStack<NavigationPath, C>?, root: Node?
    /// The screens over the first: of the app's path, or of links.
    private var own: [AnyHashable] = [], links: [Link_] = [], over: [(id: AnyHashable, node: Node, of: WeakNode?)] = [], back_: Node?, called: Node?, crowd: Node?
    /// The views that the bar at the top has no room for
    private var spilled: [Spill] = []
    /// The last column as long as it doesn't show. Apple's makes it with the first, and it counts as if it showed until one has been there, or somewhere else, and is back.
    private var spare: Node?, isSpareSeen = true, hadLinks = false, /* what is made now is one */ isColumn = false
    /// All that changed is what a link leads to.
    private var relinked = false
    /// A link was made anew since it was asked where the links lead to.
    private var looked = false
    private struct Link_ { let id: AnyHashable, to: () -> any View, off: (() -> Void)? }
    /// What is over a screen: a large title, or something else that a list begins right after.
    private struct Head: Equatable { let large: Bool, /* what the next one takes over, be there a title or not */ leans: Bool, tall: CGFloat, tight: Bool, drawer: Seek.At?, closes: Bool, scheme: ColorScheme?, isSolid: Bool, named: Called.Same?, slides: Slides?, climbs: Bool }
    private var heads: [Head] = []
    private lazy var goesBack = DismissAction { [weak self] in self?.back() }
    private var top: Node? { deep > 0 ? over[deep - 1].node : root }
    /// The screens that are still on their way out: they hear that they went once they are away.
    private var leaving: [Node] = []
    private func leaves(_ n: Node, after s: Double, _ done: @escaping () -> Void) {
        leaving.append(n)
        Frame.after(s) { [weak self] in
            guard let self, let i = leaving.firstIndex(where: { $0 === n }) else { return }
            leaving.remove(at: i)
            done()
        }
    }
    private struct WeakField { weak var field: UIResponder? }
    private var focus: [(screen: WeakNode, field: WeakField)] = []
    override var kids: [Node] { [root].compactMap { $0 } + over.map(\.node) + [spare, back_, called, crowd].compactMap { $0 } }
    override func passes(_ kid: Node) -> Bool { false }
    override var opens: Bool { true }
    override var begins: Bool { true }
    override var hosts: Bool { true }
    func covers(_ n: Node) -> Bool {
        guard let at = n.ups().first(where: { $0.up === self }) else { return false }
        return at !== top && at !== back_ && at !== called && at !== crowd && (at !== spare || !isSpareSeen)
    }
    func lingers(_ n: Node) -> Bool { !leaving.isEmpty && n.ups().contains { up in leaving.contains { $0 === up } } }
    func screen(of n: Node) -> Node? { n.ups().first { $0.up === self } }

    override func take(_ v: Any, _ env: EnvironmentValues) { (view, self.env, waiting, relinked) = (of(v), env, false, false); again() }

    // MARK: Columns
    private var chosen = Chosen(), busy = false, told: [AnyHashable] = []
    /// A screen that isn't the first of a column: it isn't in the column any more.
    private var inner: EnvironmentValues { var e = env; e[told: "inStack"] = [true]; e[told: "column"] = nil; return e }
    private var merges: (any Splits)? { view?.columns == nil ? split : nil }
    var steps: [Step] {
        guard let view else { return [] }
        var path = own, e = inner
        if let way = view.way { reading { path = way.get() } }
        (e.dismiss, e.isPresented) = (goesBack, true)
        return path.enumerated().map { Step(id: [AnyHashable($0.offset), $0.element], env: e, to: nil, value: $0.element) } + links.map { Step(id: $0.id, env: e, to: $0.to(), value: nil) }
    }
    func stepped() { if !busy { changed() } }
    func chose(in l: ListNode) { if let k = column(of: l), l.chosen.isEmpty == false { chosen.deep = k + 1; changed() } }
    private func node(_ k: Int) -> Node? { k == 0 ? root : over.first { $0.id == AnyHashable(Column(k: k)) }?.node }
    private func column(of l: ListNode) -> Int? { (0..<(view?.columns?.rest.count ?? 0)).first { node($0)?.chooser === l } }
    private struct Column: Hashable { let k: Int }
    /// What was chosen in a column since it was looked at shows the next one, or takes it away.
    private func looks(at k: Int, _ n: Node?) {
        let now = n?.chooser?.chosen ?? [], was = chosen.last[k] ?? []
        chosen.last[k] = now
        if now != was { chosen.deep = now.isEmpty ? min(chosen.deep, k) : k + 1 }
    }

    override func again() {
        guard let view else { return }
        (busy, looked) = (true, false)
        defer { busy = false }
        if let out = merges {
            root = grow(root, view.content, { var e = env; e[told: "inStack"] = [true]; return e }(), self)
            let now = steps.map(\.id)
            if now != told { told = now; out.stepped() }
            return
        }
        meetsUIKit()
        let was = top, columns = view.columns
        if let c = columns, let p = c.prefers {
            var now = NavigationSplitViewColumn.sidebar
            reading { now = p.wrappedValue }
            if now != chosen.prefers { (chosen.prefers, chosen.deep) = (now, c.at(now)) }
        }
        var turned = false
        /// What shows now is kept once, as something else comes.
        func turns(_ back: Bool) { if !turned { turned = true; self.turns(back: back) } }
        let mine = columns == nil ? steps : []
        if columns == nil, mine.map(\.id) != over.map(\.id) {
            if mine.count > over.count { marked = (over.count, mine[over.count].id, .infinity) } else if mine.count < over.count, pull == nil { marked = (mine.count, over[mine.count].id, Frame.time) }
            turns(mine.count < over.count)
        }
        var inner = env
        inner[told: "inStack"] = [true]
        if columns != nil { inner[told: "column"] = [WeakNode(node: self)] }
        func grown(_ old: Node?, _ i: Int, _ v: any View, _ inner: EnvironmentValues) -> Node {
            // The list under a large title begins right after it, and only what the screen says tells which title it has.
            var had = old
            for _ in 0..<2 {
                var e = inner
                e[told: "largeTitle"] = i < heads.count && heads[i].tight ? [heads[i].large, heads[i].tall, heads[i].isSolid] : nil
                e[told: "drawer"] = i < heads.count ? heads[i].drawer.map { [$0, heads[i].closes] } : nil
                e[told: "barScheme"] = i < heads.count ? heads[i].scheme.map { [$0] } : nil
                e[told: "barSlides"] = i < heads.count && heads[i].slides != nil ? [WeakNode(node: self)] : nil
                if i > 0 { e.dismiss = goesBack; e.isPresented = true }
                func open<V: View>(_ v: V) { had = grow(had, v, e, self) }
                open(v)
                let now = head(i, notes(i, had))
                if i < heads.count { if heads[i] == now { break }; heads[i] = now } else { heads.append(now); if !now.tight, now.drawer == nil, now.scheme == nil, now.slides == nil { break } }
            }
            return had!
        }
        let begins = root == nil
        // A link that says its screen anew is under the first one: that one made again would say it again, without end.
        if !(relinked && root != nil && heads.first == head(0, notes(0, root))) { root = grown(root, 0, view.content, inner) }
        relinked = false
        if begins, let root {
            // It was there for a moment, even if others lie over it from the beginning.
            if !mine.isEmpty { leaves(root, after: 0) { [weak self] in self?.host?.view.setNeedsLayout() } }
            host?.begins(root, .first)
        }
        var i = 0
        func put(_ id: AnyHashable, _ v: any View, _ env: EnvironmentValues, _ by: Node? = nil, spare: Node? = nil) {
            let old = i < over.count && over[i].id == id ? over[i].node : nil
            if old == nil { turns(false); drop(to: i); heads.removeLast(max(0, heads.count - i - 1)) }
            let n = grown(old ?? spare, i + 1, v, env)
            if i < over.count { over[i].node = n } else { over.append((id, n, by.map { WeakNode(node: $0) })) }
            if old == nil { host?.begins(n, .pushed) }
            i += 1
        }
        func put(_ all: [Step], by: Node?) { for s in all { put(by.map { [AnyHashable(ObjectIdentifier($0)), s.id] as AnyHashable } ?? s.id, (looked ? links.first { $0.id == s.id }?.to() : nil) ?? s.to ?? s.value.flatMap { destination($0) } ?? Text(""), s.env, by) } }
        if let c = columns {
            for k in 0...c.rest.count {
                if k > 0 {
                    var e = inner
                    // What is between has its rows from edge to edge, if nobody says how.
                    if k < c.rest.count, e.told["listStyle"] == nil { e[told: "listStyle"] = [PlainListStyle()] }
                    let was = k == c.rest.count ? spare : nil
                    if was != nil { spare = nil }
                    isColumn = true
                    put(Column(k: k), c.rest[k - 1], e, spare: was)
                    isColumn = false
                }
                let n = k == 0 ? root : over[i - 1].node
                if let f = n?.flow { put(f.steps, by: f) }
                if k < c.rest.count { looks(at: k, n) }
                if chosen.deep <= k { break }
            }
            put(steps, by: nil)
            if over.count > i { turns(true) }
            let last = AnyHashable(Column(k: c.rest.count)), links = !steps.isEmpty
            if !over.prefix(i).contains(where: { $0.id == last }) {
                // It stays, and what it says now it says still while it goes away.
                let gone = over.firstIndex { $0.id == last }
                if let gone {
                    spare = over[gone].node
                    if gone == over.count - 1, turn?.isMoving == true, was === spare { leaves(spare!, after: 0.49) { [weak self] in self?.host?.view.setNeedsLayout() } }
                    over.remove(at: gone)
                }
                var e = inner
                (e.dismiss, e.isPresented) = (goesBack, true)
                func open<V: View>(_ v: V) { spare = grow(spare, v, e, self) }
                open(c.rest[c.rest.count - 1])
                func shines() { isSpareSeen = true; host?.settled { [weak self] in self?.isSpareSeen = false; self?.host?.view.setNeedsLayout() } }
                if gone != nil { shines() } else if links { isSpareSeen = false } else if hadLinks {
                    // Once what was over it has gone.
                    if turn?.isMoving == true { Frame.after(0.5) { [weak self] in if let self, spare != nil { shines(); host?.view.setNeedsLayout() } } } else { shines() }
                }
            }
            hadLinks = links
            // There is room for one of them only, and that is all that an app can say of it.
            if begins, let seen = c.seen { reading { if seen.wrappedValue != .automatic, seen.wrappedValue != .all { host?.settled { [weak host] in host?.settled { seen.wrappedValue = .all } } } } }
        } else { put(mine, by: nil) }
        let moves = turned && turn?.isMoving == true && was !== (i > 0 ? over[i - 1].node : root)
        // The one that is drawn away is gone as the one below it is at rest.
        if moves, over.count > i, over.last?.node === was, let gone = over.popLast()?.node { leaves(gone, after: 0.49) { gone.end() } }
        else if moves, let was { leaves(was, after: 0.54) { [weak self] in self?.host?.view.setNeedsLayout() } }
        if over.count == i + 1, over[i].node === drawnAway { over.removeLast() }
        drop(to: i)
        heads.removeLast(max(0, heads.count - i - 1))
        bar()
        if was !== top {
            // A screen that one comes back to has its bar again, and what is in it makes room.
            if slid > 0, heads.count <= deep || heads[deep].slides?.rests != true { (top?.firstScroll?.scroll)?.contentOffset.y -= slid; slids[deep] = 0; slide = nil }
            // Who has the focus in a screen that another one covers gets it back, but for the field that one searches with.
            if let was, !was.gone, let host, let from = host.hearer, from.env.told["searchField"] == nil, from.ups().contains(where: { $0 === was }) { focus.append((WeakNode(node: was), WeakField(field: host.view.window?.holder))) }
            if let i = focus.lastIndex(where: { $0.screen.node === top }) { let to = focus[i].field; focus.removeSubrange(i...); host?.settled { _ = to.field?.becomeFirstResponder() } }
            reshaped()
        }
    }
    private(set) var controller: UINavigationController?
    /// What is in a screen finds it as it is made.
    private func meetsUIKit() {
        guard finger == nil, let host else { return }
        finger = PageFinger(on: host.view) { [weak self] in self?.may($0) == true } zooms: { [weak self] in self?.screen?.own.first?.node?.zooms != nil } begins: { [weak self] in self?.draws($0) }
        let c = StackController(finger: { [weak self] in self?.finger }, deep: { [weak self] in self?.deep ?? 0 }, goes: { [weak self] in self?.goes(to: $0) }, changed: { [weak self] in self?.reshaped() })
        controller = c
        host.controller?.addChild(c)
        c.didMove(toParent: host.controller)
        c.loadViewIfNeeded()
    }
    /// Only so many are left over the first one.
    private func goes(to n: Int) {
        guard n < deep else { return }
        while !links.isEmpty, deep(links: links.count) > n { links.removeLast().off?() }
        if let way = view?.way { let now = way.get(); if now.count > n { way.set(Array(now.prefix(n))) } } else if own.count > n { own.removeLast(own.count - n) }
        changed()
    }
    private func deep(links n: Int) -> Int { (view?.way.map { $0.get().count } ?? own.count) + n }
    /// The button that leads back.
    private func bar() {
        title()
        guard deep > 0 else { back_?.end(); back_ = nil; return }
        var e = env
        e[told: "barScheme"] = heads[deep].scheme.map { [$0] }
        e.dress(forBar: .leading)
        // It is called by the screen that it leads to.
        let to = Notes(under: deep > 1 ? over[deep - 2].node : root).title.flatMap { $0.isEmpty ? nil : $0 } ?? String(system: "Back")
        back_ = grow(back_, Button(action: { [weak self] in self?.back() }) { Image(systemName: "chevron.backward").fontWeight(.semibold) }.accessibilityLabel(Text(verbatim: to)).accessibilityIdentifier("BackButton"), e, self)
    }
    /// The title, if it can be touched.
    private func title() {
        let n = Notes(under: top)
        overflows(n)
        guard let named = n.named else { called?.end(); called = nil; return }
        var e = n.menu?.node.env ?? top?.env ?? env
        e[told: "barScheme"] = n.scheme.map { [$0] }
        e.dress(forBar: .principal)
        called = grow(called, CalledTitle(named: named, font: UINavigationBar.words(large: false)[.font] as? UIFont ?? .own(.headline, .semibold, size: env.barWords - (n.hasUnder ? 2 : 0))), e, self)
    }
    /// The menu of what has no room in the bar, and of what is always in it.
    private func overflows(_ n: Notes) {
        let more = n.items.filter { $0.at == .more || $0.isAlways }, out = spilled.compactMap { s in n.items.first { ObjectIdentifier($0.node) == s.of }.map { ($0, s.at) } }
        guard let first = out.first?.0 ?? more.first else { crowd?.end(); crowd = nil; return }
        var e = first.node.env
        e[told: "barScheme"] = n.scheme.map { [$0] }
        e.dress(forBar: .trailing)
        let all = out.map { $0.parts($1) } + more.map { $0.parts(nil) }
        crowd = grow(crowd, Menu { SpillMenu(all: all) } label: { Image(systemName: "ellipsis") }.accessibilityLabel(Text(verbatim: String(system: "More"))).accessibilityIdentifier("TopOverflowBarButtonItem"), e, self)
    }
    /// The bar is wider or narrower than it was when what is in it was chosen.
    func refits() { reshaped() }
    private func drop(to count: Int) {
        slids.removeLast(max(0, slids.count - count - 1))
        while over.count > count { over.removeLast().node.end() }
    }
    /// What a screen wants of the bars. The first one has the field of a search that is asked for around the whole stack.
    private func notes(_ i: Int, _ n: Node?) -> Notes {
        var all = Notes(under: n)
        if controller?.isNavigationBarHidden == true { all.hidden = true }
        guard i == 0 else { return all }
        if all.seek != nil { all.isApart = row?.hasApart(self) == true; return all }
        for n in ups() where n !== self {
            // Around a row of tabs it is for the one that shows.
            if let t = n as? any Tabbed, t.hasRow, t.hasShown(self) { continue }
            if n is any Tabbed || n is any Navigates { break }
            if let t = n as? any Told, t.toldName == "searchable", let ask = t.toldValues[1] as? Seek, let of = n as? any Sided, let field = of.sides.first { of.lends(to: self); all.seek = (ask, field); all.isApart = row?.hasApart(self) == true; break }
        }
        return all
    }
    /// The row of tabs that it is in one of
    private var row: (any Tabbed)? { ups().first { $0 !== self && ($0 is any Tabbed || $0 is any Navigates) } as? any Tabbed }
    private func head(_ i: Int, _ n: Notes) -> Head {
        let at = n.seeks(in: self), under = at == .under || at == .pulled
        let large = !n.isSought && isLarge(i, n)
        return Head(large: large, leans: leans(i, n), tall: large ? BarSize.large(n.size ?? env.textSize, full: true) + n.more(n.size ?? env.textSize) : 0, tight: large || n.slides != nil || under && !n.isSought && env.verticalSizeClass != .compact, drawer: at == .bottom || n.isSought ? nil : at, closes: n.seek?.ask.isOffered == true && !n.climbs, scheme: n.scheme, isSolid: n.grounds == .visible, named: n.named?.same, slides: n.slides, climbs: n.climbs)
    }
    private func isLarge(_ i: Int, _ n: Notes) -> Bool {
        // A phone on its side has no room for it.
        if env.verticalSizeClass == .compact || isInRow(i, n) { return false }
        // A screen without a title leaves no room for one, unless its app says that it is large. The first does if something stands in the middle of its bar.
        return (n.title != nil || i == 0 && n.items.contains { $0.at == .principal || $0.at == .title || $0.at == .largeTitle } || n.mode == .large) && leans(i, n)
    }
    /// Its large title stands in the row of the buttons: beside one that leads back it is under that, as others are.
    private func isInRow(_ i: Int, _ n: Notes) -> Bool { n.inRow && n.title != nil && !n.isSought && (i == 0 || n.noBack) && env.verticalSizeClass != .compact }
    private func leans(_ i: Int, _ n: Notes) -> Bool { switch n.mode { case .large?: true; case .inline?: false; default: i == 0 || heads[i - 1].leans } }
    /// The view for a value, by what the screens so far say of its kind.
    private func destination(_ v: AnyHashable) -> (any View)? {
        var found: (any View)?
        func look(_ n: Node) { guard found == nil else { return }; if let t = n as? any Told, t.toldName == "navigationDestination", let k = t.toldValues[0] as? Knows { found = k.of(v) }; n.kids.forEach { look($0) } }
        // What is said of it may hang on what the app keeps, which nobody else may have asked for.
        reading { for n in kids where n !== spare { look(n) } }
        return found
    }
    private struct Led: Hashable { let by: ObjectIdentifier, no: Int }
    private var ledCount = 0
    func leads(_ n: Node, _ v: Any?) -> CGFloat {
        guard let from = screen(of: n) else { return 0 }
        let at = from === root ? 0 : (over.firstIndex { $0.node === from } ?? over.count) + 1
        func isIt(_ id: AnyHashable) -> Bool { if let l = id.base as? Led { return l.by == ObjectIdentifier(n) }; return (v as? AnyHashable).map { id == [AnyHashable(at), $0] as AnyHashable } ?? false }
        if at < over.count, pull?.goes != true { return isIt(over[at].id) ? 1 : 0 }
        guard let marked, marked.at == at, isIt(marked.id) else { return 0 }
        // As the screen goes its row is marked a moment longer, and pale soon.
        let left = min(1, 1 - (Frame.time - marked.since - 0.06) / 0.11)
        if left > 0, left < 1 || marked.since < .infinity { Frame.moves = true }
        return max(0, left)
    }
    /// What lay, or will lie, over a screen, and since when it goes.
    private var marked: (at: Int, id: AnyHashable, since: Double)?
    /// The stack that put the last screen here, if that is one in a column.
    private var flowing: (any Navigates)? { over.last?.of?.node as? any Navigates }
    func go(from n: Node, _ v: Any?, _ to: (() -> any View)?) {
        if let flowing { return flowing.go(from: n, v, to) }
        if let to { ledCount += 1; links.append(Link_(id: Led(by: ObjectIdentifier(n), no: ledCount), to: to, off: nil)); return changed() }
        guard let v = v as? AnyHashable else { return }
        if let way = view?.way { way.set(way.get() + [v]) } else { own.append(v) }
        changed()
    }
    func back() {
        if let flowing { return flowing.back() }
        // Nothing is chosen in the column that it goes back to.
        if links.isEmpty, own.isEmpty, let c = view?.columns, let k = (over.last?.id.base as? Column)?.k {
            let l = node(k - 1)?.chooser
            chosen.deep = k - 1
            chosen.last[k - 1] = []
            l?.choice?.set([])
            chosen.prefers = c.name(k - 1)
            c.prefers?.wrappedValue = c.name(k - 1)
            return changed()
        }
        if let l = links.popLast() { l.off?() } else if let way = view?.way { way.set(Array(way.get().dropLast())) } else if !own.isEmpty { own.removeLast() }
        changed()
    }
    func looksAgain(_ link: Node?) {
        if let flowing { flowing.looksAgain(link) }
        guard link.map({ n in links.contains { ($0.id.base as? Led)?.by == ObjectIdentifier(n) } }) ?? (deep > links.count) else { return }
        // One screen says it while it is made anew: those over it come after it.
        if busy { looked = true; return }
        if !waiting { relinked = true }
        changed()
    }
    func lead(_ by: AnyObject, _ to: (() -> any View)?, off: (() -> Void)?) {
        let id = AnyHashable(ObjectIdentifier(by)), at = links.firstIndex { $0.id == id }
        if let to { let l = Link_(id: id, to: to, off: off); if let at { links[at] = l; if !waiting { relinked = true } } else { links.append(l) } } else if let at { links.removeSubrange(at...) } else { return }
        changed()
    }
    override func makeBoxes() -> [Box] {
        if merges != nil { return root?.boxes ?? [] }
        let notes = notes(deep, top), i = deep
        // Something was said since the screen was made.
        if i < heads.count, head(i, notes) != heads[i] { changed() }
        let s = ScreenBox(top?.boxes ?? [], back: i > 0 && !notes.noBack ? back_?.boxes.first : nil, notes, called: called?.boxes.first, more: crowd?.boxes.first, room: host?.view.bounds.width ?? 0, large: i < heads.count && heads[i].large, inRow: isInRow(i, notes), self)
        // Who has no room any more is in a menu from then on.
        if s.spilled != spilled { spilled = s.spilled; changed() }
        (s.isColumn, s.isNext) = (view?.columns != nil, i > 0 && over[i - 1].id.base is Column)
        if let was = screen, was.isSought != s.isSought, let host, host.stirs {
            let scale = host.view.traitCollection.displayScale
            host.view.seen { Box.drawn { rest = Rest(was.leftover(scale), far: s.isSought ? ScreenBox.tall(env) : 0) } }
            // The title and what is under it are back at once, and only the field has some way to go.
            if !s.isSought, let top { host.moves(under: top, nil); if let n = notes.seek?.node { host.moves(under: n, .keys) } }
        }
        // It grows out of something in the screen that was there, which is drawn anew without that.
        if let t = turn, !t.back, t.zoom == nil, t.isMoving, let was = screen, let k = top?.zooms, let n = was.own.first?.node, let v = was.canvas?.view, let host {
            let scale = host.view.traitCollection.displayScale
            host.view.seen { Box.drawn { if let z = ZoomSource(k, under: n)?.zoom(in: v, scale) { (turn!.zoom, turn!.page) = (z, ZoomSource.without(k) { was.picture(scale).0 }) } } }
        }
        screen = s
        return [s]
    }
    override func ended() { finger?.leaves(); controller?.removeFromParent(); let out = leaving; leaving = []; for n in out { n.end() }; (view, turn, pull, drawnAway, finger, controller, screen) = (nil, nil, nil, nil, nil, nil, nil); own = []; links = [] }
}

extension EnvironmentValues {
    /// A bar stays as high, so its words grow a little only.
    @MainActor var barWords: CGFloat { BarSize.words(textSize) }
    var textSize: UITraitCollection { UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize)) }
    func lit(_ s: ColorScheme?) -> EnvironmentValues { guard let s, s != colorScheme else { return self }; var e = self; e.colorScheme = s; return e }
    /// What a button in a bar starts from, whatever the screen beside it said.
    mutating func dress(forBar at: ToolbarItemPlacement.Own) {
        for name in ["foregroundStyle", "inList", "inForm", "tint", "buttonStyle", "labelStyle", "fontWeight", "italic", "textCase", "controlSize", "toggleStyle", "pickerStyle"] { self[told: name] = nil }
        self[told: "barTint"] = told["tint"]
        if let s: ColorScheme = told("barScheme") { colorScheme = s }
        self[told: "inBar"] = [at]
        self[told: "labelStyle"] = [IconOnlyLabelStyle()]
        self[told: "imageScale"] = [Image.Scale.large]
        (font, controlSize, lineLimit, multilineTextAlignment) = (barFont, .regular, 1, .leading)
    }
    /// What the words of a bar are written with, but for who confirms: that is heavier.
    var barFont: Font { .system(size: barWords).weight(.medium) }
}
extension Plate {
    /// Black on the bar's glass, and white on the tint of the one that confirms.
    static func inBar(_ e: EnvironmentValues, _ role: ButtonRole?, words: Bool, down: Bool) -> Plate {
        let loud = role == .confirm || !words && e.told("inBar") == ToolbarItemPlacement.Own.confirm
        return Plate(ink: !e.isEnabled ? AnyShapeStyle(Color(cgColor: Looks.offInk(loud: loud, dark: e.colorScheme == .dark))) : e.ownTint ?? (role == .destructive ? EnvironmentValues.system(.systemRed) : loud ? AnyShapeStyle(Color.white) : EnvironmentValues.system(.label)), dim: down && !loud ? e.colorScheme == .dark ? 0.4 : 0.2 : 1)
    }
}

/// Writes itself.
@MainActor protocol Drawn: Box { func look(_ pen: Pen) }

/// Words in a bar, that no view has.
final class TitleBox: Box, Drawn {
    let words: String, font: UIFont, scheme: ColorScheme?, looks: [NSAttributedString.Key: Any], ink: UIColor
    /// `said`: what the app said of all such words
    /// Whether its lines are whole pixels where they stand; else they are told of as the pixels around them.
    private let isEven: Bool
    /// How much smaller it gets where it has no room
    private let least: CGFloat
    init(_ w: String, _ f: UIFont, _ s: ColorScheme? = nil, said: [NSAttributedString.Key: Any] = [:], ink: UIColor = .label, even: Bool? = nil, least: CGFloat = 1, _ n: Node) { (words, font, scheme, looks, self.ink, self.least) = (w, said[.font] as? UIFont ?? f, s, said, ink, least); isEven = even ?? (font.pointSize > 17); super.init(n) }
    private var string: NSAttributedString { NSAttributedString(string: words, attributes: looks.merging([.font: font]) { a, _ in a }) }
    /// In letters that are as large as they can be there
    private func string(in width: CGFloat) -> NSAttributedString {
        let s = string, all = least < 1 ? s.lines(width: .infinity, atMost: 1, font: font).size.width : 0
        guard all > width + 0.34 else { return s }
        return NSAttributedString(string: words, attributes: looks.merging([.font: font.withSize(font.pointSize * max(least, width / all))]) { _, b in b })
    }
    override func measure(_ p: ProposedViewSize) -> CGSize {
        func up(_ v: CGFloat) -> CGFloat { (v * 3 - 0.001).rounded(.up) / 3 }
        let s = string.lines(width: p.width ?? .infinity, atMost: 1, font: font).size
        // Words that are cut off take all the room there is.
        let isCut = p.width.map { string.lines(width: .infinity, atMost: 1, font: font).size.width > $0 + 0.34 } == true
        return CGSize(width: isCut ? p.width! : up(s.width), height: up(s.height) + (isEven ? 0 : 1 / 3))
    }
    func look(_ pen: Pen) { let s = string(in: frame.width), l = s.lines(width: frame.width + 0.5, atMost: 1, font: font); s.write(l, at: CGPoint(x: pen.snap(frame.minX), y: pen.snap(frame.minY + (frame.height - l.size.height) / 2)), font: font, color: Looks.ink(ink, env.lit(scheme).traits), into: pen.list) }
}

/// A screen and the bars around it.
final class ScreenBox: Box, Drawn {
    /// Those that lie on one piece of glass, or on none.
    final class Piece {
        var cells: [Box] = [], rooms: [CGRect] = [], frame = CGRect.zero, glass = true, prominent = false, isField = false, isFlush = false
        /// A space that doesn't grow is before it.
        var isApart = false
        init(_ c: [Box]) { cells = c }
    }
    /// Over the keys there is nothing else.
    private let isKeys: Bool
    /// What goes back, if it is this screen's own
    private weak var back: Box?
    private let ground: (any ShapeStyle)?, stays: Bool, scheme: ColorScheme?
    let own: [Box]
    private static func look(_ b: Box, _ pen: Pen) { if let t = b as? TitleBox { t.look(pen) } else { b.write(pen) } }
    private let title: TitleBox?, big: Box?, called: Box?, /* an item of the app in the place of the title */ isItem: Bool, name: String?, middle: [Box], more: CGFloat,
        /// What is under the title, and under the large one: words, or a view of the app's own
        line: Box?, bigLine: Box?, shows: Bool, large: Bool,
        /// The large title stands in the row of the buttons, and those are all at the far end.
        inRow: Bool
    private let leads: Bool, climbs: Bool, slides: Slides?
    /// How much of the bar is gone: with what scrolls under it, or for who sees it while it goes on by itself.
    private var up: CGFloat {
        guard slides != nil, let n = node as? any Turns else { return 0 }
        return Box.isDrawn ? n.seenSlid : n.slid
    }
    /// What of the items has no room in a bar this wide, in the order that it went
    private(set) var spilled: [Spill] = [], fits: CGFloat = 0
    /// The button for them
    let more_: Box?
    private var lead: [Piece] = [], trail: [Piece] = [], low: [Piece?] = [], centre: Piece?
    /// The field to search in, and the button that ends the search while there is one.
    private let seek: (at: Seek.At, on: Bool, field: Piece, end: Piece?, scopes: Piece?)?
    /// The field is beside the row of tabs that the screen is in, and told as of that.
    private let isApart: Bool
    /// The button that the field is until somebody touches it
    private(set) var tiny: Piece?
    /// What is searched in has a row of its own under the field.
    private var scoped: CGFloat { seek?.scopes == nil ? 0 : 36 }
    var isSought: Bool { seek?.on == true }
    /// Somebody searches, though the bar stays as it was.
    private(set) var holdsSearch = false
    /// It has its own button to go back, so a finger may do it too.
    var hasBack: Bool { back != nil }
    /// Of a view with columns, where there is room for one only.
    var isColumn = false, /* and not the first of them */ isNext = false
    private var isPulled: Bool { seek.map { $0.at == .pulled && !$0.on } == true }
    /// Under the title, with all at its start, the field isn't glass yet.
    private var isFlat: Bool { isPulled || seek.map { $0.at == .under && !$0.on } == true && (large || climbs) && gone < (climbs ? Self.high + (large ? tall : 0) : 36) }
    /// The size of the text that a large title goes by
    private let letters: UITraitCollection
    init(_ own: [Box], back: Box?, _ notes: Notes, called: Box? = nil, more: Box? = nil, room: CGFloat = 0, large: Bool, inRow: Bool = false, keys: Bool = false, _ n: Node) {
        let letters = notes.size ?? n.env.textSize
        self.letters = letters
        more_ = more
        (self.own, isKeys, ground, stays, scheme) = (own, keys, notes.ground, notes.grounds == .visible, notes.scheme)
        (leads, climbs, slides, isApart) = (notes.aligned.map { $0 == .leading } ?? (notes.leads == true) || notes.climbs, notes.climbs, notes.slides, notes.isApart && notes.seek?.ask.on == true)
        let items = notes.items.map { (bare: $0.isBare, flush: $0.isFlush, at: $0.at, boxes: $0.isSeek ? [] : $0.node.boxes, parts: !$0.isSeek && ($0.node as? any Told)?.toldValues.count == 2) }
        if !keys, let at = notes.seeks(in: n), var b = notes.seek?.node.boxes, let first = b.first {
            if let i = b.firstIndex(where: { ($0 as? Marked)?.name == "smallSeek" }) { let one = b.remove(at: i); tiny = at == .bottom ? Piece([one]) : nil }
            holdsSearch = notes.seek?.ask.on == true
            seek = (at, notes.isSought, Piece([first]), b.count > 1 ? Piece([b[1]]) : nil, b.count > 2 ? Piece([b[2]]) : nil)
            seek?.field.isField = true
            seek?.scopes?.glass = false
        } else { seek = nil }
        // While one searches there is nothing else.
        let sought = seek?.on == true
        func at(_ all: ToolbarItemPlacement.Own...) -> [(bare: Bool, flush: Bool, at: ToolbarItemPlacement.Own, boxes: [Box], parts: Bool)] { items.filter { all.contains($0.at) } }
        shows = !notes.hidden && !sought && (notes.title != nil || back != nil || seek.map { $0.at != .bottom } == true || !at(.leading, .cancel, .trailing, .confirm, .automatic, .principal, .pinned, .more, .last).isEmpty)
        middle = shows ? at(.principal).flatMap(\.boxes) : []
        (self.large, self.inRow) = (large && shows, inRow && shows)
        // What an app puts where a title is goes before the words that it said.
        let item = at(.title).flatMap(\.boxes).first, called = item ?? called
        isItem = item != nil
        (self.called, name) = (shows && middle.isEmpty ? called : nil, shows || seek?.on == true ? notes.title : nil)
        title = shows && middle.isEmpty && called == nil && !notes.noTitle ? notes.title.map { TitleBox($0, .own(.headline, .semibold, size: n.env.barWords - (notes.hasUnder ? 2 : 0)), notes.scheme, said: UINavigationBar.words(large: false), even: notes.hasUnder ? false : nil, n) } : nil
        big = (large || inRow) && shows ? at(.largeTitle).flatMap(\.boxes).first ?? notes.title.map { TitleBox($0, .own(.largeTitle, .bold, size: BarSize.title(letters, full: true) * (inRow && notes.hasUnder ? 22 / 34 : 1)), notes.scheme, said: UINavigationBar.words(large: true), least: inRow ? 0.6 : 1, n) } : nil
        let wide = at(.largeSubtitle).flatMap(\.boxes).first, small = at(.subtitle).flatMap(\.boxes).first, text = notes.under
        line = shows && middle.isEmpty && !notes.noTitle ? small ?? text.map { TitleBox($0, .own(.caption1, size: BarSize.under(n.env.textSize)), notes.scheme, ink: .secondaryLabel, even: false, n) } : nil
        bigLine = (large || inRow) && shows ? wide ?? text.map { TitleBox($0, .own(.caption2, .medium, size: BarSize.more(letters, full: true)), notes.scheme, ink: .secondaryLabel, even: true, n) } : nil
        self.more = bigLine == nil ? 0 : notes.more(letters)
        super.init(n)
        func pieces(_ all: [(bare: Bool, flush: Bool, at: ToolbarItemPlacement.Own, boxes: [Box], parts: Bool)]) -> [Piece] {
            var out: [Piece] = [], open = false
            for one in all {
                if one.parts { open = false; continue }
                for b in one.boxes {
                    if b.isSpacer { open = false; continue }
                    let loud = Self.isLoud(b, one.at)
                    if open, !loud, !one.bare, !one.flush, let last = out.last { last.cells.append(b) } else { let p = Piece([b]); (p.prominent, p.glass, p.isFlush) = (loud, !one.bare, one.flush); out.append(p) }
                    open = !loud && !one.bare && !one.flush
                }
            }
            return out
        }
        if shows {
            lead = pieces(at(.leading, .cancel))
            if let back { lead.insert(Piece([back]), at: 0); self.back = back }
            var loose = at(.trailing, .automatic) + at(.last)
            let dots = more.map { (bare: false, flush: false, at: ToolbarItemPlacement.Own.trailing, boxes: [$0], parts: false) }, last = pieces(at(.confirm))
            // What is always in the menu has it among the other buttons, and what had no room is in one that stands alone.
            func all(_ out: Bool) -> [Piece] { out ? pieces(loose) + pieces((dots.map { [$0] } ?? []) + at(.pinned)) + last : pieces(loose + (at(.more).isEmpty && !notes.items.contains(where: \.isAlways) ? [] : dots.map { [$0] } ?? []) + at(.pinned)) + last }
            trail = all(false)
            let taken = lead.reduce(2 * side - 12) { $0 + width($1, 44) + 12 }, whole = notes.items.filter { $0.at == .trailing || $0.at == .automatic } + notes.items.filter { $0.at == .last }
            func isOver(_ p: [Piece], dots: Bool) -> Bool { p.reduce(taken + (dots && more == nil ? 56 : 0)) { $0 + width($1, 44) + 12 } > room }
            if room > 0, isOver(trail, dots: false) {
                var left = loose.enumerated().flatMap { i, one in one.parts ? [] : one.boxes.indices.filter { !one.boxes[$0].isSpacer }.map { (i, $0, one.boxes[$0]) } }
                repeat {
                    guard let low = left.map({ whole[$0.0].rank }).min(), let k = left.lastIndex(where: { whole[$0.0].rank == low }) else { break }
                    let (i, j, b) = left.remove(at: k)
                    loose[i].boxes.removeAll { $0 === b }
                    spilled.append(Spill(of: ObjectIdentifier(whole[i].node), at: j))
                    trail = all(true)
                } while isOver(trail, dots: true)
            }
            fits = room
            if inRow { (lead, trail) = ([], lead + trail) }
        }
        if let seek, sought || seek.at != .bottom { lone = [seek.field] + (seek.end.map { [$0] } ?? []) }
        if !notes.noBottom, !sought {
            if let seek, seek.at == .bottom, !notes.items.contains(where: \.isSeek) { low.append(tiny ?? seek.field) }
            var apart = false
            for (k, one) in notes.items.enumerated().filter({ $0.element.at == .bottom }).map({ ($0.offset, items[$0.offset]) }) {
                if notes.items[k].isSeek { if let seek { low.append(tiny ?? seek.field) }; apart = false; continue }
                if one.parts { if ((notes.items[k].node as? any Told)?.toldValues[1] as? SpacerSizing) == .fixed { apart = true } else { low.append(nil); apart = false }; continue }
                for b in one.boxes {
                    let loud = Self.isLoud(b, one.at)
                    if b.isSpacer { low.append(nil); apart = false } else if !loud, !one.bare, !one.flush, !apart, case let last?? = low.last, !last.prominent, last.glass, !last.isFlush { last.cells.append(b) } else { let p = Piece([b]); (p.prominent, p.glass, p.isFlush, p.isApart, apart) = (loud, !one.bare, one.flush, apart && low.last.map { $0 != nil } == true, false); low.append(p) }
                }
            }
            let all = at(.status).flatMap(\.boxes)
            if !all.isEmpty { low.append(nil); let p = Piece(all); p.glass = false; low.append(p); low.append(nil) }
        }
    }
    /// The one that confirms has the tint for its ground: by its role, or by its place if it is a picture.
    private static func isLoud(_ b: Box, _ at: ToolbarItemPlacement.Own) -> Bool { (button(b) as? PressBox)?.pressed?.role == .confirm || at == .confirm && !says(b) }
    private static func isOn(_ b: Box) -> Bool { button(b)?.env.isEnabled != false }
    private static func button(_ b: Box) -> Box? { b is PressBox ? b : b.inside.lazy.compactMap(button).first }
    /// What lies over or under a picture doesn't matter.
    static func isPicture(_ b: Box) -> Bool { b is PictureBox || (b as? Layered).map { isPicture($0.own) } ?? ((b as? Marked)?.name != "labelled" && b.inside.count == 1 && isPicture(b.inside[0])) }
    private static func picture(_ b: Box) -> PictureBox? { !isPicture(b) ? nil : b as? PictureBox ?? (b as? Layered).map { picture($0.own) } ?? picture(b.inside[0]) }
    /// Whether there are words in it.
    static func says(_ b: Box) -> Bool { b is TextBox || b.inside.contains(where: says) }
    /// The field and its button where they are beside nothing else.
    private var lone: [Piece] = []
    /// The button that has the rows of a list edited
    private static func edits(_ b: Box) -> Bool { (b as? Marked)?.name == "edits" || b.inside.count == 1 && edits(b.inside[0]) }
    /// The button that leads back, or the one that ends a search
    func isEnd(_ p: Piece, _ c: Box) -> Bool { c === back || Self.edits(c) || p.cells.count == 1 && lone.contains { $0 === p } }
    private var pieces: [Piece] { lead + trail + low.compactMap { $0 } + lone + [seek?.scopes].compactMap { $0 } }
    override var inside: [Box] { own + [big, bigLine, title, called, line].compactMap { $0 } + middle + pieces.flatMap(\.cells) }
    /// For a test: what is on the screen, the bar at the top with what it has, and what is in the one at the bottom.
    var asked: (content: [NSObject], bar: (name: String, frame: CGRect, inside: [NSObject])?, low: [NSObject]) {
        // A button is as large as its room on the glass.
        func said(_ p: [Piece], low: Bool = false) -> [NSObject] {
            p.flatMap { p in shelled(p, low: low, zip(p.cells, p.rooms.count == p.cells.count ? p.rooms.map { $0 } : p.cells.map { _ in .null }).flatMap { c, r in
                let all = c.spoken(), isBack = c === back
                guard all.count == 1, !r.isNull, let v = all[0] as? Voiced, v.more?.kind == .button else { return [(c, r, all)] }
                var at = isBack ? p.frame : r.insetBy(dx: 0, dy: (r.height - (r.height == 48 && !Self.says(c) && !Self.isPicture(c) ? 38 : 36)) / 2)
                // A picture alone on its glass, and no label, is hardly larger than it is.
                if p.cells.count == 1, !isBack, Self.isPicture(c) { let w = p.prominent ? 36 : c.size(.unspecified).width + (r.height == 44 ? 4 : 2); at = CGRect(x: at.midX - w / 2, y: at.minY, width: w, height: at.height) }
                // The one that ends a search is as large as its glass lets it.
                if p.cells.count == 1, lone.contains(where: { $0 === p }) { let d: CGFloat = seek?.at != .bottom ? 0 : p.frame.height == 44 ? 4 : 5; at = p.frame.insetBy(dx: d, dy: d) }
                let seen = canvas.flatMap { b in b.view.window.map { b.view.convert(at, to: $0) } }
                v.more!.frame = seen
                // What opens a menu has a button in it.
                for case let one as Voiced in v.more!.inside ?? [] where one.more?.kind == .button { one.more!.frame = seen }
                return [(c, r, all)]
            }) }
        }
        let isGone = up > Self.high - 0.5, lead = isGone ? [] : lead, trail = isGone ? [] : trail
        // A drawer that isn't all open isn't told of, and what is beside a row of tabs is told of there.
        let isShut = isPulled && -gone < Self.high - 0.5
        let low = low.compactMap { $0 }, extra = isShut || isApart && Asked.isDeep ? [] : lone.filter { l in !low.contains { $0 === l } }, under = extra.filter { $0.frame.minY > frame.midY }, over = extra.filter { $0.frame.minY <= frame.midY }, up = lead + trail + over, has = shows || !up.isEmpty || seek?.scopes != nil, isBig = big != nil && isHigh
        let r = CGRect(x: span.minX, y: frame.minY + over_, width: span.width, height: (seek?.on == true ? 0 : Self.high) + (isBig ? tall : 0) + (over.isEmpty ? 0 : Self.high) + scoped)
        // What stands in the middle is one thing among the buttons. A large title that says nothing is there all the same, and its bar has the name of its class.
        let mid = isGone ? [] : middle.flatMap { $0.spoken() }, center = mid.count < 2 ? mid : [piece(name?.isEmpty == false ? .staticText : .other, name?.isEmpty == false ? name : nil, at: mid.reduce(.null) { $0.union(($1 as? Voiced)?.more?.frame ?? $1.accessibilityFrame) }, in: inOne(mid))], bare = big == nil && title == nil && large && shows && isHigh
        let blank = bare ? [piece(.staticText, " ", at: seen(CGRect(x: frame.minX + 16, y: r.minY + 57.667, width: 7.333, height: 40.667)))] : []
        // Who begins farther to the left is first. A view of the app's own under a large title is in a piece as wide as the bar.
        var named = isGone ? [] : (isBig ? big : title ?? called)?.spoken() ?? []
        if isBig, let bigLine { let all = bigLine.spoken(); named += bigLine is TitleBox ? all : [piece(.staticText, name, at: seen(CGRect(x: frame.minX + 16, y: bigLine.frame.minY - rises, width: frame.width - 32, height: bigLine.frame.height)), in: inOne(all))] }
        else if !isBig, !isGone, let line, let t = title ?? called { named = line.frame.minX < t.frame.minX - 0.34 ? line.spoken() + named : named + line.spoken() }
        if Asked.isDeep, let v = own.first?.node?.firstScroll?.scroll as? HostingScrollView {
            v.isFieldFree = big != nil && seek?.at == .under && seek?.on == false
            v.isUnderFree = holdsSearch && !isSought || shows && lead.isEmpty && trail.isEmpty && middle.isEmpty && seek?.on != true && (big == nil ? title == nil && called == nil : isHigh)
        }
        let all = own.flatMap { $0.spoken() }.dotsLast
        guard has else { return (all, nil, said(low + under, low: true)) }
        let unnamed = !bare && (!shows || title != nil) ? "" : env.told["oldStack"] != nil ? "_TtGC7SwiftUI19UIHosting" : "_TtGC7SwiftUI32NavigationStackHosting"
        let says: String = (big as? TitleBox)?.words ?? title?.words ?? name ?? env.told("stackName") ?? unnamed
        var inBar = said(lead) + named
        inBar += center
        inBar += said(trail + over)
        if let scopes = seek?.scopes { inBar += scopes.cells.flatMap { $0.spoken() } }
        inBar += blank
        return (all, (says, bare ? CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height + tall) : r, inBar), said(low + under, low: true))
    }
    /// What a row of tabs tells of the search beside it: the field and its button, each as large as its glass, and all of them.
    var beside: (all: [NSObject], frame: CGRect)? {
        guard isApart, let f = lone.first?.frame else { return nil }
        let all: [NSObject] = lone.map { p in
            let r = seen(p.frame), own = p.cells.flatMap { $0.spoken() }
            for case let v as Voiced in own { v.more = v.more ?? AskedPart(); v.more!.frame = r }
            return shell(r, [shell(r), shell(r)] + own)
        }
        let r = seen(lone.dropFirst().reduce(f) { $0.union($1.frame) })
        return ([shell(r, all)], r)
    }
    override func measure(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    /// How far down the bar begins: a sheet leaves some room over it.
    private var over_: CGFloat { lies ? 24 : env.told("barTop") ?? (apart ? 10 : canvas?.view.roomOverBar ?? 0) }
    /// The stack begins somewhere down the screen, with nothing over it that isn't clear: its bar is a little lower then.
    private(set) var apart = false
    /// The phone lies on its side: the bars go from edge to edge, and what is in the lower one is as high as in the upper.
    private var lies: Bool { env.verticalSizeClass == .compact && !isKeys }
    /// From where to where the bars go, and how far from there their buttons are.
    private var span = CGRect.zero
    private var side: CGFloat { lies ? 38 : 16 }
    static func tall(_ e: EnvironmentValues) -> CGFloat { BarSize.large(e.textSize, full: true) }
    /// How high the large title is, with what is under it
    private var tall: CGFloat { inRow ? 0 : BarSize.large(letters, full: true) + more }
    /// Whether the title is the small one, and, for who touches it or asks, whether the large one is still there. That in the row goes with the first step.
    private var isSmall: Bool { inRow ? gone > 0.5 : gone >= tall }
    private var isHigh: Bool { inRow ? !isSmall : gone < tall - 10 }
    static let high: CGFloat = 54

    override func place(_ g: Ground) {
        apart = !lies && frame.minY > g.safe.minY + 0.5 && frame.minY > g.whole.minY + 0.5
        // It is a view of UIKit's, which lies on whole px.
        let frame = apart ? CGRect(x: self.frame.minX, y: onPixels.minY, width: self.frame.width, height: self.frame.maxY - onPixels.minY) : self.frame
        span = lies ? CGRect(x: g.whole.minX, y: frame.minY, width: g.whole.width, height: frame.height) : frame
        if fits > 0, span.width > 0, fits != span.width, !spilled.isEmpty || trail.count + lead.count > 1, let host = node?.host, span.width == host.view.bounds.width { host.settled { [weak node] in (node as? any Overflows)?.refits() } }
        let lower: (high: CGFloat, up: CGFloat, side: CGFloat, over: CGFloat) = lies ? (44, 68, 38, 52) : (48, 76, 28, 56)
        // Under the title the field has a bar of its own, and it takes the title's place while one searches.
        let freed = slides?.frees == true ? up : 0
        let under = seek.map { $0.at != .bottom && $0.on } == true, field: CGFloat = (under || seek?.at == .under ? Self.high : 0) + scoped, seeksLow = seek.map { $0.at == .bottom && $0.on } == true
        let top = shows || field > 0 || seeksLow ? over_ + (shows ? Self.high : 0) + field + (large ? tall : 0) - freed : 0, hasLow = !low.isEmpty || seeksLow
        // The room of the buttons at the bottom goes from the edge of the screen, not from where it is safe.
        let end = g.whole.maxY > frame.maxY && abs(g.safe.maxY - frame.maxY) < 0.5 ? g.whole.maxY : frame.maxY, keys = g.own != nil
        // Over the keys the field is at their edge.
        // Beside a row of tabs it takes nothing from what scrolls, and what is under it fades all the same.
        let bottom = !hasLow || isApart ? 0 : seeksLow && keys ? lower.up - 10 : max(0, frame.maxY - (end - lower.up - 10))
        var g2 = g
        let room = CGRect(x: frame.minX, y: frame.minY + top, width: frame.width, height: max(0, frame.height - top - bottom))
        g2.safe = CGRect(x: g.safe.minX, y: top > 0 ? room.minY : g.safe.minY, width: g.safe.width, height: (hasLow ? room.maxY : g.safe.maxY) - (top > 0 ? room.minY : g.safe.minY))
        g2.slid = freed
        if isApart { g2.kept.bottom -= keys ? lower.over : -7 }
        // A field over the keys takes nothing either, and nor do these, from what says how far somebody scrolled: measured.
        g2.tools = hasLow && !isApart && (!keys || seeksLow) ? max(0, (keys ? g.whole : g.safe).maxY - room.maxY) : 0
        g2.isSearched = seek.map { $0.at == .bottom } == true && !isApart
        if hasLow, g.own != nil { g2.own = max(room.maxY, end - lower.up - 10) }
        var place = room
        if let n = own.first?.node, let screen = (node as? any Covers)?.screen(of: n), let (how, step) = screen.host?.step(of: screen, large || lies) {
            // Counted on a large title, or on nothing yet
            if step == 1 { place = CGRect(x: room.minX, y: frame.minY + over_ + Self.high + tall, width: room.width, height: max(0, room.maxY - frame.minY - over_ - Self.high - tall)); g2.safe = place }
            else { place = how == .first ? .zero : g.whole; (g2.whole, g2.safe) = (place, place) }
        }
        for one in own { let p = ProposedViewSize(place.size), s = one.size(p); one.put(CGPoint(x: place.midX - s.width / 2, y: place.midY - s.height / 2), p, g2, by: self) }

        let y = frame.minY + over_
        func lay(_ p: Piece, _ x: CGFloat, _ y: CGFloat, _ high: CGFloat) {
            let deep = high == 44
            p.rooms = []
            if p.isFlush {
                let w = width(p, high), r = CGRect(x: x, y: y, width: w, height: high), s = p.cells[0].size(.unspecified)
                (p.rooms, p.frame) = ([r], r)
                return p.cells[0].put(CGPoint(x: r.midX - s.width / 2, y: r.midY - s.height / 2), .unspecified, g, by: self)
            }
            var at = x + (p.glass ? deep ? 4 : 5 : 0)
            for c in p.cells {
                let s = c.size(.unspecified), w = wide(c, alone: p.cells.count == 1, high), r = CGRect(x: at, y: y, width: w, height: high)
                p.rooms.append(r)
                let top = r.midY - s.height / 2
                if c !== back, let i = Self.picture(c), !i.image.stretches, let out = i.image.sign(i.env)?.insets(i.env.symbolLook) { i.nudge = ((top + (out.bottom - out.top) / 2) * 3 + 0.01).rounded() / 3 - top }
                c.put(CGPoint(x: r.midX - s.width / 2, y: top), .unspecified, g, by: self)
                at = r.maxX + (deep ? 16 : 14)
            }
            p.frame = CGRect(x: x, y: y, width: width(p, high), height: high)
        }
        var x = span.minX + side, right = span.maxX - side
        for p in lead { lay(p, x, y, 44); x = p.frame.maxX + 12 }
        for p in trail.reversed() { right -= width(p, 44); lay(p, right, y, 44); right -= 12 }
        // The title is in the middle if there is room for all of it, else right after the first buttons, or where they would begin.
        for one in [title, called].compactMap({ $0 }) + middle {
            let p = ProposedViewSize(width: max(0, right - x), height: nil), s = one.size(p), below = line?.size(p), first = ((one as? TitleBox)?.font.lineHeight).map { ($0 * 3 - 0.01).rounded(.up) / 3 } ?? (isItem && one === called ? s.height : 18), wide = max(s.width, below?.width ?? 0)
            var at = leads ? x : span.midX - wide / 2
            if at < x || at + wide > right { at = x }
            let top = y + 22 - (below.map { $0.height + first } ?? s.height) / 2
            // Words in the middle begin on the px before it.
            let px = max(1, env.displayScale)
            func middle(_ w: CGFloat) -> CGFloat { let x = at + (wide - w) / 2; return one === title ? (x * px + 0.01).rounded(.down) / px : x }
            one.put(CGPoint(x: middle(s.width), y: top), p, g, by: self)
            if let line, let below { line.put(CGPoint(x: middle(below.width), y: top + first), p, g, by: self) }
        }
        if let big, inRow {
            let p = ProposedViewSize(width: max(0, right - x), height: nil), s = big.size(p), below = bigLine?.size(p), top = ((y + 22 - (s.height + (below?.height ?? 0)) / 2) * 3).rounded() / 3
            big.put(CGPoint(x: x, y: top), p, g, by: self)
            if let bigLine { bigLine.put(CGPoint(x: x, y: top + s.height - 1 / 3), p, g, by: self) }
        } else if let big { let p = ProposedViewSize(width: frame.width - 32, height: nil); big.put(CGPoint(x: frame.minX + 16, y: y + Self.high + (bigLine == nil ? BarSize.lead(letters, full: true) : bigLine is TitleBox ? BarSize.leadOfTwo(letters, full: true) : 11.5)), p, g, by: self)
            if let bigLine { let s = bigLine.size(p); bigLine.put(CGPoint(x: bigLine is TitleBox ? frame.minX + 16 : frame.midX - s.width / 2, y: big.frame.minY + BarSize.moreTop(letters, full: true)), p, g, by: self) }
        }
        func lay(field f: Piece, _ r: CGRect) {
            f.frame = r
            f.cells[0].put(r.origin, ProposedViewSize(r.size), g, by: self)
        }
        if let first = lone.first {
            // On its side the phone has more room than the field wants, and that is in the middle.
            let low = seeksLow, wide: CGFloat = lone.count > 1 ? 594 : 440, side: CGFloat = low ? lies ? max(38, frame.width / 2 - wide / 2) : keys ? 8 : 28 : 16, high: CGFloat = low ? lower.high : 44
            // Beside a row of tabs the field is between the small tab and its own button, and on a phone that lies on its side it ends with what is safe.
            let isBeside = isApart && low && !keys, from = isBeside ? lies ? frame.width - 440 : side + lower.high + 12 : side
            let y = low ? keys ? frame.maxY - lower.over : end - (isBeside && lies ? 64 : lower.up) : y + (shows ? Self.high : 0) + (large && !low ? tall - (isPulled ? 0 : max(0, min(tall, gone))) : 0) - (low ? 0 : up), far = frame.maxX - (isBeside && lies ? 0 : side)
            if lone.count > 1 { lay(lone[1], far - high, y, high) }
            if let scopes = seek?.scopes {
                // With the field at the bottom they are all that the bar has; those that came with the first letter are a little narrower there.
                let side: CGFloat = !low ? side : env(of: scopes).told("searchScopes", 1).map { (a: SearchScopeActivation) in a.own == 2 } == true ? 16 : 23
                lay(field: scopes, CGRect(x: frame.minX + side, y: low ? frame.minY + over_ : y + Self.high, width: frame.width - 2 * side, height: 36))
            }
            lay(field: first, CGRect(x: frame.minX + from, y: y, width: max(0, far - (lone.count > 1 ? high + (isApart && keys ? 8 : low ? 12 : 11) : 0) - frame.minX - from), height: high))
        }
        if let first = low.firstIndex(where: { $0?.isField == true }), let field = low[first] {
            // The field has all the room that the others leave.
            let all = low.compactMap { $0 }, others = all.reduce(0) { $0 + ($1 === field ? 0 : width($1, lower.high)) }, y = end - lower.up, side = lies && all.count == 1 ? max(38, (span.width - 440) / 2) : lower.side
            var x = span.minX + side
            for p in all {
                if p === field { lay(field: p, CGRect(x: x, y: y, width: max(0, span.width - 2 * side - others - 12 * CGFloat(all.count - 1)), height: lower.high)) } else { lay(p, x, y, lower.high) }
                x = p.frame.maxX + 12
            }
        } else if !low.isEmpty {
            let y = isKeys ? frame.minY : end - lower.up, side: CGFloat = isKeys ? 16 : lower.side, all = low.compactMap { $0 }, taken = all.reduce(0) { $0 + width($1, lower.high) + ($1.isApart ? 12 : 0) }, gaps = low.filter { $0 == nil }.count
            let room = max(0, span.width - 2 * side - taken), one = gaps > 0 ? room / CGFloat(gaps) : 0
            // What is in the middle begins at a whole px.
            func whole(_ x: CGFloat) -> CGFloat { let k = max(1, env.displayScale); return (x * k + 1e-4).rounded() / k }
            var x = gaps > 0 ? span.minX + side : whole(span.midX - (taken + 12 * CGFloat(max(0, all.count - 1))) / 2)
            for (i, p) in low.enumerated() {
                guard let p else { x += one; continue }
                let w = width(p, lower.high)
                if p.isApart { x += 12 }
                // One alone between two gaps is in the middle of the screen.
                if gaps == 2, i > 0, low[i - 1] == nil, i + 1 < low.count, low[i + 1] == nil { lay(p, whole(span.midX - w / 2), y, lower.high) } else { lay(p, x, y, lower.high) }
                x += w
            }
        }
        // The glass goes where what lies on it is.
        if turned { for p in pieces { p.frame = mirrored(p.frame, g); p.rooms = p.rooms.map { mirrored($0, g) } } }
    }
    /// The room of a button: words have some on both sides, a picture is no narrower than the glass is high.
    private func wide(_ b: Box, alone: Bool, _ high: CGFloat) -> CGFloat {
        let w = b.size(.unspecified).width, deep = high == 44, alone = alone && !isMore(b)
        guard b.isButton else { return max(deep ? 36 : 38, w) }
        if alone { return Self.says(b) ? w + (deep ? 24 : 22) : max(deep ? 36 : 38, w) }
        return max(deep ? 36 : 38, w + (deep ? 14 : 16))
    }
    private func isMore(_ b: Box) -> Bool { b === more_ }
    private func width(_ p: Piece, _ high: CGFloat) -> CGFloat {
        let deep = high == 44
        if p.isFlush { return max(high, p.cells[0].size(.unspecified).width) }
        return p.cells.reduce(p.glass ? deep ? 8 : 10 : 0) { $0 + wide($1, alone: p.cells.count == 1, high) } + CGFloat(p.cells.count - 1) * (deep ? 16 : 14)
    }
    private func env(of p: Piece) -> EnvironmentValues { p.cells[0].env }
    func glass(under p: CGPoint) -> CGRect? { pieces.first { $0.frame.contains(p) }?.frame }
    /// The button whose room this is in, larger than what it shows.
    func cell(at p: CGPoint) -> Box? { for one in pieces { for (i, r) in one.rooms.enumerated() where r.contains(p) { return one.cells[i] } }; return nil }

    /// How far what scrolls under the bar went, from where it is at rest.
    private var gone: CGFloat {
        guard let n = own.first?.node, let v = n.firstScroll?.scroll, v.bounds.width > 0 else { return 0 }
        return v.contentOffset.y + v.contentInset.top - ((v as? HostingScrollView)?.drawer ?? 0)
    }
    /// A drawer that isn't all open has nothing to touch.
    override func hides(_ b: Box) -> Bool { up > Self.high / 2 && (b === title || b === called || b === line || middle.contains { $0 === b } || (lead + trail).contains { $0.cells.contains { $0 === b } }) || (b === title || b === called || b === line) && big != nil && isHigh || (b === big || b === bigLine) && !isHigh || isPulled && b === seek?.field.cells[0] && -gone < Self.high - 0.5 }
    /// The screen without its buttons, and each piece of those.
    func picture(_ scale: CGFloat) -> (DisplayList, PageTurn.Buttons) { (drawn(scale) { page($0) }, parts(scale)) }
    private func parts(_ scale: CGFloat) -> PageTurn.Buttons { pieces.map { p in PageTurn.Button(at: p.frame, plate: drawn(scale) { buttons([p], $0, signs: false) }, sign: drawn(scale) { buttons([p], $0, plates: false) }) } }
    func look(_ pen: Pen) {
        guard let t = (node as? any Turns)?.turn, t.isMoving, let whole = canvas?.view.bounds else { page(pen); return pen.live { [weak self] in if let self { buttons(pieces, $0) } } }
        // It goes on under what isn't safe, if it reaches that.
        let safe = canvas?.view.safeAreaInsets ?? .zero, top = frame.minY <= whole.minY + safe.top + 0.5 ? whole.minY : frame.minY, end = frame.maxY >= whole.maxY - safe.bottom - 0.5 ? whole.maxY : frame.maxY
        var t = t, away: ZoomKey?
        if t.back, let k = (node as? any Turns)?.zoomed, let n = own.first?.node, let v = canvas?.view, let s = ZoomSource(k, under: n) { (t.zoom, away) = (s.zoom(in: v, pen.scale), k) }
        t.look(into: pen.list, CGRect(x: frame.minX, y: top, width: frame.width, height: end - top), ground: Looks.ink(.systemBackground, env.traits), scale: pen.scale, turned: turned, buttons: parts(pen.scale)) { ZoomSource.without(away) { page(pen) } }
    }
    /// What there is of it only as long as one doesn't search, or as one does.
    func leftover(_ scale: CGFloat) -> DisplayList {
        drawn(scale) { pen in
            if isSought { if let end = seek?.end { buttons([end], pen) }; return }
            if let big, !isSmall { pen.list.save(); pen.list.transform(CGAffineTransform(translationX: 0, y: inRow ? 0 : -pen.snap(rises))); Self.look(big, pen); bigLine?.write(pen); pen.list.restore() } else { title?.look(pen); line?.write(pen) }
        }
    }
    /// How far the title goes with what is under it: it stays as the drawer opens.
    private var rises: CGFloat { let g = gone; return !isPulled || g > 0 ? g : min(0, g + Self.high) }
    private func drawn(_ scale: CGFloat, _ f: (Pen) -> Void) -> DisplayList { let l = DisplayList(); f(Pen(list: l, scale: scale)); return l }
    private func page(_ pen: Pen) {
        for one in own { one.write(pen) }
        pen.live { [weak self] in self?.head($0) }
    }
    /// Whether what goes under its bar is that
    func covers(_ n: any Scrolls) -> Bool { shows && own.first?.node?.firstScroll === n }
    /// What lies over the page, and depends on how far that is scrolled.
    private func head(_ pen: Pen) {
        (node as? any Turns)?.rest?.look(into: pen.list)
        let e = env, dark = e.colorScheme == .dark, gone = pen.snap(gone), list = pen.list, up = up, bar = frame.minY + over_ + Self.high - up, edge = bar + (seek?.at == .under ? Self.high : 0) + scoped
        let hand: (small: CGFloat, large: CGFloat) = big == nil ? (1, 0) : (node as? any Turns)?.handover(of: own.first?.node).at(isSmall, moves: Box.isDrawn && canvas?.view.window != nil && UIView.areAnimationsEnabled) ?? (isSmall ? (1, 0) : (0, 1))
        if shows {
            // A hard edge is there before anything has gone under it.
            let edges = own.first?.node?.firstScroll?.env.edges[.top], isHard = edges == .hard && !large, stuck = PinBox.stuck(in: own.first?.node?.firstScroll, by: self)
            let share = stuck != nil ? max(0, min(1, gone / 16)) : big != nil && !climbs ? hand.small : max(0, min(1, (gone - (big != nil ? tall : 0) - (climbs ? Self.high : 0)) / 16))
            if share > 0, let scheme { node?.host?.hour = scheme == .dark ? .lightContent : .darkContent }
            let said = ground == nil ? UINavigationBar.ground(scrolled: share > 0, env.lit(scheme).traits) : nil
            // It ends under the header that stays there, and lies over a large title as long as that is there too.
            func veil() {
                guard said == nil, share > 0 || isHard, ground == nil, !Box.goesOn(own, edge) else { return }
                let dark = scheme.map { $0 == .dark } ?? dark, top = canvas?.view.bounds.minY ?? 0, r = CGRect(x: span.minX, y: top, width: span.width, height: max(edge, stuck.map { pen.snap($0.ends) } ?? edge) - top), safe = canvas?.view.window?.safeAreaInsets.top ?? 0, color = own.first?.node?.firstScroll?.veilGround ?? VeilGround(CGColor(gray: dark ? 0 : 1, alpha: 1))
                switch edges { case .hidden: break; case .soft: list.softened(under: r, dark: dark, by: .bar, ground: color, safe: safe); default: list.scrolled(under: r, isHard ? 1 : share, dark: dark, ground: color, safe: safe, scale: pen.scale) }
            }
            if stuck == nil { veil() }
            if let big, hand.large > 0 {
                if hand.large < 1 { list.layer(opacity: hand.large) } else { list.save() }
                // Under a ground of its own it is nowhere else. Without one it goes on under the buttons.
                if gone > 0, !inRow, said != nil || ground != nil { list.clip(.rect(CGRect(x: frame.minX, y: bar, width: frame.width, height: tall))) }
                if !inRow { list.transform(CGAffineTransform(translationX: 0, y: -pen.snap(rises))) }
                Self.look(big, pen)
                bigLine?.write(pen)
                list.restore()
            }
            if stuck != nil { veil() }
            // The app's own ground goes over the large title too, and so does one that is said of all bars.
            let under = edge + (large ? max(0, tall - max(0, gone)) : 0), top = canvas?.view.bounds.minY ?? frame.minY
            if let said, let said { list.fill(.rect(CGRect(x: span.minX, y: top, width: span.width, height: under - top)), .color(said)) }
            if let c = Stamps.ink(\UINavigationBar.backgroundColor, env.lit(scheme).traits) { list.fill(.rect(CGRect(x: span.minX, y: frame.minY + over_, width: span.width, height: under - frame.minY - over_)), .color(c)) }
            if let ground, stays || share > 0 {
                let e = env.lit(scheme), all = CGRect(x: span.minX, y: top, width: span.width, height: under - top)
                if !stays { list.layer(opacity: share) }
                pen.fill(.rect(pen.snap(all)), in: all, pen.dye(ground, e), e)
                if !stays { list.restore() }
            }
            stuck?.write(pen)
        }
        guard up < Self.high else { return }
        if up > 0 { rising(list, pen) }
        defer { if up > 0 { list.restore() } }
        for one in middle { one.write(pen) }
        guard title ?? called != nil else { return }
        Handover.small(hand.small, into: list) {
            if let title { title.look(pen) } else { called?.write(pen) }
            line?.write(pen)
        }
    }
    /// What stands in a bar that gets small goes up with what is under it, and fades and loses its edges on the way. Measured on Apple's simulator (iOS 27.2).
    private func rising(_ list: DisplayList, _ pen: Pen) {
        list.layer(opacity: 1 - up / Self.high, filters: [.blur(4 * up / Self.high)])
        list.transform(CGAffineTransform(translationX: 0, y: -pen.snap(up)))
    }
    /// On glass the prompt is made of what is under it.
    private func prompt(_ b: Box, _ v: CGFloat?) { if let f = (b as? HostedBox)?.view as? UITextField {
        f.vibrance = v
        f.attributedPlaceholder = f.placeholder.map { NSAttributedString(string: $0, attributes: v != nil ? [.font: f.font ?? .systemFont(ofSize: 17)] : [.font: f.font ?? .systemFont(ofSize: 17), .foregroundColor: UIColor.secondaryLabel]) }
    } else { b.inside.forEach { prompt($0, v) } } }
    /// The field as it comes out under the title: a bar first, and words once it is nearly as high as it will be.
    private func drawer(_ b: Box, _ pen: Pen) {
        let r = b.frame, out = b.going == nil && isPulled ? -gone : Self.high, high = max(0, min(r.height, out - 10)), list = pen.list
        guard high > 0 else { return }
        let at = pen.snap(CGRect(x: r.minX, y: r.minY + max(0, out - Self.high), width: r.width, height: high)), words = min(1, (high - 34) / 10)
        list.fill(Looks.capsule(at), .color(Looks.ink(.tertiarySystemFill, env.traits)))
        guard words > 0 else { return }
        list.layer(opacity: words)
        list.transform(CGAffineTransform(translationX: at.minX - r.minX, y: at.midY - r.midY))
        b.write(pen)
        list.restore()
    }
    /// With or without their glass, and what lies on it. One that a finger lifts is all in one.
    private func buttons(_ pieces: [Piece], _ pen: Pen, plates: Bool = true, signs: Bool = true) {
        let e = env.lit(scheme), dark = e.colorScheme == .dark, list = pen.list
        if let b = seek?.field.cells[0] { prompt(b, isFlat ? nil : dark ? 0.35 : 0.44) }
        let up = up
        for p in pieces {
            // Those beside the title go with it.
            let goes = up > 0 && (lead + trail).contains { $0 === p }
            if goes { if up >= Self.high { continue }; rising(list, pen) }
            defer { if goes { list.restore() } }
            if p.isField, isFlat { if signs { drawer(p.cells[0], pen) }; continue }
            if isFlat, p === seek?.end { if signs { list.fill(Looks.capsule(pen.snap(p.frame)), .color(Looks.ink(.tertiarySystemFill, env.traits))); p.cells.forEach { $0.write(pen) } }; continue }
            guard p.glass else { if signs { p.cells.forEach { $0.write(pen) } }; continue }
            // The glass goes where what lies on it is on its way to.
            let first = p.cells[0], at = first.frame, to = first.spot
            let r = pen.snap(p.isField ? at : p.frame.offsetBy(dx: at.midX - to.midX, dy: at.midY - to.midY)), all = p.isField ? [] : p.cells.compactMap { (Self.button($0) as? PressBox)?.pressed }
            let up = all.first { $0.lift.isUp }
            func own() {
                if plates || up != nil, !(p.cells.count == 1 && all.first?.isAway == true) { Looks.glass(into: list, Looks.capsule(r), tint: p.prominent ? e.tintInk : nil, off: p.prominent && !Self.isOn(p.cells[0]), dark: dark) }
                if signs { for c in p.cells { c.write(pen) } }
            }
            // The one that the finger is on, or was until now.
            if let up { if signs { up.lift.paint(r, dark: dark, tinted: p.prominent, bar: true, into: list, own) } } else { own() }
        }
    }
}
/// The buttons over the keys: they are of the app's own tree, and lie in the keyboard's window.
final class KeysRow: UIView {
    private weak var host: Host?
    private lazy var canvas = Board(self)
    private var row: ScreenBox?, had: [Notes.Item] = []
    init(_ h: Host) { host = h; super.init(frame: CGRect(x: 0, y: 0, width: 0, height: 48)) }
    required init?(coder: NSCoder) { unready() }
    func fill(_ items: [Notes.Item], _ root: Node) {
        var n = Notes(under: nil)
        (n.items, had) = (items, items)
        row = ScreenBox([], back: nil, n, large: false, keys: true, root)
        place()
    }
    private func place() {
        guard let row, bounds.width > 0 else { return }
        canvas.start()
        row.put(.zero, ProposedViewSize(bounds.size), Ground(canvas: canvas, whole: bounds, safe: bounds), by: nil)
        canvas.settle()
        setNeedsDisplay()
    }
    override func layoutSubviews() { super.layoutSubviews(); place() }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { seen { row?.write(Pen(list: list, scale: scale)) } }
    override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let v = row?.under(p, self, event); return v === self && row?.cell(at: p) == nil ? nil : v }
    override var accessibilityElements: [Any]? { get { row?.spoken() } set {} }
    override var isMultipleTouchEnabled: Bool { get { true } set {} }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { if let row { host?.finger(t, self, row) } }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { if let row { host?.finger(t, self, row) } }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { if let row { host?.finger(t, self, row) } }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { if let row { host?.finger(t, self, row) } }
}
extension Box {
    /// A button, or one with something around it.
    var isButton: Bool { self is PressBox || (self as? Around)?.own.isButton == true }
}
extension ScrollNode.ScrollBox {
    /// Without a bar, what goes under the hour and the battery loses its edges little by little.
    /// `isAlone`: what keeps its beginning from the hour is never seen.
    func fades(_ pen: Pen, isAlone: Bool = false) {
        guard isUnderHour(isAlone: isAlone), let w = view.window else { return }
        let r = view.convert(view.bounds, to: canvas?.view), dark = env.colorScheme == .dark, top = w.safeAreaInsets.top, stuck = PinBox.stuck(in: node as? any Scrolls, by: self)
        let under = CGRect(x: r.minX, y: r.minY, width: r.width, height: stuck.map { pen.snap($0.ends) - r.minY } ?? max(0, top - view.convert(view.bounds, to: w).minY)), ground = (node as? ScrollNode)?.veilGround ?? view.veilGround
        switch env.edges[.top] {
        case .hidden: break
        case .hard: pen.list.scrolled(under: under, 1, dark: dark, ground: ground, safe: top, scale: pen.scale)
        case .soft: pen.list.softened(under: under, dark: dark, by: .bar, ground: ground, safe: top)
        case .usual: if stuck != nil { pen.list.scrolled(under: under, 1, dark: dark, ground: ground, safe: top, scale: pen.scale) } else { pen.list.blurred(under: under, dark: dark, ground: ground) }
        }
        stuck?.write(pen)
    }
    func isUnderHour(isAlone: Bool = false) -> Bool {
        guard let w = view.window, isAlone || view.contentInset.top <= w.safeAreaInsets.top + 0.5 else { return false }
        return view.isUnderHour
    }
}
