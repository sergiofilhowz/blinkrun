// What is asked, in a line
// cases: plain, other
import SwiftUI

struct Question: View {
    var body: some View {
        switch Ask.name {
        case "plain": Text("Hello")
        default: Text("Hello").bold()
        }
    }
}
