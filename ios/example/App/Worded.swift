import SwiftUI

/// What the system writes and says by itself, without a word of the app's own.
struct WordedView: View {
    @State private var sought = ""
    @State private var many = 3
    @State private var day = Date(timeIntervalSince1970: 1_700_000_000)
    @State private var names = ["A", "B"]
    var body: some View {
        NavigationStack {
            List {
                Stepper(value: $many) { Text(verbatim: "N") }
                DatePicker(selection: $day, displayedComponents: .date) { Text(verbatim: "D") }
                Slider(value: .constant(0.25)) { Text(verbatim: "S") }
                ProgressView(value: 0.5)
                ForEach(names, id: \.self) { Text(verbatim: $0) }.onDelete { names.remove(atOffsets: $0) }
            }
            .navigationTitle(Text(verbatim: "W"))
            .searchable(text: $sought, placement: .navigationBarDrawer(displayMode: .always))
            .toolbar { EditButton() }
        }
    }
}
