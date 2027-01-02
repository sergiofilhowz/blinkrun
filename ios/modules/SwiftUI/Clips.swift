@_spi(Modules) import UIKit

// What the view that has the focus gives to the clipboard, and takes from it.

extension View {
    public nonisolated func copyable<T: Transferable>(_ payload: @autoclosure @escaping () -> [T]) -> some View { kept("copyable", Clip { payload().map(carried) }) }
    public nonisolated func cuttable<T: Transferable>(for: T.Type = T.self, action: @escaping () -> [T]) -> some View { kept("cuttable", Clip { action().map(carried) }) }
    public nonisolated func pasteDestination<T: Transferable>(for: T.Type = T.self, action: @escaping ([T]) -> Void, validator: @escaping ([T]) -> [T] = { $0 }) -> some View {
        kept("pasteDestination", Clip(fits: { $0.carries(T.self) }) { all in Loading(all.filter { $0.carries(T.self) }) { let good = validator($0); if !good.isEmpty { action(good) } }.start() })
    }
}
/// What goes to the clipboard, which is asked only once it is to go there; or what would be taken from it, and what is done with that
struct Clip {
    var gives: () -> [NSItemProvider] = { [] }, fits: (NSItemProvider) -> Bool = { _ in true }, takes: ([NSItemProvider]) -> Void = { _ in }
    init(_ f: @escaping () -> [NSItemProvider]) { gives = f }
    init(fits: @escaping (NSItemProvider) -> Bool, _ f: @escaping ([NSItemProvider]) -> Void) { (self.fits, takes) = (fits, f) }
}

extension Host {
    /// Of those around the view that takes keys, the nearest that does this.
    private func clip(_ name: String) -> Clip? { hearer.flatMap { from in ([from] + from.ups()).lazy.compactMap { $0 as? any Told }.first { $0.toldName == name && $0.env.isEnabled }?.toldValues[0] as? Clip } }
    /// Nil for what is none of these.
    func can(_ a: String) -> Bool? {
        let name = a == "copy:" ? "copyable" : a == "cut:" ? "cuttable" : a == "paste:" ? "pasteDestination" : nil
        return name.map { n in clip(n).map { c in n != "pasteDestination" || UIPasteboard.general.itemProviders.contains(where: c.fits) } ?? false }
    }
    func copies(_ name: String) { if let all = clip(name)?.gives(), !all.isEmpty { UIPasteboard.general.items = []; UIPasteboard.general.itemProviders = all } }
    func pastes() { clip("pasteDestination")?.takes(UIPasteboard.general.itemProviders) }
}
