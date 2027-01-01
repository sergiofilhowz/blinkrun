import SwiftUI

/// What scrolls in several places, for the tests of its scroll bars: `-screen barred -barred nav`
struct BarredView: View {
    private let name = UserDefaults.standard.string(forKey: "barred")
    @State private var sheet = true
    private var rows: some View { VStack(spacing: 0) { ForEach(0..<60) { Text("Row \($0)").frame(maxWidth: .infinity, minHeight: 44) } } }
    private var cells: some View { HStack(spacing: 10) { ForEach(0..<14) { Text("Cell \($0)").frame(width: 90, height: 60) } } }
    var body: some View {
        switch name {
        case "nav": NavigationStack { ScrollView { rows }.navigationTitle("Title") }
        case "across": VStack(spacing: 0) { ScrollView(.horizontal) { cells }; Color.green }
        case "around": ScrollView(.horizontal) { cells.frame(maxHeight: .infinity) }.ignoresSafeArea()
        case "middle": ScrollView { rows }.frame(width: 52)
        case "sheet": Color.green.sheet(isPresented: $sheet) { ScrollView { rows }.presentationDetents([.medium]) }
        default: ScrollView { rows }
        }
    }
}
