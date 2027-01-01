@_spi(Modules) import UIKit

// A field to search in: at the bottom of the screen, beside the buttons there, or under the title. Measured on Apple's
// simulator (iOS 27.2).

// MARK: What an app says

public struct SearchFieldPlacement: Sendable {
    enum Own: Sendable { case automatic, toolbar, drawer(always: Bool), other(String) }
    let own: Own
    public struct NavigationBarDrawerDisplayMode: Sendable { let always: Bool; public static let automatic = Self(always: false), always = Self(always: true) }
    public static let automatic = Self(own: .automatic), toolbar = Self(own: .toolbar), navigationBarDrawer = Self(own: .drawer(always: false))
    public static let sidebar = Self(own: .other("a sidebar")), toolbarPrincipal = Self(own: .other("the middle of a bar"))
    public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> Self { Self(own: .drawer(always: displayMode.always)) }
}
public struct DismissSearchAction { var run: (@MainActor () -> Void)?; public func callAsFunction() { nonisolated(unsafe) let run = run; MainActor.assumeIsolated { run?() } } }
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
    public nonisolated func searchFocused(_ b: FocusState<Bool>.Binding) -> some View { kept("searchFocused", SearchFocus(own: Focuses(b, true, none: false))) }
    public nonisolated func searchFocused<V: Hashable>(_ b: FocusState<V>.Binding, equals: V) -> some View { kept("searchFocused", SearchFocus(own: Focuses(b, equals, none: (V.self as? any Emptiable.Type)?.empty as? V))) }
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
    /// The place doesn't change.
    static func == (a: Seek, b: Seek) -> Bool { a.on == b.on }
}
struct Searched<Content: View>: View {
    let content: Content, text: Binding<String>, shown: Binding<Bool>?, place: SearchFieldPlacement, prompt: Text?
    @State private var own = false
    private func ends() { withAnimation(.keys) { (shown ?? $own).wrappedValue = false; if !text.wrappedValue.isEmpty { text.wrappedValue = "" } } }
    var body: some View {
        let on = shown ?? $own
        content
            .environment(\.isSearching, on.wrappedValue)
            .environment(\.dismissSearch, DismissSearchAction(run: ends))
            .kept("searchable", SearchField(text: text, on: on, prompt: prompt, ends: ends), Seek(on: on.wrappedValue, place: place.own))
    }
}
/// The field without its glass, and while it is used the button that ends that.
struct SearchField: View {
    let text: Binding<String>, on: Binding<Bool>, prompt: Text?, ends: () -> Void
    @FocusState private var typing: Bool
    var body: some View {
        HStack(spacing: 0) {
            Image(systemName: "magnifyingglass").imageScale(.medium).frame(width: 20.667).padding(.leading, 12).padding(.trailing, 8).accessibilityHidden(true)
            Looking(field: TextField(text: text, prompt: prompt ?? Text("Search")) { prompt ?? Text("Search") }.focused($typing))
            if !text.wrappedValue.isEmpty {
                Button { text.wrappedValue = "" } label: { Image(systemName: "xmark.circle.fill").imageScale(.medium).frame(width: 20, height: 20).padding(.leading, 6).padding(.trailing, 13.333).frame(maxHeight: .infinity) }
                    .buttonStyle(QuietButtonStyle()).accessibilityLabel("Clear text").accessibilityIdentifier("")
            } else { Color.clear.frame(width: 13.333, height: 1) }
        }
        .kept("sought", prompt as Any)
        .frame(maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { typing = true }
        .onChange(of: typing) { _, now in if now, !on.wrappedValue { withAnimation(.keys) { on.wrappedValue = true } } }
        .onChange(of: on.wrappedValue, initial: true) { _, now in if now != typing { typing = now } }
        if on.wrappedValue { Button(action: ends) { Image(systemName: "xmark") }.accessibilityLabel("close").accessibilityIdentifier("") }
    }
}
/// What the app keeps of who has the focus, for the field to be bound to.
struct SearchFocus { let own: Doing }
/// The field as one that is searched in.
struct Looking<F: View>: Made {
    let field: F
    func made(_ n: Node) -> some View {
        let own = field.kept("searchField", true)
        if let f: SearchFocus = n.env.told("searchFocused") { own.kept("focused", f.own) } else { own }
    }
}
