// CommonMark as `AttributedString(markdown:)` has it: the marks go, and what they meant stays with the words.

import Regex

extension AttributedString {
    public struct MarkdownParsingOptions: Sendable {
        public enum InterpretedSyntax: Int, Sendable { case full, inlineOnly, inlineOnlyPreservingWhitespace }
        public enum FailurePolicy: Int, Sendable { case throwError, returnPartiallyParsedIfPossible }
        public var allowsExtendedAttributes: Bool, interpretedSyntax: InterpretedSyntax, failurePolicy: FailurePolicy, languageCode: String?, appliesSourcePositionAttributes: Bool
        public init(allowsExtendedAttributes: Bool = false, interpretedSyntax: InterpretedSyntax = .full, failurePolicy: FailurePolicy = .throwError, languageCode: String? = nil, appliesSourcePositionAttributes: Bool = false) { (self.allowsExtendedAttributes, self.interpretedSyntax, self.failurePolicy, self.languageCode, self.appliesSourcePositionAttributes) = (allowsExtendedAttributes, interpretedSyntax, failurePolicy, languageCode, appliesSourcePositionAttributes) }
    }
    public init(markdown s: String, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: s, options: o, baseURL: baseURL, keys: []) }
    /// `keys`: those of a scope, which may have names in the text.
    init(markdown s: String, options o: MarkdownParsingOptions, baseURL: URL?, keys: [any AttributedStringKey.Type], isScoped: Bool = false) throws {
        var m = Markdown(options: o, base: baseURL)
        m.keys = keys
        m.isScoped = isScoped
        let s = s.utf8.contains(0) ? s.replacingOccurrences(of: "\0", with: "\u{fffd}") : s
        self.init()
        if o.interpretedSyntax == .full {
            m.source = s.split(omittingEmptySubsequences: false) { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }.map(String.init)
            m.blocks(m.source, nil, Array(m.source.indices))
        } else {
            // The marks of blocks and the ends of lines are words like others.
            var all = s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            if all.contains("]:") { (all, m.links, _) = Markdown.definitions(all, first: true) }
            m.words(all, nil, [])
        }
        if let e = m.wrong, o.failurePolicy == .throwError { throw e }
        self = m.out
        if let l = o.languageCode { self[AttributeScopes.FoundationAttributes.LanguageIdentifierAttribute.self] = l }
    }
    public init(markdown d: Data, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: String(decoding: d, as: UTF8.self), options: o, baseURL: baseURL) }
    public init(contentsOf u: URL, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: try Data(contentsOf: u), options: o, baseURL: baseURL) }
}
private extension String { var trimmed: Substring { var s = self[...]; while let c = s.first, c.isWhitespace { s.removeFirst() }; while let c = s.last, c.isWhitespace { s.removeLast() }; return s } }

private extension PresentationIntent { func delimiter(_ all: [Int: Character]) -> Character? { for c in components { if let d = all[c.identity] { return d } }; return nil } }
extension NSAttributedString {
    public convenience init(markdown s: String, options o: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { self.init(try AttributedString(markdown: s, options: o, baseURL: baseURL)) }
    public convenience init(markdown d: Data, options o: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { self.init(try AttributedString(markdown: d, options: o, baseURL: baseURL)) }
}

/// What a name between & and ; stands for.
@_spi(Modules) public enum CharacterNames { public static func named(_ s: String) -> String? { Markdown.entity(s) } }
struct Markdown {
    let options: AttributedString.MarkdownParsingOptions, base: URL?
    var keys: [any AttributedStringKey.Type] = [], isScoped = false
    var out = AttributedString(), links: [String: (to: String, title: String?)] = [:]
    /// The lines as they were given, for who asks where something stood
    fileprivate var source: [String] = []
    /// What was wrong first with what stands for an attribute
    fileprivate var wrong: (any Error)?
    private var last = 0
    /// What each item of a list, by its number, was marked with.
    private var delimiters: [Int: Character] = [:]
    init(options: AttributedString.MarkdownParsingOptions, base: URL?) { (self.options, self.base) = (options, base) }

    // MARK: Blocks

    private mutating func intent(_ k: PresentationIntent.Kind, _ parent: PresentationIntent?) -> PresentationIntent { last += 1; return PresentationIntent(k, identity: last, parent: parent) }
    private static func indent(_ s: String) -> Int { var n = 0; for c in s.utf8 { if c == 32 { n += 1 } else if c == 9 { n += 4 - n % 4 } else { break } }; return n }
    private static func drop(_ s: String, _ n: Int) -> String { var k = 0, i = s.utf8.startIndex; while k < n, i < s.utf8.endIndex, s.utf8[i] == 32 || s.utf8[i] == 9 { k += s.utf8[i] == 9 ? 4 - k % 4 : 1; i = s.utf8.index(after: i) }; return String(repeating: " ", count: max(0, k - n)) + s[i...] }
    /// `- `, `* `, `3. `: which mark, its number, and how wide it is with the space after it.
    private static func item(_ s: String) -> (mark: UInt8, number: Int, width: Int)? {
        let b = Array(s.utf8), lead = indent(s)
        guard lead < 4, let from = b.firstIndex(where: { $0 != 32 && $0 != 9 }) else { return nil }
        var i = from, n = 0
        if b[i] == 45 || b[i] == 42 || b[i] == 43 { i += 1 } else {
            while i < b.count, i - from < 9, b[i] >= 48, b[i] <= 57 { n = n * 10 + Int(b[i] - 48); i += 1 }
            guard i > from, i < b.count, b[i] == 46 || b[i] == 41 else { return nil }
            i += 1
        }
        let mark = b[i - 1]
        if i == b.count { return (mark, n, lead + i - from + 1) }
        guard b[i] == 32 || b[i] == 9 else { return nil }
        let space = indent(String(decoding: b[i...], as: UTF8.self))
        return (mark, n, lead + i - from + (space > 4 || i + space >= b.count ? 1 : space))
    }
    private static func isRule(_ s: String) -> Bool { let t = s.utf8.filter { $0 != 32 && $0 != 9 }; return indent(s) < 4 && t.count >= 3 && [42, 45, 95].contains(t[0]) && t.allSatisfy { $0 == t[0] } }
    private static func fence(_ s: String) -> (UInt8, Int, String)? {
        let t = Array(s.trimmed.utf8)
        guard indent(s) < 4, let c = t.first, c == 96 || c == 126 else { return nil }
        let n = t.prefix { $0 == c }.count, rest = String(decoding: t[n...], as: UTF8.self)
        return n < 3 || c == 96 && rest.contains("`") ? nil : (c, n, String(rest.trimmed))
    }
    private static func heading(_ s: String) -> (Int, String)? {
        let t = s.trimmed, n = t.prefix { $0 == "#" }.count
        guard indent(s) < 4, n > 0, n < 7, t.dropFirst(n).first.map({ $0.isWhitespace }) ?? true else { return nil }
        var rest = String(t.dropFirst(n)).trimmed
        let end = rest.reversed().prefix { $0 == "#" }.count
        if end > 0, rest.dropLast(end).last.map({ $0.isWhitespace }) ?? true { rest = String(rest.dropLast(end)).trimmed }
        return (n, String(rest))
    }
    private static func cells(_ s: String) -> [String] {
        var all: [String] = [], now = "", skip = false
        for c in s.trimmed { if skip { if c != "|" { now.append("\\") }; now.append(c); skip = false; continue }; if c == "\\" { skip = true } else if c == "|" { all.append(String(now.trimmed)); now = "" } else { now.append(c) } }
        if skip { now.append("\\") }
        all.append(String(now.trimmed))
        if s.trimmed.hasPrefix("|") { all.removeFirst() }
        if s.trimmed.hasSuffix("|"), !all.isEmpty { all.removeLast() }
        return all
    }
    private static func columns(_ s: String) -> [PresentationIntent.TableColumn]? {
        guard s.contains("-"), s.contains("|"), s.allSatisfy({ "|-: \t".contains($0) }) else { return nil }
        let all = cells(s)
        guard !all.isEmpty, all.allSatisfy({ $0.contains("-") }) else { return nil }
        return all.map { .init(alignment: $0.hasSuffix(":") ? $0.hasPrefix(":") ? .center : .right : .left) }
    }
    /// `[name]: address "title"` at the start of a paragraph.
    /// Last, which lines are left. `first`: only those that the text begins with.
    static func definitions(_ s: String, first: Bool = false) -> (String, [String: (to: String, title: String?)], [Int]) {
        var all: [String: (to: String, title: String?)] = [:], left: [Substring] = [], rows: [Int] = [], fresh = true, fenced = false
        for (i, l) in s.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            if l.contains("```") || l.contains("~~~") { fenced.toggle() }
            if fresh, !fenced, l.contains("]:"), let (name, to, title) = definition(l) { if all[name] == nil { all[name] = (to, title) }; continue }
            fresh = !first && l.allSatisfy { $0.isWhitespace || $0 == ">" }
            left.append(l); rows.append(i)
        }
        return (left.joined(separator: "\n"), all, rows)
    }
    private static func name(_ s: String) -> String { s.split { $0.isWhitespace }.joined(separator: " ").lowercased() }
    private static func definition(_ l: Substring) -> (String, String, String?)? {
        let u = Array(l.unicodeScalars), from = u.prefix { $0 == " " }.count
        guard from < 4, from < u.count, u[from] == "[", let k = close(u, from + 1, u.count), k > from + 1, k + 1 < u.count, u[k + 1] == ":" else { return nil }
        var i = k + 2
        while i < u.count, u[i] == " " || u[i] == "\t" { i += 1 }
        guard let to = address(u, &i, u.count), !to.isEmpty else { return nil }
        let space = i
        while i < u.count, u[i] == " " || u[i] == "\t" { i += 1 }
        let title = i > space ? title(u, &i, u.count) : nil
        guard i == u.count else { return nil }
        return (name(String(String.UnicodeScalarView(u[(from + 1)..<k]))), to, title)
    }
    /// The start of a block of HTML: what ends it, or nothing when an empty line does.
    private static func html(_ s: String, inText: Bool) -> String?? {
        let t = s.trimmed
        guard indent(s) < 4, t.first == "<" else { return nil }
        let low = t.lowercased()
        for n in ["script", "pre", "style", "textarea"] where low.hasPrefix("<" + n) { let c = low.dropFirst(n.count + 1).first; if c.map({ $0 == ">" || $0.isWhitespace }) ?? true { return .some("</" + n + ">") } }
        if low.hasPrefix("<!--") { return .some("-->") }
        if low.hasPrefix("<?") { return .some("?>") }
        if low.hasPrefix("<![cdata[") { return .some("]]>") }
        if low.hasPrefix("<!"), let c = low.dropFirst(2).first, c.isASCII, c.isLetter { return .some(">") }
        let rest = low.dropFirst(low.hasPrefix("</") ? 2 : 1), word = rest.prefix { $0.isASCII && ($0.isLetter || $0.isNumber) }, next = rest.dropFirst(word.count)
        if !word.isEmpty, next.isEmpty || next.first!.isWhitespace || next.first == ">" || next.hasPrefix("/>"), blockNames.contains(" \(word) ") { return .some(nil) }
        let u = Array(t.unicodeScalars)
        if !inText, u.count > 1, u[1] == "/" || u[1].properties.isAlphabetic, let k = tag(u, 0, u.count), k == u.count { return .some(nil) }
        return nil
    }
    private static let blockNames = " address article aside base basefont blockquote body caption center col colgroup dd details dialog dir div dl dt fieldset figcaption figure footer form frame frameset h1 h2 h3 h4 h5 h6 head header hr html iframe legend li link main menu menuitem nav noframes ol optgroup option p param section source summary table tbody td tfoot th thead title tr track ul "
    /// Where a tag, a comment or the like that starts here ends.
    private static func tag(_ u: [Unicode.Scalar], _ from: Int, _ end: Int) -> Int? {
        func has(_ s: String, _ i: Int) -> Bool { let k = Array(s.unicodeScalars); return i + k.count <= end && Array(u[i..<i + k.count]) == k }
        func after(_ s: String, _ i: Int) -> Int? { var i = i; while i < end { if has(s, i) { return i + s.unicodeScalars.count }; i += 1 }; return nil }
        func space(_ i: inout Int) -> Bool { let a = i; while i < end, u[i] == " " || u[i] == "\t" || u[i] == "\n" { i += 1 }; return i > a }
        func letter(_ i: Int) -> Bool { i < end && u[i].value < 128 && u[i].properties.isAlphabetic }
        func digit(_ i: Int) -> Bool { i < end && u[i].value >= 48 && u[i].value <= 57 }
        var i = from + 1
        guard i < end else { return nil }
        if has("!--", i) { return after("-->", i + 1) }
        if u[i] == "?" { return after("?>", i + 1) }
        if has("![CDATA[", i) { return after("]]>", i + 8) }
        if u[i] == "!" { return letter(i + 1) ? after(">", i + 1) : nil }
        let closing = u[i] == "/"
        if closing { i += 1 }
        guard letter(i) else { return nil }
        while letter(i) || digit(i) || i < end && u[i] == "-" { i += 1 }
        while true {
            let spaced = space(&i)
            guard i < end else { return nil }
            if u[i] == ">" { return i + 1 }
            if closing { return nil }
            if u[i] == "/" { return i + 1 < end && u[i + 1] == ">" ? i + 2 : nil }
            guard spaced, letter(i) || u[i] == "_" || u[i] == ":" else { return nil }
            while letter(i) || digit(i) || i < end && "_.:-".unicodeScalars.contains(u[i]) { i += 1 }
            var k = i
            _ = space(&k)
            guard k < end, u[k] == "=" else { continue }
            k += 1
            _ = space(&k)
            guard k < end else { return nil }
            if u[k] == "\"" || u[k] == "'" { guard let z = u[(k + 1)..<end].firstIndex(of: u[k]) else { return nil }; i = z + 1 } else {
                let a = k
                while k < end, !u[k].properties.isWhitespace, !"\"'=<>`".unicodeScalars.contains(u[k]) { k += 1 }
                guard k > a else { return nil }
                i = k
            }
        }
    }
    /// Whether the last of these lines is in a paragraph, which a line that isn't marked as they are would go on with.
    private static func isOpen(_ lines: [String]) -> Bool {
        var mark: (UInt8, Int)?, text = false
        for l in lines {
            var s = l
            if let (c, n) = mark { if let f = fence(s), f.0 == c, f.1 >= n, f.2.isEmpty { mark = nil }; continue }
            while true { if indent(s) < 4, s.trimmed.hasPrefix(">") { s = String(s.trimmed.dropFirst()); text = false } else if let one = item(s), !isRule(s) { s = String(decoding: Array(s.utf8).dropFirst(one.width), as: UTF8.self); text = false } else { break } }
            if let f = fence(s) { mark = (f.0, f.1); text = false } else if s.allSatisfy({ $0.isWhitespace }) || heading(s) != nil || isRule(s) { text = false } else if text || indent(s) < 4 { text = html(s, inText: text) == nil }
        }
        return mark == nil && text
    }

    /// `at`: which line of the source each one is.
    fileprivate mutating func blocks(_ given: [String], _ parent: PresentationIntent?, _ at: [Int]) {
        var lines = given, at = at
        if parent == nil, given.contains(where: { $0.contains("]:") }) { let d = Markdown.definitions(given.joined(separator: "\n")); links.merge(d.1) { a, _ in a }; if !d.1.isEmpty { lines = d.0.split(separator: "\n", omittingEmptySubsequences: false).map(String.init); at = d.2.map { at[$0] } } }
        var i = 0, text: [String] = [], rows: [Int] = []
        func isBlank(_ s: String) -> Bool { s.allSatisfy { $0.isWhitespace } }
        func starts(_ s: String) -> Bool { Markdown.item(s) != nil || Markdown.fence(s) != nil || Markdown.heading(s) != nil || Markdown.isRule(s) || Markdown.html(s, inText: true) != nil || Markdown.indent(s) < 4 && s.trimmed.hasPrefix(">") }
        func flush(_ m: inout Markdown) { if !text.isEmpty { let t = text, r = rows; (text, rows) = ([], []); m.words(t.joined(separator: "\n"), m.intent(.paragraph, parent), zip(t, r).map { m.place($0, $1) }) } }
        /// All of the lines of a block, from where the first one's words begin
        func whole(_ first: Int, _ words: String, _ m: Markdown) -> AttributedString.MarkdownSourcePosition? {
            guard m.options.appliesSourcePositionAttributes else { return nil }
            let from = m.place(words, at[first]), to = at[min(i, lines.count) - 1]
            return .init(startLine: from.line, startColumn: from.column, endLine: to + 1, endColumn: m.source[to].utf8.count)
        }
        while i < lines.count {
            let l = lines[i]
            if isBlank(l) { flush(&self); i += 1; continue }
            if text.isEmpty, Markdown.indent(l) >= 4 {
                var code: [String] = []
                let first = i
                while i < lines.count, isBlank(lines[i]) || Markdown.indent(lines[i]) >= 4 { code.append(Markdown.drop(lines[i], 4)); i += 1 }
                while let c = code.last, isBlank(c) { code.removeLast(); i -= 1 }
                plain(code.joined(separator: "\n") + "\n", intent(.codeBlock(languageHint: nil), parent), whole(first, code[0], self))
                continue
            }
            if let (c, n, hint) = Markdown.fence(l) {
                flush(&self)
                var code: [String] = []
                let by = Markdown.indent(l), first = i
                i += 1
                while i < lines.count { if let f = Markdown.fence(lines[i]), f.0 == c, f.1 >= n, f.2.isEmpty { break }; code.append(Markdown.drop(lines[i], by)); i += 1 }
                i += 1
                plain(code.isEmpty ? "" : code.joined(separator: "\n") + "\n", intent(.codeBlock(languageHint: hint.isEmpty ? nil : hint), parent), whole(first, Markdown.drop(l, by), self))
                continue
            }
            if let (n, t) = Markdown.heading(l) { flush(&self); words(t, intent(.header(level: n), parent), [place(t, at[i], after: place(l, at[i]).column - 1 + Markdown.indent(l) + n)]); i += 1; continue }
            if !text.isEmpty, Markdown.indent(l) < 4, case let t = l.trimmed, t.allSatisfy({ $0 == "=" }) || t.allSatisfy({ $0 == "-" }) { let t2 = text, r = rows; (text, rows) = ([], []); words(t2.joined(separator: "\n"), intent(.header(level: t.first == "=" ? 1 : 2), parent), zip(t2, r).map { place($0, $1) }); i += 1; continue }
            if Markdown.isRule(l) { flush(&self); plain("⸻", intent(.thematicBreak, parent)); i += 1; continue }
            if let ends = Markdown.html(l, inText: !text.isEmpty) {
                flush(&self)
                var all: [String] = []
                let first = i
                while i < lines.count { if let e = ends { all.append(lines[i]); i += 1; if lines[i - 1].lowercased().contains(e) { break } } else { if isBlank(lines[i]) { break }; all.append(lines[i]); i += 1 } }
                add(all.joined(separator: "\n") + "\n", Look(intent: .blockHTML, block: parent, at: whole(first, l, self)))
                continue
            }
            if Markdown.indent(l) < 4, l.trimmed.hasPrefix(">") {
                flush(&self)
                var inner: [String] = []
                let first = i
                while i < lines.count, !isBlank(lines[i]) {
                    let t = lines[i].trimmed
                    if t.hasPrefix(">") { inner.append(String(t.dropFirst().first == " " ? t.dropFirst(2) : t.dropFirst())) } else if Markdown.item(lines[i]) != nil || Markdown.fence(lines[i]) != nil || Markdown.heading(lines[i]) != nil || Markdown.isRule(lines[i]) || !Markdown.isOpen(inner) { break } else { inner.append(lines[i]) }
                    i += 1
                }
                blocks(inner, intent(.blockQuote, parent), Array(at[first..<i]))
                continue
            }
            if let first = Markdown.item(l), text.isEmpty || (first.mark != 46 && first.mark != 41 || first.number == 1) && !isBlank(Markdown.drop(l, first.width)) {
                flush(&self)
                let ordered = first.mark == 46 || first.mark == 41, all = intent(ordered ? .orderedList : .unorderedList, parent)
                var n = ordered ? first.number : 1
                while i < lines.count, let one = Markdown.item(lines[i]), one.mark == first.mark, !Markdown.isRule(lines[i]) {
                    var inner = [String(lines[i].utf8.count <= one.width ? "" : String(decoding: Array(lines[i].utf8)[min(one.width, lines[i].utf8.count)...], as: UTF8.self))]
                    let first = i
                    i += 1
                    while i < lines.count {
                        if isBlank(lines[i]) { guard inner.count > 1 || !isBlank(inner[0]), i + 1 < lines.count, isBlank(lines[i + 1]) || Markdown.indent(lines[i + 1]) >= one.width else { break }; inner.append(""); i += 1; continue }
                        if Markdown.indent(lines[i]) >= one.width { inner.append(Markdown.drop(lines[i], one.width)); i += 1; continue }
                        // A line that goes on with the words of the item, without being set in.
                        if !Markdown.isOpen(inner) || Markdown.item(lines[i]) != nil || Markdown.fence(lines[i]) != nil || Markdown.heading(lines[i]) != nil || Markdown.isRule(lines[i]) || lines[i].trimmed.hasPrefix(">") { break }
                        inner.append(lines[i]); i += 1
                    }
                    let block = intent(.listItem(ordinal: n), all)
                    delimiters[last] = Character(Unicode.Scalar(one.mark))
                    blocks(inner, block, Array(at[first..<first + inner.count]))
                    n += 1
                    while i < lines.count, isBlank(lines[i]) { guard i + 1 < lines.count else { break }; i += 1 }
                }
                continue
            }
            if text.isEmpty, l.contains("|"), i + 1 < lines.count, let cols = Markdown.columns(lines[i + 1]), Markdown.cells(l).count == cols.count {
                let all = intent(.table(columns: cols), parent)
                func row(_ m: inout Markdown, _ line: Int, _ k: PresentationIntent.Kind) {
                    let r = m.intent(k, all), c = Markdown.cells(lines[line])
                    var after = m.place(lines[line], at[line]).column - 1
                    for n in 0..<cols.count {
                        let cell = m.intent(.tableCell(columnIndex: n), r)
                        if n < c.count { let p = m.place(c[n], at[line], after: after); after = p.column - 1 + c[n].utf8.count; m.words(c[n], cell, [p]) }
                    }
                }
                row(&self, i, .tableHeaderRow)
                i += 2
                var n = 1
                while i < lines.count, !isBlank(lines[i]), !starts(lines[i]) { row(&self, i, .tableRow(rowIndex: n)); n += 1; i += 1 }
                continue
            }
            text.append(String(l.drop { $0 == " " || $0 == "\t" })); rows.append(at[i]); i += 1
        }
        flush(&self)
    }

    // MARK: Words

    /// Where some words begin: their line, from 1, and how many bytes of it are before them, and one
    private struct Place { var line: Int, column: Int }
    /// Of words that end a line, or that come somewhere after so many bytes of it. Nobody looks when nobody asks.
    private func place(_ s: String, _ line: Int, after: Int? = nil) -> Place {
        guard options.appliesSourcePositionAttributes else { return Place(line: 1, column: 1) }
        let all = source[line].utf8, want = Array(s.utf8)
        guard let after else { return Place(line: line + 1, column: all.suffix(want.count).elementsEqual(want) ? all.count - want.count + 1 : all.prefix { $0 == 32 || $0 == 9 }.count + 1) }
        var i = after
        let bytes = Array(all)
        while i + want.count <= bytes.count { if bytes[i..<i + want.count].elementsEqual(want) { return Place(line: line + 1, column: i + 1) }; i += 1 }
        return Place(line: line + 1, column: min(after, bytes.count) + 1)
    }
    /// Of a text that is being read: how many lines and bytes are before each of its characters
    private var starts: [Place] = [], scalars: [Unicode.Scalar] = []
    private func position(_ s: Span) -> AttributedString.MarkdownSourcePosition? {
        guard !starts.isEmpty, s.from < s.to else { return nil }
        let a = starts[s.from], z = starts[s.to - 1]
        return .init(startLine: a.line, startColumn: a.column - (s.isBare ? 1 : 0), endLine: z.line, endColumn: z.column + UTF8.width(scalars[s.to - 1]) - 1)
    }
    /// Which characters of it some words are. `isBare`: an address without `<` and `>`, which Apple's says to begin a place before it does.
    private struct Span { var from: Int, to: Int, isBare = false }

    private struct Look { var intent: InlinePresentationIntent = [], link: URL?, image: URL?, title: String?, block: PresentationIntent?, marked: [String] = [], at: AttributedString.MarkdownSourcePosition? }
    private mutating func add(_ s: String, _ l: Look) {
        guard !s.isEmpty else { return }
        var c = AttributeContainer()
        if !l.intent.isEmpty { c[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = l.intent }
        if let u = l.link { c[AttributeScopes.FoundationAttributes.LinkAttribute.self] = u }
        if let u = l.image { c[AttributeScopes.FoundationAttributes.ImageURLAttribute.self] = u }
        if let t = l.title { c[AttributeScopes.FoundationAttributes.AlternateDescriptionAttribute.self] = t }
        if let d = l.block?.delimiter(delimiters) { c[AttributeScopes.FoundationAttributes.ListItemDelimiterAttribute.self] = d }
        if let b = l.block { c[AttributeScopes.FoundationAttributes.PresentationIntentAttribute.self] = b }
        for m in l.marked { Grammar.looks(m, &c); do { try MarkedLooks.looks(m, keys, &c) } catch { wrong = wrong ?? error } }
        if let p = l.at { c[AttributeScopes.FoundationAttributes.MarkdownSourcePositionAttribute.self] = p }
        out.append(AttributedString(s, attributes: c))
    }
    private mutating func plain(_ s: String, _ b: PresentationIntent?, _ at: AttributedString.MarkdownSourcePosition? = nil) { add(s, Look(block: b, at: at)) }

    private indirect enum Piece {
        case text(String, Span), code(String, Span), html(String, Span), soft, hard
        case link([Piece], String, String?), image([Piece], String, String?), marks(UInt32, Int, opens: Bool, closes: Bool, at: Int), styled([Piece], InlinePresentationIntent), marked([Piece], String)
    }
    /// `at`: where each of its lines began; without them it is one line. Apple's has all of them begin as far in as the first one does.
    private mutating func words(_ s: String, _ b: PresentationIntent?, _ at: [Place]) {
        let u = Array(s.unicodeScalars)
        if options.appliesSourcePositionAttributes {
            scalars = u
            starts = []
            var now = at.first ?? Place(line: 1, column: 1), n = 0
            for c in u { starts.append(now); if c == "\n", n + 1 < at.count { n += 1; now = Place(line: at[n].line, column: at[0].column) } else { now.column += UTF8.width(c) } }
        }
        var i = 0, l = Look(block: b)
        write(Markdown.paired(inline(u, &i, u.count, inLink: false)), &l)
    }
    private mutating func write(_ all: [Piece], _ l: inout Look) {
        var plain = "", from: Span?
        /// Words and marks that stayed words are one.
        func flush(_ m: inout Markdown) { if let s = from { var n = l; n.at = m.position(s); m.add(plain, n); (plain, from) = ("", nil) } }
        func more(_ s: String, _ a: Span) { plain += s; from = Span(from: from?.from ?? a.from, to: a.to) }
        for p in all {
            switch p {
            case let .text(s, a): more(s, a); continue
            case let .marks(c, k, _, _, at): more(String(repeating: Character(Unicode.Scalar(c)!), count: k), Span(from: at, to: at + k)); continue
            default: flush(&self)
            }
            var n = l
            switch p {
            case .text, .marks: break
            case let .code(s, a): n.intent.insert(.code); n.at = position(a); add(s, n)
            case let .html(s, a): n.intent.insert(.inlineHTML); n.at = position(a); add(s, n)
            case .soft: n.intent.insert(.softBreak); add(" ", n)
            case .hard: n.intent.insert(.lineBreak); add("\n", n)
            case let .link(inner, to, title): n.link = to.isEmpty ? nil : URL(string: to, relativeTo: base); n.title = title; n.at = Markdown.span(inner).flatMap(position); add(Markdown.bare(inner), n)
            case let .image(inner, to, title): n.image = to.isEmpty ? nil : URL(string: to, relativeTo: base); n.title = title; n.at = Markdown.span(inner).flatMap(position); let s = Markdown.bare(inner); add(s.isEmpty ? "\u{fffc}" : s, n)
            // A look inside of the same look ends both.
            case let .marked(inner, with): l.marked.append(with); write(inner, &l); l.marked.removeLast()
            case let .styled(inner, i): l.intent.formUnion(i); write(inner, &l); l.intent.subtract(i)
            }
        }
        flush(&self)
    }
    /// The words alone: a link and an image have one look all through.
    private static func bare(_ all: [Piece]) -> String {
        all.reduce(into: "") { out, p in
            switch p {
            case let .text(s, _), let .code(s, _), let .html(s, _): out += s
            case .soft, .hard: break
            case let .link(inner, _, _), let .image(inner, _, _), let .styled(inner, _), let .marked(inner, _): out += bare(inner)
            case let .marks(c, k, _, _, _): out += String(repeating: Character(Unicode.Scalar(c)!), count: k)
            }
        }
    }
    /// From the first to the last of them
    private static func span(_ all: [Piece]) -> Span? {
        all.reduce(nil) { (out: Span?, p) in
            let s: Span? = switch p {
            case let .text(_, a), let .code(_, a), let .html(_, a): a
            case .soft, .hard: nil
            case let .link(inner, _, _), let .image(inner, _, _), let .styled(inner, _), let .marked(inner, _): span(inner)
            case let .marks(_, k, _, _, at): Span(from: at, to: at + k)
            }
            guard let s else { return out }
            return Span(from: out?.from ?? s.from, to: s.to, isBare: out?.isBare ?? s.isBare)
        }
    }
    private static func isMark(_ c: Unicode.Scalar) -> Bool { RegexSet.has(c.value, .punctuationOrSymbol) }

    private func inline(_ u: [Unicode.Scalar], _ i: inout Int, _ end: Int, inLink: Bool) -> [Piece] {
        var all: [Piece] = [], text = String.UnicodeScalarView(), begun = i
        let full = options.interpretedSyntax == .full
        /// What was read as plain words ends before `i`, or so many characters earlier.
        func flush(_ less: Int = 0) { if !text.isEmpty { all.append(.text(String(text), Span(from: begun, to: i - less))); text = .init() } }
        while i < end {
            let c = u[i]
            if text.isEmpty { begun = i }
            switch c {
            case "\\":
                if i + 1 < end, u[i + 1] == "\n" { flush(); all.append(.hard); i += 2; while full, i < end, u[i] == " " { i += 1 } }
                else if i + 1 < end, u[i + 1].value < 128, Markdown.isMark(u[i + 1]) { text.append(u[i + 1]); i += 2 } else { text.append(c); i += 1 }
            case "`":
                var n = 0
                while i + n < end, u[i + n] == "`" { n += 1 }
                // Ends at as many of them.
                var k = i + n, found = -1
                while k < end { var m = 0; while k + m < end, u[k + m] == "`" { m += 1 }; if m == n { found = k; break }; k += max(m, 1) }
                guard found >= 0 else { for _ in 0..<n { text.append(c) }; i += n; break }
                var s = String(String.UnicodeScalarView(u[(i + n)..<found].map { $0 == "\n" ? " " : $0 }))
                if s.count > 1, s.hasPrefix(" "), s.hasSuffix(" "), s.contains(where: { $0 != " " }) { s = String(s.dropFirst().dropLast()) }
                flush(); all.append(.code(s, Span(from: i + n, to: found))); i = found + n
            case "*", "_", "~":
                var n = 0
                while i + n < end, u[i + n] == c { n += 1 }
                let a = i > 0 ? u[i - 1] : " ", z = i + n < end ? u[i + n] : " "
                let left = !z.properties.isWhitespace && (!Markdown.isMark(z) || a.properties.isWhitespace || Markdown.isMark(a)), right = !a.properties.isWhitespace && (!Markdown.isMark(a) || z.properties.isWhitespace || Markdown.isMark(z))
                flush()
                if c == "~", n > 2 { begun = i; for _ in 0..<n { text.append(c) } } else { all.append(.marks(c.value, n, opens: c == "_" ? left && (!right || Markdown.isMark(a)) : left, closes: c == "_" ? right && (!left || Markdown.isMark(z)) : right, at: i)) }
                i += n
            case "\n":
                if !full { text.append(c); i += 1; break }
                var spaces = 0
                while text.last == " " { text.removeLast(); spaces += 1 }
                flush(); all.append(spaces >= 2 ? .hard : .soft); i += 1
                while i < end, u[i] == " " || u[i] == "\t" { i += 1 }
            case "[", "!":
                guard c == "[" || i + 1 < end && u[i + 1] == "[" else { text.append(c); i += 1; break }
                let from = c == "[" ? i + 1 : i + 2
                guard let close = Markdown.close(u, from, end), let (to, title, after) = target(u, close, end, String(String.UnicodeScalarView(u[from..<close]))), !(inLink && c == "[") else { text.append(c); i += 1; break }
                flush()
                var k = from
                let inner = Markdown.paired(inline(u, &k, close, inLink: true))
                all.append(c == "[" ? .link(inner, to, title) : .image(inner, to, title)); i = after
            case "<":
                if let k = u[i..<end].firstIndex(of: ">") {
                    let s = String(String.UnicodeScalarView(u[(i + 1)..<k])), scheme = s.prefix { $0 != ":" }
                    if !s.contains(where: { $0.isWhitespace || $0 == "<" }), s.contains(":"), scheme.count > 1, scheme.first!.isLetter, scheme.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "+.-".contains($0)) }) { flush(); all.append(.link([.text(s, Span(from: i + 1, to: k))], s, nil)); i = k + 1; break }
                    if !s.contains(where: { $0.isWhitespace }), let at = s.firstIndex(of: "@"), at != s.startIndex, s[s.index(after: at)...].allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "-") }), !s.hasSuffix("@") { flush(); all.append(.link([.text(s, Span(from: i + 1, to: k))], "mailto:" + s, nil)); i = k + 1; break }
                }
                if let k = Markdown.tag(u, i, end) { flush(); all.append(.html(String(String.UnicodeScalarView(u[i..<k])), Span(from: i, to: k))); i = k } else { text.append(c); i += 1 }
            case "^":
                // `^[words](what they are)`: a look that only those who ask for it get.
                if i + 1 < end, u[i + 1] == "[", let close = Markdown.close(u, i + 2, end), close + 1 < end, u[close + 1] == "(", let z = u[(close + 1)..<end].firstIndex(of: ")") {
                    flush()
                    var k = i + 2
                    let inner = Markdown.paired(inline(u, &k, close, inLink: inLink))
                    if options.allowsExtendedAttributes || isScoped { all.append(.marked(inner, String(String.UnicodeScalarView(u[(close + 2)..<z])))) } else { all.append(contentsOf: inner) }
                    i = z + 1
                } else { text.append(c); i += 1 }
            case "&":
                if let k = u[i..<min(end, i + 34)].firstIndex(of: ";"), let s = Markdown.entity(String(String.UnicodeScalarView(u[(i + 1)..<k]))) { text.append(contentsOf: s.unicodeScalars); i = k + 1 } else { text.append(c); i += 1 }
            // An address with nothing around it is a link too.
            case ":" where !inLink:
                var n = 0
                while n < 6, i - n > 0, u[i - n - 1].value < 128, u[i - n - 1].properties.isAlphabetic { n += 1 }
                if n > 2, n <= text.count, i + 3 < end, u[i + 1] == "/", u[i + 2] == "/", ["http", "https", "ftp"].contains(String(String.UnicodeScalarView(u[(i - n)..<i])).lowercased()), let host = Markdown.host(u, i + 3, end, dots: 0) {
                    text.removeLast(n); flush(n)
                    let k = Markdown.ending(u, i - n, host, end), s = String(String.UnicodeScalarView(u[(i - n)..<k]))
                    all.append(.link([.text(s, Span(from: i - n, to: k, isBare: true))], s, nil)); i = k
                } else { text.append(c); i += 1 }
            case "w" where !inLink && (i == 0 || u[i - 1].properties.isWhitespace || "*_~(".unicodeScalars.contains(u[i - 1])) && i + 4 < end && u[i + 1] == "w" && u[i + 2] == "w" && u[i + 3] == ".":
                if let host = Markdown.host(u, i, end, dots: 1) { flush(); let k = Markdown.ending(u, i, host, end), s = String(String.UnicodeScalarView(u[i..<k])); all.append(.link([.text(s, Span(from: i, to: k, isBare: true))], "http://" + s, nil)); i = k } else { text.append(c); i += 1 }
            case "@" where !inLink:
                func plain(_ c: Unicode.Scalar) -> Bool { c.value < 128 && (c.properties.isAlphabetic || c.properties.numericType != nil) }
                var n = 0, k = i + 1, dots = 0
                for c in text.reversed() { if plain(c) || ".+-_".unicodeScalars.contains(c) { n += 1 } else { break } }
                while k < end, plain(u[k]) || u[k] == "-" || u[k] == "_" || u[k] == "." && k + 1 < end && plain(u[k + 1]) { if u[k] == "." { dots += 1 }; k += 1 }
                guard n > 0, dots > 0, plain(u[k - 1]) else { text.append(c); i += 1; break }
                var name = String(String.UnicodeScalarView(text.suffix(n))) + String(String.UnicodeScalarView(u[i..<k])), to = "mailto:" + name
                text.removeLast(n)
                if String(text).hasSuffix("mailto:") { text.removeLast(7); name = to } else if String(text).hasSuffix("xmpp:") { text.removeLast(5); name = "xmpp:" + name; to = name }
                let less = name.unicodeScalars.count - (k - i)
                flush(less); all.append(.link([.text(name, Span(from: i - less, to: k, isBare: true))], to, nil)); i = k
            default: text.append(c); i += 1
            }
        }
        if full, !inLink, i == u.count {
            while text.last == " " || text.last == "\t" { text.removeLast() }
            if text.isEmpty { switch all.last { case .soft?, .hard?: all.removeLast(); default: break } }
        }
        flush()
        return all
    }
    /// Where the name of a computer ends, when it is one: with so many dots, and no `_` in its last two parts.
    private static func host(_ u: [Unicode.Scalar], _ from: Int, _ end: Int, dots: Int) -> Int? {
        var i = from, n = 0, under = (0, 0)
        while i < end { let c = u[i]; if c == "_" { under.1 += 1 } else if c == "." { under = (under.1, 0); n += 1 } else if c != "-", c.properties.isWhitespace || isMark(c) { break }; i += 1 }
        return i > from && u[from] != "." && under == (0, 0) && n >= dots ? i : nil
    }
    private static func ending(_ u: [Unicode.Scalar], _ from: Int, _ host: Int, _ end: Int) -> Int {
        var k = host
        while k < end, !u[k].properties.isWhitespace, u[k] != "<" { k += 1 }
        while k > from {
            if "?!.,:*_~'\"".unicodeScalars.contains(u[k - 1]) { k -= 1; continue }
            if u[k - 1] == ")", u[from..<k].filter({ $0 == ")" }).count > u[from..<k].filter({ $0 == "(" }).count { k -= 1; continue }
            // `&name;` at the end is what it stands for.
            if u[k - 1] == ";", let a = u[from..<k].lastIndex(of: "&"), a < k - 2, u[(a + 1)..<(k - 1)].allSatisfy({ $0.properties.isAlphabetic }) { k = a; continue }
            break
        }
        return k
    }
    private static func close(_ u: [Unicode.Scalar], _ from: Int, _ end: Int) -> Int? {
        var depth = 1, i = from
        while i < end {
            switch u[i] {
            case "\\": i += 1
            case "`": var n = 0; while i + n < end, u[i + n] == "`" { n += 1 }; var k = i + n; while k < end { var m = 0; while k + m < end, u[k + m] == "`" { m += 1 }; if m == n { break }; k += max(m, 1) }; i = k < end ? k + n - 1 : i + n - 1
            case "[": depth += 1
            case "]": depth -= 1; if depth == 0 { return i }
            default: break
            }
            i += 1
        }
        return nil
    }
    /// `<address>` or an address with no spaces and its brackets in pairs.
    private static func address(_ u: [Unicode.Scalar], _ i: inout Int, _ end: Int) -> String? {
        var to = String.UnicodeScalarView()
        func put() { if u[i] == "\\", i + 1 < end, u[i + 1].value < 128, isMark(u[i + 1]) { i += 1 } else if u[i] == "&", let k = u[i..<Swift.min(end, i + 34)].firstIndex(of: ";"), let s = entity(String(String.UnicodeScalarView(u[(i + 1)..<k]))) { to.append(contentsOf: s.unicodeScalars); i = k + 1; return }; to.append(u[i]); i += 1 }
        if i < end, u[i] == "<" {
            i += 1
            while i < end, u[i] != ">" { if u[i] == "\n" || u[i] == "<" { return nil }; put() }
            guard i < end else { return nil }
            i += 1
            return String(to)
        }
        var depth = 0
        while i < end, !u[i].properties.isWhitespace { if u[i] == "(" { depth += 1 } else if u[i] == ")" { if depth == 0 { break }; depth -= 1 }; put() }
        return depth == 0 ? String(to) : nil
    }
    private static func title(_ u: [Unicode.Scalar], _ i: inout Int, _ end: Int) -> String? {
        guard i < end, u[i] == "\"" || u[i] == "'" || u[i] == "(" else { return nil }
        let q: Unicode.Scalar = u[i] == "(" ? ")" : u[i]
        var k = i + 1, out = String.UnicodeScalarView()
        while k < end, u[k] != q { if u[k] == "\\", k + 1 < end, isMark(u[k + 1]) { k += 1 }; out.append(u[k]); k += 1 }
        guard k < end else { return nil }
        i = k + 1
        return String(out)
    }
    /// What is after the words of a link: `(address "title")`, `[name]`, or nothing when the words are a name themselves.
    private func target(_ u: [Unicode.Scalar], _ close: Int, _ end: Int, _ words: String) -> (String, String?, Int)? {
        var i = close + 1
        func skip() -> Bool { let a = i; while i < end, u[i] == " " || u[i] == "\n" || u[i] == "\t" { i += 1 }; return i > a }
        if i < end, u[i] == "(" {
            i += 1; _ = skip()
            if let to = Markdown.address(u, &i, end) {
                let t = skip() ? Markdown.title(u, &i, end) : nil
                _ = skip()
                if i < end, u[i] == ")" { return (to, t.flatMap { $0.isEmpty ? nil : $0 }, i + 1) }
            }
        }
        i = close + 1
        if i < end, u[i] == "[", let k = Markdown.close(u, i + 1, end) { let n = String(String.UnicodeScalarView(u[(i + 1)..<k])); return links[Markdown.name(n.isEmpty ? words : n)].map { ($0.to, $0.title, k + 1) } }
        return links[Markdown.name(words)].map { ($0.to, $0.title, close + 1) }
    }
    /// The names of characters that HTML 4 has.
    private static let names = " AElig:Æ Aacute:Á Acirc:Â Agrave:À Alpha:Α Aring:Å Atilde:Ã Auml:Ä Beta:Β Ccedil:Ç Chi:Χ Dagger:‡ Delta:Δ ETH:Ð Eacute:É Ecirc:Ê Egrave:È Epsilon:Ε Eta:Η Euml:Ë Gamma:Γ Iacute:Í Icirc:Î Igrave:Ì Iota:Ι Iuml:Ï Kappa:Κ Lambda:Λ Mu:Μ Ntilde:Ñ Nu:Ν OElig:Œ Oacute:Ó Ocirc:Ô Ograve:Ò Omega:Ω Omicron:Ο Oslash:Ø Otilde:Õ Ouml:Ö Phi:Φ Pi:Π Prime:″ Psi:Ψ Rho:Ρ Scaron:Š Sigma:Σ THORN:Þ Tau:Τ Theta:Θ Uacute:Ú Ucirc:Û Ugrave:Ù Upsilon:Υ Uuml:Ü Xi:Ξ Yacute:Ý Yuml:Ÿ Zeta:Ζ aacute:á acirc:â acute:´ aelig:æ agrave:à alefsym:ℵ alpha:α amp:& and:∧ ang:∠ aring:å asymp:≈ atilde:ã auml:ä bdquo:„ beta:β brvbar:¦ bull:• cap:∩ ccedil:ç cedil:¸ cent:¢ chi:χ circ:ˆ clubs:♣ cong:≅ copy:© crarr:↵ cup:∪ curren:¤ dArr:⇓ dagger:† darr:↓ deg:° delta:δ diams:♦ divide:÷ eacute:é ecirc:ê egrave:è empty:∅ epsilon:ε equiv:≡ eta:η eth:ð euml:ë euro:€ exist:∃ fnof:ƒ forall:∀ frac12:½ frac14:¼ frac34:¾ frasl:⁄ gamma:γ ge:≥ gt:> hArr:⇔ harr:↔ hearts:♥ hellip:… iacute:í icirc:î iexcl:¡ igrave:ì image:ℑ infin:∞ int:∫ iota:ι iquest:¿ isin:∈ iuml:ï kappa:κ lArr:⇐ lambda:λ lang:〈 laquo:« larr:← lceil:⌈ ldquo:“ le:≤ lfloor:⌊ lowast:∗ loz:◊ lsaquo:‹ lsquo:‘ lt:< macr:¯ mdash:— micro:µ middot:· minus:− mu:μ nabla:∇ ndash:– ne:≠ ni:∋ not:¬ notin:∉ nsub:⊄ ntilde:ñ nu:ν oacute:ó ocirc:ô oelig:œ ograve:ò oline:‾ omega:ω omicron:ο oplus:⊕ or:∨ ordf:ª ordm:º oslash:ø otilde:õ otimes:⊗ ouml:ö para:¶ part:∂ permil:‰ perp:⊥ phi:φ pi:π piv:ϖ plusmn:± pound:£ prime:′ prod:∏ prop:∝ psi:ψ quot:\" rArr:⇒ radic:√ rang:〉 raquo:» rarr:→ rceil:⌉ rdquo:” real:ℜ reg:® rfloor:⌋ rho:ρ rsaquo:› rsquo:’ sbquo:‚ scaron:š sdot:⋅ sect:§ sigma:σ sigmaf:ς sim:∼ spades:♠ sub:⊂ sube:⊆ sum:∑ sup:⊃ sup1:¹ sup2:² sup3:³ supe:⊇ szlig:ß tau:τ there4:∴ theta:θ thetasym:ϑ thorn:þ tilde:˜ times:× trade:™ uArr:⇑ uacute:ú uarr:↑ ucirc:û ugrave:ù uml:¨ upsih:ϒ upsilon:υ uuml:ü weierp:℘ xi:ξ yacute:ý yen:¥ yuml:ÿ zeta:ζ apos:' "
    fileprivate static func entity(_ s: String) -> String? {
        if s.hasPrefix("#") { let n = s.dropFirst(), v = n.first == "x" || n.first == "X" ? UInt32(n.dropFirst(), radix: 16) : UInt32(n); return v.map { String(Unicode.Scalar($0 == 0 ? 0xfffd : $0) ?? "\u{fffd}") } }
        if let a = names.range(of: " " + s + ":", options: .literal) { return String(names[a.upperBound...].prefix { $0 != " " }) }
        return s == "nbsp" ? "\u{a0}" : ["AMP": "&", "LT": "<", "GT": ">", "QUOT": "\"", "COPY": "©", "REG": "®"][s]
    }
    /// Puts each mark that closes with the one that opened it.
    private static func paired(_ given: [Piece]) -> [Piece] {
        var all = given, i = 0
        while i < all.count {
            guard case let .marks(c, n, opens2, true, at2) = all[i] else { i += 1; continue }
            var k = i - 1, done = false
            while k >= 0 {
                if case let .marks(d, m, true, closes1, at1) = all[k], d == c, c != 126 || m == n, !((opens2 || closes1) && (m + n) % 3 == 0 && !(m % 3 == 0 && n % 3 == 0)) {
                    let by = c == 126 ? n : m >= 2 && n >= 2 ? 2 : 1, inner = Array(all[(k + 1)..<i])
                    var new: [Piece] = []
                    if m > by { new.append(.marks(d, m - by, opens: true, closes: closes1, at: at1)) }
                    new.append(.styled(inner, c == 126 ? .strikethrough : by == 2 ? .stronglyEmphasized : .emphasized))
                    if n > by { new.append(.marks(c, n - by, opens: opens2, closes: true, at: at2 + by)) }
                    all.replaceSubrange(k...i, with: new)
                    i = k + (m > by ? 2 : 1); done = true
                    break
                }
                k -= 1
            }
            if !done { i += 1 }
        }
        return all
    }
}
