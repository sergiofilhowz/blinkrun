@_spi(Modules) import UIKit

// Words and pictures: how large they are, where their lines sit.

extension Font {
    /// The font of UIKit that this one is, where this environment holds.
    func uiKit(_ e: EnvironmentValues) -> UIFont {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(e.dynamicTypeSize))
        func system(_ size: CGFloat, _ w: Weight?, _ d: Design?) -> UIFont {
            let weight = UIFont.Weight(rawValue: (w ?? .regular).value)
            switch d {
            case .monospaced: return .monospacedSystemFont(ofSize: size, weight: weight)
            case .rounded, .serif: return UIFont(descriptor: UIFont.systemFont(ofSize: size, weight: weight).fontDescriptor.withDesign(d == .rounded ? .rounded : .serif)!, size: size)
            default: return .systemFont(ofSize: size, weight: weight)
            }
        }
        func design(_ f: UIFont) -> Design? { switch f.system { case .mono: .monospaced; case .rounded: .rounded; case .serif: .serif; default: nil } }
        /// As slanted as another one, or slanted.
        func leaning(_ f: UIFont, _ as_: UIFont?) -> UIFont {
            guard as_ == nil || as_!.slant != 0 else { return f }
            let was = f.fontDescriptor.attributes[kCTFontTraitsAttribute] as? [NSString: Any] ?? [:]
            return UIFont(descriptor: f.fontDescriptor.adding([kCTFontTraitsAttribute: was.merging([kCTFontSymbolicTrait: UInt32(1)]) { $1 }]), size: f.pointSize)
        }
        var f: UIFont
        switch own {
        case .style(let s, let d, let w):
            f = .preferredFont(forTextStyle: s.uiKit, compatibleWith: traits)
            if w != nil || d != nil && d != .default { f = system(f.pointSize, w ?? (s == .headline ? .semibold : nil), d) }
        case .system(let size, let w, let d): f = system(size, w, d)
        case .named(let n, let size, let s): let at = UIFontMetrics(forTextStyle: (s ?? .body).uiKit).scaledValue(for: size, compatibleWith: traits); f = UIFont(name: n, size: at) ?? system(at, nil, nil)
        case .fixed(let n, let size): f = UIFont(name: n, size: size) ?? system(size, nil, nil)
        case .core(let c): f = c
        }
        for c in changes {
            switch c {
            case .weight(let w): f = f.file == nil ? leaning(system(f.pointSize, w, design(f)), f) : f.atWeight(w.value)
            case .design(let d): f = f.file == nil ? leaning(system(f.pointSize, Weight(value: f.weight), d), f) : f
            case .italic: if let d = f.fontDescriptor.withSymbolicTraits(f.fontDescriptor.symbolicTraits.union(.traitItalic)) { f = f.file == nil ? leaning(f, nil) : UIFont(descriptor: d, size: f.pointSize) }
            case .mono: f = .monospacedSystemFont(ofSize: f.pointSize, weight: UIFont.Weight(rawValue: (f.file == nil) ? f.weight : 0))
            case .digits: f = f.withEvenDigits
            case .width(let w): if w != .standard { unready("letters wider or narrower than usual, Font.width") as Void }
            default: break
            }
        }
        if case .style(let s, _, _) = own, f.file == nil { f = f.leaded(s.uiKit) }
        for c in changes { if case .leading(let l) = c, l != .standard { f = f.spread(l == .loose ? 2 : -2) } }
        return f
    }
}
extension Font {
    /// Letters written as small capitals: as capitals of a smaller size. Spaces keep theirs, and so the line its height.
    @MainActor func capitals(_ s: String, _ a: [NSAttributedString.Key: Any]) -> NSAttributedString? {
        var low = false, up = false
        for c in changes { if case .caps = c { (low, up) = (true, true) } else if case .lowerCaps = c { low = true } else if case .upperCaps = c { up = true } }
        guard low || up, let f = a[.font] as? UIFont else { return nil }
        let m = NSMutableAttributedString(string: "\u{200B}", attributes: a)
        var small = a
        small[.font] = f.withSize(f.pointSize * 0.83)
        for c in s { let one = low && c.isLowercase || up && c.isUppercase; m.append(NSAttributedString(string: one ? c.uppercased() : String(c), attributes: one ? small : a)) }
        return m
    }
}
extension EnvironmentValues {
    /// The font that words have here, with what modifiers said of it.
    var words: UIFont {
        var f = font ?? .body
        if let d: Font.Design = told("fontDesign") { f = f.design(d) }
        if let on: Bool = told("monospaced"), on { f = f.monospaced() }
        if let w: Font.Weight = told("fontWeight") { f = f.weight(w) }
        if let on: Bool = told("bold"), on { f = f.bold() }
        if let on: Bool = told("italic"), on { f = f.italic() }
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
        for (key, name) in [(NSAttributedString.Key.underlineStyle, "underline"), (.strikethroughStyle, "strikethrough")] { if let v = e.told[name] { Self.rule(v, key, e, &a) } }
        return attributed(e, e.font ?? .body, a)
    }
    /// A line under the words or through them: whether there is one, how it is dotted, its colour.
    private static func rule(_ v: [Any], _ key: NSAttributedString.Key, _ e: EnvironmentValues, _ a: inout [NSAttributedString.Key: Any]) {
        guard v.first as? Bool == true else { a[key] = nil; return }
        let own = v.count > 1 ? (v[1] as? LineStyle.Pattern)?.own ?? 0 : 0
        a[key] = NSNumber(value: 1 | [0, 0x100, 0x200, 0x300, 0x400][own])
        if v.count > 2, let c = v[2] as? Color { a[key == .underlineStyle ? .underlineColor : .strikethroughColor] = UIColor(cgColor: c.resolve(in: e).cgColor) }
    }
    /// The ink of some of the words, when it isn't that of all.
    private static func ink(_ s: any ShapeStyle, _ e: EnvironmentValues, _ a: inout [NSAttributedString.Key: Any]) {
        let d = e.dye(s)
        if let c = d.color { a[.foregroundColor] = UIColor(cgColor: c) } else if case .room(let f) = d.own { a[.heldInk] = HeldInk(f) } else { unready("words of a material") as Void }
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
            case "fontDesign": if let d = v as? Font.Design { font = font.design(d); changed = true }
            case "monospacedDigit": font = font.monospacedDigit(); changed = true
            case "kerning", "tracking": a[.kern] = NSNumber(value: Double(v as! CGFloat))
            case "baselineOffset": a[.baselineOffset] = NSNumber(value: Double(v as! CGFloat))
            case "foregroundColor", "foregroundStyle": if let s = v as? any ShapeStyle { Self.ink(s, e, &a) }
            case "underline": Self.rule(v as! [AnyHashable], .underlineStyle, e, &a)
            case "strikethrough": Self.rule(v as! [AnyHashable], .strikethroughStyle, e, &a)
            case "customAttribute": a[.heldNotes] = HeldNotes(((a[.heldNotes] as? HeldNotes)?.all ?? [:]).merging([ObjectIdentifier(type(of: v)): v]) { $1 })
            default: break
            }
        }
        if changed { a[.font] = font.uiKit(e) }
        func said(_ s: String) -> NSAttributedString {
            let s = wordCase == .uppercase ? s.uppercased() : wordCase == .lowercase ? s.lowercased() : s
            return font.capitals(s, a) ?? NSAttributedString(string: s, attributes: a)
        }
        switch own {
        case .key(let k):
            let parts = k.inlines
            if parts.count == 1, parts[0].text == nil, parts[0].look == 0 { return said(parts[0].said) }
            let m = NSMutableAttributedString()
            for one in parts {
                if let t = one.text { m.append(t.attributed(e, font, a)); continue }
                var f = font, b = a
                if one.look & 1 != 0 { f = f.bold() }
                if one.look & 2 != 0 { f = f.italic() }
                if one.look & 4 != 0 { f = f.monospaced() }
                if one.look & 7 != 0 { b[.font] = f.uiKit(e) }
                if one.look & 8 != 0 { b[.strikethroughStyle] = NSNumber(value: 1) }
                if let to = one.link { b[.foregroundColor] = e.dye(TintShapeStyle()).color.map { UIColor(cgColor: $0) }; if let u = URL(string: to) { b[.link] = u } }
                let s = said(one.said).string
                m.append(NSAttributedString(string: s, attributes: b))
            }
            return m
        case .both(let x, let y): let m = NSMutableAttributedString(attributedString: x.attributed(e, font, a)); m.append(y.attributed(e, font, a)); return m
        case .attributed(let t):
            let m = NSMutableAttributedString()
            for run in t.runs {
                var b = a
                if let f = run[AttributeScopes.SwiftUIAttributes.FontAttribute.self] { b[.font] = f.uiKit(e) }
                if let i = run.inlinePresentationIntent { var f = font; if i.contains(.stronglyEmphasized) { f = f.bold() }; if i.contains(.code) { f = f.monospaced() }; if i.contains(.emphasized) { f = f.italic() }; b[.font] = f.uiKit(e) }
                if let k = run[AttributeScopes.SwiftUIAttributes.KerningAttribute.self] ?? run[AttributeScopes.SwiftUIAttributes.TrackingAttribute.self] { b[.kern] = NSNumber(value: Double(k)) }
                if let c = run[AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute.self] { b[.foregroundColor] = UIColor(cgColor: c.resolve(in: e).cgColor) }
                if let c = run[AttributeScopes.SwiftUIAttributes.BackgroundColorAttribute.self] { b[.backgroundColor] = UIColor(cgColor: c.resolve(in: e).cgColor) }
                if let l = run[AttributeScopes.SwiftUIAttributes.UnderlineStyleAttribute.self] { Self.rule([true, l.pattern, l.color as Any], .underlineStyle, e, &b) }
                if let l = run[AttributeScopes.SwiftUIAttributes.StrikethroughStyleAttribute.self] { Self.rule([true, l.pattern, l.color as Any], .strikethroughStyle, e, &b) }
                if run.inlinePresentationIntent?.contains(.strikethrough) == true { b[.strikethroughStyle] = NSNumber(value: 1) }
                if run.link != nil { b[.foregroundColor] = e.dye(TintShapeStyle()).color.map { UIColor(cgColor: $0) } }
                m.append(NSAttributedString(string: String(t[run.range].characters), attributes: b))
            }
            return m
        case .image(let i):
            let s = i.natural(e), at = NSTextAttachment(), below = i.symbolName.map { Symbol(e.varied($0)).baseline(e.symbolLook) } ?? 0
            at.bounds = CGRect(x: 0, y: -below, width: s.width, height: s.height)
            at.image = i.symbolName.map { UIImage(systemName: $0) ?? UIImage() } ?? i.pixels(e).map { UIImage(cgImage: $0.0, scale: CGFloat($0.0.width) / $0.1.width, orientation: .up) }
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
    /// The words with letters as large as they should be, and smaller by some part.
    private var words: [(k: CGFloat, of: NSAttributedString)] = [], laid: [(width: CGFloat, lines: Int, k: CGFloat, of: TextLines)] = [], fits: [(p: ProposedViewSize, k: CGFloat, width: CGFloat, lines: Int)] = []
    init(_ t: Text, _ n: Node) { text = t; super.init(n) }
    override func forget() { super.forget(); (words, laid, fits) = ([], [], []) }
    var string: NSAttributedString { string(1) }
    private func string(_ k: CGFloat) -> NSAttributedString {
        if let w = words.first(where: { $0.k == k }) { return w.of }
        var t = k == 1 ? text.attributed(env) : string(1)
        let high: AttributedString.LineHeight? = k == 1 ? env.told("lineHeight") : nil
        if k != 1 || env.lineSpacing > 0 || high?.pitch != nil, t.length > 0 {
            let m = NSMutableAttributedString(attributedString: t), all = NSRange(location: 0, length: m.length)
            if k != 1 { t.enumerateAttribute(.font, in: all) { f, r, _ in if let f = f as? UIFont { m.addAttribute(.font, value: f.withSize(f.pointSize * k), range: r) } } }
            if let pitch = high?.pitch { m.addAttribute(.pitch, value: HeldPitch(pitch), range: all) }
            if k == 1, env.lineSpacing > 0 { let p = NSMutableParagraphStyle(); p.lineSpacing = env.lineSpacing; m.addAttribute(.paragraphStyle, value: p, range: all) }
            t = m
        }
        if k == 1, env.isBlank, t.length > 0 { t = blank(t) }
        if words.count > 8 { words.removeSubrange(1..<5) }
        words.append((k, t))
        return t
    }
    private func lines(_ width: CGFloat, _ most: Int, _ k: CGFloat = 1) -> TextLines {
        if let l = laid.first(where: { $0.width == width && $0.lines == most && $0.k == k }) { return l.of }
        let l = string(k).measured(width: width, atMost: most, font: env.words)
        if laid.count > 5 { laid.removeFirst() }
        laid.append((width, most, k, l))
        return l
    }
    /// What is taken out counts its letters and nothing else about them: each is as wide as the others, and a line ends wherever it is full.
    private func blank(_ t: NSAttributedString) -> NSAttributedString {
        let m = NSMutableAttributedString(attributedString: t), all = NSRange(location: 0, length: t.length)
        t.enumerateAttribute(.font, in: all) { f, r, _ in
            let size = ((f as? UIFont) ?? env.words).pointSize, one = NSTextAttachment()
            one.bounds = CGRect(x: 0, y: 0, width: 0.4881 * size + Self.apart(size), height: 0.001)
            for i in r.location..<NSMaxRange(r) where (t.string as NSString).character(at: i) != 10 { m.addAttribute(.attachment, value: one, range: NSRange(location: i, length: 1)) }
        }
        let words = (t.string as NSString), line: unichar = 10
        for i in 0..<t.length where words.character(at: i) != line { m.replaceCharacters(in: NSRange(location: i, length: 1), with: "\u{FFFC}") }
        return m
    }
    /// How far apart the system's letters stand at each size more than their widths say, as Apple's guidelines have it.
    private static func apart(_ size: CGFloat) -> CGFloat {
        let all: [CGFloat] = [0.24, 0.23, 0.21, 0.17, 0.12, 0.06, 0, -0.08, -0.15, -0.23, -0.31, -0.43, -0.44, -0.45, -0.45, -0.36, -0.26, -0.1, 0.07, 0.15, 0.22, 0.29, 0.38, 0.4, 0.4, 0.39, 0.41, 0.4, 0.4, 0.38, 0.37], at = max(0, size - 6)
        guard at < CGFloat(all.count - 1) else { return size < 48 ? 0.37 : max(0, 0.37 * (80 - size) / 32) }
        let i = Int(at)
        return all[i] + (all[i + 1] - all[i]) * (at - CGFloat(i))
    }
    /// How the words are set for a proposal: how much smaller, how wide and on how many lines at most: no more than the limit, nor than fit.
    private func fit(_ p: ProposedViewSize) -> (k: CGFloat, width: CGFloat, lines: Int) {
        if let f = fits.first(where: { $0.p == p }) { return (f.k, f.width, f.lines) }
        let width = p.width.map { $0.isFinite ? $0 : .infinity } ?? .infinity, limit = env.lineLimit ?? 0
        func most(_ k: CGFloat) -> (lines: Int, whole: Bool) {
            let l = lines(width, limit, k)
            guard let h = p.height, h.isFinite, l.size.height > h + 0.17, l.lines.count > 1 else { return (limit, !l.truncated) }
            return (max(1, l.lines.prefix { $0.top + $0.height <= h + 0.17 }.count), false)
        }
        var k: CGFloat = 1, now = most(1)
        // Smaller letters, if they may be, when not all fits.
        if !now.whole, env.minimumScaleFactor < 1 {
            var (low, high) = (env.minimumScaleFactor, CGFloat(1))
            (k, now) = (low, most(low))
            if now.whole { for _ in 0..<7 { let mid = (low + high) / 2, m = most(mid); if m.whole { (low, k, now) = (mid, mid, m) } else { high = mid } } }
        }
        if fits.count > 5 { fits.removeFirst() }
        fits.append((p, k, width, now.lines))
        return (k, width, now.lines)
    }
    func laid(_ p: ProposedViewSize) -> TextLines { let f = fit(p); return lines(f.width, f.lines, f.k) }
    /// The words and where each letter of them goes.
    func drawn(_ p: ProposedViewSize) -> (NSAttributedString, TextLines) { let f = fit(p), t = string(f.k); return (t, t.lines(width: f.width, atMost: f.lines, font: env.words)) }
    override func measure(_ p: ProposedViewSize) -> CGSize { env.renderer.map { $0.sizeThatFits(proposal: p, text: TextProxy(box: self)) } ?? plain(p) }
    /// How large the words are, whoever draws them.
    func plain(_ p: ProposedViewSize) -> CGSize {
        let l = laid(p), scale = env.displayScale
        var s = CGSize(width: l.wide, height: l.size.height)
        if env.isBlank, let w = p.width, w.isFinite, l.lines.indices.contains(where: { isFull($0, l) }) { s.width = w }
        if l.truncated, env.truncationMode != .tail, let w = p.width, case let (t, l) = drawn(p), let last = l.lines.last { s.width = max(l.lines.dropLast().map(\.width).max() ?? 0, t.ending(l, last, env.truncationMode == .head ? .byTruncatingHead : .byTruncatingMiddle, w, env.words).1.size.width) }
        if let least: Int = env.told("leastLines"), l.lines.count < least, let one = l.lines.first { s.height += CGFloat(least - l.lines.count) * (one.height + env.lineSpacing) }
        return CGSize(width: (s.width * scale - 0.001).rounded(.up) / scale, height: (s.height * scale - 0.001).rounded(.up) / scale)
    }
    /// A line that goes on in the next one.
    func isFull(_ i: Int, _ l: TextLines) -> Bool { i < l.lines.count - 1 ? (string.string as NSString).character(at: l.lines[i].range.upperBound - 1) != 10 : l.truncated }
    override var rims: ViewSpacing { let f = string.length > 0 ? string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont ?? env.words : env.words; return ViewSpacing(all: [.words(size: f.pointSize, leading: f.leading)]) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        if id == VerticalAlignment.firstTextBaseline.id { return laid(p).lines.first?.baseline }
        if id == VerticalAlignment.lastTextBaseline.id { return laid(p).lines.last?.baseline }
        return nil
    }
}

extension Image {
    /// The size that it has by itself.
    func natural(_ e: EnvironmentValues) -> CGSize {
        if let n = symbolName { if e.isBlank { let s = e.blankSymbol.room; return CGSize(width: s, height: s) }; return Symbol(e.varied(n)).size(e.symbolLook) }
        switch own {
        case .ui(let i): return i.size
        case .pixels(let c, let s): return CGSize(width: CGFloat(c.width) / s, height: CGFloat(c.height) / s)
        case .drawn(let s, _): return s
        case .symbol(let n): return Symbol(n).size(e.symbolLook)
        case .named(let n): unready("the picture \"\(n)\" of an app's catalogue")
        }
    }
    var symbolName: String? { switch own { case .symbol(let n): n; case .ui(let i): i.symbolName; default: nil } }
    var stretches: Bool { looks.contains { $0.0 == "resizable" } }
}
final class PictureBox: Box {
    let image: Image
    init(_ i: Image, _ n: Node) { image = i; super.init(n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = image.natural(env); return image.stretches ? p.replacingUnspecifiedDimensions(by: s) : s }
    /// 3 under one of the body's size and 2 over it; a title's is a third of a point more for each.
    override var rims: ViewSpacing { guard image.symbolName != nil, !image.stretches else { return ViewSpacing() }; let s = env.words.pointSize; return ViewSpacing(all: [.symbol(over: s > 22 ? 3.333 : 2, under: s > 22 ? 4.333 : 3)]) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        guard id == VerticalAlignment.firstTextBaseline.id || id == VerticalAlignment.lastTextBaseline.id else { return nil }
        guard let n = image.symbolName, !image.stretches else { return nil }
        return size(p).height - Symbol(env.varied(n)).baseline(env.symbolLook)
    }
}
