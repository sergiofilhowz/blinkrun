// Who of the columns of a grid gets what the others leave
// All as the phone answered, but for one sign: `turned` begins with `a -0.0` there, and with `a 0.0` here.
import SwiftUI
import UIKit

private struct Spots: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}
extension View {
    fileprivate func spot(_ n: String) -> some View { background(GeometryReader { g in Color.clear.preference(key: Spots.self, value: [n: g.frame(in: .named("top"))]) }) }
}
@MainActor private func lay<V: View>(_ name: String, _ width: CGFloat, _ v: V) {
    var told: [String: CGRect] = [:]
    let h = UIHostingController(rootView: v.frame(width: width, alignment: .leading).frame(height: 400, alignment: .top).coordinateSpace(name: "top").onPreferenceChange(Spots.self) { new in MainActor.assumeIsolated { told = new } })
    let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 600))
    w.rootViewController = h
    w.isHidden = false
    w.layoutIfNeeded()
    print(name, told.sorted { $0.key < $1.key }.map { "\($0.key) \(String(format: "%.1f %.1f %.1f", $0.value.minX, $0.value.width, $0.value.height))" }.joined(separator: ", "))
    w.isHidden = true
}
@MainActor func roomsOfGrids() {
    let one = "git status", two = "List all new or modified files", three = "Show file differences that haven't been staged"
    for width in [200, 260, 330] as [CGFloat] {
        lay("three \(width)", width, Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { Text(one).spot("a"); Text(two).spot("b"); Text(three).spot("c") } })
        lay("turned \(width)", width, Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { Text(three).spot("a"); Text(two).spot("b"); Text(one).spot("c") } })
        lay("long \(width)", width, Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { Text(two).spot("a"); Text(three).spot("b"); Text(three).spot("c") } })
        lay("colour \(width)", width, Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { Text(three).spot("a"); Color.red.frame(height: 10).spot("b") } })
        lay("colours \(width)", width, Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { Color.red.frame(height: 10).spot("a"); Text(three).spot("b"); Color.red.frame(height: 10).spot("c") } })
        lay("fixed \(width)", width, Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { Text(two).spot("a"); Color.red.frame(width: 120, height: 10).spot("b"); Text(three).spot("c") } })
        lay("least \(width)", width, Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { Text(two).spot("a"); Color.red.frame(minWidth: 90, maxWidth: 110).frame(height: 10).spot("b"); Text(three).spot("c") } })
        lay("rows \(width)", width, Grid(horizontalSpacing: 0, verticalSpacing: 0) { GridRow { Text(one).spot("a"); Text(three).spot("b") }; GridRow { Text(three).spot("c"); Text(two).spot("d") } })
        lay("row \(width)", width, HStack(spacing: 0) { Text(one).spot("a"); Text(two).spot("b"); Text(three).spot("c") })
    }
}
await roomsOfGrids()
