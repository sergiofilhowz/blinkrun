@_spi(Modules) import CoreGraphics
@_spi(Modules) import CoreText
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
    static func read(_ bytes: [UInt8], name: String) -> Vector? { name.lowercased().hasSuffix(".svg") ? SVGReader.read(bytes) : PDFVector.read(bytes) }
}

// MARK: SVG

/// What a file of SVG is made of
nonisolated final class VectorTag {
    let name: String
    enum Said { case words(String), tag(VectorTag) }
    var has: [String: String], kids: [VectorTag] = [], words = "", said: [Said] = []
    unowned(unsafe) let up: VectorTag?
    init(_ n: String, _ h: [String: String], _ up: VectorTag?) { (name, has, self.up) = (n, h, up) }
}
nonisolated final class VectorTagReader: NSObject, XMLParserDelegate {
    var root: VectorTag?, now: VectorTag?, all: [VectorTag] = []
    func parser(_ parser: XMLParser, didStartElement n: String, namespaceURI: String?, qualifiedName: String?, attributes has: [String: String]) {
        let t = VectorTag(n.split(separator: ":").last.map(String.init) ?? n, has, now)
        all.append(t)
        if let now { now.kids.append(t); now.said.append(.tag(t)) } else { root = t }
        now = t
    }
    func parser(_ parser: XMLParser, didEndElement: String, namespaceURI: String?, qualifiedName: String?) { now = now?.up }
    func parser(_ parser: XMLParser, foundCharacters s: String) { now?.words += s; now?.said.append(.words(s)) }
}
nonisolated final class SVGReader {
    private enum Fill { case none, color(CGColor), shade(String) }
    /// What goes from a tag to what is in it
    private struct Look {
        var fill = Fill.color(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)), stroke = Fill.none, color = CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), fillOpacity: CGFloat = 1, strokeOpacity: CGFloat = 1, rule = CGPathFillRule.winding, line = ListLine(1, miter: 4), size: CGFloat = 16, font = "Times", spacing: CGFloat = 0, anchor = "start"
    }
    private(set) var ids: [String: VectorTag] = [:], root: VectorTag?
    private var rules: [(name: String, says: [String: String])] = [], own: [String: String] = [:], isMask = false, list = DisplayList(), room = CGSize.zero, depth = 0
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
        // A part of nothing is no size.
        func side(_ n: String, _ other: CGFloat?) -> CGFloat? { guard let s = root.has[n], !s.hasSuffix("%") else { return other }; return Self.length(s) }
        guard let w = side("width", box?.width), let h = side("height", box?.height), w > 0, h > 0 else { return nil }
        room = box?.size ?? CGSize(width: w, height: h)
        if let box { list.transform(Self.fit(box, CGRect(x: 0, y: 0, width: w, height: h), root.has["preserveAspectRatio"])) }
        var look = Look()
        let opacity = take(root, &look)["opacity"].flatMap { Self.numbers($0).first } ?? 1
        if opacity < 1 { list.layer(opacity: max(0, opacity)) }
        for k in root.kids { draw(k, look) }
        if opacity < 1 { list.restore() }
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

    /// Names stand with blanks or commas between them, and each holds by itself: `g .a` is all groups and all that is `.a`. What is in `@media` isn't heard.
    private func take(_ css: String) {
        var rest = css[...]
        while let a = rest.firstIndex(of: "{") {
            let names = rest[..<a].split { ", \n\t\r".contains($0) }
            if names.first(where: { !$0.hasPrefix("/*") })?.hasPrefix("@") == true {
                var i = rest.index(after: a), deep = 1
                while i < rest.endIndex, deep > 0 { deep += rest[i] == "{" ? 1 : rest[i] == "}" ? -1 : 0; i = rest.index(after: i) }
                rest = rest[i...]
                continue
            }
            guard let b = rest[a...].firstIndex(of: "}") else { return }
            let says = Self.says(String(rest[rest.index(after: a)..<b]))
            for (k, v) in says where k.hasPrefix("--") { own[k] = v }
            for n in names { rules.append((String(n), says)) }
            rest = rest[rest.index(after: b)...]
        }
    }
    private static func says(_ s: String) -> [String: String] {
        var out: [String: String] = [:]
        // Nothing between two semicolons is its end.
        for one in s.split(separator: ";", omittingEmptySubsequences: false).enumerated().prefix(while: { $0.offset == 0 || !$0.element.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }).map(\.element) { let p = one.split(separator: ":", maxSplits: 1); if p.count == 2 { out[p[0].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] = p[1].trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "!important", with: "") } }
        return out
    }
    /// What holds for a tag: the rules of the file, over them its attributes, and over those its own style. Of the rules those for its class come first, then its
    /// name's own, then those for its kind, and of each sort the later one holds. The drawing as a whole and the stops of gradients have no rules.
    func said(_ t: VectorTag) -> [String: String] {
        var all: [String: String] = [:]
        let classes = Set((t.has["class"] ?? "").split(separator: " ").map { "." + String($0) })
        if t !== root, t.name != "stop" {
            for (n, says) in rules where classes.contains(n) { all.merge(says) { $1 } }
            if let id = t.has["id"] { for (n, says) in rules where n == "#" + id { all.merge(says) { $1 } } }
            for (n, says) in rules where n == t.name { all.merge(says) { $1 } }
        }
        all.merge(t.has) { $1 }
        if let s = t.has["style"] { all.merge(Self.says(s)) { $1 } }
        if !own.isEmpty { for (k, v) in all where v.hasPrefix("var(") { all[k] = own[v.dropFirst(4).prefix { $0 != ")" && $0 != "," }.trimmingCharacters(in: .whitespaces)] } }
        return all
    }
    @discardableResult private func take(_ t: VectorTag, _ l: inout Look) -> [String: String] {
        let s = said(t)
        func ink(_ n: String, _ now: Fill) -> Fill {
            guard let v = s[n]?.trimmingCharacters(in: .whitespaces), v != "inherit" else { return now }
            if v == "none" { return .none }
            if v.hasPrefix("url(") { return link(v).map { .shade($0.has["id"]!) } ?? now }
            return Self.color(v, l.color).map(Fill.color) ?? now
        }
        if let c = s["color"], let c = Self.color(c, l.color) { l.color = c }
        l.fill = ink("fill", l.fill)
        l.stroke = ink("stroke", l.stroke)
        // A percentage is only its number, and less than nothing isn't heard.
        func part(_ n: String) -> CGFloat? { s[n].flatMap { Self.numbers($0).first }.flatMap { $0 < 0 ? nil : min(1, $0) } }
        if let o = part("fill-opacity") { l.fillOpacity = o }
        if let o = part("stroke-opacity") { l.strokeOpacity = o }
        if let r = s["fill-rule"] { l.rule = r == "evenodd" ? .evenOdd : .winding }
        if let w = s["stroke-width"].map(Self.length), w >= 0 { l.line.width = w }
        if let c = s["stroke-linecap"] { l.line.cap = c == "round" ? .round : c == "square" ? .square : .butt }
        if let j = s["stroke-linejoin"] { l.line.join = j == "round" ? .round : j == "bevel" ? .bevel : .miter }
        if let m = s["stroke-miterlimit"].flatMap({ Self.numbers($0).first }) { l.line.miter = m }
        if let d = s["stroke-dasharray"] { let n = d == "none" ? [] : Self.numbers(d); l.line.dash = n.reduce(0, +) > 0 ? n.count % 2 == 1 ? n + n : n : [] }
        if let p = s["stroke-dashoffset"].flatMap({ Self.numbers($0).first }) { l.line.phase = p }
        if let v = s["font-size"] { l.size = Self.length(v) }
        if let v = s["font-family"] { l.font = v }
        if let v = s["letter-spacing"] { l.spacing = Self.length(v) }
        if let v = s["text-anchor"] { l.anchor = v }
        return s
    }
    /// What `url(#name)` stands for. With quotes or blanks in it it is none.
    private func link(_ v: String) -> VectorTag? { v.hasPrefix("url(#") ? ids[String(v.dropFirst(5).prefix { $0 != ")" })] : nil }
    /// An inch is 72 here, as on paper, and what isn't a length of paper (`px`, `em`, `pc`, `%`) is only its number.
    private static func length(_ s: String) -> CGFloat {
        guard let n = numbers(s).first else { return 0 }
        for (u, k) in [("mm", 72 / 25.4), ("cm", 72 / 2.54), ("in", 72)] as [(String, CGFloat)] where s.hasSuffix(u) { return n * k }
        return n
    }
    static func numbers(_ s: String) -> [CGFloat] { var r = Numbers(s), out: [CGFloat] = []; while let n = r.next() { out.append(n) }; return out }
    static func color(_ s: String, _ now: CGColor) -> CGColor? {
        let s = s.trimmingCharacters(in: .whitespaces).lowercased()
        func of(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a) }
        if s == "currentcolor" { return now }
        if s == "none" { return of(0, 0, 0, 0) }
        if s.hasPrefix("#") {
            let d = s.dropFirst().compactMap(\.hexDigitValue).map(CGFloat.init)
            switch d.count {
            case 3: return of(d[0] * 17, d[1] * 17, d[2] * 17)
            case 6: return of(d[0] * 16 + d[1], d[2] * 16 + d[3], d[4] * 16 + d[5])
            default: return nil
            }
        }
        if let i = s.firstIndex(of: "(") {
            guard s.hasPrefix("rgb") || s.hasPrefix("hsl") || s.hasPrefix("color(display-p3") || s.hasPrefix("color(srgb") else { return nil }
            let inside = s[s.index(after: i)...].prefix { $0 != ")" }
            var parts = inside.split { $0 == "," || $0 == " " }.map(String.init)
            if s.hasPrefix("color(") { parts = inside.split(separator: " ").dropFirst().map { String(Double($0).map { $0 * 255 } ?? 0) } }
            let n = parts.map { Self.numbers($0).first ?? 0 }
            guard n.count >= 3 else { return nil }
            let a = n.count > 3 ? parts[3].hasSuffix("%") ? n[3] / 100 : n[3] : 1
            if s.hasPrefix("hsl") {
                // The round has 255 parts for it, and not 360.
                let h = n[0] * 360 / 255 / 60, sat = n[1] / 100, l = n[2] / 100
                func tone(_ k: CGFloat) -> CGFloat { let x = (k + h * 2).truncatingRemainder(dividingBy: 12); return 255 * (l - sat * min(l, 1 - l) * max(-1, min(x - 3, 9 - x, 1))) }
                return of(tone(0), tone(8), tone(4), a)
            }
            func part(_ i: Int) -> CGFloat { parts[i].hasSuffix("%") ? n[i] * 2.55 : n[i] }
            return of(max(0, min(255, part(0))), max(0, min(255, part(1))), max(0, min(255, part(2))), a)
        }
        return names[s].map { of(CGFloat($0 >> 16), CGFloat($0 >> 8 & 255), CGFloat($0 & 255)) }
    }
    private static let names: [String: UInt32] = {
        let all = "aliceblue f0f8ff antiquewhite faebd7 aqua 00ffff aquamarine 7fffd4 azure f0ffff beige f5f5dc bisque ffe4c4 black 000000 blanchedalmond ffebcd blue 0000ff blueviolet 8a2be2 brown a52a2a burlywood deb887 cadetblue 5f9ea0 chartreuse 7fff00 chocolate d2691e coral ff7f50 cornflowerblue 6495ed cornsilk fff8dc crimson dc143c cyan 00ffff darkblue 00008b darkcyan 008b8b darkgoldenrod b8860b darkgray a9a9a9 darkgreen 006400 darkgrey a9a9a9 darkkhaki bdb76b darkmagenta 8b008b darkolivegreen 556b2f darkorange ff8c00 darkorchid 9932cc darkred 8b0000 darksalmon e9967a darkseagreen 8fbc8f darkslateblue 483d8b darkslategray 2f4f4f darkslategrey 2f4f4f darkturquoise 00ced1 darkviolet 9400d3 deeppink ff1493 deepskyblue 00bfff dimgray 696969 dimgrey 696969 dodgerblue 1e90ff firebrick b22222 floralwhite fffaf0 forestgreen 228b22 fuchsia ff00ff gainsboro dcdcdc ghostwhite f8f8ff gold ffd700 goldenrod daa520 gray 808080 green 008000 greenyellow adff2f grey 808080 honeydew f0fff0 hotpink ff69b4 indianred cd5c5c indigo 4b0082 ivory fffff0 khaki f0e68c lavender e6e6fa lavenderblush fff0f5 lawngreen 7cfc00 lemonchiffon fffacd lightblue add8e6 lightcoral f08080 lightcyan e0ffff lightgoldenrodyellow fafad2 lightgray d3d3d3 lightgreen 90ee90 lightgrey d3d3d3 lightpink ffb6c1 lightsalmon ffa07a lightseagreen 20b2aa lightskyblue 87cefa lightslategray 778899 lightslategrey 778899 lightsteelblue b0c4de lightyellow ffffe0 lime 00ff00 limegreen 32cd32 linen faf0e6 magenta ff00ff maroon 800000 mediumaquamarine 66cdaa mediumblue 0000cd mediumorchid ba55d3 mediumpurple 9370db mediumseagreen 3cb371 mediumslateblue 7b68ee mediumspringgreen 00fa9a mediumturquoise 48d1cc mediumvioletred c71585 midnightblue 191970 mintcream f5fffa mistyrose ffe4e1 moccasin ffe4b5 navajowhite ffdead navy 000080 oldlace fdf5e6 olive 808000 olivedrab 6b8e23 orange ffa500 orangered ff4500 orchid da70d6 palegoldenrod eee8aa palegreen 98fb98 paleturquoise afeeee palevioletred db7093 papayawhip ffefd5 peachpuff ffdab9 peru cd853f pink ffc0cb plum dda0dd powderblue b0e0e6 purple 800080 rebeccapurple 663399 red ff0000 rosybrown bc8f8f royalblue 4169e1 saddlebrown 8b4513 salmon fa8072 sandybrown f4a460 seagreen 2e8b57 seashell fff5ee sienna a0522d silver c0c0c0 skyblue 87ceeb slateblue 6a5acd slategray 708090 slategrey 708090 snow fffafa springgreen 00ff7f steelblue 4682b4 tan d2b48c teal 008080 thistle d8bfd8 tomato ff6347 turquoise 40e0d0 violet ee82ee wheat f5deb3 white ffffff whitesmoke f5f5f5 yellow ffff00 yellowgreen 9acd32".split(separator: " ")
        return Dictionary(uniqueKeysWithValues: stride(from: 0, to: all.count, by: 2).map { (String(all[$0]), UInt32(all[$0 + 1], radix: 16)!) })
    }()

    // MARK: Shapes

    private func draw(_ t: VectorTag, _ above: Look) {
        // What is in `switch` and in links isn't drawn; neither are markers and filters. What is hidden is drawn all the same, and two colours blend in no other way.
        guard !["a", "switch", "defs", "clipPath", "mask", "symbol", "style", "title", "desc", "metadata", "linearGradient", "radialGradient", "pattern", "marker", "filter"].contains(t.name), depth < 64 else { return }
        depth += 1
        defer { depth -= 1 }
        var look = above
        let s = take(t, &look)
        let way = s["transform"].map(Self.transform) ?? .identity, opacity = s["opacity"].flatMap { Self.numbers($0).first } ?? 1
        func target(_ n: String) -> VectorTag? { s[n].flatMap(link) }
        list.save()
        defer { list.restore() }
        list.transform(way)
        let own = outline(t)
        if let c = target("clip-path") {
            // Whatever rule it names, it is everything that its shapes go around.
            let p = CGMutablePath(), by = c.has["clipPathUnits"] == "objectBoundingBox", b = (own ?? box(t)).boundingBoxOfPath
            gather(c, by ? CGAffineTransform(a: b.width, b: 0, c: 0, d: b.height, tx: b.minX, ty: b.minY) : .identity, p)
            // One without any shape lets everything through.
            if !p.isEmpty { list.clip(.path(p)) }
        }
        let mask = target("mask")
        if mask != nil { list.layer() }
        if opacity < 1 { list.layer(opacity: max(0, opacity)) }
        switch t.name {
        case "g": for k in t.kids { draw(k, look) }
        case "svg":
            nested(t, Self.room(t, room), look)
        case "use":
            guard let id = t.has["href"] ?? t.has["xlink:href"], let o = ids[String(id.dropFirst())] else { break }
            let r = Self.room(t, .zero)
            list.transform(CGAffineTransform(translationX: r.minX, y: r.minY))
            // What it says itself holds in the place of what the other one does, where and how large it is among that.
            let one = VectorTag(o.name, o.has.merging(t.has.filter { !["id", "x", "y", "href", "xlink:href", "transform", "opacity", "clip-path", "mask"].contains($0.key) }) { $1 }, nil)
            one.kids = o.kids
            (one.words, one.said) = (o.words, o.said)
            if t.has["x"] != nil || t.has["y"] != nil || t.has["transform"] != nil { for k in ["x", "y", "transform"] { one.has[k] = nil } }
            guard o.name == "symbol" || o.name == "svg" else { draw(one, look); break }
            // A symbol fills its room whatever its own shape is, and may reach out of it. What it shows is as large as it says, or as its shapes are.
            var l = look
            take(one, &l)
            let whole = o.has["viewBox"].map(Self.numbers).flatMap { $0.count == 4 && $0[2] > 0 && $0[3] > 0 ? CGSize(width: $0[2], height: $0[3]) : nil } ?? box(o).boundingBoxOfPath.standardized.size
            if o.has["viewBox"] == nil { if whole.width > 0, whole.height > 0 { list.transform(CGAffineTransform(scaleX: r.width > 0 ? r.width / whole.width : 1, y: r.height > 0 ? r.height / whole.height : 1)) }; for k in o.kids { draw(k, l) } }
            else { nested(o, CGRect(origin: .zero, size: CGSize(width: r.width > 0 ? r.width : whole.width, height: r.height > 0 ? r.height : whole.height)), l, isSymbol: true) }
        case "image":
            guard let h = t.has["href"] ?? t.has["xlink:href"] else {
                let r = Self.room(t, .zero), p = CGMutablePath()
                p.addRect(r)
                p.move(to: r.origin); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.move(to: CGPoint(x: r.minX, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
                list.clip(.rect(r))
                list.stroke(.path(p), .color(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)), ListLine(1, miter: 10))
                break
            }
            guard h.hasPrefix("data:"), let comma = h.firstIndex(of: ","), let d = Data(base64Encoded: String(h[h.index(after: comma)...]), options: .ignoreUnknownCharacters), let i = UIImage(data: d)?.cgImage else { break }
            let r = Self.room(t, CGSize(width: i.width, height: i.height)), px = CGRect(x: 0, y: 0, width: CGFloat(i.width), height: CGFloat(i.height))
            list.clip(.rect(r))
            list.image(i, to: px.applying(Self.fit(px, r, t.has["preserveAspectRatio"])), by: .mean)
        case "text":
            // All that is in it is one line, in the look of the whole and neither bold nor slanted, from the first of its places on. Its blanks are all there, its
            // ends of lines aren't.
            func words(_ t: VectorTag) -> String { t.said.map { switch $0 { case .words(let s): s; case .tag(let k): words(k) } }.joined() }
            let line = String(words(t).unicodeScalars.filter { $0 != "\n" && $0 != "\r" }.map { $0 == "\t" ? " " : Character($0) }).trimmingCharacters(in: .whitespaces), p = Self.outline(line, look), w = p.boundingBoxOfPath.width
            let x = Self.numbers(s["x"] ?? "").first ?? 0, y = Self.numbers(s["y"] ?? "").first ?? 0
            guard let put = p.copy(using: [CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: x - (look.anchor == "middle" ? w / 2 : look.anchor == "end" ? w : 0), ty: y)]), !line.isEmpty else { break }
            paint(put, look)
        default:
            if let own { paint(own, look) }
        }
        if opacity < 1 { list.restore() }
        if let mask {
            // What a mask lets through is as much as it is light, even where it says that its alpha counts.
            list.layer(blend: .destinationIn, filters: [.luminance])
            var l = Look()
            let was = isMask, outer = list, b = (own ?? box(t)).boundingBoxOfPath, m = CGAffineTransform(a: b.width, b: 0, c: 0, d: b.height, tx: b.minX, ty: b.minY)
            isMask = true
            take(mask, &l)
            var r = Self.room(mask, mask.has["maskUnits"] == "userSpaceOnUse" ? room : CGSize(width: 1.2, height: 1.2))
            if mask.has["maskUnits"] != "userSpaceOnUse" { if mask.has["x"] == nil { r.origin.x = -0.1 }; if mask.has["y"] == nil { r.origin.y = -0.1 }; r = r.applying(m) }
            // It is a picture with a px for each unit of the drawing, however large that is seen. Where the room isn't so many whole ones it has one more, and
            // is pressed into the room with all it shows.
            let wide = Int(r.width.rounded(.up)), high = Int(r.height.rounded(.up))
            list = DisplayList()
            list.transform(CGAffineTransform(translationX: -r.minX, y: -r.minY))
            list.clip(.rect(r))
            if mask.has["maskContentUnits"] == "objectBoundingBox" { list.transform(m) }
            for k in mask.kids { draw(k, l) }
            let drawn = list
            (list, isMask) = (outer, was)
            if wide >= 1, high >= 1, wide * high < 40_000_000 { list.image(CGImage(width: wide, height: high, drawn: { drawn }), to: r, by: .mean) }
            list.restore()
            list.restore()
        }
    }
    private static func outline(_ s: String, _ l: Look) -> CGPath {
        let p = CGMutablePath(), font = CTFontCreateWithFontDescriptor(CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute: l.font] as CFDictionary), l.size, nil)
        for run in CTLineGetGlyphRuns(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font, .kern: l.spacing]) as CFAttributedString)) as! [CTRun] {
            let n = CTRunGetGlyphCount(run), own = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont
            var glyphs = [CGGlyph](repeating: 0, count: n), places = [CGPoint](repeating: .zero, count: n)
            CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: 0), &places)
            for (o, at) in zip(own.outlines(glyphs), places) { p.addPath(o, transform: CGAffineTransform(translationX: at.x, y: at.y)) }
        }
        return p
    }
    private func paint(_ p: CGPath, _ l: Look) {
        fill(p, l.fill, l.fillOpacity, p, l.rule)
        guard l.line.width > 0 else { return }
        if case .shade(let id) = l.stroke, ids[id]?.name == "pattern" { fill(p.copy(strokingWithWidth: l.line.width, lineCap: l.line.cap, lineJoin: l.line.join, miterLimit: l.line.miter), l.stroke, l.strokeOpacity, p, .winding) }
        else if let i = ink(l.stroke, l.strokeOpacity, { if case .shade = l.stroke { p.copy(strokingWithWidth: l.line.width, lineCap: l.line.cap, lineJoin: l.line.join, miterLimit: l.line.miter) } else { p } }()) { list.stroke(.path(p), i, l.line) }
    }
    private func fill(_ p: CGPath, _ f: Fill, _ opacity: CGFloat, _ of: CGPath, _ rule: CGPathFillRule) {
        guard case .shade(let id) = f, let t = ids[id], t.name == "pattern" else { if let i = ink(f, opacity, of) { list.fill(.path(p), i, rule: rule) }; return }
        guard depth < 16 else { return }
        // One tile after the other, wherever the shape may reach. Their rows begin where the drawing does, and not where the shape does.
        let b = of.boundingBoxOfPath, box = CGAffineTransform(a: b.width, b: 0, c: 0, d: b.height, tx: b.minX, ty: b.minY)
        var r = Self.room(t, .zero)
        if t.has["patternUnits"] != "userSpaceOnUse" { r = CGRect(x: r.minX * b.width, y: r.minY * b.height, width: r.width * b.width, height: r.height * b.height) }
        guard r.width > 0, r.height > 0 else { return }
        let way = t.has["patternTransform"].map(Self.transform) ?? .identity, all = p.boundingBoxOfPath.applying(way.inverted()), x0 = Int(((all.minX - r.minX) / r.width).rounded(.down)), y0 = Int(((all.minY - r.minY) / r.height).rounded(.down)), x1 = Int(((all.maxX - r.minX) / r.width).rounded(.up)), y1 = Int(((all.maxY - r.minY) / r.height).rounded(.up))
        guard (x1 - x0) * (y1 - y0) < 100_000 else { unready("a pattern of an SVG picture with that many tiles") }
        let tile = DisplayList(), outer = list, was = room
        list = tile
        list.clip(.rect(CGRect(origin: .zero, size: r.size)))
        if let v = t.has["viewBox"].map(Self.numbers), v.count == 4, v[2] > 0, v[3] > 0 { let v = CGRect(x: v[0], y: v[1], width: v[2], height: v[3]); list.transform(Self.fit(v, CGRect(origin: .zero, size: r.size), t.has["preserveAspectRatio"])); room = v.size }
        else if t.has["patternContentUnits"] == "objectBoundingBox" { list.transform(CGAffineTransform(scaleX: box.a, y: box.d)) }
        var l = Look()
        take(t, &l)
        for k in t.kids { draw(k, l) }
        (list, room) = (outer, was)
        list.save()
        list.clip(.path(p), rule)
        if opacity < 1 { list.layer(opacity: opacity) }
        list.transform(way)
        for y in y0..<max(y0, y1) { for x in x0..<max(x0, x1) { list.save(); list.transform(CGAffineTransform(translationX: r.minX + CGFloat(x) * r.width, y: r.minY + CGFloat(y) * r.height)); list.append(tile); list.restore() } }
        if opacity < 1 { list.restore() }
        list.restore()
    }
    /// The room that something says it has.
    private static func room(_ t: VectorTag, _ usual: CGSize) -> CGRect { CGRect(x: t.has["x"].map(length) ?? 0, y: t.has["y"].map(length) ?? 0, width: t.has["width"].map(length) ?? usual.width, height: t.has["height"].map(length) ?? usual.height) }
    private func nested(_ t: VectorTag, _ r: CGRect, _ l: Look, isSymbol: Bool = false) {
        let was = room
        list.save()
        if !isSymbol { list.clip(.rect(r)) }
        if let b = t.has["viewBox"].map(Self.numbers), b.count == 4, b[2] > 0, b[3] > 0 { let b = CGRect(x: b[0], y: b[1], width: b[2], height: b[3]); list.transform(Self.fit(b, r, isSymbol ? "none" : t.has["preserveAspectRatio"])); room = b.size } else { list.transform(CGAffineTransform(translationX: r.minX, y: r.minY)); room = r.size }
        for k in t.kids { draw(k, l) }
        list.restore()
        room = was
    }
    /// All the shapes under a tag as one
    private func gather(_ t: VectorTag, _ m: CGAffineTransform, _ p: CGMutablePath) {
        for k in t.kids {
            let s = said(k), m = (s["transform"].map(Self.transform) ?? .identity).concatenating(m)
            if let o = outline(k) { p.addPath(o, transform: m) } else if k.name == "use", let o = (k.has["href"] ?? k.has["xlink:href"]).flatMap({ ids[String($0.dropFirst())] }).flatMap(outline) { p.addPath(o, transform: CGAffineTransform(translationX: k.has["x"].map(Self.length) ?? 0, y: k.has["y"].map(Self.length) ?? 0).concatenating(m)) } else { gather(k, m, p) }
        }
    }
    private func box(_ t: VectorTag) -> CGPath { let p = CGMutablePath(); gather(t, .identity, p); return p }
    private func outline(_ t: VectorTag) -> CGPath? {
        func x(_ n: String) -> CGFloat { t.has[n].map(Self.length) ?? 0 }
        func y(_ n: String) -> CGFloat { x(n) }
        let p = CGMutablePath()
        switch t.name {
        case "path": Self.path(t.has["d"] ?? "", p)
        case "rect":
            let r = CGRect(x: x("x"), y: y("y"), width: x("width"), height: y("height")), a = t.has["rx"] == nil ? y("ry") : x("rx"), b = t.has["ry"] == nil ? x("rx") : y("ry")
            if r.size.width > 0, r.size.height > 0 { if a > 0, b > 0 { p.addRoundedRect(in: r, cornerWidth: min(a, r.width / 2), cornerHeight: min(b, r.height / 2)) } else { p.addRect(r) } }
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
    /// In a mask only how light a colour is counts, as a picture in greys has it.
    private func shade(_ c: CGColor) -> CGColor { isMask ? c.converted(to: CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!, intent: .defaultIntent, options: nil) ?? c : c }
    private func ink(_ f: Fill, _ opacity: CGFloat, _ p: CGPath) -> Ink? {
        switch f {
        case .none: return nil
        case .color(let c): return .color(shade(opacity == 1 ? c : c.copy(alpha: c.alpha * opacity)!))
        case .shade(let id):
            guard let t = ids[id] else { return nil }
            // What one doesn't say, the one it names does.
            var chain = [t]
            while chain.count < 8, let h = chain.last!.has["href"] ?? chain.last!.has["xlink:href"], let o = ids[String(h.dropFirst())] { chain.append(o) }
            func says(_ n: String) -> String? { chain.lazy.compactMap { $0.has[n] }.first }
            let own = says("gradientUnits") != "userSpaceOnUse", b = p.boundingBoxOfPath
            func at(_ n: String, _ usual: CGFloat, _ whole: CGFloat) -> CGFloat { guard let v = says(n) else { return own ? usual : usual * whole }; return (Self.numbers(v).first ?? 0) / (v.hasSuffix("%") ? 100 : 1) }
            var stops: [Ink.Stop] = []
            for k in chain.first(where: { $0.kids.contains { $0.name == "stop" } })?.kids ?? [] where k.name == "stop" {
                let s = said(k), c = Self.color(s["stop-color"] ?? "black", CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)) ?? CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), o = s["stop-opacity"].flatMap { Self.numbers($0).first } ?? 1
                stops.append((c.copy(alpha: c.alpha * o * opacity)!, max(0, min(1, s["offset"].map { v in (Self.numbers(v).first ?? 0) / (v.hasSuffix("%") ? 100 : 1) } ?? 0))))
            }
            // They stand in the order of their places.
            stops = stops.enumerated().sorted { ($0.element.at, $0.offset) < ($1.element.at, $1.offset) }.map(\.element)
            guard let first = stops.first else { return nil }
            if stops.count == 1 { return .color(shade(first.color)) }
            // Like a gradient that names no space (measured)
            stops = CGGradient(colorsSpace: nil, colors: stops.map(\.0) as CFArray, locations: stops.map(\.1))!.stops.map { (shade($0.color), $0.at) }
            guard !own || b.width > 0 && b.height > 0 else { return .color(stops.last!.color) }
            let m = (says("gradientTransform").map(Self.transform) ?? .identity).concatenating(own ? CGAffineTransform(a: b.width, b: 0, c: 0, d: b.height, tx: b.minX, ty: b.minY) : .identity)
            if t.name == "linearGradient" {
                let a = CGPoint(x: at("x1", 0, room.width), y: at("y1", 0, room.height)), b = CGPoint(x: at("x2", 1, room.width), y: at("y2", 0, room.height))
                // One that ends where it begins goes as if nothing was said.
                return .linear(stops, a, a == b ? CGPoint(x: a.x + (own ? 1 : room.width), y: a.y) : b, m)
            }
            let c = CGPoint(x: at("cx", 0.5, room.width), y: at("cy", 0.5, room.height)), r = at("r", 0.5, room.width)
            if r <= 0 { return .color(stops.last!.color) }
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
        let whole = CGMutablePath()
        if read(d, whole) { p.addPath(whole) }
    }
    /// A path that isn't said to its end isn't drawn at all.
    private static func read(_ d: String, _ p: CGMutablePath) -> Bool {
        var r = Numbers(d), now = CGPoint.zero, start = CGPoint.zero, bend: CGPoint?, square: CGPoint?, letter: UInt8 = 0, drawn = false
        while true {
            r.skip()
            guard r.at < r.s.count else { return true }
            let c = r.s[r.at], isLetter = (c | 32) >= 97 && (c | 32) <= 122
            if isLetter { letter = c; r.at += 1 } else if letter == 0 || letter | 32 == 122 { return false }
            let near = letter & 32 != 0, from = near ? now : .zero
            func point() -> CGPoint? { guard let x = r.next(), let y = r.next() else { return nil }; return CGPoint(x: from.x + x, y: from.y + y) }
            // After `Z` without `M` it goes on from where it began.
            if !drawn, letter | 32 != 109 { guard !p.isEmpty else { return false }; p.move(to: now); drawn = true }
            // Each kind of curve goes on smoothly only from its own kind.
            let was = bend, wasSquare = square
            (bend, square) = (nil, nil)
            switch letter | 32 {
            case 109: guard let q = point() else { return false }; p.move(to: q); (now, start, drawn) = (q, q, true); letter = near ? 108 : 76
            case 108: guard let q = point() else { return false }; p.addLine(to: q); now = q
            case 104: guard let x = r.next() else { return false }; now.x = from.x + x; p.addLine(to: now)
            case 118: guard let y = r.next() else { return false }; now.y = from.y + y; p.addLine(to: now)
            case 99: guard let a = point(), let b = point(), let q = point() else { return false }; p.addCurve(to: q, control1: a, control2: b); (now, bend) = (q, b)
            case 115: guard let b = point(), let q = point() else { return false }; let a = was.map { CGPoint(x: 2 * now.x - $0.x, y: 2 * now.y - $0.y) } ?? now; p.addCurve(to: q, control1: a, control2: b); (now, bend) = (q, b)
            case 113: guard let a = point(), let q = point() else { return false }; p.addQuadCurve(to: q, control: a); (now, square) = (q, a)
            case 116: guard let q = point() else { return false }; let a = wasSquare.map { CGPoint(x: 2 * now.x - $0.x, y: 2 * now.y - $0.y) } ?? now; p.addQuadCurve(to: q, control: a); (now, square) = (q, a)
            case 97:
                guard let a = r.next(), let b = r.next(), let turn = r.next(), let large = r.flag(), let sweep = r.flag(), let q = point() else { return false }
                arc(p, now, q, abs(a), abs(b), turn * .pi / 180, large == 1, sweep == 1)
                now = q
            case 122: p.closeSubpath(); (now, drawn) = (start, false)
            // What no letter of a path begins is its end.
            default: return true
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

/// The first page of a file, as it is cropped; a catalogue doesn't turn it (measured).
private nonisolated enum PDFVector {
    static func read(_ b: [UInt8]) -> Vector? {
        guard let f = PDFFile(Data(b)), !f.isLocked, let p = CGPDFDocument(f).page(at: 1) else { return nil }
        let box = p.getBoxRect(.cropBox), c = CGContext(marksIn: box.size), list = DisplayList()
        c.fine = 3
        c.translateBy(x: -box.minX, y: box.maxY)
        c.scaleBy(x: 1, y: -1)
        PDFDrawer(f, c).draw(page: p.page)
        c.write(into: list)
        return Vector(box.size, list)
    }
}
