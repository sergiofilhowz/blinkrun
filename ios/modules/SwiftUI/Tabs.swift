@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// Several screens of which one shows: chosen from a row of glass at the bottom, or by turning pages.

public struct TabRole: Hashable, Sendable { let own: Int; public static let search = Self(own: 0); public static var prominent: Self { Self(own: 1) } }
nonisolated public struct Tab<Value: Hashable, Content: View, Label: View>: TabContent, Basic {
    public typealias TabValue = Value
    let value: Value?, role: TabRole?, content: Content, label: Label
    public nonisolated init(value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.value, self.role, self.content, self.label) = (value, role, content(), label()) }
}
extension Tab { @_disfavoredOverload public nonisolated init<T: Hashable>(value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) where Value == T? { self.init(value: Optional(value), role: role, content: content, label: label) } }
extension Tab where Value == Never { public nonisolated init(role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (value, self.role, self.content, self.label) = (nil, role, content(), label()) } }
extension Tab where Label == DefaultTabLabel {
    public nonisolated init(_ t: LocalizedStringKey, systemImage: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    public nonisolated init(_ t: LocalizedStringKey, image: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    public nonisolated init(_ t: LocalizedStringKey, image: ImageResource, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, systemImage: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, image: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, image: ImageResource, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, systemImage: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, image: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, image: ImageResource, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    // Of a choice that may be none.
    @_disfavoredOverload public nonisolated init<T: Hashable>(_ t: LocalizedStringKey, systemImage: String, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    @_disfavoredOverload public nonisolated init<T: Hashable>(_ t: LocalizedStringKey, image: String, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<T: Hashable>(_ t: LocalizedStringKey, image: ImageResource, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<T: Hashable>(_ t: LocalizedStringResource, systemImage: String, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    @_disfavoredOverload public nonisolated init<T: Hashable>(_ t: LocalizedStringResource, image: String, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<T: Hashable>(_ t: LocalizedStringResource, image: ImageResource, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, T: Hashable>(_ t: S, systemImage: String, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, T: Hashable>(_ t: S, image: String, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol, T: Hashable>(_ t: S, image: ImageResource, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(value: Optional(value), role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
}
extension Tab where Value == Never, Label == DefaultTabLabel {
    public nonisolated init(_ t: LocalizedStringKey, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    public nonisolated init(_ t: LocalizedStringKey, image: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    public nonisolated init(_ t: LocalizedStringKey, image: ImageResource, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, image: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init(_ t: LocalizedStringResource, image: ImageResource, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, systemImage: systemImage)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, image: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ t: S, image: ImageResource, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(own: SwiftUI.Label(t, image: image)) } }
}
/// The tab to search in has its name and picture from the system.
extension Tab where Label == DefaultTabLabel { public nonisolated init(value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(role: role) } } }
extension Tab where Value == Never, Label == DefaultTabLabel { public nonisolated init(role: TabRole?, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(role: role) } } }
nonisolated public struct DefaultTabLabel: View {
    private let own: SwiftUI.Label<Text, Image>?, role: TabRole?
    init(role: TabRole?) { (own, self.role) = (nil, role) }
    init(own: SwiftUI.Label<Text, Image>) { (self.own, role) = (own, nil) }
    public var body: some View { if let own { own } else if role == .search { SwiftUI.Label(String(system: "Search", as: "tab"), systemImage: "magnifyingglass") } }
}
extension Tab: Made { func made(_ n: Node) -> some View { let l = label, room = Begins(content: content).environment(\.searchLink, role == .search ? n.env.told("searchLink") : nil).kept("tabRole", role); if let value { room.tabItem { l }.tag(value) } else { room.tabItem { l } } } }
/// What is in a tab: it begins when the tab shows for the first time, and is there from then on.
struct Begins<C: View>: Basic { let content: C }
extension Begins: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { BeginsNode<C>(Self.self, up, host, env) } }
@MainActor protocol Beginning: Node { func begin() }
@MainActor enum Trees { static var made: Int32 = 0 }
final class BeginsNode<C: View>: OneNode, Beginning {
    override var begins: Bool { true }
    private let count: Int32 = { Trees.made += 1; return Trees.made }()
    override var no: Int32 { count }
    private var view: C?, hasBegun = false
    override func take(_ v: Any, _ env: EnvironmentValues) { (view, self.env, waiting) = ((v as? Begins<C>)?.content, env, false); again() }
    override func again() { if hasBegun, let view { kid = grow(kid, view, env, self) } }
    func begin() { if !hasBegun { hasBegun = true; again(); reshaped() } }
    override func makeBoxes() -> [Box] { let all = kid?.boxes ?? []; return [all.count == 1 ? all[0] : Stack(.vertical, HorizontalAlignment.center.id, nil, all, self)] }
    override func ended() { view = nil }
}
extension Node { var beginning: (any Beginning)? { self as? any Beginning ?? kids.lazy.compactMap(\.beginning).first } }

public struct TabView<SelectionValue: Hashable, Content: View>: Basic {
    let selection: Binding<SelectionValue>?, content: Content
    public nonisolated init(selection: Binding<SelectionValue>?, @ViewBuilder content: () -> Content) { (self.selection, self.content) = (selection, content()) }
    public nonisolated init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { (self.selection, self.content) = (selection, content()) }
}
extension TabView where SelectionValue == Int { public nonisolated init(@ViewBuilder content: () -> Content) { (selection, self.content) = (nil, content()) } }
@MainActor @preconcurrency public protocol TabViewStyle {}
nonisolated public struct DefaultTabViewStyle: TabViewStyle { public nonisolated init() {} }
nonisolated public struct PageTabViewStyle: TabViewStyle {
    public struct IndexDisplayMode: Sendable { let own: Int; public static let automatic = Self(own: 0), always = Self(own: 1), never = Self(own: 2) }
    let dots: IndexDisplayMode
    public nonisolated init(indexDisplayMode: IndexDisplayMode = .automatic) { dots = indexDisplayMode }
}
extension TabViewStyle where Self == DefaultTabViewStyle { public nonisolated static var automatic: Self { Self() } }
extension TabViewStyle where Self == PageTabViewStyle { public nonisolated static var page: Self { Self() }; public nonisolated static func page(indexDisplayMode: PageTabViewStyle.IndexDisplayMode) -> Self { Self(indexDisplayMode: indexDisplayMode) } }

/// Has a row of tabs of its own.
@MainActor protocol Tabbed: Node { var hasRow: Bool { get }; func isNamed(_ i: Int) -> Bool; /* Whether a screen is in the tab to search in, which stands apart from the others, and whether in the one that shows: both are asked as the screens are made. */ func hasApart(_ n: Node) -> Bool; func hasShown(_ n: Node) -> Bool }
extension TabView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { TabsNode<SelectionValue, Content>(Self.self, up, host, env) } }

/// What the row shows of a tab.
struct TabFace: Equatable {
    var words = "", picture: String?, own: Image?, badge: String?, isSearch = false, isPinned = false, /* stands apart from the others */ isProminent = false
    /// What is carried opens a tab that it rests over, if the app says so.
    var springs = SpringLoadingBehavior.automatic
    var drops: TabDrop?
    /// What is told of its badge: a number is one of things.
    var told: String { badge.map { n in Int(n).map { String(system: "{0} items", one: "{0} item", $0) } ?? n } ?? "" }
}
/// What a tab would have let go over it, and who gets it then.
struct TabDrop: Equatable {
    let types: [UTType], taker: @MainActor () -> (any DropDelegate)?
    static func == (a: Self, b: Self) -> Bool { a.types == b.types }
}
/// Who it is that gets it is asked as late as it gets it.
private struct LateDrop: DropDelegate { let to: TabDrop; func performDrop(info: DropInfo) -> Bool { to.taker()?.performDrop(info: info) ?? false } }
extension View { @ViewBuilder func takes(_ d: TabDrop?) -> some View { if let d { onDrop(of: d.types, delegate: LateDrop(to: d)) } else { self } } }
/// Has a row of tabs that gets small, or large again, as somebody scrolls.
@MainActor protocol Shrinking: Node { func scrolled(_ v: UIScrollView); func goes(_ v: UIScrollView, _ now: UIScrollView.Going) }
extension Shrinking { func goes(_ v: UIScrollView, _ now: UIScrollView.Going) {} }

final class TabsNode<S: Hashable, C: View>: Node, Covers, Tabbed, Settling, Shrinking {
    private var view: TabView<S, C>?, kid: Node?, row: Node?, at = 0, faces: [TabFace] = [], scheme: ColorScheme?, count = 0
    private var pages: PageTabViewStyle? { env.told("tabViewStyle") }
    var hasRow: Bool { pages == nil }
    override var kids: [Node] { [kid, more, accessory, row].compactMap { $0 } }
    override func passes(_ kid: Node) -> Bool { false }
    // MARK: More than five
    /// The last of five leads to those that have no room: to their list, and to the one over it that was chosen last. The app's own choice doesn't hear of that.
    private var more: Node?, inMore = false, over: Int?, asked: Int?
    private var most: Int { faces.count > 5 ? 4 : faces.count }
    /// The tabs as they stand in the row: that to search in is always there, and is the last before "More" if it had no room. So are those that are pinned, in front of it.
    private var order: [Int] = []
    private func ordered() -> [Int] {
        let all = Array(faces.indices)
        guard all.count > 5 else { return all }
        let stay = all.filter { faces[$0].isPinned && !faces[$0].isSearch } + (all.first { faces[$0].isSearch }.map { $0 > 3 || faces.contains { $0.isPinned } ? [$0] : [] } ?? []), rest = all.filter { !stay.contains($0) }
        guard !stay.isEmpty else { return all }
        let n = max(0, 4 - stay.count)
        return rest.prefix(n) + stay + rest.dropFirst(n)
    }
    private func place(_ i: Int) -> Int { order.firstIndex(of: i) ?? i }
    private var overSeat: SeatNode? { over == nil ? nil : more?.seat }
    /// The tab that shows, if it isn't the list of the others
    private var seen: Int? { inMore ? over : at }
    private func open(_ i: Int?) { over = i; changed(); reshaped() }
    // MARK: A row that gets small, and what an app has over it
    private var accessory: Node?, isSmall = false, run: (of: ObjectIdentifier, at: CGFloat, by: CGFloat)?
    private var shrinks: TabBarMinimizeBehavior? { env.told("tabBarMinimizeBehavior") }
    /// A finger took what is in the tab some way up or down. At its start the row is as large as it is without any of that. How long the way is isn't measured.
    func scrolled(_ v: UIScrollView) {
        if v.isTracking { isDeaf = false }
        guard let how = shrinks, !isDeaf, v.isTracking || v.isDecelerating, v.contentSize.height > 0 else { run = nil; return }
        let least = -v.adjustedContentInset.top, most = max(least, v.contentSize.height + v.adjustedContentInset.bottom - v.bounds.height), y = min(most, max(least, v.contentOffset.y))
        guard let was = run, was.of == ObjectIdentifier(v) else { run = (ObjectIdentifier(v), y, 0); return }
        let d = y - was.at
        run = (was.of, y, d * was.by < 0 ? d : was.by + d)
        guard abs(run!.by) > 12 || y <= least && how == .onScrollDown else { return }
        small(how == .onScrollDown ? run!.by > 0 && y > least : run!.by < 0)
    }
    /// Made large by a press, it stays so until a finger is there again.
    private var isDeaf = false
    private func small(_ now: Bool) {
        guard now != isSmall else { return }
        withAnimation(.smooth(duration: 0.35)) { isSmall = now; changed(); reshaped() }
    }
    override var opens: Bool { true }
    override var hosts: Bool { true }
    override func take(_ v: Any, _ env: EnvironmentValues) { (view, self.env, waiting) = (v as? TabView<S, C>, env, false); _ = came; host?.watch(self); again() }

    private var tabs: [Box] { kid?.boxes ?? [] }
    /// What is said of a tab, by the modifiers right around it.
    private static func said(_ b: Box, _ name: String) -> Marked? { sequence(first: b) { ($0 as? Around)?.own }.lazy.compactMap { $0 as? Marked }.first { $0.name == name } }
    /// What its tag says, or what the `ForEach` that made it calls it, or its place.
    private func tag(_ b: Box, _ i: Int) -> S? {
        if let m = Self.said(b, "tag"), let t = tagged(m.values, S.self) { return t }
        var from = b.node
        while let n = from, n !== self, let up = n.up {
            if let e = up as? any Named, let k = e.all.firstIndex(where: { $0 === n }) { if let t = e.picked(at: e.awake[k]).base as? S { return t }; break }
            from = up
        }
        return S.self == Int.self ? i as? S : nil
    }
    private func tag(_ i: Int) -> S? { tag(tabs[i], i) }
    // MARK: A tab to search in
    /// Which one it is, if the app ties it to the search. It stands apart from the others then, a circle at the end of the row.
    private var apart: Int? { faces.firstIndex { $0.isProminent } ?? searches }
    private var searches: Int? { env.told["tabViewSearchActivation"] == nil ? nil : faces.firstIndex { $0.isSearch } }
    func hasApart(_ n: Node) -> Bool { env.told["tabViewSearchActivation"] != nil && n.ups().prefix { $0 !== self }.contains { n in (n as? any Told).map { $0.toldName == "tabRole" && $0.toldValues.first as? TabRole == .search } == true } }
    private weak var showing: Node?
    func hasShown(_ n: Node) -> Bool { showing.map { s in n.ups().contains { $0 === s } } == true }
    /// What is asked for around all of the tabs
    private var ofAll: Seek? {
        for n in ups() where n !== self { if n is any Tabbed || n is any Navigates { break }; if let t = n as? any Told, t.toldName == "searchable" { return t.toldValues[1] as? Seek } }
        return nil
    }
    /// The search in that tab, while there is one: the row is small then, with the tab before it, and the field is beside that.
    private var sought: Seek? {
        guard let i = searches, i == seen, tabs.indices.contains(i) else { return nil }
        func look(_ n: Node) -> Seek? {
            if let t = n as? any Told, t.toldName == "searchable" { return t.toldValues[1] as? Seek }
            for k in n.kids where (n as? any Covers)?.covers(k) != true { if let s = look(k) { return s } }
            return nil
        }
        return (tabs[i].node.flatMap(look) ?? ofAll).flatMap { $0.on ? $0 : nil }
    }
    private var isSeeking = false
    /// The tab to search in begins the search: the tab before it, and whether it is that which shows.
    private let link = SearchLink.Turn()
    private var before = 0, isSought = false
    private func goesBack() {
        guard isSought, tabs.indices.contains(before) else { return }
        if let s = view?.selection { if let t = tag(before) { s.wrappedValue = t } } else { inMore = place(before) >= most; if inMore { over = before } else { at = before } }
        changed()
        reshaped()
    }
    /// Another tab shows: the field of a search around all of them is that one's now.
    private func passesOn() { if ofAll != nil { for t in tabs { t.node?.each { if $0 is any Navigates { $0.changed(); $0.reshaped() } } } } }
    /// Tabs that came to a screen that was there already go by their pictures, where none has a picture of the app's own. Those that a screen has from
    /// its beginning don't, as 24 of 26 apps had it at Apple's; the other two are written as others that hadn't.
    private lazy var came = host?.isNew == false
    func isNamed(_ i: Int) -> Bool { came && !(faces.count > 5 && i == most) && !faces.contains { $0.own != nil } }
    private static func face(_ b: Box) -> TabFace {
        var f = TabFace()
        func look(_ b: Box) { if let t = b as? TextBox { f.words += t.string.string } else if let p = b as? PictureBox, f.picture == nil, f.own == nil { f.picture = p.image.symbolName; if f.picture == nil { f.own = p.image.barred } }; b.inside.forEach(look) }
        if let item = said(b, "tabItem"), let s = item.node as? any Sided { s.beside.forEach(look) }
        if let v = said(b, "badge")?.values.first { f.badge = (v as? Int).map { $0 == 0 ? nil : Text("\($0)").words } ?? (v as? Text)?.words ?? (v as? LocalizedStringKey)?.words(Whereabouts()) }
        f.springs = b.env.springLoadingBehavior
        if let m = said(b, "tabDrop") { f.drops = TabDrop(types: m.values[0] as! [UTType]) { [weak m] in m.flatMap { Reached(box: $0, at: .zero).now.values[1] as? any DropDelegate } } }
        let role = said(b, "tabRole")?.values.first as? TabRole
        (f.isSearch, f.isProminent) = (role == .search, role == .prominent)
        f.isPinned = (said(b, "tabPlacement")?.values.first as? TabPlacement) == .pinned
        return f
    }
    override func again() {
        guard let view else { return }
        var inner = env
        for name in ["tabViewStyle", "largeTitle", "barSlides", "drawer", "inStack", "oldStack", "column", "stackName", "tabAccessory", "tabBarMinimizeBehavior", "tabViewSearchActivation", "searchLink", "shrinks"] { inner[told: name] = nil }
        if shrinks != nil { inner[told: "shrinks"] = [WeakNode(node: self)] }
        inner.tabBarPlacement = pages == nil ? .bottomBar : .pageIndicator
        if env.told["tabViewSearchActivation"] != nil { inner[told: "searchLink"] = [SearchLink(own: link, turn: link.now)] }
        func open<V: View>(_ v: V) { kid = grow(kid, v, inner, self) }
        if pages != nil {
            let clear = clear
            open(GeometryReader { g in ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 0) { view.content.kept("page", OfPages(clear)).frame(width: g.size.width, height: g.size.height) } }.scrollTargetBehavior(.paging) })
            reading { _ = view.selection?.wrappedValue }
            if let style = pages, style.dots.own != 2 {
                dots.goes = { [weak self] in self?.show($0) }
                row = grow(row, PageDotsView(own: dots, style: style, ground: env.told("indexViewStyle")), inner, self)
            } else { row?.end(); row = nil }
            return
        }
        open(view.content)
        faces = tabs.map(Self.face)
        order = ordered()
        let was = at, wasIn = inMore
        var now: Int?
        reading { if let s = view.selection?.wrappedValue { now = tabs.indices.first { tag($0) == s } ?? 0 } }
        if let now, now != asked { inMore = place(now) >= most; if inMore { over = now }; isSmall = false }
        asked = now
        if let now, place(now) < most, !inMore { at = now }
        if !order.isEmpty { at = order[max(0, min(place(at), most - 1))] }
        if faces.count <= 5 { (inMore, over) = (false, nil); more?.end(); more = nil } else if let o = over, place(o) < most || o >= faces.count { over = nil }
        if let i = seen, tabs.indices.contains(i) {
            showing = tabs[i].node
            tabs[i].node?.beginning?.begin()
            if env.told["tabViewSearchActivation"] != nil {
                if !faces[i].isSearch { before = i } else if !isSought {
                    let leave = { [weak self] in _ = self?.goesBack() }
                    if let o = ofAll { o.turn.leave = leave; host?.settled(o.begins) } else { link.now += 1; link.leave = leave; changed() }
                }
                isSought = faces[i].isSearch
                (ofAll?.turn ?? link).isIn = isSought
            }
        }
        // It is made once it shows.
        if faces.count > 5, inMore || more != nil {
            let first = most, way = Way(get: { [weak self] in self?.over.map { [AnyHashable($0)] } ?? [] }, set: { [weak self] in self?.open($0.last?.base as? Int) })
            let rest = Array(order[first...]), list = MoreList(faces: rest.map { faces[$0] }) { [weak self] in self?.open(rest[$0]) }.ignoresSafeArea().navigationTitle(Text(verbatim: String(system: "More", as: "tab"))).navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: Int.self) { [weak self] i in Seat { if let self, self.tabs.indices.contains(i) { [self.tabs[i]] } else { [] } } }
            var e = inner
            e[told: "stackName"] = [String(system: "More", as: "tab")]
            more = grow(more, NavigationStack<NavigationPath, _>(content: list, way: way, columns: nil), e, self)
        }
        var e = env
        scheme = said.scheme
        e[told: "barScheme"] = scheme.map { [$0] }
        e.dress(forBar: .bottom)
        if let v = env.told["tabAccessory"]?.first as? any View {
            var a = inner
            a.tabViewBottomAccessoryPlacement = isSmall ? .inline : .expanded
            func open<V: View>(_ v: V) { accessory = grow(accessory, AccessoryPlate(content: v), a, self) }
            open(v)
        } else { accessory?.end(); accessory = nil }
        isSeeking = sought != nil
        row = isSeeking && faces.indices.contains(before) ? grow(row, TabRow(faces: [faces[before]], at: nil, apart: nil, isSmall: true, isFull: false, tint: .primary) { [weak self] _ in self?.goesBack() }, e, self) : grow(row, TabRow(faces: order.prefix(most).map { faces[$0] } + (faces.count > 5 ? [TabFace(words: String(system: "More", as: "tab"), picture: "ellipsis")] : []), at: inMore ? most : place(at), apart: apart.map(place), isSmall: isSmall, isFull: accessory != nil, tint: scheme == nil ? Color(cgColor: Stamps.tab(env.traits) ?? env.tintInk) : Color(uiColor: .label)) { [weak self] in self?.pick($0) }, e, self)
        if was != at || wasIn != inMore { passesOn(); reshaped() }
    }
    private func pick(_ i: Int) {
        // Small, it only gets large again.
        if isSmall {
            (run, isDeaf) = (nil, true)
            small(false)
            // One that stands apart is chosen all the same.
            if i >= order.prefix(most).count || order[i] != apart { return }
        }
        let i = i < most ? order[i] : i
        if faces.count > 5 {
            // Pressed again, it goes back to the list.
            if i == most { if inMore { over = nil }; inMore = true; changed(); return reshaped() }
            inMore = false
        }
        // The one that shows is pressed again: back to the first screen of it, or to the top of that.
        if i == seen, tabs.indices.contains(i) { first(tabs[i].node) }
        if let s = view?.selection { if let t = tag(i) { s.wrappedValue = t } } else { at = i }
        changed()
        reshaped()
    }
    private func first(_ n: Node?) {
        func stack(_ n: Node) -> UINavigationController? { (n as? any Stacked)?.controller ?? n.kids.lazy.compactMap(stack).first }
        if let n, stack(n)?.popToRootViewController(animated: true) == nil { n.firstScroll?.scroll?.goesToTop() }
    }
    func covers(_ n: Node) -> Bool {
        let ups = Array(n.ups())
        // Of pages the one that shows, and they are there before it is known which that is.
        if pages != nil { let all = turned, now = last?.page ?? 0; return all.enumerated().contains { i, b in i != now && ups.contains { $0 === b.node } } }
        if let more, ups.contains(where: { $0 === more }) { return !inMore }
        return tabs.enumerated().contains { i, b in i != seen && ups.contains { $0 === b.node } }
    }
    func screen(of n: Node) -> Node? { pages == nil ? n.ups().prefix { $0 !== self }.last { $0.boxes.count == 1 } : nil }
    private let dots = PageDots(), clear = PageRoom()
    private func show(_ i: Int) {
        guard let v = kid?.firstScroll?.scroll, v.bounds.width > 0 else { return }
        v.setContentOffset(CGPoint(x: v.start(CGFloat(i) * v.bounds.width, env.isTurned), y: v.contentOffset.y), animated: true)
    }
    /// Pages go with the finger, and with what the app says.
    private var last: (page: Int, asked: S?)?
    private var page: Int { kid?.firstScroll?.scroll?.page(env.isTurned) ?? 0 }
    func settle(_ h: Host) {
        guard pages != nil, let v = kid?.firstScroll?.scroll, v.bounds.width > 0 else { return }
        let all = turned, asked = view?.selection?.wrappedValue
        defer { if dots.now(max(0, min(all.count - 1, page)), all.map(Self.face), env) { row?.reshaped() } }
        func tag(_ i: Int) -> S? { self.tag(all[i], i) }
        if let asked, last == nil || last!.asked != asked, let to = all.indices.first(where: { tag($0) == asked }) {
            if to != page { v.setContentOffset(CGPoint(x: v.start(CGFloat(to) * v.bounds.width, env.isTurned), y: v.contentOffset.y), animated: last != nil && h.motion(for: self) != nil) }
            last = (to, asked)
        } else if !v.isTracking, !v.isDecelerating, !v.isScrollAnimating, page != last?.page ?? 0, all.indices.contains(page) {
            let now = tag(page)
            last = (page, now ?? asked)
            if let now, now != asked { view?.selection?.wrappedValue = now }
        } else if last == nil { last = (page, asked) }
    }
    /// The pages, inside of what makes each as large as the screen.
    private var turned: [Box] {
        var out: [Box] = []
        func look(_ b: Box) { if let r = b as? PageBox { out.append(r.own) } else { b.inside.forEach(look) } }
        tabs.forEach(look)
        return out
    }
    /// What the tab that shows says of the row: that it is away, and whether it is light or dark.
    private var said: (hidden: Bool, scheme: ColorScheme?) {
        var out: (hidden: Bool, scheme: ColorScheme?) = (false, nil)
        func look(_ n: Node) {
            if let t = n as? any Told, t.toldValues.dropFirst().contains(where: { ($0 as? [ToolbarPlacement])?.contains { $0.own == 1 } == true }) {
                if t.toldName == "toolbar", t.toldValues.first as? Visibility == .hidden { out.hidden = true }
                if t.toldName == "toolbarColorScheme", out.scheme == nil { out.scheme = t.toldValues.first as? ColorScheme }
            }
            for k in n.kids where (n as? any Covers)?.covers(k) != true { look(k) }
        }
        if let i = seen, tabs.indices.contains(i), let n = tabs[i].node { look(n) }
        return out
    }
    override func makeBoxes() -> [Box] {
        if pages != nil { return tabs.map { PagesBox($0, dots: row?.boxes.first, clear, count: { [weak self] in self?.turned.count ?? 0 }, self) } }
        // One that has another name or badge since the row was made.
        let said = said
        if tabs.map(Self.face) != faces || said.scheme != scheme || (sought != nil) != isSeeking { changed() }
        guard tabs.indices.contains(at) else { return [Filling_([], self)] }
        let own = inMore ? more?.boxes.first : nil
        return [TabsBox(own ?? tabs[at], lent: inMore ? { [weak self] in self?.overSeat?.reshaped() } : nil, row: said.hidden || faces.allSatisfy { $0 == TabFace() } ? nil : row?.boxes.first, accessory: accessory?.boxes.first, isSmall: isSmall || isSeeking, isSeeking: isSeeking, isApart: apart != nil, hasSearch: faces.contains { $0.isSearch }, self)]
    }
    override func ended() { view = nil }
}
final class TabsBox: Box {
    let own: Box, row: Box?, accessory: Box?, isSmall: Bool, isSeeking: Bool, isApart: Bool, hasSearch: Bool
    /// What is told when something in a tab changes that shows in another place of the tree
    private let lent: (() -> Void)?
    private var forgets = false
    init(_ own: Box, lent: (() -> Void)? = nil, row: Box?, accessory: Box?, isSmall: Bool, isSeeking: Bool, isApart: Bool, hasSearch: Bool, _ n: Node) { (self.own, self.lent, self.row, self.accessory, self.isSmall, self.isSeeking, self.isApart, self.hasSearch) = (own, lent, row, accessory, isSmall, isSeeking, isApart, hasSearch); super.init(n) }
    override func forget() { super.forget(); if let lent, !forgets { forgets = true; lent(); forgets = false } }
    override var inside: [Box] { [own] + [accessory, row].compactMap { $0 } }
    var lies: Bool { env.verticalSizeClass == .compact }
    /// How much lower a small row is
    var down: CGFloat { isSmall && !(lies && isApart) ? 7 : 0 }
    override func measure(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    override func place(_ g: Ground) {
        let end = g.whole.maxY > frame.maxY && abs(g.safe.maxY - frame.maxY) < 0.5 ? g.whole.maxY : frame.maxY
        // How much of the screen the row keeps, and what is over it
        let high: CGFloat = lies ? 64 : 83, up = high + (accessory != nil && (!isSmall || isSeeking) ? 56 : 0)
        var room = frame, g2 = g
        if row != nil { room.size.height = max(0, min(frame.maxY, end - up) - frame.minY); g2.safe.size.height = room.maxY - g.safe.minY; if g.own != nil { g2.own = max(room.maxY, end - up) } }
        let p = ProposedViewSize(room.size), s = own.size(p)
        own.put(CGPoint(x: room.midX - s.width / 2, y: room.midY - s.height / 2), p, g2, by: self)
        // What an app has over the row is beside it once that is small.
        if let row, isSmall {
            // Beside one that stands apart it is at the edge of a phone on its side, and as high as all of them are there.
            let wide: CGFloat = lies ? 44 : 48, y = end - high + down, p = ProposedViewSize(width: wide, height: wide), x = lies && isApart ? g.whole.minX + 38 : frame.minX + 28
            row.put(CGPoint(x: x, y: y), isApart && !isSeeking ? ProposedViewSize(width: max(0, lies ? g.whole.width - 76 : frame.width - 56), height: wide) : p, g, by: self)
            // While somebody searches the field is there, and this is over it.
            if isSeeking { accessory?.put(CGPoint(x: frame.minX + 28, y: y - 56), ProposedViewSize(width: max(0, frame.width - 56), height: 48), g, by: self) }
            else { accessory?.put(CGPoint(x: frame.minX + 90, y: y), ProposedViewSize(width: max(0, frame.width - 118 - (isApart ? 62 : 0)), height: 48), g, by: self) }
        } else {
            if let row { let p = ProposedViewSize(width: lies && isApart ? g.whole.width - 76 : frame.width - 42, height: nil), s = row.size(p); row.put(CGPoint(x: frame.midX - s.width / 2, y: end - high), p, g, by: self) }
            accessory?.put(CGPoint(x: frame.minX + 21, y: end - (row == nil ? 62 : up)), ProposedViewSize(width: max(0, frame.width - 42), height: 48), g, by: self)
        }
    }
}
/// The list of the tabs that have no room, as UIKit has it.
private struct MoreList: UIViewControllerRepresentable {
    let faces: [TabFace], pick: (Int) -> Void
    final class Coordinator { var items: [UITabBarItem] = [], pick: (Int) -> Void = { _ in } }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIViewController(context: Context) -> MoreTabs { let c = context.coordinator; return MoreTabs({ c.items }, { c.pick($0) }) }
    func updateUIViewController(_ v: MoreTabs, context: Context) {
        let c = context.coordinator
        c.pick = pick
        c.items = faces.map { f in
            let i = UITabBarItem(title: f.words, image: f.picture.flatMap { UIImage(systemName: Symbol.isKnown($0 + ".fill") ? $0 + ".fill" : $0) } ?? f.own?.uiKit(context.environment), selectedImage: nil)
            i.badgeValue = f.badge
            return i
        }
        v.viewIfLoaded.map { _ in v.tableView.reloadData() }
    }
}
/// Shows what belongs to another place of the tree, and stays of that: what is above it there says what it hears.
private struct Seat: Basic { let of: () -> [Box] }
extension Seat: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { SeatNode(Self.self, up, host, env) } }
final class SeatNode: Node {
    private var of: (() -> [Box])?
    override func take(_ v: Any, _ env: EnvironmentValues) { (of, self.env, waiting) = ((v as? Seat)?.of, env, false) }
    override func makeBoxes() -> [Box] { let all = of?() ?? []; return [all.count == 1 ? all[0] : Stack(.vertical, HorizontalAlignment.center.id, nil, all, self)] }
    override func ended() { of = nil }
}
extension Node { var seat: SeatNode? { self as? SeatNode ?? kids.lazy.compactMap(\.seat).first } }
/// The row itself: 62 high, each tab as wide as its name asks, and all of them no wider than the screen lets.
struct TabRow: View {
    /// Small there is only the tab that shows, without its name; full the row is as wide as what is over it. That to search in may stand apart, a circle at the end. While somebody searches there is the one before it, and none shows.
    let faces: [TabFace], at: Int?, apart: Int?, isSmall: Bool, isFull: Bool, tint: Color, pick: (Int) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.verticalSizeClass) private var tall
    private var main: [Int] { faces.indices.filter { $0 != apart } }
    var body: some View {
        let lies = tall == .compact
        if let apart {
            HStack(spacing: 0) {
                row(lies)
                Spacer(minLength: 8)
                circle(apart, lies ? 44 : isSmall ? 48 : 62)
            }
        } else { row(lies) }
    }
    @ViewBuilder private func row(_ lies: Bool) -> some View { if isSmall { small } else if lies { lying } else { standing } }
    private func circle(_ i: Int, _ wide: CGFloat) -> some View {
        Button { pick(i) } label: { TabPicture(face: faces[i]).foregroundStyle(i == at ? tint : Color(uiColor: .label)).frame(width: wide, height: wide).contentShape(Circle()) }
            .buttonStyle(QuietButtonStyle()).springLoadingBehavior(faces[i].springs).takes(faces[i].drops)
            .accessibilityLabel(faces[i].words).accessibilityValue(faces[i].told).accessibilityAddTraits(i == at ? .isSelected : [])
            .background(GlassPlate(glass: .regular, shape: AnyShape(Circle())))
            .overlay(alignment: .topTrailing) { if let b = faces[i].badge { TabBadge(words: b).fixedSize() } }
    }
    @ViewBuilder private var small: some View {
        let i = at.flatMap { main.contains($0) ? $0 : nil } ?? main.first
        if let i {
            Button { pick(i) } label: { TabPicture(face: faces[i]).foregroundStyle(i == at ? tint : Color(uiColor: .label)).frame(width: tall == .compact ? 44 : 48, height: tall == .compact ? 44 : 48).contentShape(Rectangle()) }
                .buttonStyle(QuietButtonStyle()).springLoadingBehavior(faces[i].springs).takes(faces[i].drops)
                .accessibilityLabel(faces[i].words).accessibilityValue(String(system: "Collapsed")).accessibilityAddTraits(i == at ? .isSelected : [])
                .background(GlassPlate(glass: .regular, shape: AnyShape(Capsule(style: .continuous))))
        }
    }
    /// The name of a tab beside its picture, and each as wide as they are
    private var lying: some View {
        HStack(spacing: 4) {
            ForEach(main, id: \.self) { i in
                Button { pick(i) } label: { LyingTabFaceView(face: faces[i], on: i == at, tint: tint).contentShape(Rectangle()) }
                    .buttonStyle(QuietButtonStyle()).springLoadingBehavior(faces[i].springs).takes(faces[i].drops)
                    .background { if i == at { Sketch { r, _, pen in Looks.tabOn(into: pen.list, pen.snap(r), dark: scheme == .dark) } } }
                    .accessibilityLabel(faces[i].words).accessibilityValue(faces[i].told).accessibilityAddTraits(i == at ? .isSelected : [])
            }
        }
        .padding(4)
        .background(GlassPlate(glass: .regular, shape: AnyShape(Capsule(style: .continuous))))
    }
    @ViewBuilder private var standing: some View {
        let main = main, (wide, over) = apart != nil ? Looks.tabsBeside(main.map { faces[$0].words }, full: isFull) : isFull && main.count < 4 ? Looks.fullTabs(main.count) : Looks.tabs(main.map { faces[$0].words }), dark = scheme == .dark
        HStack(spacing: -over) {
            ForEach(Array(main.enumerated()), id: \.element) { k, i in
                Button { pick(i) } label: { TabFaceView(face: faces[i], on: i == at, tint: tint).frame(width: wide[k], height: 54).contentShape(Rectangle()) }
                    .buttonStyle(QuietButtonStyle()).springLoadingBehavior(faces[i].springs).takes(faces[i].drops)
                    .background { if i == at { Sketch { r, _, pen in Looks.tabOn(into: pen.list, pen.snap(r), dark: dark) } } }
                    .accessibilityLabel(faces[i].words).accessibilityValue(faces[i].told).accessibilityAddTraits(i == at ? .isSelected : [])
            }
        }
        .padding(4)
        .background(GlassPlate(glass: .regular, shape: AnyShape(Capsule(style: .continuous))))
    }
}
struct LyingTabFaceView: View {
    let face: TabFace, on: Bool, tint: Color
    private var picture: UIImage? { face.picture.flatMap { let c = UIImage.SymbolConfiguration(pointSize: Looks.tabPictureLying.size); return UIImage(systemName: Symbol.isKnown($0 + ".fill") ? $0 + ".fill" : $0, withConfiguration: c) } }
    var body: some View {
        let size = face.own?.natural(EnvironmentValues()) ?? picture?.size, wide = Looks.tab(lying: face.words, size?.width)
        HStack(spacing: 8) {
            if let size {
                Color.clear.frame(width: size.width, height: size.height)
                    .overlay { if let p = face.picture { Image(systemName: p).symbolVariant(.fill).font(.system(size: Looks.tabPictureLying.size)).imageScale(.medium) } else { face.own } }
                    .overlay(alignment: .topTrailing) { if let b = face.badge { TabBadge(words: b).fixedSize().offset(x: 12, y: -9) } }
            }
            Text(verbatim: face.words).font(.system(size: 12, weight: on ? .semibold : .regular)).fixedSize().frame(width: wide - 18 - (size.map { $0.width + 8 } ?? 0))
        }
        .foregroundStyle(on ? tint : Color(uiColor: .label))
        .padding(.leading, 6).padding(.trailing, 12).frame(height: 36)
    }
}
/// The picture alone, in the middle of a small row.
private struct TabPicture: View {
    let face: TabFace
    var body: some View { if let p = face.picture { Image(systemName: p).symbolVariant(.fill).font(.system(size: 18, weight: .medium)).offset(y: TabFaceView.up(p)) } else { face.own } }
}
/// What an app has over the row of tabs, or beside it: on glass, and no wider or higher than that.
struct AccessoryPlate<C: View>: View {
    let content: C
    var body: some View {
        content.frame(maxWidth: .infinity, maxHeight: .infinity).clipShape(Capsule(style: .continuous)).contentShape(Capsule(style: .continuous))
            .background(GlassPlate(glass: .regular, shape: AnyShape(Capsule(style: .continuous))))
    }
}
struct TabFaceView: View {
    let face: TabFace, on: Bool, tint: Color
    /// It is the line of letters in a symbol that is in the middle, and not all of its room.
    static func up(_ p: String) -> CGFloat { let i = Symbol(SymbolVariants.none.fill.name(p)).insets(Looks.tabPicture); return (i.bottom - i.top) / 2 }
    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(width: 1, height: 34.5)
                .overlay { if let p = face.picture { Image(systemName: p).symbolVariant(.fill).font(.system(size: 18, weight: .medium)).padding(.top, 5.5).offset(y: Self.up(p)) } else { face.own?.padding(.top, 5.5) } }
                .overlay(alignment: .topLeading) { if let b = face.badge { TabBadge(words: b).fixedSize().offset(x: 12.33, y: 2) } }
            Text(verbatim: face.words).font(.system(size: 10, weight: on ? .semibold : .medium)).frame(height: 12)
        }
        .foregroundStyle(on ? tint : Color(uiColor: .label))
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
struct TabBadge: View {
    let words: String
    var body: some View {
        Text(verbatim: words).font(.system(size: 12, weight: .medium)).foregroundStyle(.white).padding(.horizontal, 4).frame(minWidth: 18.333, minHeight: 18.333).background(Color(uiColor: .systemRed), in: Capsule())
    }
}
/// The pages with a dot for each under them, the one that shows whiter than the others.
/// Pages follow one another from the leading edge.
private extension UIScrollView {
    /// How far something is from where the first page is, or what is so far from there.
    func start(_ x: CGFloat, _ turned: Bool) -> CGFloat { turned ? contentSize.width - bounds.width - x : x }
    func page(_ turned: Bool) -> Int { bounds.width > 0 ? Int((start(contentOffset.x, turned) / bounds.width).rounded()) : 0 }
}
final class PagesBox: Around {
    /// Those dots, if the app wants any
    let dots: Box?
    /// How many pages there are; only known once they have their places.
    let count: () -> Int
    private let clear: PageRoom
    init(_ own: Box, dots: Box?, _ clear: PageRoom, count: @escaping () -> Int, _ n: Node) { (self.dots, self.clear, self.count) = (dots, clear, count); super.init(own, n) }
    override var inside: [Box] { [own] + (dots.map { [$0] } ?? []) }
    /// At least as large as the dots and what is under them
    override func measure(_ p: ProposedViewSize) -> CGSize {
        let s = super.measure(p)
        guard let d = dots?.size(.unspecified) else { return s }
        return CGSize(width: max(s.width, d.width), height: max(s.height, d.height + 12))
    }
    override func place(_ g: Ground) {
        // Under an edge that the app goes on to, a page keeps clear of what is there, as far as it lies over it and no farther than that reaches.
        let safe = g.bare ?? g.safe
        func over(_ most: CGFloat, _ by: CGFloat) -> CGFloat { max(0, min(most, by)).plain }
        // They are in a view of UIKit's, which lies on whole px.
        let k = max(1, env.displayScale), top = (frame.minY * k).rounded() / k, low = (frame.maxY * k).rounded() / k
        (clear.top, clear.bottom, clear.high) = (over(safe.minY - g.whole.minY, safe.minY - top), over(g.whole.maxY - safe.maxY, low - safe.maxY), low - top)
        super.place(g)
        guard let dots else { return }
        let h = dots.size(ProposedViewSize(width: frame.width, height: nil)).height
        // Where they would lie over what isn't clear they are at the end of the screen.
        var g = g
        g.safe = safe
        let r = bled(CGRect(x: frame.minX, y: frame.maxY - 12 - h, width: frame.width, height: h), g, .bottom)
        dots.put(CGPoint(x: frame.minX, y: r.maxY - h), ProposedViewSize(width: frame.width, height: h), g, by: self)
    }
}
/// What each page keeps clear at the top and at the bottom.
@MainActor final class PageRoom { var top: CGFloat = 0, bottom: CGFloat = 0, high: CGFloat = 0; nonisolated init() {} }
final class OfPages: Doing {
    private let clear: PageRoom
    nonisolated init(_ c: PageRoom) { clear = c }
    override func wrap(_ b: Box, _ n: Node) -> Box { PageBox(b, clear, n) }
}
final class PageBox: Around {
    private let clear: PageRoom
    init(_ own: Box, _ c: PageRoom, _ n: Node) { clear = c; super.init(own, n) }
    /// A page is as large as there is room, whatever is on it.
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = own.size(p); return CGSize(width: p.width ?? s.width, height: p.height ?? s.height) }
    /// Whether it is in sight: as long as nobody knows, the first is.
    var isSeen: Bool { guard frame.width > 0 else { return false }; guard let v = canvas?.view as? UIScrollView, v.bounds.width > 0 else { return frame.minX == 0 }; return v.bounds.minX < frame.maxX - 0.5 && v.bounds.maxX > frame.minX + 0.5 }
    override func place(_ g: Ground) {
        let r = CGRect(x: frame.minX, y: frame.minY + clear.top, width: frame.width, height: max(0, clear.high - clear.top - clear.bottom)), p = ProposedViewSize(r.size), s = own.size(p)
        own.put(CGPoint(x: r.midX - s.width / 2, y: r.midY - s.height / 2), p, Ground(canvas: g.canvas, whole: CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: clear.high), safe: r, alpha: g.alpha, hidden: g.hidden), by: self)
    }
}
/// The dots are a control of UIKit's. What its pages show in the row of other tabs stands for them, if they have that.
@MainActor final class PageDots {
    fileprivate weak var control: UIPageControl?
    fileprivate var goes: ((Int) -> Void)?
    private var faces: [TabFace] = []
    /// Whether they take another room than before
    func now(_ page: Int, _ all: [TabFace], _ e: EnvironmentValues) -> Bool {
        guard let c = control else { return false }
        let was = c.intrinsicContentSize
        if c.numberOfPages != all.count { c.numberOfPages = all.count }
        if c.currentPage != page { c.currentPage = page }
        if all != faces {
            faces = all
            for (i, f) in all.enumerated() { c.setIndicatorImage(f.picture.flatMap { UIImage(systemName: Symbol.isKnown($0 + ".fill") ? $0 + ".fill" : $0) } ?? f.own?.uiKit(e), forPage: i) }
        }
        let f = all.indices.contains(page) ? all[page] : TabFace()
        c.accessibilityIdentifier = f.picture
        c.accessibilityValue = f.words.isEmpty ? nil : f.words
        return c.intrinsicContentSize != was
    }
}
struct PageDotsView: UIViewRepresentable {
    let own: PageDots, style: PageTabViewStyle, ground: PageIndexViewStyle?
    func makeUIView(context: Context) -> UIPageControl {
        let c = UIPageControl(), own = own
        c.isOfPages = true
        own.control = c
        c.addAction(UIAction { [weak c] _ in if let c { own.goes?(c.currentPage) } }, for: .valueChanged)
        return c
    }
    func updateUIView(_ c: UIPageControl, context: Context) {
        c.hidesForSinglePage = style.dots.own == 0
        c.backgroundStyle = ground?.ground == .always ? .prominent : ground?.ground == .never ? .minimal : .automatic
    }
    func sizeThatFits(_ p: ProposedViewSize, uiView c: UIPageControl, context: Context) -> CGSize? { CGSize(width: p.width ?? c.intrinsicContentSize.width, height: c.intrinsicContentSize.height) }
}
