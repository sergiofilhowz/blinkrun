import CoreGraphics
@_spi(Modules) import CoreText
import Foundation

/// The text of a page: every block is a paragraph, and blanks in a row are one.
nonisolated struct HtmlText {
    let out = NSMutableAttributedString()
    private let sheet: HtmlSheet, base: URL?
    /// Whether the last letter is a blank that the next one may replace.
    private var isSoft = false
    private struct Item { let list: NSTextList, isCounted: Bool; var next: Int }
    private var lists: [Item] = []
    /// What a list's item puts before its first words.
    private var marker: String?

    static func text(of page: HtmlReader, base: URL?) -> NSMutableAttributedString {
        var t = HtmlText(sheet: HtmlSheet(page.sheet), base: base)
        let root = t.sheet.look(of: page.root, in: HtmlLook()), body = t.sheet.look(of: page.body, in: root)
        t.go(page.body, body, Block())
        return t.out
    }
    private init(sheet s: HtmlSheet, base u: URL?) { (sheet, base) = (s, u) }

    /// The paragraph that words stand in, and the link around them.
    private struct Block { var look = HtmlLook(), head: CGFloat = 0, after: CGFloat = 0, level = 0, link: String? }

    private var last: UInt16? { out.length > 0 ? (out.string as NSString).character(at: out.length - 1) : nil }
    private var isFresh: Bool { switch last { case nil, 10, 13, 9, 0x2028, 0x2029, 12: true; default: false } }

    private mutating func go(_ n: HtmlNode, _ l: HtmlLook, _ b: Block) {
        for one in n.under {
            if one.name.isEmpty { put(one.words, l, b); continue }
            let look = sheet.look(of: one, in: l)
            if look.display == "none" { continue }
            var b = b
            switch one.name {
            case "br": add("\u{2028}", l, b); isSoft = true; continue
            case "img": picture(one, look, b); continue
            case "hr": end(l, b); add("\n", l, b); continue
            case "a": if let to = one.values["href"] { b.link = to }
            case "input", "button", "select": break
            default: break
            }
            let isBlock = !look.display.hasPrefix("inline") && look.display != "contents"
            guard isBlock else { go(one, look, b); continue }
            end(l, b)
            (b.look, b.after, b.level) = (look, look.margin[2], one.name.count == 2 && one.name.hasPrefix("h") ? Int(one.name.dropFirst()) ?? 0 : 0)
            b.head += look.margin[3] + (one.name == "ul" || one.name == "ol" ? 0 : look.padding[3])
            switch one.name {
            case "ul", "ol", "menu", "dir":
                let from = one.values["start"].flatMap(Int.init) ?? 1, kind = ["none": ""][look.mark] ?? "{\(look.mark)}"
                let list = NSTextList(markerFormat: .init(kind), options: 0)
                list.startingItemNumber = from
                lists.append(Item(list: list, isCounted: list.isOrdered, next: from))
                let from2 = out.length
                go(one, look, b)
                lists.removeLast()
                // What a list keeps free under it comes after its last item.
                if lists.isEmpty, look.margin[2] > 0, out.length > from2 { under(look.margin[2]) }
                isSoft = false
                continue
            case "li":
                if !lists.isEmpty {
                    if let n = one.values["value"].flatMap(Int.init) { lists[lists.count - 1].next = n }
                    marker = lists[lists.count - 1].list.marker(forItemNumber: lists[lists.count - 1].next)
                    lists[lists.count - 1].next += 1
                }
            default: break
            }
            go(one, look, b)
            marker = nil
            end(look, b)
        }
    }
    /// Gives the last paragraph so much room under it.
    private func under(_ h: CGFloat) {
        let r = (out.string as NSString).paragraphRange(for: NSRange(location: out.length - 1, length: 0))
        guard let p = (out.attribute(.paragraphStyle, at: r.location, effectiveRange: nil) as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle else { return }
        p.paragraphSpacing = max(p.paragraphSpacing, h)
        out.addAttribute(.paragraphStyle, value: p, range: r)
    }
    /// Ends the paragraph, if there is anything in it.
    private mutating func end(_ l: HtmlLook, _ b: Block) {
        guard let last, last != 10 else { return }
        if isSoft, last == 32 || last == 0x2028 { out.deleteCharacters(in: NSRange(location: out.length - 1, length: 1)) }
        let a = out.length > 0 ? out.attributes(at: out.length - 1, effectiveRange: nil).filter { $0.key != .attachment } : attributes(l, b)
        out.append(NSAttributedString(string: "\n", attributes: a))
        isSoft = false
    }
    private mutating func add(_ s: String, _ l: HtmlLook, _ b: Block) {
        if let m = marker {
            marker = nil
            out.append(NSAttributedString(string: m.isEmpty ? "\t" : "\t\(m)\t", attributes: attributes(b.look, b)))
        }
        out.append(NSAttributedString(string: s, attributes: attributes(l, b)))
        isSoft = false
    }
    private mutating func put(_ s: String, _ l: HtmlLook, _ b: Block) {
        if case .pre = l.space { add(s, l, b); return }
        var t = "", blank = false, fresh = (isFresh || isSoft) && marker == nil || marker != nil
        for c in s.unicodeScalars {
            if c == "\n", case .preLine = l.space { t += "\u{2028}"; (blank, fresh) = (false, true); continue }
            if c == " " || c == "\n" || c == "\t" || c == "\r" || c == "\u{c}" { blank = !fresh; continue }
            if blank { t += " " }
            t.unicodeScalars.append(c)
            (blank, fresh) = (false, false)
        }
        if blank { t += " " }
        if t.isEmpty { return }
        switch l.transform {
        case "uppercase": t = t.uppercased()
        case "lowercase": t = t.lowercased()
        case "capitalize": t = Self.capitals(t)
        default: break
        }
        add(t, l, b)
        isSoft = blank
    }
    private static func capitals(_ s: String) -> String { var out = "", fresh = true; for c in s { out += fresh && c.isLetter ? c.uppercased() : String(c); fresh = c.isWhitespace || c == "-" || fresh && !c.isLetter && !c.isNumber }; return out }

    private func address(_ s: String) -> URL? { let s = s.trimmingCharacters(in: .whitespacesAndNewlines); return URL(string: s, relativeTo: base)?.absoluteURL }
    private mutating func picture(_ n: HtmlNode, _ l: HtmlLook, _ b: Block) {
        let data = n.values["src"].flatMap(address).flatMap { u -> Data? in
            guard u.scheme == "data" else { return try? Data(contentsOf: u) }
            let s = u.absoluteString
            guard let c = s.firstIndex(of: ",") else { return nil }
            let rest = String(s[s.index(after: c)...])
            return s[..<c].hasSuffix(";base64") ? Data(base64Encoded: rest.removingPercentEncoding ?? rest, options: .ignoreUnknownCharacters) : (rest.removingPercentEncoding ?? rest).data(using: .utf8)
        }
        let wide = l.width ?? n.values["width"].flatMap { HtmlSheet.length($0, l.size, bare: true) }, high = l.height ?? n.values["height"].flatMap { HtmlSheet.length($0, l.size, bare: true) }
        guard data != nil || wide != nil || high != nil else { if let alt = n.values["alt"], !alt.isEmpty { put(alt, l, b) }; return }
        nonisolated(unsafe) var all = attributes(l, b)
        MainActor.assumeIsolated {
            let a = NSTextAttachment(data: data, ofType: data == nil ? nil : data!.starts(with: [0xFF, 0xD8]) ? "public.jpeg" : "public.png"), own = data.flatMap { UIImage(data: $0) }?.size ?? .zero
            let w = wide ?? high.map { own.height > 0 ? own.width * $0 / own.height : 0 } ?? own.width, h = high ?? wide.map { own.width > 0 ? own.height * $0 / own.width : 0 } ?? own.height
            a.bounds = CGRect(x: 0, y: 0, width: w, height: h)
            all[.attachment] = a
        }
        add("", l, b)
        out.append(NSAttributedString(string: "\u{FFFC}", attributes: all))
        isSoft = false
    }

    private func attributes(_ l: HtmlLook, _ b: Block) -> [NSAttributedString.Key: Any] {
        var a: [NSAttributedString.Key: Any] = [.font: Self.font(l), .foregroundColor: UIColor(cgColor: l.color), .kern: l.kern, .strokeColor: UIColor(cgColor: l.stroke.color ?? l.color), .strokeWidth: l.size > 0 ? l.stroke.width * 100 / l.size : 0, .paragraphStyle: paragraph(l, b)]
        if let g = l.ground, l.display.hasPrefix("inline") { a[.backgroundColor] = UIColor(cgColor: g) }
        if l.isUnder { a[.underlineStyle] = 1 }
        if l.isStruck { a[.strikethroughStyle] = 1 }
        switch l.lift { case .none: break; case .up: a[.baselineOffset] = l.size / 2; case .down: a[.baselineOffset] = -l.size / 4 }
        if let to = b.link { a[.link] = address(to) ?? to as Any }
        if let s = l.shadow { let o = NSShadow(); o.shadowOffset = CGSize(width: s.x, height: s.y); o.shadowBlurRadius = s.blur; o.shadowColor = UIColor(cgColor: s.color); a[.shadow] = o }
        return a
    }
    private func paragraph(_ l: HtmlLook, _ b: Block) -> NSParagraphStyle {
        let p = NSMutableParagraphStyle(), k = b.look
        (p.alignment, p.paragraphSpacing, p.defaultTabInterval, p.tabStops) = (k.alignment, b.after, 36, [])
        p.baseWritingDirection = k.isLeftward ? .rightToLeft : .leftToRight
        switch k.high { case .usual: break; case .points(let n): (p.minimumLineHeight, p.maximumLineHeight) = (n, n); case .times(let n): p.minimumLineHeight = n * k.size }
        if k.hyphenates { p.hyphenationFactor = 1 }
        if case .noWrap = k.space { p.lineBreakMode = .byClipping }
        (p.headIndent, p.firstLineHeadIndent) = (b.head, b.head + k.indent)
        if !lists.isEmpty {
            let deep = CGFloat(lists.count) * 36
            p.textLists = lists.map(\.list)
            (p.headIndent, p.firstLineHeadIndent) = (deep, 0)
            p.tabStops = [NSTextTab(textAlignment: .left, location: deep - 25), NSTextTab(textAlignment: .natural, location: deep)]
        }
        return p
    }

    static func font(_ l: HtmlLook) -> UIFont {
        let weight = CTFont.weight(css: CGFloat(l.weight))
        for name in l.families {
            switch name.lowercased() {
            case "-apple-system", "system-ui", "ui-sans-serif", "blinkmacsystemfont": return system(l, weight, nil)
            case "ui-serif": return system(l, weight, .serif)
            case "ui-rounded": return system(l, weight, .rounded)
            case "ui-monospace": return system(l, weight, .monospaced)
            case let n:
                let family = ["sans-serif": "Helvetica", "serif": "Times New Roman", "times": "Times New Roman", "monospace": "Courier", "cursive": "Snell Roundhand", "fantasy": "Papyrus"][n] ?? name
                let isFamily = UIFont.familyNames.contains { $0.lowercased() == family.lowercased() }
                guard let f = UIFont(name: family, size: l.size) else { if family.hasPrefix(".SF") { return system(l, weight, nil) }; continue }
                // By the name of one font: that one, and of its family the bold or the leaning one if that is asked for too.
                let own = f.fontDescriptor.symbolicTraits
                var t = own
                if l.isItalic { t.insert(.traitItalic) }
                if l.weight >= 600 { t.insert(.traitBold) }
                if isFamily, l.weight != 400, l.weight != 700 { return UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: f.familyName, .traits: [UIFontDescriptor.TraitKey.weight: weight, UIFontDescriptor.TraitKey.symbolic: l.isItalic ? 1 : 0]]), size: l.size) }
                return t == own ? f : f.fontDescriptor.withSymbolicTraits(t).map { UIFont(descriptor: $0, size: l.size) } ?? f
            }
        }
        var l = l
        l.families = ["Times New Roman"]
        return font(l)
    }
    private static func system(_ l: HtmlLook, _ weight: CGFloat, _ design: UIFontDescriptor.SystemDesign?) -> UIFont {
        var d = UIFont.systemFont(ofSize: l.size, weight: UIFont.Weight(weight)).fontDescriptor
        if let design { d = d.withDesign(design) ?? d }
        if l.isItalic { d = d.withSymbolicTraits(d.symbolicTraits.union(.traitItalic)) ?? d }
        return UIFont(descriptor: d, size: l.size)
    }
}
