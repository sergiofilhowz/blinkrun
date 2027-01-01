// Nothing of this is refused: extensions of a type for one argument that has parameters itself
import SwiftUI
struct Tog<Label: View>: View { let label: () -> Label; init(_ k: Int, @ViewBuilder label: @escaping () -> Label) { self.label = label }
    var body: some View { label() } }
extension Tog<Label<Text, Image>> { init(_ t: some StringProtocol, icon: String, k: Int) { self.init(k) { Label(t, systemImage: icon) } } }
extension Tog where Label == SwiftUI.Label<Text, Image> { init(_ t: some StringProtocol, other: String, k: Int) { self.init(k) { Label(t, systemImage: other) } } }
