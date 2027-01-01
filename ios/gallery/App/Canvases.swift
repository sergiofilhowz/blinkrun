import SwiftUI

/// The ways in which a mark of a canvas is mixed with those before it, each in a cell of its own.
struct CanvasModesScreen: View {
    static let modes: [(String, GraphicsContext.BlendMode)] = [
        ("normal", .normal), ("multiply", .multiply), ("screen", .screen), ("overlay", .overlay), ("darken", .darken), ("lighten", .lighten), ("dodge", .colorDodge), ("burn", .colorBurn),
        ("soft", .softLight), ("hard", .hardLight), ("differ", .difference), ("exclude", .exclusion), ("hue", .hue), ("saturate", .saturation), ("color", .color), ("light", .luminosity),
        ("clear", .clear), ("copy", .copy), ("s in", .sourceIn), ("s out", .sourceOut), ("s atop", .sourceAtop), ("d over", .destinationOver), ("d in", .destinationIn), ("d out", .destinationOut),
        ("d atop", .destinationAtop), ("xor", .xor), ("p darker", .plusDarker), ("p lighter", .plusLighter),
    ]
    /// By itself, without what is around it.
    static func marks(_ c: GraphicsContext, _ r: CGRect, _ m: GraphicsContext.BlendMode, whole: Bool) {
        var c = c
        c.clip(to: Path(r))
        c.fill(Path(CGRect(x: r.minX, y: r.minY, width: 36, height: 36)), with: .color(red: 0.9, green: 0.5, blue: 0.1))
        c.fill(Path(CGRect(x: r.minX, y: r.minY + 36, width: 36, height: 24)), with: .color(red: 0.2, green: 0.3, blue: 0.9, opacity: 0.6))
        c.blendMode = m
        if whole { c.drawLayer { $0.fill(Path(CGRect(x: r.minX + 12, y: r.minY + 12, width: 36, height: 36)), with: .color(red: 0.1, green: 0.6, blue: 0.7, opacity: 0.8)) } }
        else { c.fill(Path(CGRect(x: r.minX + 12, y: r.minY + 12, width: 36, height: 36)), with: .color(red: 0.1, green: 0.6, blue: 0.7, opacity: 0.8)) }
    }
    var whole = false
    var body: some View {
        Canvas { c, size in
            for (i, m) in Self.modes.enumerated() {
                let at = CGPoint(x: CGFloat(i % 5) * 76, y: CGFloat(i / 5) * 96)
                c.drawLayer { l in Self.marks(l, CGRect(x: at.x, y: at.y, width: 64, height: 64), m.1, whole: whole) }
                c.draw(Text(m.0).font(.caption), at: CGPoint(x: at.x, y: at.y + 68), anchor: .topLeading)
            }
        }
        .padding(16)
    }
}

/// What filters make of a mark, one and several.
struct CanvasFiltersScreen: View {
    private static func turned() -> ColorMatrix { var m = ColorMatrix(); (m.r1, m.r2, m.g2, m.g3, m.b3, m.b1) = (0, 1, 0, 1, 0, 1); m.a4 = 0.7; m.r5 = 0.1; return m }
    private static let filters: [(String, [GraphicsContext.Filter])] = [
        ("none", []), ("shadow", [.shadow(radius: 4, x: 4, y: 4)]), ("red shadow", [.shadow(color: .red, radius: 2, x: 6, y: 2)]), ("only", [.shadow(radius: 4, x: 4, y: 4, options: .shadowOnly)]),
        ("above", [.shadow(color: .blue, radius: 4, x: 6, y: 6, options: .shadowAbove)]), ("inner", [.shadow(color: .black, radius: 4, x: 3, y: 3, blendMode: .sourceAtop, options: [.shadowAbove, .invertsAlpha])]),
        ("inverted", [.shadow(color: .black, radius: 3, options: [.invertsAlpha, .shadowOnly])]), ("mixed", [.shadow(color: .yellow, radius: 3, x: 6, y: 6, blendMode: .multiply, options: .shadowAbove)]),
        ("multiply", [.colorMultiply(.yellow)]), ("matrix", [.colorMatrix(turned())]), ("hue", [.hueRotation(.degrees(90))]), ("saturate", [.saturation(0.3)]), ("bright", [.brightness(0.3)]), ("contrast", [.contrast(0.4)]),
        ("invert", [.colorInvert()]), ("half invert", [.colorInvert(0.3)]), ("grey", [.grayscale(0.7)]), ("to alpha", [.luminanceToAlpha]), ("blur", [.blur(radius: 4)]), ("opaque blur", [.blur(radius: 4, options: .opaque)]),
        ("threshold", [.alphaThreshold(min: 0.5, color: .purple), .blur(radius: 4)]), ("between", [.alphaThreshold(min: 0.2, max: 0.6, color: .green), .blur(radius: 6)]), ("half", [.alphaThreshold(min: 0.5, color: .purple.opacity(0.5))]),
    ]
    private static func marks(_ c: GraphicsContext, _ at: CGPoint) {
        c.fill(Path(ellipseIn: CGRect(x: at.x + 8, y: at.y + 8, width: 28, height: 28)), with: .color(red: 0.9, green: 0.4, blue: 0.1))
        c.fill(Path(CGRect(x: at.x + 24, y: at.y + 24, width: 28, height: 28)), with: .color(red: 0.2, green: 0.4, blue: 0.9, opacity: 0.8))
    }
    var body: some View {
        Canvas { c, size in
            for (i, f) in Self.filters.enumerated() {
                let at = CGPoint(x: CGFloat(i % 5) * 76, y: CGFloat(i / 5) * 90)
                var l = c
                l.clip(to: Path(CGRect(x: at.x, y: at.y, width: 64, height: 64)))
                f.1.forEach { l.addFilter($0) }
                l.drawLayer { Self.marks($0, at) }
                c.draw(Text(f.0).font(.caption2), at: CGPoint(x: at.x, y: at.y + 68), anchor: .topLeading)
            }
            // A filter in linear light, and one whose two marks each have their own.
            for (i, options) in [[], GraphicsContext.FilterOptions.linearColor].enumerated() {
                let at = CGPoint(x: CGFloat(i + 3) * 76, y: 4 * 90)
                var l = c
                l.clip(to: Path(CGRect(x: at.x, y: at.y, width: 64, height: 64)))
                l.addFilter(.brightness(0.2), options: options)
                l.addFilter(.blur(radius: 3), options: options)
                Self.marks(l, at)
            }
        }
        .padding(16)
    }
}

/// Views among the marks of a canvas, and what is cut off by a layer.
struct CanvasPartsScreen: View {
    private struct Said: View { @Environment(\.font) private var font; var body: some View { VStack(spacing: 2) { Text("Said"); Text("below").font(.caption) }.padding(6).border(font == nil ? .gray : .green) } }
    var body: some View {
        Canvas { c, size in
            var y: CGFloat = 0
            for (i, name) in ["words", "card", "colour", "line", "two", "wide"].enumerated() {
                guard let s = c.resolveSymbol(id: name) else { continue }
                let x = CGFloat(i % 3) * 124
                c.draw(s, at: CGPoint(x: x + 50, y: y + 40))
                c.draw(Text(verbatim: "\(name) \((s.size.width * 100).rounded() / 100)×\((s.size.height * 100).rounded() / 100)").font(.caption2), at: CGPoint(x: x, y: y + 84), anchor: .topLeading)
                if i % 3 == 2 { y += 106 }
            }
            c.draw(Text(c.resolveSymbol(id: "nobody") == nil ? "nobody is there" : "somebody").font(.caption2), at: CGPoint(x: 0, y: y), anchor: .topLeading)
            y += 20
            if let card = c.resolveSymbol(id: "card") {
                c.draw(card, in: CGRect(x: 0, y: y, width: 110, height: 40))
                var faint = c
                faint.opacity = 0.4
                faint.translateBy(x: 170, y: y + 30)
                faint.rotate(by: .degrees(20))
                faint.draw(card, at: .zero)
                var mixed = c
                mixed.fill(Path(CGRect(x: 240, y: y, width: 60, height: 60)), with: .color(.yellow))
                mixed.blendMode = .multiply
                mixed.draw(card, at: CGPoint(x: 300, y: y + 20))
            }
            y += 80
            for (i, kind) in ["by words", "but for words", "half", "twice"].enumerated() {
                let r = CGRect(x: CGFloat(i) * 92, y: y, width: 84, height: 84)
                var l = c
                let words: (inout GraphicsContext) -> Void = { $0.draw(Text("Ab").font(.system(size: 60, weight: .heavy)), at: CGPoint(x: r.midX, y: r.midY)) }
                switch kind {
                case "by words": l.clipToLayer(content: words)
                case "but for words": l.clipToLayer(options: .inverse, content: words)
                case "half": l.clipToLayer(opacity: 0.5, content: words)
                default:
                    l.translateBy(x: 0, y: 12)
                    l.clipToLayer(content: words)
                    l.clip(to: Path(ellipseIn: r.insetBy(dx: 8, dy: 8)))
                }
                l.fill(Path(r), with: .linearGradient(Gradient(colors: [.red, .blue]), startPoint: r.origin, endPoint: CGPoint(x: r.maxX, y: r.maxY)))
                l.stroke(Path(CGRect(x: r.minX, y: r.midY - 2, width: 84, height: 4)), with: .color(.green))
                let left = l.clipBoundingRect
                c.draw(Text(verbatim: kind + (left.width < 5000 ? " \(Int(left.width))×\(Int(left.height))" : " all")).font(.caption2), at: CGPoint(x: r.minX, y: r.maxY + 4), anchor: .topLeading)
            }
            y += 116
            for (i, options) in [GraphicsContext.GradientOptions(), .repeat, .mirror, .linearColor].enumerated() {
                let r = CGRect(x: CGFloat(i) * 92, y: y, width: 84, height: 40), g = Gradient(colors: [.red, .blue])
                c.fill(Path(r), with: .linearGradient(g, startPoint: CGPoint(x: r.minX + 20, y: y), endPoint: CGPoint(x: r.minX + 44, y: y), options: options))
                c.fill(Path(r.offsetBy(dx: 0, dy: 44)), with: .radialGradient(g, center: CGPoint(x: r.midX, y: r.midY + 44), startRadius: 4, endRadius: 16, options: options))
            }
        } symbols: {
            Said().tag("words")
            RoundedRectangle(cornerRadius: 8).fill(.orange).frame(width: 70, height: 36).overlay { Text("Card") }.tag("card")
            Color.teal.tag("colour")
            Text("A longer text that could be broken into several lines if it had to").tag("wide")
            Rectangle().frame(height: 2).tag("line")
            ForEach(0..<2) { Text("Part \($0)") }.tag("two")
        }
        .font(.headline)
        .padding(16)
    }
}
