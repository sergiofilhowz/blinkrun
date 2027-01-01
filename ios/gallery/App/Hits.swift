import SwiftUI

/// Who has a finger where something is cut, moved, seen through or larger than its place: each cell says how often its front and its
/// ground were tapped.
struct HitsScreen: View {
    /// The first cells, or the others.
    var more = false
    @State private var front = [Int](repeating: 0, count: 24)
    @State private var ground = [Int](repeating: 0, count: 24)
    private func cell(_ n: Int, _ name: String, @ViewBuilder _ v: () -> some View) -> some View {
        HStack(spacing: 4) {
            Color.yellow.opacity(0.5).frame(width: 100, height: 56)
                .onTapGesture { ground[n] += 1 }
                .overlay { v().onTapGesture { front[n] += 1 } }
            Text("\(name)\n\(front[n]) \(ground[n])").font(.system(size: 11)).frame(width: 76, alignment: .leading)
        }
    }
    private var wide: some View { Rectangle().fill(.blue).frame(width: 80, height: 40) }
    var body: some View {
        LazyVGrid(columns: [GridItem(.fixed(184)), GridItem(.fixed(184))], spacing: 8) {
            if more { others } else { first }
        }
    }
    @ViewBuilder private var others: some View {
            Group {
                cell(0, "styled") { Color.clear.frame(width: 80, height: 40).background(.blue) }
                cell(1, "capsule") { Color.clear.frame(width: 80, height: 40).background(.blue, in: .capsule) }
                cell(2, "over style") { Color.clear.frame(width: 80, height: 40).overlay(.blue) }
                cell(3, "broad line") { Rectangle().stroke(.blue, lineWidth: 12).frame(width: 68, height: 40) }
                cell(4, "thin line") { Rectangle().stroke(.blue, lineWidth: 1).frame(width: 60, height: 40) }
                cell(5, "border") { Color.clear.frame(width: 80, height: 40).border(.blue, width: 12) }
                cell(6, "material") { Color.clear.frame(width: 80, height: 40).background(.regularMaterial) }
                cell(7, "clear style") { Color.clear.frame(width: 80, height: 40).background(.clear) }
            }
            Group {
                cell(8, "no blue") { Color.blue.opacity(0).frame(width: 80, height: 40) }
                cell(9, "half") { LinearGradient(colors: [.blue, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 80, height: 40) }
                cell(10, "deep") { Rectangle().fill(.blue).frame(width: 80, height: 40).rotation3DEffect(.degrees(70), axis: (0, 1, 0)) }
                cell(11, "effect") { Rectangle().fill(.blue).frame(width: 40, height: 20).visualEffect { v, _ in v.scaleEffect(2) } }
                cell(12, "moved") { Rectangle().fill(.blue).frame(width: 40, height: 40).transformEffect(CGAffineTransform(translationX: 24, y: 0)) }
                cell(13, "blurred") { Rectangle().fill(.blue).frame(width: 40, height: 40).blur(radius: 12) }
                cell(14, "shadow") { Rectangle().fill(.blue).frame(width: 40, height: 40).shadow(color: .red, radius: 1, x: 30) }
                cell(15, "drawn") { Canvas { c, _ in c.fill(Path(CGRect(x: 20, y: 0, width: 40, height: 40)), with: .color(.blue)) }.frame(width: 80, height: 40) }
            }
            Group {
                cell(16, "no picture") { Image(systemName: "circle").font(.system(size: 20)).frame(width: 80, height: 40) }
                cell(17, "line") { Divider().frame(width: 80) }
                cell(18, "spacer") { HStack(spacing: 0) { Color.blue.frame(width: 10); Spacer(minLength: 0); Color.blue.frame(width: 10) }.frame(width: 80, height: 40) }
                cell(19, "glass") { Color.clear.frame(width: 80, height: 40).glassEffect(.regular, in: .capsule) }
                cell(20, "hole") { Path { $0.addRect(CGRect(x: 0, y: 0, width: 80, height: 40)); $0.addRect(CGRect(x: 20, y: 10, width: 40, height: 20)) }.fill(.blue, style: FillStyle(eoFill: true)).frame(width: 80, height: 40) }
                cell(21, "off") { Rectangle().fill(.blue).frame(width: 80, height: 40).allowsHitTesting(false) }
                cell(22, "flat") { Rectangle().fill(.blue).frame(width: 80, height: 40).scaleEffect(x: 1, y: 0.2) }
                cell(23, "circle shape") { Circle().fill(.blue).frame(width: 80, height: 40) }
            }
    }
    @ViewBuilder private var first: some View {
            Group {
                cell(0, "clipped") { wide.frame(width: 40, height: 40).clipped() }
                cell(1, "clipShape") { wide.frame(width: 40, height: 40).clipShape(.rect) }
                cell(2, "circle") { wide.clipShape(.circle) }
                cell(3, "corner") { wide.frame(width: 40, height: 40).cornerRadius(4) }
                cell(4, "mask small") { wide.mask { Rectangle().frame(width: 40) } }
                cell(5, "mask wide") { Rectangle().fill(.blue).frame(width: 40, height: 40).mask { Rectangle().frame(width: 90) } }
                cell(6, "faint") { wide.opacity(0.02) }
                cell(7, "gone") { wide.opacity(0) }
            }
            Group {
                cell(8, "clear") { Color.clear.frame(width: 80, height: 40) }
                cell(9, "fill clear") { Rectangle().fill(.clear).frame(width: 80, height: 40) }
                cell(10, "faint ink") { Rectangle().fill(.blue.opacity(0.01)).frame(width: 80, height: 40) }
                cell(11, "stroke") { Rectangle().stroke(.blue, lineWidth: 4).frame(width: 80, height: 40) }
                cell(12, "offset") { Rectangle().fill(.blue).frame(width: 40, height: 40).offset(x: 24) }
                cell(13, "larger") { Rectangle().fill(.blue).frame(width: 40, height: 20).scaleEffect(2) }
                cell(14, "smaller") { wide.scaleEffect(0.5) }
                cell(15, "turned") { Rectangle().fill(.blue).frame(width: 80, height: 10).rotationEffect(.degrees(45)) }
            }
            Group {
                cell(16, "hidden") { wide.hidden() }
                cell(17, "over") { Rectangle().fill(.blue).frame(width: 30, height: 30).overlay { Rectangle().stroke(.red).frame(width: 80, height: 40) } }
                cell(18, "ground") { Rectangle().fill(.blue).frame(width: 30, height: 30).background { Color.green.frame(width: 80, height: 40) } }
                cell(19, "picture") { Image(systemName: "circle").font(.system(size: 40)) }
                cell(20, "words") { Text("i i").font(.system(size: 30)).frame(width: 80) }
                cell(21, "stack") { HStack(spacing: 40) { Color.blue.frame(width: 20, height: 40); Color.blue.frame(width: 20, height: 40) } }
                cell(22, "shaped") { wide.frame(width: 40, height: 40).clipped().contentShape(.rect) }
                cell(23, "gradient") { LinearGradient(colors: [.clear, .clear], startPoint: .top, endPoint: .bottom).frame(width: 80, height: 40) }
            }
    }
}

private struct OwnStyle: ButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(configuration.isPressed ? 0.5 : 1) } }

/// Where a row of a list hears a finger: what was touched stands over the list, in turn.
struct RowHitsScreen: View {
    /// 0: one button in a row, by style. 1: a button and something else. 2: what opens something.
    let kind: Int
    @State private var heard: [String] = []
    @State private var on = false
    @State private var pick = 0
    private func hear(_ s: String) { heard.append(s) }
    var body: some View {
        VStack(spacing: 0) {
            Text(heard.joined(separator: " ")).font(.system(size: 13)).frame(maxWidth: .infinity, minHeight: 40, maxHeight: 40)
            List {
                switch kind {
                case 0: styles
                case 1: mixed
                default: openers
                }
            }
        }
    }
    @ViewBuilder private var styles: some View {
        Button("none") { hear("none") }
        Button("auto") { hear("auto") }.buttonStyle(.automatic)
        Button("plain") { hear("plain") }.buttonStyle(.plain)
        Button("less") { hear("less") }.buttonStyle(.borderless)
        Button("bord") { hear("bord") }.buttonStyle(.bordered)
        Button("own") { hear("own") }.buttonStyle(OwnStyle())
        Button("off") { hear("off") }.disabled(true)
        Button("red", role: .destructive) { hear("red") }
        Button("framed") { hear("framed") }.frame(width: 200, height: 20)
        Button("glass") { hear("glass") }.buttonStyle(.glass)
    }
    @ViewBuilder private var mixed: some View {
        HStack { Button("A") { hear("A") }; Spacer(); Button("B") { hear("B") } }
        HStack { Text("words"); Spacer(); Button("C") { hear("C") } }
        HStack { Button("D") { hear("D") }; Spacer(); Button("E") { hear("E") }.buttonStyle(.borderless) }
        HStack { Button("F") { hear("F") }; Spacer(); Text("G").onTapGesture { hear("G") } }
        HStack { Button("H") { hear("H") }; Spacer(); Button("I") { hear("I") }.disabled(true) }
        HStack { Button("J") { hear("J") }; Spacer(); Toggle("", isOn: $on).labelsHidden() }
        Text("K").onTapGesture { hear("K") }
        HStack { Button("L") { hear("L") }.allowsHitTesting(false); Spacer(); Text("l") }
        Button("M") { hear("M") }.contentShape(.rect)
        Button("N") { hear("N") }.onTapGesture { hear("n") }
    }
    @ViewBuilder private var openers: some View {
        Toggle("switch", isOn: $on).onChange(of: on) { hear(on ? "on" : "off") }
        Link("link", destination: URL(string: "https://example.com")!).environment(\.openURL, OpenURLAction { _ in hear("link"); return .handled })
        Picker("pick", selection: $pick) { Text("one").tag(0); Text("two").tag(1) }.onChange(of: pick) { hear("pick") }
        Menu("menu") { Button("inside") { hear("inside") } }
        Menu("press") { Button("inside") {} } primaryAction: { hear("press") }
        Stepper("step", onIncrement: { hear("more") }, onDecrement: { hear("less") })
        Button("swiped") { hear("swiped") }.swipeActions { Button("Go") { hear("go") } }
    }
}
