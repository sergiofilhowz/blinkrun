@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// A field to search in: at the bottom of the screen, beside the buttons there, or under the title. Measured on Apple's
// simulator (iOS 27.2).

// MARK: What an app says

public struct SearchFieldPlacement: Sendable {
    enum Own: Sendable, Equatable { case automatic, toolbar, drawer(always: Bool), middle, sidebar }
    let own: Own
    var isUp: Bool { if case .drawer = own { true } else { false } }
    public struct NavigationBarDrawerDisplayMode: Sendable { let always: Bool; public static let automatic = Self(always: false), always = Self(always: true) }
    public static let automatic = Self(own: .automatic), toolbar = Self(own: .toolbar), navigationBarDrawer = Self(own: .drawer(always: false))
    public static let sidebar = Self(own: .sidebar), toolbarPrincipal = Self(own: .middle)
    public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> Self { Self(own: .drawer(always: displayMode.always)) }
}
@MainActor @preconcurrency public struct DismissSearchAction { var run: (@MainActor () -> Void)?; public func callAsFunction() { nonisolated(unsafe) let run = run; MainActor.assumeIsolated { run?() } } }
private nonisolated(unsafe) let keys = (searching: OwnKey(false), dismiss: OwnKey(DismissSearchAction()), completes: OwnKey(((Any) -> Void)?.none), link: OwnKey(SearchLink?.none))
/// Ties the tab to search in to the search itself: who chooses the one begins the other, and who ends that is back in the tab that they came from.
struct SearchLink: Equatable {
    @MainActor final class Turn { /* that tab shows */ var isIn = false, now = 0, done = 0, leave: () -> Void = {}; nonisolated init() {} }
    let own: Turn, turn: Int
    static func == (a: Self, b: Self) -> Bool { a.own === b.own && a.turn == b.turn }
    /// Whether the tab was chosen since this was asked the last time.
    @MainActor var begins: Bool { defer { own.done = own.now }; return own.done != own.now }
}
extension EnvironmentValues {
    var searchLink: SearchLink? { get { self[own: keys.link] } set { self[own: keys.link] = newValue } }
    /// Writes what is suggested into the field, where things are suggested.
    var completes: ((Any) -> Void)? { get { self[own: keys.completes] } set { self[own: keys.completes] = newValue } }
    /// A phone shows them in the place of what is searched.
    public var searchSuggestionsPlacement: SearchSuggestionsPlacement { .content }
    public internal(set) var isSearching: Bool { get { self[own: keys.searching] } set { self[own: keys.searching] = newValue } }
    public internal(set) var dismissSearch: DismissSearchAction { get { self[own: keys.dismiss] } set { self[own: keys.dismiss] = newValue } }
}
extension View {
    public nonisolated func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View { Searched(content: self, text: text, shown: nil, place: placement, prompt: prompt) }
    public nonisolated func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
    @_disfavoredOverload public nonisolated func searchable<S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
    public nonisolated func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View { Searched(content: self, text: text, shown: isPresented, place: placement, prompt: prompt) }
    public nonisolated func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: Text(prompt)) }
    @_disfavoredOverload public nonisolated func searchable<S: StringProtocol>(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: Text(prompt)) }
    /// Said around the view that is searched, of its field.
    public nonisolated func searchFocused(_ b: FocusState<Bool>.Binding) -> some View { kept("searchFocused", SearchFocus(own: Focuses(b, true))) }
    public nonisolated func searchFocused<V: Hashable>(_ b: FocusState<V>.Binding, equals: V) -> some View { kept("searchFocused", SearchFocus(own: Focuses(b, equals))) }
}
/// When the scopes come: with the first letter, or with the search.
public struct SearchScopeActivation: Sendable { let own: Int; public static let automatic = Self(own: 0), onTextEntry = Self(own: 1), onSearchPresentation = Self(own: 2) }
extension View {
    public nonisolated func searchScopes<V: Hashable, S: View>(_ scope: Binding<V>, @ViewBuilder scopes: () -> S) -> some View { searchScopes(scope, activation: .automatic, scopes) }
    public nonisolated func searchScopes<V: Hashable, S: View>(_ scope: Binding<V>, activation: SearchScopeActivation, @ViewBuilder _ scopes: () -> S) -> some View { kept("searchScopes", AnyView(ScopeBar(scope: scope, scopes: scopes())), activation) }
}
extension View {
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { Searched(content: self, text: text, shown: nil, place: placement, prompt: prompt, tokens: Tokens(tokens, token)) }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, placement: placement, prompt: Text(prompt), token: token) }
    @_disfavoredOverload public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View, S: StringProtocol>(text: Binding<String>, tokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: S, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, placement: placement, prompt: Text(prompt), token: token) }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { Searched(content: self, text: text, shown: isPresented, place: placement, prompt: prompt, tokens: Tokens(tokens, token)) }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, isPresented: isPresented, placement: placement, prompt: Text(prompt), token: token) }
    @_disfavoredOverload public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View, S: StringProtocol>(text: Binding<String>, tokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: S, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, isPresented: isPresented, placement: placement, prompt: Text(prompt), token: token) }
    /// A phone shows no such tokens: they aren't seen on Apple's either, neither as the search begins nor as one writes.
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, suggestedTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, placement: placement, prompt: prompt, token: token) }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, suggestedTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, placement: placement, prompt: prompt, token: token) }
    @_disfavoredOverload public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View, S: StringProtocol>(text: Binding<String>, tokens: Binding<C>, suggestedTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: S, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, placement: placement, prompt: prompt, token: token) }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, suggestedTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, isPresented: isPresented, placement: placement, prompt: prompt, token: token) }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, suggestedTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, isPresented: isPresented, placement: placement, prompt: prompt, token: token) }
    @_disfavoredOverload public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View, S: StringProtocol>(text: Binding<String>, tokens: Binding<C>, suggestedTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: S, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable { searchable(text: text, tokens: tokens, isPresented: isPresented, placement: placement, prompt: prompt, token: token) }
}
/// Where what might be searched for is shown.
public struct SearchSuggestionsPlacement: Equatable, Sendable {
    let own: Int
    public static let automatic = Self(own: 0), menu = Self(own: 1), content = Self(own: 2)
    public struct Set: OptionSet, Sendable { public var rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let menu = Self(rawValue: 1), content = Self(rawValue: 2) }
}
extension View {
    /// Said around the view that is searched. They are in its place while somebody searches, if there are any.
    public nonisolated func searchSuggestions<S: View>(@ViewBuilder _ s: () -> S) -> some View { kept("searchSuggestions", AnyView(s())) }
    public nonisolated func searchSuggestions(_ v: Visibility, for p: SearchSuggestionsPlacement.Set) -> some View { kept("suggestionsHidden", v == .hidden && p.contains(.content)) }
    public nonisolated func searchCompletion(_ s: String) -> some View { Completing(own: self, what: s) }
    public nonisolated func searchCompletion<T: Identifiable>(_ token: T) -> some View { Completing(own: self, what: token) }
    public nonisolated func searchable<S: View>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder suggestions: () -> S) -> some View { searchable(text: text, placement: placement, prompt: prompt).searchSuggestions(suggestions) }
    public nonisolated func searchable<S: View>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey, @ViewBuilder suggestions: () -> S) -> some View { searchable(text: text, placement: placement, prompt: prompt).searchSuggestions(suggestions) }
    @_disfavoredOverload public nonisolated func searchable<V: View, S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: S, @ViewBuilder suggestions: () -> V) -> some View { searchable(text: text, placement: placement, prompt: prompt).searchSuggestions(suggestions) }
}
/// Who touches it writes it into the field.
private struct Completing<V: View>: View {
    let own: V, what: Any
    nonisolated init(own: V, what: Any) { (self.own, self.what) = (own, what) }
    @Environment(\.completes) private var completes
    var body: some View { if let completes { Button { completes(what) } label: { own } } else { own } }
}
/// A list of what might be searched for, over what is searched. There is none if there is nothing in it, nor after one was taken, until somebody writes on.
private struct Suggesting: ViewModifier {
    let text: Binding<String>, tokens: Tokens?, isOn: Bool
    @State private var taken: String?
    @Environment(\.self) private var env
    private func completes(_ v: Any) {
        taken = v as? String ?? ""
        if !(v is String) { tokens?.add(v) }
        text.wrappedValue = taken!
        submit(env, .search)
    }
    @ViewBuilder func body(content: Content) -> some View {
        if let all: AnyView = env.told("searchSuggestions"), env.told("suggestionsHidden") != true {
            let suggests = isOn && taken != text.wrappedValue
            // What is under them has the top that it had under its title.
            content
                .transformEnvironment(\.self) { e in if suggests, e.told["largeTitle"] == nil { e[told: "largeTitle"] = [false, CGFloat(0)] } }
                .overlay { if suggests { Group(subviews: all) { rows in if !rows.isEmpty { List { all }.listStyle(.plain).environment(\.completes, completes) } } } }
                .onChange(of: text.wrappedValue) { _, now in if now != taken { taken = nil } }
        } else { content }
    }
}
/// What the bar does while somebody searches under its title.
public struct SearchPresentationToolbarBehavior: Sendable { let keeps: Bool; public static let automatic = Self(keeps: false), avoidHidingContent = Self(keeps: true) }
/// What the screen is for. A phone has the title of an editor and of a browser beside the button that goes back.
public struct ToolbarRole: Sendable { let leads: Bool; public static let automatic = Self(leads: false), navigationStack = Self(leads: false), browser = Self(leads: true), editor = Self(leads: true) }
extension View {
    public nonisolated func searchPresentationToolbarBehavior(_ b: SearchPresentationToolbarBehavior) -> some View { kept("searchPresentationToolbarBehavior", b) }
    public nonisolated func toolbarRole(_ r: ToolbarRole) -> some View { kept("toolbarRole", r) }
}
/// The field is small, a button, until somebody touches it.
public struct SearchToolbarBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), minimize = Self(own: 1) }
/// Whether choosing the tab to search in begins the search.
public struct TabSearchActivation: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), searchTabSelection = Self(own: 1) }
public struct TextInputDictationActivation: Hashable, Sendable { let own: Int; public static let onSelect = Self(own: 0), onLook = Self(own: 1) }
public struct TextInputDictationBehavior: Hashable, Sendable {
    let own: TextInputDictationActivation?
    public static let automatic = Self(own: nil)
    public static func inline(activation: TextInputDictationActivation) -> Self { Self(own: activation) }
}
extension View {
    @ViewBuilder public nonisolated func searchToolbarBehavior(_ b: SearchToolbarBehavior) -> some View { if b.own == 0 { self } else { kept("searchToolbarBehavior", true) } }
    @ViewBuilder public nonisolated func tabViewSearchActivation(_ a: TabSearchActivation) -> some View { if a.own == 0 { self } else { kept("tabViewSearchActivation") } }
    public nonisolated func searchSelection(_ b: Binding<TextSelection?>) -> some View { kept("searchSelection", b) }
    /// A phone that nobody speaks to writes nothing down either way.
    public nonisolated func searchDictationBehavior(_ b: TextInputDictationBehavior) -> some View { self }
}
public struct ToolbarDefaultItemKind: Sendable, Equatable { let own: Int; public static let search = Self(own: 0), sidebarToggle = Self(own: 1), title = Self(own: 2) }
/// Says where the field stands among the buttons.
public struct DefaultToolbarItem: CustomizableToolbarContent, Basic {
    let kind: ToolbarDefaultItemKind, at: ToolbarItemPlacement
    public nonisolated init(kind: ToolbarDefaultItemKind, placement: ToolbarItemPlacement = .automatic) { (self.kind, at) = (kind, placement) }
}
extension DefaultToolbarItem: Made {
    func made(_ n: Node) -> some View {
        if kind != .search { unready("a default item of a bar that isn't the search field") as Void }
        return Color.clear.frame(width: 1, height: 1).kept("toolbarItem", at, kind)
    }
}

// MARK: The field

/// What a screen has to know of the field that one of its views asks for.
struct Seek: Equatable {
    /// At the bottom; under the title; under it once what is below is pulled down.
    enum At { case bottom, under, pulled }
    let on: Bool, place: SearchFieldPlacement.Own
    /// The app says itself when one searches.
    let isOffered: Bool
    /// Asked for under the title.
    var isUp: Bool { if case .drawer = place { true } else { false } }
    /// What a row of tabs around it says or hears, where the field is for all of them
    let turn: SearchLink.Turn, begins: () -> Void, ends: () -> Void
    /// The place doesn't change.
    static func == (a: Seek, b: Seek) -> Bool { a.on == b.on }
}
/// The tokens that stand before the words of a field, whatever they are.
struct Tokens {
    struct One: Identifiable { let id: AnyHashable, view: AnyView }
    let all: () -> [One], drop: (Int?) -> Void, add: (Any) -> Void
    init<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(_ b: Binding<C>, _ view: @escaping (C.Element) -> T) where C.Element: Identifiable {
        all = { b.wrappedValue.map { One(id: AnyHashable($0.id), view: AnyView(view($0))) } }
        drop = { i in var now = b.wrappedValue; if let i { guard i < now.count else { return }; now.remove(at: now.index(now.startIndex, offsetBy: i)) } else { now.removeAll() }; b.wrappedValue = now }
        add = { one in if let one = one as? C.Element { b.wrappedValue.append(one) } }
    }
}
/// The tab that it is in was chosen: the search begins once that one shows, and has heard so.
final class SearchBegins: Doing {
    private let begins: () -> Void
    init(_ begins: @escaping () -> Void) { self.begins = begins }
    override var acts: Bool { true }
    override func settle(_ h: Host) { if let node, h.appears(node) { begins() } }
}
struct Searched<Content: View>: View {
    let content: Content, text: Binding<String>, shown: Binding<Bool>?, place: SearchFieldPlacement, prompt: Text?, tokens: Tokens?
    nonisolated init(content: Content, text: Binding<String>, shown: Binding<Bool>?, place: SearchFieldPlacement, prompt: Text?, tokens: Tokens? = nil) { (self.content, self.text, self.shown, self.place, self.prompt, self.tokens) = (content, text, shown, place, prompt, tokens) }
    @State private var own = false
    @State private var turn = SearchLink.Turn()
    @Environment(\.searchLink) private var link
    /// What the field or its tab made of it, until the app's own value has followed: the screen hears of it first.
    @State private var now: Bool?
    private var on: Binding<Bool> { guard let shown else { return $own }; return Binding(get: { now ?? shown.wrappedValue }, set: { now = $0 }) }
    private func begins() { if !on.wrappedValue { withAnimation(.keys) { on.wrappedValue = true } } }
    private func ends() { withAnimation(.keys) { (link?.own ?? turn).leave(); on.wrappedValue = false; if !text.wrappedValue.isEmpty { text.wrappedValue = "" }; if tokens?.all().isEmpty == false { tokens?.drop(nil) } } }
    var body: some View {
        let on = on, isUp = place.isUp || place.own == .middle
        content
            .modifier(Suggesting(text: text, tokens: tokens, isOn: on.wrappedValue))
            .environment(\.isSearching, on.wrappedValue)
            .environment(\.dismissSearch, DismissSearchAction(run: ends))
            .kept("searchable", SearchField(text: text, on: on, prompt: prompt, tokens: tokens, isUp: isUp, isNamed: isUp || (link?.own ?? turn).isIn, ends: ends), Seek(on: on.wrappedValue, place: place.own, isOffered: shown != nil, turn: turn, begins: begins, ends: ends))
            .kept("searchBegins", SearchBegins { if let link, link.begins { begins() } })
            .onChange(of: now) { if let now { shown?.wrappedValue = now; self.now = nil } }
    }
}
/// The field without its glass, and while it is used the button that ends that, and the scopes under it.
struct SearchField: View {
    let text: Binding<String>, on: Binding<Bool>, prompt: Text?, tokens: Tokens?
    /// Asked for under the title: what is in it is a little otherwise there.
    let isUp: Bool, isNamed: Bool, ends: () -> Void
    @FocusState private var typing: Bool
    /// The last token is picked: what goes before the first letter takes it away.
    @State private var picked = false
    /// Whether the search was there when it was last asked, and whether anything was written since it began: what it is narrowed by stays from then on.
    @State private var began: Bool?
    @State private var writes = false
    @Environment(\.self) private var env
    /// The one before the first letter is picked first, and goes with the next.
    private func wipes() -> Bool {
        guard let tokens, case let count = tokens.all().count, count > 0 else { return false }
        if picked { picked = false; tokens.drop(count - 1) } else { picked = true }
        return true
    }
    var body: some View {
        let all = tokens?.all() ?? [], hasAny = !text.wrappedValue.isEmpty || !all.isEmpty
        HStack(spacing: 0) {
            Image(systemName: "magnifyingglass").fontWeight(.medium).imageScale(.medium).frame(width: 20.667).padding(.leading, 12).padding(.trailing, 8).accessibilityHidden(true)
            ForEach(all) { one in TokenView(own: one.view, isPicked: picked && one.id == all.last?.id) }
            Looking(hasTokens: !all.isEmpty, field: TextField(text: text, picks: env.told("searchSelection"), prompt: !all.isEmpty ? Text("") : prompt ?? Text(verbatim: String(system: "Search", as: "tab"))) { prompt ?? Text(verbatim: String(system: "Search", as: "tab")) }.focused($typing)).kept("wipes", wipes)
            if hasAny {
                Button { text.wrappedValue = ""; if !all.isEmpty { picked = false; tokens?.drop(nil) } } label: { Image(systemName: "xmark.circle.fill").imageScale(.medium).frame(width: 20, height: 20).padding(.leading, 6).padding(.trailing, isUp ? 14.333 : 13.333).frame(maxHeight: .infinity) }
                    .buttonStyle(QuietButtonStyle()).accessibilityLabel(String(system: "Clear text")).accessibilityIdentifier("")
            } else { Color.clear.frame(width: 13.333, height: 1) }
        }
        .kept("sought", prompt as Any)
        .frame(maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { typing = true }
        .onChange(of: typing) { _, now in if !now { picked = false }; if now, !on.wrappedValue { withAnimation(.keys) { on.wrappedValue = true } } }
        // Somebody who comes back to it finds it without the keys.
        .onChange(of: on.wrappedValue, initial: true) { _, now in if now != began { began = now; writes = false; if now != typing { typing = now } } }
        .onChange(of: text.wrappedValue) { _, now in if !now.isEmpty { writes = true }; if picked { picked = false; tokens?.drop(all.count - 1) } }
        if on.wrappedValue { Button(action: ends) { Image(systemName: "xmark") }.accessibilityLabel(isNamed ? String(system: "Close") : "close").accessibilityIdentifier("") }
        // As a button, where the screen has it at the bottom
        if !on.wrappedValue, !isUp, env.told("searchToolbarBehavior", 0) == true { Button { withAnimation(.keys) { on.wrappedValue = true } } label: { Label(String(system: "Search"), systemImage: "magnifyingglass").labelStyle(.iconOnly) }.accessibilityIdentifier("").kept("smallSeek") }
        if on.wrappedValue, let bar: AnyView = env.told("searchScopes"), let when: SearchScopeActivation = env.told("searchScopes", 1), when.own == 2 || hasAny || writes { bar }
    }
}
/// A word, or a picture and a word, on a plate among the letters.
private struct TokenView: View {
    let own: AnyView, isPicked: Bool
    private struct Look: LabelStyle { func makeBody(configuration c: Configuration) -> some View { HStack(spacing: 4.667) { c.icon.imageScale(.small); c.title } } }
    var body: some View {
        own.labelStyle(Look()).font(.body).foregroundStyle(.white).lineLimit(1)
            .padding(.horizontal, 4).frame(height: 24.333)
            .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(isPicked ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.gray)))
            .kept("token", isPicked)
            .padding(.leading, 1.667).padding(.trailing, 1.333)
    }
}
/// What is searched in, under the field.
private struct ScopeBar<V: Hashable, S: View>: View {
    let scope: Binding<V>, scopes: S
    var body: some View { Picker(selection: scope) { scopes } label: { EmptyView() }.pickerStyle(.segmented).kept("scopes").accessibilityIdentifier("scopeBar") }
}
/// What the app keeps of who has the focus, for the field to be bound to.
struct SearchFocus { let own: Doing }
/// The field as one that is searched in.
struct Looking<F: View>: Made {
    let hasTokens: Bool, field: F
    func made(_ n: Node) -> some View {
        let own = field.kept("searchField", hasTokens)
        if let f: SearchFocus = n.env.told("searchFocused") { own.kept("focused", f.own) } else { own }
    }
}

// MARK: Tokens that the app changes in their own view

/// One of them, wherever it is by then.
private nonisolated func itself<C: RandomAccessCollection & RangeReplaceableCollection>(_ all: Binding<C>, _ one: C.Element) -> Binding<C.Element> where C.Element: Identifiable {
    Binding(get: { all.wrappedValue.first { $0.id == one.id } ?? one }, set: { new in if let i = all.wrappedValue.firstIndex(where: { $0.id == one.id }) { all.wrappedValue.replaceSubrange(i..<all.wrappedValue.index(after: i), with: CollectionOfOne(new)) } })
}
extension View {
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection>(text: Binding<String>, editableTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable { searchable(text: text, tokens: editableTokens, placement: placement, prompt: prompt) { token(itself(editableTokens, $0)) } }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection>(text: Binding<String>, editableTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable { searchable(text: text, tokens: editableTokens, isPresented: isPresented, placement: placement, prompt: prompt) { token(itself(editableTokens, $0)) } }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection>(text: Binding<String>, editableTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable { searchable(text: text, tokens: editableTokens, placement: placement, prompt: prompt) { token(itself(editableTokens, $0)) } }
    public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection>(text: Binding<String>, editableTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable { searchable(text: text, tokens: editableTokens, isPresented: isPresented, placement: placement, prompt: prompt) { token(itself(editableTokens, $0)) } }
    @_disfavoredOverload public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection>(text: Binding<String>, editableTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringResource, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable { searchable(text: text, tokens: editableTokens, placement: placement, prompt: LocalizedStringKey(prompt)) { token(itself(editableTokens, $0)) } }
    @_disfavoredOverload public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection>(text: Binding<String>, editableTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringResource, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable { searchable(text: text, tokens: editableTokens, isPresented: isPresented, placement: placement, prompt: LocalizedStringKey(prompt)) { token(itself(editableTokens, $0)) } }
    @_disfavoredOverload public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, S: StringProtocol>(text: Binding<String>, editableTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: S, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable { searchable(text: text, tokens: editableTokens, placement: placement, prompt: Text(prompt)) { token(itself(editableTokens, $0)) } }
    @_disfavoredOverload public nonisolated func searchable<C: RandomAccessCollection & RangeReplaceableCollection, S: StringProtocol>(text: Binding<String>, editableTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: S, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable { searchable(text: text, tokens: editableTokens, isPresented: isPresented, placement: placement, prompt: Text(prompt)) { token(itself(editableTokens, $0)) } }
}
