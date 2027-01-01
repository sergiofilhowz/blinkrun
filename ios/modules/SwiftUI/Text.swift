public struct Font: Hashable, Sendable {
    public enum TextStyle: CaseIterable, Hashable, Sendable {
        case largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2
        var uiKit: UIFont.TextStyle { switch self { case .largeTitle: .largeTitle; case .title: .title1; case .title2: .title2; case .title3: .title3; case .headline: .headline; case .subheadline: .subheadline; case .body: .body; case .callout: .callout; case .footnote: .footnote; case .caption: .caption1; case .caption2: .caption2 } }
    }
    public struct Weight: Hashable, Sendable { let value: CGFloat; public static let ultraLight = Self(value: -0.8), thin = Self(value: -0.6), light = Self(value: -0.4), regular = Self(value: 0), medium = Self(value: 0.23), semibold = Self(value: 0.3), bold = Self(value: 0.4), heavy = Self(value: 0.56), black = Self(value: 0.62) }
    public struct Width: Hashable, Sendable { public var value: CGFloat; public init(_ v: CGFloat) { value = v }; public static let compressed = Self(-0.3), condensed = Self(-0.2), standard = Self(0), expanded = Self(0.2) }
    public enum Design: Hashable, Sendable { case `default`, serif, rounded, monospaced }
    public enum Leading: Hashable, Sendable { case standard, tight, loose }
    enum Own: Hashable, @unchecked Sendable { case style(TextStyle, Design?, Weight?), system(CGFloat, Weight?, Design?), named(String, CGFloat, TextStyle?), fixed(String, CGFloat), core(CTFont) }
    enum Change: Hashable, Sendable { case weight(Weight), design(Design), italic, mono, digits, caps, lowerCaps, upperCaps, leading(Leading), width(Width) }
    let own: Own
    var changes: [Change] = []
    init(_ o: Own) { own = o }
    public init(_ f: CTFont) { own = .core(f) }
    private func with(_ c: Change) -> Font { var f = self; f.changes.append(c); return f }
    public static let largeTitle = Font(.style(.largeTitle, nil, nil)), title = Font(.style(.title, nil, nil)), title2 = Font(.style(.title2, nil, nil)), title3 = Font(.style(.title3, nil, nil)), headline = Font(.style(.headline, nil, nil)), subheadline = Font(.style(.subheadline, nil, nil)), body = Font(.style(.body, nil, nil)), callout = Font(.style(.callout, nil, nil)), footnote = Font(.style(.footnote, nil, nil)), caption = Font(.style(.caption, nil, nil)), caption2 = Font(.style(.caption2, nil, nil))
    public static func system(_ s: TextStyle, design: Design? = nil, weight: Weight? = nil) -> Font { Font(.style(s, design, weight)) }
    public static func system(size: CGFloat, weight: Weight? = nil, design: Design? = nil) -> Font { Font(.system(size, weight, design)) }
    public static func custom(_ n: String, size: CGFloat) -> Font { Font(.named(n, size, .body)) }
    public static func custom(_ n: String, size: CGFloat, relativeTo s: TextStyle) -> Font { Font(.named(n, size, s)) }
    public static func custom(_ n: String, fixedSize: CGFloat) -> Font { Font(.fixed(n, fixedSize)) }
    public func weight(_ w: Weight) -> Font { with(.weight(w)) }
    func design(_ d: Design) -> Font { with(.design(d)) }
    public func bold() -> Font { with(.weight(.bold)) }
    public func italic() -> Font { with(.italic) }
    public func monospaced() -> Font { with(.mono) }
    public func monospacedDigit() -> Font { with(.digits) }
    public func smallCaps() -> Font { with(.caps) }
    public func lowercaseSmallCaps() -> Font { with(.lowerCaps) }
    public func uppercaseSmallCaps() -> Font { with(.upperCaps) }
    public func leading(_ l: Leading) -> Font { with(.leading(l)) }
    public func width(_ w: Width) -> Font { with(.width(w)) }
}

public struct LocalizedStringKey: Equatable, ExpressibleByStringInterpolation, @unchecked Sendable {
    /// What a literal is made of: its own words, where marks as in Markdown count, values, where they don't, and other texts.
    enum Piece { case own(String), value(String), text(Text) }
    public struct StringInterpolation: StringInterpolationProtocol {
        var pieces: [Piece] = []
        public init(literalCapacity: Int, interpolationCount: Int) {}
        private mutating func say(_ s: String) { pieces.append(.value(s)) }
        public mutating func appendLiteral(_ s: String) { if !s.isEmpty { pieces.append(.own(s)) } }
        public mutating func appendInterpolation(_ s: String) { say(s) }
        public mutating func appendInterpolation(_ t: Text) { pieces.append(.text(t)) }
        public mutating func appendInterpolation(_ i: Image) { pieces.append(.text(Text(i))) }
        public mutating func appendInterpolation<T>(_ v: T) { say("\(v)") }
        public mutating func appendInterpolation<T>(_ v: T, specifier: String) { say((v as? any CVarArg).map { String(format: specifier, $0) } ?? "\(v)") }
        public mutating func appendInterpolation<F: FormatStyle>(_ v: F.FormatInput, format: F) where F.FormatOutput == String { say(format.format(v)) }
    }
    let pieces: [Piece], key: String
    private init(pieces p: [Piece]) { pieces = p; key = Self.inlines(p).map { $0.text?.words ?? $0.said }.joined() }
    public init(_ s: String) { self.init(pieces: [.own(s)]) }
    public init(stringLiteral s: String) { self.init(pieces: [.own(s)]) }
    public init(stringInterpolation i: StringInterpolation) { self.init(pieces: i.pieces) }
    public static func == (a: Self, b: Self) -> Bool { a.key == b.key && a.inlines == b.inlines }

    /// Words that look alike: 1 bold, 2 italic, 4 code, 8 struck out, added up. Or another text, as it is.
    struct Inline: Equatable { var said = "", look = 0, link: String?, text: Text? }
    var inlines: [Inline] { Self.inlines(pieces) }
    private static func inlines(_ all: [Piece]) -> [Inline] {
        let marks: Set<Character> = ["*", "_", "`", "~", "[", "\\"]
        guard all.contains(where: { if case .own(let s) = $0 { s.contains(where: marks.contains) } else if case .text = $0 { true } else { false } }) else {
            return [Inline(said: all.map { switch $0 { case .own(let s), .value(let s): s; case .text: "" } }.joined())]
        }
        // Letter by letter: whether a mark in it counts, and where another text stands in for one.
        var letters: [(c: Character, live: Bool, text: Text?)] = []
        for one in all {
            switch one {
            case .own(let s): for c in s { letters.append((c, true, nil)) }
            case .value(let s): for c in s { letters.append((c, false, nil)) }
            case .text(let t): letters.append(("\u{FFFC}", false, t))
            }
        }
        var out: [Inline] = []
        func put(_ i: Int, _ look: Int, _ link: String?) {
            if let t = letters[i].text { return out.append(Inline(look: look, link: link, text: t)) }
            if let last = out.last, last.text == nil, last.look == look, last.link == link { out[out.count - 1].said.append(letters[i].c) } else { out.append(Inline(said: String(letters[i].c), look: look, link: link)) }
        }
        func run(_ i: Int, _ to: Int) -> Int { var n = 0; while i + n < to, letters[i + n].live, letters[i + n].c == letters[i].c { n += 1 }; return n }
        func read(_ from: Int, _ to: Int, _ look: Int, _ link: String?) {
            var i = from
            while i < to {
                let c = letters[i].c
                guard letters[i].live, marks.contains(c) else { put(i, look, link); i += 1; continue }
                if c == "\\", i + 1 < to, letters[i + 1].live, letters[i + 1].c.isPunctuation || letters[i + 1].c.isSymbol { put(i + 1, look, link); i += 2; continue }
                if c == "`", let end = (i + 1..<to).first(where: { letters[$0].live && letters[$0].c == "`" }) { for k in i + 1..<end { put(k, look | 4, link) }; i = end + 1; continue }
                if c == "[", let mid = (i + 1..<to).first(where: { letters[$0].live && letters[$0].c == "]" }), mid + 1 < to, letters[mid + 1].c == "(", let end = (mid + 2..<to).first(where: { letters[$0].c == ")" }) { read(i + 1, mid, look, String(letters[mid + 2..<end].map(\.c))); i = end + 1; continue }
                if c == "*" || c == "_" || c == "~" {
                    let n = run(i, to), long = min(n, 2), next = i + n, word = i > from && (letters[i - 1].c.isLetter || letters[i - 1].c.isNumber)
                    // It opens before a word, and closes after one, with as many as opened it.
                    if n <= 3, c != "~" || n == 2, next < to, !letters[next].c.isWhitespace, c != "_" || !word {
                        var k = next
                        while k < to {
                            if letters[k].live, letters[k].c == c {
                                let m = run(k, to), after = k + m
                                if m >= n, !letters[k - 1].c.isWhitespace, c != "_" || after >= to || !(letters[after].c.isLetter || letters[after].c.isNumber) { break }
                                k = after
                            } else { k += 1 }
                        }
                        if k < to { read(next, k, look | (c == "~" ? 8 : n == 3 ? 3 : long == 2 ? 1 : 2), link); i = k + n; continue }
                    }
                    for k in i..<i + n { put(k, look, link) }
                    i += n
                    continue
                }
                put(i, look, link)
                i += 1
            }
        }
        read(0, letters.count, 0, nil)
        return out
    }
}

/// Words and what each part of them looks like.
public struct Text: Equatable, Basic, @unchecked Sendable {
    public enum TruncationMode: Sendable { case head, tail, middle }
    public enum Case: Sendable { case uppercase, lowercase }
    public struct DateStyle: Hashable, Sendable { let own: Int; public static let time = Self(own: 0), date = Self(own: 1), relative = Self(own: 2), offset = Self(own: 3), timer = Self(own: 4) }
    public struct LineStyle: Hashable, Sendable { public struct Pattern: Hashable, Sendable { let own: Int; public static let solid = Self(own: 0), dot = Self(own: 1), dash = Self(own: 2), dashDot = Self(own: 3), dashDotDot = Self(own: 4) }; let pattern: Pattern, color: Color?; public init(pattern: Pattern = .solid, color: Color? = nil) { (self.pattern, self.color) = (pattern, color) }; public static let single = Self() }
    indirect enum Own { case verbatim(String), key(LocalizedStringKey), attributed(AttributedString), image(Image), date(Date, DateStyle), span(ClosedRange<Date>, Date?, Bool, Bool), both(Text, Text) }
    let own: Own
    private(set) var looks: [(name: String, value: Any)] = []
    nonisolated init(_ o: Own) { own = o }
    public nonisolated init(verbatim s: String) { own = .verbatim(s) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S) { own = .verbatim(String(s)) }
    public nonisolated init(_ k: LocalizedStringKey, tableName: String? = nil, bundle: Bundle? = nil, comment: StaticString? = nil) { own = .key(k) }
    /// Out of the way of a literal, which is a key.
    @_disfavoredOverload public nonisolated init(_ a: AttributedString) { own = .attributed(a) }
    public nonisolated init(_ i: Image) { own = .image(i) }
    public nonisolated init(_ d: Date, style: DateStyle) { own = .date(d, style) }
    public nonisolated init(timerInterval r: ClosedRange<Date>, pauseTime: Date? = nil, countsDown: Bool = true, showsHours: Bool = true) { own = .span(r, pauseTime, countsDown, showsHours) }
    public nonisolated init<F: FormatStyle>(_ v: F.FormatInput, format: F) where F.FormatOutput == String { own = .verbatim(format.format(v)) }
    nonisolated var words: String { switch own { case .verbatim(let s): s; case .key(let k): k.key; case .attributed(let a): String(a.characters); case .image: "\u{FFFC}"; case .date(let d, _): "\(d)"; case .span(let r, _, _, _): "\(r)"; case .both(let a, let b): a.words + b.words } }
    public nonisolated static func == (a: Text, b: Text) -> Bool { a.words == b.words && a.looks.map(\.name) == b.looks.map(\.name) && zip(a.looks, b.looks).allSatisfy { ($0.value as? AnyHashable) == ($1.value as? AnyHashable) } }
    private nonisolated func look(_ name: String, _ v: Any) -> Text { var t = self; t.looks.append((name, v)); return t }
    public nonisolated static func + (a: Text, b: Text) -> Text { Text(.both(a, b)) }
    public nonisolated func font(_ f: Font?) -> Text { look("font", f as Any) }
    public nonisolated func fontWeight(_ w: Font.Weight?) -> Text { look("fontWeight", w as Any) }
    public nonisolated func fontWidth(_ w: Font.Width?) -> Text { look("fontWidth", w as Any) }
    public nonisolated func fontDesign(_ d: Font.Design?) -> Text { look("fontDesign", d as Any) }
    public nonisolated func foregroundColor(_ c: Color?) -> Text { look("foregroundColor", c as Any) }
    public nonisolated func foregroundStyle<S: ShapeStyle>(_ s: S) -> Text { look("foregroundStyle", s) }
    public nonisolated func bold(_ on: Bool = true) -> Text { look("bold", on) }
    public nonisolated func italic(_ on: Bool = true) -> Text { look("italic", on) }
    public nonisolated func monospaced(_ on: Bool = true) -> Text { look("monospaced", on) }
    public nonisolated func monospacedDigit() -> Text { look("monospacedDigit", true) }
    public nonisolated func strikethrough(_ on: Bool = true, pattern: LineStyle.Pattern = .solid, color: Color? = nil) -> Text { look("strikethrough", [on, pattern, color] as [AnyHashable]) }
    public nonisolated func underline(_ on: Bool = true, pattern: LineStyle.Pattern = .solid, color: Color? = nil) -> Text { look("underline", [on, pattern, color] as [AnyHashable]) }
    public nonisolated func kerning(_ k: CGFloat) -> Text { look("kerning", k) }
    public nonisolated func tracking(_ k: CGFloat) -> Text { look("tracking", k) }
    public nonisolated func baselineOffset(_ k: CGFloat) -> Text { look("baselineOffset", k) }
    public nonisolated func customAttribute<T: TextAttribute>(_ a: T) -> Text { look("customAttribute", a) }
    public nonisolated func speechSpellsOutCharacters(_ on: Bool = true) -> Text { look("speechSpellsOutCharacters", on) }
    public nonisolated func speechAlwaysIncludesPunctuation(_ on: Bool = true) -> Text { look("speechAlwaysIncludesPunctuation", on) }
    public nonisolated func accessibilityLabel(_ t: Text) -> Text { look("accessibilityLabel", t) }
    public nonisolated func accessibilityTextContentType(_ t: AccessibilityTextContentType) -> Text { look("accessibilityTextContentType", t) }

    // MARK: The lines, once laid out
    public struct Layout: RandomAccessCollection, Equatable, @unchecked Sendable {
        public struct CharacterIndex: Comparable, Hashable, Strideable, Sendable { let at: Int; public static func < (a: Self, b: Self) -> Bool { a.at < b.at }; public func distance(to o: Self) -> Int { o.at - at }; public func advanced(by n: Int) -> Self { Self(at: at + n) } }
        public struct TypographicBounds: Equatable, Sendable { public var origin = CGPoint.zero, width: CGFloat = 0, ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0; public init() {}; public var rect: CGRect { CGRect(x: origin.x, y: origin.y - ascent, width: width, height: ascent + descent) } }
        public struct RunSlice: RandomAccessCollection, Equatable { public let run: Run, indices: Range<Int>; public var startIndex: Int { indices.lowerBound }; public var endIndex: Int { indices.upperBound }; public subscript(i: Int) -> RunSlice { RunSlice(run: run, indices: i..<i + 1) }; public subscript(r: Range<Int>) -> RunSlice { RunSlice(run: run, indices: r) }; public var typographicBounds: TypographicBounds { run.typographicBounds }; public var characterIndices: [CharacterIndex] { unready() } }
        public struct Run: RandomAccessCollection, Equatable { public var startIndex: Int { 0 }; public var endIndex: Int { 0 }; public subscript(i: Int) -> RunSlice { RunSlice(run: self, indices: i..<i + 1) }; public subscript(r: Range<Int>) -> RunSlice { RunSlice(run: self, indices: r) }; public subscript<T: TextAttribute>(key: T.Type) -> T? { nil }; public var typographicBounds: TypographicBounds { TypographicBounds() }; public var layoutDirection: LayoutDirection { .leftToRight }; public var characterIndices: [CharacterIndex] { [] } }
        public struct Line: RandomAccessCollection, Equatable { let runs: [Run]; public var origin: CGPoint { .zero }; public var startIndex: Int { 0 }; public var endIndex: Int { runs.count }; public subscript(i: Int) -> Run { runs[i] }; public var typographicBounds: TypographicBounds { TypographicBounds() } }
        let lines: [Line]
        public var startIndex: Int { 0 }
        public var endIndex: Int { lines.count }
        public subscript(i: Int) -> Line { lines[i] }
        public var isTruncated: Bool { false }
    }
    public struct LayoutKey: PreferenceKey { public struct AnchoredLayout: @unchecked Sendable, Equatable { public var origin: Anchor<CGPoint>, layout: Layout }; public static let defaultValue: [AnchoredLayout] = []; public static func reduce(value: inout [AnchoredLayout], nextValue: () -> [AnchoredLayout]) { value += nextValue() } }
}
public protocol TextAttribute {}
public struct TextProxy { public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { unready("the size of a text") } }
public protocol TextRenderer: Animatable { func draw(layout: Text.Layout, in ctx: inout GraphicsContext); func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize; var displayPadding: EdgeInsets { get } }
extension TextRenderer { public func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize { text.sizeThatFits(proposal) }; public var displayPadding: EdgeInsets { EdgeInsets() } }
public struct AccessibilityTextContentType: Sendable { let own: Int; public static let plain = Self(own: 0), console = Self(own: 1), fileSystem = Self(own: 2), messaging = Self(own: 3), narrative = Self(own: 4), sourceCode = Self(own: 5), spreadsheet = Self(own: 6), wordProcessing = Self(own: 7) }

public struct Image: Equatable, Basic, @unchecked Sendable {
    public enum Interpolation: Sendable { case none, low, medium, high }
    public enum ResizingMode: Sendable { case tile, stretch }
    public enum TemplateRenderingMode: Sendable { case template, original }
    public enum Scale: Sendable { case small, medium, large }
    public enum Orientation: UInt8, CaseIterable, Sendable { case up, upMirrored, down, downMirrored, left, leftMirrored, right, rightMirrored }
    enum Own { case ui(UIImage), named(String), symbol(String), pixels(CGImage, CGFloat), drawn(CGSize, (inout GraphicsContext) -> Void) }
    let own: Own
    private(set) var looks: [(String, Any)] = []
    /// What is read of it: its own words, or nothing.
    var label: Text?, silent = false
    public nonisolated init(uiImage: UIImage) { own = .ui(uiImage) }
    public nonisolated init(_ name: String, bundle: Bundle? = nil) { own = .named(name) }
    public nonisolated init(_ name: String, bundle: Bundle? = nil, label: Text) { own = .named(name); self.label = label }
    public nonisolated init(decorative name: String, bundle: Bundle? = nil) { own = .named(name); silent = true }
    public nonisolated init(systemName: String) { own = .symbol(systemName) }
    public nonisolated init(systemName: String, variableValue: Double?) { own = .symbol(systemName) }
    public nonisolated init(_ c: CGImage, scale: CGFloat, orientation: Orientation = .up, label: Text) { own = Self.turned(c, scale, orientation); self.label = label }
    public nonisolated init(decorative c: CGImage, scale: CGFloat, orientation: Orientation = .up) { own = Self.turned(c, scale, orientation); silent = true }
    private nonisolated static func turned(_ c: CGImage, _ scale: CGFloat, _ o: Orientation) -> Own {
        let way: UIImage.Orientation = switch o { case .up: .up; case .upMirrored: .upMirrored; case .down: .down; case .downMirrored: .downMirrored; case .left: .left; case .leftMirrored: .leftMirrored; case .right: .right; case .rightMirrored: .rightMirrored }
        return o == .up ? .pixels(c, scale) : .ui(UIImage(cgImage: c, scale: scale, orientation: way))
    }
    public nonisolated init(size: CGSize, label: Text? = nil, opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, renderer: @escaping (inout GraphicsContext) -> Void) { own = .drawn(size, renderer); self.label = label }
    public nonisolated static func == (a: Image, b: Image) -> Bool { switch (a.own, b.own) { case (.ui(let x), .ui(let y)): x === y; case (.named(let x), .named(let y)), (.symbol(let x), .symbol(let y)): x == y; case (.pixels(let x, _), .pixels(let y, _)): x === y; default: false } }
    private nonisolated func look(_ n: String, _ v: Any) -> Image { var i = self; i.looks.append((n, v)); return i }
    public nonisolated func resizable(capInsets: EdgeInsets = EdgeInsets(), resizingMode: ResizingMode = .stretch) -> Image { look("resizable", (capInsets, resizingMode)) }
    public nonisolated func renderingMode(_ m: TemplateRenderingMode?) -> Image { look("renderingMode", m as Any) }
    public nonisolated func interpolation(_ i: Interpolation) -> Image { look("interpolation", i) }
    public nonisolated func antialiased(_ on: Bool) -> Image { look("antialiased", on) }
    public nonisolated func symbolRenderingMode(_ m: SymbolRenderingMode?) -> Image { look("symbolRenderingMode", m as Any) }
}
public struct SymbolRenderingMode: Sendable { let own: Int; public static let monochrome = Self(own: 0), multicolor = Self(own: 1), hierarchical = Self(own: 2), palette = Self(own: 3) }
public struct SymbolVariants: Hashable, Sendable { let own: Int; public static let none = Self(own: 0), circle = Self(own: 1), square = Self(own: 2), fill = Self(own: 3), slash = Self(own: 4) }

public struct TextSelection: Equatable, Hashable, Sendable {
    public enum Indices: Equatable, Hashable, Sendable { case selection(Range<String.Index>), multiSelection(RangeSet<String.Index>); public func hash(into h: inout Hasher) { switch self { case .selection(let r): h.combine(r); case .multiSelection(let s): for r in s.ranges { h.combine(r) } } } }
    public var indices: Indices
    public init(range: Range<String.Index>) { indices = .selection(range) }
    public init(insertionPoint i: String.Index) { indices = .selection(i..<i) }
    public init(ranges: RangeSet<String.Index>) { indices = .multiSelection(ranges) }
    public var isInsertion: Bool { if case .selection(let r) = indices { r.isEmpty } else { false } }
}
@MainActor @preconcurrency public protocol TextSelectability { static var allowsSelection: Bool { get } }
public struct EnabledTextSelectability: TextSelectability { public static let allowsSelection = true }
public struct DisabledTextSelectability: TextSelectability { public static let allowsSelection = false }
extension TextSelectability where Self == EnabledTextSelectability { public static var enabled: Self { Self() } }
extension TextSelectability where Self == DisabledTextSelectability { public static var disabled: Self { Self() } }

// MARK: What an attributed text may say of its looks

extension AttributeScopes {
    public struct SwiftUIAttributes: AttributeScope {
        public enum FontAttribute: AttributedStringKey { public typealias Value = Font; public static let name = "SwiftUI.Font" }
        public enum ForegroundColorAttribute: AttributedStringKey { public typealias Value = Color; public static let name = "SwiftUI.ForegroundColor" }
        public enum BackgroundColorAttribute: AttributedStringKey { public typealias Value = Color; public static let name = "SwiftUI.BackgroundColor" }
        public enum StrikethroughStyleAttribute: AttributedStringKey { public typealias Value = Text.LineStyle; public static let name = "SwiftUI.StrikethroughStyle" }
        public enum UnderlineStyleAttribute: AttributedStringKey { public typealias Value = Text.LineStyle; public static let name = "SwiftUI.UnderlineStyle" }
        public enum KerningAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.Kern" }
        public enum TrackingAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.Tracking" }
        public enum BaselineOffsetAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.BaselineOffset" }
        public let font: FontAttribute, foregroundColor: ForegroundColorAttribute, backgroundColor: BackgroundColorAttribute, strikethroughStyle: StrikethroughStyleAttribute, underlineStyle: UnderlineStyleAttribute, kern: KerningAttribute, tracking: TrackingAttribute, baselineOffset: BaselineOffsetAttribute
        public let foundation: FoundationAttributes
    }
    public var swiftUI: SwiftUIAttributes.Type { SwiftUIAttributes.self }
}
extension AttributeDynamicLookup { public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.SwiftUIAttributes, T>) -> T { self[T.self] } }

extension AttributedString {
    /// How far a line is from the next.
    public struct LineHeight: Hashable, Sendable {
        enum Own: Hashable, Sendable { case normal, exact(CGFloat), times(CGFloat), lead(CGFloat) }
        let own: Own
        public static let normal = Self(own: .normal), variable = Self(own: .normal), tight = Self(own: .times(1.1)), loose = Self(own: .times(1.6))
        @MainActor var pitch: TextLines.Pitch? { switch own { case .normal: nil; case .exact(let p): .exact(p); case .times(let k): .sizes(k, more: 0); case .lead(let more): .sizes(1, more: more) } }
        public static func exact(points: CGFloat) -> Self { Self(own: .exact(points)) }
        public static func multiple(factor: CGFloat) -> Self { Self(own: .times(factor)) }
        public static func leading(increase: CGFloat) -> Self { Self(own: .lead(increase)) }
    }
}
