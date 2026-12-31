import SwiftUI
import UIKit

/// One screen at a time, chosen from outside: what it looks like here is compared with what it looks like on Apple's simulator.
@main
struct GalleryApp: App {
    var body: some Scene {
        WindowGroup {
            Gallery(name: ProcessInfo.processInfo.environment["SCREEN"] ?? "text")
            #if !BLINKRUN_IOS
                .task { await Beside.go() }
            #endif
        }
    }
}

/// The screens by name, in the order that they were made.
@MainActor enum Screens {
    static let all: [(name: String, view: () -> AnyView)] = [
        ("text", { AnyView(TextScreen()) }),
        ("words", { AnyView(WordsScreen()) }),
        ("shapes", { AnyView(ShapesScreen()) }),
        ("colours", { AnyView(ColoursScreen()) }),
        ("gradients", { AnyView(GradientsScreen()) }),
        ("effects", { AnyView(EffectsScreen()) }),
        ("turns", { AnyView(TurnsScreen()) }),
        ("pictures", { AnyView(PicturesScreen()) }),
        ("canvas", { AnyView(CanvasScreen()) }),
        ("layers", { AnyView(Hosted { LayersView() }) }),
        ("contexts", { AnyView(Hosted { ContextsView() }) }),
        ("marks", { AnyView(MarksScreen()) }),
        ("labels", { AnyView(Hosted { LabelsView() }) }),
        ("symbols", { AnyView(SymbolsScreen()) }),
        ("buttons", { AnyView(ButtonsScreen()) }),
        ("switches", { AnyView(SwitchesScreen()) }),
        ("states", { AnyView(StatesScreen()) }),
        ("stacks", { AnyView(StacksScreen()) }),
        ("pickers", { AnyView(PickersScreen()) }),
        ("fields", { AnyView(FieldsScreen()) }),
        ("controls", { AnyView(Hosted { ControlsView() }) }),
        ("list", { AnyView(ListScreen()) }),
        ("plainlist", { AnyView(PlainListScreen()) }),
        ("rows", { AnyView(RowsScreen(kind: 0)) }),
        ("groupedrows", { AnyView(RowsScreen(kind: 1)) }),
        ("siderows", { AnyView(RowsScreen(kind: 2)) }),
        ("form", { AnyView(FormScreen()) }),
        ("bar", { AnyView(BarScreen(inline: false)) }),
        ("barinline", { AnyView(BarScreen(inline: true)) }),
        ("barbare", { AnyView(BareBarScreen()) }),
        ("baritems", { AnyView(BarItemsScreen()) }),
        ("barmixed", { AnyView(MixedBarScreen()) }),
        ("principal", { AnyView(PrincipalScreen()) }),
        ("scrolledbare", { AnyView(ScrolledBareScreen()) }),
        ("twotabs", { AnyView(ManyTabsScreen(count: 2)) }),
        ("fivetabs", { AnyView(ManyTabsScreen(count: 5)) }),
        ("tallsheet", { AnyView(TallSheetScreen()) }),
        ("asking", { AnyView(AskingScreen(many: false)) }),
        ("askmany", { AnyView(AskingScreen(many: true)) }),
        ("pushed", { AnyView(PushedScreen()) }),
        ("scrolled", { AnyView(ScrolledScreen()) }),
        ("tabsmore", { AnyView(TabsMoreScreen()) }),
        ("pages", { AnyView(PagesScreen()) }),
        ("tabs", { AnyView(TabsScreen()) }),
        ("sheet", { AnyView(SheetScreen()) }),
        ("fullsheet", { AnyView(FullSheetScreen()) }),
        ("alert", { AnyView(AlertScreen(one: false)) }),
        ("alertone", { AnyView(AlertScreen(one: true)) }),
        ("dialog", { AnyView(DialogScreen()) }),
        ("keyboard", { AnyView(KeyboardScreen()) }),
        ("keybar", { AnyView(KeyBarScreen()) }),
        ("keysnumber", { AnyView(KeysScreen(kind: .numberPad)) }),
        ("keysdecimal", { AnyView(KeysScreen(kind: .decimalPad)) }),
        ("keysemail", { AnyView(KeysScreen(kind: .emailAddress)) }),
        ("keysurl", { AnyView(KeysScreen(kind: .URL)) }),
        ("keyssigns", { AnyView(KeysScreen(kind: .numbersAndPunctuation)) }),
        ("keyssearch", { AnyView(KeysScreen(kind: .default)) }),
        ("menu", { AnyView(MenuScreen()) }),
        ("popover", { AnyView(PopoverScreen()) }),
        ("wheels", { AnyView(WheelsScreen()) }),
        ("more", { AnyView(MoreScreen()) }),
        ("materials", { AnyView(MaterialsScreen()) }),
        ("glass", { AnyView(GlassScreen()) }),
    ]
    static func view(_ name: String) -> AnyView {
        #if !BLINKRUN_IOS
        if name == "spaces" { return AnyView(SpacesScreen()) }
        if name.hasPrefix("ground") || name.hasPrefix("edges") { return AnyView(GroundsScreen(kind: name)) }
        #endif
        return all.first { $0.name == name }?.view() ?? AnyView(Text(verbatim: "no screen \(name)"))
    }
}
struct Gallery: View {
    let name: String
    /// The same dates and hours wherever it runs.
    var body: some View { Screens.view(name).environment(\.locale, Locale(identifier: "en_US")) }
}
/// A view of UIKit as a whole screen.
struct Hosted<V: UIView>: UIViewRepresentable {
    let make: () -> V
    init(_ make: @escaping () -> V) { self.make = make }
    func makeUIView(context: Context) -> V { make() }
    func updateUIView(_ v: V, context: Context) {}
}
