@_spi(Modules) import UIKit

// What the view that has the focus gives to the clipboard, and takes from it.

extension View {
    public nonisolated func copyable<T: Transferable>(_ payload: @autoclosure @escaping () -> [T]) -> some View { kept("copyable", Clip { _ in payload().map(carried) }) }
    public nonisolated func cuttable<T: Transferable>(for: T.Type = T.self, action: @escaping () -> [T]) -> some View { kept("cuttable", Clip(asks: false) { _ in action().map(carried) }) }
    public nonisolated func pasteDestination<T: Transferable>(for: T.Type = T.self, action: @escaping ([T]) -> Void, validator: @escaping ([T]) -> [T] = { $0 }) -> some View {
        kept("pasteDestination", Clip { all in
            let some = all.filter { $0.carries(T.self) }
            return some.isEmpty ? [] : [NSItemProvider()]
        } takes: { all in Loading(all.filter { $0.carries(T.self) }) { let good = validator($0); if !good.isEmpty { action(good) } }.start() })
    }
}
/// What goes along, or whether anything of that would be taken; `asks`: whether that may be asked before it is meant.
struct Clip { var asks = true; let gives: ([NSItemProvider]) -> [NSItemProvider]; var takes: ([NSItemProvider]) -> Void = { _ in } }

extension Host {
    /// Of those around the view that takes keys, the nearest that does this.
    private func clip(_ name: String) -> Clip? { hearer.flatMap { from in ([from] + from.ups()).lazy.compactMap { $0 as? any Told }.first { $0.toldName == name && $0.env.isEnabled }?.toldValues[0] as? Clip } }
    /// Nil for what is none of these.
    func can(_ a: String) -> Bool? {
        let name = a == "copy:" ? "copyable" : a == "cut:" ? "cuttable" : a == "paste:" ? "pasteDestination" : nil
        return name.map { n in clip(n).map { !$0.asks || !$0.gives(n == "pasteDestination" ? UIPasteboard.general.itemProviders : []).isEmpty } ?? false }
    }
    func copies(_ name: String) { if let all = clip(name)?.gives([]), !all.isEmpty { UIPasteboard.general.itemProviders = all } }
    func pastes() { clip("pasteDestination")?.takes(UIPasteboard.general.itemProviders) }
}
