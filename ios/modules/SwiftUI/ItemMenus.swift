@_spi(Modules) import UIKit

// A menu for whatever row of a list or a table a finger stays on, and what a tap on one does, by what the rows stand for.

struct ItemMenu {
    /// Only for whether a row stands for something of that kind
    let choice: Choice
    let menu: (Set<AnyHashable>) -> any View, tap: ((Set<AnyHashable>) -> Void)?
    init<I: Hashable, M: View>(_ menu: @escaping (Set<I>) -> M, _ tap: ((Set<I>) -> Void)?) {
        func own(_ all: Set<AnyHashable>) -> Set<I> { Set(all.compactMap { $0.base as? I }) }
        choice = Choice(Binding<Set<I>>(get: { [] }, set: { _ in }))
        self.menu = { menu(own($0)) }
        self.tap = tap.map { f in { f(own($0)) } }
    }
}
extension View {
    public nonisolated func contextMenu<I: Hashable, M: View>(forSelectionType itemType: I.Type = I.self, @ViewBuilder menu: @escaping (Set<I>) -> M, primaryAction: ((Set<I>) -> Void)? = nil) -> some View { kept("itemMenu", ItemMenu(menu, primaryAction)) }
}
extension ListNode {
    private var items: ItemMenu? { env.isEnabled ? env.told("itemMenu") : nil }
    /// What a finger on it means: all that is chosen if it is among that, or it alone. With no row nothing of the list. Nil: nobody asks, or the row stands for nothing of that kind.
    func meant(_ row: RowBox?) -> Set<AnyHashable>? {
        guard let items else { return nil }
        guard let row else { return [] }
        return row.value(items.choice).map { chosen.contains($0) ? chosen : [$0] }
    }
    /// Opens their menu. `p`: where the finger is that is on no row, on the list's own view.
    func menuOpens(_ row: RowBox?, _ p: CGPoint = .zero) -> (() -> Void)? {
        guard let items, meant(row) != nil else { return nil }
        return { [weak self, key = row?.key] in
            guard let self else { return }
            let row = key.flatMap { k in self.rows.first { $0.key == k } }
            guard key == nil || row != nil, let all = meant(row) else { return }
            if key == nil { return open(items.menu(all), at: scroll.flatMap { v in self.host.map { v.convert(CGRect(origin: p, size: .zero), to: $0.view) } }) }
            let others = all.count < 2 ? [] : rows.filter { r in r.key != key && r.value(items.choice).map(all.contains) == true }.map(\.key)
            open(items.menu(all), held: { [weak self] in self?.rows.first { $0.key == key } }, others: others.map { k in { [weak self] in self?.rows.first { $0.key == k } } }, round: 15)
        }
    }
    /// A tap does what the app says instead of choosing the row, as long as the list isn't edited.
    func taps(_ row: RowBox) -> (() -> Void)? {
        guard !edits, let f = items?.tap, let all = meant(row), row.buttons.isEmpty else { return nil }
        return { f(all) }
    }
}
