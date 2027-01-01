// What is wrong in a declaration that is first read while something else is solved
import SwiftUI

struct Board: View {
    var title: String
    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text("a")
                ForEach([1, 2], id: \.self) { one in Card(title: "a", range: nil).id("\(title)-\(one)") }
            }
            .padding()
        }
        .navigationBarTitle(Text("Board"), displayMode: .inline)
    }
}
struct Card: View {
    let title: String
    let range: Nothing? // refused: cannot find type 'Nothing' in scope
    var body: some View { Text(title) }
}
