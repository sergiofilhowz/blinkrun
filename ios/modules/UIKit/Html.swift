import CoreGraphics
@_spi(Modules) import CoreText
@_spi(Modules) import Foundation

// A page of HTML as a tree, with the looks that its styles give, and as a text with looks.

nonisolated final class HtmlNode {
    /// Empty for words, which `words` has.
    let name: String
    var words = "", values: [String: String], under: [HtmlNode] = []
    private(set) weak var over: HtmlNode?
    init(_ n: String, _ v: [String: String] = [:]) { (name, values) = (n, v) }
    convenience init(words s: String) { self.init(""); words = s }
    func add(_ n: HtmlNode) { n.over = self; under.append(n) }
    var classes: [Substring] { (values["class"] ?? "").split { " \n\t\r\u{c}".contains($0) } }
}

/// Reads what browsers read: no end tag has to be there, and none that is too many does harm.
nonisolated struct HtmlReader {
    private let u: [UnicodeScalar]
    private var i = 0, open: [HtmlNode]
    /// The sheets in it, one after the other.
    private(set) var sheet = "", title = ""
    /// Whether it doesn't say what it is, as pages did of old: words in tables don't look as those around them then.
    private(set) var isOld = true
    let root = HtmlNode("html"), body = HtmlNode("body")
    private static let empty: Set<String> = ["br", "hr", "img", "input", "meta", "link", "area", "base", "col", "embed", "source", "track", "wbr", "param", "basefont", "frame"]
    private static let inline: Set<String> = ["b", "i", "u", "s", "a", "em", "strong", "small", "big", "font", "tt", "code", "strike", "nobr"]
    private static let blocks: Set<String> = ["address", "article", "aside", "blockquote", "center", "details", "dialog", "dir", "div", "dl", "fieldset", "figcaption", "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6", "header", "hgroup", "hr", "main", "menu", "nav", "ol", "p", "pre", "section", "summary", "table", "ul", "li", "dt", "dd"]
    static func read(_ s: String) -> HtmlReader { var r = HtmlReader(s); r.all(); return r }
    private init(_ s: String) { u = Array(s.replacingOccurrences(of: "\r\n", with: "\n").unicodeScalars); root.add(body); open = [body] }

    private var top: HtmlNode { open[open.count - 1] }
    private func has(_ s: String, at k: Int) -> Bool { let w = Array(s.unicodeScalars); return k + w.count <= u.count && w.indices.allSatisfy { u[k + $0].properties.lowercaseMapping == String(w[$0]) } }
    private func find(_ s: String, from k: Int) -> Int { var k = k; while k < u.count, !has(s, at: k) { k += 1 }; return k }
    private func text(_ r: Range<Int>) -> String { var s = ""; s.unicodeScalars.append(contentsOf: u[r]); return s }
    private static func isBlank(_ c: UnicodeScalar) -> Bool { c == " " || c == "\n" || c == "\t" || c == "\r" || c == "\u{c}" }
    private static func isLetter(_ c: UnicodeScalar) -> Bool { (65...90).contains(c.value) || (97...122).contains(c.value) }

    private mutating func all() {
        while i < u.count {
            let from = i
            while i < u.count, u[i] != "<" || !starts(i) { i += 1 }
            if i > from { put(Self.plain(text(from..<i))) }
            guard i < u.count else { break }
            if u[i + 1] == "!" || u[i + 1] == "?" {
                if has("<!doctype", at: i) { isOld = false }
                if has("<!--", at: i) { i = min(u.count, find("-->", from: i + 4) + 3) } else { i = min(u.count, find(">", from: i) + 1) }
            } else if u[i + 1] == "/" { i += 2; let n = name(); i = min(u.count, find(">", from: i) + 1); end(n) } else { i += 1; tag() }
        }
    }
    private func starts(_ k: Int) -> Bool { guard k + 1 < u.count else { return false }; let c = u[k + 1]; return Self.isLetter(c) || c == "!" || c == "?" || c == "/" && k + 2 < u.count && Self.isLetter(u[k + 2]) }
    private mutating func name() -> String { let from = i; while i < u.count, !Self.isBlank(u[i]), u[i] != ">", u[i] != "/" { i += 1 }; return text(from..<i).lowercased() }
    private mutating func tag() {
        let n = name()
        var v: [String: String] = [:]
        while i < u.count, u[i] != ">" {
            if Self.isBlank(u[i]) || u[i] == "/" { i += 1; continue }
            let from = i
            i += 1
            while i < u.count, !Self.isBlank(u[i]), u[i] != ">", u[i] != "/", u[i] != "=" { i += 1 }
            let key = text(from..<i).lowercased()
            while i < u.count, Self.isBlank(u[i]) { i += 1 }
            guard i < u.count, u[i] == "=" else { if v[key] == nil { v[key] = "" }; continue }
            i += 1
            while i < u.count, Self.isBlank(u[i]) { i += 1 }
            guard i < u.count else { break }
            let at: Range<Int>
            if u[i] == "\"" || u[i] == "'" { let q = u[i], a = i + 1; i = a; while i < u.count, u[i] != q { i += 1 }; at = a..<i; i = min(u.count, i + 1) } else { let a = i; while i < u.count, !Self.isBlank(u[i]), u[i] != ">" { i += 1 }; at = a..<i }
            if v[key] == nil { v[key] = Self.plain(text(at)) }
        }
        i = min(u.count, i + 1)
        begin(n, v)
    }
    private mutating func begin(_ n: String, _ v: [String: String]) {
        switch n {
        case "html": root.values.merge(v) { old, _ in old }; return
        case "body": body.values.merge(v) { old, _ in old }; return
        case "head": return
        case "style", "script", "title", "textarea", "noscript", "template", "iframe":
            let e = find("</" + n, from: i), s = text(i..<e)
            i = min(u.count, find(">", from: e) + 1)
            if n == "style" { sheet += s + "\n" }
            if n == "title", title.isEmpty { title = Self.plain(s).trimmingCharacters(in: .whitespacesAndNewlines) }
            if n == "textarea" { let t = HtmlNode(n, v); t.add(HtmlNode(words: Self.plain(s))); top.add(t) }
            return
        default: break
        }
        // Parts of a table that there is none around are nothing.
        if ["tr", "td", "th", "thead", "tbody", "tfoot", "caption", "col", "colgroup"].contains(n), !open.contains(where: { $0.name == "table" }) { return }
        if Self.blocks.contains(n) { close(["p"], until: ["table", "td", "th", "button", "caption"]) }
        switch n {
        case "li": close(["li"], until: ["ul", "ol", "menu", "dir"])
        case "dt", "dd": close(["dt", "dd"], until: ["dl"])
        case "tr": close(["tr", "caption", "colgroup"], until: ["table"])
        case "td", "th": close(["td", "th"], until: ["table"])
        case "thead", "tbody", "tfoot": close(["thead", "tbody", "tfoot", "caption", "colgroup"], until: ["table"])
        case "option", "optgroup": close(["option"], until: ["select"])
        case "h1", "h2", "h3", "h4", "h5", "h6": if top.name.count == 2, top.name.hasPrefix("h"), top.name != "hr" { open.removeLast() }
        case "a": if open.contains(where: { $0.name == "a" }) { end("a") }
        default: break
        }
        let e = HtmlNode(n == "image" ? "img" : n, v)
        top.add(e)
        if !Self.empty.contains(n) { open.append(e); if n == "pre", i < u.count, u[i] == "\n" { i += 1 } }
    }
    /// Ends the nearest of some elements, if none of others is around it first.
    private mutating func close(_ some: Set<String>, until: Set<String>) { if let k = open.lastIndex(where: { some.contains($0.name) || until.contains($0.name) }), some.contains(open[k].name) { open.removeSubrange(k...) } }
    private mutating func end(_ n: String) {
        if n == "br" { top.add(HtmlNode(n)); return }
        guard let k = open.lastIndex(where: { $0.name == n }), k > 0 else {
            if n == "p" { begin(n, [:]); open.removeLast() }
            return
        }
        // Of elements that cross each other, the one that isn't at its end goes on after the other.
        if Self.inline.contains(n) {
            let more = open[(k + 1)...].filter { Self.inline.contains($0.name) }
            if open[(k + 1)...].contains(where: { Self.blocks.contains($0.name) }) { open.remove(at: k); return }
            open.removeSubrange(k...)
            for m in more { let e = HtmlNode(m.name, m.values); top.add(e); open.append(e) }
            return
        }
        open.removeSubrange(k...)
    }
    private mutating func put(_ s: String) { if let last = top.under.last, last.name.isEmpty { last.words += s } else { top.add(HtmlNode(words: s)) } }

    /// With the characters that are written by name or by number.
    static func plain(_ s: String) -> String {
        guard s.contains("&") else { return s }
        let u = Array(s.unicodeScalars)
        var out = String.UnicodeScalarView(), i = 0
        while i < u.count {
            guard u[i] == "&" else { out.append(u[i]); i += 1; continue }
            var k = i + 1
            if k < u.count, u[k] == "#" { k += 1 }
            while k < u.count, k < i + 34, u[k].properties.isAlphabetic || (48...57).contains(u[k].value) { k += 1 }
            var own = String.UnicodeScalarView()
            own.append(contentsOf: u[(i + 1)..<k])
            // Old names end where they do, with a semicolon or without.
            var name = String(own), isShort = false
            if k >= u.count || u[k] != ";" { isShort = true; if !name.hasPrefix("#") { while !name.isEmpty, !old.contains(name) { name.removeLast() } } }
            if !name.isEmpty, let c = CharacterNames.named(name) { out.append(contentsOf: c.unicodeScalars); i += 1 + name.unicodeScalars.count + (isShort ? 0 : 1) } else { out.append("&"); i += 1 }
        }
        return String(out)
    }
    private static let old: Set<String> = ["amp", "lt", "gt", "quot", "nbsp", "copy", "reg", "AMP", "LT", "GT", "QUOT", "eacute", "egrave", "agrave", "aacute", "auml", "ouml", "uuml", "ccedil", "ntilde", "deg", "para", "sect", "times", "pound", "yen", "cent", "shy", "middot", "laquo", "raquo", "szlig", "Auml", "Ouml", "Uuml"]
}
