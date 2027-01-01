// A name that isn't there is what is wrong, not the first of the ways to read what is around it.
import SwiftUI

struct Board: View {
    @State private var on = false
    @State private var chosen = Set<Int>()
    var body: some View {
        List([1, 2], id: \.self, selection: $chosen) { Text("\($0)") }.sheet(isPresented: $on) { Nowhere() } // refused: there is no `Nowhere` here
    }
}
