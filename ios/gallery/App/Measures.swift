#if !BLINKRUN_IOS
import CoreText
import SwiftUI
import UIKit

/// What only Apple's simulator can say: how wide the system's letters are, what its colours are, how large its symbols. Numbers alone leave the machine, no font and no picture.
enum Measures {
    static let folder = URL(fileURLWithPath: ProcessInfo.processInfo.environment["MEASURE"] ?? NSTemporaryDirectory())
    static func write() {
        letters(); colours(); styles(); symbols(); corners()
        try? Data().write(to: folder.appendingPathComponent("done"))
        exit(0)
    }
    static func save(_ name: String, _ value: Any) {
        try! JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]).write(to: folder.appendingPathComponent(name + ".json"))
    }

    static let ranges: [ClosedRange<UInt32>] = [0x20...0x17F, 0x370...0x3FF, 0x400...0x45F, 0x2010...0x204F, 0x2070...0x2094, 0x20A0...0x20BF, 0x2100...0x214F, 0x2150...0x218F, 0x2190...0x22FF, 0x2300...0x23FF, 0x2460...0x24FF, 0x2500...0x25FF]
    static let weights: [(String, UIFont.Weight)] = [("ultraLight", .ultraLight), ("thin", .thin), ("light", .light), ("regular", .regular), ("medium", .medium), ("semibold", .semibold), ("bold", .bold), ("heavy", .heavy), ("black", .black)]

    static func advances(_ font: CTFont, _ letters: [UInt32]) -> [Double] {
        letters.map { c in
            var units = Array(String(Unicode.Scalar(c)!).utf16), glyphs = [CGGlyph](repeating: 0, count: units.count)
            guard CTFontGetGlyphsForCharacters(font, &units, &glyphs, units.count), glyphs[0] != 0 else { return -1 }
            var a = CGSize.zero
            CTFontGetAdvancesForGlyphs(font, .horizontal, glyphs, &a, 1)
            return a.width
        }
    }
    static func width(_ text: String, _ font: UIFont) -> Double {
        CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font])), nil, nil, nil)
    }
    static func letters() {
        let all = ranges.flatMap { Array($0) }.filter { Unicode.Scalar($0) != nil }
        var out: [String: Any] = ["letters": all]
        let designs: [(String, UIFontDescriptor.SystemDesign)] = [("default", .default), ("monospaced", .monospaced), ("rounded", .rounded), ("serif", .serif)]
        for (design, d) in designs {
            for (name, w) in weights {
                for size in design == "default" ? [6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 30, 32, 34, 36, 40, 44, 48, 60, 72, 80, 96, 120] : [11, 13, 15, 17, 20, 24, 28, 34, 48] {
                    let font = UIFont(descriptor: UIFont.systemFont(ofSize: CGFloat(size), weight: w).fontDescriptor.withDesign(d)!, size: CGFloat(size))
                    // Few letters tell how the size matters, all of them how the weight does.
                    let some = design == "default" && [12, 17, 22, 28, 48].contains(size) || design != "default" && [17, 28].contains(size) ? all : Array("nHo e0i".unicodeScalars.map(\.value))
                    out["\(design) \(name) \(size)"] = ["advances": advances(font, some), "ascender": font.ascender, "descender": font.descender, "leading": font.leading, "cap": font.capHeight, "x": font.xHeight, "line": font.lineHeight, "name": font.fontName] as [String: Any]
                }
            }
        }
        // Pairs that the font draws nearer together or farther apart.
        let common = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,:;'\"-()/&%+?!’“”–")
        for (name, w) in [weights[3], weights[5], weights[6]] {
            for size in [17.0, 28] {
                let font = UIFont.systemFont(ofSize: size, weight: w), alone = common.map { width(String($0), font) }
                var pairs: [String: Double] = [:]
                for (i, a) in common.enumerated() { for (j, b) in common.enumerated() { let k = width(String([a, b]), font) - alone[i] - alone[j]; if abs(k) > 0.001 { pairs[String([a, b])] = k } } }
                out["pairs \(name) \(Int(size))"] = pairs
            }
        }
        save("letters", out)
    }

    static func rgba(_ c: UIColor, _ style: UIUserInterfaceStyle, _ level: UIUserInterfaceLevel = .base, _ contrast: UIAccessibilityContrast = .normal) -> [Double] {
        let c = c.resolvedColor(with: UITraitCollection { $0.userInterfaceStyle = style; $0.userInterfaceLevel = level; $0.accessibilityContrast = contrast })
        var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b, a].map(Double.init)
    }
    static func colours() {
        let names = ["systemRed", "systemOrange", "systemYellow", "systemGreen", "systemMint", "systemTeal", "systemCyan", "systemBlue", "systemIndigo", "systemPurple", "systemPink", "systemBrown", "systemGray", "systemGray2", "systemGray3", "systemGray4", "systemGray5", "systemGray6",
                     "label", "secondaryLabel", "tertiaryLabel", "quaternaryLabel", "placeholderText", "separator", "opaqueSeparator", "link", "systemFill", "secondarySystemFill", "tertiarySystemFill", "quaternarySystemFill", "systemBackground", "secondarySystemBackground", "tertiarySystemBackground",
                     "systemGroupedBackground", "secondarySystemGroupedBackground", "tertiarySystemGroupedBackground", "darkText", "lightText", "tintColor"]
        var out: [String: Any] = [:]
        for n in names {
            guard let c = UIColor.value(forKey: n + (n.hasSuffix("Color") ? "" : "Color")) as? UIColor else { continue }
            out[n] = ["light": rgba(c, .light), "dark": rgba(c, .dark), "darkElevated": rgba(c, .dark, .elevated), "lightContrast": rgba(c, .light, .base, .high), "darkContrast": rgba(c, .dark, .base, .high)]
        }
        let own: [(String, Color)] = [("red", .red), ("orange", .orange), ("yellow", .yellow), ("green", .green), ("mint", .mint), ("teal", .teal), ("cyan", .cyan), ("blue", .blue), ("indigo", .indigo), ("purple", .purple), ("pink", .pink), ("brown", .brown), ("gray", .gray), ("primary", .primary), ("secondary", .secondary), ("accentColor", .accentColor)]
        for (n, c) in own {
            var both: [String: Any] = [:]
            for (s, scheme) in [("light", ColorScheme.light), ("dark", .dark)] {
                var e = EnvironmentValues(); e.colorScheme = scheme
                let r = c.resolve(in: e)
                both[s] = [Double(r.red), Double(r.green), Double(r.blue), Double(r.opacity)]
            }
            out["Color." + n] = both
        }
        save("colours", out)
    }
    static func styles() {
        let all: [(String, UIFont.TextStyle)] = [("extraLargeTitle", .extraLargeTitle), ("extraLargeTitle2", .extraLargeTitle2), ("largeTitle", .largeTitle), ("title1", .title1), ("title2", .title2), ("title3", .title3), ("headline", .headline), ("subheadline", .subheadline), ("body", .body), ("callout", .callout), ("footnote", .footnote), ("caption1", .caption1), ("caption2", .caption2)]
        var out: [String: Any] = [:]
        for (n, s) in all {
            let f = UIFont.preferredFont(forTextStyle: s), traits = f.fontDescriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
            out[n] = ["size": f.pointSize, "weight": (traits?[.weight] as? NSNumber)?.doubleValue ?? 0, "line": f.lineHeight, "leading": f.leading, "ascender": f.ascender, "descender": f.descender, "name": f.fontName]
        }
        save("styles", out)
    }
    static func symbols() {
        guard let list = try? String(contentsOf: folder.appendingPathComponent("symbols.txt"), encoding: .utf8) else { return }
        var out: [String: Any] = [:]
        for name in list.split(separator: "\n").map(String.init) {
            var one: [String: Any] = [:]
            for (n, size, weight, scale) in [("17", 17.0, UIImage.SymbolWeight.regular, UIImage.SymbolScale.medium), ("17 small", 17, .regular, .small), ("17 large", 17, .regular, .large), ("17 bold", 17, .bold, .medium), ("17 light", 17, .light, .medium), ("34", 34, .regular, .medium), ("100", 100, .regular, .medium)] {
                guard let i = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: weight, scale: scale)) else { continue }
                one[n] = [i.size.width, i.size.height, i.baselineOffsetFromBottom ?? -1, i.alignmentRectInsets.top, i.alignmentRectInsets.left, i.alignmentRectInsets.bottom, i.alignmentRectInsets.right].map(Double.init)
                if n == "100", let box = ink(i) { one["ink"] = box }
            }
            out[name] = one
        }
        save("symbols", out)
    }
    /// The box of what is drawn, in points.
    static func ink(_ image: UIImage) -> [Double]? {
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let shot = UIGraphicsImageRenderer(size: image.size, format: format).image { _ in image.withTintColor(.black).draw(at: .zero) }
        guard let cg = shot.cgImage else { return nil }
        let (w, h) = (cg.width, cg.height)
        var px = [UInt8](repeating: 0, count: w * h)
        guard let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else { return nil }
        c.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var (l, t, r, b) = (w, h, -1, -1)
        for y in 0..<h { for x in 0..<w where px[y * w + x] > 40 { l = min(l, x); r = max(r, x); t = min(t, y); b = max(b, y) } }
        return r < 0 ? nil : [l, t, r + 1, b + 1].map(Double.init)
    }
    static func elements(_ path: Path) -> String { path.description }
    static func corners() {
        var out: [String: Any] = [:]
        for (w, h, r) in [(100.0, 100.0, 10.0), (100, 100, 30), (100, 100, 32.7), (100, 100, 34), (100, 100, 40), (100, 100, 45), (100, 100, 50), (200, 100, 40), (200, 100, 45), (200, 100, 50), (100, 200, 40), (300, 50, 20), (300, 50, 25), (300, 50, 40)] {
            let box = CGRect(x: 0, y: 0, width: w, height: h)
            out["Path \(w) \(h) \(r)"] = elements(Path(roundedRect: box, cornerRadius: r, style: .continuous))
            out["Shape \(w) \(h) \(r)"] = elements(RoundedRectangle(cornerRadius: r, style: .continuous).path(in: box))
            out["UIBezierPath \(w) \(h) \(r)"] = elements(Path(UIBezierPath(roundedRect: box, cornerRadius: r).cgPath))
            out["circular \(w) \(h) \(r)"] = elements(Path(roundedRect: box, cornerRadius: r, style: .circular))
        }
        for (w, h) in [(100.0, 100.0), (200, 100), (300, 50), (50, 300)] {
            out["Capsule \(w) \(h)"] = elements(Capsule(style: .continuous).path(in: CGRect(x: 0, y: 0, width: w, height: h)))
            out["CapsuleCircular \(w) \(h)"] = elements(Capsule(style: .circular).path(in: CGRect(x: 0, y: 0, width: w, height: h)))
        }
        out["Uneven"] = elements(UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 20, bottomTrailingRadius: 30, topTrailingRadius: 40, style: .continuous).path(in: CGRect(x: 0, y: 0, width: 100, height: 100)))
        out["Uneven large"] = elements(UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 20, bottomTrailingRadius: 30, topTrailingRadius: 40, style: .continuous).path(in: CGRect(x: 0, y: 0, width: 300, height: 300)))
        out["Circle"] = elements(Circle().path(in: CGRect(x: 0, y: 0, width: 100, height: 100)))
        save("corners", out)
    }
}
#endif
