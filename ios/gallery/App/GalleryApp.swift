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
    ]
    static func view(_ name: String) -> AnyView { all.first { $0.name == name }?.view() ?? AnyView(Text(verbatim: "no screen \(name)")) }
}
struct Gallery: View {
    let name: String
    var body: some View { Screens.view(name) }
}
/// A view of UIKit as a whole screen.
struct Hosted<V: UIView>: UIViewRepresentable {
    let make: () -> V
    init(_ make: @escaping () -> V) { self.make = make }
    func makeUIView(context: Context) -> V { make() }
    func updateUIView(_ v: V, context: Context) {}
}
