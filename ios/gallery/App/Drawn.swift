import SwiftUI

// Words, shapes, colours: what a screen is made of before there are controls.

struct TextScreen: View {
    private static let styles: [(String, Font)] = [("Large Title", .largeTitle), ("Title", .title), ("Title 2", .title2), ("Title 3", .title3), ("Headline", .headline), ("Subheadline", .subheadline), ("Body", .body), ("Callout", .callout), ("Footnote", .footnote), ("Caption", .caption), ("Caption 2", .caption2)]
    private static let weights: [(String, Font.Weight)] = [("Ultra light", .ultraLight), ("Thin", .thin), ("Light", .light), ("Regular", .regular), ("Medium", .medium), ("Semibold", .semibold), ("Bold", .bold), ("Heavy", .heavy), ("Black", .black)]
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Self.styles, id: \.0) { Text("\($0.0) 0123").font($0.1) }
            Divider()
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) { ForEach(Self.weights, id: \.0) { Text($0.0).fontWeight($0.1) } }
                Spacer()
                VStack(alignment: .leading, spacing: 2) {
                    Text("Monospaced 08").monospaced()
                    Text("Rounded 08").fontDesign(.rounded)
                    Text("Italic letters").italic()
                    Text("Underlined").underline()
                    Text("Struck out").strikethrough(color: .red)
                    Text("wide").kerning(4)
                    Text("Tint").foregroundStyle(.tint)
                    Text("Secondary").foregroundStyle(.secondary)
                    Text("Tertiary").foregroundStyle(.tertiary)
                }
            }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

struct WordsScreen: View {
    private let long = "The quick brown fox jumps over the lazy dog, and then it goes home to sleep until the next day comes around."
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(long)
            Text(long).multilineTextAlignment(.center).font(.callout)
            Text(long).multilineTextAlignment(.trailing).font(.footnote).foregroundStyle(.secondary)
            Text(long).lineLimit(2)
            Text(long).lineLimit(1).truncationMode(.middle)
            Text(long).lineLimit(1).truncationMode(.head).font(.subheadline)
            Text(long).lineSpacing(8).font(.caption)
            Text("Small enough to fit on one line of this screen").font(.title2).lineLimit(1).minimumScaleFactor(0.5)
            Text("Some \(Text("bold").bold()), some \(Text("red").foregroundStyle(.red)) and some \(Text("small").font(.caption)) words")
            (Text("Up").baselineOffset(6).font(.caption) + Text(" and beside").font(.title3)).padding(6).background(Color.yellow.opacity(0.4))
            Text("Uppercased by its case").textCase(.uppercase).font(.caption).foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

private struct Star: Shape {
    let points: Int
    func path(in r: CGRect) -> Path {
        Path { p in
            for i in 0..<points * 2 {
                let a = Double(i) * .pi / Double(points) - .pi / 2, k = i % 2 == 0 ? 0.5 : 0.22, at = CGPoint(x: r.midX + cos(a) * r.width * k, y: r.midY + sin(a) * r.height * k)
                if i == 0 { p.move(to: at) } else { p.addLine(to: at) }
            }
            p.closeSubpath()
        }
    }
}
struct ShapesScreen: View {
    private func row(@ViewBuilder _ v: () -> some View) -> some View { HStack(spacing: 16) { v() }.frame(height: 76) }
    var body: some View {
        VStack(spacing: 16) {
            row { Rectangle().fill(.blue); RoundedRectangle(cornerRadius: 20).fill(.green); RoundedRectangle(cornerRadius: 20, style: .circular).fill(.orange); Circle().fill(.red) }
            row { Capsule().fill(.purple).frame(height: 40); Ellipse().fill(.teal); UnevenRoundedRectangle(topLeadingRadius: 30, bottomTrailingRadius: 30).fill(.pink) }
            row { Rectangle().stroke(.blue, lineWidth: 3); RoundedRectangle(cornerRadius: 20).strokeBorder(.green, lineWidth: 6); Circle().stroke(.red, style: StrokeStyle(lineWidth: 5, dash: [10, 6])); Capsule().strokeBorder(.gray, lineWidth: 1) }
            row { Star(points: 5).fill(.yellow); Star(points: 7).stroke(.brown, style: StrokeStyle(lineWidth: 4, lineJoin: .round)); Circle().trim(from: 0.1, to: 0.8).stroke(.indigo, style: StrokeStyle(lineWidth: 8, lineCap: .round)); Star(points: 6).fill(.mint, style: FillStyle(eoFill: true)).overlay { Star(points: 6).stroke(lineWidth: 1) } }
            row { Rectangle().fill(.red).rotationEffect(.degrees(12)).padding(12); Circle().inset(by: 10).fill(.cyan); Rectangle().fill(.quaternary); Rectangle().fill(.tint) }
            Color.gray.frame(height: 1)
            Color.black.frame(width: 100.5, height: 10.5)
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

struct ColoursScreen: View {
    private static let all: [(String, UIColor)] = [
        ("red", .systemRed), ("orange", .systemOrange), ("yellow", .systemYellow), ("green", .systemGreen), ("mint", .systemMint), ("teal", .systemTeal), ("cyan", .systemCyan), ("blue", .systemBlue), ("indigo", .systemIndigo), ("purple", .systemPurple), ("pink", .systemPink), ("brown", .systemBrown),
        ("gray", .systemGray), ("gray2", .systemGray2), ("gray3", .systemGray3), ("gray4", .systemGray4), ("gray5", .systemGray5), ("gray6", .systemGray6), ("label", .label), ("label2", .secondaryLabel), ("label3", .tertiaryLabel), ("label4", .quaternaryLabel), ("separator", .separator), ("opaque", .opaqueSeparator),
        ("fill", .systemFill), ("fill2", .secondarySystemFill), ("fill3", .tertiarySystemFill), ("fill4", .quaternarySystemFill), ("back2", .secondarySystemBackground), ("back3", .tertiarySystemBackground), ("group", .systemGroupedBackground), ("group2", .secondarySystemGroupedBackground), ("group3", .tertiarySystemGroupedBackground), ("link", .link), ("tint", .tintColor), ("placeholder", .placeholderText),
    ]
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 84))], spacing: 8) {
            ForEach(Self.all, id: \.0) { name, c in VStack(spacing: 2) { Color(uiColor: c).frame(height: 44); Text(name).font(.caption2) } }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

struct GradientsScreen: View {
    private let two = [Color.red, Color.blue], many: [Gradient.Stop] = [.init(color: .yellow, location: 0), .init(color: .green, location: 0.3), .init(color: .black, location: 0.35), .init(color: .white, location: 1)]
    private func row(@ViewBuilder _ v: () -> some View) -> some View { HStack(spacing: 12) { v() }.frame(height: 100) }
    var body: some View {
        VStack(spacing: 12) {
            row { LinearGradient(colors: two, startPoint: .top, endPoint: .bottom); LinearGradient(colors: two, startPoint: .topLeading, endPoint: .bottomTrailing); LinearGradient(stops: many, startPoint: .leading, endPoint: .trailing) }
            row { RadialGradient(colors: two, center: .center, startRadius: 0, endRadius: 50); RadialGradient(colors: two, center: .topLeading, startRadius: 20, endRadius: 120); RadialGradient(stops: many, center: .center, startRadius: 0, endRadius: 60) }
            row { AngularGradient(colors: two + [.red], center: .center); AngularGradient(colors: two, center: .center, startAngle: .degrees(0), endAngle: .degrees(180)); AngularGradient(colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red], center: .center, angle: .degrees(90)).clipShape(Circle()) }
            row { Rectangle().fill(Color.blue.gradient); Rectangle().fill(Color.red.gradient); Rectangle().fill(Color.green.gradient); Rectangle().fill(Color.gray.gradient) }
            row { LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom); LinearGradient(colors: [.white, .black], startPoint: .leading, endPoint: .trailing); LinearGradient(colors: [.red, .green], startPoint: .init(x: 0.3, y: 0), endPoint: .init(x: 0.7, y: 0)) }
            Text("Filled with colours").font(.largeTitle.bold()).foregroundStyle(LinearGradient(colors: [.pink, .indigo], startPoint: .leading, endPoint: .trailing))
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

struct EffectsScreen: View {
    private var tile: some View { RoundedRectangle(cornerRadius: 12).fill(.orange).frame(width: 64, height: 64) }
    private var stripes: some View { HStack(spacing: 0) { Color.red; Color.green; Color.blue; Color.white; Color.black }.frame(width: 80, height: 50) }
    private func row(@ViewBuilder _ v: () -> some View) -> some View { HStack(spacing: 16) { v() }.frame(height: 80) }
    var body: some View {
        VStack(spacing: 10) {
            row { tile.shadow(radius: 4); tile.shadow(radius: 12); tile.shadow(color: .blue, radius: 0, x: 6, y: 6); tile.shadow(color: .black.opacity(0.5), radius: 8, y: 8) }
            row { tile.blur(radius: 2); tile.blur(radius: 8); tile.opacity(0.4); Text("Glow").font(.title).shadow(color: .red, radius: 3) }
            row { stripes.brightness(0.3); stripes.contrast(0.5); stripes.saturation(0.3); stripes.grayscale(1) }
            row { stripes.colorInvert(); stripes.hueRotation(.degrees(90)); stripes.colorMultiply(.yellow); stripes }
            row { ForEach([BlendMode.multiply, .screen, .overlay, .difference], id: \.self) { m in ZStack { stripes; Color.orange.frame(width: 40, height: 60).blendMode(m) } } }
            row { stripes.mask { Circle() }; stripes.clipShape(Capsule()); stripes.cornerRadius(10); stripes.border(.purple, width: 4) }
            row { ZStack { tile; tile.offset(x: 14, y: 14) }.compositingGroup().opacity(0.5); ZStack { tile; tile.offset(x: 14, y: 14) }.opacity(0.5); Text("Cut out").padding().background(.yellow, in: Capsule()) }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

struct TurnsScreen: View {
    private func tile(_ s: String) -> some View { Text(s).font(.headline).foregroundStyle(.white).frame(width: 80, height: 60).background(.indigo) }
    private func row(@ViewBuilder _ v: () -> some View) -> some View { HStack(spacing: 24) { v() }.frame(height: 100) }
    var body: some View {
        VStack(spacing: 12) {
            row { tile("One").rotationEffect(.degrees(20)); tile("Two").rotationEffect(.degrees(-45), anchor: .topLeading); tile("Three").scaleEffect(1.3) }
            row { tile("Four").scaleEffect(x: 0.5, y: 1.2, anchor: .leading); tile("Five").rotation3DEffect(.degrees(50), axis: (x: 0, y: 1, z: 0)); tile("Six").rotation3DEffect(.degrees(50), axis: (x: 1, y: 0, z: 0)) }
            row { tile("Seven").rotation3DEffect(.degrees(40), axis: (x: 1, y: 1, z: 0), perspective: 0.3); tile("Eight").rotation3DEffect(.degrees(60), axis: (x: 0, y: 1, z: 0), anchor: .leading); tile("Nine").transformEffect(CGAffineTransform(a: 1, b: 0.2, c: 0.3, d: 1, tx: 0, ty: 0)) }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

struct CanvasScreen: View {
    var body: some View {
        VStack(spacing: 16) {
            Canvas { c, size in
                c.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.gray.opacity(0.2)))
                for i in 0..<12 { c.stroke(Path { p in p.move(to: CGPoint(x: CGFloat(i) * 32, y: 0)); p.addLine(to: CGPoint(x: size.width - CGFloat(i) * 32, y: size.height)) }, with: .color(Color(hue: Double(i) / 12, saturation: 1, brightness: 0.9)), lineWidth: 2) }
                c.draw(Text("Middle").font(.title.bold()), at: CGPoint(x: size.width / 2, y: size.height / 2))
                c.draw(Text("A corner").font(.caption), at: CGPoint(x: 8, y: 8), anchor: .topLeading)
            }.frame(height: 200)
            Canvas { c, size in
                var faint = c
                faint.opacity = 0.5
                faint.addFilter(.shadow(radius: 5))
                faint.fill(Path(ellipseIn: CGRect(x: 20, y: 20, width: 100, height: 100)), with: .color(.red))
                c.blendMode = .multiply
                c.fill(Path(ellipseIn: CGRect(x: 60, y: 40, width: 100, height: 100)), with: .linearGradient(Gradient(colors: [.yellow, .blue]), startPoint: CGPoint(x: 60, y: 40), endPoint: CGPoint(x: 160, y: 140)))
                c.blendMode = .normal
                c.translateBy(x: 220, y: 80)
                c.rotate(by: .degrees(30))
                c.clip(to: Path(roundedRect: CGRect(x: -40, y: -40, width: 80, height: 80), cornerRadius: 16))
                c.fill(Path(CGRect(x: -60, y: -60, width: 120, height: 60)), with: .color(.green))
                c.drawLayer { l in l.fill(Path(CGRect(x: -60, y: 0, width: 120, height: 60)), with: .color(.orange)); l.stroke(Path(CGRect(x: -30, y: 10, width: 60, height: 20)), with: .color(.black)) }
            }.frame(height: 180)
            Canvas { c, size in
                c.withCGContext { g in
                    g.setFillColor(UIColor.systemTeal.cgColor)
                    g.fill(CGRect(x: 10, y: 10, width: 80, height: 60))
                    g.setStrokeColor(UIColor.systemPink.cgColor)
                    g.setLineWidth(4)
                    g.addArc(center: CGPoint(x: 160, y: 50), radius: 30, startAngle: 0, endAngle: 4, clockwise: false)
                    g.strokePath()
                }
            }.frame(height: 100)
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
