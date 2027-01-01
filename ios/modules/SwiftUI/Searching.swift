@_spi(Modules) import UIKit

// A field to search in: at the bottom of the screen, beside the buttons there, or under the title. Measured on Apple's
// simulator (iOS 27.2).

// MARK: What an app says

public struct SearchFieldPlacement: Sendable {
    enum Own: Sendable { case automatic, toolbar, drawer(always: Bool), other(String) }
    let own: Own
    var isUp: Bool { if case .drawer = own { true } else { false } }
    public struct NavigationBarDrawerDisplayMode: Sendable { let always: Bool; public static let automatic = Self(always: false), always = Self(always: true) }
    public static let automatic = Self(own: .automatic), toolbar = Self(own: .toolbar), navigationBarDrawer = Self(own: .drawer(always: false))
    public static let sidebar = Self(own: .other("a sidebar")), toolbarPrincipal = Self(own: .other("the middle of a bar"))
    public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> Self { Self(own: .drawer(always: displayMode.always)) }
}
@MainActor @preconcurrency public struct DismissSearchAction { var run: (@MainActor () -> Void)?; public func callAsFunction() { nonisolated(unsafe) let run = run; MainActor.assumeIsolated { run?() } } }
private nonisolated(unsafe) let keys = (searching: OwnKey(false), dismiss: OwnKey(DismissSearchAction()))
extension EnvironmentValues {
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
/// The field is small, a button, until somebody touches it.
public struct SearchToolbarBehavior: Sendable { let own: Int; public static let automatic = Self(own: 0), minimize = Self(own: 1) }
/// Whether choosing the tab to search in begins the search.
public struct TabSearchActivation: Sendable { let own: Int; public static let automatic = Self(own: 0), searchTabSelection = Self(own: 1) }
public struct TextInputDictationActivation: Hashable, Sendable { let own: Int; public static let onSelect = Self(own: 0), onLook = Self(own: 1) }
public struct TextInputDictationBehavior: Hashable, Sendable {
    let own: TextInputDictationActivation?
    public static let automatic = Self(own: nil)
    public static func inline(activation: TextInputDictationActivation) -> Self { Self(own: activation) }
}
extension View {
    @ViewBuilder public nonisolated func searchToolbarBehavior(_ b: SearchToolbarBehavior) -> some View { if b.own == 0 { self } else { kept("searchToolbarBehavior") } }
    @ViewBuilder public nonisolated func tabViewSearchActivation(_ a: TabSearchActivation) -> some View { if a.own == 0 { self } else { kept("tabViewSearchActivation") } }
    public nonisolated func searchSelection(_ b: Binding<TextSelection?>) -> some View { kept("searchSelection", b) }
    /// A phone that nobody speaks to writes nothing down either way.
    public nonisolated func searchDictationBehavior(_ b: TextInputDictationBehavior) -> some View { self }
}
public struct ToolbarDefaultItemKind: Sendable, Equatable { let own: Int; public static let search = Self(own: 0), sidebarToggle = Self(own: 1), title = Self(own: 2) }
/// Says where the field stands among the buttons.
public struct DefaultToolbarItem: ToolbarContent, Basic {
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
    /// The place doesn't change.
    static func == (a: Seek, b: Seek) -> Bool { a.on == b.on }
}
/// The tokens that stand before the words of a field, whatever they are.
struct Tokens {
    struct One: Identifiable { let id: AnyHashable, view: AnyView }
    let all: () -> [One], drop: (Int?) -> Void
    init<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(_ b: Binding<C>, _ view: @escaping (C.Element) -> T) where C.Element: Identifiable {
        all = { b.wrappedValue.map { One(id: AnyHashable($0.id), view: AnyView(view($0))) } }
        drop = { i in var now = b.wrappedValue; if let i { guard i < now.count else { return }; now.remove(at: now.index(now.startIndex, offsetBy: i)) } else { now.removeAll() }; b.wrappedValue = now }
    }
}
struct Searched<Content: View>: View {
    let content: Content, text: Binding<String>, shown: Binding<Bool>?, place: SearchFieldPlacement, prompt: Text?, tokens: Tokens?
    nonisolated init(content: Content, text: Binding<String>, shown: Binding<Bool>?, place: SearchFieldPlacement, prompt: Text?, tokens: Tokens? = nil) { (self.content, self.text, self.shown, self.place, self.prompt, self.tokens) = (content, text, shown, place, prompt, tokens) }
    @State private var own = false
    private func ends() { withAnimation(.keys) { (shown ?? $own).wrappedValue = false; if !text.wrappedValue.isEmpty { text.wrappedValue = "" }; if tokens?.all().isEmpty == false { tokens?.drop(nil) } } }
    var body: some View {
        let on = shown ?? $own
        content
            .environment(\.isSearching, on.wrappedValue)
            .environment(\.dismissSearch, DismissSearchAction(run: ends))
            .kept("searchable", SearchField(text: text, on: on, prompt: prompt, tokens: tokens, isUp: place.isUp, ends: ends), Seek(on: on.wrappedValue, place: place.own, isOffered: shown != nil))
    }
}
/// The field without its glass, and while it is used the button that ends that, and the scopes under it.
struct SearchField: View {
    let text: Binding<String>, on: Binding<Bool>, prompt: Text?, tokens: Tokens?
    /// Asked for under the title: what is in it is a little otherwise there.
    let isUp: Bool, ends: () -> Void
    @FocusState private var typing: Bool
    /// The last token is picked: what goes before the first letter takes it away.
    @State private var picked = false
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
            Looking(hasTokens: !all.isEmpty, field: TextField(text: text, prompt: !all.isEmpty ? Text("") : prompt ?? Text("Search")) { prompt ?? Text("Search") }.focused($typing)).kept("wipes", wipes)
            if hasAny {
                Button { text.wrappedValue = ""; if !all.isEmpty { picked = false; tokens?.drop(nil) } } label: { Image(systemName: "xmark.circle.fill").imageScale(.medium).frame(width: 20, height: 20).padding(.leading, 6).padding(.trailing, isUp ? 14.333 : 13.333).frame(maxHeight: .infinity) }
                    .buttonStyle(QuietButtonStyle()).accessibilityLabel("Clear text").accessibilityIdentifier("")
            } else { Color.clear.frame(width: 13.333, height: 1) }
        }
        .kept("sought", prompt as Any)
        .frame(maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { typing = true }
        .onChange(of: typing) { _, now in if !now { picked = false }; if now, !on.wrappedValue { withAnimation(.keys) { on.wrappedValue = true } } }
        .onChange(of: on.wrappedValue, initial: true) { _, now in if now != typing { typing = now } }
        .onChange(of: text.wrappedValue) { if picked { picked = false; tokens?.drop(all.count - 1) } }
        if on.wrappedValue { Button(action: ends) { Image(systemName: "xmark") }.accessibilityLabel(isUp ? "Close" : "close").accessibilityIdentifier("") }
        if on.wrappedValue, let bar: AnyView = env.told("searchScopes"), let when: SearchScopeActivation = env.told("searchScopes", 1), when.own == 2 || hasAny { bar }
    }
}
/// A word, or a picture and a word, on a plate among the letters.
private struct TokenView: View {
    let own: AnyView, isPicked: Bool
    private struct Look: LabelStyle { func makeBody(configuration c: Configuration) -> some View { HStack(spacing: 5) { c.icon.imageScale(.small); c.title } } }
    var body: some View {
        own.labelStyle(Look()).font(.body).foregroundStyle(.white).lineLimit(1)
            .padding(.horizontal, 4).frame(height: 24.333)
            .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(isPicked ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.gray)))
            .kept("token", isPicked)
            .padding(.leading, 0.667).padding(.trailing, 1.333)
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
