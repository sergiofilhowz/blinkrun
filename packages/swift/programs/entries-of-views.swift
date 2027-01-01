// `@Entry` of what has the focus and of what a container is told
import SwiftUI
extension FocusedValues { @Entry var w: Binding<Int>? }
struct Who {}
extension FocusedValues { @Entry var x: Who?; @Entry var y: [Int]?; @Entry var z: ((Int) -> Int)?; @Entry var q: Int?? }
struct V: View { @FocusedValue(\.w) var w; @FocusedValue(\.y) var y; var body: some View { Text("a").focusedValue(\.y, [1]).focusedSceneValue(\.w, .constant(1)).containerValue(\.n, 2) } }
extension ContainerValues { @Entry var n = 1 }
print(V().y as Any)
