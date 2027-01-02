import CoreGraphics
@_spi(Modules) import CoreText
import Foundation

/// The text of a page: every block is a paragraph, and blanks in a row are one.
nonisolated struct HtmlText {
    let out = NSMutableAttributedString()
    let sheet: HtmlSheet
    private let base: URL?
    /// Whether the last letter is a blank that the next one may replace.
    private var isSoft = false
    private var lists: [NSTextList] = [], quotes = 0
    /// An element keeps the lists that it was in when its first words came, also for those that come after them.
    private var within: [ObjectIdentifier: [NSTextList]] = [:]

    /// The cells that words stand in, those of all tables so far, and how wide the page is there: 800 points, as Apple's is.
    private var cells: [NSTextTableBlock] = [], places: [ObjectIdentifier: NSTextTableBlock] = [:], room: CGFloat = 800

    static func text(of page: HtmlReader, base: URL?) -> (NSMutableAttributedString, ground: UIColor?) {
        var t = HtmlText(sheet: HtmlSheet(page.sheet, isOld: page.isOld), base: base)
        var root = t.sheet.look(of: page.root, in: HtmlLook())
        root.ground = nil
        var body = t.sheet.look(of: page.body, in: root)
        let ground = body.ground
        // The page's own colour isn't that of its words.
        body.ground = nil
        t.room -= body.margin[1] + body.margin[3] + body.padding[1] + body.padding[3]
        t.go(page.body, body, Block(of: page.body, body))
        return (t.out, ground.map { UIColor(cgColor: $0) })
    }
    /// Addresses that lack a beginning get one that leads nowhere.
    private init(sheet s: HtmlSheet, base u: URL?) { (sheet, base) = (s, u ?? URL(string: "applewebdata://\(UUID().uuidString)")) }

    /// The element whose paragraph words stand in, and the link around them.
    private struct Block {
        let of: HtmlNode
        var look: HtmlLook, link: String?
        init(of n: HtmlNode, _ l: HtmlLook) { (of, look) = (n, l) }
        /// Only these keep room around them, and have lines and not paragraphs where they are broken.
        var isParagraph: Bool { of.name == "p" || of.name == "li" || of.name.count == 2 && of.name.hasPrefix("h") }
    }

    private var last: UInt16? { out.length > 0 ? (out.string as NSString).character(at: out.length - 1) : nil }
    private var isFresh: Bool { switch last { case nil, 10, 13, 9, 0x2028, 0x2029, 12: true; default: false } }

    private mutating func go(_ n: HtmlNode, _ l: HtmlLook, _ b: Block) {
        for one in n.under {
            if one.name.isEmpty { put(one.words, l, b); continue }
            let look = sheet.look(of: one, in: l)
            if look.display == "none" { continue }
            var b = b
            switch one.name {
            case "br": add(b.isParagraph ? "\u{2028}" : "\n", look, b); isSoft = true; continue
            case "img": picture(one, look, b); continue
            case "a": if let to = one.values["href"], !to.isEmpty, !to.hasPrefix("#") { b.link = to }
            case "input": if let v = one.values["value"], !v.isEmpty, ["text", nil].contains(one.values["type"]?.lowercased()) { add(v, look, b) }; continue
            case "q":
                add(quotes % 2 == 0 ? "\u{201C}" : "\u{2018}", look, b)
                quotes += 1
                go(one, look, b)
                quotes -= 1
                add(quotes % 2 == 0 ? "\u{201D}" : "\u{2019}", look, b)
                continue
            default: break
            }
            let isBlock = !look.display.hasPrefix("inline") && look.display != "contents", isList = one.name == "ul" || one.name == "ol"
            guard isBlock else { go(one, look, b); continue }
            // What an item of a list has in it stands in lines of the same paragraph.
            if !lists.isEmpty, look.display == "block", !isList, one.name != "li" {
                let link = b.link
                b = Block(of: one, look)
                b.link = link
                go(one, look, b)
                end("\u{2028}", look, b)
                continue
            }
            if let last, last != 10 {
                if isSoft, last == 32 || last == 0x2028 { out.deleteCharacters(in: NSRange(location: out.length - 1, length: 1)) }
                // It looks as what stands before it.
                out.append(NSAttributedString(string: "\n", attributes: out.attributes(at: out.length - 1, effectiveRange: nil).filter { $0.key != .attachment }))
            }
            let link = b.link
            b = Block(of: one, look)
            b.link = link
            let from = out.length, was = room
            if look.display == "table" || look.display == "inline-table" { for (n, c) in self.cells(one, look, room) { places[ObjectIdentifier(n)] = c } }
            let cell = look.display == "table-cell" ? places[ObjectIdentifier(one)] : nil
            if let cell { cells.append(cell); room = cell.contentWidth } else if !look.display.hasPrefix("table") { room = look.width ?? max(0, room - [look.margin, look.padding, look.borders].reduce(0) { $0 + $1[1] + $1[3] }) }
            // The numbers and dots of a list are in its paragraphs' style, and not among the words.
            if isList {
                let list = NSTextList(markerFormat: .init("{\(look.mark)}" + (one.name == "ol" ? "." : "")), options: 0)
                list.startingItemNumber = one.values["start"].flatMap(Int.init) ?? 1
                lists.append(list)
            }
            go(one, look, b)
            // What is empty is a paragraph too.
            if out.length == from || last != 10 { end("\n", look, b) }
            if isList { lists.removeLast() }
            if cell != nil { cells.removeLast() }
            room = was
            isSoft = false
        }
    }
    private mutating func add(_ s: String, _ l: HtmlLook, _ b: Block) {
        for n in sequence(first: b.of, next: \.over) where within[ObjectIdentifier(n)] == nil { within[ObjectIdentifier(n)] = lists }
        var a = attributes(l, b)
        if sequence(first: b.of, next: \.over).contains(where: { $0.name == "blockquote" }) { a[.presentationIntentAttributeName] = Self.quoted }
        out.append(NSAttributedString(string: s, attributes: a))
        isSoft = false
    }
    /// What a block ends with is its own, and not of those around it.
    private mutating func end(_ s: String, _ l: HtmlLook, _ b: Block) {
        if within[ObjectIdentifier(b.of)] == nil { within[ObjectIdentifier(b.of)] = lists }
        var a = attributes(l, b)
        if b.of.name == "blockquote" { a[.presentationIntentAttributeName] = Self.quoted }
        out.append(NSAttributedString(string: s, attributes: a))
        isSoft = false
    }
    private static let quoted = PresentationIntent(.blockQuote, identity: 1)
    private mutating func put(_ s: String, _ l: HtmlLook, _ b: Block) {
        if case .pre = l.space { add(s, l, b); return }
        var t = "", blank = false, fresh = isFresh || isSoft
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

    /// As browsers have it: a server alone is its first page.
    private func address(_ s: String) -> URL? {
        guard let u = URL(string: s.trimmingCharacters(in: .whitespacesAndNewlines), relativeTo: base)?.absoluteURL, var c = URLComponents(url: u, resolvingAgainstBaseURL: true) else { return nil }
        guard let host = c.host, !host.isEmpty else { return u }
        (c.scheme, c.host) = (c.scheme?.lowercased(), host.lowercased())
        if c.path.isEmpty { c.path = "/" }
        return c.url ?? u
    }
    private mutating func picture(_ n: HtmlNode, _ l: HtmlLook, _ b: Block) {
        let data = n.values["src"].flatMap(address).flatMap { u -> Data? in
            guard u.scheme == "data" else { return try? Data(contentsOf: u) }
            let s = u.absoluteString
            guard let c = s.firstIndex(of: ",") else { return nil }
            let rest = String(s[s.index(after: c)...])
            return s[..<c].hasSuffix(";base64") ? Data(base64Encoded: rest.removingPercentEncoding ?? rest, options: .ignoreUnknownCharacters) : (rest.removingPercentEncoding ?? rest).data(using: .utf8)
        }
        // One that can't be had isn't there at all.
        guard data.flatMap({ UIImage(data: $0) }) != nil else { return }
        let wide = l.width ?? n.values["width"].flatMap { HtmlSheet.length($0, l.size, bare: true) }, high = l.height ?? n.values["height"].flatMap { HtmlSheet.length($0, l.size, bare: true) }
        nonisolated(unsafe) var all = attributes(l, b)
        MainActor.assumeIsolated {
            let isPhoto = data!.starts(with: [0xFF, 0xD8]), a = NSTextAttachment(data: nil, ofType: isPhoto ? "public.jpeg" : "public.png"), file = FileWrapper(regularFileWithContents: data!), from = n.values["src"].flatMap(address)
            file.preferredFilename = from.flatMap { $0.scheme == "data" || $0.lastPathComponent.isEmpty ? nil : $0.lastPathComponent } ?? "unknown." + (isPhoto ? "jpeg" : "png")
            a.fileWrapper = file
            let own = data.flatMap { UIImage(data: $0) }?.size ?? .zero
            let w = wide ?? high.map { own.height > 0 ? own.width * $0 / own.height : 0 } ?? own.width, h = high ?? wide.map { own.width > 0 ? own.height * $0 / own.width : 0 } ?? own.height
            a.bounds = CGRect(x: 0, y: 0, width: w, height: h)
            all[.attachment] = a
        }
        add("", l, b)
        out.append(NSAttributedString(string: "\u{FFFC}", attributes: all))
        isSoft = false
    }

    private func attributes(_ l: HtmlLook, _ b: Block) -> [NSAttributedString.Key: Any] {
        func number(_ x: CGFloat) -> NSNumber { NSNumber(value: Double(x)) }
        // How far apart its letters stand gets lost, as with Apple. What can't be seen is black.
        let color = l.color.alpha > 0 ? l.color : CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)
        var a: [NSAttributedString.Key: Any] = [.font: Self.font(l), .foregroundColor: UIColor(cgColor: color), .kern: number(0), .strokeColor: UIColor(cgColor: l.stroke.color ?? color), .strokeWidth: number(l.size > 0 ? l.stroke.width * 100 / l.size : 0), .paragraphStyle: paragraph(l, b)]
        if l.display != "table-cell", let g = l.ground { a[.backgroundColor] = UIColor(cgColor: g) }
        if l.isUnder { a[.underlineStyle] = NSNumber(value: 1) }
        if l.isStruck { a[.strikethroughStyle] = NSNumber(value: 1) }
        switch l.lift { case .none: break; case .up: a[.superscript] = NSNumber(value: 1); case .down: a[.superscript] = NSNumber(value: -1); case .by(let n): a[.baselineOffset] = number(n) }
        if let to = b.link { a[.link] = address(to) ?? to as Any }
        if let s = l.shadow { let o = NSShadow(); o.shadowOffset = CGSize(width: s.x, height: s.y); o.shadowBlurRadius = s.blur; o.shadowColor = UIColor(cgColor: s.color); a[.shadow] = o }
        return a
    }
    private func paragraph(_ l: HtmlLook, _ b: Block) -> NSParagraphStyle {
        let p = NSMutableParagraphStyle(), k = b.look
        (p.alignment, p.defaultTabInterval, p.tabStops) = (k.alignment, 36, [])
        p.baseWritingDirection = k.isLeftward ? .rightToLeft : .leftToRight
        switch l.high { case .usual: break; case .points(let n): p.minimumLineHeight = n; case .times(let n): p.minimumLineHeight = n * l.size }
        if k.hyphenates { p.hyphenationFactor = 1 }
        if b.isParagraph {
            // Browsers count in parts of a sixty-fourth.
            func part(_ x: CGFloat) -> CGFloat { (x * 64).rounded(.down) / 64 }
            (p.paragraphSpacing, p.headIndent, p.tailIndent) = (part(k.margin[2]), part(k.margin[3]), -part(k.margin[1]))
            if k.indent != 0, k.alignment != .center { p.firstLineHeadIndent = max(0, p.headIndent + k.indent) }
        }
        (p.textLists, p.textBlocks) = (within[ObjectIdentifier(b.of)] ?? lists, cells)
        return p
    }

    static func font(_ given: HtmlLook) -> UIFont {
        // Almost whole points are whole.
        var l = given
        if abs(l.size - l.size.rounded()) < 0.05 { l.size = l.size.rounded() }
        let weight = CTFont.weight(css: CGFloat(l.weight))
        for name in l.families {
            switch name.lowercased() {
            case "-apple-system", "system-ui", "ui-sans-serif", "blinkmacsystemfont": return system(l, weight, nil)
            case let n where HtmlSheet.styles[n] != nil:
                let d = UIFont.preferredFont(forTextStyle: HtmlSheet.styles[n]!).fontDescriptor
                var t = d.symbolicTraits
                if l.isItalic { t.insert(.traitItalic) }
                if l.weight >= 600 { t.insert(.traitBold) }
                return UIFont(descriptor: t == d.symbolicTraits ? d : d.withSymbolicTraits(t) ?? d, size: l.size)
            case "ui-serif": return system(l, weight, .serif)
            case "ui-rounded": return system(l, weight, .rounded)
            case "ui-monospace": return system(l, weight, .monospaced)
            case let n:
                let family = ["sans-serif": "Helvetica", "serif": "Times New Roman", "times": "Times New Roman", "monospace": "Courier", "cursive": "Snell Roundhand", "fantasy": "Papyrus"][n] ?? name
                let isFamily = UIFont.familyNames.contains { $0.lowercased() == family.lowercased() }
                // The system's own isn't had by its name.
                guard !family.hasPrefix("."), let f = UIFont(name: family, size: l.size) else { continue }
                // By the name of one font: that one, and of its family the bold or the leaning one if that is asked for too.
                let own = f.fontDescriptor.symbolicTraits
                var t = own
                if l.isItalic { t.insert(.traitItalic) }
                if l.weight >= 600 { t.insert(.traitBold) }
                if isFamily, l.weight != 400, l.weight != 700 {
                    let some = UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: f.familyName, .traits: [UIFontDescriptor.TraitKey.weight: weight, UIFontDescriptor.TraitKey.symbolic: l.isItalic ? 1 : 0]]), size: l.size)
                    // A little more than usual isn't bold where a family has nothing between them.
                    if l.weight > 500 || !some.fontDescriptor.symbolicTraits.contains(.traitBold) { return UIFont(name: some.fontName, size: l.size) ?? some }
                }
                return t == own ? f : f.fontDescriptor.withSymbolicTraits(t).map { UIFont(descriptor: $0, size: l.size) } ?? f
            }
        }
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
extension NSAttributedString.Key { nonisolated static let superscript = Self("NSSuperScript") }
