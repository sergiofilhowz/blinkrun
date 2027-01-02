import CoreGraphics
@_spi(Modules) import CoreText
import Foundation

// Texts with looks out of files and back: HTML, RTF and plain words.

extension NSAttributedString {
    @_foreign("NSAttributedStringDocumentType") public nonisolated struct DocumentType: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let plain = Self(rawValue: "NSPlainText"), rtf = Self(rawValue: "NSRTF"), rtfd = Self(rawValue: "NSRTFD"), html = Self(rawValue: "NSHTML")
    }
    @_foreign("NSAttributedStringDocumentAttributeKey") public nonisolated struct DocumentAttributeKey: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let cocoaVersionDocumentAttribute = Self(rawValue: "CocoaRTFVersion"), defaultFontExcluded = Self(rawValue: "DefaultFontExcluded")
        public static let documentType = Self(rawValue: "DocumentType"), characterEncoding = Self(rawValue: "CharacterEncoding"), defaultAttributes = Self(rawValue: "DefaultAttributes"), paperSize = Self(rawValue: "PaperSize"), paperMargin = Self(rawValue: "PaperMargin")
        public static let viewSize = Self(rawValue: "ViewSize"), viewZoom = Self(rawValue: "ViewZoom"), viewMode = Self(rawValue: "ViewMode"), readOnly = Self(rawValue: "ReadOnly"), backgroundColor = Self(rawValue: "BackgroundColor"), hyphenationFactor = Self(rawValue: "HyphenationFactor")
        public static let defaultTabInterval = Self(rawValue: "DefaultTabInterval"), textLayoutSections = Self(rawValue: "NSTextLayoutSectionsAttribute"), textScaling = Self(rawValue: "TextScaling"), sourceTextScaling = Self(rawValue: "SourceTextScaling"), defaultAttributesSource = Self(rawValue: "DefaultAttributesSource")
    }
    @_foreign("NSAttributedStringDocumentReadingOptionKey") public nonisolated struct DocumentReadingOptionKey: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let documentType = Self(rawValue: "DocumentType"), characterEncoding = Self(rawValue: "CharacterEncoding"), defaultAttributes = Self(rawValue: "DefaultAttributes"), targetTextScaling = Self(rawValue: "TargetTextScaling"), sourceTextScaling = Self(rawValue: "SourceTextScaling")
        public init(_ rawValue: String) { self.rawValue = rawValue }
        static let baseURL = Self(rawValue: "BaseURL")
        public static let textKit1ListMarkerFormatDocumentOption = Self(rawValue: "TextKit1ListMarkerFormat")
    }
    public nonisolated convenience init(data d: Data, options o: [DocumentReadingOptionKey: Any] = [:], documentAttributes known: AutoreleasingUnsafeMutablePointer<NSDictionary?>?) throws {
        let (t, a) = try Documents.read(d, o)
        known?.pointee = a as NSDictionary
        self.init(attributedString: t)
    }
    public nonisolated convenience init(url u: URL, options o: [DocumentReadingOptionKey: Any] = [:], documentAttributes known: AutoreleasingUnsafeMutablePointer<NSDictionary?>?) throws {
        try self.init(data: try Data(contentsOf: u), options: Documents.options(o, of: u), documentAttributes: known)
    }
    public nonisolated func data(from r: NSRange, documentAttributes a: [DocumentAttributeKey: Any] = [:]) throws -> Data {
        let t = attributedSubstring(from: r)
        switch a[.documentType].map(Documents.type) {
        case .plain?:
            guard let d = t.string.data(using: Documents.encoding(a[.characterEncoding]) ?? .macOSRoman) else { throw CocoaError(.fileWriteInapplicableStringEncoding) }
            return t.length == 0 ? Data() : d
        case .html?: return Data(HtmlWriter(t).page.utf8)
        case .rtf?: return Data(RtfWriter(t, a).page.utf8)
        case .rtfd?: unready("writing a text with its pictures (RTFD)")
        default: throw CocoaError(.fileWriteUnknown)
        }
    }
}
extension NSAttributedString {
    public nonisolated func fileWrapper(from r: NSRange, documentAttributes a: [DocumentAttributeKey: Any] = [:]) throws -> FileWrapper { FileWrapper(regularFileWithContents: try data(from: r, documentAttributes: a)) }
}
extension NSMutableAttributedString {
    public nonisolated func read(from d: Data, options o: [NSAttributedString.DocumentReadingOptionKey: Any] = [:], documentAttributes known: AutoreleasingUnsafeMutablePointer<NSDictionary?>?) throws { setAttributedString(try NSAttributedString(data: d, options: o, documentAttributes: known)) }
    public nonisolated func read(from u: URL, options o: [NSAttributedString.DocumentReadingOptionKey: Any] = [:], documentAttributes known: AutoreleasingUnsafeMutablePointer<NSDictionary?>?) throws { setAttributedString(try NSAttributedString(url: u, options: o, documentAttributes: known)) }
}

nonisolated enum Documents {
    typealias Key = NSAttributedString.DocumentReadingOptionKey
    static func type(_ x: Any) -> NSAttributedString.DocumentType { x as? NSAttributedString.DocumentType ?? .init(rawValue: x as? String ?? "") }
    static func encoding(_ x: Any?) -> String.Encoding? { x as? String.Encoding ?? (x as? NSNumber).map { String.Encoding(rawValue: $0.uintValue) } }
    /// A file says by its name what it is, and where the pictures are that it names.
    static func options(_ o: [Key: Any], of u: URL) -> [Key: Any] {
        var o = o
        if o[.documentType] == nil { switch u.pathExtension.lowercased() { case "html", "htm": o[.documentType] = NSAttributedString.DocumentType.html; case "rtf": o[.documentType] = NSAttributedString.DocumentType.rtf; case "rtfd": unready("reading a text with its pictures (RTFD)"); default: break } }
        o[.baseURL] = u
        return o
    }
    /// The paper of a text that says nothing of it: an American letter.
    static let paper: [String: Any] = ["PaperSize": CGSize(width: 612, height: 792), "PaperMargin": UIEdgeInsets(top: 72, left: 90, bottom: 72, right: 90), "TopMargin": 72, "LeftMargin": 90, "BottomMargin": 72, "RightMargin": 90]
    static func read(_ d: Data, _ o: [Key: Any]) throws -> (NSAttributedString, [String: Any]) {
        let start = String(decoding: d.prefix(1024), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let kind = o[.documentType].map(type) ?? (start.hasPrefix("{\\rtf") ? .rtf : start.hasPrefix("<!doctype html") || start.hasPrefix("<html") ? .html : .plain)
        switch kind {
        case .html:
            let page = HtmlReader.read(words(d, o)), (t, ground) = HtmlText.text(of: page, base: o[.baseURL] as? URL)
            var known = paper.merging(["DocumentType": "NSHTML", "UTI": "public.html", "Converted": -1]) { $1 }
            if !page.title.isEmpty { known["NSTitleDocumentAttribute"] = page.title }
            if let ground { known["BackgroundColor"] = ground }
            return (t, known)
        case .rtf:
            let (t, known) = try RtfReader.read(d)
            return (t, known.merging(["DocumentType": "NSRTF", "UTI": "public.rtf"]) { a, _ in a })
        case .plain:
            // The first letters may say how it is written, whatever somebody says; what is no UTF-8 is as old Macs had it.
            let isWide = d.starts(with: [0xFF, 0xFE]) || d.starts(with: [0xFE, 0xFF]), said = encoding(o[.characterEncoding])
            var e = isWide ? .utf16 : said ?? .utf8, s = String(data: d.starts(with: [0xEF, 0xBB, 0xBF]) ? d.dropFirst(3) : d, encoding: e)
            if s == nil, said == nil { e = .macOSRoman; s = String(data: d, encoding: e) }
            guard let s else { throw CocoaError(.fileReadInapplicableStringEncoding, userInfo: [NSStringEncodingErrorKey: e.rawValue]) }
            let a = o[.defaultAttributes] as? [NSAttributedString.Key: Any] ?? [.font: UIFont.systemFont(ofSize: 12)]
            return (NSAttributedString(string: s, attributes: a), ["DocumentType": "NSPlainText", "CharacterEncoding": e.rawValue, "UTI": "public.plain-text"])
        default: unready("reading a text with its pictures (RTFD)")
        }
    }
    /// A page's words by the alphabet that is said, or that it names itself, or else the one that browsers take.
    private static func words(_ d: Data, _ o: [Key: Any]) -> String {
        if let e = encoding(o[.characterEncoding]), let s = String(data: d, encoding: e) { return s }
        if d.starts(with: [0xEF, 0xBB, 0xBF]) { return String(decoding: d.dropFirst(3), as: UTF8.self) }
        let head = String(data: d.prefix(1024), encoding: .isoLatin1)?.lowercased() ?? ""
        if let r = head.range(of: "charset=") {
            let name = head[r.upperBound...].drop { $0 == "\"" || $0 == "'" || $0 == " " }.prefix { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
            if name == "utf-8" || name == "utf8" { return String(decoding: d, as: UTF8.self) }
        }
        return String(data: d, encoding: .windowsCP1252) ?? String(data: d, encoding: .isoLatin1) ?? ""
    }
}

/// A page with a class for each look that a paragraph or some words have.
nonisolated struct HtmlWriter {
    private var paragraphs: [String] = [], spans: [String] = [], lists: [String] = [], tables: [String] = [], cells: [String] = []
    private(set) var page = ""

    init(_ t: NSAttributedString) {
        let s = t.string as NSString
        var body = "", at = 0, open: [NSTextList] = [], inside: [NSTextTableBlock] = []
        while at < s.length {
            let r = s.paragraphRange(for: NSRange(location: at, length: 0))
            at = NSMaxRange(r)
            let words = NSRange(location: r.location, length: r.length - (s.substring(with: r).hasSuffix("\n") ? 1 : 0))
            let style = t.attribute(.paragraphStyle, at: r.location, effectiveRange: nil) as? NSParagraphStyle ?? .default
            // A paragraph has the font of its largest letters.
            var font: UIFont?
            t.enumerateAttribute(.font, in: r, options: []) { f, _, _ in if let f = f as? UIFont, f.pointSize > font?.pointSize ?? 0 { font = f } }
            // So do cells, rows and tables.
            if inside != style.cells {
                while let l = open.popLast() { body += l.isOrdered ? "</ol>\n" : "</ul>\n" }
                body += turn(&inside, style.cells)
            }
            // Lists that this paragraph isn't in end before it, and those that it is in begin.
            var same = 0
            while same < open.count, same < style.textLists.count, open[same] == style.textLists[same] { same += 1 }
            while open.count > same { body += open.removeLast().isOrdered ? "</ol>\n" : "</ul>\n" }
            while open.count < style.textLists.count { let l = style.textLists[open.count]; open.append(l); body += "<\(l.isOrdered ? "ol" : "ul") class=\"\(Self.place(&lists, "list-style-type: \(l.markerFormat.rawValue.trimmingCharacters(in: CharacterSet(charactersIn: "{}.")))", l.isOrdered ? "ol" : "ul"))\">\n" }
            // A colour that all of its letters have is the paragraph's.
            var inks: [UIColor?] = []
            t.enumerateAttribute(.foregroundColor, in: r, options: []) { c, _, _ in let c = c as? UIColor; if !inks.contains(c) { inks.append(c) } }
            let ink = inks.count == 1 ? inks[0] : nil, f = font ?? Self.plain
            // So is that of an edge which isn't drawn.
            var edges: [UIColor?] = []
            t.enumerateAttributes(in: r, options: []) { a, _, _ in let c = (a[.strokeWidth] as? NSNumber)?.doubleValue ?? 0 == 0 ? a[.strokeColor] as? UIColor : nil; if !edges.contains(c) { edges.append(c) } }
            let edge = edges.count == 1 ? edges[0].map { "; -webkit-text-stroke: \(Self.color($0))" } ?? "" : ""
            let tag = open.isEmpty ? "p" : "li", name = Self.place(&paragraphs, Self.rule(style, font, isItem: !open.isEmpty) + (ink.map { "; color: \(Self.color($0))" } ?? "") + edge + (words.length == 0 ? "; min-height: \(Self.n(f.lineHeight + f.leading, 1))px" : ""), tag)
            body += "<\(tag) class=\"\(name)\">"
            if words.length == 0 { body += "<span class=\"\(Self.place(&spans, Self.rule([.font: font ?? Self.plain]), "span"))\"></span><br>" }
            t.enumerateAttributes(in: words, options: []) { a, r, _ in
                let one = "<span class=\"\(Self.place(&spans, Self.rule(a, of: ink), "span"))\">\(Self.plain(s.substring(with: r), isLast: NSMaxRange(r) == NSMaxRange(words)))</span>"
                guard let to = (a[.link] as? URL)?.absoluteString ?? a[.link] as? String else { body += one; return }
                // A link is in what comes before it.
                let end = "</span>", isIn = body.hasSuffix(end)
                if isIn { body.removeLast(end.count) }
                body += "<a href=\"\(Self.plain(to))\">\(one)</a>" + (isIn ? end : "")
            }
            body += "</\(tag)>\n"
        }
        while let l = open.popLast() { body += l.isOrdered ? "</ol>\n" : "</ul>\n" }
        body += turn(&inside, [])
        page = """
        <!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN" "http://www.w3.org/TR/html4/strict.dtd">
        <html>
        <head>
        <meta http-equiv="Content-Type" content="text/html; charset=UTF-8">
        <meta http-equiv="Content-Style-Type" content="text/css">
        <title></title>
        <meta name="Generator" content="Cocoa HTML Writer">
        <style type="text/css">
        \((paragraphs.filter { $0.hasPrefix("p") } + paragraphs.filter { !$0.hasPrefix("p") } + spans + lists + tables + cells).map { $0 + "}\n" }.joined())</style>
        </head>
        <body>
        \(body)</body>
        </html>

        """
    }
    /// What ends and begins between two paragraphs that are in other cells.
    private mutating func turn(_ from: inout [NSTextTableBlock], _ to: [NSTextTableBlock]) -> String {
        var same = 0, out = ""
        while same < from.count, same < to.count, from[same] === to[same] { same += 1 }
        while from.count > same {
            let old = from.removeLast(), next = from.count == same && to.count > same && to[same].table === old.table ? to[same] : nil
            out += "</td>\n" + (next == nil ? "</tr>\n</tbody>\n</table>\n" : next!.row == old.row ? "" : "</tr>\n<tr>\n")
            if let next { out += begin(next); from.append(next); break }
        }
        for c in to[from.count...] {
            let look = Self.edges(c.table.frame)
            out += "<table cellspacing=\"0\" cellpadding=\"0\"" + (look.isEmpty ? "" : " class=\"\(Self.place(&tables, look, "table"))\"") + ">\n<tbody>\n<tr>\n" + begin(c)
            from.append(c)
        }
        return out
    }
    private mutating func begin(_ c: NSTextTableBlock) -> String {
        let f = c.frame, more = c.contentWidth > 0 ? "width: \(Self.n((c.contentWidth * 10).rounded(.down) / 10, 1))px; " : ""
        let look = more + (f.ground.map { "background-color: \(Self.color($0, "background-color")); " } ?? "") + "margin: \(Self.sides(f.margin)); " + (Self.edges(f).isEmpty ? "" : Self.edges(f) + "; ") + "padding: \(Self.sides(f.padding))"
        let spans = (c.columns > 1 ? "colspan=\"\(c.columns)\" " : "") + (c.rows > 1 ? "rowspan=\"\(c.rows)\" " : "")
        return "<td \(spans)valign=\"\(c.verticalAlignment == .top ? "top" : c.verticalAlignment == .middle ? "middle" : "bottom")\" class=\"\(Self.place(&cells, look, "td"))\">\n"
    }
    private static func sides(_ all: [CGFloat]) -> String { all.map { "\(n($0, 1))px" }.joined(separator: " ") }
    private static func edges(_ f: TableFrame) -> String {
        guard f.border.contains(where: { $0 > 0 }) else { return "" }
        return "border-style: solid; border-width: \(sides(f.border)); border-color: " + f.inks.map { color($0 ?? .black) }.joined(separator: " ")
    }
    static let plain = UIFont(name: "Helvetica", size: 12)!
    private static func n(_ x: CGFloat, _ digits: Int) -> String { String(format: "%.\(digits)f", x) }
    /// The class of a look, which is a new one if nothing had it yet.
    private static func place(_ all: inout [String], _ rule: String, _ tag: String) -> String {
        let letter = tag == "span" ? "s" : tag == "table" ? "t" : tag
        if let i = all.firstIndex(where: { $0.hasPrefix(tag + ".") && $0.hasSuffix(" {" + rule) }) { return "\(letter)\(i + 1)" }
        all.append("\(tag).\(letter)\(all.count + 1) {\(rule)")
        return "\(letter)\(all.count)"
    }
    /// Blanks that browsers would make one of, or none at the end, are of the kind that stays.
    private static func plain(_ s: String, isLast: Bool) -> String {
        var out = "", own = "", blanks = 0
        func end(_ all: Bool) {
            guard blanks > 1 || blanks == 1 && all else { own += String(repeating: " ", count: blanks); blanks = 0; return }
            out += plain(own) + "<span class=\"Apple-converted-space\">" + (0..<blanks).map { $0 % 2 == 0 ? "\u{A0}" : " " }.joined() + "</span>"
            (own, blanks) = ("", 0)
        }
        for c in s { if c == " " { blanks += 1 } else { end(false); own.append(c) } }
        end(isLast)
        return out + plain(own)
    }
    private static func plain(_ s: String) -> String {
        var out = ""
        for c in s.unicodeScalars { switch c { case "&": out += "&amp;"; case "<": out += "&lt;"; case ">": out += "&gt;"; case "\"": out += "&quot;"; case "\u{A0}": out += "&nbsp;"; case "\u{2028}": out += "<br>\n"; default: out.unicodeScalars.append(c) } }
        return out
    }
    private static func color(_ x: Any, _ key: String = "color") -> String {
        guard let c = x as? UIColor else { return "#000000" }
        var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        func byte(_ x: CGFloat) -> Int { Int((max(0, min(1, x)) * 255).rounded()) }
        // Who doesn't know how much of a colour is seen reads the first.
        let all = String(format: "#%02x%02x%02x", byte(r), byte(g), byte(b))
        return a < 1 ? "\(all); \(key): rgba(\(byte(r)), \(byte(g)), \(byte(b)), \(String(format: "%g", a)))" : all
    }
    private static func quoted(_ s: String) -> String { s.allSatisfy { $0.isLetter } ? s : "'\(s)'" }
    private static func rule(_ p: NSParagraphStyle, _ f: UIFont?, isItem: Bool) -> String {
        var s = "margin: \(n(p.paragraphSpacingBefore, 1))px \(n(p.tailIndent < 0 ? -p.tailIndent : 0, 1))px \(n(p.paragraphSpacing, 1))px \(n(isItem ? 0 : p.headIndent, 1))px"
        switch p.alignment { case .center: s += "; text-align: center"; case .right: s += "; text-align: right"; case .justified: s += "; text-align: justify"; default: break }
        if !isItem, p.firstLineHeadIndent != p.headIndent { s += "; text-indent: \(n(p.firstLineHeadIndent - p.headIndent, 1))px" }
        if p.minimumLineHeight > 0 { s += "; line-height: \(n(p.minimumLineHeight, 1))px" }
        return s + (f.map { "; font: \(n($0.pointSize, 1))px \(quoted($0.familyName))" } ?? "")
    }
    private static func rule(_ a: [NSAttributedString.Key: Any], of over: UIColor? = nil) -> String {
        let f = a[.font] as? UIFont ?? plain, signs = f.fontDescriptor.symbolicTraits
        // A family stands for its usual letters, and others have the name of their own.
        var s = "font-family: '\(f.fontName.hasPrefix(".") || signs.contains(.traitBold) || signs.contains(.traitItalic) ? f.fontName : f.familyName)'; font-weight: \(signs.contains(.traitBold) ? "bold" : "normal"); font-style: \(signs.contains(.traitItalic) ? "italic" : "normal"); font-size: \(n(f.pointSize, 2))px"
        let under = (a[.underlineStyle] as? NSNumber)?.intValue ?? 0, struck = (a[.strikethroughStyle] as? NSNumber)?.intValue ?? 0
        if under != 0 || struck != 0 { s += "; text-decoration:" + (under != 0 ? " underline" : "") + (struck != 0 ? " line-through" : "") + " " }
        if let lift = (a[.baselineOffset] as? NSNumber)?.doubleValue, lift != 0 { s += "; vertical-align: \(n(lift, 1))px" }
        if let k = (a[.kern] as? NSNumber)?.doubleValue { s += k == 0 ? "; font-kerning: none" : "; letter-spacing: \(n(k, 1))px" }
        // Letters of which only the edge is drawn have nothing in them.
        let edge = (a[.strokeWidth] as? NSNumber)?.doubleValue ?? 0, c = a[.foregroundColor] as? UIColor
        if edge > 0 { s += "; color: rgba(0, 0, 0, 0)" } else if let c, c != over { s += "; color: \(color(c))" }
        if let c = a[.backgroundColor] { s += "; background-color: \(color(c, "background-color"))" }
        if edge != 0 { s += "; -webkit-text-stroke: \(String(format: "%g", abs(edge) / 100 * Double(f.pointSize)))px \(color(a[.strokeColor] ?? c ?? UIColor.black))" }
        return s
    }
}
