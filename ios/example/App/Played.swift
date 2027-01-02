import SwiftUI
import UIKit

/// What a test plays with as somebody would: `-screen played -played offers`
struct PlayedView: View {
    private let name = UserDefaults.standard.string(forKey: "played")
    @State private var words = ""
    @State private var shown = false
    private let fruits = ["Apple", "Apricot", "Banana", "Cherry"]
    private var found: [String] { words.isEmpty ? fruits : fruits.filter { $0.hasPrefix(words.capitalized) } }
    private var rows: some View { List(1..<40) { Text("Row \($0)") }.navigationTitle("Title") }
    private func told(_ role: ToolbarRole) -> some View {
        NavigationStack(path: .constant([1])) {
            rows.navigationDestination(for: Int.self) { _ in
                Text("There").navigationTitle("Second").navigationBarTitleDisplayMode(.inline).toolbar { Button("One", systemImage: "star") {} }.toolbarRole(role)
            }
        }
    }
    var body: some View {
        switch name {
        case "offers": NavigationStack { rows.searchable(text: $words).searchSuggestions { ForEach(found, id: \.self) { Text($0).searchCompletion($0) } } }
        case "parts":
            NavigationStack {
                rows.searchable(text: $words, placement: .navigationBarDrawer(displayMode: .always)).searchSuggestions {
                    Section("Fruit") { ForEach(found, id: \.self) { Text($0).searchCompletion($0) } }
                    Section("Other") { Button("A button") {} }
                }
            }
        case "editor": told(.editor)
        case "browser": told(.browser)
        case "usual": told(.navigationStack)
        case "asks":
            Color.teal.frame(height: 300).frame(maxHeight: .infinity, alignment: .top).overlay(alignment: .bottom) { Text(words) }
                .confirmationDialog("What now?", isPresented: $shown, titleVisibility: .visible) {
                    Button("Copy") { words = "Copied" }
                    Button("Delete", role: .destructive) { words = "Deleted" }
                } message: { Text("Choose one of these.") }
                .onAppear { shown = true }
        default:
            VStack(spacing: 24) {
                Text("Over it")
                Button("From here") { shown = true }.popover(isPresented: $shown) { Text("In a popover").padding().presentationCompactAdaptation(.popover) }
            }.frame(maxHeight: .infinity, alignment: .top).onAppear { shown = true }
        }
    }
}
