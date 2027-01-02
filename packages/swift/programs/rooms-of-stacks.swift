// Who a stack gives which room, where nobody says how high it is: all in a row get the height of the highest.
import SwiftUI
import UIKit

private struct Told: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}
extension View {
    fileprivate func tell(_ n: String) -> some View { background(GeometryReader { g in Color.clear.preference(key: Told.self, value: [n: g.frame(in: .named("all"))]) }) }
}
private let long = "Outside of a dog, a book is man's best friend. Inside of a dog it's too dark to read."

/// Each in a line of its own until there is no room, as a browser does
private struct Flow: Layout {
    func lines(_ p: ProposedViewSize, _ all: Subviews) -> [[(Int, CGSize)]] {
        var out: [[(Int, CGSize)]] = [[]], x: CGFloat = 0
        for i in all.indices {
            let s = all[i].sizeThatFits(ProposedViewSize(width: all[i].priority < 0 ? p.width.map { $0 - x } : p.width, height: nil))
            if x > 0, x + s.width > p.width ?? .infinity { out.append([]); x = 0 }
            out[out.count - 1].append((i, s)); x += s.width
        }
        return out
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        lines(proposal, subviews).reduce(.zero) { CGSize(width: max($0.width, $1.reduce(0) { $0 + $1.1.width }), height: $0.height + ($1.map(\.1.height).max() ?? 0)) }
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = b.minY
        for l in lines(proposal, subviews) {
            var x = b.minX
            for (i, s) in l { subviews[i].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s)); x += s.width }
            y += l.map(\.1.height).max() ?? 0
        }
    }
}

@MainActor private func show<V: View>(_ name: String, _ v: V) {
    var told: [String: CGRect] = [:]
    let h = UIHostingController(rootView: v.coordinateSpace(name: "all").onPreferenceChange(Told.self) { new in MainActor.assumeIsolated { told = new } })
    let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
    w.rootViewController = h
    w.isHidden = false
    w.layoutIfNeeded()
    func short(_ n: CGFloat) -> String { String(format: "%.1f", n) }
    print(name, told.sorted { $0.key < $1.key }.map { "\($0.key) \([$0.value.minX, $0.value.minY, $0.value.width, $0.value.height].map(short).joined(separator: " "))" }.joined(separator: ", "))
    w.isHidden = true
}

@MainActor func roomsOfStacks() {
    show("bar", HStack(spacing: 0) { Rectangle().frame(width: 3).tell("bar"); Text(long).tell("text") }.fixedSize(horizontal: false, vertical: true))
    show("equal", HStack(spacing: 0) { Text("short").frame(maxHeight: .infinity).tell("short"); Text(long).frame(maxHeight: .infinity).tell("long") }.fixedSize(horizontal: false, vertical: true))
    show("divided", HStack { Divider().tell("line"); Text(long).tell("text") }.fixedSize(horizontal: false, vertical: true))
    show("under", VStack(spacing: 0) { Text("words").tell("text"); Rectangle().frame(height: 2).tell("line") }.fixedSize())
    show("scrolled", ScrollView { HStack(spacing: 0) { Color.red.frame(width: 3).tell("bar"); Text(long).tell("text") } })
    show("over", ScrollView { ZStack { Color.red.tell("colour"); Text(long).tell("text") } })
    show("label", Label {
        VStack(alignment: .leading, spacing: 0) { Text("Systems"); Label { Text("Developed by a nineteen year old Donald E. Knuth") } icon: { Circle().frame(width: 6, height: 6).tell("inner") } }
    } icon: { Circle().frame(width: 6, height: 6).tell("outer") })
    show("flow", Flow { Color.red.frame(width: 100, height: 40).tell("a"); Spacer().tell("gap"); Color.blue.frame(width: 50, height: 30).tell("b"); Spacer(minLength: 20).layoutPriority(1).tell("gap2"); Color.blue.frame(width: 50, height: 30).tell("c") })
    show("grid", Grid(horizontalSpacing: 1, verticalSpacing: 1) {
        GridRow { Text("Command").tell("a1"); Text("Description").tell("a2") }
        GridRow { Text("git status").tell("b1"); Text("Show file differences that haven't been staged").tell("b2") }
    })
    show("four", Grid(horizontalSpacing: 1, verticalSpacing: 1) {
        GridRow { ForEach(["One", "Two", "Six", "Last"], id: \.self) { Text($0).padding(.horizontal, 12).tell($0) } }
        GridRow { ForEach(["a", "b", "c", "d"], id: \.self) { Text("git status").padding(.horizontal, 12).tell($0) } }
    }.frame(width: 260))
}
await roomsOfStacks()
