// Where what is in something is said to be when that begins between two pixels
import SwiftUI
import UIKit

private struct Edges: PreferenceKey {
    static let defaultValue: [String] = []
    static func reduce(value: inout [String], nextValue: () -> [String]) { value += nextValue() }
}
extension View {
    fileprivate func edge(_ n: String) -> some View {
        background(GeometryReader { g in
            let a = g.frame(in: .named("top")), b = g.frame(in: .global)
            Color.clear.preference(key: Edges.self, value: [n + String(format: " %.3f %.3f %.3f %.3f, %.3f %.3f", a.minX, a.minY, a.width, a.height, b.minX, b.minY)])
        })
    }
}
@MainActor func placesInStacks() {
    func show<V: View>(_ name: String, _ v: V) {
        var told: [String] = []
        let h = UIHostingController(rootView: v.coordinateSpace(name: "top").onPreferenceChange(Edges.self) { new in MainActor.assumeIsolated { told = new } })
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
        w.rootViewController = h
        w.isHidden = false
        w.layoutIfNeeded()
        print(name, told.joined(separator: "; "))
        w.isHidden = true
    }
    let third = 1 / CGFloat(3)
    func one(_ n: String, _ w: CGFloat = 50, _ h: CGFloat = 10) -> some View { Color.red.frame(width: w, height: h).edge(n) }
    show("row", HStack(spacing: 0) { one("a", 50, 20 + third); one("b", 50 + third) }.edge("s"))
    show("column", VStack(spacing: 0) { one("a", 50, 20 + third); one("b", 50 + third) }.edge("s"))
    show("pile", ZStack { one("a", 50, 20 + third); one("b", 50 + third) }.edge("s"))
    show("one in a row", HStack { one("a", 50 + third, 20 + third) }.edge("s"))
    show("row in a row", HStack(spacing: 0) { HStack(spacing: 0) { one("a", 20.1); one("b", 20.1) }.edge("s"); one("c", 50.2) })
    show("padded", one("a", 50 + third, 20 + third).padding(1.1).edge("s"))
    show("in a room", one("a", 50, 20).frame(width: 60 + third, height: 30 + third).edge("s"))
    show("grid", Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { one("a", 50, 20 + third); one("b", 50 + third) } }.edge("s"))
    show("words", HStack(spacing: 0) { Text("words").edge("a"); Text("more").edge("b") }.edge("s"))
    show("word", Text("words").edge("a"))
}
await placesInStacks()
