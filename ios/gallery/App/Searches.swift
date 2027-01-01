import SwiftUI

/// Where a search field may be: under the title, at the bottom, beside other buttons, in tabs, what is around it while one types, and what is said when there is nothing.
struct SearchesScreen: View {
    let kind: Int
    @State private var words = ""
    @State private var tab = 0
    private var found: [String] { (0..<30).map { "Row \($0)" }.filter { words.isEmpty || $0.contains(words) } }
    private var rows: some View { List(found, id: \.self) { Text($0) } }
    private var plain: some View { rows.navigationTitle("Search") }
    var body: some View {
        switch kind {
        case 0: NavigationStack { plain.searchable(text: $words, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Find a row") }
        case 1: NavigationStack { plain.navigationBarTitleDisplayMode(.inline).toolbar { Button("Add", systemImage: "plus") {} }.searchable(text: $words) }
        case 2: NavigationStack { plain.toolbar { ToolbarItemGroup(placement: .bottomBar) { Button("One", systemImage: "folder") {}; Spacer(); Button("Two", systemImage: "square.and.pencil") {} } }.searchable(text: $words, prompt: "Find a row") }
        case 3: TabView { NavigationStack { plain.searchable(text: $words, prompt: "Find a row") }.tabItem { Label("Rows", systemImage: "list.bullet") }; Text("Other").tabItem { Label("Other", systemImage: "star") } }
        case 4:
            TabView(selection: $tab) {
                Tab("Home", systemImage: "house", value: 0) { Text("Home") }
                Tab("Library", systemImage: "books.vertical", value: 1) { Text("Library") }
                Tab(value: 2, role: .search) { NavigationStack { plain.searchable(text: $words, prompt: "Find a row") } }
            }
        case 5: Color.gray.sheet(isPresented: .constant(true)) { NavigationStack { plain.searchable(text: $words, prompt: "Find a row") } }
        case 6: NavigationStack { plain.searchable(text: $words, prompt: "Find a row").overlay { if found.isEmpty { ContentUnavailableView.search(text: words) } } }.onAppear { words = "Nothing" }
        case 8: ContentUnavailableView("Nothing here", systemImage: "tray", description: Text("What will be here comes later."))
        case 9: ContentUnavailableView("Nothing here", systemImage: "star.fill")
        case 10: ContentUnavailableView { Label("Nothing here", systemImage: "magnifyingglass") } description: { Text("What will be here comes later, and there may be more than a line of it to read.") } actions: { Button("Look again") {}; Button("Add one") {} }
        default: NavigationStack { plain.toolbar { DefaultToolbarItem(kind: .search, placement: .bottomBar); ToolbarSpacer(.fixed, placement: .bottomBar); ToolbarItem(placement: .bottomBar) { Button("New", systemImage: "square.and.pencil") {} } }.searchable(text: $words, prompt: "Find a row") }
        }
    }
}
