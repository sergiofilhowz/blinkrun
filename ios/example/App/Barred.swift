import SwiftUI
import UIKit

/// What scrolls in several places, for the tests of its scroll bars: `-screen barred -barred nav`
struct BarredView: View {
    private let name = UserDefaults.standard.string(forKey: "barred")
    @State private var sheet = true
    @State private var words = ""
    @FocusState private var writes: Bool
    private var rows: some View { VStack(spacing: 0) { ForEach(0..<60) { Text("Row \($0)").frame(maxWidth: .infinity, minHeight: 44) } } }
    private var cells: some View { HStack(spacing: 10) { ForEach(0..<14) { Text("Cell \($0)").frame(width: 90, height: 60) } } }
    var body: some View {
        switch name {
        case "nav": NavigationStack { ScrollView { rows }.navigationTitle("Title") }
        case "across": VStack(spacing: 0) { ScrollView(.horizontal) { cells }; Color.green }
        case "solid": NavigationStack { List(0..<60) { Text("Row \($0)") }.navigationTitle("Title").toolbarBackground(.visible, for: .navigationBar) }
        case "list": List(0..<60) { Text("Row \($0)") }
        case "numbers", "letters": TextField("Words", text: $words).keyboardType(name == "numbers" ? .numberPad : .default).focused($writes).onAppear { writes = true }
        case "linked": LinkedTabs()
        case "month": DatePicker("Day", selection: .constant(Date(timeIntervalSince1970: 1_800_000_000)), displayedComponents: .date).datePickerStyle(.graphical).frame(maxHeight: .infinity, alignment: .top)
        case "menu": OverAPlace().ignoresSafeArea()
        case "editor": TextEditor(text: .constant("Words"))
        case "pages":
            VStack(spacing: 0) {
                TabView { ForEach(0..<4) { Text("Page \($0)") } }.tabViewStyle(.page)
                TabView { Text("One"); Text("Two") }.tabViewStyle(.page).frame(height: 200)
            }
        case "around": ScrollView(.horizontal) { cells.frame(maxHeight: .infinity) }.ignoresSafeArea()
        case "middle": ScrollView { rows }.frame(width: 52)
        case "sheet": Color.green.sheet(isPresented: $sheet) { ScrollView { rows }.presentationDetents([.medium]) }
        default: ScrollView { rows }
        }
    }
}
/// The tab to search in begins the search by itself, and its end leads back.
private struct LinkedTabs: View {
    @State private var words = ""
    var body: some View {
        TabView {
            Tab("One", systemImage: "house") { Text("First") }
            Tab("Two", systemImage: "star") { Text("Second") }
            Tab(role: .search) { NavigationStack { List(0..<5) { Text("Found \($0)") }.navigationTitle("Find").searchable(text: $words) } }
        }
        .tabViewSearchActivation(.searchTabSelection)
    }
}
/// A menu over a place that is lower than a phone on its side is high.
private struct OverAPlace: UIViewControllerRepresentable {
    final class Shown: UIViewController, UIEditMenuInteractionDelegate {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            let menu = UIEditMenuInteraction(delegate: self)
            view.addInteraction(menu)
            menu.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: CGPoint(x: 200, y: 400)))
        }
        func editMenuInteraction(_ i: UIEditMenuInteraction, menuFor: UIEditMenuConfiguration, suggestedActions: [UIMenuElement]) -> UIMenu? {
            UIMenu(children: ["Copy", "Paste", "Look at it"].map { UIAction(title: $0) { _ in } })
        }
    }
    func makeUIViewController(context: Context) -> Shown { Shown() }
    func updateUIViewController(_ c: Shown, context: Context) {}
}
