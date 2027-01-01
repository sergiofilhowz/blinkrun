import CoreGraphics
@_spi(Modules) import CoreText
import Foundation

// What the sheets and the elements of a page say of how it looks: as much of CSS as letters and paragraphs need.

nonisolated struct HtmlLook {
    enum Space { case normal, pre, preLine, noWrap }
    enum High { case usual, points(CGFloat), times(CGFloat) }
    enum Lift { case none, up, down, by(CGFloat) }
    /// What goes on into the elements in it.
    var families = ["Times New Roman"], size: CGFloat = 12, weight = 400, isItalic = false, color = CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), isUnder = false, isStruck = false
    var alignment = NSTextAlignment.natural, high = High.usual, kern: CGFloat = 0, indent: CGFloat = 0, space = Space.normal, transform = "none", isLeftward = false, hyphenates = false, mark = "disc"
    var shadow: (x: CGFloat, y: CGFloat, blur: CGFloat, color: CGColor)?, stroke: (width: CGFloat, color: CGColor?) = (0, nil), hasCapitals = false
    /// What is its own: how it stands among the others, its colour, and what it keeps free at its top, right, bottom and left.
    var display = "inline", ground: CGColor?, lift = Lift.none, margin: [CGFloat] = [0, 0, 0, 0], padding: [CGFloat] = [0, 0, 0, 0], width: CGFloat?, height: CGFloat?, share: CGFloat?
    /// The lines around it: how thick, whether they are there, and their colour, if not that of its letters.
    var thick: [CGFloat] = [3, 3, 3, 3], lined = [false, false, false, false], ink: [CGColor?] = [nil, nil, nil, nil]
    var borders: [CGFloat] { zip(thick, lined).map { $1 ? $0 : 0 } }
    var inks: [CGColor] { ink.map { $0 ?? CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1) } }
    /// Of tables: what is between the cells, whether two of them have one border, and whether the table itself is in the middle of its room. Where words are in a cell that is higher than they are.
    var spacing: CGFloat?, collapses = false, centres = false, lies: String?
    var inherited: HtmlLook {
        var l = self
        (l.margin, l.padding, l.width, l.height, l.share) = ([0, 0, 0, 0], [0, 0, 0, 0], nil, nil, nil)
        (l.thick, l.lined, l.ink) = ([3, 3, 3, 3], [false, false, false, false], [nil, nil, nil, nil])
        if !display.hasPrefix("table-row") { l.lies = nil }
        l.display = "inline"
        return l
    }
}

nonisolated struct HtmlSheet {
    /// Of what a rule is: each part says what an element has to be, and how near it has to be to the part after it.
    private struct Part { var name = "", id = "", classes: [String] = [], values: [(String, String?)] = [], isParent = false, never = false }
    private struct Rule { let parts: [Part], weight: Int, says: [(key: String, value: String, isStrong: Bool)] }
    private var rules: [Rule] = []
    /// Whether the page is one of old, where words in tables are as large as those of a page that says nothing.
    private let isOld: Bool

    init(_ s: String, isOld o: Bool) {
        isOld = o
        var u = s
        while let a = u.range(of: "/*") { u.replaceSubrange(a.lowerBound..<(u.range(of: "*/", range: a.upperBound..<u.endIndex)?.upperBound ?? u.endIndex), with: " ") }
        for c in ["<!--", "-->"] { u = u.replacingOccurrences(of: c, with: " ") }
        add(Substring(u))
    }
    private mutating func add(_ s: Substring) {
        var rest = s
        while let a = rest.firstIndex(where: { $0 == "{" || $0 == ";" }) {
            let head = rest[..<a].trimmingCharacters(in: .whitespacesAndNewlines)
            if rest[a] == ";" { rest = rest[rest.index(after: a)...]; continue }
            var deep = 1, e = rest.index(after: a)
            while e < rest.endIndex { if rest[e] == "{" { deep += 1 } else if rest[e] == "}" { deep -= 1; if deep == 0 { break } }; e = rest.index(after: e) }
            let inside = rest[rest.index(after: a)..<e]
            rest = e < rest.endIndex ? rest[rest.index(after: e)...] : rest[e...]
            if head.hasPrefix("@") { if head.hasPrefix("@media"), !head.contains("print"), !head.contains("prefers-color-scheme: dark"), !head.contains("prefers-color-scheme:dark") { add(inside) }; continue }
            let says = Self.says(String(inside))
            for one in head.split(separator: ",") { if let (p, w) = Self.parts(String(one)) { rules.append(Rule(parts: p, weight: w, says: says)) } }
        }
    }
    private static func parts(_ s: String) -> ([Part], Int)? {
        var all: [Part] = [], weight = 0
        for word in s.replacingOccurrences(of: ">", with: " > ").split(whereSeparator: { " \n\t\r".contains($0) }) {
            if word == ">" { if !all.isEmpty { all[all.count - 1].isParent = true }; continue }
            if word == "+" || word == "~" { return nil }
            var p = Part(), kind: Character = "t", own = ""
            func end() {
                switch kind {
                case "#": p.id = own; weight += 10_000
                case ".": p.classes.append(own); weight += 100
                case "[": let v = own.split(separator: "=", maxSplits: 1); p.values.append((String(v.first ?? ""), v.count > 1 ? v[1].trimmingCharacters(in: CharacterSet(charactersIn: "\"'")) : nil)); weight += 100
                case ":": if !["link", "any-link", "root", ""].contains(own) { p.never = true }; weight += 100
                default: if !own.isEmpty, own != "*" { p.name = own.lowercased(); weight += 1 }
                }
                own = ""
            }
            for c in word { if c == "#" || c == "." || c == "[" || c == ":" { end(); kind = c } else if c == "]" { end(); kind = "t" } else { own.append(c) } }
            end()
            all.append(p)
        }
        return all.isEmpty ? nil : (all, weight)
    }
    static func says(_ s: String) -> [(key: String, value: String, isStrong: Bool)] {
        var out: [(key: String, value: String, isStrong: Bool)] = [], own = "", quote: Character?, deep = 0
        func end() {
            defer { own = "" }
            guard let c = own.firstIndex(of: ":") else { return }
            var v = own[own.index(after: c)...].trimmingCharacters(in: .whitespacesAndNewlines), strong = false
            if let r = v.range(of: "!important", options: .caseInsensitive) { v = v[..<r.lowerBound].trimmingCharacters(in: .whitespaces); strong = true }
            out.append((own[..<c].trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), v, strong))
        }
        for c in s {
            if let q = quote { if c == q { quote = nil } } else if c == "\"" || c == "'" { quote = c } else if c == "(" { deep += 1 } else if c == ")" { deep -= 1 } else if c == ";", deep <= 0 { end(); continue }
            own.append(c)
        }
        end()
        return out
    }
    private static func fits(_ p: Part, _ n: HtmlNode) -> Bool {
        !p.never && (p.name.isEmpty || p.name == n.name) && (p.id.isEmpty || p.id == n.values["id"]) && p.classes.allSatisfy { c in n.classes.contains { $0 == c } } && p.values.allSatisfy { k, v in n.values[k].map { v == nil || v == $0 } ?? false }
    }
    private static func fits(_ parts: ArraySlice<Part>, _ n: HtmlNode) -> Bool {
        guard let last = parts.last, fits(last, n) else { return false }
        let rest = parts.dropLast()
        guard let before = rest.last else { return true }
        var up = n.over
        while let one = up { if fits(rest, one) { return true }; if before.isParent { return false }; up = one.over }
        return false
    }
    /// All that is said of an element, what counts most last.
    func said(of n: HtmlNode) -> [(key: String, value: String, isStrong: Bool)] {
        var all: [(Int, Int, (key: String, value: String, isStrong: Bool))] = [], i = 0
        for r in rules where Self.fits(r.parts[...], n) { for one in r.says { all.append((one.isStrong ? 1_000_000_000 + r.weight : r.weight, i, one)); i += 1 } }
        for one in n.values["style"].map(Self.says) ?? [] { all.append((one.isStrong ? 2_000_000_000 : 100_000_000, i, one)); i += 1 }
        return all.sorted { ($0.0, $0.1) < ($1.0, $1.1) }.map(\.2)
    }

    // MARK: Values

    /// So many points, for a length of any unit; nil for what is none.
    static func length(_ s: String, _ em: CGFloat, of whole: CGFloat = 0, bare: Bool = false) -> CGFloat? {
        let s = s.trimmingCharacters(in: .whitespaces).lowercased(), digits = s.prefix { "0123456789.+-".contains($0) }
        guard let n = Double(digits.hasPrefix("+") ? digits.dropFirst() : digits).map({ CGFloat($0) }) else { return nil }
        switch s.dropFirst(digits.count) {
        case "px": return n
        case "": return n == 0 || bare ? n : nil
        case "pt": return n * 4 / 3
        case "em": return n * em
        case "rem": return n * 12
        case "ex", "ch": return n * em / 2
        case "%": return n * whole / 100
        case "in": return n * 96
        case "cm": return n * 96 / 2.54
        case "mm": return n * 96 / 25.4
        case "pc": return n * 16
        default: return nil
        }
    }
    /// How much of a colour is seen is a byte too.
    private static func color(_ s: String, _ now: CGColor) -> CGColor? { SVGReader.color(s, now).flatMap { c in c.alpha == 1 ? c : c.copy(alpha: (c.alpha * 255).rounded() / 255) } }
    private static func words(_ s: String) -> [String] {
        var out: [String] = [], own = "", deep = 0, quote: Character?
        for c in s {
            if let q = quote { if c == q { quote = nil } } else if c == "\"" || c == "'" { quote = c } else if c == "(" { deep += 1 } else if c == ")" { deep -= 1 }
            if c == " ", deep == 0, quote == nil { if !own.isEmpty { out.append(own); own = "" } } else { own.append(c) }
        }
        if !own.isEmpty { out.append(own) }
        return out
    }
    private static func sides(_ v: String, _ em: CGFloat) -> [CGFloat]? {
        let n = words(v).map { length($0, em) ?? 0 }
        switch n.count { case 1: return [n[0], n[0], n[0], n[0]]; case 2: return [n[0], n[1], n[0], n[1]]; case 3: return [n[0], n[1], n[2], n[1]]; case 4: return n; default: return nil }
    }
    static let styles: [String: UIFont.TextStyle] = ["-apple-system-body": .body, "-apple-system-headline": .headline, "-apple-system-subheadline": .subheadline, "-apple-system-footnote": .footnote, "-apple-system-caption1": .caption1, "-apple-system-caption2": .caption2, "-apple-system-title0": .largeTitle, "-apple-system-title1": .title1, "-apple-system-title2": .title2, "-apple-system-title3": .title3]
    static let sizes: [String: CGFloat] = ["xx-small": 9, "x-small": 9, "small": 10, "medium": 12, "large": 14, "x-large": 18, "xx-large": 24]
    /// As large as another one, letters are never less than nine points.
    private static func size(_ v: String, _ now: CGFloat) -> CGFloat? { sizes[v] ?? (v == "smaller" ? max(9, now / 1.2) : v == "larger" ? now * 1.2 : length(v, now, of: now, bare: true).map { v.hasSuffix("em") || v.hasSuffix("%") ? max(9, $0) : $0 }) }
    private static func weight(_ v: String, _ now: Int) -> Int? { v == "normal" ? 400 : v == "bold" ? 700 : v == "bolder" ? (now < 400 ? 400 : now < 600 ? 700 : 900) : v == "lighter" ? (now < 600 ? 100 : now < 800 ? 400 : 700) : Int(v) }
    /// How thick a border is, whether there is one, and its colour: as much of it as some words say.
    private static func border(_ v: String, _ l: inout HtmlLook, _ sides: [Int], all: Bool) {
        for i in sides { if all { (l.thick[i], l.lined[i], l.ink[i]) = (3, false, nil) } }
        for w in words(v) {
            let thick: CGFloat? = ["thin": 1, "medium": 3, "thick": 5][w] ?? length(w, l.size)
            for i in sides {
                if let thick { l.thick[i] = thick } else if ["none", "hidden"].contains(w) { l.lined[i] = false } else if ["solid", "dashed", "dotted", "double", "groove", "ridge", "inset", "outset"].contains(w) { l.lined[i] = true } else if let c = color(w, l.color) { l.ink[i] = c }
            }
        }
    }
    private static func families(_ v: String) -> [String] { v.split(separator: ",").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " \"'")) }.filter { !$0.isEmpty } }
    private static func high(_ v: String, _ em: CGFloat) -> HtmlLook.High? { v == "normal" ? .usual : Double(v).map { .times(CGFloat($0)) } ?? length(v, em, of: em).map { .points($0) } }

    /// Changes a look by what one line of a sheet says. `over` is that of the element around it.
    static func apply(_ key: String, _ given: String, _ l: inout HtmlLook, over: HtmlLook) {
        let v = given.lowercased()
        if v == "inherit" {
            switch key {
            case "color": l.color = over.color
            case "font-size": l.size = over.size
            case "font-family": l.families = over.families
            case "font-weight": l.weight = over.weight
            case "background-color", "background": l.ground = over.ground
            default: break
            }
            return
        }
        switch key {
        case "color": if let c = color(v, over.color) { l.color = c }
        case "background-color", "background": for w in words(v) { if let c = color(w, l.color) { l.ground = c.alpha > 0 ? c : nil; break } }
        case "font-family": l.families = families(given)
        case "font-size": if let s = size(v, over.size) { l.size = s }
        case "font-weight": if let w = weight(v, over.weight) { l.weight = w }
        case "font-style": l.isItalic = v == "italic" || v.hasPrefix("oblique")
        case "font-variant", "font-variant-caps": l.hasCapitals = v.contains("small-caps")
        case "font":
            var rest = words(given)[...]
            (l.isItalic, l.weight, l.hasCapitals, l.high) = (false, 400, false, .usual)
            // One of the system's fonts for a use, as large as somebody has his letters.
            if rest.count == 1, let s = styles[v] { let f = UIFont.preferredFont(forTextStyle: s); (l.families, l.size, l.weight) = ([v], f.pointSize, f.fontDescriptor.symbolicTraits.contains(.traitBold) ? 600 : 400); return }
            while let w = rest.first?.lowercased() {
                rest = rest.dropFirst()
                if w == "normal" { continue }
                if w == "italic" || w == "oblique" { l.isItalic = true } else if w == "small-caps" { l.hasCapitals = true } else if let n = weight(w, over.weight) { l.weight = n } else {
                    let both = w.split(separator: "/")
                    if let s = size(String(both[0]), over.size) { l.size = s }
                    if both.count > 1 { l.high = high(String(both[1]), l.size) ?? .usual }
                    if !rest.isEmpty { l.families = families(rest.joined(separator: " ")) }
                    break
                }
            }
        case "line-height": if let h = high(v, l.size) { l.high = h }
        case "letter-spacing": l.kern = length(v, l.size) ?? 0
        case "text-indent": l.indent = length(v, l.size) ?? 0
        case "text-align" where v == "-webkit-center": (l.alignment, l.centres) = (.center, true)
        case "text-align" where v == "match-parent": if l.alignment == .natural { l.alignment = l.isLeftward ? .right : .left }
        case "text-align": (l.alignment, l.centres) = (["left": .left, "right": .right, "center": .center, "justify": .justified, "start": .natural, "end": .right][v] ?? l.alignment, false)
        case "text-decoration", "text-decoration-line", "-webkit-text-decoration":
            if v.contains("none") { (l.isUnder, l.isStruck) = (false, false) }
            if v.contains("underline") { l.isUnder = true }
            if v.contains("line-through") { l.isStruck = true }
        case "text-transform": l.transform = v
        case "vertical-align": l.lies = v; l.lift = v == "super" ? .up : v == "sub" ? .down : v.hasSuffix("%") ? .none : length(v, l.size).map { .by($0) } ?? .none
        case "white-space": l.space = ["pre": .pre, "pre-wrap": .pre, "pre-line": .preLine, "nowrap": .noWrap][v] ?? .normal
        case "direction": l.isLeftward = v == "rtl"
        case "display": l.display = v
        case "visibility": if v == "hidden" { l.display = "none" }
        case "hyphens", "-webkit-hyphens": l.hyphenates = v == "auto"
        case "list-style", "list-style-type": for w in words(v) where w != "inside" && w != "outside" { l.mark = w }
        case "margin": if let s = sides(v, l.size) { l.margin = s }; if l.display == "table" { let w = words(v); l.centres = w.count > 0 && w.count < 4 && w[w.count == 1 ? 0 : 1] == "auto" || w.count == 4 && w[1] == "auto" && w[3] == "auto" }
        case "padding": if let s = sides(v, l.size) { l.padding = s }
        case "margin-top": l.margin[0] = length(v, l.size) ?? 0
        case "margin-right", "margin-inline-end": l.margin[1] = length(v, l.size) ?? 0
        case "margin-bottom": l.margin[2] = length(v, l.size) ?? 0
        case "margin-left", "margin-inline-start": l.margin[3] = length(v, l.size) ?? 0
        case "padding-top": l.padding[0] = length(v, l.size) ?? 0
        case "padding-right": l.padding[1] = length(v, l.size) ?? 0
        case "padding-bottom": l.padding[2] = length(v, l.size) ?? 0
        case "padding-left", "padding-inline-start": l.padding[3] = length(v, l.size) ?? 0
        case "width": if v.hasSuffix("%") { (l.width, l.share) = (nil, length(v, 0, of: 100)) } else { (l.width, l.share) = (length(v, l.size), nil) }
        case "border": border(v, &l, [0, 1, 2, 3], all: true)
        case "border-top": border(v, &l, [0], all: true)
        case "border-right": border(v, &l, [1], all: true)
        case "border-bottom": border(v, &l, [2], all: true)
        case "border-left": border(v, &l, [3], all: true)
        case "border-width", "border-style", "border-color":
            let w = words(v)
            guard (1...4).contains(w.count) else { break }
            for i in 0..<4 { border(w[w.count == 1 ? 0 : w.count == 2 ? i % 2 : w.count == 3 && i == 3 ? 1 : i], &l, [i], all: false) }
        case let k where k.hasPrefix("border-") && ["-width", "-style", "-color"].contains(where: { k.hasSuffix($0) }):
            if let i = ["top", "right", "bottom", "left"].firstIndex(where: { k.hasPrefix("border-" + $0 + "-") }) { border(v, &l, [i], all: false) }
        case "border-collapse": l.collapses = v == "collapse"
        case "border-spacing": l.spacing = words(v).first.flatMap { length($0, l.size) }
        case "height": l.height = length(v, l.size)
        case "text-shadow":
            let all = words(v), n = all.compactMap { length($0, l.size) }
            l.shadow = v == "none" || n.count < 2 ? nil : (n[0], n[1], n.count > 2 ? n[2] : 0, all.lazy.compactMap { length($0, 1) == nil ? color($0, l.color) : nil }.first ?? l.color)
        case "-webkit-text-stroke": let all = words(v); l.stroke = (all.lazy.compactMap { length($0, l.size) }.first ?? 0, all.lazy.compactMap { length($0, 1) == nil ? color($0, l.color) : nil }.first)
        case "-webkit-text-stroke-width": l.stroke.width = length(v, l.size) ?? 0
        case "-webkit-text-stroke-color": l.stroke.color = color(v, l.color)
        default: break
        }
    }

    // MARK: Elements

    /// What browsers have for each element before any sheet is read.
    private static let usual: [String: [(String, String)]] = {
        var all: [String: [(String, String)]] = [:]
        for (names, says) in [
            ("html address article aside blockquote body center dd details dialog dir div dl dt fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6 header hgroup hr legend main menu nav ol p pre section summary ul", "display: block"),
            ("li", "display: list-item"), ("table", "display: table; text-align: start"), ("tr", "display: table-row"), ("td th", "display: table-cell"), ("thead tbody tfoot", "display: table-row-group"), ("caption", "display: table-caption; text-align: center"), ("body", "margin: 8px"), ("td th", "padding: 1px"),
            ("script style title head meta link template noscript object audio video canvas iframe", "display: none"),
            ("p dl", "margin: 1em 0"), ("blockquote figure", "margin: 1em 40px"), ("ul ol menu dir", "margin: 1em 0; padding-left: 40px"), ("dd", "margin-left: 40px"), ("ol", "list-style-type: decimal"),
            ("h1", "font-size: 2em; margin: .67em 0"), ("h2", "font-size: 1.5em; margin: .83em 0"), ("h3", "font-size: 1.17em; margin: 1em 0"), ("h4", "margin: 1.33em 0"), ("h5", "font-size: .83em; margin: 1.67em 0"), ("h6", "font-size: .67em; margin: 2.33em 0"),
            ("h1 h2 h3 h4 h5 h6 th", "font-weight: bold"), ("b strong", "font-weight: bolder"), ("li", "text-align: match-parent"), ("th", "text-align: center"), ("center", "text-align: -webkit-center"), ("i em cite var dfn address", "font-style: italic"), ("code tt kbd samp pre", "font-family: monospace"), ("pre", "white-space: pre; margin: 1em 0"),
            ("u ins", "text-decoration: underline"), ("s strike del", "text-decoration: line-through"), ("sub", "vertical-align: sub; font-size: smaller"), ("sup", "vertical-align: super; font-size: smaller"), ("small", "font-size: smaller"), ("big", "font-size: larger"),
            ("mark", "background-color: yellow; color: black"), ("nobr", "white-space: nowrap"), ("hr", "color: gray; margin: .5em 0"), ("button input select textarea", "font: 11px system-ui; background-color: #e9e9ea"), ("input textarea", "background-color: white"),
        ] { for n in names.split(separator: " ") { all[String(n), default: []] += says.split(separator: ";").map { let p = $0.split(separator: ":"); return (p[0].trimmingCharacters(in: .whitespaces), p[1].trimmingCharacters(in: .whitespaces)) } } }
        return all
    }()
    func look(of n: HtmlNode, in over: HtmlLook) -> HtmlLook {
        var l = over.inherited
        // What a table has under it isn't under its words.
        if over.display.hasPrefix("table") { l.ground = nil }
        let v = n.values, said = said(of: n)
        if isOld, n.name == "table" { (l.size, l.weight, l.isItalic, l.high, l.hasCapitals, l.space) = (12, 400, false, .usual, false, .normal) }
        for (k, s) in Self.usual[n.name] ?? [] { Self.apply(k, s, &l, over: over) }
        if n.name == "a", v["href"] != nil { (l.color, l.isUnder) = (CGColor(srgbRed: 0, green: 0, blue: 238.0 / 255, alpha: 1), true) }
        // What old pages say beside the element.
        if n.name == "font" {
            if let c = v["color"] { Self.apply("color", c, &l, over: over) }
            if let f = v["face"] { l.families = Self.families(f) }
            if let s = v["size"] { let at = (s.hasPrefix("+") || s.hasPrefix("-") ? 3 : 0) + (Int(s) ?? 3); l.size = [9, 9, 10, 12, 14, 18, 24, 37][max(1, min(7, at))] }
        }
        if let c = v["bgcolor"] { Self.apply("background-color", c, &l, over: over) }
        if n.name == "body", let c = v["text"] { Self.apply("color", c, &l, over: over) }
        if n.name == "table" {
            l.centres = over.centres
            // Words in a table are where they usually are, whatever is around it, but the table itself may be in the middle.
            if let b = v["border"] { let w = b.isEmpty ? 1 : Int(b) ?? 1; (l.thick, l.lined) = ([CGFloat](repeating: CGFloat(w), count: 4), [Bool](repeating: w > 0, count: 4)) }
            if let s = v["cellspacing"].flatMap({ Self.length($0, l.size, bare: true) }) { l.spacing = s }
            if let a = v["align"]?.lowercased() { l.centres = a == "center" }
        } else if n.name != "img", let a = v["align"] { Self.apply("text-align", a.lowercased() == "center" ? "-webkit-center" : a, &l, over: over) }
        if n.name == "td" || n.name == "th", let t = sequence(first: n, next: \.over).first(where: { $0.name == "table" }) {
            if let p = t.values["cellpadding"].flatMap({ Self.length($0, l.size, bare: true) }) { l.padding = [p, p, p, p] }
            if let b = t.values["border"], b != "0" { (l.thick, l.lined) = ([1, 1, 1, 1], [true, true, true, true]) }
        }
        if let a = v["valign"]?.lowercased() { l.lies = a }
        if n.name == "abbr" || n.name == "acronym", v["title"] != nil { l.isUnder = true }
        if let d = v["dir"] { l.isLeftward = d.lowercased() == "rtl" }
        if let t = v["type"], ["ol", "ul", "li"].contains(n.name) { l.mark = ["1": "decimal", "a": "lower-alpha", "A": "upper-alpha", "i": "lower-roman", "I": "upper-roman"][t] ?? t.lowercased() }
        if n.name == "ul", v["type"] == nil { var up = n.over, deep = 0; while let one = up { if one.name == "ul" || one.name == "ol" { deep += 1 }; up = one.over }; l.mark = ["disc", "circle", "square"][min(deep, 2)] }
        // Lists in lists keep nothing free above and below.
        if ["ul", "ol"].contains(n.name) { var up = n.over; while let one = up { if one.name == "ul" || one.name == "ol" { (l.margin[0], l.margin[2]) = (0, 0); break }; up = one.over } }
        // Lengths may be as many times the size of the letters, which is said somewhere among them.
        for one in said where one.key == "font-size" || one.key == "font" { Self.apply(one.key, one.value, &l, over: over) }
        if said.contains(where: { $0.key == "font-size" || $0.key == "font" }) { for (k, s) in Self.usual[n.name] ?? [] where k.hasPrefix("margin") { Self.apply(k, s, &l, over: over) } }
        for one in said where one.key != "font-size" && one.key != "font" { Self.apply(one.key, one.value, &l, over: over) }
        return l
    }
}
