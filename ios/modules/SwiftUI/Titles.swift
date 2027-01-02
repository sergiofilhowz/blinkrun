@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// The title of a screen when it can be touched: one that has a menu, or that somebody gives another name. Measured on
// Apple's simulator (iOS 27.2).

// MARK: What an app says

public struct RenameAction { let run: @MainActor () -> Void; public func callAsFunction() { nonisolated(unsafe) let run = run; MainActor.assumeIsolated { run() } } }
private nonisolated(unsafe) let renaming = OwnKey(RenameAction?.none)
extension EnvironmentValues {
    public internal(set) var rename: RenameAction? { get { self[own: renaming] } set { self[own: renaming] = newValue } }
}
extension View {
    public nonisolated func renameAction(_ f: @escaping () -> Void) -> some View { environment(\.rename, RenameAction(run: f)) }
    public nonisolated func renameAction(_ isFocused: FocusState<Bool>.Binding) -> some View { renameAction { isFocused.wrappedValue = true } }
    public nonisolated func toolbarTitleMenu<C: View>(@ViewBuilder content: () -> C) -> some View { kept("toolbarTitleMenu", AnyView(content())) }
    public nonisolated func navigationSubtitle(_ t: Text) -> some View { kept("navigationSubtitle", t) }
    public nonisolated func navigationSubtitle(_ k: LocalizedStringKey) -> some View { navigationSubtitle(Text(k)) }
    @_disfavoredOverload public nonisolated func navigationSubtitle<S: StringProtocol>(_ s: S) -> some View { navigationSubtitle(Text(verbatim: String(s))) }
    /// What a bar has without being asked for it.
    public nonisolated func toolbar(removing kind: ToolbarDefaultItemKind?) -> some View { kept("toolbarRemoving", kind as Any) }
}
/// The same menu, said among the buttons of the bar.
nonisolated public struct ToolbarTitleMenu<Content: View>: CustomizableToolbarContent, Basic {
    let content: Content?
    public nonisolated init(@ViewBuilder content: () -> Content) { self.content = content() }
}
extension ToolbarTitleMenu where Content == EmptyView { public nonisolated init() { content = nil } }
extension ToolbarTitleMenu: Made {
    func made(_ n: Node) -> some View {
        EmptyView().kept("toolbarTitleMenu", AnyView(content))
    }
}
/// How a bar gets out of the way while somebody scrolls.
public struct ToolbarMinimizationBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), never = Self(own: 1), onScrollDown = Self(own: 2), onScrollUp = Self(own: 3) }
/// When it is back.
public struct ToolbarMinimizationRestoration: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), atScrollEdge = Self(own: 1) }
/// Whether what it had is free as it goes.
public struct ToolbarMinimizationSafeAreaAdjustment: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), enabled = Self(own: 1), disabled = Self(own: 2) }
extension View {
    /// Only the bar at the top can be told so.
    @ViewBuilder public nonisolated func toolbarMinimizationBehavior(_ b: ToolbarMinimizationBehavior, for bars: ToolbarPlacement...) -> some View {
        if bars.contains(where: { $0.own == 0 || $0.own == 3 }) { kept("toolbarMinimizationBehavior", b) } else { self }
    }
    @ViewBuilder public nonisolated func toolbarMinimizationRestoration(_ r: ToolbarMinimizationRestoration, for bars: ToolbarPlacement...) -> some View {
        if bars.contains(where: { $0.own == 0 || $0.own == 3 }) { kept("toolbarMinimizationRestoration", r) } else { self }
    }
    @ViewBuilder public nonisolated func toolbarMinimizationSafeAreaAdjustment(_ a: ToolbarMinimizationSafeAreaAdjustment, for bars: ToolbarPlacement...) -> some View {
        if bars.contains(where: { $0.own == 0 || $0.own == 3 }) { kept("toolbarMinimizationSafeAreaAdjustment", a) } else { self }
    }
}
/// Asks for another name, of whatever is around it. In a menu it has no picture.
public struct RenameButton<Label: View>: Basic {
    let label: Label
    nonisolated init(own: Label) { label = own }
}
extension RenameButton: Made {
    @ViewBuilder func made(_ n: Node) -> some View {
        let rename = n.env.rename
        Button { rename?() } label: { if n.inMenu { Text(verbatim: String(system: "Rename")) } else { label } }.disabled(rename == nil)
    }
}
extension RenameButton where Label == SwiftUI.Label<Text, Image> { public nonisolated init() { self.init(own: SwiftUI.Label(String(system: "Rename"), systemImage: "pencil")) } }
/// What an item of a bar has that others have not: what was said nearest to it counts.
struct PartLook: Hashable, Sendable {
    var glass: Visibility?, rank: Double?, isFlush: Bool?, visible: Visibility?, always: Bool?
    func within(_ o: Self) -> Self { Self(glass: glass ?? o.glass, rank: rank ?? o.rank, isFlush: isFlush ?? o.isFlush, visible: visible ?? o.visible, always: always ?? o.always) }
}
public struct ToolbarItemVisibilityPriority: Hashable, Comparable, Sendable {
    public static func < (a: Self, b: Self) -> Bool { a.rank < b.rank }
    let rank: Double
    private init(rank: Double) { self.rank = rank }
    public init(lowerThan other: Self) { rank = other.rank - 1 }
    public init(higherThan other: Self) { rank = other.rank + 1 }
    public static let automatic = Self(rank: 0), low = Self(rank: -1000), high = Self(rank: 1000)
}
/// Where the title in a bar is.
public struct ToolbarTitleAlignment: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), center = Self(own: 1), leading = Self(own: 2) }
extension View {
    public nonisolated func toolbarTitleAlignment(_ alignment: ToolbarTitleAlignment) -> some View { kept("toolbarTitleAlignment", alignment) }
}
/// An item of a bar with other rooms, or with no glass under it.
public struct ToolbarPart<Content: View>: CustomizableToolbarContent, Basic { let content: Content, look: PartLook }
extension ToolbarPart: Made { func made(_ n: Node) -> some View { content.kept("toolbarPart", look) } }
extension ToolbarContent {
    public nonisolated func sharedBackgroundVisibility(_ v: Visibility) -> some ToolbarContent { ToolbarPart(content: self, look: PartLook(glass: v)) }
    /// What matters less goes into a menu first, where a bar has no room for all.
    public nonisolated func visibilityPriority(_ priority: ToolbarItemVisibilityPriority) -> some ToolbarContent { ToolbarPart(content: self, look: PartLook(rank: priority.rank)) }
    /// It reaches the edge of its glass.
    public nonisolated func contentMarginsRemoved(_ removed: Bool = true) -> some ToolbarContent { ToolbarPart(content: self, look: PartLook(isFlush: removed)) }
}
/// What a bar shows of an item once something more is said of it
public struct ToolbarWorn<Own: View>: CustomizableToolbarContent, Basic { let own: Own }
extension ToolbarWorn: Made { func made(_ n: Node) -> some View { own } }
/// In which of a bar's two ways an item can stand. No phone has a bar along its side: there all of them are as they were.
public struct ToolbarItemAxisBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), horizontalOnly = Self(own: 1), verticalPreferred = Self(own: 2) }
public struct ToolbarVerticalBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), disabled = Self(own: 1) }
public struct ToolbarVerticalCompressionBehavior: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), prefersTabBar = Self(own: 1), prefersToolbarItems = Self(own: 2) }
extension ToolbarContent {
    public nonisolated func hidden(_ hidden: Bool = true) -> some ToolbarContent { ToolbarWorn(own: hidden ? nil : Optional(self)) }
    public nonisolated func matchedTransitionSource(id: some Hashable, in namespace: Namespace.ID) -> some ToolbarContent { ToolbarWorn(own: kept("matchedTransitionSource", ZoomKey(id: AnyHashable(id), space: namespace), SourceLook())) }
    public nonisolated func axisBehavior(_ behavior: ToolbarItemAxisBehavior) -> some ToolbarContent { self }
}
extension CustomizableToolbarContent {
    public nonisolated func sharedBackgroundVisibility(_ v: Visibility) -> some CustomizableToolbarContent { ToolbarPart(content: self, look: PartLook(glass: v)) }
    public nonisolated func visibilityPriority(_ priority: ToolbarItemVisibilityPriority) -> some CustomizableToolbarContent { ToolbarPart(content: self, look: PartLook(rank: priority.rank)) }
    public nonisolated func contentMarginsRemoved(_ removed: Bool = true) -> some CustomizableToolbarContent { ToolbarPart(content: self, look: PartLook(isFlush: removed)) }
    public nonisolated func hidden(_ hidden: Bool = true) -> some CustomizableToolbarContent { ToolbarWorn(own: hidden ? nil : Optional(self)) }
    public nonisolated func matchedTransitionSource(id: some Hashable, in namespace: Namespace.ID) -> some CustomizableToolbarContent { ToolbarWorn(own: kept("matchedTransitionSource", ZoomKey(id: AnyHashable(id), space: namespace), SourceLook())) }
    public nonisolated func axisBehavior(_ behavior: ToolbarItemAxisBehavior) -> some CustomizableToolbarContent { self }
    public nonisolated func defaultCustomization() -> some CustomizableToolbarContent { self }
    public nonisolated func defaultCustomization(_ defaultVisibility: Visibility = .automatic, options: ToolbarCustomizationOptions = []) -> some CustomizableToolbarContent {
        ToolbarPart(content: self, look: PartLook(visible: defaultVisibility, always: options.contains(.alwaysAvailable)))
    }
}
public struct ToolbarCustomizationOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static var alwaysAvailable: Self { Self(rawValue: 1) } }
/// The bar of a container itself: that of the tabs at the side, which no phone has.
public struct ContentToolbarPlacement: Hashable, Sendable { let own: Int; public static let tabViewSidebar = Self(own: 0) }
extension View {
    /// What is always in the menu at the end of the bar at the top
    public nonisolated func toolbarOverflowMenu<C: View>(@ViewBuilder content: () -> C) -> some View { let c = content(); return toolbar { ToolbarOverflowMenu { c } } }
    public nonisolated func toolbarVerticalBehavior(_ behavior: ToolbarVerticalBehavior) -> some View { self }
    public nonisolated func toolbarVerticalCompressionBehavior(_ behavior: ToolbarVerticalCompressionBehavior) -> some View { self }
    public nonisolated func contentToolbar<Content: View>(for placement: ContentToolbarPlacement, @ViewBuilder content: () -> Content) -> some View { self }
}

// MARK: The title

/// What the words in the bar do when they are touched.
struct Called {
    var words: String, name: Binding<String>?, menu: AnyView?
    /// Of both, how often they were said anew
    var turn = 0
    struct Same: Equatable { let words: String, renames: Bool, menus: Bool, turn: Int }
    var same: Same { Same(words: words, renames: name != nil, menus: menu != nil, turn: turn) }
}
struct CalledTitle: View {
    let named: Called, font: UIFont
    @State private var renames = false
    @Environment(\.rename) private var rename
    var body: some View {
        if renames, let name = named.name {
            NameField(words: named.words, font: font) { now in
                renames = false
                if !now.isEmpty, now != name.wrappedValue { name.wrappedValue = now }
            }
            .frame(maxWidth: .infinity).frame(height: 34)
        } else {
            Menu {
                if let menu = named.menu { menu } else { Button { renames = true } label: { Label(String(system: "Rename"), systemImage: "pencil") } }
            } label: {
                HStack(spacing: 7.333) {
                    Text(verbatim: named.words).font(Font(font))
                    Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold)).foregroundStyle(.secondary).frame(width: 17.333, height: 17.333)
                        .background(Circle().fill(Color(uiColor: .secondarySystemFill))).padding(.trailing, 1.333).offset(y: 0.333).accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(QuietButtonStyle())
            .environment(\.rename, rename ?? named.name.map { _ in RenameAction { renames = true } })
            .kept("named", named.words)
        }
    }
}
/// It has all its words picked as it comes, and says what it has when it is left.
private struct NameField: UIViewRepresentable {
    let words: String, font: UIFont, done: (String) -> Void
    final class Ear: NSObject, UITextFieldDelegate {
        var done: (String) -> Void
        init(_ f: @escaping (String) -> Void) { done = f }
        func textFieldShouldReturn(_ f: UITextField) -> Bool { f.resignFirstResponder(); return true }
        func textFieldDidEndEditing(_ f: UITextField) { done(f.text ?? "") }
    }
    final class Field: UITextField {
        override func didMoveToWindow() { super.didMoveToWindow(); if window != nil, !isFirstResponder { _ = becomeFirstResponder(); selectAll(nil) } }
    }
    func makeCoordinator() -> Ear { Ear(done) }
    func makeUIView(context: Context) -> Field {
        let f = Field(frame: .zero)
        (f.text, f.font, f.textAlignment, f.returnKeyType, f.clearButtonMode) = (words, font, .center, .done, .always)
        (f.backgroundColor, f.layer.cornerRadius, f.delegate) = (.tertiarySystemFill, 10, context.coordinator)
        return f
    }
    func updateUIView(_ f: Field, context: Context) { context.coordinator.done = done }
}
