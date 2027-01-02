import CryptoKit
import SwiftUI
import UIKit

struct Item: Codable, Equatable, Identifiable {
    let id: UUID
    var name: String
    var bought = false
}

@Observable
final class Basket {
    private(set) var items: [Item] = []
    var left: Int { items.count { !$0.bought } }

    func add(_ name: String) { items.append(Item(id: UUID(), name: name)) }
    func buy(_ id: Item.ID) { if let i = items.firstIndex(where: { $0.id == id }) { items[i].bought = true } }

    func save(to file: URL) throws { try JSONEncoder().encode(items).write(to: file, options: .atomic) }
    func load(from file: URL) throws { items = try JSONDecoder().decode([Item].self, from: Data(contentsOf: file)) }

    /// The same for the same names, whatever their order.
    var seal: String { SHA256.hash(data: Data(items.map(\.name).sorted().joined(separator: "\n").utf8)).map { String(format: "%02x", $0) }.joined() }
}

struct BasketView: View {
    let basket: Basket

    var body: some View {
        List(basket.items) { item in
            Button { basket.buy(item.id) } label: { Label(item.name, systemImage: item.bought ? "checkmark" : "circle") }
        }
        .navigationTitle("\(basket.left) to buy")
    }
}

final class Counter: UIViewController {
    private(set) var count = 0
    let button = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        button.addTarget(self, action: #selector(pressed), for: .touchUpInside)
        view.addSubview(button)
    }

    @objc private func pressed() { count += 1 }
}

@main
struct ExampleApp: App {
    @State private var basket = Basket()
    /// What a test of the interface wants to see instead: `-screen asking`
    private let screen = UserDefaults.standard.string(forKey: "screen")
    var body: some Scene {
        WindowGroup {
            switch screen {
            case "items": ItemsView().ignoresSafeArea()
            case "asking": AskingView()
            case "noted": NotedView()
            case "tree": TreeView()
            case "swiped": SwipedView()
            case "signs": SignsView()
            case "reach": ReachView()
            case "later": LaterView()
            case "made", "maderows": MadeView(rows: screen == "maderows")
            case "rows": RowsView()
            case "over": OverView()
            case "barred": BarredView()
            case "played": PlayedView()
            case "rolling": RollingView()
            case "said": SaidView()
            case "audited": AuditedView().ignoresSafeArea()
            case "named": NamedView()
            case "page": PageView().ignoresSafeArea()
            case "finding": FindingView()
            case "browsing": BrowsingView()
            case "worded": WordedView()
            default: NavigationStack { BasketView(basket: basket) }
            }
        }
    }
}
