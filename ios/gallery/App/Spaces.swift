#if !BLINKRUN_IOS
import SwiftUI
import UIKit

/// How far apart two views want to be, as a layout of one's own is told: each kind above, below and beside each other one.
struct SpacesScreen: View {
    private struct Asks: Layout {
        let names: [String]
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            var out: [String: [String: [Double]]] = [:]
            for (i, a) in subviews.enumerated() where i < names.count { for (k, b) in subviews.enumerated() where k < names.count { out[names[i], default: [:]][names[k]] = [a.spacing.distance(to: b.spacing, along: .vertical), a.spacing.distance(to: b.spacing, along: .horizontal)] } }
            for (i, a) in subviews.enumerated() where i < names.count { let s = a.sizeThatFits(.unspecified), d = a.dimensions(in: .unspecified); out[names[i], default: [:]]["size"] = [s.width, s.height, d[.firstTextBaseline], d[.lastTextBaseline], d[VerticalAlignment.center]] }
            if let folder = ProcessInfo.processInfo.environment["MEASURE"] { try? JSONSerialization.data(withJSONObject: out, options: [.sortedKeys]).write(to: URL(fileURLWithPath: folder + "/spaces.json")) }
            return CGSize(width: 100, height: 100)
        }
        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { for one in subviews { one.place(at: bounds.origin, proposal: .unspecified) } }
    }
    private static let styles: [(String, Font)] = [("largeTitle", .largeTitle), ("title", .title), ("title2", .title2), ("title3", .title3), ("headline", .headline), ("body", .body), ("callout", .callout), ("subheadline", .subheadline), ("footnote", .footnote), ("caption", .caption), ("caption2", .caption2), ("body bold", .body.bold()), ("tight", .body.leading(.tight)), ("loose", .body.leading(.loose))]
    private static let sizes: [CGFloat] = [8, 10, 12, 13, 14, 15, 17, 20, 24, 28, 34, 40, 60, 100]
    private static var all: [(String, AnyView)] {
        styles.map { ($0.0, AnyView(Text("Hop").font($0.1))) } + sizes.map { ("size \(Int($0))", AnyView(Text("Hop").font(.system(size: $0)))) } + sizes.map { ("mono \(Int($0))", AnyView(Text("Hop").font(.system(size: $0, design: .monospaced)))) } + [
            ("two lines", AnyView(Text("Hop\nhop"))), ("spaced", AnyView(Text("Hop\nhop").lineSpacing(5))), ("colour", AnyView(Color.red.frame(width: 20, height: 20))), ("symbol", AnyView(Image(systemName: "star"))), ("symbol title", AnyView(Image(systemName: "star").font(.title))),
            ("label", AnyView(Label("Hop", systemImage: "star"))), ("button", AnyView(Button("Hop") {})), ("bordered", AnyView(Button("Hop") {}.buttonStyle(.bordered))), ("toggle", AnyView(Toggle("Hop", isOn: .constant(true)))), ("field", AnyView(TextField("Hop", text: .constant("")))), ("rounded field", AnyView(TextField("Hop", text: .constant("")).textFieldStyle(.roundedBorder))),
            ("slider", AnyView(Slider(value: .constant(0.5)))), ("stepper", AnyView(Stepper("Hop", value: .constant(1)))), ("progress", AnyView(ProgressView(value: 0.5))), ("named progress", AnyView(ProgressView("Hop", value: 0.5))), ("spinner", AnyView(ProgressView())), ("named spinner", AnyView(ProgressView("Hop"))), ("divider", AnyView(Divider())), ("spacer", AnyView(Spacer())),
            ("padded", AnyView(Text("Hop").padding(4))), ("padded across", AnyView(Text("Hop").padding(.horizontal, 4))), ("framed", AnyView(Text("Hop").frame(width: 60))), ("framed high", AnyView(Text("Hop").frame(height: 60))), ("on a colour", AnyView(Text("Hop").background(.red))), ("in a column", AnyView(VStack { Text("Hop"); Text("Hop").font(.caption) })), ("in a row", AnyView(HStack { Text("Hop"); Text("Hop").font(.caption) })),
            ("over", AnyView(ZStack { Text("Hop"); Color.red.frame(width: 5, height: 5) })), ("shape", AnyView(Circle().frame(width: 20, height: 20))), ("clipped", AnyView(Text("Hop").clipShape(Circle()))), ("column of colour", AnyView(VStack { Text("Hop"); Color.red.frame(width: 5, height: 5) })), ("group box", AnyView(GroupBox("Hop") { Text("Hop") })), ("menu", AnyView(Menu("Hop") {})), ("empty", AnyView(VStack {})), ("offset", AnyView(Text("Hop").offset(x: 3))), ("view of UIKit", AnyView(Hosted { UIView() }.frame(width: 20, height: 20))), ("label of UIKit", AnyView(Hosted { let l = UILabel(); l.text = "Hop"; return l }.fixedSize())),
            ("segments", AnyView(Picker("Hop", selection: .constant(0)) { Text("A").tag(0); Text("B").tag(1) }.pickerStyle(.segmented))), ("editor", AnyView(TextEditor(text: .constant("Hop")).frame(height: 50))), ("grid", AnyView(Grid { GridRow { Text("Hop"); Text("Hop") } })), ("lazy", AnyView(LazyVStack { Text("Hop") })), ("scroll", AnyView(ScrollView { Text("Hop") }.frame(height: 40))),
        ]
    }
    var body: some View { let all = Self.all; Asks(names: all.map(\.0)) { ForEach(0..<all.count, id: \.self) { all[$0].1 } } }
}
#endif
