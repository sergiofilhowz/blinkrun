// Where something is said to be whose place falls between two pixels
import SwiftUI
import UIKit

private struct Corners: PreferenceKey {
    static let defaultValue: [String] = []
    static func reduce(value: inout [String], nextValue: () -> [String]) { value += nextValue() }
}
extension View {
    fileprivate func corner(_ n: String) -> some View {
        background(GeometryReader { g in
            let a = g.frame(in: .named("top")), b = g.frame(in: .global)
            Color.clear.preference(key: Corners.self, value: [n + String(format: " %.3f %.3f %.3f %.3f, %.3f %.3f", a.minX, a.minY, a.width, a.height, b.minX, b.minY)])
        })
    }
}
@MainActor func placesInPixels() {
    func show<V: View>(_ name: String, _ v: V) {
        var told: [String] = []
        let h = UIHostingController(rootView: v.coordinateSpace(name: "top").onPreferenceChange(Corners.self) { new in MainActor.assumeIsolated { told = new } })
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
        w.rootViewController = h
        w.isHidden = false
        w.layoutIfNeeded()
        print(name, told.joined(separator: "; "))
        w.isHidden = true
    }
    let third = 1 / CGFloat(3)
    for (n, wide) in [100, 100 + third, 100 + 2 * third, 100.5, 100.2, 300 + third, 301].enumerated() {
        show("middle \(n)", Color.red.frame(width: wide, height: 20 + third).corner("a"))
        show("offset \(n)", Color.red.frame(width: wide, height: 20).corner("a").offset(x: 0.1, y: 0.4))
    }
    show("top", Color.red.frame(width: 50, height: 20 + third).corner("a").frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading))
    show("in a stack", VStack(spacing: 0.3) { Color.red.frame(width: 50, height: 10.1).corner("a"); Color.red.frame(width: 51, height: 10.1).corner("b"); Color.red.frame(width: 50.2, height: 10.1).corner("c") }.frame(width: 100, height: 100, alignment: .top))
}
await placesInPixels()
