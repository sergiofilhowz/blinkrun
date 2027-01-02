import CoreGraphics

// What a file of Interface Builder says of views. Each class reads what is its own, in its `init(coder:)`.

extension BoardCoder {
    // MARK: Values

    /// The case that has this name among `all`, which are in the order of their numbers
    func pick(_ s: String?, _ all: [String], from: Int = 0) -> Int? {
        guard let s else { return nil }
        guard let i = all.firstIndex(of: s) else { NSLog("%@", "blinkrun doesn't know \"\(s)\", which \(file.name) says of <\(at.tag)>"); return nil }
        return i + from
    }
    func rect(_ n: BoardNode) -> CGRect { CGRect(x: n.number("x") ?? 0, y: n.number("y") ?? 0, width: n.number("width") ?? 0, height: n.number("height") ?? 0) }
    func size(_ n: BoardNode) -> CGSize { CGSize(width: n.number("width") ?? 0, height: n.number("height") ?? 0) }
    /// `<edgeInsets>` says its sides by name, `<inset>` as a rectangle does.
    func insets(_ n: BoardNode) -> UIEdgeInsets { UIEdgeInsets(top: n.number("top") ?? n.number("minY") ?? 0, left: n.number("left") ?? n.number("minX") ?? 0, bottom: n.number("bottom") ?? n.number("maxY") ?? 0, right: n.number("right") ?? n.number("maxX") ?? 0) }
    func color(_ n: BoardNode, _ key: String) -> UIColor? {
        guard let c = n.kid(key), c.tag == "color" else { return nil }
        if let s = c["systemColor"] ?? c["cocoaTouchSystemColor"] ?? c["xcode11CocoaTouchSystemColor"] { return system(s) ?? file.resource("systemColor", s).flatMap { $0.kids.first }.flatMap(plain) }
        if let s = c["name"] { return UIColor(named: s, in: file.bundle, compatibleWith: nil) ?? file.resource("namedColor", s).flatMap { $0.kids.first }.flatMap(plain) }
        return plain(c)
    }
    private func system(_ n: String) -> UIColor? {
        if let c = UIColor.ofSystem(n) { return c }
        switch n {
        case "tintColor": return .tintColor
        case "darkTextColor": return .darkText
        case "lightTextColor": return .lightText
        case "groupTableViewBackgroundColor": return .systemGroupedBackground
        case "tableCellGroupedBackgroundColor": return .secondarySystemGroupedBackground
        case "clearColor": return .clear
        case "whiteColor": return .white
        case "blackColor": return .black
        default: return nil
        }
    }
    private func plain(_ c: BoardNode) -> UIColor? {
        let a = c.number("alpha") ?? 1
        if let w = c.number("white") { return UIColor(white: w, alpha: a) }
        if let k = c.number("cyan") { let b = 1 - (c.number("black") ?? 0); return UIColor(red: (1 - k) * b, green: (1 - (c.number("magenta") ?? 0)) * b, blue: (1 - (c.number("yellow") ?? 0)) * b, alpha: a) }
        guard let r = c.number("red"), let g = c.number("green"), let b = c.number("blue") else { return nil }
        if c["colorSpace"] == "calibratedRGB" { return calibrated(r, g, b, a) }
        return c["customColorSpace"] == "displayP3" ? UIColor(displayP3Red: r, green: g, blue: b, alpha: a) : UIColor(red: r, green: g, blue: b, alpha: a)
    }
    /// The colours of old files are those of a screen with other primaries and a gamma of 1.8: what Apple's "Generic RGB" profile says of them, in sRGB.
    private func calibrated(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat) -> UIColor {
        let c = [r, g, b].map { pow(max(0, $0), 1.8) }
        func s(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CGFloat { let v = c[0] * x + c[1] * y + c[2] * z, w = abs(v), e = w <= 0.0031308 ? 12.92 * w : 1.055 * pow(w, 1 / 2.4) - 0.055; return v < 0 ? -e : e }
        return UIColor(red: s(1.02402, -0.02782, 0.00301), green: s(0.02081, 0.94957, 0.03051), blue: s(-0.00204, -0.00193, 1.0034), alpha: a)
    }
    func image(_ name: String, _ catalogue: String?) -> UIImage? {
        if let i = catalogue == "system" ? UIImage(systemName: name) : UIImage(named: name, in: file.bundle, compatibleWith: nil) { return i }
        NSLog("%@", "Could not load the \"\(name)\" image referenced from a nib in the bundle with identifier \"\(file.bundle.bundleIdentifier ?? "(null)")\"")
        return nil
    }
    /// A picture by the name of its attribute, or by an `<imageReference>` that says more of it
    func image(_ n: BoardNode, _ key: String) -> UIImage? {
        guard let r = n.kid(key), r.tag == "imageReference" else { return n[key].flatMap { image($0, n["catalog"]) } }
        guard let i = r["image"].flatMap({ image($0, r["catalog"]) }) else { return nil }
        let way = r["renderingMode"], i2 = symbol(r, "symbol").map { i.applyingSymbolConfiguration($0) ?? i } ?? i
        return way == "template" ? i2.withRenderingMode(.alwaysTemplate) : way == "original" ? i2.withRenderingMode(.alwaysOriginal) : i2
    }
    private func symbol(_ n: BoardNode, _ before: String = "") -> UIImage.SymbolConfiguration? {
        func name(_ s: String) -> String { before.isEmpty ? s : before + s.prefix(1).uppercased() + s.dropFirst() }
        let scale = UIImage.SymbolScale(rawValue: pick(n[name("scale")], ["default", "unspecified", "small", "medium", "large"], from: -1) ?? -1) ?? .default
        let weight = UIImage.SymbolWeight(rawValue: pick(n[name("weight")], ["unspecified", "ultraLight", "thin", "light", "regular", "medium", "semibold", "bold", "heavy", "black"]) ?? 0) ?? .unspecified
        switch n["configurationType"] {
        case "pointSize": return UIImage.SymbolConfiguration(pointSize: n.number("pointSize") ?? 0, weight: weight, scale: scale)
        case "font":
            guard let f = n.kid("fontDescription") ?? n.list("fontDescription"), let own = font(f) else { return nil }
            return UIImage.SymbolConfiguration(font: own, scale: scale)
        default: return scale == .default && weight == .unspecified ? nil : UIImage.SymbolConfiguration(pointSize: n.number("pointSize") ?? 0, weight: weight, scale: scale)
        }
    }
    func symbolConfiguration(_ n: BoardNode, _ key: String) -> UIImage.SymbolConfiguration? { n.kid(key).flatMap { symbol($0) } }
    func font(_ n: BoardNode) -> UIFont? {
        if let s = n["style"] { return .preferredFont(forTextStyle: UIFont.TextStyle(rawValue: s == "UICTFontTextStyleSubheadline" ? "UICTFontTextStyleSubhead" : s)) }
        let size = n.number("pointSize") ?? 17
        if let name = n["name"] {
            if let f = UIFont(name: name, size: size) ?? n["family"].flatMap({ UIFont.fontNames(forFamilyName: $0).first }).flatMap({ UIFont(name: $0, size: size) }) { return f }
            NSLog("%@", "blinkrun has no font \"\(name)\", which \(file.name) says")
            return .systemFont(ofSize: size)
        }
        switch n["type"] {
        case "boldSystem": return .systemFont(ofSize: size, weight: .bold)
        case "italicSystem": return .italicSystemFont(ofSize: size)
        default:
            let w: UIFont.Weight = switch n["weight"] { case "ultraLight": .ultraLight; case "thin": .thin; case "light": .light; case "medium": .medium; case "semibold": .semibold; case "bold": .bold; case "heavy": .heavy; case "black": .black; default: .regular }
            return .systemFont(ofSize: size, weight: w)
        }
    }
    func font(_ n: BoardNode, _ key: String) -> UIFont? { n.kid(key).flatMap { $0.tag == "fontDescription" ? font($0) : nil } }
    /// The words of an attribute, which may be an element of their own if they are long or have marks that XML hasn't.
    func words(_ n: BoardNode, _ name: String, _ said: String? = nil) -> String? {
        var s = n[name]
        if s == nil, let k = n.kid(name), k.tag == "string" || k.tag == "mutableString" { s = k["base64-UTF8"] == "YES" ? Data(base64Encoded: k.text.filter { !$0.isWhitespace }).map { String(decoding: $0, as: UTF8.self) } : k.text }
        return file.words(s, at.id, said ?? name)
    }
    func attributed(_ n: BoardNode, _ key: String) -> NSAttributedString? {
        // Without this word Apple's has no text at all.
        guard let a = n.kid(key), a.tag == "attributedString", key != "attributedText" || n.bool("usesAttributedText") == true else { return nil }
        let out = NSMutableAttributedString()
        for f in a.each("fragment") {
            var all: [NSAttributedString.Key: Any] = [:]
            for k in f.all("attributes") {
                let name = k.key ?? ""
                switch k.tag {
                case "font": all[.font] = font(k, size: k.number("size") ?? 17)
                case "color": if let c = color(f.list("attributes")!, name) { all[NSAttributedString.Key(rawValue: name)] = c }
                case "paragraphStyle": all[.paragraphStyle] = paragraph(k)
                case "integer": all[NSAttributedString.Key(rawValue: name)] = k.whole("value") ?? 0
                case "real": all[NSAttributedString.Key(rawValue: name)] = Double(k.number("value") ?? 0)
                case "string": if name == "NSLink" { all[.link] = k["value"] ?? k.text }
                case "url": all[.link] = k["string"].flatMap { URL(string: $0) }
                default: tell(k)
                }
            }
            out.append(NSAttributedString(string: f["content"] ?? f.kid("content")?.text ?? "", attributes: all))
        }
        return out
    }
    private func font(_ k: BoardNode, size: CGFloat) -> UIFont {
        let n = k["name"] ?? k["metaFont"] ?? ""
        if n.hasPrefix(".") || n == "system" { return n.lowercased().contains("bold") || n.lowercased().contains("semibold") ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size) }
        return UIFont(name: n, size: size) ?? .systemFont(ofSize: size)
    }
    private func paragraph(_ k: BoardNode) -> NSParagraphStyle {
        let p = NSMutableParagraphStyle()
        if let a = pick(k["alignment"], ["left", "center", "right", "justified", "natural"]) { p.alignment = NSTextAlignment(rawValue: a) ?? .natural }
        if let b = pick(k["lineBreakMode"], ["wordWrapping", "charWrapping", "clipping", "truncatingHead", "truncatingTail", "truncatingMiddle"]) { p.lineBreakMode = NSLineBreakMode(rawValue: b) ?? .byWordWrapping }
        p.lineSpacing = k.number("lineSpacing") ?? 0
        p.paragraphSpacing = k.number("paragraphSpacing") ?? 0
        p.paragraphSpacingBefore = k.number("paragraphSpacingBefore") ?? 0
        p.firstLineHeadIndent = k.number("firstLineHeadIndent") ?? 0
        p.headIndent = k.number("headIndent") ?? 0
        p.tailIndent = k.number("tailIndent") ?? 0
        p.minimumLineHeight = k.number("minimumLineHeight") ?? 0
        p.maximumLineHeight = k.number("maximumLineHeight") ?? 0
        p.lineHeightMultiple = k.number("lineHeightMultiple") ?? 0
        return p
    }

    // MARK: Every view

    static let modes = ["scaleToFill", "scaleAspectFit", "scaleAspectFill", "redraw", "center", "top", "bottom", "left", "right", "topLeft", "topRight", "bottomLeft", "bottomRight"]
    func read(_ v: UIView) {
        stands(v)
        let n = at
        if let r = n.kid("frame"), r.tag == "rect" { v.frame = rect(r) }
        v.isOpaque = n.bool("opaque") ?? !(v is UIImageView || v is UINavigationBar)
        if let m = n.kid("autoresizingMask") {
            var all: UIView.AutoresizingMask = []
            for (k, one) in [("flexibleMinX", UIView.AutoresizingMask.flexibleLeftMargin), ("widthSizable", .flexibleWidth), ("flexibleMaxX", .flexibleRightMargin), ("flexibleMinY", .flexibleTopMargin), ("heightSizable", .flexibleHeight), ("flexibleMaxY", .flexibleBottomMargin)] where m.bool(k) == true { all.insert(one) }
            v.autoresizingMask = all
        } else { v.autoresizingMask = v is UICollectionReusableView ? [] : v is UITableViewCell ? .flexibleWidth : [.flexibleRightMargin, .flexibleBottomMargin] }
        // One that has a place, and nothing that says why, stays there.
        if n.bool("translatesAutoresizingMaskIntoConstraints") == false, n.bool("fixedFrame") != true { v.translatesAutoresizingMaskIntoConstraints = false }
        dress(v, n)
        for g in n.each("viewLayoutGuide") { known[g.id] = g.key == "safeArea" ? v.safeAreaLayoutGuide : g.key == "contentLayoutGuide" ? (v as? UIScrollView)?.contentLayoutGuide : g.key == "frameLayoutGuide" ? (v as? UIScrollView)?.frameLayoutGuide : g.key == "keyboard" ? v.keyboardLayoutGuide : nil }
        let own = raw
        var parts: [(id: String, view: UIView)] = []
        for k in n.all("subviews") { if let s = object(k) as? UIView { parts.append((k.id, s)); if !without.contains(k.id) { v.addSubview(s) } } }
        BoardTurn.keep(v, own, parts, tie(n, v), traits)
    }
    /// What may be another on a screen of another size, as far as the file says it.
    func dress(_ v: UIView, _ n: BoardNode) {
        if let a = n.number("alpha") { v.alpha = a }
        if let h = n.bool("hidden") { v.isHidden = h }
        if let t = n.whole("tag") { v.tag = t }
        if let m = pick(n["contentMode"], Self.modes) { v.contentMode = UIView.ContentMode(rawValue: m)! }
        if let b = n.bool("clipsSubviews") { v.clipsToBounds = b }
        if let b = n.bool("userInteractionEnabled") { v.isUserInteractionEnabled = b }
        if let b = n.bool("multipleTouchEnabled") { v.isMultipleTouchEnabled = b }
        if let b = n.bool("exclusiveTouch") { v.isExclusiveTouch = b }
        if let b = n.bool("autoresizesSubviews") { v.autoresizesSubviews = b }
        if let b = n.bool("clearsContextBeforeDrawing") { v.clearsContextBeforeDrawing = b }
        if let w = pick(n["semanticContentAttribute"], ["unspecified", "playback", "spatial", "forceLeftToRight", "forceRightToLeft"]) { v.semanticContentAttribute = UISemanticContentAttribute(rawValue: w)! }
        if let s = n["restorationIdentifier"] { v.restorationIdentifier = s }
        if n.kid("backgroundColor") != nil { v.backgroundColor = color(n, "backgroundColor") }
        if n.kid("tintColor") != nil { v.tintColor = color(n, "tintColor") }
        if let p = n.number("horizontalHuggingPriority") { v.setContentHuggingPriority(UILayoutPriority(Float(p)), for: .horizontal) }
        if let p = n.number("verticalHuggingPriority") { v.setContentHuggingPriority(UILayoutPriority(Float(p)), for: .vertical) }
        if let p = n.number("horizontalCompressionResistancePriority") { v.setContentCompressionResistancePriority(UILayoutPriority(Float(p)), for: .horizontal) }
        if let p = n.number("verticalCompressionResistancePriority") { v.setContentCompressionResistancePriority(UILayoutPriority(Float(p)), for: .vertical) }
        if let b = n.bool("preservesSuperviewLayoutMargins") { v.preservesSuperviewLayoutMargins = b }
        if let b = n.bool("insetsLayoutMarginsFromSafeArea") { v.insetsLayoutMarginsFromSafeArea = b }
        if let m = n.kid("layoutMargins") { v.layoutMargins = insets(m) }
        if let m = n.kid("directionalLayoutMargins") { v.directionalLayoutMargins = directional(m) }
        if let a = n.kid("accessibilityConfiguration") { speaks(v, a) }
    }
    func directional(_ n: BoardNode) -> NSDirectionalEdgeInsets { NSDirectionalEdgeInsets(top: n.number("top") ?? 0, leading: n.number("leading") ?? 0, bottom: n.number("bottom") ?? 0, trailing: n.number("trailing") ?? 0) }
    private func speaks(_ v: UIView, _ a: BoardNode) {
        if let s = a["identifier"] { v.accessibilityIdentifier = s }
        if let s = a["label"] { v.accessibilityLabel = file.words(s, at.id, "accessibilityLabel") }
        if let s = a["hint"] { v.accessibilityHint = file.words(s, at.id, "accessibilityHint") }
        if let b = a.kid("isElement") { v.isAccessibilityElement = b["value"] == "YES" }
        if let t = a.kid("traits") {
            var all: UIAccessibilityTraits = []
            for (k, one) in [("button", UIAccessibilityTraits.button), ("link", .link), ("image", .image), ("selected", .selected), ("staticText", .staticText), ("searchField", .searchField), ("keyboardKey", .keyboardKey), ("summaryElement", .summaryElement), ("notEnabled", .notEnabled), ("updatesFrequently", .updatesFrequently), ("startsMediaSession", .startsMediaSession), ("adjustable", .adjustable), ("allowsDirectInteraction", .allowsDirectInteraction), ("causesPageTurn", .causesPageTurn), ("header", .header), ("tabBar", .tabBar)] where t.bool(k) == true { all.insert(one) }
            v.accessibilityTraits = all
        }
    }

    // MARK: Constraints

    private static let sides: [String: NSLayoutConstraint.Attribute] = [
        "left": .left, "right": .right, "top": .top, "bottom": .bottom, "leading": .leading, "trailing": .trailing, "width": .width, "height": .height, "centerX": .centerX, "centerY": .centerY, "baseline": .lastBaseline, "lastBaseline": .lastBaseline, "firstBaseline": .firstBaseline,
        "leftMargin": .leftMargin, "rightMargin": .rightMargin, "topMargin": .topMargin, "bottomMargin": .bottomMargin, "leadingMargin": .leadingMargin, "trailingMargin": .trailingMargin, "centerXWithinMargins": .centerXWithinMargins, "centerYWithinMargins": .centerYWithinMargins,
    ]
    /// `2`, `16:9`, `1/3`
    private func ratio(_ s: String) -> CGFloat {
        let p = s.split { $0 == ":" || $0 == "/" }.compactMap { BoardNode.number(String($0)) }
        return p.count == 2 && p[1] != 0 ? p[0] / p[1] : p.first ?? 1
    }
    /// Those that a view keeps: each goes from itself, or from something in it, to another thing in it.
    private func tie(_ n: BoardNode, _ v: UIView) -> [(raw: BoardNode, tie: NSLayoutConstraint)] {
        var all: [NSLayoutConstraint] = [], made: [(raw: BoardNode, tie: NSLayoutConstraint)] = []
        for raw in n.all("constraints") where raw.bool("placeholder") != true {
            let c = raw.settled(traits).node
            guard var side = Self.sides[c["firstAttribute"] ?? ""] else { unready("a constraint to \(c["firstAttribute"] ?? "nothing") in \(file.name)") }
            var a: AnyObject = c["firstItem"].flatMap { known[$0] } ?? v, b = c["secondItem"].flatMap { known[$0] }, other = Self.sides[c["secondAttribute"] ?? ""] ?? .notAnAttribute
            if c["firstItem"] != nil && known[c["firstItem"]!] == nil || c["secondItem"] != nil && b == nil { continue }
            // The guides that a controller had before there was a safe area are lines: one where the top bars end, one where the lower ones begin.
            if let g = a as? BoardGuide { (a, side) = g.line(side, v) }
            if let g = b as? BoardGuide { (b, other) = g.line(other, v) }
            let r: NSLayoutConstraint.Relation = c["relation"] == "greaterThanOrEqual" ? .greaterThanOrEqual : c["relation"] == "lessThanOrEqual" ? .lessThanOrEqual : .equal
            let k = NSLayoutConstraint(item: a, attribute: side, relatedBy: r, toItem: b, attribute: other, multiplier: c["multiplier"].map(ratio) ?? 1, constant: c.number("constant") ?? 0)
            if let p = c.number("priority") { k.priority = UILayoutPriority(Float(p)) }
            k.identifier = c["identifier"]
            known[c.id] = k
            _ = c["symbolic"]
            tell(c)
            made.append((raw, k))
            if !without.contains(c.id) { all.append(k) }
        }
        NSLayoutConstraint.activate(all)
        return made
    }
}
/// `topLayoutGuide` and `bottomLayoutGuide` of a controller, which the safe area took the place of
final class BoardGuide: NSObject {
    private let top: Bool
    init(top: Bool) { self.top = top }
    func line(_ side: NSLayoutConstraint.Attribute, _ v: UIView) -> (AnyObject, NSLayoutConstraint.Attribute) {
        let edge: NSLayoutConstraint.Attribute = top ? .top : .bottom
        return (side == edge ? v : v.safeAreaLayoutGuide, edge)
    }
}


// MARK: Views that aren't controls

extension BoardCoder {
    func read(_ l: UILabel) {
        let n = at
        (l.text, l.font) = (nil, .systemFont(ofSize: 17))
        l.textAlignment = NSTextAlignment(rawValue: pick(n["textAlignment"], ["left", "center", "right", "justified", "natural"]) ?? 0) ?? .natural
        l.adjustsFontSizeToFitWidth = n.bool("adjustsFontSizeToFit") ?? true
        l.lineBreakMode = NSLineBreakMode(rawValue: pick(n["lineBreakMode"], ["wordWrap", "characterWrap", "clip", "headTruncation", "tailTruncation", "middleTruncation"]) ?? 0) ?? .byWordWrapping
        dress(l, n)
    }
    func dress(_ l: UILabel, _ n: BoardNode) {
        if let f = font(n, "fontDescription") { l.font = f }
        if n.kid("textColor")?.tag == "color" { l.textColor = color(n, "textColor") }
        if let s = words(n, "text") { l.text = s }
        if let a = attributed(n, "attributedText") { l.attributedText = a }
        if let c = n.whole("numberOfLines") { l.numberOfLines = c }
        if let s = n.number("minimumScaleFactor") { l.minimumScaleFactor = s }
        if let b = n.bool("adjustsFontForContentSizeCategory") { l.adjustsFontForContentSizeCategory = b }
        if let w = n.number("preferredMaxLayoutWidth") { l.preferredMaxLayoutWidth = w }
        if let b = n.bool("enabled") { l.isEnabled = b }
        _ = n.bool("highlighted") // Apple's reads it, and the label isn't.
        if let c = color(n, "highlightedColor") { l.highlightedTextColor = c }
        if let c = color(n, "shadowColor") { l.shadowColor = c }
        if let s = n.kid("shadowOffset") { l.shadowOffset = size(s) }
        if let b = pick(n["baselineAdjustment"], ["alignBaselines", "alignCenters", "none"]) { l.baselineAdjustment = UIBaselineAdjustment(rawValue: b)! }
    }
    func read(_ v: UIImageView) { dress(v, at) }
    func dress(_ v: UIImageView, _ n: BoardNode) {
        if let c = symbolConfiguration(n, "preferredSymbolConfiguration") { v.preferredSymbolConfiguration = c }
        if let i = image(n, "image") { v.image = i }
        if let i = image(n, "highlightedImage") { v.highlightedImage = i }
        if let b = n.bool("highlighted") { v.isHighlighted = b }
    }
    private func blur(_ e: BoardNode) -> UIBlurEffect {
        let all: [String: UIBlurEffect.Style] = ["extraLight": .extraLight, "light": .light, "dark": .dark, "regular": .regular, "prominent": .prominent, "systemUltraThinMaterial": .systemUltraThinMaterial, "systemThinMaterial": .systemThinMaterial, "systemMaterial": .systemMaterial, "systemThickMaterial": .systemThickMaterial, "systemChromeMaterial": .systemChromeMaterial,
            "systemUltraThinMaterialLight": .systemUltraThinMaterialLight, "systemThinMaterialLight": .systemThinMaterialLight, "systemMaterialLight": .systemMaterialLight, "systemThickMaterialLight": .systemThickMaterialLight, "systemChromeMaterialLight": .systemChromeMaterialLight,
            "systemUltraThinMaterialDark": .systemUltraThinMaterialDark, "systemThinMaterialDark": .systemThinMaterialDark, "systemMaterialDark": .systemMaterialDark, "systemThickMaterialDark": .systemThickMaterialDark, "systemChromeMaterialDark": .systemChromeMaterialDark]
        guard let style = all[e["style"] ?? "light"] else { unready("a blur that is called \(e["style"]!), which \(file.name) has") }
        return UIBlurEffect(style: style)
    }
    func read(_ v: UIVisualEffectView) {
        for e in at.kids {
            switch e.tag {
            case "blurEffect": v.effect = blur(e)
            case "vibrancyEffect":
                let all: [String: UIVibrancyEffectStyle] = ["label": .label, "secondaryLabel": .secondaryLabel, "tertiaryLabel": .tertiaryLabel, "quaternaryLabel": .quaternaryLabel, "fill": .fill, "secondaryFill": .secondaryFill, "tertiaryFill": .tertiaryFill, "separator": .separator]
                v.effect = UIVibrancyEffect(blurEffect: e.kid("blurEffect").map(blur) ?? UIBlurEffect(style: .regular), style: all[e["style"] ?? "label"] ?? .label)
            default: break
            }
        }
        if let c = at.kid("contentView") { within(c, v.contentView) { read(v.contentView) } }
    }
    func read(_ s: UIStackView) {
        let n = at
        if let a = pick(n["axis"], ["horizontal", "vertical"]) { s.axis = NSLayoutConstraint.Axis(rawValue: a)! }
        for v in s.subviews { s.addArrangedSubview(v) }
        dress(s, n)
    }
    func dress(_ s: UIStackView, _ n: BoardNode) {
        if let a = pick(n["axis"], ["horizontal", "vertical"]) { s.axis = NSLayoutConstraint.Axis(rawValue: a)! }
        if let d = pick(n["distribution"], ["fill", "fillEqually", "fillProportionally", "equalSpacing", "equalCentering"]) { s.distribution = UIStackView.Distribution(rawValue: d)! }
        // Two names for each of two of them, by the axis
        if let a = pick(n["alignment"].map { ["leading": "top", "trailing": "bottom"][$0] ?? $0 }, ["fill", "top", "firstBaseline", "center", "bottom", "lastBaseline"]) { s.alignment = UIStackView.Alignment(rawValue: a)! } 
        if let g = n.number("spacing") { s.spacing = g }
        if let t = n["spacingType"], t == "standard" { s.spacing = UIStackView.spacingUseSystem }
        if let b = n.bool("baselineRelativeArrangement") { s.isBaselineRelativeArrangement = b }
        if let b = n.bool("layoutMarginsRelativeArrangement") { s.isLayoutMarginsRelativeArrangement = b }
    }
    func read(_ s: UIScrollView) {
        dress(s, at)
        // An `<inset>` of that name is nothing to Apple's.
        if let i = at.kid("contentInset"), i.tag == "edgeInsets" { s.contentInset = insets(i) }
        if let i = at.kid("scrollIndicatorInsets") { s.verticalScrollIndicatorInsets = insets(i); s.horizontalScrollIndicatorInsets = insets(i) }
        if let c = at.kid("contentSize") { s.contentSize = size(c) }
    }
    func dress(_ s: UIScrollView, _ n: BoardNode) {
        if let b = n.bool("scrollEnabled") { s.isScrollEnabled = b }
        if let b = n.bool("pagingEnabled") { s.isPagingEnabled = b }
        if let b = n.bool("directionalLockEnabled") { s.isDirectionalLockEnabled = b }
        if let b = n.bool("bounces") { s.bounces = b }
        if let b = n.bool("alwaysBounceVertical") { s.alwaysBounceVertical = b }
        if let b = n.bool("alwaysBounceHorizontal") { s.alwaysBounceHorizontal = b }
        if let b = n.bool("showsVerticalScrollIndicator") { s.showsVerticalScrollIndicator = b }
        if let b = n.bool("showsHorizontalScrollIndicator") { s.showsHorizontalScrollIndicator = b }
        if let b = n.bool("bouncesZoom") { s.bouncesZoom = b }
        if let b = n.bool("scrollsToTop") { s.scrollsToTop = b }
        if let b = n.bool("delaysContentTouches") { s.delaysContentTouches = b }
        if let b = n.bool("canCancelContentTouches") { s.canCancelContentTouches = b }
        if let z = n.number("minimumZoomScale") { s.minimumZoomScale = z }
        if let z = n.number("maximumZoomScale") { s.maximumZoomScale = z }
        if let i = pick(n["indicatorStyle"], ["default", "black", "white"]) { s.indicatorStyle = UIScrollView.IndicatorStyle(rawValue: i)! }
        if let k = pick(n["keyboardDismissMode"], ["none", "onDrag", "interactive"]) { s.keyboardDismissMode = UIScrollView.KeyboardDismissMode(rawValue: k) ?? .none }
        if let b = pick(n["contentInsetAdjustmentBehavior"], ["automatic", "scrollableAxes", "never", "always"]) { s.contentInsetAdjustmentBehavior = UIScrollView.ContentInsetAdjustmentBehavior(rawValue: b)! }
    }
}
