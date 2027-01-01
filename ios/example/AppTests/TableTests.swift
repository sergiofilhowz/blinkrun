import SwiftUI
import XCTest

/// Tables, which are lists of their first column where a phone is held upright.
@MainActor final class TableTests: XCTestCase {
    private struct Town: Identifiable { let id: Int, name: String, country: String, people: Int?; var parts: [Town]? = nil }
    private static let towns = [Town(id: 1, name: "Lisbon", country: "Portugal", people: 545), Town(id: 2, name: "Aveiro", country: "Portugal", people: nil), Town(id: 3, name: "Oslo", country: "Norway", people: 709)]
    /// Columns of an app's own
    private struct Where: TableColumnContent {
        var tableColumnBody: some TableColumnContent<Town, KeyPathComparator<Town>> {
            TableColumn("Country", value: \.country)
            TableColumn("Shout") { Text($0.country.uppercased()) }
        }
    }
    private struct Sorted: View {
        @State var order = [KeyPathComparator(\Town.name)]
        var body: some View {
            Table(towns.sorted(using: order), sortOrder: $order) {
                TableColumn("Name", value: \.name) { Text("\($0.name)!") }.width(min: 20, max: 90)
                TableColumn("People", value: \.people) { t in Text(t.people.map { "\($0)" } ?? "?") }
                TableColumn("Id", value: \.id) { Text("#\($0.id)") }
                Where()
                TableColumn("None") { _ in EmptyView() }.width(4)
            }
        }
    }
    private struct Chosen: View {
        @State var one: Set<Int> = [3]
        var body: some View {
            VStack {
                Table(of: Town.self, selection: $one) {
                    TableColumn("Name", value: \.name)
                    TableColumn("Country") { Text($0.country) }
                } rows: {
                    Section("Some") { ForEach(towns) { t in if t.id != 2 { TableRow(t).contextMenu { Button("Go") {} } } } }
                    TableRow(towns[1])
                }
                .tableStyle(.inset)
                Text(one.sorted().map { "\($0)" }.joined(separator: ","))
            }
        }
    }
    private func words(_ v: some View) async -> [String] {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: v)
        w.isHidden = false
        for _ in 0..<5 { try? await Task.sleep(nanoseconds: 30_000_000) }
        var all: [String] = []
        func look(_ o: Any) {
            guard let o = o as? NSObject else { return }
            if o.isAccessibilityElement { if let l = o.accessibilityLabel { all.append(l) }; return }
            if let es = o.accessibilityElements, !es.isEmpty { es.forEach(look) } else if let v = o as? UIView { v.subviews.forEach(look) }
        }
        look(w)
        return all
    }
    func testFirstColumn() async {
        let all = await words(Sorted())
        XCTAssertEqual(all.filter { $0.contains("!") }, ["Aveiro!", "Lisbon!", "Oslo!"])
        XCTAssertFalse(all.contains { $0.contains("#") || $0.contains("Portugal") || $0 == "People" }, "\(all)")
    }
    func testRows() async {
        let all = await words(Chosen())
        XCTAssertEqual(all.filter { Self.towns.map(\.name).contains($0) }, ["Lisbon", "Oslo", "Aveiro"])
        XCTAssertTrue(all.contains("3"), "\(all)")
    }
}
