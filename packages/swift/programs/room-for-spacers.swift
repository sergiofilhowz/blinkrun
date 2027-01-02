// How a spacer comes after the others for room, and when it doesn't
import SwiftUI
import UIKit

private struct Ranks: Layout {
    let name: String
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { CGSize(width: 10, height: 10) }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Bool) {
        if !cache { print(name, subviews.map(\.priority)) }
        cache = true
    }
    func makeCache(subviews: Subviews) -> Bool { false }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Bool) -> CGSize { CGSize(width: 10, height: 10) }
}
private struct Widths: View {
    let name: String, shown: AnyView
    init<V: View>(_ n: String, _ v: V) { (name, shown) = (n, AnyView(v)) }
    var body: some View { shown.background(GeometryReader { g in let _ = print(name, String(format: "%.1f %.1f", g.size.width, g.size.height)); Color.clear }) }
}
@MainActor func roomForSpacers() {
    func show<V: View>(_ v: V) {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
        w.rootViewController = UIHostingController(rootView: v)
        w.isHidden = false
        w.layoutIfNeeded()
        w.isHidden = true
    }
    show(Ranks(name: "ranks") { Spacer(); Spacer().layoutPriority(0); Spacer().layoutPriority(1); Spacer().frame(width: 10); Spacer().frame(maxWidth: 10); Spacer().padding(); Spacer().opacity(0.5); Color.red; HStack { Spacer() }; Spacer().layoutPriority(-1) })
    let long = "Outside of a dog, a book is man's best friend."
    show(HStack(spacing: 0) { Widths("after it", Text(long)); Spacer() })
    show(HStack(spacing: 0) { Widths("beside it", Text(long)); Spacer().layoutPriority(0) })
    show(HStack(spacing: 0) { Widths("before it", Text(long)); Spacer().layoutPriority(1) })
    show(Widths("over it", ZStack { Text("one"); Spacer() }))
    show(Widths("over it, asked", ZStack { Text("one"); Spacer() }.fixedSize()))
    show(Widths("over a colour", ZStack { Text("one"); Color.red }.fixedSize()))
    show(Widths("with a lower one", ZStack { Text("one"); Color.red.layoutPriority(-1) }))
}
await roomForSpacers()
