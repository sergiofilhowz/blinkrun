// Whether the place in a named space hangs on what else is asked, on the window and on what is around it
import SwiftUI
import UIKit

private struct Lines: PreferenceKey {
    static let defaultValue: [String] = []
    static func reduce(value: inout [String], nextValue: () -> [String]) { value += nextValue() }
}
private struct Rects: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}
private func short(_ r: CGRect) -> String { String(format: "%.3f %.3f %.3f %.3f", r.minX, r.minY, r.width, r.height) }
extension View {
    fileprivate func both(_ n: String) -> some View { background(GeometryReader { g in Color.clear.preference(key: Lines.self, value: [n + " " + short(g.frame(in: .named("top"))) + ", " + short(g.frame(in: .global))]) }) }
    fileprivate func alone(_ n: String) -> some View { background(GeometryReader { g in Color.clear.preference(key: Lines.self, value: [n + " " + short(g.frame(in: .named("top")))]) }) }
    fileprivate func rect(_ n: String) -> some View { background(GeometryReader { g in Color.clear.preference(key: Rects.self, value: [n: g.frame(in: .named("top"))]) }) }
    fileprivate func over(_ n: String) -> some View { overlay(GeometryReader { g in Color.clear.preference(key: Lines.self, value: [n + " " + short(g.frame(in: .named("top")))]) }) }
}
@MainActor func placesByWhoAsks() {
    func show<V: View>(_ name: String, _ high: CGFloat, _ v: V) {
        var told: [[String]] = [], rects: [[String: CGRect]] = []
        let h = UIHostingController(rootView: v.coordinateSpace(name: "top").onPreferenceChange(Lines.self) { new in MainActor.assumeIsolated { told.append(new) } }.onPreferenceChange(Rects.self) { new in MainActor.assumeIsolated { rects.append(new) } })
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: high))
        w.rootViewController = h
        w.isHidden = false
        w.layoutIfNeeded()
        print(name, high, told.filter { !$0.isEmpty }.map { $0.joined(separator: "; ") }, rects.map { $0.sorted { $0.key < $1.key }.map { $0.key + " " + short($0.value) } })
        w.isHidden = true
    }
    let third = 1 / CGFloat(3), long = "Outside of a dog, a book is man's best friend. Inside of a dog it's too dark to read."
    for high in [200, 500] as [CGFloat] {
        show("both", high, HStack(spacing: 0) { Color.red.frame(width: 50, height: 64 + third).both("a"); Color.blue.frame(width: 50, height: 10).both("b") })
        show("alone", high, HStack(spacing: 0) { Color.red.frame(width: 50, height: 64 + third).alone("a"); Color.blue.frame(width: 50, height: 10).alone("b") })
        show("rect", high, HStack(spacing: 0) { Color.red.frame(width: 50, height: 64 + third).rect("a"); Color.blue.frame(width: 50, height: 10).rect("b") })
        show("over", high, HStack(spacing: 0) { Color.red.frame(width: 50, height: 64 + third).over("a"); Color.blue.frame(width: 50, height: 10).over("b") })
        show("fixed", high, HStack(spacing: 0) { Color.red.frame(width: 50, height: 64 + third).rect("a"); Color.blue.frame(width: 50, height: 10).rect("b") }.fixedSize())
        show("text", high, HStack(spacing: 0) { Color.red.frame(width: 3).rect("a"); Text(long).rect("b") }.fixedSize(horizontal: false, vertical: true))
        show("text both", high, HStack(spacing: 0) { Color.red.frame(width: 3).both("a"); Text(long).both("b") }.fixedSize(horizontal: false, vertical: true))
        show("grid", high, Grid { GridRow { Color.red.frame(width: 50, height: 64 + third).rect("a"); Color.blue.frame(width: 50, height: 10).rect("b") } })
        show("one", high, Color.red.frame(width: 50, height: 64 + third).rect("a"))
    }
}
await placesByWhoAsks()
