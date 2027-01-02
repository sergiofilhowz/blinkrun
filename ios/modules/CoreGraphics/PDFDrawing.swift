import Foundation

// What a page of PDF says, drawn into a context. The same walk tells where the letters are, for who searches or selects them.

/// A letter on a page: what it says, and the corners of the room it has, in the space that the walk began with.
@_spi(Modules) public struct PDFLetter {
    public var text: String, font: PDFFont, size: CGFloat
    /// From the letter's own space, where its foot is at 0 and it is so wide, to the page.
    public var way: CGAffineTransform, wide: CGFloat
    /// In which colour it is, and which glyph shows it.
    public var ink: CGColor?, glyph: CGGlyph?
    public var box: CGRect { CGRect(x: 0, y: font.descent / 1000 * size, width: wide, height: (font.ascent - font.descent) / 1000 * size).applying(way) }
    /// Where the ink of each is; what is blank has none.
    public static func inks(_ all: [PDFLetter]) -> [CGRect?] {
        var out = [CGRect?](repeating: nil, count: all.count), kinds: [String: [Int]] = [:]
        for (i, l) in all.enumerated() where !l.text.allSatisfy(\.isWhitespace) { kinds["\(ObjectIdentifier(l.font).hashValue) \(l.size)", default: []].append(i) }
        for k in kinds.values {
            let f = all[k[0]].font, size = abs(all[k[0]].size), face = f.face.sized(size)
            guard f.drawings == nil, size > 0 else { continue }
            let shapes = f.isStand ? DisplayList.outlines(face, size: size, k.map { CGGlyph(truncatingIfNeeded: all[$0].text.utf16.first ?? 32) }, wide: k.map { abs(all[$0].wide) }) : DisplayList.outlines(face, size: size, k.map { all[$0].glyph ?? 0 })
            for (i, p) in zip(k, shapes) where !p.isEmpty { out[i] = p.boundingBoxOfPath.applying(all[i].way) }
        }
        return out
    }
}

@_spi(Modules) public final class PDFDrawer {
    /// What a page keeps of its own beside what the context does.
    private struct State {
        var fill = PDFSpace.gray, stroke = PDFSpace.gray, fillAlpha: CGFloat = 1, strokeAlpha: CGFloat = 1, blend = CGBlendMode.normal
        var ink = CGColor.black, line = CGColor.black, veil: Veil?
        var font: PDFFont?, size: CGFloat = 0, spacing: CGFloat = 0, words: CGFloat = 0, wide: CGFloat = 1, lead: CGFloat = 0, rise: CGFloat = 0, mode = 0
        var way = CGAffineTransform.identity
    }
    private let file: PDFFile, ctx: CGContext?
    private var s = State(), kept: [State] = [], path = CGMutablePath(), cut: CGPathFillRule?
    private var text = CGAffineTransform.identity, line = CGAffineTransform.identity, textCut: CGMutablePath?
    /// The stream's own beginning, which patterns are counted from.
    private var start = CGAffineTransform.identity, deep = 0, colorless = false
    /// How many states were kept when this stream began: it can't take those back.
    private var level = 0
    /// Layers that aren't to be seen: how many parts of them are open.
    private var hidden = 0, parts: [Bool] = []
    private lazy var off: Set<Int> = Self.off(file)
    private var fonts: [ObjectIdentifier: PDFFont] = [:], named: [String: PDFFont] = [:]
    /// Called for each run of letters, if somebody wants to know.
    public var onText: (([PDFLetter]) -> Void)?
    private var said: [PDFLetter] = []
    /// How many masks the context had before the page.
    private let under: Int

    public init(_ f: PDFFile, _ c: CGContext?) { (file, ctx, under) = (f, c, c?.pen.masks.count ?? 0) }

    /// A page, whose space is that of the context as it is now.
    public func draw(page: PDFDict) {
        guard let b = Self.content(page) else { return }
        let has = page.dict("Resources"), alone = Self.mixes(has)
        fresh()
        // What a page mixes, it mixes with itself: what it lies on only shines through.
        if alone { ctx?.beginTransparencyLayer(auxiliaryInfo: nil) }
        run(b, has)
        if alone { ctx?.endTransparencyLayer() }
        ctx?.restoreGState()
    }
    /// Begins as every page does, whatever the context was made to do before.
    private func fresh() {
        guard let ctx else { return }
        ctx.saveGState()
        setInk()
        ctx.setLineWidth(1); ctx.setLineCap(.butt); ctx.setLineJoin(.miter); ctx.setMiterLimit(10); ctx.setLineDash(phase: 0, lengths: [])
    }
    /// What a page says, in one piece.
    public static func content(_ page: PDFDict) -> [UInt8]? {
        switch page["Contents"] {
        case .stream(let s)?: s.bytes
        case .list(let l)?: l.items.reduce(into: [UInt8]()) { if case .stream(let s)? = page.file?.real($1) ?? PDFFile.bare($1), let b = s.bytes { $0 += b; $0.append(10) } }
        default: nil
        }
    }
    /// Another drawing in the same place, as the look of an annotation is.
    public func draw(form: PDFStream) { s.way = .identity; fresh(); self.form(form); ctx?.restoreGState() }

    /// Every operator of a page with what stands before it. That of a picture among them is `EI`, and the picture what it has.
    static func words(_ b: [UInt8], _ has: PDFDict?, _ file: PDFFile?, _ does: (String, [PDFThing]) -> Bool) {
        var r = PDFReader(PDFBytes(Data(b)), file: file), held: [PDFThing] = []
        while true {
            switch r.next() {
            case .end: return
            case .thing(let t): if held.count < 512 { held.append(t) }
            case .word(let w):
                if w == "BI" { if let x = inline(&r, has, file), !does("EI", [.stream(x)]) { return } } else if !does(w, held) { return }
                held.removeAll(keepingCapacity: true)
            }
        }
    }
    private func run(_ b: [UInt8], _ has: PDFDict?) {
        guard deep < 24 else { return }
        deep += 1
        let (from, was, old) = (start, path, level)
        level = kept.count
        start = ctx?.pen.transform ?? s.way
        path = CGMutablePath()
        Self.words(b, has, file) { w, held in
            if w == "EI", case .stream(let x)? = held.last { image(x, has) } else { does(w, held, has) }
            return true
        }
        while kept.count > level { restore() }
        (start, path, level) = (from, was, old)
        deep -= 1
    }

    // MARK: State

    private func save() { kept.append(s); ctx?.saveGState() }
    private func restore() { if let k = kept.popLast() { s = k; ctx?.restoreGState() } }
    private func concat(_ t: CGAffineTransform) { s.way = t.concatenating(s.way); ctx?.concatenate(t) }
    private func setInk() { guard let ctx, !colorless else { return }; ctx.setFillColor(s.ink); ctx.setStrokeColor(s.line) }
    private func setVeil() { ctx?.keepMasks(under, and: s.veil) }

    private func does(_ w: String, _ held: [PDFThing], _ has: PDFDict?) {
        let n = held.compactMap(\.number)
        func p(_ i: Int) -> CGPoint { CGPoint(x: n[i], y: n[i + 1]) }
        switch w {
        case "q": save()
        case "Q": if kept.count > level { restore() }
        case "cm": if n.count >= 6 { concat(CGAffineTransform(a: n[0], b: n[1], c: n[2], d: n[3], tx: n[4], ty: n[5])) }
        case "w": if let v = n.first { ctx?.setLineWidth(abs(v)) }
        case "J": if let v = n.first { ctx?.setLineCap(CGLineCap(rawValue: Int32(v)) ?? .butt) }
        case "j": if let v = n.first { ctx?.setLineJoin(CGLineJoin(rawValue: Int32(v)) ?? .miter) }
        case "M": if let v = n.first { ctx?.setMiterLimit(v) }
        case "d": if let l = held.first?.list { dash(l.items.compactMap(\.number), held.last?.number ?? 0) }
        case "gs": if let d = held.first?.name.flatMap({ has?.dict("ExtGState")?.dict($0) }) { look(d, has) }

        case "m": if n.count >= 2 { path.move(to: p(0)) }
        case "l": if n.count >= 2 { if path.isEmpty { path.move(to: p(0)) } else { path.addLine(to: p(0)) } }
        case "c": if n.count >= 6 { if path.isEmpty { path.move(to: p(0)) }; path.addCurve(to: p(4), control1: p(0), control2: p(2)) }
        case "v": if n.count >= 4 { if path.isEmpty { path.move(to: p(0)) }; path.addCurve(to: p(2), control1: path.currentPoint, control2: p(0)) }
        case "y": if n.count >= 4 { if path.isEmpty { path.move(to: p(0)) }; path.addCurve(to: p(2), control1: p(0), control2: p(2)) }
        case "h": path.closeSubpath()
        case "re": if n.count >= 4 { let (x, y, w, h) = (n[0], n[1], n[2], n[3]); path.move(to: CGPoint(x: x, y: y)); path.addLine(to: CGPoint(x: x + w, y: y)); path.addLine(to: CGPoint(x: x + w, y: y + h)); path.addLine(to: CGPoint(x: x, y: y + h)); path.closeSubpath() }
        case "S": paint(nil, true)
        case "s": path.closeSubpath(); paint(nil, true)
        case "f", "F": paint(.winding, false)
        case "f*": paint(.evenOdd, false)
        case "B": paint(.winding, true)
        case "B*": paint(.evenOdd, true)
        case "b": path.closeSubpath(); paint(.winding, true)
        case "b*": path.closeSubpath(); paint(.evenOdd, true)
        case "n": paint(nil, false)
        case "W": cut = .winding
        case "W*": cut = .evenOdd

        case "g", "rg", "k": s.fill = w == "g" ? space("DeviceGray", has) : w == "rg" ? space("DeviceRGB", has) : space("DeviceCMYK", has); s.ink = s.fill.color(n); setInk()
        case "G", "RG", "K": s.stroke = w == "G" ? space("DeviceGray", has) : w == "RG" ? space("DeviceRGB", has) : space("DeviceCMYK", has); s.line = s.stroke.color(n); setInk()
        case "cs": if let t = held.first?.name { s.fill = space(t, has); s.ink = s.fill.color(s.fill.first); setInk() }
        case "CS": if let t = held.first?.name { s.stroke = space(t, has); s.line = s.stroke.color(s.stroke.first); setInk() }
        case "sc", "scn": if let c = color(s.fill, n, held.last?.name, has) { s.ink = c; setInk() }
        case "SC", "SCN": if let c = color(s.stroke, n, held.last?.name, has) { s.line = c; setInk() }
        case "sh":
            guard hidden == 0, let ctx, let t = held.first?.name.flatMap({ has?.dict("Shading")?[$0] }), let g = shading(t, has) else { break }
            save(); ctx.setAlpha(s.fillAlpha)
            ctx.drawShading(g)
            restore()

        case "BT": (text, line) = (.identity, .identity); textCut = nil
        case "ET": if let t = textCut, let ctx { ctx.addPath(t); ctx.clipInDevice() }; textCut = nil
        case "Tc": s.spacing = n.first ?? 0
        case "Tw": s.words = n.first ?? 0
        case "Tz": s.wide = (n.first ?? 100) / 100
        case "TL": s.lead = n.first ?? 0
        case "Ts": s.rise = n.first ?? 0
        case "Tr": s.mode = Int(n.first ?? 0)
        case "Tf": if let f = held.first?.name { s.font = font(f, has); s.size = n.last ?? 0 }
        case "Td": if n.count >= 2 { down(n[0], n[1]) }
        case "TD": if n.count >= 2 { s.lead = -n[1]; down(n[0], n[1]) }
        case "Tm": if n.count >= 6 { line = CGAffineTransform(a: n[0], b: n[1], c: n[2], d: n[3], tx: n[4], ty: n[5]); text = line }
        case "T*": down(0, -s.lead)
        case "Tj": if let t = held.last { show([t], has) }
        case "TJ": if let l = held.last?.list { show(l.items, has) }
        case "'": down(0, -s.lead); if let t = held.last { show([t], has) }
        case "\"": if n.count >= 2 { (s.words, s.spacing) = (n[0], n[1]) }; down(0, -s.lead); if let t = held.last { show([t], has) }
        case "d1": colorless = true

        case "Do":
            guard let name = held.first?.name, case .stream(let x)? = has?.dict("XObject")?[name], isSeen(x.dict.all["OC"]) else { break }
            if x.dict.name("Subtype") == "Image" { image(x, has) } else if x.dict.name("Subtype") == "Form" || x.dict.all["BBox"] != nil { form(x, has) }
        case "BMC", "BDC":
            var shown = true
            if held.first?.name == "OC", let n = held.last?.name { shown = isSeen(has?.dict("Properties")?.all[n]) }
            parts.append(shown); if !shown { hidden += 1 }
        case "EMC": if let shown = parts.popLast(), !shown { hidden -= 1 }
        default: break
        }
    }
    private func dash(_ l: [CGFloat], _ phase: CGFloat) { ctx?.setLineDash(phase: phase, lengths: l.allSatisfy { $0 <= 0 } ? [] : l.map { max(0, $0) }) }
    private func look(_ d: PDFDict, _ has: PDFDict?) {
        for k in d.all.keys {
            switch k {
            case "LW": if let v = d.number(k) { ctx?.setLineWidth(v) }
            case "LC": if let v = d.whole(k) { ctx?.setLineCap(CGLineCap(rawValue: Int32(v)) ?? .butt) }
            case "LJ": if let v = d.whole(k) { ctx?.setLineJoin(CGLineJoin(rawValue: Int32(v)) ?? .miter) }
            case "ML": if let v = d.number(k) { ctx?.setMiterLimit(v) }
            case "D": if let l = d.list(k), l.count == 2 { dash(l[0].list?.items.compactMap(\.number) ?? [], l[1].number ?? 0) }
            case "Font": if let l = d.list(k), l.count == 2, let f = l[0].dict { s.font = font(f); s.size = l[1].number ?? 0 }
            case "ca": s.fillAlpha = max(0, min(1, d.number(k) ?? 1))
            case "CA": s.strokeAlpha = max(0, min(1, d.number(k) ?? 1))
            case "BM":
                let all = d[k]?.list?.items.compactMap(\.name) ?? [d.name(k) ?? ""]
                s.blend = all.lazy.compactMap { Self.blends[$0] }.first ?? .normal
                ctx?.setBlendMode(s.blend)
            case "SMask": s.veil = d.dict(k).flatMap { veil($0) }; setVeil()
            default: break
            }
        }
    }
    private static let blends: [String: CGBlendMode] = ["Normal": .normal, "Compatible": .normal, "Multiply": .multiply, "Screen": .screen, "Overlay": .overlay, "Darken": .darken, "Lighten": .lighten, "ColorDodge": .colorDodge, "ColorBurn": .colorBurn, "HardLight": .hardLight, "SoftLight": .softLight, "Difference": .difference, "Exclusion": .exclusion, "Hue": .hue, "Saturation": .saturation, "Color": .color, "Luminosity": .luminosity]

    // MARK: Colours

    private var spaces: [String: PDFSpace] = [:], spacesOf: PDFDict?
    private func space(_ n: String, _ has: PDFDict?) -> PDFSpace {
        if spacesOf !== has { (spaces, spacesOf) = ([:], has) }
        if let k = spaces[n] { return k }
        let k = PDFSpace.read(.name(n), has) ?? .gray
        spaces[n] = k
        return k
    }
    private func color(_ space: PDFSpace, _ n: [CGFloat], _ name: String?, _ has: PDFDict?) -> CGColor? {
        guard case .pattern(let base) = space else { return space.color(n) }
        guard let name, let t = has?.dict("Pattern")?[name], ctx != nil else { return nil }
        return pattern(t, base.map { $0.color(n) }, has)
    }
    private var patterns: [String: (CGColor, CGAffineTransform)] = [:]
    private func pattern(_ t: PDFThing, _ tint: CGColor?, _ has: PDFDict?) -> CGColor? {
        guard let d = t.dict, let ctx else { return nil }
        let way = (d.matrix("Matrix") ?? .identity).concatenating(start), key = "\(ObjectIdentifier(d)) \(tint?.description ?? "")"
        if let (c, w) = patterns[key], w == way { return c }
        let made: CGPattern
        var tint = tint
        if d.whole("PatternType") == 2 {
            guard let t = d["Shading"], let g = shading(t, has) else { return nil }
            made = CGPattern(.shading(g), way, whole: true)
        } else {
            guard case .stream(let x) = t, let b = x.bytes, let box = d.box("BBox"), box.width > 0, box.height > 0 else { return nil }
            let dx = abs(d.number("XStep") ?? box.width), dy = abs(d.number("YStep") ?? box.height), plain = d.whole("PaintType") == 2, file = file, own = d.dict("Resources") ?? has
            guard !(plain && tint == nil) else { return nil }
            // One without colours of its own begins as every drawing does, and so it is black whatever colour is said for it (measured).
            if plain { tint = .black }
            let (now, fonts) = (deep, fonts)
            made = CGPattern(.cells(box, dx == 0 ? box.width : dx, dy == 0 ? box.height : dy, colored: !plain) { c in
                let one = PDFDrawer(file, c)
                (one.deep, one.colorless, one.fonts) = (now + 1, plain, fonts)
                one.run(b, own)
            }, way, whole: true)
        }
        _ = ctx
        let c = CGColor(made, tint: tint)
        patterns[key] = (c, way)
        return c
    }
    private func shading(_ t: PDFThing, _ has: PDFDict?) -> CGShading? {
        guard let d = t.dict, let space = d["ColorSpace"].flatMap({ PDFSpace.read($0, has) }) else { return nil }
        let f = PDFFunction.read(d["Function"]), ends = d.list("Extend")?.map { if case .yes(let y) = $0 { y } else { false } } ?? [false, false], domain = d.numbers("Domain") ?? [0, 1]
        func color(_ v: [CGFloat]) -> CGColor { space.color(f.map { $0.of(v) } ?? v) }
        let made: CGShading
        switch d.whole("ShadingType") {
        case 1?:
            let r = domain.count == 4 ? domain : [0, 1, 0, 1]
            made = CGShading(.places(CGRect(x: r[0], y: r[2], width: r[1] - r[0], height: r[3] - r[2]), d.matrix("Matrix") ?? .identity), color: color)
        case 2?:
            guard let c = d.numbers("Coords"), c.count == 4, domain.count > 1, let f else { return nil }
            made = CGShading(.axial(CGPoint(x: c[0], y: c[1]), CGPoint(x: c[2], y: c[3])), before: ends.first ?? false, after: ends.last ?? false, domain: (domain[0], domain[1]), bends: f.bends(domain[0], domain[1]), straight: f.isStraight && space.isStraight, color: color)
        case 3?:
            guard let c = d.numbers("Coords"), c.count == 6, domain.count > 1, let f else { return nil }
            made = CGShading(.radial(CGPoint(x: c[0], y: c[1]), c[2], CGPoint(x: c[3], y: c[4]), c[5]), before: ends.first ?? false, after: ends.last ?? false, domain: (domain[0], domain[1]), bends: f.bends(domain[0], domain[1]), straight: f.isStraight && space.isStraight, color: color)
        case let kind? where (4...7).contains(kind):
            guard case .stream(let x) = t, let b = x.bytes, let net = net(kind, b, d, f == nil ? space.count : 1) else { return nil }
            made = CGShading(.net(net), color: color)
        default: return nil
        }
        made.background = d.numbers("Background").map { space.color($0) }
        made.box = d.box("BBox")
        return made
    }
    private func net(_ kind: Int, _ b: [UInt8], _ d: PDFDict, _ parts: Int) -> Net? {
        guard let bits = d.whole("BitsPerCoordinate"), bits > 0, bits <= 32, let each = d.whole("BitsPerComponent"), each > 0, each <= 16, let decode = d.numbers("Decode"), decode.count >= 4 + 2 * parts else { return nil }
        let flags = d.whole("BitsPerFlag") ?? 8, net = Net()
        var r = PDFBits(b)
        func number(_ n: Int, _ k: Int) -> CGFloat { let most = CGFloat(n == 32 ? 4_294_967_295 : 1 << n - 1); return decode[2 * k] + CGFloat(r.take(n)) / most * (decode[2 * k + 1] - decode[2 * k]) }
        func point() -> CGPoint { let x = number(bits, 0); return CGPoint(x: x, y: number(bits, 1)) }
        func says() -> [CGFloat] { (0..<parts).map { number(each, 2 + $0) } }
        switch kind {
        case 4:
            var (a, b, c): (Net.Corner?, Net.Corner?, Net.Corner?)
            while !r.isOver {
                let f = r.take(flags) & 3, n = Net.Corner(at: point(), says: says())
                r.align()
                if f == 0 || c == nil {
                    guard !r.isOver else { break }
                    _ = r.take(flags); let m = Net.Corner(at: point(), says: says()); r.align()
                    guard !r.isOver else { break }
                    _ = r.take(flags); let o = Net.Corner(at: point(), says: says()); r.align()
                    (a, b, c) = (n, m, o)
                } else if f == 1 { (a, b, c) = (b, c, n) } else { (b, c) = (c, n) }
                net.add(a!, b!, c!)
            }
        case 5:
            guard let row = d.whole("VerticesPerRow"), row > 1 else { return nil }
            var last: [Net.Corner] = []
            while !r.isOver {
                let now = (0..<row).map { _ in let c = Net.Corner(at: point(), says: says()); r.align(); return c }
                if !last.isEmpty { for i in 0..<(row - 1) { net.add(last[i], last[i + 1], now[i]); net.add(last[i + 1], now[i + 1], now[i]) } }
                last = now
                if r.at >= r.b.count { break }
            }
        default:
            // The points go around the edge, then those within; a patch beside another has its first four of that.
            var edge: [CGPoint] = [], c: [[CGFloat]] = []
            while !r.isOver {
                let f = r.take(flags) & 3, old = (edge, c)
                if f == 0 || edge.isEmpty { edge = (0..<12).map { _ in point() } }
                else { edge = (0..<4).map { old.0[(3 * f + $0) % 12] } + (0..<8).map { _ in point() } }
                let within = kind == 7 ? (0..<4).map { _ in point() } : []
                if f == 0 || c.isEmpty { c = (0..<4).map { _ in says() } } else { c = [old.1[f], old.1[(f + 1) % 4]] + (0..<2).map { _ in says() } }
                r.align()
                let e = edge
                var q = [[CGPoint]](repeating: [CGPoint](repeating: .zero, count: 4), count: 4)
                (q[0][0], q[0][1], q[0][2], q[0][3]) = (e[0], e[1], e[2], e[3])
                (q[1][3], q[2][3], q[3][3]) = (e[4], e[5], e[6])
                (q[3][2], q[3][1], q[3][0]) = (e[7], e[8], e[9])
                (q[2][0], q[1][0]) = (e[10], e[11])
                if kind == 7 { (q[1][1], q[1][2], q[2][2], q[2][1]) = (within[0], within[1], within[2], within[3]) }
                else {
                    func mid(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint, _ e: CGPoint, _ f: CGPoint, _ g: CGPoint, _ h: CGPoint) -> CGPoint { func one(_ k: (CGPoint) -> CGFloat) -> CGFloat { (-4 * k(a) + 6 * (k(b) + k(c)) - 2 * (k(d) + k(e)) + 3 * (k(f) + k(g)) - k(h)) / 9 }; return CGPoint(x: one { $0.x }, y: one { $0.y }) }
                    q[1][1] = mid(q[0][0], q[0][1], q[1][0], q[0][3], q[3][0], q[3][1], q[1][3], q[3][3])
                    q[1][2] = mid(q[0][3], q[0][2], q[1][3], q[0][0], q[3][3], q[3][2], q[1][0], q[3][0])
                    q[2][1] = mid(q[3][0], q[3][1], q[2][0], q[3][3], q[0][0], q[0][1], q[2][3], q[0][3])
                    q[2][2] = mid(q[3][3], q[3][2], q[2][3], q[3][0], q[0][3], q[0][2], q[2][0], q[0][0])
                }
                net.add(patch: q, c)
                if r.at >= r.b.count { break }
            }
        }
        return net.corners.isEmpty ? nil : net
    }

    // MARK: Shapes

    private func paint(_ fill: CGPathFillRule?, _ stroke: Bool) {
        defer { if let cut, let ctx { ctx.addPath(path); ctx.clip(using: cut) }; cut = nil; path = CGMutablePath() }
        guard let ctx, hidden == 0, !path.isEmpty else { return }
        if let fill { ctx.setAlpha(s.fillAlpha); ctx.add(.fill(path, fill)) }
        if stroke { ctx.setAlpha(s.strokeAlpha); ctx.add(.stroke(path)) }
    }

    // MARK: Text

    private func font(_ n: String, _ has: PDFDict?) -> PDFFont? { has?.dict("Font")?.dict(n).map(font) }
    private func font(_ d: PDFDict) -> PDFFont { let k = ObjectIdentifier(d); if let f = fonts[k] { return f }; let f = PDFFont(d); fonts[k] = f; return f }
    private func down(_ x: CGFloat, _ y: CGFloat) { line = CGAffineTransform(translationX: x, y: y).concatenating(line); text = line }
    private func show(_ all: [PDFThing], _ has: PDFDict?) {
        guard let f = s.font else { return }
        let size = s.size
        var glyphs: [(CGGlyph, CGPoint)] = [], letters: [ListLetter] = [], told: [CGGlyph: String] = [:]
        // Where the pen is, along the line that `text` stands for.
        var x: CGFloat = 0, y: CGFloat = 0
        for t in all {
            if let n = t.number { if f.isDown { y -= n / 1000 * size } else { x -= n / 1000 * size * s.wide }; continue }
            guard case .text(let b) = t else { continue }
            for one in f.signs(b) {
                let w = f.drawings == nil ? one.wide / 1000 * size : CGSize(width: one.wide, height: 0).applying(f.matrix).width * size
                let gap = s.spacing + (one.count == 1 && one.code == 32 ? s.words : 0)
                var at = CGPoint(x: x, y: y + s.rise)
                if let d = one.down { at.x -= d.1 / 1000 * size * s.wide; at.y -= d.2 / 1000 * size }
                if onText != nil, hidden == 0, let words = one.text { said.append(PDFLetter(text: words, font: f, size: size, way: CGAffineTransform(a: s.wide, b: 0, c: 0, d: 1, tx: at.x, ty: at.y).concatenating(text).concatenating(s.way), wide: w, ink: s.ink, glyph: one.glyph)) }
                if let g = f.drawing(one.code), f.drawings != nil { draw(g, f, CGAffineTransform(a: size * s.wide, b: 0, c: 0, d: size, tx: at.x, ty: at.y), has) }
                else if f.isStand { if let t = one.text, f.drawings == nil { letters.append(ListLetter(t, x: at.x / s.wide, y: -at.y, advance: w)) } }
                else if let g = one.glyph { if let t = one.text, ctx?.pages != nil { told[g] = t }; glyphs.append((g, CGPoint(x: at.x / s.wide, y: at.y))) }
                if let d = one.down { y += d.0 / 1000 * size + gap } else { x += (w + gap) * s.wide }
            }
        }
        if !said.isEmpty { onText?(said); said = [] }
        if let ctx, hidden == 0, size != 0, !(glyphs.isEmpty && letters.isEmpty) { put(f, glyphs, letters, told, ctx) }
        text = CGAffineTransform(translationX: x, y: y).concatenating(text)
    }
    private func put(_ f: PDFFont, _ glyphs: [(CGGlyph, CGPoint)], _ letters: [ListLetter], _ told: [CGGlyph: String], _ ctx: CGContext) {
        let mode = s.mode & 3, size = s.size, way = CGAffineTransform(scaleX: s.wide, y: 1).concatenating(text)
        // A size less than nothing turns the letters over.
        let turned = size < 0 ? CGAffineTransform(scaleX: -1, y: -1) : .identity, face = f.face.sized(abs(size))
        func shapes() -> CGPath {
            let p = CGMutablePath()
            if f.isStand { for (o, l) in zip(DisplayList.outlines(face, size: abs(size), letters.map { CGGlyph(truncatingIfNeeded: $0.text.utf16.first ?? 32) }, wide: letters.map { abs($0.advance) }), letters) { p.addPath(o, transform: turned.concatenating(CGAffineTransform(translationX: l.x, y: -l.y)).concatenating(way)) } }
            else { for (o, g) in zip(DisplayList.outlines(face, size: abs(size), glyphs.map(\.0)), glyphs) { p.addPath(o, transform: turned.concatenating(CGAffineTransform(translationX: g.1.x, y: g.1.y)).concatenating(way)) } }
            return p
        }
        if mode == 0 || mode == 2 {
            ctx.setAlpha(s.fillAlpha)
            if f.isStand {
                ctx.saveGState()
                ctx.concatenate(turned.concatenating(way))
                ctx.add(.letters(face, abs(size), size < 0 ? letters.map { ListLetter($0.text, x: -$0.x, y: -$0.y, advance: -$0.advance) } : letters, line: nil, up: true))
                ctx.restoreGState()
            } else {
                ctx.textMatrix = turned.concatenating(way)
                for (g, t) in told where face.says[g] == nil { face.says[g] = t }
                ctx.add(.glyphs(glyphs.map(\.0), glyphs.map { size < 0 ? CGPoint(x: -$0.1.x, y: -$0.1.y) : $0.1 }, font: face))
            }
        }
        if mode == 1 || mode == 2 { ctx.setAlpha(s.strokeAlpha); ctx.add(.stroke(shapes())) }
        if s.mode >= 4 { if textCut == nil { textCut = CGMutablePath() }; textCut!.addPath(shapes(), transform: ctx.pen.transform) }
    }
    /// A glyph that is a drawing.
    private func draw(_ g: PDFStream, _ f: PDFFont, _ at: CGAffineTransform, _ has: PDFDict?) {
        guard hidden == 0, let b = g.bytes, deep < 12 else { return }
        save()
        let (t, l, c, told) = (text, line, colorless, onText)
        onText = nil
        concat(f.matrix.concatenating(at).concatenating(text))
        // Lines in it have the colour of the letters.
        s.line = s.ink; s.stroke = s.fill; s.strokeAlpha = s.fillAlpha; s.mode = 0
        setInk()
        run(b, f.has ?? has)
        (text, line, colorless, onText) = (t, l, c, told)
        restore()
    }

    // MARK: Drawings in drawings

    private func form(_ x: PDFStream, _ has: PDFDict? = nil) {
        guard let b = x.bytes, hidden == 0, deep < 24 else { return }
        let d = x.dict, own = d.dict("Resources") ?? has, group = d.dict("Group").flatMap { $0.name("S") == "Transparency" ? $0 : nil }
        save()
        concat(d.matrix("Matrix") ?? .identity)
        if let box = d.box("BBox"), let ctx { ctx.clip(to: box) }
        let (t, l, cutting) = (text, line, textCut), alone = group != nil && ctx != nil && (s.fillAlpha < 1 || s.blend != .normal || s.veil != nil || Self.mixes(own))
        if alone {
            ctx!.setAlpha(s.fillAlpha)
            ctx!.beginTransparencyLayer(auxiliaryInfo: nil)
            (s.fillAlpha, s.strokeAlpha, s.blend, s.veil) = (1, 1, .normal, nil)
        }
        run(b, own)
        if alone { ctx!.endTransparencyLayer() }
        (text, line, textCut) = (t, l, cutting)
        restore()
    }
    /// Whether something in it is mixed with what is below.
    private static func mixes(_ has: PDFDict?) -> Bool { has?.dict("ExtGState")?.all.keys.contains { k in has?.dict("ExtGState")?.dict(k)?["BM"].map { $0.name != "Normal" && $0.name != "Compatible" } ?? false } ?? false }
    /// What a drawing lets through by its opacity or its light.
    private func veil(_ d: PDFDict) -> Veil? {
        guard let ctx, case .stream(let g)? = d["G"] else { return nil }
        let light = d.name("S") != "Alpha", c = CGContext(like: ctx), one = PDFDrawer(file, c)
        (one.deep, one.fonts) = (deep + 1, fonts)
        one.s.way = s.way
        let list = DisplayList()
        if light {
            let space = g.dict.dict("Group")?["CS"].flatMap { PDFSpace.read($0, g.dict.dict("Resources")) } ?? .gray
            list.fill(.rect(CGRect(x: -2, y: -2, width: ctx.width + 4, height: ctx.height + 4)), .color(space.color(d.numbers("BC") ?? space.first)))
        }
        one.form(g)
        c.write(into: list)
        var filters: [ListFilter] = light ? [.luminance] : []
        if let t = d["TR"], t.name != "Identity", let f = PDFFunction.read(t) {
            let (a, m, z) = (f.of([0]).first ?? 0, f.of([0.5]).first ?? 0.5, f.of([1]).first ?? 1)
            if abs((a + z) / 2 - m) > 0.02 {
                // Not straight: every px is looked up.
                let whole = CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height), px = list.image(width: ctx.width, height: ctx.height, scale: 1).pixels, table = (0..<256).map { UInt8(max(0, min(255, ((f.of([CGFloat($0) / 255]).first ?? 0) * 255).rounded()))) }
                let all = stride(from: 0, to: px.count, by: 4).map { table[light ? (Int(px[$0]) * 54 + Int(px[$0 + 1]) * 183 + Int(px[$0 + 2]) * 19 + 128) >> 8 : Int(px[$0 + 3])] }, through = DisplayList()
                through.image(CGImage(width: ctx.width, height: ctx.height, space: .rgb) { Data(all.flatMap { [0, 0, 0, $0] }) }, to: whole, by: .nearest)
                return Veil(.drawing(through, []))
            }
            filters.append(.colors([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, z - a, a]))
        }
        return Veil(.drawing(list, filters))
    }
    /// Whether a part that may be shown or not is.
    private func isSeen(_ t: PDFThing?) -> Bool {
        guard let t else { return true }
        if case .ref(let n, _) = t, off.contains(n) { return false }
        guard let d = file.real(t)?.dict, d.name("Type") == "OCMD" else { return true }
        let all: [PDFThing] = { if case .list(let l)? = d.all["OCGs"].flatMap({ file.real($0) }) { return l.items }; return d.all["OCGs"].map { [$0] } ?? [] }(), seen = all.map { if case .ref(let n, _) = $0 { !off.contains(n) } else { true } }
        guard !seen.isEmpty else { return true }
        switch d.name("P") { case "AllOn": return seen.allSatisfy { $0 }; case "AnyOff": return seen.contains(false); case "AllOff": return !seen.contains(true); default: return seen.contains(true) }
    }
    private static func off(_ f: PDFFile) -> Set<Int> {
        guard let all = f.root?.dict("OCProperties"), let d = all.dict("D") else { return [] }
        func refs(_ d: PDFDict, _ k: String) -> [Int] { if case .list(let l)? = d[k] { l.items.compactMap { if case .ref(let n, _) = $0 { n } else { nil } } } else { [] } }
        return d.name("BaseState") == "OFF" ? Set(refs(all, "OCGs")).subtracting(refs(d, "ON")) : Set(refs(d, "OFF"))
    }

    // MARK: Pictures

    private static func inline(_ r: inout PDFReader, _ has: PDFDict?, _ file: PDFFile?) -> PDFStream? {
        let d = PDFDict([:], file), long = ["W": "Width", "H": "Height", "BPC": "BitsPerComponent", "CS": "ColorSpace", "D": "Decode", "IM": "ImageMask", "F": "Filter", "DP": "DecodeParms", "I": "Interpolate", "L": "Length"]
        // Who says both the short and the long name means the short one.
        var short: Set<String> = []
        while case .thing(let k) = r.next(), let n = k.name {
            guard let v = r.thing() else { return nil }
            if let l = long[n] { d.all[l] = v; short.insert(l) } else if !short.contains(n) { d.all[n] = v }
        }
        // `ID`, a blank, and the bytes up to an `EI` by itself.
        r.at += r.at + 1 < r.end && r.bytes.at[r.at] == 13 && r.bytes.at[r.at + 1] == 10 ? 2 : 1
        let from = r.at, n = r.end
        var at = from
        if d.all["Filter"] == nil, let w = d.whole("Width"), let h = d.whole("Height") {
            let space = d["ColorSpace"].flatMap { PDFSpace.read($0, has) }
            at = min(n, from + (w * (d.bool("ImageMask") == true ? 1 : (d.whole("BitsPerComponent") ?? 8) * (space?.count ?? 1)) + 7) / 8 * h)
        }
        func blank(_ i: Int) -> Bool { i >= n || [0, 9, 10, 12, 13, 32].contains(r.bytes.at[i]) }
        while at + 1 < n {
            if r.bytes.at[at] == 69, r.bytes.at[at + 1] == 73, blank(at + 2), at == from || blank(at - 1) || d.all["Filter"] != nil {
                // Bytes of a picture may look like it: what follows has to be text.
                if (at + 2..<min(n, at + 12)).allSatisfy({ let c = r.bytes.at[$0]; return c < 127 && (c >= 32 || blank($0)) }) { break }
            }
            at += 1
        }
        let b = Array(UnsafeBufferPointer(start: r.bytes.at + from, count: max(0, min(at, n) - from)))
        r.at = min(n, at + 2)
        return PDFStream(d, bytes: b)
    }
    /// With what each was read from, which keeps its place from being given to another.
    private var pictures: [String: (image: CGImage, from: PDFStream)] = [:]
    private func image(_ x: PDFStream, _ has: PDFDict?) {
        guard let ctx, hidden == 0 else { return }
        // A picture is a unit wide and high.
        let t = ctx.pen.transform, room = CGSize(width: hypot(t.a, t.b), height: hypot(t.c, t.d)), key = "\(ObjectIdentifier(x)) \(Int(room.width)) \(Int(room.height))"
        guard let i = pictures[key]?.image ?? PDFPicture.make(x, has, room: room) else { return }
        pictures[key] = (i, x)
        ctx.setAlpha(s.fillAlpha)
        ctx.add(.image(i, CGRect(x: 0, y: 0, width: 1, height: 1)))
    }
}
extension PDFSpace {
    /// Whether what lies between two of its colours lies between them in sRGB too.
    var isStraight: Bool { switch self { case .gray, .rgb: true; default: false } }
}
extension CGContext {
    /// An empty one in the same place, for what this one is drawn through.
    convenience init(like c: CGContext) { self.init(marksIn: CGSize(width: c.width, height: c.height)); base = c.base; concatenate(c.pen.transform) }
    func keepMasks(_ n: Int, and one: Veil?) { limitMasks(n); if let one { clip(by: one) } }
}
