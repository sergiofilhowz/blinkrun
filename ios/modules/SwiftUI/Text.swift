public struct Font: Hashable, Sendable {
    public enum TextStyle: CaseIterable, Hashable, Sendable, Codable {
        case largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2
        /// Whose bold letters are bold, where those of others are only semibold.
        var isLarge: Bool { self == .largeTitle || self == .title || self == .title2 }
        var uiKit: UIFont.TextStyle { switch self { case .largeTitle: .largeTitle; case .title: .title1; case .title2: .title2; case .title3: .title3; case .headline: .headline; case .subheadline: .subheadline; case .body: .body; case .callout: .callout; case .footnote: .footnote; case .caption: .caption1; case .caption2: .caption2 } }
    }
    public struct Weight: Hashable, Sendable { let value: CGFloat; public static let ultraLight = Self(value: -0.8), thin = Self(value: -0.6), light = Self(value: -0.4), regular = Self(value: 0), medium = Self(value: 0.23), semibold = Self(value: 0.3), bold = Self(value: 0.4), heavy = Self(value: 0.56), black = Self(value: 0.62) }
    public struct Width: Hashable, Sendable { public var value: CGFloat; public init(_ v: CGFloat) { value = v }; public static let compressed = Self(-0.3), condensed = Self(-0.2), standard = Self(0), expanded = Self(0.2) }
    public enum Design: Hashable, Sendable { case `default`, serif, rounded, monospaced }
    public enum Leading: Hashable, Sendable { case standard, tight, loose }
    enum Own: Hashable, @unchecked Sendable { case style(TextStyle, Design?, Weight?), system(CGFloat, Weight?, Design?), named(String, CGFloat, TextStyle?), fixed(String, CGFloat), core(CTFont) }
    enum Change: Hashable, Sendable { case weight(Weight), bold, light, design(Design), italic, mono, digits, lowerCaps, upperCaps, leading(Leading), width(Width), size(CGFloat), times(CGFloat) }
    let own: Own
    var changes: [Change] = []
    init(_ o: Own) { own = o }
    public init(_ f: CTFont) { own = .core(f) }
    private func with(_ c: Change, _ on: Bool = true) -> Font { var f = self; if on { f.changes.append(c) } else { f.changes.removeAll { $0 == c } }; return f }
    /// As the one for running words, which it isn't equal to.
    public static let `default` = body.with(.leading(.standard))
    public static let largeTitle = Font(.style(.largeTitle, nil, nil)), title = Font(.style(.title, nil, nil)), title2 = Font(.style(.title2, nil, nil)), title3 = Font(.style(.title3, nil, nil)), headline = Font(.style(.headline, nil, nil)), subheadline = Font(.style(.subheadline, nil, nil)), body = Font(.style(.body, nil, nil)), callout = Font(.style(.callout, nil, nil)), footnote = Font(.style(.footnote, nil, nil)), caption = Font(.style(.caption, nil, nil)), caption2 = Font(.style(.caption2, nil, nil))
    public static func system(_ s: TextStyle, design: Design? = nil, weight: Weight? = nil) -> Font { Font(.style(s, design, weight)) }
    public static func system(size: CGFloat, weight: Weight? = nil, design: Design? = nil) -> Font { Font(.system(size, weight, design)) }
    public static func custom(_ n: String, size: CGFloat) -> Font { Font(.named(n, size, .body)) }
    public static func custom(_ n: String, size: CGFloat, relativeTo s: TextStyle) -> Font { Font(.named(n, size, s)) }
    public static func custom(_ n: String, fixedSize: CGFloat) -> Font { Font(.fixed(n, fixedSize)) }
    public func weight(_ w: Weight) -> Font { with(.weight(w)) }
    func design(_ d: Design) -> Font { with(.design(d)) }
    public func bold() -> Font { with(.bold) }
    public func italic() -> Font { with(.italic) }
    public func monospaced() -> Font { with(.mono) }
    public func monospacedDigit() -> Font { with(.digits) }
    public func smallCaps() -> Font { lowercaseSmallCaps().uppercaseSmallCaps() }
    public func lowercaseSmallCaps() -> Font { with(.lowerCaps) }
    public func uppercaseSmallCaps() -> Font { with(.upperCaps) }
    public func bold(_ on: Bool) -> Font { with(on ? .bold : .light) }
    public func italic(_ on: Bool) -> Font { with(.italic, on) }
    /// Letters that are all as wide as each other stay so, on an iPhone too.
    public func monospaced(_ on: Bool) -> Font { on ? monospaced() : self }
    public func smallCaps(_ on: Bool) -> Font { lowercaseSmallCaps(on).uppercaseSmallCaps(on) }
    public func lowercaseSmallCaps(_ on: Bool) -> Font { with(.lowerCaps, on) }
    public func uppercaseSmallCaps(_ on: Bool) -> Font { with(.upperCaps, on) }
    public func pointSize(_ s: CGFloat) -> Font { with(.size(s)) }
    public func scaled(by k: CGFloat) -> Font { with(.times(k)) }
    public func leading(_ l: Leading) -> Font { with(.leading(l)) }
    public func width(_ w: Width) -> Font { with(.width(w)) }
}

/// Whose words, clock and calendar a text is written in.
struct Whereabouts { var locale = Locale.current, zone = TimeZone.current, calendar = Calendar.current }
extension EnvironmentValues { var whereabouts: Whereabouts { Whereabouts(locale: locale, zone: timeZone, calendar: calendar) } }

/// A value in the words of its style, but always in the language, the zone and the calendar around it: those that the style has of its own don't count.
final class Formed: Equatable, @unchecked Sendable {
    private let write: (Whereabouts?) -> String, number: Between?
    /// As its style has it.
    private(set) lazy var said = write(nil)
    init<F: FormatStyle>(_ v: F.FormatInput, _ format: F) where F.FormatOutput == String { (write, number) = ({ at in (at.map { format.taken(to: $0.locale, $0.zone, $0.calendar) } ?? format).format(v) }, Between.number(v)?.held) }
    init<T>(_ v: T, _ f: NumberFormatter) { (write, number) = ({ at in let f = f.copy() as! NumberFormatter; if let at { f.locale = at.locale }; return f.string(for: v) ?? "\(v)" }, Between.number(v)?.held) }
    static func == (a: Formed, b: Formed) -> Bool { a === b || a.said == b.said }
    func words(_ at: Whereabouts) -> String { write(at) }
    func held(_ at: Whereabouts) -> Between { number.map { .styled(words(at), $0) } ?? .words(words(at)) }
}

public struct LocalizedStringKey: Equatable, ExpressibleByStringInterpolation, @unchecked Sendable {
    /// What a literal is made of: its own words, where marks as in Markdown count, values, where they don't, with their place in the key, and other texts.
    enum Piece: Equatable { case own(String), value(String, Between), text(Text), formed(Formed) }
    public struct StringInterpolation: StringInterpolationProtocol {
        var pieces: [Piece] = []
        public init(literalCapacity: Int, interpolationCount: Int) {}
        private mutating func say(_ s: String) { pieces.append(.value("%@", .words(s))) }
        public mutating func appendLiteral(_ s: String) { if !s.isEmpty { pieces.append(.own(s)) } }
        public mutating func appendInterpolation(_ s: String) { say(s) }
        public mutating func appendInterpolation(_ t: Text) { pieces.append(.text(t)) }
        /// What the colour is called.
        @MainActor public mutating func appendInterpolation(accessibilityName color: Color) {
            // Measured: of the light itself, and not of how it is written, so that `.red` is a dark one.
            let c = color.resolve(in: EnvironmentValues())
            say(_color(CGFloat(c.linearRed), CGFloat(c.linearGreen), CGFloat(c.linearBlue), CGFloat(c.opacity)))
        }
        public mutating func appendInterpolation(_ i: Image) { pieces.append(.text(Text(i))) }
        public mutating func appendInterpolation(_ a: AttributedString) { pieces.append(.text(Text(a))) }
        public mutating func appendInterpolation(_ r: LocalizedStringResource) { pieces.append(.text(Text(r))) }
        public mutating func appendInterpolation(_ d: Date, style: Text.DateStyle) { pieces.append(.text(Text(d, style: style))) }
        public mutating func appendInterpolation(_ r: ClosedRange<Date>) { pieces.append(.text(Text(r))) }
        public mutating func appendInterpolation(_ i: DateInterval) { pieces.append(.text(Text(i))) }
        public mutating func appendInterpolation(timerInterval r: ClosedRange<Date>, pauseTime: Date? = nil, countsDown: Bool = true, showsHours: Bool = true) { pieces.append(.text(Text(timerInterval: r, pauseTime: pauseTime, countsDown: countsDown, showsHours: showsHours))) }
        public mutating func appendInterpolation<T>(_ v: T) { if let n = Between.number(v) { pieces.append(.value(n.mark, n.held)) } else { say("\(v)") } }
        public mutating func appendInterpolation<T>(_ v: T, specifier: String) { if let n = Between.number(v) { pieces.append(.value(specifier, n.held)) } else { say((v as? any CVarArg).map { String(format: specifier, $0) } ?? "\(v)") } }
        public mutating func appendInterpolation<T: NSObject>(_ v: T, formatter: Formatter? = nil) { if let formatter { form(v, formatter) } else { say("\(v)") } }
        public mutating func appendInterpolation<T: ReferenceConvertible>(_ v: T, formatter: Formatter? = nil) { if let formatter { form(v, formatter) } else { say("\(v)") } }
        private mutating func form<T>(_ v: T, _ formatter: Formatter) { if let f = formatter as? NumberFormatter { pieces.append(.formed(Formed(v, f))) } else { say(formatter.string(for: v) ?? "\(v)") } }
        public mutating func appendInterpolation<F: FormatStyle>(_ v: F.FormatInput, format: F) where F.FormatOutput == String { pieces.append(.formed(Formed(v, format))) }
        public mutating func appendInterpolation<F: FormatStyle>(_ v: F.FormatInput, format: F) where F.FormatOutput == AttributedString { pieces.append(.text(Text(format.format(v)))) }
    }
    private let pieces: [Piece]
    /// The texts in it, of which some may go with the clock
    var texts: [Text] { pieces.compactMap { if case .text(let t) = $0 { t } else { nil } } }
    /// Where its words are looked for.
    var table: String?, bundle: Bundle?
    /// One that knows itself where its words are.
    private var resource: LocalizedStringResource?
    private init(pieces p: [Piece]) { pieces = p }
    public init(_ s: String) { self.init(pieces: [.own(s)]) }
    public init(stringLiteral s: String) { self.init(pieces: [.own(s)]) }
    public init(stringInterpolation i: StringInterpolation) { self.init(pieces: i.pieces) }
    init(_ r: LocalizedStringResource) { self.init(r.key); resource = r }
    /// Those with the same words and the same values. To an app two of them that have values never are the same, but for texts.
    func isLike(_ o: Self) -> Bool { pieces == o.pieces && table == o.table && bundle === o.bundle && resource == o.resource }
    public static func == (a: Self, b: Self) -> Bool { a.isLike(b) && a.pieces.allSatisfy { switch $0 { case .own, .text: true; default: false } } }

    /// `%lld files`; a literal with no values is its own key, signs and all.
    private var isPlain: Bool { if pieces.count == 1, case .own = pieces[0] { true } else { false } }
    private var key: String {
        if isPlain, case .own(let s) = pieces[0] { return s }
        return pieces.map { switch $0 { case .own(let s): s.replacingOccurrences(of: "%", with: "%%"); case .value(let mark, _): mark; case .text, .formed: "%@" } }.joined()
    }
    /// The pieces of its translation, or its own if there is none.
    private func told(_ at: Whereabouts) -> [Piece] {
        let l = at.locale
        if var r = resource { r.locale = l; return [.own(String(localized: r))] }
        let b = bundle ?? .main, words = { (p: Piece) in if case .formed(let f) = p { Piece.value("%@", f.held(at)) } else { p } }
        // What a style wrote is put in as it is.
        func apart(_ all: [Piece]) -> [Piece] {
            if all.count < 2 { return all.map(words) }
            let how = Apart(all.map { switch $0 { case .own(let s), .value(_, .words(let s)): s; case .text(let t): t.wrote; default: "" } })
            if how == .nothing { return all.map(words) }
            return all.flatMap { one -> [Piece] in
                switch one {
                case .value(let mark, .words(let s)): [.value(mark, .words(how.holds(s)))]
                case .text(let t) where how == .all || t.wrote.goesLeft: [.own("\u{2068}"), one, .own("\u{2069}")]
                default: [words(one)]
                }
            }
        }
        guard b.hasWords, let found = b.wording(key, table, l), !found.isEmpty else { return apart(pieces) }
        if isPlain { return [.own(found.plain)] }
        let values = pieces.filter { if case .own = $0 { false } else { true } }
        return apart(found.parts(values.map { if case .value(_, let v) = words($0) { v } else { .words("") } }, l).compactMap {
            switch $0 {
            case .own(let s): .own(s)
            case .value(let i, let mark): i >= values.count ? nil : if case .value(_, let v) = values[i] { .value(mark, v) } else { values[i] }
            }
        })
    }
    /// The language that the app says it in, which is that of its hyphens too, whatever its own letters are.
    func language(_ l: Locale) -> String? {
        let b = bundle ?? .main
        guard l.languageCode != Locale.current.languageCode, b.localizations.count > 1 else { return b.preferredLocalizations.first }
        return b.tongue(l)
    }
    func words(_ at: Whereabouts) -> String { inlines(at).map { $0.text?.words ?? $0.said }.joined() }

    /// Words that look alike: 1 bold, 2 italic, 4 code, 8 struck out, added up. Or another text, as it is.
    struct Inline: Equatable { var said = "", look = 0, link: String?, text: Text? }
    func inlines(_ at: Whereabouts) -> [Inline] {
        let all = told(at), l = at.locale
        // Words that can't have a mark of Markdown in them are as they are.
        func isMarked(_ s: String) -> Bool { s.utf8.contains { $0 < 0x80 && ($0 == 0x2A || $0 == 0x5F || $0 == 0x60 || $0 == 0x7E || $0 == 0x5B || $0 == 0x5C || $0 == 0x3C || $0 == 0x26 || $0 == 0x40) } || s.contains("://") || s.contains("www.") }
        guard all.contains(where: { if case .own(let s) = $0 { isMarked(s) } else if case .text = $0 { true } else { false } }) else {
            return [Inline(said: all.map { switch $0 { case .own(let s): s; case .value(let mark, let v): v.said(mark, l); case .text, .formed: "" } }.joined())]
        }
        // A letter that no text has stands for each value and each other text, whose own marks don't count.
        var held: [Piece] = [], words = ""
        for one in all { if case .own(let s) = one { words += s } else { words.unicodeScalars.append(UnicodeScalar(AttributedString.firstPlace + UInt32(held.count))!); held.append(one) } }
        func place(_ u: UnicodeScalar) -> Piece? { let n = Int(u.value) - Int(AttributedString.firstPlace); return held.indices.contains(n) ? held[n] : nil }
        func said(_ s: String) -> String { s.unicodeScalars.reduce(into: "") { if case .value(let mark, let v)? = place($1) { $0 += v.said(mark, l) } else { $0.unicodeScalars.append($1) } } }
        guard var read = try? AttributedString(markdown: words, options: .init(allowsExtendedAttributes: true, interpretedSyntax: .inlineOnlyPreservingWhitespace)) else { return [Inline(said: said(words))] }
        // `^[3 cup](inflect: true)`: words that go with a number, which has to be there to be counted.
        if words.contains("^["), read.runs.contains(where: { $0.inflect != nil }) {
            read = read.filled(held.enumerated().map { n, one in
                if case .value(let mark, let v) = one { .init(v.said(mark, l), v, n) } else { .init(String(UnicodeScalar(AttributedString.firstPlace + UInt32(n))!), .words(""), n) }
            }).inflected((bundle ?? .main).tongue(l))
        }
        var out: [Inline] = []
        for run in read.runs {
            let how = run.inlinePresentationIntent ?? [], link = run.link.map { said($0.absoluteString.removingPercentEncoding ?? $0.absoluteString) == said($0.absoluteString) ? $0.absoluteString : said($0.absoluteString.removingPercentEncoding!) }
            let look = (how.contains(.stronglyEmphasized) ? 1 : 0) | (how.contains(.emphasized) ? 2 : 0) | (how.contains(.code) ? 4 : 0) | (how.contains(.strikethrough) ? 8 : 0)
            func put(_ s: String) { if !s.isEmpty { if let last = out.last, last.text == nil, last.look == look, last.link == link { out[out.count - 1].said += s } else { out.append(Inline(said: s, look: look, link: link)) } } }
            var part = ""
            for u in read.characters[run.range].map({ String($0) }).joined().unicodeScalars {
                switch place(u) {
                case .text(let t)?: put(part); part = ""; out.append(Inline(look: look, link: link, text: t))
                case .value(let mark, let v)?: part += v.said(mark, l)
                default: part.unicodeScalars.append(u)
                }
            }
            put(part)
        }
        return out
    }
}

/// What an app finds that looks into one: its key above all.
extension LocalizedStringKey: CustomReflectable {
    struct FormatArgument { enum Storage { case value(Any, Formatter?), text(Text) }; let storage: Storage }
    public var customMirror: Mirror {
        let all = pieces.compactMap { one -> FormatArgument? in
            switch one {
            case .own: nil
            case .text(let t): FormatArgument(storage: .text(t))
            case .formed(let f): FormatArgument(storage: .value(f.said, nil))
            case .value(_, .words(let s)), .value(_, .styled(let s, _)), .value(_, .told(let s, _)): FormatArgument(storage: .value(s, nil))
            case .value(_, .text(let t, _)): FormatArgument(storage: .value(String(t.characters), nil))
            case .value(_, .whole(let n)): FormatArgument(storage: .value(Int(n), nil))
            case .value(_, .natural(let n)): FormatArgument(storage: .value(UInt(n), nil))
            case .value(_, .real(let d)): FormatArgument(storage: .value(d, nil))
            }
        }
        return Mirror(self, children: ["key": key, "hasFormatting": !all.isEmpty, "arguments": all], displayStyle: .struct)
    }
}

/// Words and what each part of them looks like.
public struct Text: Equatable, Basic, @unchecked Sendable {
    public enum TruncationMode: Sendable { case head, tail, middle }
    public enum Case: Sendable { case uppercase, lowercase }
    public struct DateStyle: Hashable, Sendable, Codable {
        enum Storage: Int, Codable { case time, date, relative, offset, timer }
        let storage: Storage
        var unitConfiguration: Int?
        var own: Int { storage.rawValue }
        public static let time = Self(storage: .time), date = Self(storage: .date), relative = Self(storage: .relative), offset = Self(storage: .offset), timer = Self(storage: .timer)
    }
    public struct LineStyle: Hashable, Sendable { public struct Pattern: Hashable, Sendable { let own: Int; public static let solid = Self(own: 0), dot = Self(own: 1), dash = Self(own: 2), dashDot = Self(own: 3), dashDotDot = Self(own: 4) }; let pattern: Pattern, color: Color?; public init(pattern: Pattern = .solid, color: Color? = nil) { (self.pattern, self.color) = (pattern, color) }; public static let single = Self()
        /// Only one line, as it is or dotted
        public init?(nsUnderlineStyle s: NSUnderlineStyle) { self.init(nsUnderlineStyle: s, color: nil) }
        init?(nsUnderlineStyle s: NSUnderlineStyle, color: UIColor?) { guard s.rawValue & 0xFF == 1, let own = [0, 0x100, 0x200, 0x300, 0x400].firstIndex(of: s.rawValue & ~0xFF) else { return nil }; self.init(pattern: Pattern(own: own), color: color.map { Color($0) }) }
    }
    /// How large letters are beside others.
    public struct Scale: Hashable, Sendable { let isSecond: Bool; public static let `default` = Self(isSecond: false), secondary = Self(isSecond: true) }
    public struct AlignmentStrategy: Hashable, Sendable { let own: Int; public static let `default` = Self(own: 0), layoutBased = Self(own: 1), writingDirectionBased = Self(own: 2) }
    public struct WritingDirectionStrategy: Hashable, Sendable { let own: Int; public static let `default` = contentBased, contentBased = Self(own: 1), layoutBased = Self(own: 2) }
    indirect enum Own { case verbatim(String), key(LocalizedStringKey), formed(Formed), between(Date, Date), attributed(AttributedString), image(Image), live(Live), date(Date, DateStyle), span(ClosedRange<Date>, Date?, Bool, Bool), both(Text, Text) }
    let own: Own
    private(set) var looks: [(name: String, value: Any)] = []
    nonisolated init(_ o: Own) { own = o }
    public nonisolated init(verbatim s: String) { own = .verbatim(s) }
    @_disfavoredOverload public nonisolated init<S: StringProtocol>(_ s: S) { own = .verbatim(String(s)) }
    public nonisolated init(_ k: LocalizedStringKey, tableName: String? = nil, bundle: Bundle? = nil, comment: StaticString? = nil) { var k = k; (k.table, k.bundle) = (tableName, bundle); own = .key(k) }
    @_disfavoredOverload public nonisolated init(_ r: LocalizedStringResource) { own = .key(LocalizedStringKey(r)) }
    @_disfavoredOverload public nonisolated init(_ a: AttributedString) { own = .attributed(a) }
    public nonisolated init(_ i: Image) { own = .image(i) }
    public nonisolated init(_ d: Date, style: DateStyle) { own = .date(d, style) }
    public nonisolated init(_ r: ClosedRange<Date>) { own = .between(r.lowerBound, r.upperBound) }
    public nonisolated init(_ i: DateInterval) { own = .between(i.start, i.end) }
    public nonisolated init(timerInterval r: ClosedRange<Date>, pauseTime: Date? = nil, countsDown: Bool = true, showsHours: Bool = true) { own = .span(r, pauseTime, countsDown, showsHours) }
    public nonisolated init<S: NSObject>(_ v: S, formatter f: Formatter) { own = .key(LocalizedStringKey(stringInterpolation: { var i = LocalizedStringKey.StringInterpolation(literalCapacity: 0, interpolationCount: 1); i.appendInterpolation(v, formatter: f); return i }())) }
    public nonisolated init<S: ReferenceConvertible>(_ v: S, formatter f: Formatter) { self.init(v as! NSObject, formatter: f) }
    public nonisolated init<F: FormatStyle>(_ v: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == String { own = .formed(Formed(v, format)) }
    public nonisolated init<F: FormatStyle>(_ v: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == AttributedString { own = .live(Live(v, format)) }
    nonisolated var words: String { switch own { case .verbatim(let s): s; case .key(let k): k.words(Whereabouts()); case .formed(let f): f.said; case .between(let a, let b): Self.say(a, b, Whereabouts()); case .attributed(let a): String(a.characters); case .image: "\u{FFFC}"; case .live(let l): String(l.say(Date(), Whereabouts()).characters); case .date(let d, _): "\(d)"; case .span(let r, _, _, _): "\(r)"; case .both(let a, let b): a.words + b.words } }
    /// The words that somebody wrote, which aren't those of a date.
    nonisolated var wrote: String { switch own { case .verbatim, .key: words; case .both(let a, let b): a.wrote + b.wrote; default: "" } }
    /// The same words with the same looks, in each of its parts.
    public nonisolated static func == (a: Text, b: Text) -> Bool {
        guard a.looks.map(\.name) == b.looks.map(\.name), alikeAll(a.looks.map(\.value), b.looks.map(\.value)) else { return false }
        switch (a.own, b.own) {
        case (.verbatim(let x), .verbatim(let y)): return x == y
        case (.key(let x), .key(let y)): return x.isLike(y)
        case (.formed(let x), .formed(let y)): return x == y
        case (.between(let x, let y), .between(let z, let w)): return x == z && y == w
        case (.attributed(let x), .attributed(let y)): return x == y
        case (.image(let x), .image(let y)): return x == y
        case (.date(let x, let s), .date(let y, let t)): return x == y && s == t
        case (.live(let x), .live(let y)): return x == y
        case (.span(let x, let p, let d, let h), .span(let y, let q, let e, let i)): return x == y && p == q && d == e && h == i
        case (.both(let x, let y), .both(let z, let w)): return x == z && y == w
        default: return false
        }
    }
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
    public nonisolated func typesettingLanguage(_ l: Locale.Language, isEnabled: Bool = true) -> Text { typesettingLanguage(.explicit(l), isEnabled: isEnabled) }
    public nonisolated func typesettingLanguage(_ l: TypesettingLanguage, isEnabled: Bool = true) -> Text { isEnabled ? look("typesettingLanguage", l) : self }
    public nonisolated func textScale(_ s: Scale, isEnabled: Bool = true) -> Text { isEnabled ? look("textScale", s) : self }
    public nonisolated func textVariant<V: TextVariantPreference>(_ v: V) -> some View { kept("textVariant", v) }
    public nonisolated func tracking(_ k: CGFloat) -> Text { look("tracking", k) }
    public nonisolated func baselineOffset(_ k: CGFloat) -> Text { look("baselineOffset", k) }
    public nonisolated func customAttribute<T: TextAttribute>(_ a: T) -> Text { look("customAttribute", a) }
    public nonisolated func speechSpellsOutCharacters(_ on: Bool = true) -> Text { look("speechSpellsOutCharacters", on) }
    public nonisolated func speechAdjustedPitch(_ by: Double) -> Text { look("speechAdjustedPitch", by) }
    public nonisolated func speechAnnouncementsQueued(_ on: Bool = true) -> Text { look("speechAnnouncementsQueued", on) }
    public nonisolated func speechAlwaysIncludesPunctuation(_ on: Bool = true) -> Text { look("speechAlwaysIncludesPunctuation", on) }
    public nonisolated func speechAdjustedPitch(_ by: Double) -> Text { look("speechAdjustedPitch", by) }
    public nonisolated func speechAnnouncementsQueued(_ on: Bool = true) -> Text { look("speechAnnouncementsQueued", on) }
    public nonisolated func accessibilityHeading(_ l: AccessibilityHeadingLevel) -> Text { look("accessibilityHeading", l) }
    public nonisolated func accessibilityLabel(_ t: Text) -> Text { look("accessibilityLabel", t) }
    public nonisolated func accessibilityLabel(_ k: LocalizedStringKey) -> Text { accessibilityLabel(Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityLabel(_ r: LocalizedStringResource) -> Text { accessibilityLabel(Text(r)) }
    @_disfavoredOverload public nonisolated func accessibilityLabel<S: StringProtocol>(_ s: S) -> Text { accessibilityLabel(Text(s)) }
    public nonisolated func accessibilityHeading(_ l: AccessibilityHeadingLevel) -> Text { look("accessibilityHeading", l) }
    public nonisolated func accessibilityTextContentType(_ t: AccessibilityTextContentType) -> Text { look("accessibilityTextContentType", t) }

}
public struct AccessibilityTextContentType: Sendable { let own: Int; public static let plain = Self(own: 0), console = Self(own: 1), fileSystem = Self(own: 2), messaging = Self(own: 3), narrative = Self(own: 4), sourceCode = Self(own: 5), spreadsheet = Self(own: 6), wordProcessing = Self(own: 7) }

public struct Image: Equatable, Basic, @unchecked Sendable {
    public enum Interpolation: Sendable { case none, low, medium, high }
    public enum ResizingMode: Sendable { case tile, stretch }
    public enum TemplateRenderingMode: Sendable { case template, original }
    /// How much brighter than white a picture may be. The screen of a simulator shows none of it.
    public struct DynamicRange: Hashable, Sendable { let own: Int; public static let standard = Self(own: 0), constrainedHigh = Self(own: 1), high = Self(own: 2) }
    public enum Scale: Sendable { case small, medium, large }
    public enum Orientation: UInt8, CaseIterable, Sendable { case up, upMirrored, down, downMirrored, left, leftMirrored, right, rightMirrored }
    enum Own { case ui(UIImage), named(String, Bundle), symbol(String), pixels(CGImage, CGFloat), drawn(CGSize, (inout GraphicsContext) -> Void) }
    let own: Own
    private(set) var looks: [(String, Any)] = []
    /// What is read of it: its own words, or nothing.
    var label: Text?, silent = false
    public nonisolated init(uiImage: UIImage) { own = .ui(uiImage) }
    public nonisolated init(_ name: String, bundle: Bundle? = nil) { own = .named(name, bundle ?? .main) }
    public nonisolated init(_ name: String, bundle: Bundle? = nil, label: Text) { own = .named(name, bundle ?? .main); self.label = label }
    public nonisolated init(decorative name: String, bundle: Bundle? = nil) { own = .named(name, bundle ?? .main); silent = true }
    public nonisolated init(_ r: ImageResource) { own = .named(r.name, r.bundle) }
    public nonisolated init(_ r: ImageResource, label: Text) { own = .named(r.name, r.bundle); self.label = label }
    public nonisolated init(decorative r: ImageResource) { own = .named(r.name, r.bundle); silent = true }
    /// The picture of an app's catalogue that it names
    nonisolated var kept: UIImage? { if case .named(let n, let b) = own { Catalogue.of(b).picture(n, files: false) } else { nil } }
    nonisolated init(own o: Own) { own = o }
    public nonisolated init(_ c: CGImage, scale: CGFloat, orientation: Orientation = .up, label: Text) { own = Self.turned(c, scale, orientation); self.label = label }
    public nonisolated init(decorative c: CGImage, scale: CGFloat, orientation: Orientation = .up) { own = Self.turned(c, scale, orientation); silent = true }
    private nonisolated static func turned(_ c: CGImage, _ scale: CGFloat, _ o: Orientation) -> Own {
        let way: UIImage.Orientation = switch o { case .up: .up; case .upMirrored: .upMirrored; case .down: .down; case .downMirrored: .downMirrored; case .left: .left; case .leftMirrored: .leftMirrored; case .right: .right; case .rightMirrored: .rightMirrored }
        return o == .up ? .pixels(c, scale) : .ui(UIImage(cgImage: c, scale: scale, orientation: way))
    }
    public nonisolated init(size: CGSize, label: Text? = nil, opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, renderer: @escaping (inout GraphicsContext) -> Void) { own = .drawn(size, renderer); self.label = label }
    public nonisolated static func == (a: Image, b: Image) -> Bool { guard a.looks.map({ $0.0 }) == b.looks.map({ $0.0 }), alikeAll(a.looks.map { $0.1 }, b.looks.map { $0.1 }) else { return false }; return switch (a.own, b.own) { case (.ui(let x), .ui(let y)): x === y; case (.named(let x, let b), .named(let y, let c)): x == y && b === c; case (.symbol(let x), .symbol(let y)): x == y; case (.pixels(let x, _), .pixels(let y, _)): x === y; default: false } }
    nonisolated func look(_ n: String, _ v: Any) -> Image { var i = self; i.looks.append((n, v)); return i }
    public nonisolated func resizable(capInsets: EdgeInsets = EdgeInsets(), resizingMode: ResizingMode = .stretch) -> Image { look("resizable", (capInsets, resizingMode)) }
    public nonisolated func renderingMode(_ m: TemplateRenderingMode?) -> Image { look("renderingMode", m as Any) }
    /// As the row of tabs shows one: as large as it is.
    nonisolated var barred: Image { var i = self; i.looks.removeAll { $0.0 == "resizable" }; return i }
    public nonisolated func interpolation(_ i: Interpolation) -> Image { look("interpolation", i) }
    public nonisolated func allowedDynamicRange(_ r: DynamicRange?) -> Image { self }
    public nonisolated func antialiased(_ on: Bool) -> Image { look("antialiased", on) }
}

public struct TextSelection: Equatable, Hashable, Sendable {
    public enum Indices: Equatable, Hashable, Sendable { case selection(Range<String.Index>), multiSelection(RangeSet<String.Index>); public func hash(into h: inout Hasher) { switch self { case .selection(let r): h.combine(r); case .multiSelection(let s): for r in s.ranges { h.combine(r) } } } }
    public var indices: Indices
    /// Which of two places the caret is at where one stands for both. Nobody chose one.
    public var affinity: TextSelectionAffinity { .automatic }
    public init(range: Range<String.Index>) { indices = .selection(range) }
    public init(insertionPoint i: String.Index) { indices = .selection(i..<i) }
    public init(ranges: RangeSet<String.Index>) { indices = .multiSelection(ranges) }
    public var isInsertion: Bool { if case .selection(let r) = indices { r.isEmpty } else { false } }
}
public protocol TextSelectability { static var allowsSelection: Bool { get } }
public struct EnabledTextSelectability: TextSelectability { public static let allowsSelection = true }
public struct DisabledTextSelectability: TextSelectability { public static let allowsSelection = false }
extension TextSelectability where Self == EnabledTextSelectability { public static var enabled: Self { Self() } }
extension TextSelectability where Self == DisabledTextSelectability { public static var disabled: Self { Self() } }

// MARK: What an attributed text may say of its looks

extension AttributeScopes {
    public struct SwiftUIAttributes: AttributeScope {
        public enum FontAttribute: CodableAttributedStringKey { public typealias Value = Font; public static let name = "SwiftUI.Font" }
        public enum ForegroundColorAttribute: CodableAttributedStringKey { public typealias Value = Color; public static let name = "SwiftUI.ForegroundColor" }
        public enum BackgroundColorAttribute: CodableAttributedStringKey { public typealias Value = Color; public static let name = "SwiftUI.BackgroundColor" }
        public enum StrikethroughStyleAttribute: CodableAttributedStringKey { public typealias Value = Text.LineStyle; public static let name = "SwiftUI.StrikethroughStyle" }
        public enum UnderlineStyleAttribute: CodableAttributedStringKey { public typealias Value = Text.LineStyle; public static let name = "SwiftUI.UnderlineStyle" }
        public enum KerningAttribute: CodableAttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.Kern" }
        public enum TrackingAttribute: CodableAttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.Tracking" }
        public enum BaselineOffsetAttribute: CodableAttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.BaselineOffset" }
        public let font: FontAttribute, foregroundColor: ForegroundColorAttribute, backgroundColor: BackgroundColorAttribute, strikethroughStyle: StrikethroughStyleAttribute, underlineStyle: UnderlineStyleAttribute, kern: KerningAttribute, tracking: TrackingAttribute, baselineOffset: BaselineOffsetAttribute
        public enum AdaptiveImageGlyphAttribute: CodableAttributedStringKey { public typealias Value = AttributedString.AdaptiveImageGlyph; public static let name = "SwiftUI.AdaptiveImageGlyph", inheritedByAddedText = false, runBoundaries: AttributedString.AttributeRunBoundaries? = .character("\u{FFFC}") }
        public let adaptiveImageGlyph: AdaptiveImageGlyphAttribute, lineHeight: CoreTextAttributes.LineHeightAttribute, alignment: CoreTextAttributes.TextAlignmentAttribute
        public let foundation: FoundationAttributes, accessibility: AccessibilityAttributes
    }
    /// What lines and paragraphs are, in names that all of Apple's texts share.
    public enum CoreTextAttributes {
        public enum LineHeightAttribute: AttributedStringKey { public typealias Value = AttributedString.LineHeight; public static let name = "CoreText.LineHeight", runBoundaries: AttributedString.AttributeRunBoundaries? = .paragraph }
        public enum TextAlignmentAttribute: CodableAttributedStringKey { public typealias Value = AttributedString.TextAlignment; public static let name = "CoreText.TextAlignment", runBoundaries: AttributedString.AttributeRunBoundaries? = .paragraph }
    }
    public var swiftUI: SwiftUIAttributes.Type { SwiftUIAttributes.self }
}
/// A font and a colour are no data by themselves.
private func unwritten(_ what: String) -> Never { unready("\(what) of an AttributedString in an archive or JSON") }
extension AttributeScopes.SwiftUIAttributes.FontAttribute {
    public static func encode(_ v: Font, to e: any Encoder) throws { unwritten("a SwiftUI Font") }
    public static func decode(from d: any Decoder) throws -> Font { unwritten("a SwiftUI Font") }
}
extension EncodableAttributedStringKey where Value == Color { public static func encode(_ v: Color, to e: any Encoder) throws { unwritten("a SwiftUI Color") } }
extension DecodableAttributedStringKey where Value == Color { public static func decode(from d: any Decoder) throws -> Color { unwritten("a SwiftUI Color") } }
extension EncodableAttributedStringKey where Value == Text.LineStyle { public static func encode(_ v: Text.LineStyle, to e: any Encoder) throws { unwritten("a Text.LineStyle") } }
extension DecodableAttributedStringKey where Value == Text.LineStyle { public static func decode(from d: any Decoder) throws -> Text.LineStyle { unwritten("a Text.LineStyle") } }
/// The scope that goes over to and from an NSAttributedString by itself: see _LooksOfModule.
final class _Looks: _LooksOfModule { override class var scope: any AttributeScope.Type { AttributeScopes.SwiftUIAttributes.self } }
extension AttributeDynamicLookup { public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.SwiftUIAttributes, T>) -> T { self[T.self] } }

extension AttributedString {
    /// The side that a paragraph stands at, whatever way it is read.
    public enum TextAlignment: Hashable, CaseIterable, Codable, Sendable { case left, right, center }
    /// How far a line is from the next.
    public struct LineHeight: Hashable, Codable, Sendable {
        enum Own: Hashable, Codable, Sendable { case normal, exact(CGFloat), times(CGFloat), lead(CGFloat) }
        let own: Own
        public static let normal = Self(own: .times(1.2)), variable = Self(own: .normal), tight = Self(own: .times(1)), loose = Self(own: .times(1.5))
        @MainActor var pitch: TextLines.Pitch? { switch own { case .normal: nil; case .exact(let p): .exact(p); case .times(let k): .sizes(k, more: 0); case .lead(let more): .sizes(1, more: more) } }
        public static func exact(points: CGFloat) -> Self { Self(own: .exact(points)) }
        public static func multiple(factor: CGFloat) -> Self { Self(own: .times(factor)) }
        public static func leading(increase: CGFloat) -> Self { Self(own: .lead(increase)) }
    }
}
private struct BrightestKey: EnvironmentKey { static let defaultValue: Image.DynamicRange? = nil }
extension EnvironmentValues { public var allowedDynamicRange: Image.DynamicRange? { get { self[BrightestKey.self] } set { self[BrightestKey.self] = newValue } } }
extension View { public nonisolated func allowedDynamicRange(_ r: Image.DynamicRange?) -> some View { environment(\.allowedDynamicRange, r) } }
