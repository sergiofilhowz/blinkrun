// Names that aren't there, all through the body of one view
import SwiftUI
struct Row: Identifiable { let id: Int; var title = ""; var kids: [Row] = [] }
struct V: View {
    let rows: [Row]
    @State private var on = false
    @State private var words = [String]()
    var total: Int { rows.reduce(0) { $0 + $1.id } }
    var body: some View {
        VStack {
            ForEach(rows) { row in Text(row.title + titel) } // refused: cannot find 'titel' in scope
            ForEach(rows) { row in ForEach(row.kids) { Text($0.title).opacity(opac) } } // refused: cannot find 'opac' in scope
            Button("x") { onn = true } // refused: cannot find 'onn' in scope
            Button("w") { rows.forEach { print($0, nothere) } } // refused: cannot find 'nothere' in scope
            Text("a").onTapGesture { words.append(wird) } // refused: cannot find 'wird' in scope
            Text("b").onAppear { words = words.filter { $0 == wanted } } // refused: cannot find 'wanted' in scope
            List(rows) { r in HStack { Text(r.title); Spacer(); Text("\(r.id + countt)") } } // refused: cannot find 'countt' in scope
            if words.contains(where: { $0.count > limitt }) { Text("c") } // refused: cannot find 'limitt' in scope
            Toggle("t", isOn: $onn) // refused: cannot find '$onn' in scope
        }
        .task { await lode() } // refused: cannot find 'lode' in scope
        .onChange(of: on) { old, new in print(old, neww) } // refused: cannot find 'neww' in scope
        .background { Colr.red } // refused: cannot find 'Colr' in scope
        .sheet(isPresented: $on) { Sheett() } // refused: cannot find 'Sheett' in scope
    }
}
struct Fine: View {
    let rows: [Row]
    @State private var on = false
    var body: some View {
        ForEach(rows) { Text($0.title) }.onTapGesture { on.toggle() }
        Button { rows.forEach { print($0.id, on) } } label: { Text("a") }
    }
}
struct V0: View {
    let rows: [Row]
    @State private var on = false
    var body: some View {
        VStack {
            ForEach(rows) { Text($0.titl) } // refused: value of type 'Row' has no member 'titl'
        }
    }
}
struct V1: View {
    let rows: [Row]
    @State private var on = false
    var body: some View {
        VStack {
            Button("y") { on.togle() } // refused: value of type 'Bool' has no member 'togle'
        }
    }
}
struct V2: View {
    let rows: [Row]
    @State private var on = false
    var body: some View {
        VStack {
            Button("z") { self.onx.toggle() } // refused: value of type 'V2' has no member 'onx'
        }
    }
}
