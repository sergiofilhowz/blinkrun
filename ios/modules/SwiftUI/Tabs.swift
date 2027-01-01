@_spi(Modules) import UIKit

// Several screens of which one shows: chosen from a row of glass at the bottom, or by turning pages.

public protocol TabContent: View {}
public typealias TabContentBuilder = ViewBuilder
extension TupleView: TabContent {}
extension Group: TabContent where Content: View {}
public struct TabRole: Hashable, Sendable { let own: Int; public static let search = Self(own: 0) }
public struct Tab<Value: Hashable, Content: View, Label: View>: TabContent, Basic {
    let value: Value?, content: Content, label: Label
    public nonisolated init(value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.value, self.content, self.label) = (value, content(), label()) }
}
extension Tab where Value == Never { public nonisolated init(role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (value, self.content, self.label) = (nil, content(), label()) } }
extension Tab where Label == SwiftUI.Label<Text, Image> {
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { SwiftUI.Label(k, systemImage: systemImage) } }
    public nonisolated init(_ k: LocalizedStringKey, image: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { SwiftUI.Label(k, image: image) } }
    public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { SwiftUI.Label(k, image: image) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { SwiftUI.Label(s, systemImage: systemImage) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { SwiftUI.Label(s, image: image) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: ImageResource, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { SwiftUI.Label(s, image: image) } }
}
extension Tab where Value == Never, Label == SwiftUI.Label<Text, Image> {
    public nonisolated init(_ k: LocalizedStringKey, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { SwiftUI.Label(k, systemImage: systemImage) } }
    public nonisolated init(_ k: LocalizedStringKey, image: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { SwiftUI.Label(k, image: image) } }
    public nonisolated init(_ k: LocalizedStringKey, image: ImageResource, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { SwiftUI.Label(k, image: image) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { SwiftUI.Label(s, systemImage: systemImage) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { SwiftUI.Label(s, image: image) } }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S, image: ImageResource, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { SwiftUI.Label(s, image: image) } }
}
/// The tab to search in has its name and picture from the system.
extension Tab where Label == DefaultTabLabel { public nonisolated init(value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value: value, role: role, content: content) { DefaultTabLabel(role: role) } } }
extension Tab where Value == Never, Label == DefaultTabLabel { public nonisolated init(role: TabRole?, @ViewBuilder content: () -> Content) { self.init(role: role, content: content) { DefaultTabLabel(role: role) } } }
public struct DefaultTabLabel: View {
    let role: TabRole?
    public var body: some View { if role == .search { SwiftUI.Label("Search", systemImage: "magnifyingglass") } }
}
extension Tab: Made { func made(_ n: Node) -> some View { let l = label, room = Begins(content: content); if let value { room.tabItem { l }.tag(value) } else { room.tabItem { l } } } }
/// What is in a tab: it begins when the tab shows for the first time, and is there from then on.
struct Begins<C: View>: Basic { let content: C }
extension Begins: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { BeginsNode<C>(Self.self, up, host, env) } }
@MainActor protocol Beginning: Node { func begin() }
final class BeginsNode<C: View>: OneNode, Beginning {
    override var begins: Bool { true }
    private var view: C?, hasBegun = false
    override func take(_ v: Any, _ env: EnvironmentValues) { (view, self.env, waiting) = ((v as? Begins<C>)?.content, env, false); again() }
    override func again() { if hasBegun, let view { kid = grow(kid, view, env, self) } }
    func begin() { if !hasBegun { hasBegun = true; again(); reshaped() } }
    override func makeBoxes() -> [Box] { let all = kid?.boxes ?? []; return [all.count == 1 ? all[0] : Stack(.vertical, HorizontalAlignment.center.id, nil, all, self)] }
    override func ended() { view = nil }
}
extension Node { var beginning: (any Beginning)? { self as? any Beginning ?? kids.lazy.compactMap(\.beginning).first } }

public struct TabView<Selection: Hashable, Content: View>: Basic {
    let selection: Binding<Selection>?, content: Content
    public nonisolated init(selection: Binding<Selection>?, @ViewBuilder content: () -> Content) { (self.selection, self.content) = (selection, content()) }
    public nonisolated init(selection: Binding<Selection>, @ViewBuilder content: () -> Content) { (self.selection, self.content) = (selection, content()) }
}
extension TabView where Selection == Int { public nonisolated init(@ViewBuilder content: () -> Content) { (selection, self.content) = (nil, content()) } }
public protocol TabViewStyle {}
public struct DefaultTabViewStyle: TabViewStyle { public nonisolated init() {} }
public struct PageTabViewStyle: TabViewStyle {
    public struct IndexDisplayMode: Sendable { let own: Int; public static let automatic = Self(own: 0), always = Self(own: 1), never = Self(own: 2) }
    let dots: IndexDisplayMode
    public nonisolated init(indexDisplayMode: IndexDisplayMode = .automatic) { dots = indexDisplayMode }
}
extension TabViewStyle where Self == DefaultTabViewStyle { public nonisolated static var automatic: Self { Self() } }
extension TabViewStyle where Self == PageTabViewStyle { public nonisolated static var page: Self { Self() }; public nonisolated static func page(indexDisplayMode: PageTabViewStyle.IndexDisplayMode) -> Self { Self(indexDisplayMode: indexDisplayMode) } }

/// Has a row of tabs of its own.
@MainActor protocol Tabbed: Node { var hasRow: Bool { get }; func isNamed(_ i: Int) -> Bool }
extension TabView: Grown { static func newNode(_ up: Node?, _ host: Host?, _ env: EnvironmentValues) -> Node { TabsNode<Selection, Content>(Self.self, up, host, env) } }

/// What the row shows of a tab.
struct TabFace: Equatable { var words = "", picture: String?, own: Image?, badge: String? }

final class TabsNode<S: Hashable, C: View>: Node, Covers, Tabbed, Settling {
    private var view: TabView<S, C>?, kid: Node?, row: Node?, at = 0, faces: [TabFace] = [], scheme: ColorScheme?, count = 0
    private var pages: PageTabViewStyle? { env.told("tabViewStyle") }
    var hasRow: Bool { pages == nil }
    override var kids: [Node] { [kid, more, row].compactMap { $0 } }
    override func passes(_ kid: Node) -> Bool { false }
    // MARK: More than five
    /// The last of five leads to those that have no room: to their list, and to the one over it that was chosen last. The app's own choice doesn't hear of that.
    private var more: Node?, inMore = false, over: Int?, asked: Int?
    private var most: Int { faces.count > 5 ? 4 : faces.count }
    private var overSeat: SeatNode? { over == nil ? nil : more?.seat }
    /// The tab that shows, if it isn't the list of the others
    private var seen: Int? { inMore ? over : at }
    private func open(_ i: Int?) { over = i; changed(); reshaped() }
    override var opens: Bool { true }
    override var hosts: Bool { true }
    override func take(_ v: Any, _ env: EnvironmentValues) { (view, self.env, waiting) = (v as? TabView<S, C>, env, false); host?.watch(self); again() }

    private var tabs: [Box] { kid?.boxes ?? [] }
    /// What is said of a tab, by the modifiers right around it.
    private static func said(_ b: Box, _ name: String) -> Marked? { sequence(first: b) { ($0 as? Around)?.own }.lazy.compactMap { $0 as? Marked }.first { $0.name == name } }
    /// What its tag says, or what the `ForEach` that made it calls it, or its place.
    private func tag(_ b: Box, _ i: Int) -> S? {
        if let t = Self.said(b, "tag")?.values.first as? S { return t }
        var from = b.node
        while let n = from, n !== self, let up = n.up {
            if let e = up as? any Named, let k = e.all.firstIndex(where: { $0 === n }) { if let t = e.picked(at: e.awake[k]).base as? S { return t }; break }
            from = up
        }
        return S.self == Int.self ? i as? S : nil
    }
    private func tag(_ i: Int) -> S? { tag(tabs[i], i) }
    /// A tab that nobody gave a value goes by its picture, among others that do.
    func isNamed(_ i: Int) -> Bool { i < tabs.count && tabs.count > 1 && !faces.contains { $0.own != nil } && Self.said(tabs[i], "tag") == nil && tabs[i].node?.ups().prefix { $0 !== self }.contains { $0 is any Sleeper } != true }
    private static func face(_ b: Box) -> TabFace {
        var f = TabFace()
        func look(_ b: Box) { if let t = b as? TextBox { f.words += t.string.string } else if let p = b as? PictureBox, f.picture == nil, f.own == nil { f.picture = p.image.symbolName; if f.picture == nil { f.own = p.image.barred } }; b.inside.forEach(look) }
        if let item = said(b, "tabItem"), let s = item.node as? any Sided { s.beside.forEach(look) }
        if let v = said(b, "badge")?.values.first { f.badge = (v as? Int).map { $0 == 0 ? nil : "\($0)" } ?? (v as? Text)?.words ?? (v as? LocalizedStringKey)?.words(.current) }
        return f
    }
    override func again() {
        guard let view else { return }
        var inner = env
        for name in ["tabViewStyle", "largeTitle", "drawer", "inStack", "oldStack", "column", "stackName"] { inner[told: name] = nil }
        func open<V: View>(_ v: V) { kid = grow(kid, v, inner, self) }
        if pages != nil {
            open(GeometryReader { g in ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 0) { view.content.kept("page").frame(width: g.size.width, height: g.size.height) } }.scrollTargetBehavior(.paging) })
            reading { _ = view.selection?.wrappedValue }
            return
        }
        open(view.content)
        faces = tabs.map(Self.face)
        let was = at, wasIn = inMore
        var now: Int?
        reading { if let s = view.selection?.wrappedValue { now = tabs.indices.first { tag($0) == s } ?? 0 } }
        if let now, now != asked { inMore = now >= most; if inMore { over = now } }
        asked = now
        if let now, now < most, !inMore { at = now }
        at = max(0, min(at, most - 1))
        if faces.count <= 5 { (inMore, over) = (false, nil); more?.end(); more = nil } else if let o = over, o < most || o >= faces.count { over = nil }
        if let i = seen, tabs.indices.contains(i) { tabs[i].node?.beginning?.begin() }
        // It is made once it shows.
        if faces.count > 5, inMore || more != nil {
            let first = most, way = Way(get: { [weak self] in self?.over.map { [AnyHashable($0)] } ?? [] }, set: { [weak self] in self?.open($0.last?.base as? Int) })
            let list = MoreList(faces: Array(faces[first...])) { [weak self] in self?.open(first + $0) }.ignoresSafeArea().navigationTitle(Text(verbatim: "More")).navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: Int.self) { [weak self] i in Seat { if let self, self.tabs.indices.contains(i) { [self.tabs[i]] } else { [] } } }
            var e = inner
            e[told: "stackName"] = ["More"]
            more = grow(more, NavigationStack(content: list, way: way, columns: nil), e, self)
        }
        var e = env
        scheme = said.scheme
        e[told: "barScheme"] = scheme.map { [$0] }
        e.dress(forBar: .bottom)
        row = grow(row, TabRow(faces: faces[..<most] + (faces.count > 5 ? [TabFace(words: "More", picture: "ellipsis")] : []), at: inMore ? most : at, tint: scheme == nil ? Color(cgColor: env.tintInk) : Color(uiColor: .label)) { [weak self] in self?.pick($0) }, e, self)
        if was != at || wasIn != inMore { reshaped() }
    }
    private func pick(_ i: Int) {
        if faces.count > 5 {
            // Pressed again, it goes back to the list.
            if i == most { if inMore { over = nil }; inMore = true; changed(); return reshaped() }
            inMore = false
        }
        if let s = view?.selection { if let t = tag(i) { s.wrappedValue = t } } else { at = i }
        changed()
        reshaped()
    }
    func covers(_ n: Node) -> Bool {
        let ups = Array(n.ups())
        // Of pages the one that shows, and they are there before it is known which that is.
        if pages != nil { let all = turned, now = last?.page ?? 0; return all.enumerated().contains { i, b in i != now && ups.contains { $0 === b.node } } }
        if let more, ups.contains(where: { $0 === more }) { return !inMore }
        return tabs.enumerated().contains { i, b in i != seen && ups.contains { $0 === b.node } }
    }
    func screen(of n: Node) -> Node? { pages == nil ? n.ups().prefix { $0 !== self }.last { $0.boxes.count == 1 } : nil }
    /// Pages go with the finger, and with what the app says.
    private var last: (page: Int, asked: S?)?
    private var page: Int { guard let v = kid?.firstScroll?.scroll, v.bounds.width > 0 else { return 0 }; return Int((v.contentOffset.x / v.bounds.width).rounded()) }
    func settle(_ h: Host) {
        guard pages != nil, let v = kid?.firstScroll?.scroll, v.bounds.width > 0 else { return }
        let all = turned, asked = view?.selection?.wrappedValue
        func tag(_ i: Int) -> S? { self.tag(all[i], i) }
        if let asked, last == nil || last!.asked != asked, let to = all.indices.first(where: { tag($0) == asked }) {
            if to != page { v.setContentOffset(CGPoint(x: CGFloat(to) * v.bounds.width, y: v.contentOffset.y), animated: last != nil) }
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
        func look(_ b: Box) { if let r = b as? Marked, r.name == "page" { out.append(r.own) } else { b.inside.forEach(look) } }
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
        if let style = pages { return tabs.map { PagesBox($0, dots: { [weak self] in guard style.dots.own != 2, let n = self?.turned.count, n > 1 else { return 0 }; return n }, self) } }
        // One that has another name or badge since the row was made.
        let said = said
        if tabs.map(Self.face) != faces || said.scheme != scheme { changed() }
        guard tabs.indices.contains(at) else { return [Filling_([], self)] }
        let own = inMore ? more?.boxes.first : nil
        return [TabsBox(own ?? tabs[at], lent: inMore ? { [weak self] in self?.overSeat?.reshaped() } : nil, row: said.hidden || faces.allSatisfy { $0 == TabFace() } ? nil : row?.boxes.first, self)]
    }
    override func ended() { view = nil }
}
final class TabsBox: Box {
    let own: Box, row: Box?
    /// What is told when something in a tab changes that shows in another place of the tree
    private let lent: (() -> Void)?
    private var forgets = false
    init(_ own: Box, lent: (() -> Void)? = nil, row: Box?, _ n: Node) { (self.own, self.lent, self.row) = (own, lent, row); super.init(n) }
    override func forget() { super.forget(); if let lent, !forgets { forgets = true; lent(); forgets = false } }
    override var inside: [Box] { [own] + (row.map { [$0] } ?? []) }
    override func measure(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    override func place(_ g: Ground) {
        let end = g.whole.maxY > frame.maxY && abs(g.safe.maxY - frame.maxY) < 0.5 ? g.whole.maxY : frame.maxY
        // How much of the screen the row keeps
        let up: CGFloat = env.verticalSizeClass == .compact ? 64 : 83
        var room = frame, g2 = g
        if row != nil { room.size.height = max(0, min(frame.maxY, end - up) - frame.minY); g2.safe.size.height = room.maxY - g.safe.minY; if g.own != nil { g2.own = max(room.maxY, end - up) } }
        let p = ProposedViewSize(room.size), s = own.size(p)
        own.put(CGPoint(x: room.midX - s.width / 2, y: room.midY - s.height / 2), p, g2, by: self)
        if let row { let p = ProposedViewSize(width: frame.width - 42, height: nil), s = row.size(p); row.put(CGPoint(x: frame.midX - s.width / 2, y: end - up), p, g, by: self) }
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
            let i = UITabBarItem(title: f.words, image: f.picture.flatMap { UIImage(systemName: Symbol.isKnown($0 + ".fill") ? $0 + ".fill" : $0) } ?? f.own?.uiKit, selectedImage: nil)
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
    let faces: [TabFace], at: Int, tint: Color, pick: (Int) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.verticalSizeClass) private var tall
    var body: some View { if tall == .compact { lying } else { standing } }
    /// The name of a tab beside its picture, and each as wide as they are
    private var lying: some View {
        HStack(spacing: 4) {
            ForEach(faces.indices, id: \.self) { i in
                Button { pick(i) } label: { LyingTabFaceView(face: faces[i], on: i == at, tint: tint).contentShape(Rectangle()) }
                    .buttonStyle(QuietButtonStyle())
                    .background { if i == at { Sketch { r, _, pen in Looks.tabOn(into: pen.list, pen.snap(r), dark: scheme == .dark) } } }
                    .accessibilityLabel(faces[i].words).accessibilityAddTraits(i == at ? .isSelected : [])
            }
        }
        .padding(4)
        .background(GlassPlate(glass: .regular, shape: AnyShape(Capsule(style: .continuous))))
    }
    @ViewBuilder private var standing: some View {
        let (wide, over) = Looks.tabs(faces.map(\.words)), dark = scheme == .dark
        HStack(spacing: -over) {
            ForEach(faces.indices, id: \.self) { i in
                Button { pick(i) } label: { TabFaceView(face: faces[i], on: i == at, tint: tint).frame(width: wide[i], height: 54).contentShape(Rectangle()) }
                    .buttonStyle(QuietButtonStyle())
                    .background { if i == at { Sketch { r, _, pen in Looks.tabOn(into: pen.list, pen.snap(r), dark: dark) } } }
                    .accessibilityLabel(faces[i].words).accessibilityAddTraits(i == at ? .isSelected : [])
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
struct TabFaceView: View {
    let face: TabFace, on: Bool, tint: Color
    /// It is the line of letters in a symbol that is in the middle, and not all of its room.
    private static func up(_ p: String) -> CGFloat { let i = Symbol(SymbolVariants.none.fill.name(p)).insets(Looks.tabPicture); return (i.bottom - i.top) / 2 }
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
final class PagesBox: Around, Drawn {
    /// How many; only known once the pages have their places.
    let dots: () -> Int
    init(_ own: Box, dots: @escaping () -> Int, _ n: Node) { self.dots = dots; super.init(own, n) }
    /// The page that shows
    var at: Int { node?.firstScroll?.scroll.map { v in v.bounds.width > 0 ? max(0, min(dots() - 1, Int((v.contentOffset.x / v.bounds.width).rounded()))) : 0 } ?? 0 }
    func look(_ pen: Pen) {
        own.write(pen)
        let dots = dots()
        guard dots > 0, let v = node?.firstScroll?.scroll, v.bounds.width > 0 else { return }
        Looks.dots(into: pen.list, middle: CGPoint(x: frame.midX, y: frame.maxY - 24.83), dots, at: at, on: CGColor(gray: 1, alpha: 1), off: CGColor(gray: 1, alpha: 0.45), scale: pen.scale)
    }
}
