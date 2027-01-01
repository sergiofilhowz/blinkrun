import SwiftUI
import UIKit

/// How high lines are when a text says so itself.
struct HeightsScreen: View {
    private func one(_ h: AttributedString.LineHeight?, _ f: Font = .body, _ words: String = "Egg\nhalf") -> some View { Text(words).font(f).lineHeight(h).background(.yellow.opacity(0.4)) }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) { one(nil); one(.normal); one(.variable); one(.tight); one(.loose); one(.exact(points: 17)); one(.exact(points: 30)); one(.exact(points: 10)) }
            HStack(alignment: .top, spacing: 8) { one(.multiple(factor: 1)); one(.multiple(factor: 1.5)); one(.multiple(factor: 2)); one(.multiple(factor: 0.7)); one(.leading(increase: 0)); one(.leading(increase: 8)) }
            HStack(alignment: .top, spacing: 8) { one(nil, .system(size: 40)); one(.multiple(factor: 1.06), .system(size: 40)); one(.exact(points: 42.4), .system(size: 40)) }
            HStack(alignment: .top, spacing: 8) { one(nil, .body, "Egg"); one(.tight, .body, "Egg"); one(.loose, .body, "Egg"); one(.exact(points: 30), .body, "Egg"); one(.exact(points: 10), .body, "Egg"); one(.multiple(factor: 2), .body, "Egg"); one(.leading(increase: 8), .body, "Egg") }
            HStack(alignment: .top, spacing: 8) { one(nil).lineSpacing(6); one(.exact(points: 30)).lineSpacing(6); one(.multiple(factor: 1.5)).lineSpacing(6); one(.exact(points: 30), .body, "Egg\nhalf\ntop").lineLimit(2) }
            HStack(alignment: .firstTextBaseline, spacing: 8) { one(nil); one(.exact(points: 30)); one(.exact(points: 12)); one(.multiple(factor: 1.5)); one(.loose, .caption) }
            (Text("Small ").font(.caption) + Text("and large").font(.title) + Text(" on lines that are as high as each other, however large what is on them is")).lineHeight(.exact(points: 24)).background(.yellow.opacity(0.4))
            HStack(alignment: .top, spacing: 8) {
                Text("A line that is squeezed a little").lineLimit(1).allowsTightening(true).frame(width: 218, alignment: .leading).border(.red)
                Text("Secret").privacySensitive().redacted(reason: .privacy)
                Text("Known").redacted(reason: .privacy)
            }
        }
    }
}

private struct Mark: TextAttribute {}
/// Draws what it is given, and the rooms of it.
private struct Rooms: TextRenderer {
    var waves = true
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        for line in layout {
            ctx.stroke(Path(line.typographicBounds.rect), with: .color(.red), lineWidth: 1 / 3)
            for run in line {
                if run[Mark.self] != nil { ctx.fill(Path(roundedRect: run.typographicBounds.rect, cornerRadius: 4), with: .color(.yellow)) }
                guard waves else { ctx.draw(run); continue }
                for (i, one) in run.enumerated() {
                    var c = ctx
                    c.translateBy(x: 0, y: i % 2 == 0 ? 0 : 3)
                    if i % 3 == 2 { c.opacity = 0.4 }
                    c.draw(one)
                }
            }
        }
    }
}
private struct LeaningLines: TextRenderer {
    var displayPadding: EdgeInsets { EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 12) }
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        for line in layout {
            var c = ctx
            let y = line.origin.y
            c.concatenate(CGAffineTransform(a: 1, b: 0, c: -0.25, d: 1, tx: 0.25 * y, ty: 0))
            c.draw(line)
        }
    }
}
/// Words that the app draws by itself once they are laid out, and what it is told about their lines.
struct RendererScreen: View {
    private func say(_ l: Text.Layout) -> String {
        func n(_ v: CGFloat) -> String { String(format: "%.2f", Double(v)) }
        return l.enumerated().map { i, line in
            let b = line.typographicBounds
            return "\(i): \(n(line.origin.x)) \(n(line.origin.y)) | \(n(b.origin.x)) \(n(b.origin.y)) \(n(b.width)) \(n(b.ascent)) \(n(b.descent)) \(n(b.leading)) | " + line.map { r in "\(r.count) at \(n(r.typographicBounds.origin.x)) wide \(n(r.typographicBounds.width)) \(n(r.typographicBounds.ascent))" }.joined(separator: ", ")
        }.joined(separator: "\n")
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            (Text("Some words, ") + Text("marked").customAttribute(Mark()) + Text(" and ") + Text("bold").bold() + Text(", on as many lines as they need")).textRenderer(Rooms())
            Text("Whole runs at once").font(.title).textRenderer(Rooms(waves: false))
            Text("Every line leans by itself, and goes on to the next one when it is full").textRenderer(LeaningLines()).foregroundStyle(.blue)
            (Text("Measured ") + Text("line").bold() + Text("\nby line")).lineSpacing(4)
                .overlayPreferenceValue(Text.LayoutKey.self) { all in
                    GeometryReader { g in
                        ForEach(Array(all.enumerated()), id: \.offset) { _, one in
                            let at = g[one.origin]
                            ForEach(Array(one.layout.enumerated()), id: \.offset) { _, line in Rectangle().stroke(.green, lineWidth: 1).frame(width: line.typographicBounds.rect.width, height: line.typographicBounds.rect.height).offset(x: at.x + line.typographicBounds.rect.minX, y: at.y + line.typographicBounds.rect.minY) }
                        }
                    }
                }
            Text("Centred words\non two").multilineTextAlignment(.center).frame(width: 300).background(.quinary)
                .overlayPreferenceValue(Text.LayoutKey.self) { all in Text(all.map { say($0.layout) }.joined(separator: "\n")).font(.system(size: 9)).fixedSize().offset(y: 50) }
        }
        .padding(.horizontal, 16)
    }
}
/// A text that goes round what stands in its way.
struct AroundScreen: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let v = UIView(), words = "The quick brown fox jumps over the lazy dog, and then it goes home to sleep until the next day comes around. "
        let round = UITextView(frame: CGRect(x: 16, y: 10, width: 370, height: 200)), square = UITextView(frame: CGRect(x: 16, y: 230, width: 370, height: 200)), middle = UITextView(frame: CGRect(x: 16, y: 450, width: 370, height: 200))
        let older = UITextView(usingTextLayoutManager: false)
        older.frame = CGRect(x: 16, y: 670, width: 370, height: 100)
        for t in [round, square, middle, older] { (t.text, t.font, t.backgroundColor, t.isScrollEnabled) = (words + words, .systemFont(ofSize: 17), .secondarySystemBackground, false); v.addSubview(t) }
        round.textContainer.exclusionPaths = [UIBezierPath(ovalIn: CGRect(x: 240, y: 20, width: 120, height: 120))]
        square.textContainer.exclusionPaths = [UIBezierPath(rect: CGRect(x: 0, y: 0, width: 80, height: 50)), UIBezierPath(rect: CGRect(x: 200, y: 90, width: 200, height: 30))]
        middle.textContainer.exclusionPaths = [UIBezierPath(rect: CGRect(x: 140, y: 30, width: 90, height: 70))]
        return v
    }
    func updateUIView(_ v: UIView, context: Context) {}
}
/// Letters that come nearer to each other before the last ones are left out.
struct TightScreen: View {
    private func one(_ t: String, _ size: CGFloat, _ whole: CGFloat, _ less: CGFloat, _ on: Bool = true) -> some View {
        Text(t).font(.system(size: size)).lineLimit(1).allowsTightening(on).frame(width: whole - less, alignment: .leading).border(.red, width: 1 / 3)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            one("A line that is squeezed a little", 17, 222, 6, false)
            ForEach([0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24] as [CGFloat], id: \.self) { one("A line that is squeezed a little", 17, 222, $0) }
            ForEach([0, 2, 4, 6, 8, 10, 12] as [CGFloat], id: \.self) { one("A line that is squeezed a little", 12, 166, $0) }
            ForEach([0, 3, 6, 9, 12, 15] as [CGFloat], id: \.self) { one("Squeezed a little", 28, 199, $0) }
            Text("On two lines they come nearer to each other too before one of them ends").lineLimit(2).allowsTightening(true).frame(width: 260, alignment: .leading).border(.red, width: 1 / 3)
            Text("On two lines they come nearer to each other too before one of them ends").lineLimit(2).frame(width: 260, alignment: .leading).border(.red, width: 1 / 3)
        }
    }
}
/// Emoji, and signs that other fonts have.
struct SignsScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach([11, 13, 17, 22, 28, 40] as [CGFloat], id: \.self) { s in Text("Aa 😀👍🏽👩‍👩‍👧🇧🇷❤️ Bb").font(.system(size: s)).border(.red, width: 1 / 3) }
            Text("★ ☆ ✓ ✗ → ⇒ ∞ ≠ ■ □ ● ○ ◆ ♠ ♥ ☎ ⌘ ⌥ ⇧ ⏎").border(.red, width: 1 / 3)
            Text("漢字 かな カナ 한글 中文，标点。").border(.red, width: 1 / 3)
            Text("Ελληνικά Кириллица עברית العربية").border(.red, width: 1 / 3)
            Text("½ ⅓ ² ³ ₂ € £ ¥ ₹ ₿ © ® ™ § ¶ † ‡ … — –").border(.red, width: 1 / 3)
        }
    }
}
/// Bars with a ground of the app's choice.
/// Words that are written from the right, alone and among others.
struct BothWaysScreen: View {
    private let all = ["\u{5E9}\u{5DC}\u{5D5}\u{5DD} \u{5E2}\u{5D5}\u{5DC}\u{5DD}", "\u{645}\u{631}\u{62D}\u{628}\u{627} \u{628}\u{627}\u{644}\u{639}\u{627}\u{644}\u{645}",
                       "One \u{5E9}\u{5DC}\u{5D5}\u{5DD} two", "\u{5E9}\u{5DC}\u{5D5}\u{5DD} one \u{5E2}\u{5D5}\u{5DC}\u{5DD}.", "\u{5E9}\u{5DC}\u{5D5}\u{5DD} 123, 45%!", "A (\u{645}\u{631}\u{62D}\u{628}\u{627}) b"]
    private let long = "\u{5D1}\u{5E8}\u{5D0}\u{5E9}\u{5D9}\u{5EA} \u{5D1}\u{5E8}\u{5D0} \u{5D0}\u{5DC}\u{5D4}\u{5D9}\u{5DD} \u{5D0}\u{5EA} \u{5D4}\u{5E9}\u{5DE}\u{5D9}\u{5DD} \u{5D5}\u{5D0}\u{5EA} \u{5D4}\u{5D0}\u{5E8}\u{5E5}"
    private struct Label: UIViewRepresentable {
        let words: String
        func makeUIView(context: Context) -> UILabel { let l = UILabel(); l.text = words; l.numberOfLines = 0; l.backgroundColor = .systemGray5; return l }
        func updateUIView(_ l: UILabel, context: Context) {}
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(all, id: \.self) { Text($0).border(.red, width: 1 / 3) }
            Text(long).frame(width: 150).border(.red, width: 1 / 3)
            Text(long).lineLimit(1).frame(width: 150).border(.red, width: 1 / 3)
            Text(long).multilineTextAlignment(.trailing).frame(width: 150).border(.red, width: 1 / 3)
            Text(all[2]).bold().font(.title).border(.red, width: 1 / 3)
            VStack(alignment: .leading, spacing: 10) { Text(all[3]).border(.red, width: 1 / 3); Text("One two.").border(.red, width: 1 / 3); Text(long).frame(width: 150).border(.red, width: 1 / 3) }.environment(\.layoutDirection, .rightToLeft)
            Label(words: long).frame(width: 150, height: 66)
            Label(words: all[3]).frame(width: 250, height: 24)
        }.frame(maxWidth: .infinity, alignment: .leading).padding()
    }
}
struct GroundsOfBarsScreen: View {
    let kind: Int
    private var list: some View { List(0..<30) { Text("Row \($0)") }.navigationTitle("Title").toolbar { Button("Add", systemImage: "plus") {} } }
    var body: some View {
        switch kind {
        case 0: NavigationStack { list.navigationBarTitleDisplayMode(.inline).toolbarBackground(.yellow, for: .navigationBar) }
        case 1: NavigationStack { list.navigationBarTitleDisplayMode(.inline).toolbarBackground(.yellow, for: .navigationBar).toolbarBackgroundVisibility(.visible, for: .navigationBar) }
        case 2: NavigationStack { list.toolbarBackground(.visible, for: .navigationBar) }
        case 3: NavigationStack { list.toolbarColorScheme(.dark, for: .navigationBar).toolbarBackground(.indigo, for: .navigationBar).toolbarBackgroundVisibility(.visible, for: .navigationBar) }
        case 4: NavigationStack { list.navigationBarTitleDisplayMode(.inline).toolbarBackgroundVisibility(.hidden, for: .navigationBar) }
        case 6: NavigationStack { list.toolbarBackground(.yellow, for: .navigationBar).toolbarBackgroundVisibility(.visible, for: .navigationBar) }
        case 7: NavigationStack { list.toolbar { ToolbarItem(placement: .bottomBar) { Button("Low") {} } }.navigationBarTitleDisplayMode(.inline).toolbarBackground(.yellow, for: .bottomBar).toolbarBackgroundVisibility(.visible, for: .bottomBar) }
        case 8: NavigationStack { list.navigationBarTitleDisplayMode(.inline).toolbarColorScheme(.dark, for: .navigationBar) }
        case 9: NavigationStack { list.navigationBarTitleDisplayMode(.inline).toolbarBackground(.ultraThinMaterial, for: .navigationBar).toolbarBackgroundVisibility(.visible, for: .navigationBar) }
        case 10: NavigationStack { list.toolbar { ToolbarItem(placement: .bottomBar) { Button("Low") {} } }.navigationBarTitleDisplayMode(.inline).toolbarColorScheme(.dark, for: .bottomBar) }
        case 11: TabView { Tab("One", systemImage: "star") { list.toolbarColorScheme(.dark, for: .tabBar) }; Tab("Two", systemImage: "heart") { Text("Two") } }
        case 12: NavigationStack { list.toolbar { ToolbarItem(placement: .bottomBar) { Button("Low") {} } }.navigationBarTitleDisplayMode(.inline).toolbarBackgroundVisibility(.hidden, for: .bottomBar) }
        case 13: TabView { Tab("One", systemImage: "star") { list.toolbarBackgroundVisibility(.hidden, for: .tabBar) }; Tab("Two", systemImage: "heart") { Text("Two") } }
        case 14: TabView { Tab("One", systemImage: "star") { list.toolbarColorScheme(.light, for: .tabBar) }; Tab("Two", systemImage: "heart") { Text("Two") } }
        case 15: TabView { Tab("One", systemImage: "star") { list.toolbarColorScheme(.dark, for: .tabBar) }; Tab("Two", systemImage: "heart") { Text("Two") }.badge(3) }.tint(.red)
        case 16: TabView { Tab("One", systemImage: "star") { list }; Tab("Two", systemImage: "heart") { Text("Two") } }.toolbarColorScheme(.dark, for: .tabBar)
        default: TabView { Tab("One", systemImage: "star") { list.toolbarBackground(.yellow, for: .tabBar).toolbarBackgroundVisibility(.visible, for: .tabBar) }; Tab("Two", systemImage: "heart") { Text("Two") } }
        }
    }
}
