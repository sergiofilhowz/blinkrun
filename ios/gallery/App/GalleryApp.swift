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
    typealias Screen = (name: String, view: () -> AnyView)
    static let all = first + second + third + KitScreen.all
    private static let first: [Screen] = [
        ("text", { AnyView(TextScreen()) }),
        ("words", { AnyView(WordsScreen()) }),
        ("shapes", { AnyView(ShapesScreen()) }),
        ("colours", { AnyView(ColoursScreen()) }),
        ("gradients", { AnyView(GradientsScreen()) }),
        ("effects", { AnyView(EffectsScreen()) }),
        ("turns", { AnyView(TurnsScreen()) }),
        ("pictures", { AnyView(PicturesScreen()) }),
        ("canvas", { AnyView(CanvasScreen()) }),
        ("canvasmodes", { AnyView(CanvasModesScreen()) }),
        ("canvaslayers", { AnyView(CanvasModesScreen(whole: true)) }),
        ("canvasfilters", { AnyView(CanvasFiltersScreen()) }),
        ("canvasparts", { AnyView(CanvasPartsScreen()) }),
        ("layers", { AnyView(Hosted { LayersView() }) }),
        ("faces", { AnyView(FacesScreen()) }),
        ("kinds", { AnyView(Hosted { KindsView() }) }),
        ("columns", { AnyView(Hosted { FramesView() }) }),
        ("emitters", { AnyView(Hosted { EmittersView(loose: false) }) }),
        ("emitterslots", { AnyView(Hosted { EmittersView(loose: true) }) }),
        ("frozen", { AnyView(Hosted { FrozenView() }) }),
        ("halves", { AnyView(HalvesScreen()) }), ("comes", { AnyView(ComesScreen()) }), ("fades", { AnyView(FadesScreen()) }), ("leaves", { AnyView(LeavesScreen()) }), ("goes", { AnyView(GoesScreen()) }), ("opens", { AnyView(OpensScreen()) }),
        ("calendar", { AnyView(CalendarScreen(both: false)) }),
        ("calendarboth", { AnyView(CalendarScreen(both: true)) }), ("calendartoday", { AnyView(CalendarScreen(both: false, from: 0)) }), ("calendarnow", { AnyView(CalendarScreen(both: false, from: -9)) }),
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
    ]
    private static let second: [Screen] = [
        ("asking", { AnyView(AskingScreen(many: false)) }),
        ("askmany", { AnyView(AskingScreen(many: true)) }),
        ("pushed", { AnyView(PushedScreen()) }),
        ("scrolled", { AnyView(ScrolledScreen()) }),
        ("tabsmore", { AnyView(TabsMoreScreen()) }),
        ("pages", { AnyView(PagesScreen()) }),
        ("tabs", { AnyView(TabsScreen()) }),
        ("sheet", { AnyView(SheetScreen()) }),
        ("fullsheet", { AnyView(FullSheetScreen()) }),
        ("sheetlow", { AnyView(SheetsScreen(kind: 0)) }),
        ("sheetpart", { AnyView(SheetsScreen(kind: 1)) }),
        ("sheethigh", { AnyView(SheetsScreen(kind: 2)) }),
        ("sheettwo", { AnyView(SheetsScreen(kind: 3)) }),
        ("sheetback", { AnyView(SheetsScreen(kind: 4)) }),
        ("sheetbar", { AnyView(SheetsScreen(kind: 5)) }),
        ("sheetkeys", { AnyView(SheetsScreen(kind: 8)) }),
        ("sheetlowkeys", { AnyView(SheetsScreen(kind: 6)) }),
        ("sheetsheet", { AnyView(SheetsScreen(kind: 7)) }),
        ("uiasksheet", { AnyView(OverUIKit(kind: 0).ignoresSafeArea()) }),
        ("uiask", { AnyView(OverUIKit(kind: 1).ignoresSafeArea()) }),
        ("uipush", { AnyView(OverUIKit(kind: 8).ignoresSafeArea()) }),
        ("uiedithigh", { AnyView(OverUIKit(kind: 9).ignoresSafeArea()) }),
        ("uieditlow", { AnyView(OverUIKit(kind: 10).ignoresSafeArea()) }),
        ("scrolls0", { AnyView(ScrollsScreen(kind: 0).ignoresSafeArea()) }),
        ("scrolls1", { AnyView(ScrollsScreen(kind: 1).ignoresSafeArea()) }),
        ("scrolls2", { AnyView(ScrollsScreen(kind: 2).ignoresSafeArea()) }),
        ("scrolls3", { AnyView(ScrollsScreen(kind: 3).ignoresSafeArea()) }),
        ("scrolls4", { AnyView(ScrollsScreen(kind: 4).ignoresSafeArea()) }),
        ("swipeaway", { AnyView(SwipeAwayScreen(kind: 0)) }),
        ("swipelong", { AnyView(SwipeAwayScreen(kind: 2)) }),
        ("drags", { AnyView(DragsScreen(kind: 0)) }),
        ("dragsmore", { AnyView(DragsScreen(kind: 1)) }),
        ("dragslist", { AnyView(DragsScreen(kind: 2)) }),
        ("dragsnested", { AnyView(DragsScreen(kind: 3)) }),
        ("dragsfields", { AnyView(DragsScreen(kind: 4)) }),
        ("dragswords", { AnyView(DragsScreen(kind: 5)) }), ("dragsgrounds", { AnyView(DragsScreen(kind: 6)) }),
        ("swipeplain", { AnyView(SwipeAwayScreen(kind: 1)) }),
        ("slides", { AnyView(SlidesScreen(kind: 0)) }),
        ("cards", { AnyView(SlidesScreen(kind: 1)) }),
        ("refresh", { AnyView(RefreshScreen()) }),
        ("scrolls7", { AnyView(ScrollsScreen(kind: 7).ignoresSafeArea()) }),
        ("scrolls8", { AnyView(ScrollsScreen(kind: 8).ignoresSafeArea()) }),
        ("scrolls9", { AnyView(ScrollsScreen(kind: 9).ignoresSafeArea()) }),
        ("scrolls6", { AnyView(ScrollsScreen(kind: 6).ignoresSafeArea()) }),
        ("scrolls5", { AnyView(ScrollsScreen(kind: 5).ignoresSafeArea()) }),
        ("uitext", { AnyView(OverUIKit(kind: 7).ignoresSafeArea()) }),
        ("uieditrect", { AnyView(OverUIKit(kind: 5).ignoresSafeArea()) }),
        ("uiedit", { AnyView(OverUIKit(kind: 2).ignoresSafeArea()) }),
    ]
    private static let third: [Screen] = [
        ("uikeys", { AnyView(OverUIKit(kind: 3).ignoresSafeArea()) }),
        ("uirefresh", { AnyView(OverUIKit(kind: 4).ignoresSafeArea()) }),
        ("search", { AnyView(SearchScreen()) }),
        ("uibar", { AnyView(StackOfUIKit().ignoresSafeArea()) }),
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
        ("keyssearch", { AnyView(KeysScreen(ends: .search)) }),
        ("keysplain", { AnyView(KeysScreen(ends: .done, plain: true)) }),
        ("keysascii", { AnyView(KeysScreen(kind: .asciiCapable, ends: .go, plain: true)) }),
        ("keysphone", { AnyView(KeysScreen(kind: .phonePad)) }),
        ("keyssecret", { AnyView(KeysScreen(ends: .next, secret: true)) }),
        ("keystwitter", { AnyView(KeysScreen(kind: .twitter, ends: .send)) }),
        ("keysweb", { AnyView(KeysScreen(kind: .webSearch, ends: .join)) }),
        ("keysname", { AnyView(KeysScreen(kind: .namePhonePad, ends: .route)) }),
        ("keyson", { AnyView(KeysScreen(ends: .continue, dark: true)) }),
        ("menu", { AnyView(MenuScreen()) }),
        ("menubar", { AnyView(MenuBarScreen()) }),
        ("menulong", { AnyView(MenuLongScreen()) }),
        ("uimenu", { AnyView(UIMenuScreen()) }),
        ("swipe", { AnyView(SwipeScreen()) }),
        ("swipes", { AnyView(SwipesScreen()) }),
        ("redacted", { AnyView(RedactedScreen()) }),
        ("heights", { AnyView(HeightsScreen()) }),
        ("renderer", { AnyView(RendererScreen()) }),
        ("around", { AnyView(AroundScreen()) }),
        ("turned", { AnyView(TurnedScreen()) }),
        ("barground0", { AnyView(GroundsOfBarsScreen(kind: 0)) }),
        ("barground1", { AnyView(GroundsOfBarsScreen(kind: 1)) }),
        ("barground2", { AnyView(GroundsOfBarsScreen(kind: 2)) }),
        ("barground3", { AnyView(GroundsOfBarsScreen(kind: 3)) }),
        ("barground4", { AnyView(GroundsOfBarsScreen(kind: 4)) }),
        ("barground5", { AnyView(GroundsOfBarsScreen(kind: 5)) }),
        ("barground6", { AnyView(GroundsOfBarsScreen(kind: 6)) }),
        ("barground7", { AnyView(GroundsOfBarsScreen(kind: 7)) }),
        ("barground8", { AnyView(GroundsOfBarsScreen(kind: 8)) }),
        ("barground9", { AnyView(GroundsOfBarsScreen(kind: 9)) }),
        ("barground10", { AnyView(GroundsOfBarsScreen(kind: 10)) }),
        ("barground11", { AnyView(GroundsOfBarsScreen(kind: 11)) }),
        ("barground12", { AnyView(GroundsOfBarsScreen(kind: 12)) }),
        ("barground13", { AnyView(GroundsOfBarsScreen(kind: 13)) }),
        ("barground14", { AnyView(GroundsOfBarsScreen(kind: 14)) }),
        ("barground15", { AnyView(GroundsOfBarsScreen(kind: 15)) }),
        ("barground16", { AnyView(GroundsOfBarsScreen(kind: 16)) }),
        ("bothways", { AnyView(BothWaysScreen()) }),
        ("photos", { AnyView(PhotosScreen(most: 1)) }),
        ("photosmany", { AnyView(PhotosScreen(most: 3)) }),
        ("photoslabel", { AnyView(PhotosLabelScreen()) }),
        ("roles", { AnyView(RoleButtonsScreen()) }),
        ("barsloud0", { AnyView(BarsLoudScreen(kind: 0)) }),
        ("barsloud1", { AnyView(BarsLoudScreen(kind: 1)) }),
        ("barsloud2", { AnyView(BarsLoudScreen(kind: 2)) }),
        ("barsoff", { AnyView(BarsOffScreen(kind: 0)) }),
        ("barsoffsheet", { AnyView(BarsOffScreen(kind: 1)) }),
        ("barsoffuikit", { AnyView(BarsOffScreen(kind: 2)) }),
        ("finder", { AnyView(FinderScreen(count: 11)) }),
        ("finderfew", { AnyView(FinderScreen(count: 4)) }),
        ("hits", { AnyView(HitsScreen()) }),
        ("rowhits", { AnyView(RowHitsScreen(kind: 0)) }),
        ("rowhitsmixed", { AnyView(RowHitsScreen(kind: 1)) }),
        ("rowhitsopen", { AnyView(RowHitsScreen(kind: 2)) }),
        ("hitsmore", { AnyView(HitsScreen(more: true)) }),
        ("tight", { AnyView(TightScreen()) }),
        ("signs", { AnyView(SignsScreen()) }),
        ("searchon", { AnyView(SearchOnScreen(drawer: false)) }),
        ("searchtop", { AnyView(SearchOnScreen(drawer: true)) }),
        ("uinav", { AnyView(UIKitBarsScreen(kind: 0).ignoresSafeArea()) }),
        ("uipushed", { AnyView(UIKitBarsScreen(kind: 1).ignoresSafeArea()) }),
        ("backs", { AnyView(BacksScreen(kind: .uikit)) }),
        ("backsswiftui", { AnyView(BacksScreen(kind: .swiftui)) }),
        ("edges", { AnyView(BacksScreen(kind: .edges)) }),
        ("uitools", { AnyView(UIKitBarsScreen(kind: 2).ignoresSafeArea()) }),
        ("keysover", { AnyView(KeysOverScreen()) }),
        ("keysnext", { AnyView(KeysScreen(ends: .next)) }),
        ("keyssend", { AnyView(KeysScreen(ends: .send)) }),
        ("popover", { AnyView(PopoverScreen()) }),
        ("wheels", { AnyView(WheelsScreen()) }),
        ("more", { AnyView(MoreScreen()) }),
        ("materials", { AnyView(MaterialsScreen()) }),
        ("glass", { AnyView(GlassScreen()) }),
    ]
    static func view(_ name: String) -> AnyView {
        if name == "motions" { return AnyView(MotionsScreen()) }
        #if !BLINKRUN_IOS
        if name == "spaces" { return AnyView(SpacesScreen()) }
        if name.hasPrefix("ground") || name.hasPrefix("edges") { return AnyView(GroundsScreen(kind: name)) }
        #endif
        if name.hasPrefix("searches"), let n = Int(name.dropFirst(8)) { return AnyView(SearchesScreen(kind: n)) }
        if name.hasPrefix("top") { return AnyView(TopScreen(kind: String(name.dropFirst(3)))) }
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
