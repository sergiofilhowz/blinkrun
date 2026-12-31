// CommonMark as `AttributedString(markdown:)` has it: the marks go, and what they meant stays with the words.

extension AttributedString {
    public struct MarkdownParsingOptions: Sendable {
        public enum InterpretedSyntax: Int, Sendable { case full, inlineOnly, inlineOnlyPreservingWhitespace }
        public enum FailurePolicy: Int, Sendable { case throwError, returnPartiallyParsedIfPossible }
        public var allowsExtendedAttributes: Bool, interpretedSyntax: InterpretedSyntax, failurePolicy: FailurePolicy, languageCode: String?, appliesSourcePositionAttributes: Bool
        public init(allowsExtendedAttributes: Bool = false, interpretedSyntax: InterpretedSyntax = .full, failurePolicy: FailurePolicy = .throwError, languageCode: String? = nil, appliesSourcePositionAttributes: Bool = false) { (self.allowsExtendedAttributes, self.interpretedSyntax, self.failurePolicy, self.languageCode, self.appliesSourcePositionAttributes) = (allowsExtendedAttributes, interpretedSyntax, failurePolicy, languageCode, appliesSourcePositionAttributes) }
    }
    public init(markdown s: String, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
        var m = Markdown(options: o, base: baseURL)
        self.init()
        if o.interpretedSyntax == .full { m.blocks(s.split(omittingEmptySubsequences: false) { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }.map(String.init), nil) } else { m.links = Markdown.definitions(s).1; m.words(o.interpretedSyntax == .inlineOnly ? String(s.trimmed) : s, nil) }
        self = m.out
        if let l = o.languageCode { self[AttributeScopes.FoundationAttributes.LanguageIdentifierAttribute.self] = l }
    }
    public init(markdown d: Data, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: String(decoding: d, as: UTF8.self), options: o, baseURL: baseURL) }
    public init(contentsOf u: URL, options o: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws { try self.init(markdown: try Data(contentsOf: u), options: o, baseURL: baseURL) }
}
private extension String { var trimmed: Substring { var s = self[...]; while let c = s.first, c.isWhitespace { s.removeFirst() }; while let c = s.last, c.isWhitespace { s.removeLast() }; return s } }

struct Markdown {
    let options: AttributedString.MarkdownParsingOptions, base: URL?
    var out = AttributedString(), links: [String: String] = [:]
    private var last = 0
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
        for c in s.trimmed { if skip { now.append(c); skip = false; continue }; if c == "\\" { skip = true; now.append(c) } else if c == "|" { all.append(String(now.trimmed)); now = "" } else { now.append(c) } }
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
    /// `[name]: address`, wherever it is.
    static func definitions(_ s: String) -> (String, [String: String]) {
        var all: [String: String] = [:], left: [Substring] = []
        for l in s.split(separator: "\n", omittingEmptySubsequences: false) {
            if l.hasPrefix("["), let end = l.range(of: "]:"), end.lowerBound > l.index(after: l.startIndex) { let to = String(l[end.upperBound...]).trimmed.prefix { !$0.isWhitespace }; if !to.isEmpty { all[l.dropFirst().prefix(upTo: end.lowerBound).lowercased()] = String(to.hasPrefix("<") && to.hasSuffix(">") ? to.dropFirst().dropLast() : to); continue } }
            left.append(l)
        }
        return (left.joined(separator: "\n"), all)
    }

    mutating func blocks(_ given: [String], _ parent: PresentationIntent?, tight: Bool = false) {
        var lines = given
        if parent == nil, given.contains(where: { $0.contains("]:") }) { let d = Markdown.definitions(given.joined(separator: "\n")); links = d.1; if !d.1.isEmpty { lines = d.0.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) } }
        var i = 0, text: [String] = []
        func isBlank(_ s: String) -> Bool { s.allSatisfy { $0.isWhitespace } }
        func flush(_ m: inout Markdown) { if !text.isEmpty { let t = text; text = []; m.words(t.joined(separator: "\n"), m.intent(.paragraph, parent)) } }
        while i < lines.count {
            let l = lines[i]
            if isBlank(l) { flush(&self); i += 1; continue }
            if text.isEmpty, Markdown.indent(l) >= 4 {
                var code: [String] = []
                while i < lines.count, isBlank(lines[i]) || Markdown.indent(lines[i]) >= 4 { code.append(Markdown.drop(lines[i], 4)); i += 1 }
                while let c = code.last, isBlank(c) { code.removeLast() }
                plain(code.joined(separator: "\n") + "\n", intent(.codeBlock(languageHint: nil), parent))
                continue
            }
            if let (c, n, hint) = Markdown.fence(l) {
                flush(&self)
                var code: [String] = []
                let by = Markdown.indent(l)
                i += 1
                while i < lines.count { if let f = Markdown.fence(lines[i]), f.0 == c, f.1 >= n, f.2.isEmpty { break }; code.append(Markdown.drop(lines[i], by)); i += 1 }
                i += 1
                plain(code.isEmpty ? "" : code.joined(separator: "\n") + "\n", intent(.codeBlock(languageHint: hint.isEmpty ? nil : String(hint.prefix { !$0.isWhitespace })), parent))
                continue
            }
            if let (n, t) = Markdown.heading(l) { flush(&self); words(t, intent(.header(level: n), parent)); i += 1; continue }
            if !text.isEmpty, Markdown.indent(l) < 4, case let t = l.trimmed, t.allSatisfy({ $0 == "=" }) || t.allSatisfy({ $0 == "-" }) { let s = text.joined(separator: "\n"); text = []; words(s, intent(.header(level: t.first == "=" ? 1 : 2), parent)); i += 1; continue }
            if Markdown.isRule(l) { flush(&self); plain("⸻", intent(.thematicBreak, parent)); i += 1; continue }
            if Markdown.indent(l) < 4, l.trimmed.hasPrefix(">") {
                flush(&self)
                var inner: [String] = []
                while i < lines.count, !isBlank(lines[i]) {
                    let t = lines[i].trimmed
                    if t.hasPrefix(">") { inner.append(String(t.dropFirst().first == " " ? t.dropFirst(2) : t.dropFirst())) } else if Markdown.item(lines[i]) != nil || Markdown.fence(lines[i]) != nil || Markdown.heading(lines[i]) != nil || Markdown.isRule(lines[i]) { break } else { inner.append(lines[i]) }
                    i += 1
                }
                blocks(inner, intent(.blockQuote, parent))
                continue
            }
            if let first = Markdown.item(l), text.isEmpty || (first.mark != 46 && first.mark != 41 || first.number == 1) && !isBlank(Markdown.drop(l, first.width)) {
                flush(&self)
                let ordered = first.mark == 46 || first.mark == 41, all = intent(ordered ? .orderedList : .unorderedList, parent)
                var n = ordered ? first.number : 1
                while i < lines.count, let one = Markdown.item(lines[i]), one.mark == first.mark, !Markdown.isRule(lines[i]) {
                    var inner = [String(lines[i].utf8.count <= one.width ? "" : String(decoding: Array(lines[i].utf8)[min(one.width, lines[i].utf8.count)...], as: UTF8.self))]
                    i += 1
                    while i < lines.count {
                        if isBlank(lines[i]) { guard i + 1 < lines.count, isBlank(lines[i + 1]) || Markdown.indent(lines[i + 1]) >= one.width else { break }; inner.append(""); i += 1; continue }
                        if Markdown.indent(lines[i]) >= one.width { inner.append(Markdown.drop(lines[i], one.width)); i += 1; continue }
                        // A line that goes on with the words of the item, without being set in.
                        if inner.last.map(isBlank) ?? true || Markdown.item(lines[i]) != nil || Markdown.fence(lines[i]) != nil || Markdown.heading(lines[i]) != nil || Markdown.isRule(lines[i]) || lines[i].trimmed.hasPrefix(">") { break }
                        inner.append(lines[i]); i += 1
                    }
                    blocks(inner, intent(.listItem(ordinal: n), all))
                    n += 1
                    while i < lines.count, isBlank(lines[i]) { guard i + 1 < lines.count else { break }; i += 1 }
                }
                continue
            }
            if text.isEmpty, l.contains("|"), i + 1 < lines.count, let cols = Markdown.columns(lines[i + 1]), Markdown.cells(l).count == cols.count {
                let all = intent(.table(columns: cols), parent)
                func row(_ m: inout Markdown, _ s: String, _ k: PresentationIntent.Kind) { let r = m.intent(k, all), c = Markdown.cells(s); for n in 0..<cols.count { let cell = m.intent(.tableCell(columnIndex: n), r); if n < c.count { m.words(c[n], cell) } } }
                row(&self, l, .tableHeaderRow)
                i += 2
                var n = 1
                while i < lines.count, !isBlank(lines[i]), lines[i].contains("|") { row(&self, lines[i], .tableRow(rowIndex: n)); n += 1; i += 1 }
                continue
            }
            text.append(l); i += 1
        }
        flush(&self)
    }

    // MARK: Words

    private struct Look { var intent: InlinePresentationIntent = [], link: URL?, image: URL?, block: PresentationIntent? }
    private mutating func add(_ s: String, _ l: Look) {
        guard !s.isEmpty else { return }
        var c = AttributeContainer()
        if !l.intent.isEmpty { c[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = l.intent }
        if let u = l.link { c[AttributeScopes.FoundationAttributes.LinkAttribute.self] = u }
        if let u = l.image { c[AttributeScopes.FoundationAttributes.ImageURLAttribute.self] = u }
        if let b = l.block { c[AttributeScopes.FoundationAttributes.PresentationIntentAttribute.self] = b }
        out.append(AttributedString(s, attributes: c))
    }
    private mutating func plain(_ s: String, _ b: PresentationIntent?) { add(s, Look(block: b)) }

    private indirect enum Piece {
        case text(String), code(String), html(String), soft, hard
        case link([Piece], String), image([Piece], String), marks(UInt32, Int, opens: Bool, closes: Bool), styled([Piece], InlinePresentationIntent)
    }
    mutating func words(_ s: String, _ b: PresentationIntent?) { let u = Array(s.unicodeScalars); var i = 0; write(Markdown.paired(inline(u, &i, u.count, inLink: false)), Look(block: b)) }
    private mutating func write(_ all: [Piece], _ l: Look) {
        for p in all {
            var n = l
            switch p {
            case let .text(s): add(s, l)
            case let .code(s): n.intent.insert(.code); add(s, n)
            case let .html(s): n.intent.insert(.inlineHTML); add(s, n)
            case .soft: if options.interpretedSyntax == .inlineOnlyPreservingWhitespace { add("\n", l) } else { n.intent.insert(.softBreak); add(" ", n) }
            case .hard: if options.interpretedSyntax == .inlineOnlyPreservingWhitespace { add("\n", l) } else { n.intent.insert(.lineBreak); add("\n", n) }
            case let .link(inner, to): n.link = URL(string: to, relativeTo: base); write(inner, n)
            case let .image(inner, to): n.image = URL(string: to, relativeTo: base); write(inner, n)
            case let .marks(c, k, _, _): add(String(repeating: Character(Unicode.Scalar(c)!), count: k), l)
            case let .styled(inner, i): n.intent.formUnion(i); write(inner, n)
            }
        }
    }
    private static func isMark(_ c: Unicode.Scalar) -> Bool { RegexSet.has(c.value, .punctuationOrSymbol) }

    private func inline(_ u: [Unicode.Scalar], _ i: inout Int, _ end: Int, inLink: Bool) -> [Piece] {
        var all: [Piece] = [], text = String.UnicodeScalarView()
        func flush() { if !text.isEmpty { all.append(.text(String(text))); text = .init() } }
        while i < end {
            let c = u[i]
            switch c {
            case "\\":
                if i + 1 < end, u[i + 1] == "\n" { flush(); all.append(.hard); i += 2; while i < end, u[i] == " " { i += 1 } }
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
                flush(); all.append(.code(s)); i = found + n
            case "*", "_", "~":
                var n = 0
                while i + n < end, u[i + n] == c { n += 1 }
                let a = i > 0 ? u[i - 1] : " ", z = i + n < end ? u[i + n] : " "
                let left = !z.properties.isWhitespace && (!Markdown.isMark(z) || a.properties.isWhitespace || Markdown.isMark(a)), right = !a.properties.isWhitespace && (!Markdown.isMark(a) || z.properties.isWhitespace || Markdown.isMark(z))
                flush()
                if c == "~", n > 2 { for _ in 0..<n { text.append(c) } } else { all.append(.marks(c.value, n, opens: c == "_" ? left && (!right || Markdown.isMark(a)) : left, closes: c == "_" ? right && (!left || Markdown.isMark(z)) : right)) }
                i += n
            case "\n":
                var spaces = 0
                while text.last == " " { text.removeLast(); spaces += 1 }
                flush(); all.append(spaces >= 2 ? .hard : .soft); i += 1
                while i < end, u[i] == " " || u[i] == "\t" { i += 1 }
            case "[", "!":
                guard c == "[" || i + 1 < end && u[i + 1] == "[" else { text.append(c); i += 1; break }
                let from = c == "[" ? i + 1 : i + 2
                guard let close = Markdown.close(u, from, end), let (to, after) = target(u, close, end, String(String.UnicodeScalarView(u[from..<close]))), !(inLink && c == "[") else { text.append(c); i += 1; break }
                flush()
                var k = from
                let inner = Markdown.paired(inline(u, &k, close, inLink: true))
                all.append(c == "[" ? .link(inner, to) : .image(inner, to)); i = after
            case "<":
                if let k = u[i..<end].firstIndex(of: ">") {
                    let s = String(String.UnicodeScalarView(u[(i + 1)..<k])), scheme = s.prefix { $0 != ":" }
                    if !s.contains(" "), !s.contains("<"), s.contains(":"), scheme.count > 1, scheme.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "+.-".contains($0)) }) { flush(); all.append(.link([.text(s)], s)); i = k + 1; break }
                    if !s.contains(" "), s.contains("@"), !s.hasPrefix("@"), !s.hasSuffix("@") { flush(); all.append(.link([.text(s)], "mailto:" + s)); i = k + 1; break }
                    if let f = s.first, f == "/" || f == "!" || f == "?" || f.isASCII && f.isLetter, s.dropFirst().allSatisfy({ $0 != "<" }) { flush(); all.append(.html("<" + s + ">")); i = k + 1; break }
                }
                text.append(c); i += 1
            case "&":
                if let k = u[i..<min(end, i + 34)].firstIndex(of: ";"), let s = Markdown.entity(String(String.UnicodeScalarView(u[(i + 1)..<k]))) { text.append(contentsOf: s.unicodeScalars); i = k + 1 } else { text.append(c); i += 1 }
            case "h", "w":
                // An address with nothing around it is a link too.
                if !inLink, i == 0 || !(u[i - 1].properties.isAlphabetic || u[i - 1].properties.numericType != nil), let (k, to) = Markdown.address(u, i, end) { flush(); all.append(.link([.text(String(String.UnicodeScalarView(u[i..<k])))], to)); i = k } else { text.append(c); i += 1 }
            default: text.append(c); i += 1
            }
        }
        if case .soft? = all.last, text.isEmpty { all.removeLast() }
        flush()
        return all
    }
    private static func address(_ u: [Unicode.Scalar], _ i: Int, _ end: Int) -> (Int, String)? {
        func has(_ s: String) -> Bool { let k = Array(s.unicodeScalars); return i + k.count < end && Array(u[i..<i + k.count]) == k }
        let web = has("www.")
        guard web || has("http://") || has("https://") else { return nil }
        var k = i
        while k < end, !u[k].properties.isWhitespace, u[k] != "<" { k += 1 }
        while k > i, "?!.,:*_~'\"".unicodeScalars.contains(u[k - 1]) || u[k - 1] == ")" && u[i..<k].filter({ $0 == ")" }).count > u[i..<k].filter({ $0 == "(" }).count { k -= 1 }
        let s = String(String.UnicodeScalarView(u[i..<k])), host = s.replacingOccurrences(of: "https://", with: "").replacingOccurrences(of: "http://", with: "").prefix { $0 != "/" }
        return host.contains(".") && !host.hasSuffix(".") ? (k, web ? "http://" + s : s) : nil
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
    /// What is after the words of a link: `(address "title")`, `[name]`, or nothing when the words are a name themselves.
    private func target(_ u: [Unicode.Scalar], _ close: Int, _ end: Int, _ words: String) -> (String, Int)? {
        var i = close + 1
        func skip() { while i < end, u[i] == " " || u[i] == "\n" || u[i] == "\t" { i += 1 } }
        if i < end, u[i] == "(" {
            i += 1; skip()
            var to = String.UnicodeScalarView(), ok = true
            if i < end, u[i] == "<" { i += 1; while i < end, u[i] != ">" { if u[i] == "\\", i + 1 < end { i += 1 }; to.append(u[i]); i += 1 }; i += 1 } else {
                var depth = 0
                while i < end, !u[i].properties.isWhitespace { if u[i] == "(" { depth += 1 } else if u[i] == ")" { if depth == 0 { break }; depth -= 1 } else if u[i] == "\\", i + 1 < end, Markdown.isMark(u[i + 1]) { i += 1 }; to.append(u[i]); i += 1 }
            }
            skip()
            if i < end, u[i] == "\"" || u[i] == "'" || u[i] == "(" { let q: Unicode.Scalar = u[i] == "(" ? ")" : u[i]; i += 1; while i < end, u[i] != q { if u[i] == "\\" { i += 1 }; i += 1 }; ok = i < end; i += 1; skip() }
            if ok, i < end, u[i] == ")" { return (String(to), i + 1) }
        }
        i = close + 1
        if i < end, u[i] == "[", let k = Markdown.close(u, i + 1, end) { let n = String(String.UnicodeScalarView(u[(i + 1)..<k])); return links[(n.isEmpty ? words : n).lowercased()].map { ($0, k + 1) } }
        return links[words.lowercased()].map { ($0, close + 1) }
    }
    private static func entity(_ s: String) -> String? {
        if s.hasPrefix("#") { let n = s.dropFirst(), v = n.first == "x" || n.first == "X" ? UInt32(n.dropFirst(), radix: 16) : UInt32(n); return v.map { String(Unicode.Scalar($0 == 0 ? 0xfffd : $0) ?? "\u{fffd}") } }
        return ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{a0}", "copy": "©", "reg": "®", "trade": "™", "hellip": "…", "mdash": "—", "ndash": "–", "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "bull": "•", "middot": "·", "euro": "€", "pound": "£", "yen": "¥", "cent": "¢", "sect": "§", "para": "¶", "deg": "°", "plusmn": "±", "times": "×", "divide": "÷", "larr": "←", "rarr": "→", "uarr": "↑", "darr": "↓", "laquo": "«", "raquo": "»", "frac12": "½", "ouml": "ö", "auml": "ä", "uuml": "ü", "szlig": "ß", "eacute": "é"][s]
    }
    /// Puts each mark that closes with the one that opened it.
    private static func paired(_ given: [Piece]) -> [Piece] {
        var all = given, i = 0
        while i < all.count {
            guard case let .marks(c, n, opens2, true) = all[i] else { i += 1; continue }
            var k = i - 1, done = false
            while k >= 0 {
                if case let .marks(d, m, true, closes1) = all[k], d == c, c != 126 || m == n, !((opens2 || closes1) && (m + n) % 3 == 0 && !(m % 3 == 0 && n % 3 == 0)) {
                    let by = c == 126 ? n : m >= 2 && n >= 2 ? 2 : 1, inner = Array(all[(k + 1)..<i])
                    var new: [Piece] = []
                    if m > by { new.append(.marks(d, m - by, opens: true, closes: closes1)) }
                    new.append(.styled(inner, c == 126 ? .strikethrough : by == 2 ? .stronglyEmphasized : .emphasized))
                    if n > by { new.append(.marks(c, n - by, opens: opens2, closes: true)) }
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
