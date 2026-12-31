@_spi(Modules) import UIKit

// Words and pictures: how large they are, where their lines sit.

extension Font {
    /// The font of UIKit that this one is, where this environment holds.
    func uiKit(_ e: EnvironmentValues) -> UIFont {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(e.dynamicTypeSize))
        func system(_ size: CGFloat, _ w: Weight?, _ d: Design?) -> UIFont { d == .monospaced ? .monospacedSystemFont(ofSize: size, weight: UIFont.Weight(rawValue: (w ?? .regular).value)) : .systemFont(ofSize: size, weight: UIFont.Weight(rawValue: (w ?? .regular).value)) }
        var f: UIFont
        switch own {
        case .style(let s, let d, let w):
            f = .preferredFont(forTextStyle: s.uiKit, compatibleWith: traits)
            if w != nil || d == .monospaced { f = system(f.pointSize, w ?? (s == .headline ? .semibold : nil), d) }
        case .system(let size, let w, let d): f = system(size, w, d)
        case .named(let n, let size, let s): let at = UIFontMetrics(forTextStyle: (s ?? .body).uiKit).scaledValue(for: size, compatibleWith: traits); f = UIFont(name: n, size: at) ?? system(at, nil, nil)
        case .fixed(let n, let size): f = UIFont(name: n, size: size) ?? system(size, nil, nil)
        case .core(let c): f = c
        }
        for c in changes {
            switch c {
            case .weight(let w): f = f.file == nil ? system(f.pointSize, w, f.isMono ? .monospaced : nil) : f.atWeight(w.value)
            case .mono: f = .monospacedSystemFont(ofSize: f.pointSize, weight: UIFont.Weight(rawValue: (f.file == nil) ? f.weight : 0))
            case .digits: f = f.withEvenDigits
            default: break
            }
        }
        return f
    }
}
extension EnvironmentValues {
    /// The font that words have here, with what modifiers said of it.
    var words: UIFont {
        var f = font ?? .body
        if let d: Font.Design = told("fontDesign"), d == .monospaced { f = f.monospaced() }
        if let on: Bool = told("monospaced"), on { f = f.monospaced() }
        if let w: Font.Weight = told("fontWeight") { f = f.weight(w) }
        if let on: Bool = told("bold"), on { f = f.bold() }
        if told["monospacedDigit"] != nil { f = f.monospacedDigit() }
        return f.uiKit(self)
    }
}

extension Text {
    /// The words with what each part looks like, where this environment holds.
    func attributed(_ e: EnvironmentValues) -> NSAttributedString {
        var a: [NSAttributedString.Key: Any] = [.font: e.words]
        if let k: CGFloat = e.told("kerning") ?? e.told("tracking") { a[.kern] = NSNumber(value: Double(k)) }
        if let k: CGFloat = e.told("baselineOffset") { a[.baselineOffset] = NSNumber(value: Double(k)) }
        return attributed(e, e.font ?? .body, a)
    }
    private func attributed(_ e: EnvironmentValues, _ font: Font, _ given: [NSAttributedString.Key: Any]) -> NSAttributedString {
        var font = font, a = given, changed = false, wordCase: Case? = e.told("textCase")
        for (name, v) in looks {
            switch name {
            case "font": if let f = v as? Font { font = f; changed = true }
            case "fontWeight": if let w = v as? Font.Weight { font = font.weight(w); changed = true }
            case "bold": if v as? Bool == true { font = font.bold(); changed = true }
            case "italic": if v as? Bool == true { font = font.italic(); changed = true }
            case "monospaced": if v as? Bool == true { font = font.monospaced(); changed = true }
            case "fontDesign": if v as? Font.Design == .monospaced { font = font.monospaced(); changed = true }
            case "monospacedDigit": font = font.monospacedDigit(); changed = true
            case "kerning", "tracking": a[.kern] = NSNumber(value: Double(v as! CGFloat))
            case "baselineOffset": a[.baselineOffset] = NSNumber(value: Double(v as! CGFloat))
            case "foregroundColor", "foregroundStyle": if let c = v as? Color { a[.foregroundColor] = UIColor(c) }
            default: break
            }
        }
        if changed { a[.font] = font.uiKit(e) }
        func said(_ s: String) -> NSAttributedString { NSAttributedString(string: wordCase == .uppercase ? s.uppercased() : wordCase == .lowercase ? s.lowercased() : s, attributes: a) }
        switch own {
        case .both(let x, let y): let m = NSMutableAttributedString(attributedString: x.attributed(e, font, a)); m.append(y.attributed(e, font, a)); return m
        case .attributed(let t):
            let m = NSMutableAttributedString()
            for run in t.runs {
                var b = a
                if let f = run[AttributeScopes.SwiftUIAttributes.FontAttribute.self] { b[.font] = f.uiKit(e) }
                if let i = run.inlinePresentationIntent { var f = font; if i.contains(.stronglyEmphasized) { f = f.bold() }; if i.contains(.code) { f = f.monospaced() }; if i.contains(.emphasized) { f = f.italic() }; b[.font] = f.uiKit(e) }
                if let k = run[AttributeScopes.SwiftUIAttributes.KerningAttribute.self] ?? run[AttributeScopes.SwiftUIAttributes.TrackingAttribute.self] { b[.kern] = NSNumber(value: Double(k)) }
                m.append(NSAttributedString(string: String(t[run.range].characters), attributes: b))
            }
            return m
        case .image(let i):
            let s = i.natural(e), at = NSTextAttachment()
            at.bounds = CGRect(x: 0, y: -s.height * 0.12, width: s.width, height: s.height)
            a[.attachment] = at
            return NSAttributedString(string: "\u{FFFC}", attributes: a)
        case .date(let d, let style): return said(Text.say(d, style, e))
        case .span(let r, let pause, let down, _):
            let now = pause ?? Date(), left = down ? r.upperBound.timeIntervalSince(max(r.lowerBound, now)) : min(r.upperBound, now).timeIntervalSince(r.lowerBound), n = Int(max(0, left))
            return said(n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60))
        default: return said(words)
        }
    }
    static func say(_ d: Date, _ style: DateStyle, _ e: EnvironmentValues) -> String {
        if style == .time || style == .date { let f = DateFormatter(); f.locale = e.locale; f.dateStyle = style == .date ? .long : .none; f.timeStyle = style == .time ? .short : .none; return f.string(from: d) }
        let n = Int(abs(d.timeIntervalSinceNow))
        if style == .timer { return n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60) }
        return n < 60 ? "\(n) sec" : n < 3600 ? "\(n / 60) min, \(n % 60) sec" : n < 86_400 ? "\(n / 3600) hr, \(n / 60 % 60) min" : "\(n / 86_400) days, \(n / 3600 % 24) hr"
    }
}

final class TextBox: Box {
    let text: Text
    private var words: NSAttributedString?, laid: [(width: CGFloat, lines: Int, of: TextLines)] = []
    init(_ t: Text, _ n: Node) { text = t; super.init(n) }
    override func forget() { super.forget(); words = nil; laid = [] }
    var string: NSAttributedString { if let words { return words }; let w = text.attributed(env); words = w; return w }
    private func lines(_ width: CGFloat, _ most: Int) -> TextLines {
        if let k = laid.first(where: { $0.width == width && $0.lines == most }) { return k.of }
        var t = string
        if env.lineSpacing > 0, t.length > 0 { let m = NSMutableAttributedString(attributedString: t), p = NSMutableParagraphStyle(); p.lineSpacing = env.lineSpacing; m.addAttribute(.paragraphStyle, value: p, range: NSRange(location: 0, length: m.length)); t = m }
        let l = t.measured(width: width, atMost: most, font: env.words)
        if laid.count > 5 { laid.removeFirst() }
        laid.append((width, most, l))
        return l
    }
    /// The lines there are for a proposal: no more than the limit, nor than fit.
    func laid(_ p: ProposedViewSize) -> TextLines {
        let width = p.width.map { $0.isFinite ? $0 : .infinity } ?? .infinity, limit = env.lineLimit ?? 0
        var l = lines(width, limit)
        if let h = p.height, h.isFinite, l.size.height > h + 0.5, l.lines.count > 1 {
            let fit = max(1, l.lines.prefix { $0.top + $0.height <= h + 0.5 }.count)
            if fit < l.lines.count { l = lines(width, fit) }
        }
        return l
    }
    override func measure(_ p: ProposedViewSize) -> CGSize {
        let l = laid(p), scale = env.displayScale
        var s = l.size
        // Smaller letters, if they may be, when a line doesn't fit.
        if l.truncated, env.minimumScaleFactor < 1, let w = p.width { s.width = min(w, lines(.infinity, 1).size.width) }
        if let least: Int = env.told("leastLines"), l.lines.count < least, let one = l.lines.first { s.height += CGFloat(least - l.lines.count) * (one.height + env.lineSpacing) }
        return CGSize(width: (s.width * scale - 0.001).rounded(.up) / scale, height: (s.height * scale - 0.001).rounded(.up) / scale)
    }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        if id == VerticalAlignment.firstTextBaseline.id { return laid(p).lines.first?.baseline }
        if id == VerticalAlignment.lastTextBaseline.id { return laid(p).lines.last?.baseline }
        return nil
    }
}

extension Image {
    /// The size that it has by itself. A symbol's is near what an iPhone gives it: the drawings are Apple's, and aren't here.
    func natural(_ e: EnvironmentValues) -> CGSize {
        switch own {
        case .ui(let i): if i.symbolName != nil { return symbol(e) }; return i.size
        case .pixels(let c, let s): return CGSize(width: CGFloat(c.width) / s, height: CGFloat(c.height) / s)
        case .drawn(let s, _): return s
        case .symbol: return symbol(e)
        case .named(let n): unready("the picture \"\(n)\" of an app's catalogue")
        }
    }
    private func symbol(_ e: EnvironmentValues) -> CGSize {
        let scale: Scale = e.told("imageScale") ?? .medium, size = e.words.pointSize * (scale == .small ? 0.8 : scale == .large ? 1.29 : 1), px = e.displayScale
        return CGSize(width: (size * 1.17 * px).rounded() / px, height: (size * 1.12 * px).rounded() / px)
    }
    var stretches: Bool { looks.contains { $0.0 == "resizable" } }
}
final class PictureBox: Box {
    let image: Image
    init(_ i: Image, _ n: Node) { image = i; super.init(n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = image.natural(env); return image.stretches ? p.replacingUnspecifiedDimensions(by: s) : s }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        guard id == VerticalAlignment.firstTextBaseline.id || id == VerticalAlignment.lastTextBaseline.id else { return nil }
        if case .symbol = image.own { return size(p).height * 0.88 }
        return nil
    }
}
