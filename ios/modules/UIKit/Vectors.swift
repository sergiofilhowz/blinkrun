@_spi(Modules) import CoreGraphics
import Foundation
import Native

// Pictures that are lines and shapes: SVG and PDF files of an app's catalogue.

/// A drawing in points, from the top left corner.
nonisolated final class Vector: @unchecked Sendable {
    let size: CGSize, list: DisplayList
    /// Its px at the sharpness of the screen: where the catalogue doesn't preserve the lines, any other size is made of these.
    private(set) var pixels: CGImage?
    init(_ size: CGSize, _ list: DisplayList) { (self.size, self.list) = (size, list) }
    func flatten() { let all = list, k: CGFloat = 3; pixels = CGImage(width: max(1, Int((size.width * k).rounded())), height: max(1, Int((size.height * k).rounded()))) { let l = DisplayList(); l.transform(CGAffineTransform(scaleX: k, y: k)); l.append(all); return l } }
    /// Writes it into a room, stretched to fill it. `tint` colours what is only a shape.
    func write(into out: DisplayList, in r: CGRect, tint: CGColor?, blend: CGBlendMode, opacity: CGFloat) {
        guard size.width > 0, size.height > 0 else { return }
        let whole = tint != nil || blend != .normal || opacity != 1
        out.save()
        out.clip(.rect(r))
        if whole { out.layer(opacity: opacity, blend: blend) }
        out.save()
        out.transform(CGAffineTransform(a: r.width / size.width, b: 0, c: 0, d: r.height / size.height, tx: r.minX, ty: r.minY))
        out.append(list)
        out.restore()
        if let tint { out.fill(.rect(r), .color(tint), blend: .sourceIn) }
        if whole { out.restore() }
        out.restore()
    }
    static func read(_ bytes: [UInt8], name: String) -> Vector? { name.lowercased().hasSuffix(".svg") ? SVGReader.read(bytes) : PDFReader.read(bytes) }
}

// MARK: SVG

/// What a file of SVG is made of
nonisolated final class VectorTag {
    let name: String
    var has: [String: String], kids: [VectorTag] = [], words = ""
    unowned(unsafe) let up: VectorTag?
    init(_ n: String, _ h: [String: String], _ up: VectorTag?) { (name, has, self.up) = (n, h, up) }
}
nonisolated final class VectorTagReader: NSObject, XMLParserDelegate {
    var root: VectorTag?, now: VectorTag?, all: [VectorTag] = []
    func parser(_ parser: XMLParser, didStartElement n: String, namespaceURI: String?, qualifiedName: String?, attributes has: [String: String]) {
        let t = VectorTag(n.split(separator: ":").last.map(String.init) ?? n, has, now)
        all.append(t)
        if let now { now.kids.append(t) } else { root = t }
        now = t
    }
    func parser(_ parser: XMLParser, didEndElement: String, namespaceURI: String?, qualifiedName: String?) { now = now?.up }
    func parser(_ parser: XMLParser, foundCharacters s: String) { now?.words += s }
}
nonisolated final class SVGReader {
    private enum Fill { case none, color(CGColor), shade(String) }
    /// What goes from a tag to what is in it
    private struct Look {
        var fill = Fill.color(CGColor(gray: 0, alpha: 1)), stroke = Fill.none, color = CGColor(gray: 0, alpha: 1), fillOpacity: CGFloat = 1, strokeOpacity: CGFloat = 1, rule = CGPathFillRule.winding, clipRule = CGPathFillRule.winding, line = ListLine(1, miter: 4), shown = true, size: CGFloat = 16
    }
    private(set) var ids: [String: VectorTag] = [:], root: VectorTag?
    private var rules: [(name: String, says: [String: String])] = [], list = DisplayList(), room = CGSize.zero, depth = 0
    static func read(_ bytes: [UInt8]) -> Vector? { opened(bytes).flatMap { $0.draw($0.root!) } }
    static func opened(_ bytes: [UInt8]) -> SVGReader? {
        let p = XMLParser(data: Data(bytes)), r = VectorTagReader()
        p.delegate = r
        guard p.parse(), let root = r.root, root.name == "svg" else { return nil }
        let me = SVGReader()
        me.root = root
        for t in r.all { if let id = t.has["id"], me.ids[id] == nil { me.ids[id] = t }; if t.name == "style" { me.take(t.words) } }
        return me
    }
    /// All shapes under a tag, and where they are
    func each(_ t: VectorTag, _ m: CGAffineTransform, _ body: (VectorTag, CGPath) -> Void) {
        let m = (t.has["transform"].map(Self.transform) ?? .identity).concatenating(m)
        if let o = outline(t) { let p = CGMutablePath(); p.addPath(o, transform: m); body(t, p) } else { for k in t.kids { each(k, m, body) } }
    }
    /// What the file's style says of a class
    func says(_ name: String) -> [String: String] { rules.filter { $0.name == name }.reduce(into: [:]) { $0.merge($1.says) { $1 } } }
    private func draw(_ root: VectorTag) -> Vector? {
        let box = (root.has["viewBox"].map(Self.numbers)).flatMap { $0.count == 4 && $0[2] > 0 && $0[3] > 0 ? CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) : nil }
        func side(_ n: String, _ other: CGFloat?) -> CGFloat? { guard let s = root.has[n], !s.hasSuffix("%") else { return other }; return Self.length(s) }
        guard let w = side("width", box?.width), let h = side("height", box?.height), w > 0, h > 0 else { return nil }
        room = box?.size ?? CGSize(width: w, height: h)
        if let box { list.transform(Self.fit(box, CGRect(x: 0, y: 0, width: w, height: h), root.has["preserveAspectRatio"])) }
        var look = Look()
        take(root, &look)
        for k in root.kids { draw(k, look) }
        return Vector(CGSize(width: w, height: h), list)
    }
    private static func fit(_ box: CGRect, _ r: CGRect, _ how: String?) -> CGAffineTransform {
        let how = how ?? "xMidYMid meet"
        var x = r.width / box.width, y = r.height / box.height
        if !how.contains("none") { let k = how.contains("slice") ? max(x, y) : min(x, y); (x, y) = (k, k) }
        func off(_ min: String, _ max: String, _ rest: CGFloat) -> CGFloat { how.contains("none") || how.contains(min) ? 0 : how.contains(max) ? rest : rest / 2 }
        return CGAffineTransform(a: x, b: 0, c: 0, d: y, tx: r.minX - box.minX * x + off("xMin", "xMax", r.width - box.width * x), ty: r.minY - box.minY * y + off("YMin", "YMax", r.height - box.height * y))
    }

    // MARK: What is said of a tag

    private func take(_ css: String) {
        var rest = css[...]
        while let a = rest.firstIndex(of: "{"), let b = rest[a...].firstIndex(of: "}") {
            let says = Self.says(String(rest[rest.index(after: a)..<b]))
            for n in rest[..<a].split(separator: ",") { rules.append((n.trimmingCharacters(in: .whitespacesAndNewlines), says)) }
            rest = rest[rest.index(after: b)...]
        }
    }
    private static func says(_ s: String) -> [String: String] {
        var out: [String: String] = [:]
        for one in s.split(separator: ";") { let p = one.split(separator: ":", maxSplits: 1); if p.count == 2 { out[p[0].trimmingCharacters(in: .whitespacesAndNewlines)] = p[1].trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "!important", with: "") } }
        return out
    }
    /// What holds for a tag: its attributes, the rules of the file, its own style.
    func said(_ t: VectorTag) -> [String: String] {
        var all = t.has
        let classes = Set((t.has["class"] ?? "").split(separator: " ").map { "." + String($0) })
        for (n, says) in rules where n == t.name || classes.contains(n) || n == "*" || t.has["id"].map({ n == "#" + $0 }) == true || classes.contains(where: { n == t.name + $0 }) { all.merge(says) { $1 } }
        if let s = t.has["style"] { all.merge(Self.says(s)) { $1 } }
        return all
    }
    @discardableResult private func take(_ t: VectorTag, _ l: inout Look) -> [String: String] {
        let s = said(t)
        func ink(_ n: String, _ now: Fill) -> Fill {
            guard let v = s[n]?.trimmingCharacters(in: .whitespaces), v != "inherit" else { return now }
            if v == "none" || v == "transparent" { return .none }
            if v.hasPrefix("url(") {
                let id = String(v.dropFirst(4).prefix { $0 != ")" }).trimmingCharacters(in: CharacterSet(charactersIn: "#'\" "))
                if ids[id] != nil { return .shade(id) }
                let more = v.split(separator: ")", maxSplits: 1).dropFirst().first?.trimmingCharacters(in: .whitespaces) ?? ""
                return more.isEmpty || more == "none" ? .none : Self.color(more, l.color).map(Fill.color) ?? .none
            }
            return Self.color(v, l.color).map(Fill.color) ?? now
        }
        if let c = s["color"], let c = Self.color(c, l.color) { l.color = c }
        l.fill = ink("fill", l.fill)
        l.stroke = ink("stroke", l.stroke)
        func part(_ n: String) -> CGFloat? { s[n].flatMap { v in v.hasSuffix("%") ? Self.numbers(v).first.map { $0 / 100 } : Self.numbers(v).first }.map { min(1, max(0, $0)) } }
        if let o = part("fill-opacity") { l.fillOpacity = o }
        if let o = part("stroke-opacity") { l.strokeOpacity = o }
        if let r = s["fill-rule"] { l.rule = r == "evenodd" ? .evenOdd : .winding }
        if let r = s["clip-rule"] { l.clipRule = r == "evenodd" ? .evenOdd : .winding }
        if let w = s["stroke-width"] { l.line.width = measured(w, (room.width * room.width + room.height * room.height).squareRoot() / 1.41421356) }
        if let c = s["stroke-linecap"] { l.line.cap = c == "round" ? .round : c == "square" ? .square : .butt }
        if let j = s["stroke-linejoin"] { l.line.join = j == "round" ? .round : j == "bevel" ? .bevel : .miter }
        if let m = s["stroke-miterlimit"].flatMap({ Self.numbers($0).first }) { l.line.miter = m }
        if let d = s["stroke-dasharray"] { let n = d == "none" ? [] : Self.numbers(d); l.line.dash = n.reduce(0, +) > 0 ? n.count % 2 == 1 ? n + n : n : [] }
        if let p = s["stroke-dashoffset"].flatMap({ Self.numbers($0).first }) { l.line.phase = p }
        if let v = s["visibility"] { l.shown = v == "visible" }
        return s
    }
    private func measured(_ s: String?, _ whole: CGFloat) -> CGFloat { guard let s else { return 0 }; return s.hasSuffix("%") ? (Self.numbers(s).first ?? 0) / 100 * whole : Self.length(s) }
    private static func length(_ s: String) -> CGFloat {
        guard let n = numbers(s).first else { return 0 }
        for (u, k) in [("mm", 96 / 25.4), ("cm", 96 / 2.54), ("in", 96), ("pt", 4.0 / 3), ("pc", 16), ("em", 16)] as [(String, CGFloat)] where s.hasSuffix(u) { return n * k }
        return n
    }
    static func numbers(_ s: String) -> [CGFloat] { var r = Numbers(s), out: [CGFloat] = []; while let n = r.next() { out.append(n) }; return out }
    static func color(_ s: String, _ now: CGColor) -> CGColor? {
        let s = s.trimmingCharacters(in: .whitespaces).lowercased()
        func of(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a) }
        if s == "currentcolor" { return now }
        if s == "none" || s == "transparent" { return of(0, 0, 0, 0) }
        if s.hasPrefix("#") {
            let d = s.dropFirst().compactMap(\.hexDigitValue).map(CGFloat.init)
            switch d.count {
            case 3, 4: return of(d[0] * 17, d[1] * 17, d[2] * 17, d.count == 4 ? d[3] * 17 / 255 : 1)
            case 6, 8: return of(d[0] * 16 + d[1], d[2] * 16 + d[3], d[4] * 16 + d[5], d.count == 8 ? (d[6] * 16 + d[7]) / 255 : 1)
            default: return nil
            }
        }
        if let i = s.firstIndex(of: "("), s.hasSuffix(")") {
            let parts = s[s.index(after: i)...].dropLast().split { ", /".contains($0) }, n = parts.map { Self.numbers(String($0)).first ?? 0 }
            guard n.count >= 3 else { return nil }
            let a = n.count > 3 ? parts[3].hasSuffix("%") ? n[3] / 100 : n[3] : 1
            if s.hasPrefix("hsl") {
                let h = n[0] / 60, sat = n[1] / 100, l = n[2] / 100
                func part(_ k: CGFloat) -> CGFloat { let x = (k + h * 2).truncatingRemainder(dividingBy: 12); return 255 * (l - sat * min(l, 1 - l) * max(-1, min(x - 3, 9 - x, 1))) }
                return of(part(0), part(8), part(4), a)
            }
            func part(_ i: Int) -> CGFloat { parts[i].hasSuffix("%") ? n[i] * 2.55 : n[i] }
            return of(part(0), part(1), part(2), a)
        }
        return names[s].map { of(CGFloat($0 >> 16), CGFloat($0 >> 8 & 255), CGFloat($0 & 255)) }
    }
    private static let names: [String: UInt32] = [
        "black": 0, "white": 0xFFFFFF, "red": 0xFF0000, "green": 0x008000, "blue": 0x0000FF, "yellow": 0xFFFF00, "orange": 0xFFA500, "purple": 0x800080, "gray": 0x808080, "grey": 0x808080, "silver": 0xC0C0C0, "maroon": 0x800000, "olive": 0x808000, "lime": 0x00FF00, "teal": 0x008080, "aqua": 0x00FFFF, "cyan": 0x00FFFF, "navy": 0x000080, "fuchsia": 0xFF00FF, "magenta": 0xFF00FF, "pink": 0xFFC0CB, "brown": 0xA52A2A, "gold": 0xFFD700, "indigo": 0x4B0082, "violet": 0xEE82EE, "coral": 0xFF7F50, "salmon": 0xFA8072, "tomato": 0xFF6347, "crimson": 0xDC143C, "khaki": 0xF0E68C, "beige": 0xF5F5DC, "ivory": 0xFFFFF0, "lavender": 0xE6E6FA, "turquoise": 0x40E0D0, "tan": 0xD2B48C, "plum": 0xDDA0DD, "orchid": 0xDA70D6, "chocolate": 0xD2691E, "sienna": 0xA0522D, "skyblue": 0x87CEEB, "steelblue": 0x4682B4, "royalblue": 0x4169E1, "dodgerblue": 0x1E90FF, "deepskyblue": 0x00BFFF, "lightblue": 0xADD8E6, "darkblue": 0x00008B, "mediumblue": 0x0000CD, "midnightblue": 0x191970, "slateblue": 0x6A5ACD, "slategray": 0x708090, "slategrey": 0x708090, "lightgray": 0xD3D3D3, "lightgrey": 0xD3D3D3, "darkgray": 0xA9A9A9, "darkgrey": 0xA9A9A9, "dimgray": 0x696969, "dimgrey": 0x696969, "gainsboro": 0xDCDCDC, "whitesmoke": 0xF5F5F5, "snow": 0xFFFAFA, "forestgreen": 0x228B22, "seagreen": 0x2E8B57, "limegreen": 0x32CD32, "lightgreen": 0x90EE90, "darkgreen": 0x006400, "springgreen": 0x00FF7F, "darkred": 0x8B0000, "firebrick": 0xB22222, "indianred": 0xCD5C5C, "orangered": 0xFF4500, "darkorange": 0xFF8C00, "hotpink": 0xFF69B4, "deeppink": 0xFF1493, "rebeccapurple": 0x663399,
    ]

    // MARK: Shapes

    private func draw(_ t: VectorTag, _ above: Look) {
        guard !["defs", "clipPath", "mask", "symbol", "style", "title", "desc", "metadata", "linearGradient", "radialGradient", "pattern", "marker", "filter"].contains(t.name), depth < 64 else { return }
        depth += 1
        defer { depth -= 1 }
        var look = above
        let s = take(t, &look)
        guard s["display"] != "none" else { return }
        let way = s["transform"].map(Self.transform) ?? .identity, opacity = s["opacity"].flatMap { Self.numbers($0).first.map { n in s["opacity"]!.hasSuffix("%") ? n / 100 : n } } ?? 1
        func target(_ n: String) -> VectorTag? { s[n].flatMap { v in v.hasPrefix("url(") ? ids[String(v.dropFirst(4).prefix { $0 != ")" }).trimmingCharacters(in: CharacterSet(charactersIn: "#'\" "))] : nil } }
        if s["filter"] != nil, s["filter"] != "none" { unready("the filter of an SVG picture") as Void }
        list.save()
        defer { list.restore() }
        list.transform(way)
        let own = outline(t)
        if let c = target("clip-path") {
            let p = CGMutablePath(), by = c.has["clipPathUnits"] == "objectBoundingBox", b = (own ?? box(t)).boundingBoxOfPath
            var rule = CGPathFillRule.winding
            gather(c, by ? CGAffineTransform(a: b.width, b: 0, c: 0, d: b.height, tx: b.minX, ty: b.minY) : .identity, p, &rule)
            list.clip(.path(p), rule)
        }
        let mask = target("mask")
        if mask != nil { list.layer() }
        if opacity < 1 { list.layer(opacity: max(0, opacity)) }
        switch t.name {
        case "g", "a", "switch": for k in t.kids { draw(k, look) }
        case "svg":
            let r = CGRect(x: measured(t.has["x"], room.width), y: measured(t.has["y"], room.height), width: t.has["width"].map { measured($0, room.width) } ?? room.width, height: t.has["height"].map { measured($0, room.height) } ?? room.height)
            nested(t, r, look)
        case "use":
            guard let id = t.has["href"] ?? t.has["xlink:href"], let o = ids[String(id.dropFirst())] else { break }
            list.transform(CGAffineTransform(translationX: measured(t.has["x"], room.width), y: measured(t.has["y"], room.height)))
            if o.name == "symbol" || o.name == "svg" { var l = look; take(o, &l); nested(o, CGRect(x: 0, y: 0, width: t.has["width"].map { measured($0, room.width) } ?? room.width, height: t.has["height"].map { measured($0, room.height) } ?? room.height), l) } else { draw(o, look) }
        case "image":
            guard let h = t.has["href"] ?? t.has["xlink:href"], h.hasPrefix("data:"), let comma = h.firstIndex(of: ","), let d = Data(base64Encoded: String(h[h.index(after: comma)...]), options: .ignoreUnknownCharacters), let i = UIImage(data: d)?.cgImage else { break }
            let r = CGRect(x: measured(t.has["x"], room.width), y: measured(t.has["y"], room.height), width: t.has["width"].map { measured($0, room.width) } ?? CGFloat(i.width), height: t.has["height"].map { measured($0, room.height) } ?? CGFloat(i.height)), px = CGRect(x: 0, y: 0, width: CGFloat(i.width), height: CGFloat(i.height))
            list.clip(.rect(r))
            list.image(i, to: px.applying(Self.fit(px, r, t.has["preserveAspectRatio"])))
        case "text": unready("words in an SVG picture") as Void
        default:
            guard let own, look.shown else { break }
            if let i = ink(look.fill, look.fillOpacity, own) { list.fill(.path(own), i, rule: look.rule) }
            if look.line.width > 0, let i = ink(look.stroke, look.strokeOpacity, own) { list.stroke(.path(own), i, look.line) }
        }
        if opacity < 1 { list.restore() }
        if let mask {
            // What a mask lets through is as much as it is light.
            list.layer(blend: .destinationIn, filters: s["mask-type"] == "alpha" || mask.has["mask-type"] == "alpha" || mask.has["style"]?.contains("mask-type:alpha") == true || mask.has["style"]?.contains("mask-type: alpha") == true ? [] : [.luminance])
            var l = Look()
            take(mask, &l)
            for k in mask.kids { draw(k, l) }
            list.restore()
            list.restore()
        }
    }
    private func nested(_ t: VectorTag, _ r: CGRect, _ l: Look) {
        let was = room
        list.save()
        list.clip(.rect(r))
        if let b = t.has["viewBox"].map(Self.numbers), b.count == 4, b[2] > 0, b[3] > 0 { let b = CGRect(x: b[0], y: b[1], width: b[2], height: b[3]); list.transform(Self.fit(b, r, t.has["preserveAspectRatio"])); room = b.size } else { list.transform(CGAffineTransform(translationX: r.minX, y: r.minY)); room = r.size }
        for k in t.kids { draw(k, l) }
        list.restore()
        room = was
    }
    /// All the shapes under a tag as one
    private func gather(_ t: VectorTag, _ m: CGAffineTransform, _ p: CGMutablePath, _ rule: inout CGPathFillRule) {
        for k in t.kids {
            let s = said(k), m = (s["transform"].map(Self.transform) ?? .identity).concatenating(m)
            if (s["clip-rule"] ?? said(t)["clip-rule"]) == "evenodd" { rule = .evenOdd }
            if let o = outline(k) { p.addPath(o, transform: m) } else if k.name == "use", let o = (k.has["href"] ?? k.has["xlink:href"]).flatMap({ ids[String($0.dropFirst())] }).flatMap(outline) { p.addPath(o, transform: CGAffineTransform(translationX: measured(k.has["x"], room.width), y: measured(k.has["y"], room.height)).concatenating(m)) } else { gather(k, m, p, &rule) }
        }
    }
    private func box(_ t: VectorTag) -> CGPath { let p = CGMutablePath(); var r = CGPathFillRule.winding; gather(t, .identity, p, &r); return p }
    private func outline(_ t: VectorTag) -> CGPath? {
        func x(_ n: String) -> CGFloat { measured(t.has[n], room.width) }
        func y(_ n: String) -> CGFloat { measured(t.has[n], room.height) }
        let p = CGMutablePath()
        switch t.name {
        case "path": Self.path(t.has["d"] ?? "", p)
        case "rect":
            let r = CGRect(x: x("x"), y: y("y"), width: x("width"), height: y("height")), a = t.has["rx"] == nil ? y("ry") : x("rx"), b = t.has["ry"] == nil ? x("rx") : y("ry")
            if r.width > 0, r.height > 0 { if a > 0, b > 0 { p.addRoundedRect(in: r, cornerWidth: min(a, r.width / 2), cornerHeight: min(b, r.height / 2)) } else { p.addRect(r) } }
        case "circle": let r = x("r"); if r > 0 { p.addEllipse(in: CGRect(x: x("cx") - r, y: y("cy") - r, width: 2 * r, height: 2 * r)) }
        case "ellipse": let a = x("rx"), b = y("ry"); if a > 0, b > 0 { p.addEllipse(in: CGRect(x: x("cx") - a, y: y("cy") - b, width: 2 * a, height: 2 * b)) }
        case "line": p.move(to: CGPoint(x: x("x1"), y: y("y1"))); p.addLine(to: CGPoint(x: x("x2"), y: y("y2")))
        case "polyline", "polygon":
            let n = Self.numbers(t.has["points"] ?? "")
            for i in stride(from: 0, to: n.count - 1, by: 2) { let q = CGPoint(x: n[i], y: n[i + 1]); if i == 0 { p.move(to: q) } else { p.addLine(to: q) } }
            if t.name == "polygon", n.count > 1 { p.closeSubpath() }
        default: return nil
        }
        return p
    }
    private func ink(_ f: Fill, _ opacity: CGFloat, _ p: CGPath) -> Ink? {
        switch f {
        case .none: return nil
        case .color(let c): return .color(opacity == 1 ? c : c.copy(alpha: c.alpha * opacity)!)
        case .shade(let id):
            guard let t = ids[id] else { return nil }
            if t.name == "pattern" { unready("a pattern in an SVG picture") }
            // What one doesn't say, the one it names does.
            var chain = [t]
            while chain.count < 8, let h = chain.last!.has["href"] ?? chain.last!.has["xlink:href"], let o = ids[String(h.dropFirst())] { chain.append(o) }
            func says(_ n: String) -> String? { chain.lazy.compactMap { $0.has[n] }.first }
            let own = says("gradientUnits") != "userSpaceOnUse", b = p.boundingBoxOfPath
            func at(_ n: String, _ usual: CGFloat, _ whole: CGFloat) -> CGFloat { guard let v = says(n) else { return own ? usual : usual * whole }; return v.hasSuffix("%") ? (Self.numbers(v).first ?? 0) / 100 * (own ? 1 : whole) : Self.numbers(v).first ?? 0 }
            var stops: [Ink.Stop] = [], last: CGFloat = 0
            for k in chain.first(where: { $0.kids.contains { $0.name == "stop" } })?.kids ?? [] where k.name == "stop" {
                let s = said(k), c = Self.color(s["stop-color"] ?? "black", CGColor(gray: 0, alpha: 1)) ?? CGColor(gray: 0, alpha: 1), o = s["stop-opacity"].flatMap { Self.numbers($0).first } ?? 1
                last = max(last, min(1, s["offset"].map { v in (Self.numbers(v).first ?? 0) / (v.hasSuffix("%") ? 100 : 1) } ?? 0))
                stops.append((c.copy(alpha: c.alpha * o * opacity)!, last))
            }
            guard let first = stops.first else { return nil }
            if stops.count == 1 { return .color(first.color) }
            if let s = says("spreadMethod"), s != "pad" { unready("a gradient that repeats in an SVG picture") as Void }
            guard !own || b.width > 0 && b.height > 0 else { return .color(stops.last!.color) }
            let m = (says("gradientTransform").map(Self.transform) ?? .identity).concatenating(own ? CGAffineTransform(a: b.width, b: 0, c: 0, d: b.height, tx: b.minX, ty: b.minY) : .identity)
            if t.name == "linearGradient" { return .linear(stops, CGPoint(x: at("x1", 0, room.width), y: at("y1", 0, room.height)), CGPoint(x: at("x2", 1, room.width), y: at("y2", 0, room.height)), m) }
            let c = CGPoint(x: at("cx", 0.5, room.width), y: at("cy", 0.5, room.height)), r = at("r", 0.5, room.width)
            return .radial(stops, CGPoint(x: says("fx") == nil ? c.x : at("fx", 0.5, room.width), y: says("fy") == nil ? c.y : at("fy", 0.5, room.height)), at("fr", 0, room.width), c, r, m)
        }
    }

    // MARK: Numbers, transforms and paths

    struct Numbers {
        let s: [UInt8]
        var at = 0
        init(_ s: String) { self.s = Array(s.utf8) }
        mutating func skip() { while at < s.count, [32, 9, 10, 13, 44].contains(s[at]) { at += 1 } }
        /// A flag of an arc is one letter, with nothing after it.
        mutating func flag() -> CGFloat? { skip(); guard at < s.count, s[at] == 48 || s[at] == 49 else { return nil }; at += 1; return CGFloat(s[at - 1] - 48) }
        mutating func next() -> CGFloat? {
            skip()
            var i = at, digits = false
            func digit() -> Bool { i < s.count && s[i] >= 48 && s[i] <= 57 }
            if i < s.count, s[i] == 43 || s[i] == 45 { i += 1 }
            while digit() { i += 1; digits = true }
            if i < s.count, s[i] == 46 { i += 1; while digit() { i += 1; digits = true } }
            guard digits else { return nil }
            if i < s.count, s[i] | 32 == 101 { let was = i; i += 1; if i < s.count, s[i] == 43 || s[i] == 45 { i += 1 }; if digit() { while digit() { i += 1 } } else { i = was } }
            let n = Double(String(decoding: s[at..<i], as: UTF8.self)) ?? 0
            at = i
            return CGFloat(n)
        }
    }
    static func transform(_ s: String) -> CGAffineTransform {
        var out = CGAffineTransform.identity, rest = s[...]
        while let a = rest.firstIndex(of: "("), let b = rest[a...].firstIndex(of: ")") {
            let n = numbers(String(rest[rest.index(after: a)..<b])), name = rest[..<a].trimmingCharacters(in: CharacterSet(charactersIn: " ,\n\t\r"))
            func at(_ i: Int, _ usual: CGFloat = 0) -> CGFloat { i < n.count ? n[i] : usual }
            let one: CGAffineTransform = switch name {
            case "matrix": n.count == 6 ? CGAffineTransform(a: n[0], b: n[1], c: n[2], d: n[3], tx: n[4], ty: n[5]) : .identity
            case "translate": CGAffineTransform(translationX: at(0), y: at(1))
            case "scale": CGAffineTransform(scaleX: at(0, 1), y: at(1, at(0, 1)))
            case "rotate": CGAffineTransform(translationX: -at(1), y: -at(2)).concatenating(CGAffineTransform(rotationAngle: at(0) * .pi / 180)).concatenating(CGAffineTransform(translationX: at(1), y: at(2)))
            case "skewX": CGAffineTransform(a: 1, b: 0, c: tan(at(0) * .pi / 180), d: 1, tx: 0, ty: 0)
            case "skewY": CGAffineTransform(a: 1, b: tan(at(0) * .pi / 180), c: 0, d: 1, tx: 0, ty: 0)
            default: .identity
            }
            out = one.concatenating(out)
            rest = rest[rest.index(after: b)...]
        }
        return out
    }
    static func path(_ d: String, _ p: CGMutablePath) {
        var r = Numbers(d), now = CGPoint.zero, start = CGPoint.zero, bend: CGPoint?, letter: UInt8 = 0, drawn = false
        while true {
            r.skip()
            guard r.at < r.s.count else { return }
            let c = r.s[r.at], isLetter = (c | 32) >= 97 && (c | 32) <= 122
            if isLetter { letter = c; r.at += 1 } else if letter == 0 || letter | 32 == 122 { return }
            let near = letter & 32 != 0, from = near ? now : .zero
            func point() -> CGPoint? { guard let x = r.next(), let y = r.next() else { return nil }; return CGPoint(x: from.x + x, y: from.y + y) }
            // After `Z` without `M` it goes on from where it began.
            if !drawn, letter | 32 != 109 { p.move(to: now); drawn = true }
            let was = bend
            bend = nil
            switch letter | 32 {
            case 109: guard let q = point() else { return }; p.move(to: q); (now, start, drawn) = (q, q, true); letter = near ? 108 : 76
            case 108: guard let q = point() else { return }; p.addLine(to: q); now = q
            case 104: guard let x = r.next() else { return }; now.x = from.x + x; p.addLine(to: now)
            case 118: guard let y = r.next() else { return }; now.y = from.y + y; p.addLine(to: now)
            case 99: guard let a = point(), let b = point(), let q = point() else { return }; p.addCurve(to: q, control1: a, control2: b); (now, bend) = (q, b)
            case 115: guard let b = point(), let q = point() else { return }; let a = was.map { CGPoint(x: 2 * now.x - $0.x, y: 2 * now.y - $0.y) } ?? now; p.addCurve(to: q, control1: a, control2: b); (now, bend) = (q, b)
            case 113: guard let a = point(), let q = point() else { return }; p.addQuadCurve(to: q, control: a); (now, bend) = (q, a)
            case 116: guard let q = point() else { return }; let a = was.map { CGPoint(x: 2 * now.x - $0.x, y: 2 * now.y - $0.y) } ?? now; p.addQuadCurve(to: q, control: a); (now, bend) = (q, a)
            case 97:
                guard let a = r.next(), let b = r.next(), let turn = r.next(), let large = r.flag(), let sweep = r.flag(), let q = point() else { return }
                arc(p, now, q, abs(a), abs(b), turn * .pi / 180, large == 1, sweep == 1)
                now = q
            case 122: p.closeSubpath(); (now, drawn) = (start, false)
            default: return
            }
        }
    }
    private static func arc(_ p: CGMutablePath, _ a: CGPoint, _ b: CGPoint, _ rx: CGFloat, _ ry: CGFloat, _ turn: CGFloat, _ large: Bool, _ sweep: Bool) {
        guard a != b else { return }
        guard rx > 0, ry > 0 else { return p.addLine(to: b) }
        let (c, s) = (cos(turn), sin(turn)), dx = (a.x - b.x) / 2, dy = (a.y - b.y) / 2, x = c * dx + s * dy, y = c * dy - s * dx, over = x * x / (rx * rx) + y * y / (ry * ry), k = over > 1 ? over.squareRoot() : 1, rx = rx * k, ry = ry * k
        let under = rx * rx * y * y + ry * ry * x * x, f = (max(0, rx * rx * ry * ry - under) / under).squareRoot() * (large == sweep ? -1 : 1), mx = f * rx * y / ry, my = -f * ry * x / rx
        let from = atan2((y - my) / ry, (x - mx) / rx), to = atan2((-y - my) / ry, (-x - mx) / rx)
        var by = to - from
        if sweep, by < 0 { by += 2 * .pi } else if !sweep, by > 0 { by -= 2 * .pi }
        let m = CGAffineTransform(a: c * rx, b: s * rx, c: -s * ry, d: c * ry, tx: c * mx - s * my + (a.x + b.x) / 2, ty: s * mx + c * my + (a.y + b.y) / 2), n = Int((abs(by) / (.pi / 2) - 1e-6).rounded(.up)), step = by / CGFloat(max(1, n)), h = 4.0 / 3 * tan(step / 4)
        for i in 0..<max(1, n) {
            let u = from + CGFloat(i) * step, v = u + step
            p.addCurve(to: i == n - 1 ? b : CGPoint(x: cos(v), y: sin(v)).applying(m), control1: CGPoint(x: cos(u) - h * sin(u), y: sin(u) + h * cos(u)).applying(m), control2: CGPoint(x: cos(v) + h * sin(v), y: sin(v) - h * cos(v)).applying(m))
        }
    }
}

// MARK: PDF

/// Reads the first page of a file of PDF: its shapes, colours and pictures.
private nonisolated final class PDFReader {
    private indirect enum Item { case null, yes(Bool), number(CGFloat), name(String), text([UInt8]), word(String), list([Item]), dict([String: Item]), ref(Int), stream([String: Item], Range<Int>) }
    private let b: [UInt8]
    private var at = 0, places: [Int: Int] = [:], known: [Int: Item] = [:], packed: [Int: [UInt8]] = [:], list = DisplayList()
    private init(_ b: [UInt8]) { self.b = b }
    static func read(_ b: [UInt8]) -> Vector? {
        guard b.starts(with: Array("%PDF".utf8)) else { return nil }
        let me = PDFReader(b)
        me.index()
        return me.draw()
    }

    // MARK: What is in the file

    /// Where each thing begins: found by reading the file through, whatever its tables say.
    private func index() {
        let word = Array(" obj".utf8)
        var i = 0
        while i + 4 <= b.count {
            guard b[i] == 32, b[i + 1] == 111, b[i + 2] == 98, b[i + 3] == 106, Array(b[i..<i + 4]) == word else { i += 1; continue }
            var k = i - 1
            while k >= 0, digit(b[k]) { k -= 1 }
            if k >= 0, k < i - 1, b[k] == 32 || b[k] == 10 || b[k] == 13 {
                var n = k - 1
                while n >= 0, digit(b[n]) { n -= 1 }
                if n < k - 1, let id = Int(String(decoding: b[(n + 1)..<k], as: UTF8.self)) { places[id] = i + 4 }
            }
            i += 4
        }
        // Some lie in a stream, one after another.
        for (_, p) in places.sorted(by: { $0.value < $1.value }) {
            at = p
            guard case .stream(let d, _)? = item(top: true), case .name("ObjStm")? = d["Type"], let n = whole(d["N"]), let first = whole(d["First"]) else { continue }
            at = p
            guard let all = bytes(item(top: true) ?? .null) else { continue }
            let inner = PDFReader(all), count = n
            var heads: [(Int, Int)] = []
            for _ in 0..<count { if case .number(let id)? = inner.item(), case .number(let o)? = inner.item() { heads.append((Int(id), Int(o))) } }
            for (id, o) in heads where places[id] == nil { inner.at = first + o; if let v = inner.item() { known[id] = v } }
        }
    }
    private func digit(_ c: UInt8) -> Bool { c >= 48 && c <= 57 }
    private func blank(_ c: UInt8) -> Bool { c == 32 || c == 10 || c == 13 || c == 9 || c == 0 || c == 12 }
    private func mark(_ c: UInt8) -> Bool { [40, 41, 60, 62, 91, 93, 123, 125, 47, 37].contains(c) }
    private func space() { while at < b.count { if b[at] == 37 { while at < b.count, b[at] != 10, b[at] != 13 { at += 1 } } else if blank(b[at]) { at += 1 } else { return } } }
    private func item(top: Bool = false) -> Item? {
        space()
        guard at < b.count else { return nil }
        let c = b[at]
        switch c {
        case 47:
            at += 1
            var n: [UInt8] = []
            while at < b.count, !blank(b[at]), !mark(b[at]) { if b[at] == 35, at + 2 < b.count, let h = UInt8(String(decoding: b[(at + 1)...(at + 2)], as: UTF8.self), radix: 16) { n.append(h); at += 3 } else { n.append(b[at]); at += 1 } }
            return .name(String(decoding: n, as: UTF8.self))
        case 91:
            at += 1
            var all: [Item] = []
            while true { space(); guard at < b.count else { return .list(all) }; if b[at] == 93 { at += 1; return .list(all) }; guard let i = item() else { return .list(all) }; all.append(i) }
        case 40:
            at += 1
            var depth = 1, s: [UInt8] = []
            while at < b.count { let c = b[at]; at += 1; if c == 92, at < b.count { s.append(b[at]); at += 1; continue }; if c == 40 { depth += 1 } else if c == 41 { depth -= 1; if depth == 0 { break } }; s.append(c) }
            return .text(s)
        case 60 where at + 1 < b.count && b[at + 1] == 60:
            at += 2
            var d: [String: Item] = [:]
            while true {
                space()
                guard at < b.count else { break }
                if b[at] == 62 { at += 2; break }
                guard case .name(let k)? = item(), let v = item() else { break }
                d[k] = v
            }
            guard top else { return .dict(d) }
            let was = at
            space()
            if at + 6 <= b.count, String(decoding: b[at..<at + 6], as: UTF8.self) == "stream" {
                at += 6
                if at < b.count, b[at] == 13 { at += 1 }
                if at < b.count, b[at] == 10 { at += 1 }
                let from = at, n = whole(d["Length"]) ?? 0
                return .stream(d, from..<min(b.count, from + max(0, n)))
            }
            at = was
            return .dict(d)
        case 60:
            at += 1
            var h: [UInt8] = []
            while at < b.count, b[at] != 62 { if let v = Character(UnicodeScalar(b[at])).hexDigitValue { h.append(UInt8(v)) }; at += 1 }
            at += 1
            if h.count % 2 == 1 { h.append(0) }
            return .text(stride(from: 0, to: h.count, by: 2).map { h[$0] << 4 | h[$0 + 1] })
        case 41, 62, 93, 123, 125: at += 1; return .null
        default:
            let from = at
            while at < b.count, !blank(b[at]), !mark(b[at]) { at += 1 }
            let w = String(decoding: b[from..<at], as: UTF8.self)
            if digit(c) || c == 43 || c == 45 || c == 46 {
                // `3 0 R` is another thing of the file.
                if digit(c), let id = Int(w) {
                    let was = at
                    space()
                    let g = at
                    while at < b.count, digit(b[at]) { at += 1 }
                    if at > g { space(); if at < b.count, b[at] == 82, at + 1 >= b.count || blank(b[at + 1]) || mark(b[at + 1]) { at += 1; return .ref(id) } }
                    at = was
                }
                return .number(CGFloat(Double(w) ?? 0))
            }
            return w == "true" ? .yes(true) : w == "false" ? .yes(false) : w == "null" ? .null : .word(w)
        }
    }
    private func real(_ i: Item?) -> Item? {
        guard case .ref(let id)? = i else { return i }
        if let k = known[id] { return k }
        guard let p = places[id] else { return nil }
        let was = at
        at = p
        let v = item(top: true)
        at = was
        known[id] = v
        return v
    }
    private func whole(_ i: Item?) -> Int? { if case .number(let n)? = real(i) { return Int(n) }; return nil }
    private func number(_ i: Item?) -> CGFloat? { if case .number(let n)? = real(i) { return n }; return nil }
    private func dict(_ i: Item?) -> [String: Item]? { switch real(i) { case .dict(let d)?: return d; case .stream(let d, _)?: return d; default: return nil } }
    private func items(_ i: Item?) -> [Item]? { if case .list(let l)? = real(i) { return l }; return nil }
    private func numbers(_ i: Item?) -> [CGFloat] { (items(i) ?? []).compactMap(number) }
    private func bytes(_ i: Item) -> [UInt8]? {
        guard case .stream(let d, let r)? = real(i) else { return nil }
        var out = Array(b[r]), filters: [String] = []
        switch real(d["Filter"]) { case .name(let n)?: filters = [n]; case .list(let l)?: filters = l.compactMap { if case .name(let n)? = real($0) { n } else { nil } }; default: break }
        for (k, f) in filters.enumerated() {
            guard f == "FlateDecode" || f == "Fl" else { unready("the filter \(f) of a PDF picture") }
            guard let o = out.withUnsafeBytes({ _Unpacker("deflate").push($0) }) else { return nil }
            out = o
            let p = dict(items(d["DecodeParms"]).map { k < $0.count ? $0[k] : .null } ?? d["DecodeParms"])
            if let p, let kind = whole(p["Predictor"]), kind > 1 { out = undo(out, kind, max(1, (whole(p["Colors"]) ?? 1) * (whole(p["BitsPerComponent"]) ?? 8) / 8), ((whole(p["Colors"]) ?? 1) * (whole(p["BitsPerComponent"]) ?? 8) * (whole(p["Columns"]) ?? 1) + 7) / 8) }
        }
        return out
    }
    /// What was written as the difference from what is beside it and above it
    private func undo(_ d: [UInt8], _ kind: Int, _ px: Int, _ row: Int) -> [UInt8] {
        guard kind >= 10 else { unready("the predictor \(kind) of a PDF picture") }
        var out: [UInt8] = [], above = [UInt8](repeating: 0, count: row), i = 0
        while i + row < d.count + 0 || i + row + 1 <= d.count {
            let way = d[i]
            var line = Array(d[(i + 1)..<(i + 1 + row)])
            for x in 0..<row {
                let a = x >= px ? Int(line[x - px]) : 0, u = Int(above[x]), c = x >= px ? Int(above[x - px]) : 0
                let add: Int = switch way { case 1: a; case 2: u; case 3: (a + u) / 2; case 4: { let p = a + u - c, (q, r, s) = (abs(p - a), abs(p - u), abs(p - c)); return q <= r && q <= s ? a : r <= s ? u : c }(); default: 0 }
                line[x] = UInt8(truncatingIfNeeded: Int(line[x]) + add)
            }
            out += line
            above = line
            i += row + 1
        }
        return out
    }

    // MARK: Drawing

    private struct Look { var fill = Ink.color(CGColor(gray: 0, alpha: 1)), stroke = Ink.color(CGColor(gray: 0, alpha: 1)), fillSpace = "DeviceGray", strokeSpace = "DeviceGray", fillOpacity: CGFloat = 1, strokeOpacity: CGFloat = 1, line = ListLine(1), blend = CGBlendMode.normal, way = CGAffineTransform.identity }
    private func draw() -> Vector? {
        // The first page, down the tree of them from the root
        func first(_ i: Item?, _ had: [String: Item], _ depth: Int) -> [String: Item]? {
            guard depth < 32, var d = dict(i) else { return nil }
            for k in ["Resources", "MediaBox", "CropBox", "Rotate"] where d[k] == nil { d[k] = had[k] }
            if let kids = items(d["Kids"]) { for k in kids { if let p = first(k, d, depth + 1) { return p } }; return nil }
            return d
        }
        var root: Item?
        for id in Set(places.keys).union(known.keys).sorted() { if let d = dict(.ref(id)), case .name("Catalog")? = d["Type"] { root = d["Pages"] } }
        guard let page = first(root, [:], 0) else { return nil }
        let m = numbers(page["CropBox"] ?? page["MediaBox"])
        guard m.count == 4 else { return nil }
        let box = CGRect(x: min(m[0], m[2]), y: min(m[1], m[3]), width: abs(m[2] - m[0]), height: abs(m[3] - m[1]))
        if let r = whole(page["Rotate"]), r % 360 != 0 { unready("a page of a PDF picture that is turned") }
        var all: [UInt8] = []
        for c in items(page["Contents"]) ?? [page["Contents"] ?? .null] { all += bytes(c) ?? []; all.append(10) }
        list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: -box.minX, ty: box.maxY))
        run(all, dict(page["Resources"]) ?? [:], Look(), 0)
        return Vector(box.size, list)
    }
    private func run(_ code: [UInt8], _ has: [String: Item], _ first: Look, _ depth: Int) {
        guard depth < 16 else { return }
        let r = PDFReader(code)
        var look = first, kept: [Look] = [], args: [Item] = [], path = CGMutablePath(), now = CGPoint.zero, clip: CGPathFillRule?, opened = 0
        func n(_ i: Int) -> CGFloat { if i < args.count, case .number(let v) = args[i] { v } else { 0 } }
        func all() -> [CGFloat] { args.compactMap { if case .number(let v) = $0 { v } else { nil } } }
        func named() -> String? { if case .name(let s)? = args.last { s } else { nil } }
        func color(_ v: [CGFloat], _ space: String) -> Ink {
            func part(_ i: Int) -> CGFloat { v.count >= 4 ? 1 - min(1, v[i] + v[3]) : v.count == 3 ? v[i] : v.first ?? 0 }
            return .color(CGColor(srgbRed: part(0), green: part(1), blue: part(2), alpha: 1))
        }
        func faded(_ i: Ink, _ o: CGFloat) -> Ink { if o < 1, case .color(let c) = i { .color(c.copy(alpha: c.alpha * o)!) } else { i } }
        func paint(fill: CGPathFillRule?, stroke: Bool) {
            if !path.isEmpty {
                if let fill { list.fill(.path(path), faded(look.fill, look.fillOpacity), rule: fill, blend: look.blend) }
                if stroke { list.stroke(.path(path), faded(look.stroke, look.strokeOpacity), look.line, blend: look.blend) }
                if let clip { list.clip(.path(path), clip) }
            } else if clip != nil { list.clip(.rect(.zero)) }
            (path, clip) = (CGMutablePath(), nil)
        }
        func space(_ i: Item?) -> String { switch real(i) { case .name(let s)?: return s; case .list(let l)?: if case .name(let s)? = l.first.flatMap(real) { return s }; return ""; default: return "" } }
        func set(_ fill: Bool) {
            if let name = named() {
                guard let p = dict(dict(has["Pattern"])?[name]), whole(p["PatternType"]) == 2, let s = shading(p["Shading"]) else { unready("a pattern in a PDF picture") }
                if fill { look.fill = s } else { look.stroke = s }
                return
            }
            if fill { look.fill = color(all(), look.fillSpace) } else { look.stroke = color(all(), look.strokeSpace) }
        }
        while let i = r.item() {
            guard case .word(let w) = i else { args.append(i); continue }
            switch w {
            case "q": kept.append(look); list.save(); opened += 1
            case "Q": if let l = kept.popLast() { look = l; list.restore(); opened -= 1 }
            case "cm": let v = all(); if v.count == 6 { let m = CGAffineTransform(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5]); list.transform(m); look.way = m.concatenating(look.way) }
            case "m": now = CGPoint(x: n(0), y: n(1)); path.move(to: now)
            case "l": now = CGPoint(x: n(0), y: n(1)); path.addLine(to: now)
            case "c": now = CGPoint(x: n(4), y: n(5)); path.addCurve(to: now, control1: CGPoint(x: n(0), y: n(1)), control2: CGPoint(x: n(2), y: n(3)))
            case "v": let q = CGPoint(x: n(2), y: n(3)); path.addCurve(to: q, control1: now, control2: CGPoint(x: n(0), y: n(1))); now = q
            case "y": now = CGPoint(x: n(2), y: n(3)); path.addCurve(to: now, control1: CGPoint(x: n(0), y: n(1)), control2: now)
            case "h": path.closeSubpath()
            case "re": let q = CGPoint(x: n(0), y: n(1)); path.move(to: q); path.addLine(to: CGPoint(x: q.x + n(2), y: q.y)); path.addLine(to: CGPoint(x: q.x + n(2), y: q.y + n(3))); path.addLine(to: CGPoint(x: q.x, y: q.y + n(3))); path.closeSubpath(); now = q
            case "f", "F": paint(fill: .winding, stroke: false)
            case "f*": paint(fill: .evenOdd, stroke: false)
            case "B": paint(fill: .winding, stroke: true)
            case "B*": paint(fill: .evenOdd, stroke: true)
            case "b": path.closeSubpath(); paint(fill: .winding, stroke: true)
            case "b*": path.closeSubpath(); paint(fill: .evenOdd, stroke: true)
            case "S": paint(fill: nil, stroke: true)
            case "s": path.closeSubpath(); paint(fill: nil, stroke: true)
            case "n": paint(fill: nil, stroke: false)
            case "W": clip = .winding
            case "W*": clip = .evenOdd
            case "w": look.line.width = n(0)
            case "J": look.line.cap = CGLineCap(rawValue: Int32(n(0))) ?? .butt
            case "j": look.line.join = CGLineJoin(rawValue: Int32(n(0))) ?? .miter
            case "M": look.line.miter = n(0)
            case "d": if case .list(let l)? = args.first { look.line.dash = l.compactMap(number); look.line.phase = n(1) }
            case "g", "rg", "k": look.fill = color(all(), "")
            case "G", "RG", "K": look.stroke = color(all(), "")
            case "cs": look.fillSpace = space(dict(has["ColorSpace"])?[named() ?? ""] ?? args.last); look.fill = .color(CGColor(gray: 0, alpha: 1))
            case "CS": look.strokeSpace = space(dict(has["ColorSpace"])?[named() ?? ""] ?? args.last); look.stroke = .color(CGColor(gray: 0, alpha: 1))
            case "sc", "scn": if look.fillSpace == "Separation" || look.fillSpace == "DeviceN" || look.fillSpace == "Indexed" { unready("a colour space of a PDF picture") as Void }; set(true)
            case "SC", "SCN": set(false)
            case "gs":
                guard let g = dict(dict(has["ExtGState"])?[named() ?? ""]) else { break }
                if let a = number(g["ca"]) { look.fillOpacity = a }
                if let a = number(g["CA"]) { look.strokeOpacity = a }
                if let w = number(g["LW"]) { look.line.width = w }
                if case .name(let m)? = real(g["BM"]) { look.blend = ["Normal": .normal, "Multiply": .multiply, "Screen": .screen, "Overlay": .overlay, "Darken": .darken, "Lighten": .lighten, "ColorDodge": .colorDodge, "ColorBurn": .colorBurn, "SoftLight": .softLight, "HardLight": .hardLight, "Difference": .difference, "Exclusion": .exclusion, "Hue": .hue, "Saturation": .saturation, "Color": .color, "Luminosity": .luminosity][m] ?? .normal }
                if let m = real(g["SMask"]), case .dict = m { unready("a soft mask of a PDF picture") as Void }
            case "sh": if let s = shading(dict(has["Shading"])?[named() ?? ""]) { list.fill(.rect(CGRect(x: -1e5, y: -1e5, width: 2e5, height: 2e5)), s, blend: look.blend, opacity: look.fillOpacity) }
            case "Do":
                guard let x = dict(has["XObject"])?[named() ?? ""], let d = dict(x), case .name(let kind)? = real(d["Subtype"]) else { break }
                if kind == "Image" { picture(x, d, look.fillOpacity); break }
                list.save()
                let m = numbers(d["Matrix"]), b = numbers(d["BBox"])
                if m.count == 6 { list.transform(CGAffineTransform(a: m[0], b: m[1], c: m[2], d: m[3], tx: m[4], ty: m[5])) }
                if b.count == 4 { list.clip(.rect(CGRect(x: min(b[0], b[2]), y: min(b[1], b[3]), width: abs(b[2] - b[0]), height: abs(b[3] - b[1])))) }
                // What is a group is one with its opacity.
                let group = d["Group"] != nil && look.fillOpacity < 1
                var inner = look
                if group { list.layer(opacity: look.fillOpacity); (inner.fillOpacity, inner.strokeOpacity) = (1, 1) }
                run(bytes(x) ?? [], dict(d["Resources"]) ?? has, inner, depth + 1)
                if group { list.restore() }
                list.restore()
            case "BT": unready("words in a PDF picture") as Void
            case "BI": unready("a picture within the lines of a PDF picture") as Void
            default: break
            }
            args = []
        }
        while opened > 0 { list.restore(); opened -= 1 }
    }
    private func picture(_ x: Item, _ d: [String: Item], _ opacity: CGFloat) {
        guard let w = whole(d["Width"]), let h = whole(d["Height"]), w > 0, h > 0, let px = bytes(x) else { return }
        var n = 0
        switch real(d["ColorSpace"]) {
        case .name("DeviceRGB")?: n = 3
        case .name("DeviceGray")?: n = 1
        case .list(let l)?: if case .name("ICCBased")? = l.first.flatMap(real), l.count > 1, let p = dict(l[1]) { n = whole(p["N"]) ?? 0 } else if case .name("CalRGB")? = l.first.flatMap(real) { n = 3 }
        default: break
        }
        guard n == 1 || n == 3, whole(d["BitsPerComponent"]) == 8, px.count >= w * h * n else { unready("the kind of a picture in a PDF picture") }
        let mask = d["SMask"].flatMap { m in dict(m).flatMap { whole($0["Width"]) == w && whole($0["Height"]) == h && whole($0["BitsPerComponent"]) == 8 ? bytes(m) : nil } }
        var out = [UInt8](repeating: 255, count: w * h * 4)
        for i in 0..<(w * h) { let a = mask.map { Int($0[i]) } ?? 255; for c in 0..<3 { out[i * 4 + c] = UInt8(Int(px[i * n + (n == 3 ? c : 0)]) * a / 255) }; out[i * 4 + 3] = UInt8(a) }
        guard let p = CGDataProvider(data: Data(out) as CFData), let i = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: p, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return }
        list.save()
        list.transform(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 1))
        list.image(i, to: CGRect(x: 0, y: 0, width: 1, height: 1), opacity: opacity)
        list.restore()
    }
    private func shading(_ i: Item?) -> Ink? {
        guard let d = dict(i), let kind = whole(d["ShadingType"]), kind == 2 || kind == 3 else { unready("a shading of a PDF picture") }
        let c = numbers(d["Coords"]), e = (items(d["Extend"]) ?? []).map { if case .yes(let y)? = real($0) { y } else { false } }, before = e.first ?? false, after = e.last ?? false
        var stops: [Ink.Stop] = []
        func rgb(_ v: [CGFloat]) -> CGColor { v.count == 3 ? CGColor(srgbRed: v[0], green: v[1], blue: v[2], alpha: 1) : CGColor(gray: v.first ?? 0, alpha: 1) }
        func take(_ f: Item?, _ a: CGFloat, _ b: CGFloat) {
            guard let f = dict(f) else { return }
            switch whole(f["FunctionType"]) {
            case 2?: stops.append((rgb(numbers(f["C0"])), a)); stops.append((rgb(numbers(f["C1"])), b))
            case 3?: let all = items(f["Functions"]) ?? [], cuts = [0] + numbers(f["Bounds"]) + [1]; for (i, g) in all.enumerated() where i + 1 < cuts.count { take(g, a + cuts[i] * (b - a), a + cuts[i + 1] * (b - a)) }
            default: unready("a shading of a PDF picture")
            }
        }
        take(d["Function"], 0, 1)
        guard !stops.isEmpty else { return nil }
        if kind == 2, c.count == 4 { return .linear(stops, CGPoint(x: c[0], y: c[1]), CGPoint(x: c[2], y: c[3]), before: before, after: after) }
        if kind == 3, c.count == 6 { return .radial(stops, CGPoint(x: c[0], y: c[1]), c[2], CGPoint(x: c[3], y: c[4]), c[5], before: before, after: after) }
        return nil
    }
}
