@_spi(Modules) import UIKit

// Words and pictures: how large they are, where their lines sit.

extension EnvironmentValues {
    public var textCase: Text.Case? { get { told("textCase") } set { self[told: "textCase"] = [newValue as Any] } }
    public var writingToolsBehavior: WritingToolsBehavior? { told("writingToolsBehavior") }
    public var fontResolutionContext: Font.Context { Font.Context(size: dynamicTypeSize) }
    /// By what lines find their side. Words that are only shown go by the views around them.
    var aligning: Text.AlignmentStrategy { told("multilineTextAlignmentStrategy") ?? .default }
    /// On which side words stand that somebody writes: by themselves, if nothing else was said.
    func writingSide(_ s: String) -> NSTextAlignment {
        if multilineTextAlignment == .center { return .center }
        let ends = multilineTextAlignment == .trailing
        if aligning == .layoutBased { return ends != isTurned ? .right : .left }
        return ends ? Ways(Array(s.utf16.prefix(1000))).map { $0.level(ofParagraphAt: 0) & 1 == 1 } == true ? .left : .right : .natural
    }
}
extension TextLines {
    /// Where a line stands in its room: 0 at the left, 1 at the right.
    func side(_ l: Line, _ e: EnvironmentValues, _ turned: Bool) -> CGFloat {
        if let own = side(of: l) { return own }
        if e.multilineTextAlignment == .center { return 0.5 }
        return (e.multilineTextAlignment == .trailing) != (e.aligning == .writingDirectionBased ? isLeftward(l) : turned) ? 1 : 0
    }
    func aligned(_ width: CGFloat, _ e: EnvironmentValues, _ turned: Bool, room: CGFloat? = nil) -> TextLines { aligned(width, room: room) { side($0, e, turned) } }
}

extension Font {
    /// The font of UIKit that this one is, where this environment holds.
    func uiKit(_ e: EnvironmentValues) -> UIFont { uiKit(e.dynamicTypeSize) }
    /// How high a line of it is
    func line(_ e: EnvironmentValues) -> CGFloat { let k = max(1, e.displayScale); return (uiKit(e).lineHeight * k - 0.01).rounded(.up) / k }
    func uiKit(_ size: DynamicTypeSize) -> UIFont {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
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
            return UIFont(descriptor: f.fontDescriptor.adding([kCTFontTraitsAttribute: was.merging([kCTFontSymbolicTrait: UInt32(f.weight >= 0.3 ? 3 : 1)]) { $1 }]), size: f.pointSize)
        }
        var f: UIFont, wide: CGFloat = 0, size: CGFloat?, isOfStyle = false
        switch own {
        case .style(let s, let d, let w):
            f = .preferredFont(forTextStyle: s.uiKit, compatibleWith: traits)
            isOfStyle = true
            if w != nil || d != nil && d != .default { f = system(f.pointSize, w ?? (s == .headline ? .semibold : nil), d) }
        case .system(let size, let w, let d): f = system(size, w, d)
        case .named(let n, let size, let s): let at = traits.preferredContentSizeCategory == .large ? size : UIFontMetrics(forTextStyle: (s ?? .body).uiKit).scaledValue(for: size, compatibleWith: traits).rounded(); f = CTFontCreateWithName(n as CFString, at, nil)
        case .fixed(let n, let size): f = CTFontCreateWithName(n as CFString, size, nil)
        case .core(let c): f = c
        }
        for c in changes {
            switch c {
            case .bold:
                // A style of text has its own bold letters; others have them when they are neither lighter nor heavier than usual.
                if !f.isSystem { f = f.fontDescriptor.withSymbolicTraits(f.fontDescriptor.symbolicTraits.union(.traitBold)).map { UIFont(descriptor: $0, size: f.pointSize) } ?? f.atWeight(0.4) }
                else if case .style(let s, _, _) = own { f = leaning(system(f.pointSize, s.isLarge ? .bold : .semibold, design(f)), f) }
                else if f.weight == 0 || changes.contains(.weight(.medium)) { f = leaning(system(f.pointSize, .semibold, design(f)), f) }
            case .light:
                // Letters that aren't bold any more are as they are by themselves. An app's own font that was given a weight keeps that.
                if f.isSystem { if f.weight >= 0.3 { var s: Weight?; if case .style(.headline, _, _) = own { s = .semibold }; f = leaning(system(f.pointSize, s, design(f)), f) } }
                else if changes.contains(where: { if case .weight = $0 { true } else { false } }) { break }
                else if f.fontDescriptor.symbolicTraits.contains(.traitBold) { f = f.fontDescriptor.withSymbolicTraits(f.fontDescriptor.symbolicTraits.subtracting(.traitBold)).map { UIFont(descriptor: $0, size: f.pointSize) } ?? f.atWeight(0) }
            // Letters with serifs are never lighter than usual, and who asks for that gets what there is.
            case .weight(let w) where w.value < 0 && f.isSystem && design(f) == .serif: break
            case .weight(let w): f = f.isSystem ? leaning(system(f.pointSize, w, design(f)), f) : f.atWeight(w.value)
            case .design(let d): f = f.isSystem ? leaning(system(f.pointSize, Weight(value: f.weight), d), f) : f
            case .italic: if let d = f.fontDescriptor.withSymbolicTraits(f.fontDescriptor.symbolicTraits.union(.traitItalic)) { f = f.isSystem ? leaning(f, nil) : UIFont(descriptor: d, size: f.pointSize) }
            // Beside an app's own font the letters that are all as wide are Menlo's.
            case .mono: f = f.isSystem ? leaning(.monospacedSystemFont(ofSize: f.pointSize, weight: UIFont.Weight(rawValue: f.weight)), f) : UIFont(name: "Menlo-Regular", size: f.pointSize)!.atWeight(f.weight >= 0.3 ? 0.4 : 0)
            case .digits: f = f.withEvenDigits
            case .width(let w): wide = w.value
            case .size(let s): size = s
            // To quarters of a point.
            case .times(let k): size = ((size ?? f.pointSize) * k * 4).rounded() / 4
            default: break
            }
        }
        if case .style(let s, _, _) = own, f.isSystem { f = f.leaded(s.uiKit, (traits ?? .current).preferredContentSizeCategory) }
        // What has another size keeps the room between its lines, by its size.
        if let size { f = f.withSize(size) }
        if wide != 0, f.isSystem { f = f.as(wide: wide) }
        // Two small styles have no loose lines, and what is no style has neither.
        if isOfStyle { for c in changes { if case .leading(let l) = c, l != .standard { var by: CGFloat = l == .loose ? 2 : -2; if l == .loose, case .style(let s, _, _) = own, s == .subheadline || s == .footnote { by = 0 }; f = f.spread(by) } } }
        return f
    }
}
extension Font {
    public struct Context: Hashable, Sendable, CustomDebugStringConvertible {
        let size: DynamicTypeSize
        public var debugDescription: String { "Font.Context(\n    sizeCategory: \(["XS", "S", "M", "L", "XL", "XXL", "XXXL", "AM", "AL", "AXL", "AXXL", "AXXXL"][size.rawValue])\n    legibilityWeight: Optional(SwiftUI.LegibilityWeight.regular)\n    fontDefinition: FontDefinitionType(DefaultFontDefinition)\n    watchDisplayVariant: -\n    shouldRedactContent: false\n)" }
    }
    /// A font as it is somewhere.
    public struct Resolved: Hashable, @unchecked Sendable {
        public let ctFont: CTFont, isLowercaseSmallCaps: Bool, isUppercaseSmallCaps: Bool, leading: Leading, width: Width
        public var isSmallCaps: Bool { isLowercaseSmallCaps && isUppercaseSmallCaps }
        public var isBold: Bool { ctFont.fontDescriptor.symbolicTraits.contains(.traitBold) || weight.value >= Weight.semibold.value }
        public var isItalic: Bool { ctFont.fontDescriptor.symbolicTraits.contains(.traitItalic) }
        public var isMonospaced: Bool { ctFont.fontDescriptor.symbolicTraits.contains(.traitMonoSpace) }
        public var pointSize: CGFloat { ctFont.pointSize }
        /// A number of single precision, so that it is equal to few that have a name.
        public var weight: Weight { let w = ctFont.weight; return Weight(value: ctFont.isSystem ? CGFloat(Float(w)) : w) }
    }
    public func resolve(in c: Context) -> Resolved {
        var leading = Leading.standard, width = Width.standard
        for c in changes { if case .leading(let l) = c { leading = l } else if case .width(let w) = c { width = w } }
        var f = uiKit(c.size)
        if case .style = own, f.isSystem { f = f.renamed() }
        let small = f.hasSmallCapitals ? small : (false, false)
        if case .style = own {} else { leading = .standard }
        if !f.isSystem || f.system == .serif { width = .standard }
        return Resolved(ctFont: f, isLowercaseSmallCaps: small.0, isUppercaseSmallCaps: small.1, leading: leading, width: width)
    }
    /// Which letters are small capitals.
    private var small: (low: Bool, up: Bool) { (changes.contains(.lowerCaps), changes.contains(.upperCaps)) }
    /// Letters written as small capitals: as capitals of a smaller size, and digits with the capitals. Spaces keep theirs, and so the line its height.
    @MainActor func capitals(_ s: String, _ a: [NSAttributedString.Key: Any]) -> NSAttributedString? {
        let (low, up) = small
        // A font that has none is written as it is.
        guard low || up, let f = a[.font] as? UIFont, f.hasSmallCapitals else { return nil }
        let m = NSMutableAttributedString()
        var small = a
        small[.tall] = f
        small[.font] = f.withSize(f.pointSize * 0.8385)
        for c in s { let one = low && c.isLowercase || up && (c.isUppercase || c.isASCII && c.isNumber); m.append(NSAttributedString(string: one ? c.uppercased() : String(c), attributes: one ? small : a)) }
        return m
    }
}
extension UIFont {
    /// The system's plain letters have some, unless they lean.
    fileprivate var hasSmallCapitals: Bool { isSystem ? slant == 0 || system != .usual : has(feature: "smcp") }
}
extension NSAttributedString {
    /// Whether some of it is small capitals, and so written otherwise than it was said.
    var isInCapitals: Bool {
        var found = false
        enumerateAttribute(.tall, in: NSRange(location: 0, length: length)) { v, _, stop in if v != nil { found = true; stop.pointee = true } }
        return found
    }
}
/// What was said of letters. Who is nearest to them is heard, and what others say of the same is not.
struct Voice {
    enum Weight { case bold, own(Font.Weight) }
    var font: Font?, weight: Weight?, neverBold = false, design: Font.Design??, italic: Bool?, mono: Bool?, width: Font.Width?, evenDigits = false
    mutating func hear(_ name: String, _ v: Any) {
        switch name {
        case "font": if font == nil { font = v as? Font ?? .body }
        case "bold", "fontWeight": if weight == nil { if let w = v as? Font.Weight { weight = .own(w) } else if v as? Bool == false { neverBold = true } else if v as? Bool == true, !neverBold { weight = .bold } }
        case "fontDesign": if design == nil { design = .some(v as? Font.Design) }
        case "italic": if italic == nil { italic = v as? Bool }
        case "monospaced": if mono == nil { mono = v as? Bool }
        case "fontWidth": if width == nil { width = v as? Font.Width ?? .standard }
        case "monospacedDigit": evenDigits = true
        default: break
        }
    }
    /// What is said from farther away.
    func around(_ o: Voice) -> Voice {
        var far = o.weight
        if neverBold, case .bold? = far { far = nil }
        return Voice(font: font ?? o.font, weight: weight ?? far, neverBold: neverBold || o.neverBold, design: design ?? o.design, italic: italic ?? o.italic, mono: mono ?? o.mono, width: width ?? o.width, evenDigits: evenDigits || o.evenDigits)
    }
    var all: Font {
        var f = font ?? .body
        if let design, let d = design { f = f.design(d) }
        if mono == true { f = f.monospaced() }
        switch weight { case .bold?: f = f.bold(); case .own(let w)?: f = f.weight(w); default: break }
        if italic == true { f = f.italic() }
        if let width, width != .standard { f = f.width(width) }
        return evenDigits ? f.monospacedDigit() : f
    }
}
/// Whose rules words are written by: those of the phone's language or of another.
public struct TypesettingLanguage: Sendable, Hashable {
    let language: Locale.Language?
    public static let automatic = Self(language: nil)
    public static func explicit(_ l: Locale.Language) -> Self { Self(language: l) }
}
extension EnvironmentValues {
    var voice: Voice {
        var s = Voice()
        s.font = font
        for name in ["fontWeight", "fontDesign", "italic", "monospaced", "fontWidth", "monospacedDigit"] { if let v = told[name] { s.hear(name, v.first ?? true) } }
        return s
    }
    /// The font that words have here, with what modifiers said of it.
    var words: UIFont { voice.all.uiKit(self) }
}

extension Text {
    /// The words with what each part looks like, where this environment holds.
    func attributed(_ e: EnvironmentValues) -> NSAttributedString {
        var a: [NSAttributedString.Key: Any] = [.font: e.words]
        if let v = e.told["typesettingLanguage"], v.last as? Bool != false, let l = (v.first as? TypesettingLanguage)?.language { (a[.language], a[.typeset]) = (l.minimalIdentifier, l.languageCode?.identifier) }
        if let k: CGFloat = e.told("kerning"), k != 0 { a[.kern] = NSNumber(value: Double(k)) }
        if let k: CGFloat = e.told("tracking") { a[.tracking] = NSNumber(value: Double(k)) }
        if let k: CGFloat = e.told("baselineOffset") { a[.baselineOffset] = NSNumber(value: Double(k)) }
        for (key, name) in [(NSAttributedString.Key.underlineStyle, "underline"), (.strikethroughStyle, "strikethrough")] { if let v = e.told[name] { Self.rule(v, key, e, &a) } }
        return attributed(e, e.voice, a)
    }
    /// As what an empty field asks: its own ink is the first level, whatever was said around the field, and nothing in it leads anywhere.
    func asked(_ around: EnvironmentValues) -> NSAttributedString {
        var e = around
        e[told: "foregroundStyle"] = [Color(uiColor: .placeholderText)]
        let m = NSMutableAttributedString(attributedString: attributed(e))
        m.enumerateAttribute(.link, in: NSRange(location: 0, length: m.length)) { v, r, _ in if v != nil { m.removeAttribute(.link, range: r); m.removeAttribute(.foregroundColor, range: r) } }
        return m
    }
    /// A line under the words or through them: whether there is one, how it is dotted, its colour.
    private static func rule(_ v: [Any], _ key: NSAttributedString.Key, _ e: EnvironmentValues, _ a: inout [NSAttributedString.Key: Any]) {
        guard v.first as? Bool == true else { a[key] = nil; return }
        let own = v.count > 1 ? (v[1] as? LineStyle.Pattern)?.own ?? 0 : 0
        a[key] = NSNumber(value: 1 | [0, 0x100, 0x200, 0x300, 0x400][own])
        if v.count > 2, let c = v[2] as? Color { a[key == .underlineStyle ? .underlineColor : .strikethroughColor] = UIColor(cgColor: c.seen(in: e)) }
    }
    /// The ink of some of the words, when it isn't that of all.
    private static func ink(_ s: any ShapeStyle, _ e: EnvironmentValues, _ a: inout [NSAttributedString.Key: Any]) {
        // A level that is said to the words themselves is a paler first, also where several styles were said.
        let d = Deeper.named(s).map { e.dye(e.named($0)) } ?? e.dye(s)
        a[.heldInk] = nil
        if let c = d.color { a[.foregroundColor] = UIColor(cgColor: c) }
        if d.color == nil || !d.shadows.isEmpty || d.blend != .normal { a[.heldInk] = HeldInk(filters: d.shadows.filters(e), share: d.share, blend: d.blend.core) { d.words($0) } }
    }
    private func attributed(_ e: EnvironmentValues, _ over: Voice, _ given: [NSAttributedString.Key: Any]) -> NSAttributedString {
        var a = given, voice = Voice(), wordCase: Case? = e.told("textCase")
        for (name, v) in looks { voice.hear(name, v) }
        if looks.contains(where: { ($0.value as? Scale)?.isSecond == true }) || e.told("textScale") == Scale.secondary && e.told("textScale", 1) != false { unready("text of the secondary scale") }
        switch own { case .live, .formed: if let _: SizeDependentTextVariant = e.told("textVariant") { unready("a date or a number that is written shorter where it has less room") }; default: break }
        // Of designs the last one is heard.
        if let d = looks.last(where: { $0.name == "fontDesign" }) { voice.design = .some(d.value as? Font.Design) }
        voice = voice.around(over)
        let font = voice.all
        // What was said first is nearest, and so it is the last to be done.
        for (name, v) in looks.reversed() {
            switch name {
            case "kerning": let k = Double(v as! CGFloat); a[.kern] = k == 0 ? nil : NSNumber(value: k)
            case "tracking": a[.tracking] = NSNumber(value: Double(v as! CGFloat))
            case "baselineOffset": a[.baselineOffset] = NSNumber(value: Double(v as! CGFloat))
            case "typesettingLanguage": if let l = (v as? TypesettingLanguage)?.language { a[.language] = l.minimalIdentifier; a[.typeset] = l.languageCode?.identifier }
            case "foregroundColor", "foregroundStyle": if let s = v as? any ShapeStyle { Self.ink(s, e, &a) }
            case "underline": Self.rule(v as! [AnyHashable], .underlineStyle, e, &a)
            case "strikethrough": Self.rule(v as! [AnyHashable], .strikethroughStyle, e, &a)
            case "customAttribute": a[.heldNotes] = HeldNotes(((a[.heldNotes] as? HeldNotes)?.all ?? [:]).merging([ObjectIdentifier(type(of: v)): v]) { $1 })
            default: break
            }
        }
        if looks.contains(where: { $0.name.hasPrefix("font") || ["bold", "italic", "monospaced", "monospacedDigit"].contains($0.name) }) { a[.font] = font.uiKit(e) }
        func written(_ s: String) -> NSAttributedString {
            let s = wordCase == .uppercase ? s.uppercased(with: e.locale) : wordCase == .lowercase ? s.lowercased(with: e.locale) : s
            return font.capitals(s, a) ?? NSAttributedString(string: s, attributes: a)
        }
        switch own {
        case .key(let k):
            let parts = k.inlines(e.whereabouts)
            if let l = k.language(e.locale) { a[.language] = l }
            if parts.count == 1, parts[0].text == nil, parts[0].look == 0, parts[0].link == nil { return written(parts[0].said) }
            let m = NSMutableAttributedString()
            for one in parts {
                if let t = one.text { m.append(t.attributed(e, voice, a)); continue }
                var b = a
                if one.look & 7 != 0 { b[.font] = Voice(weight: one.look & 1 != 0 ? .bold : nil, italic: one.look & 2 != 0 ? true : nil, mono: one.look & 4 != 0 ? true : nil).around(voice).all.uiKit(e) }
                if one.look & 8 != 0 { b[.strikethroughStyle] = NSNumber(value: 1) }
                if let to = one.link { b[.heldInk] = nil; b[.foregroundColor] = e.dye(TintShapeStyle()).color.map { UIColor(cgColor: $0) }; if let u = URL(string: to) { b[.link] = u } }
                let s = written(one.said).string
                m.append(NSAttributedString(string: s, attributes: b))
            }
            return m
        case .both(let x, let y): let m = NSMutableAttributedString(attributedString: x.attributed(e, voice, a)); m.append(y.attributed(e, voice, a)); return m
        case .attributed(let t):
            let m = NSMutableAttributedString(), bounds: Bounds? = e.told("attributedTextFormattingDefinition"), t = bounds.map { t.held(by: $0) } ?? t
            for run in t.runs {
                var b = a
                let own = run[AttributeScopes.SwiftUIAttributes.FontAttribute.self], i = run.inlinePresentationIntent ?? []
                if run[AttributeScopes.SwiftUIAttributes.EvenDigitsAttribute.self] == true { b[.font] = Voice(evenDigits: true).around(voice).all.uiKit(e) }
                else if own != nil || !i.isEmpty { b[.font] = Voice(font: own, weight: i.contains(.stronglyEmphasized) ? .bold : nil, italic: i.contains(.emphasized) ? true : nil, mono: i.contains(.code) ? true : nil).around(voice).all.uiKit(e) }
                else if let f = run[AttributeScopes.UIKitAttributes.FontAttribute.self] { b[.font] = f }
                if let l = run.languageIdentifier { b[.language] = l }
                if let k = run[AttributeScopes.UIKitAttributes.KernAttribute.self] { b[.kern] = NSNumber(value: Double(k)) }
                if let k = run[AttributeScopes.SwiftUIAttributes.KerningAttribute.self] { b[.kern] = NSNumber(value: Double(k)) }
                if let k = run[AttributeScopes.SwiftUIAttributes.TrackingAttribute.self] { b[.tracking] = NSNumber(value: Double(k)) }
                if let k = run[AttributeScopes.SwiftUIAttributes.BaselineOffsetAttribute.self] { b[.baselineOffset] = NSNumber(value: Double(k)) }
                if let c = run[AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute.self] { b[.foregroundColor] = UIColor(cgColor: c.seen(in: e)) }
                if let c = run[AttributeScopes.SwiftUIAttributes.BackgroundColorAttribute.self] { b[.backgroundColor] = UIColor(cgColor: c.seen(in: e)) }
                if let l = run[AttributeScopes.SwiftUIAttributes.UnderlineStyleAttribute.self] { Self.rule([true, l.pattern, l.color as Any], .underlineStyle, e, &b) }
                if let l = run[AttributeScopes.SwiftUIAttributes.StrikethroughStyleAttribute.self] { Self.rule([true, l.pattern, l.color as Any], .strikethroughStyle, e, &b) }
                if run.inlinePresentationIntent?.contains(.strikethrough) == true { b[.strikethroughStyle] = NSNumber(value: 1) }
                let high = run[AttributeScopes.CoreTextAttributes.LineHeightAttribute.self], side = run[AttributeScopes.CoreTextAttributes.TextAlignmentAttribute.self], way = run.writingDirection
                if high != nil || side != nil || way != nil { b[.paragraph] = HeldParagraph(high?.pitch, isPitched: high != nil, side: side.map { $0 == .left ? 0 : $0 == .right ? 1 : 0.5 }, way: way.map { $0 == .rightToLeft ? .rightToLeft : .leftToRight }) }
                if let to = run.link {
                    b[.link] = to
                    if let c = run[AttributeScopes.UIKitAttributes.ForegroundColorAttribute.self], run[AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute.self] == nil { b[.foregroundColor] = c }
                    else if run[AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute.self] == nil { b[.foregroundColor] = e.dye(TintShapeStyle()).color.map { UIColor(cgColor: $0) } } }
                m.append(NSAttributedString(string: String(t[run.range].characters), attributes: b))
            }
            return m
        case .formed(let f): return written(f.words(e.whereabouts))
        case .between(let from, let to): return written(Self.say(from, to, e.whereabouts))
        case .image(let i):
            // It is as large as the letters beside it.
            var e = e
            if !(voice.all == e.voice.all) { e.font = voice.all; for name in ["fontWeight", "fontDesign", "italic", "monospaced", "fontWidth", "monospacedDigit"] { e[told: name] = nil } }
            let s = i.natural(e), at = NSTextAttachment(), sign = i.sign(e), below = sign?.baseline(e.symbolLook) ?? 0
            at.bounds = CGRect(x: 0, y: -below, width: s.width, height: s.height)
            at.image = i.symbolName != nil ? sign?.image(e.symbolLook) : i.pixels(e).map { UIImage(cgImage: $0.0, scale: CGFloat($0.0.width) / $0.1.width, orientation: .up) }
            a[.attachment] = at
            return NSAttributedString(string: "\u{FFFC}", attributes: a)
        case .live(let l): return Text(.attributed(l.say(Date(), e.whereabouts))).attributed(e, voice, a)
        case .date(let d, let style): return written(Text.say(d, style, e))
        case .span(let r, let pause, let down, let hours):
            // It goes on until the moment at which it stands still.
            return written(String(SystemFormatStyle.Timer(start: r.lowerBound, end: r.upperBound, down: down, clock: .init(hours: hours, most: 3, finest: .seconds(1), locale: e.locale)).format(min(pause ?? .distantFuture, Date())).characters))
        default: return written(words)
        }
    }
    /// From one moment to another: the hours where there is less than a day between them, else the days.
    nonisolated static func say(_ a: Date, _ b: Date, _ at: Whereabouts) -> String {
        if b.timeIntervalSince(a) < 86400 {
            let f = DateIntervalFormatter()
            (f.locale, f.timeZone, f.dateStyle, f.timeStyle) = (at.locale, at.zone, .none, .short)
            return ["\u{2009}\u{2013}\u{2009}", " \u{2013} "].reduce(f.hours(from: a, to: b)) { $0.replacingOccurrences(of: $1, with: "\u{2013}") }
        }
        let f = DateFormatter()
        (f.locale, f.timeZone) = (at.locale, at.zone)
        f.setLocalizedDateFormatFromTemplate("MMMd")
        return f.string(from: a) + " \u{2013} " + f.string(from: b)
    }
    static func say(_ d: Date, _ style: DateStyle, _ e: EnvironmentValues) -> String {
        if style == .time || style == .date { let f = DateFormatter(); f.locale = e.locale; f.timeZone = e.timeZone; f.dateStyle = style == .date ? .long : .none; f.timeStyle = style == .time ? .short : .none; return f.string(from: d) }
        let now = Date(), gone = abs(d.timeIntervalSince(now)).rounded(.down), c = { var c = e.calendar; (c.timeZone, c.locale) = (e.timeZone, e.locale); return c }()
        if style == .timer { return String(SystemFormatStyle.Clock(hours: true, most: 3, finest: .seconds(1), locale: e.locale).say(gone).characters) }
        if style == .offset { return String(SystemFormatStyle.DateOffset(to: d, allowedFields: [.year, .month, .day, .hour, .minute, .second], maxFieldCount: 1, sign: .always()).locale(e.locale).calendar(c).format(now).characters) }
        // The largest unit that there is, and the next one, also where there is none of it.
        let units: [(Calendar.Component, NSCalendar.Unit)] = [(.year, .year), (.month, .month), (.day, .day), (.hour, .hour), (.minute, .minute), (.second, .second)], far = c.dateComponents(Set(units.map(\.0)), from: min(d, now), to: max(d, now))
        let first = units.firstIndex { far.value(for: $0.0) ?? 0 != 0 } ?? 5, f = DateComponentsFormatter()
        (f.calendar, f.unitsStyle, f.zeroFormattingBehavior, f.allowedUnits) = (c, .short, .pad, NSCalendar.Unit(units[first..<min(first + 2, 6)].map(\.1)))
        var shown = DateComponents()
        for u in units[first..<min(first + 2, 6)] { shown.setValue(far.value(for: u.0), for: u.0) }
        return f.string(from: shown) ?? ""
    }
}

final class TextBox: Box {
    let text: Text
    /// The words with letters as large as they should be, and smaller by some part.
    private var words: [(k: CGFloat, of: NSAttributedString)] = [], laid: [(width: CGFloat, lines: Int, k: CGFloat, of: TextLines)] = [], fits: [(p: ProposedViewSize, k: CGFloat, width: CGFloat, lines: Int, tight: NSAttributedString?)] = []
    init(_ t: Text, _ n: Node) { text = t; super.init(n) }
    override func forget() { super.forget(); (words, laid, fits, plain) = ([], [], [], nil) }
    var string: NSAttributedString { string(1) }
    /// Without any letter there is nothing that says a font, and then it's the one of all texts that say none.
    private var usual: UIFont { string(1).length == 0 ? .bare : env.words }
    private func string(_ k: CGFloat) -> NSAttributedString {
        if let w = words.first(where: { $0.k == k }) { return w.of }
        var t = k == 1 ? text.attributed(env) : string(1)
        let high: AttributedString.LineHeight? = k == 1 ? env.told("lineHeight") : nil
        // Written as the views around it are read, and not as its words say.
        let way: NSWritingDirection? = k == 1 && env.told("writingDirectionStrategy") == Text.WritingDirectionStrategy.layoutBased ? env.isTurned ? .rightToLeft : .leftToRight : nil
        if k != 1 || env.lineSpacing > 0 || high?.pitch != nil || way != nil, t.length > 0 {
            let m = NSMutableAttributedString(attributedString: t), all = NSRange(location: 0, length: m.length)
            if k != 1 { t.enumerateAttribute(.font, in: all) { f, r, _ in if let f = f as? UIFont { m.addAttribute(.font, value: f.withSize(env.renderer == nil ? (f.pointSize * k * 4 + 0.001).rounded(.down) / 4 : f.pointSize * k), range: r) } } }
            if let pitch = high?.pitch {
                t.enumerateAttribute(.paragraph, in: all) { own, r, _ in
                    let own = own as? HeldParagraph
                    if own?.isPitched != true { m.addAttribute(.paragraph, value: HeldParagraph(pitch, side: own?.side, way: own?.way), range: r) }
                }
            }
            if k == 1, env.lineSpacing > 0 || way != nil { let p = NSMutableParagraphStyle(); (p.lineSpacing, p.lineBreakStrategy, p.baseWritingDirection) = (env.lineSpacing, .standard, way ?? .natural); m.addAttribute(.paragraphStyle, value: p, range: all) }
            t = m
        }
        if k == 1, let f = env.segmentFont { t = NSAttributedString(string: t.string, attributes: [.font: f, .foregroundColor: env.segmentInk]) }
        if k == 1, env.isTakenOut, t.length > 0 { t = blank(t) }
        if words.count > 8 { words.removeSubrange(1..<5) }
        words.append((k, t))
        return t
    }
    /// No paragraph of it says how it lies in its room, and nothing in it is as large as that lets it be.
    private var isPlain: Bool {
        if let plain { return plain }
        let t = string(1)
        var is_ = true
        t.enumerateAttributes(in: NSRange(location: 0, length: t.length)) { a, _, stop in if a[.paragraphStyle] != nil || a[.attachment] != nil { is_ = false; stop.pointee = true } }
        plain = is_
        return is_
    }
    private var plain: Bool?
    /// `tight`: the words with letters nearer to each other, which are kept as letters of a size less than none.
    private func lines(_ width: CGFloat, _ most: Int, _ k: CGFloat = 1, tight: NSAttributedString? = nil) -> TextLines {
        let k = tight == nil ? k : -1
        if let l = laid.first(where: { $0.width == width && $0.lines == most && $0.k == k }) { return l.of }
        // Where there is more room than it needs its lines are those that it has in any room.
        if tight == nil, let l = laid.first(where: { $0.width == .infinity && $0.lines == 0 && $0.k == k })?.of, l.whole.width <= width, most == 0 || l.lines.count <= most, isPlain { return l }
        let l = (tight ?? string(k)).measured(width: width, atMost: most, font: usual, way)
        if laid.count > 5 { laid.removeFirst() }
        laid.append((width, most, k, l))
        return l
    }
    /// What is taken out counts its letters and nothing else about them: each is as wide as the others, and a line ends wherever it is full.
    func blank(_ t: NSAttributedString) -> NSAttributedString {
        let m = NSMutableAttributedString(attributedString: t), all = NSRange(location: 0, length: t.length)
        t.enumerateAttribute(.font, in: all) { f, r, _ in
            let size = ((f as? UIFont) ?? env.words).pointSize, one = NSTextAttachment()
            one.bounds = CGRect(x: 0, y: 0, width: 0.4881 * size + Self.apart(size), height: 0.001)
            for i in r.location..<NSMaxRange(r) where (t.string as NSString).character(at: i) != 10 { m.addAttribute(.attachment, value: one, range: NSRange(location: i, length: 1)) }
        }
        let words = (t.string as NSString), line: unichar = 10
        for i in 0..<t.length where words.character(at: i) != line { m.replaceCharacters(in: NSRange(location: i, length: 1), with: "\u{FFFC}") }
        // They are no words: one that is left over may have a line for itself.
        t.enumerateAttribute(.paragraphStyle, in: all) { v, r, _ in
            let p = (v as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
            p.lineBreakStrategy = []
            m.addAttribute(.paragraphStyle, value: p, range: r)
        }
        return m
    }
    /// How far apart the system's letters stand at each size more than their widths say, as Apple's guidelines have it.
    static func apart(_ size: CGFloat) -> CGFloat {
        let all: [CGFloat] = [0.24, 0.23, 0.21, 0.17, 0.12, 0.06, 0, -0.08, -0.15, -0.23, -0.31, -0.43, -0.44, -0.45, -0.45, -0.36, -0.26, -0.1, 0.07, 0.15, 0.22, 0.29, 0.38, 0.4, 0.4, 0.39, 0.41, 0.4, 0.4, 0.38, 0.37], at = max(0, size - 6)
        guard at < CGFloat(all.count - 1) else { return size < 48 ? 0.37 : max(0, 0.37 * (80 - size) / 32) }
        let i = Int(at)
        return all[i] + (all[i + 1] - all[i]) * (at - CGFloat(i))
    }
    /// How the words are set for a proposal: how much smaller, how wide and on how many lines at most: no more than the limit, nor than fit.
    private func fit(_ p: ProposedViewSize) -> (k: CGFloat, width: CGFloat, lines: Int, tight: NSAttributedString?) {
        if let f = fits.first(where: { $0.p == p }) { return (f.k, f.width, f.lines, f.tight) }
        let width = p.width.map { $0.isFinite ? $0 : .infinity } ?? .infinity, limit = env.lineLimit ?? 0
        let isPlain = env.renderer == nil && env.minimumScaleFactor < 1
        func most(_ k: CGFloat) -> (lines: Int, whole: Bool) {
            let l = lines(width, limit, k)
            let isLow = p.height.map { $0.isFinite && l.size.height > $0 + 0.001 } == true
            // One line too is set smaller for its height, if it may be.
            guard isLow, l.lines.count > 1 else { return (limit, !l.truncated && !(l.breaksWords && isPlain) && !(isLow && isPlain)) }
            return (max(1, l.lines.prefix { $0.top + $0.height <= p.height! + 0.001 }.count), false)
        }
        // Smaller letters, if they may be, when not all fits or a word would be cut in two: by a quarter of a point each time. Where an app draws
        // the words itself they get as large as they can, and words are cut.
        let full = most(1)
        var k: CGFloat = 1, now = full
        if !now.whole, env.minimumScaleFactor < 1, isPlain {
            let size = ((string(1).length > 0 ? string(1).attribute(.font, at: 0, effectiveRange: nil) as? UIFont : nil) ?? usual).pointSize * 4
            func part(_ n: Int) -> CGFloat { CGFloat(n) / size }
            var low = max(1, Int((env.minimumScaleFactor * size).rounded())), high = Int(size.rounded(.up))
            (k, now) = (part(low), most(part(low)))
            if now.whole { while high - low > 1 { let mid = (low + high) / 2, m = most(part(mid)); if m.whole { (low, k, now) = (mid, part(mid), m) } else { high = mid } } }
            // Where words would be cut all the same, and there is room for that as they are, they stay as large.
            else if now.lines == limit, full.lines == limit, !lines(width, limit).truncated, p.height.map({ !$0.isFinite }) ?? true { (k, now) = (1, full) }
        } else if !now.whole, env.minimumScaleFactor < 1 {
            var (low, high) = (env.minimumScaleFactor, CGFloat(1))
            (k, now) = (low, most(low))
            if now.whole { for _ in 0..<7 { let mid = (low + high) / 2, m = most(mid); if m.whole { (low, k, now) = (mid, mid, m) } else { high = mid } } }
        }
        if fits.count > 5 { fits.removeFirst() }
        let tight = !now.whole && width.isFinite && env.told("allowsTightening") == true ? string(k).tightened(lines(width, now.lines, k), width, usual) : nil
        fits.append((p, k, width, now.lines, tight))
        return (k, width, now.lines, tight)
    }
    func laid(_ p: ProposedViewSize) -> TextLines { let f = fit(p); return lines(f.width, f.lines, f.k, tight: f.tight) }
    /// The words and where each letter of them goes.
    func drawn(_ p: ProposedViewSize) -> (NSAttributedString, TextLines) { let f = fit(p), t = f.tight ?? string(f.k); return (t, t.lines(width: f.width, atMost: f.lines, font: usual, way)) }
    private func way(_ w: inout TextLines.Way) {
        w.cutting = env.truncationMode == .head ? .byTruncatingHead : env.truncationMode == .middle ? .byTruncatingMiddle : .byTruncatingTail
        w.strategy = .standard
    }
    /// The links in the words, and where they are on the canvas: a place for each line that one is on.
    var links: [(to: URL, words: String, rects: [CGRect])] {
        let t = string
        guard t.length > 0, !env.isBlank else { return [] }
        var all: [(to: URL, words: String, rects: [CGRect])] = []
        t.enumerateAttribute(.link, in: NSRange(location: 0, length: t.length)) { v, r, _ in
            guard let to = v as? URL else { return }
            let l = drawn(proposal).1, own = Range(r)!
            let rects = l.lines.compactMap { line -> CGRect? in
                let i = line.range.clamped(to: own)
                guard !i.isEmpty else { return nil }
                let from = i.map { l.pens[$0] }.min()!, end = i.map { l.pens[$0] + l.advances[$0] }.max()!
                return CGRect(x: frame.minX + line.x + from, y: frame.minY + line.top, width: end - from, height: line.height)
            }
            all.append((to, (t.string as NSString).substring(with: r), rects))
        }
        return all
    }
    /// A book that was asked how narrow it can be has a line for each word. Once it has its place how large that was is known, and the lines go.
    override func place(_ g: Ground) {
        super.place(g)
        guard laid.count > 1, laid.contains(where: { $0.of.lines.count > 2_000 }) else { return }
        let f = fit(proposal)
        laid.removeAll { $0.of.lines.count > 2_000 && !($0.width == f.width && $0.lines == f.lines) }
    }
    override func measure(_ p: ProposedViewSize) -> CGSize { env.renderer.map { $0.sizeThatFits(proposal: p, text: TextProxy(box: self)) } ?? plain(p) }
    /// How large the words are, whoever draws them.
    func plain(_ p: ProposedViewSize) -> CGSize {
        // Offered nothing at all it is nothing, and not a line high.
        if p.width == 0, p.height == 0 { return .zero }
        let l = laid(p), scale = env.displayScale
        // The blanks that a line ends in count, but for those of words from the right that stand at the left, which are outside.
        func outside(_ one: TextLines.Line) -> Bool { l.isLeftward(one) && l.side(one, env, env.isTurned) == 0 }
        var s = CGSize(width: l.ways == nil ? l.wide : l.lines.indices.reduce(0) { max($0, isFull($1, l) && !outside(l.lines[$1]) ? max(l.lines[$1].full, l.lines[$1].width) : l.lines[$1].width) }, height: l.size.height)
        // Lines that don't begin at the edge are as wide as from the first letter to the last, the blanks that hang out at their ends included, and no wider than the room.
        if env.multilineTextAlignment != .leading && env.aligning != .writingDirectionBased || !l.sides.isEmpty, l.lines.count > 1, let w = p.width, w.isFinite {
            let all = l.lines.indices.map { i in let one = l.lines[i], x = max(0, (w - one.width) * l.side(one, env, false)); return (x, x + (isFull(i, l) && !outside(one) ? one.full : one.width)) }
            s.width = max(s.width, min(w, all.map(\.1).max()! - all.map(\.0).min()!))
        }
        if env.isBlank, let w = p.width, w.isFinite, l.lines.indices.contains(where: { isFull($0, l) }) { s.width = w }
        if let least: Int = env.told("leastLines"), string(1).length > 0, l.lines.count < least, let one = l.lines.first { s.height += CGFloat(least - l.lines.count) * (one.height + env.lineSpacing) }
        // In pixels of 1/3: 121 of them are 40.33333333333333, and not the …36 that a label of UIKit says.
        // One that fills its room has the next pixel as soon as the room is a hair more than a whole number of them, as a third of 200 is.
        let pixel = 1 / scale, hair = p.width.map { $0.isFinite && s.width >= $0 } == true ? 0 : 0.00005
        return CGSize(width: max(0, (s.width / pixel - hair).rounded(.up) * pixel) + 0, height: (s.height * scale - 0.001).rounded(.up) * pixel)
    }
    /// A line that goes on in the next one.
    func isFull(_ i: Int, _ l: TextLines) -> Bool {
        guard i < l.lines.count - 1 else { return l.truncated }
        if spelt?.of !== string { spelt = (string, string.string as NSString) }
        return spelt!.out.character(at: l.lines[i].range.upperBound - 1) != 10
    }
    /// The letters of it, which are counted once
    private var spelt: (of: NSAttributedString, out: NSString)?
    override var rims: ViewSpacing { let f = string.length > 0 ? string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont ?? env.words : usual; let more = f.roomOfApp(); return ViewSpacing(all: [.words(size: f.pointSize, leading: f.leading, more: more.up + more.down)]) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        // The first line stands on a whole px, and the others as far from it as they are.
        if id == VerticalAlignment.firstTextBaseline.id || id == VerticalAlignment.lastTextBaseline.id {
            let all = laid(p).lines, k = max(1, env.displayScale)
            guard let one = all.first, let last = all.last else { return nil }
            return (one.baseline * k).rounded() / k + (id == VerticalAlignment.firstTextBaseline.id ? 0 : ((last.baseline - one.baseline) * k - 0.0002).rounded(.up) / k)
        }
        if id == FirstMiddle.self, string.length > 0 { return guide(VerticalAlignment.firstTextBaseline.id, p).map { $0 - ((string.attribute(.font, at: 0, effectiveRange: nil) as? UIFont) ?? env.words).capHeight / 2 } }
        return nil
    }
}

extension Image {
    /// The size that it has by itself.
    func natural(_ e: EnvironmentValues) -> CGSize {
        if symbolName != nil {
            if e.isBlank { let s = e.blankSymbol.room; return CGSize(width: s, height: s) }
            guard let s = sign(e) else { return .zero }
            let all = s.size(e.symbolLook)
            guard stretches else { return all }
            let f = s.free(e.symbolLook)
            return CGSize(width: all.width - f.left - f.right, height: all.height - f.top - f.bottom)
        }
        switch own {
        case .ui(let i): return i.size
        case .pixels(let c, let s): return CGSize(width: CGFloat(c.width) / s, height: CGFloat(c.height) / s)
        case .drawn(let s, _): return s
        case .symbol: return .zero
        case .named: return kept?.size ?? .zero
        }
    }
    /// What of a symbol sticks out at the left and at the right, as a badge does: nothing keeps clear of that.
    func sides(_ e: EnvironmentValues) -> (CGFloat, CGFloat) {
        guard !stretches, !e.isBlank, let s = sign(e) else { return (0, 0) }
        let i = s.insets(e.symbolLook)
        return e.isTurned && s.turns ? (i.right, i.left) : (i.left, i.right)
    }
    private var picture: UIImage? { if case .ui(let i) = own { i } else { kept } }
    var stretches: Bool { looks.contains { $0.0 == "resizable" } || picture?.isStretched == true }
    /// The edges that stay as they are when the rest is stretched: it gets no smaller than those.
    var edges: CGSize {
        if let (c, _) = looks.last(where: { $0.0 == "resizable" })?.1 as? (EdgeInsets, ResizingMode) { return CGSize(width: c.leading + c.trailing, height: c.top + c.bottom) }
        let c = picture?.capInsets ?? .zero
        return CGSize(width: c.left + c.right, height: c.top + c.bottom)
    }
}
final class PictureBox: Box {
    let image: Image
    /// How far from its place it is drawn: in a bar what it is lined up by is in the middle, and not all of it.
    var nudge: CGFloat = 0
    init(_ i: Image, _ n: Node) { image = i; super.init(n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { let s = image.natural(env), (l, t) = image.sides(env); guard image.stretches else { return CGSize(width: s.width - l - t, height: s.height) }; let r = p.replacingUnspecifiedDimensions(by: s), e = image.edges; return CGSize(width: max(r.width, e.width), height: max(r.height, e.height)) }
    /// 3 under one of the body's size and 2 over it; a title's is a third of a point more for each.
    override var rims: ViewSpacing { guard image.symbolName != nil, !image.stretches else { return ViewSpacing() }; let s = env.words.pointSize; return ViewSpacing(all: [.symbol(over: s > 22 ? 3.333 : 2, under: s > 22 ? 4.333 : 3)]) }
    override func guide(_ id: any AlignmentID.Type, _ p: ProposedViewSize) -> CGFloat? {
        guard id == VerticalAlignment.firstTextBaseline.id || id == VerticalAlignment.lastTextBaseline.id || id == FirstMiddle.self else { return nil }
        guard !image.stretches, let s = image.sign(env) else { return nil }
        // A symbol's capital letters are as high as whole px are.
        return size(p).height - s.baseline(env.symbolLook) - (id == FirstMiddle.self ? (UIFont.systemFont(ofSize: env.symbolLook.size).capHeight * 3).rounded() / 6 : 0)
    }
}
