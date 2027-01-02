import Foundation

// Files of PDF that are made here: pages that an app draws, and the things of other files that PDFKit puts together anew. What a page shows
// comes as the same lists that are painted on the screen; what they say that PDF has no words for becomes a picture there.

/// The bytes of a file as it grows: its things one after the other, and where each begins.
@_spi(Modules) public final class PDFOutput {
    private var bytes = Array("%PDF-1.3\n%".utf8) + [0xC4, 0xE5, 0xF2, 0xE5, 0xEB, 0xA7, 0xF3, 0xA0, 0xD0, 0xC4, 0xC6, 10], places: [Int] = [], copies: [String: Int] = [:]
    private var lock: PDFKey?, id: [UInt8] = [], now = 0
    public init() {}
    /// Asks for a password from here on, if somebody wants one: the words that `CGContext` and `PDFDocument` have for it are the same.
    public func lock(_ said: [String: Any]) {
        func word(_ k: String) -> [UInt8]? { (said[k] as? String).map { Array($0.utf8) } }
        let (user, owner) = (word("kCGPDFContextUserPassword"), word("kCGPDFContextOwnerPassword"))
        guard user != nil || owner != nil else { return }
        var may = (said["kCGPDFContextAccessPermissions"] as? NSNumber)?.uint32Value ?? 0xFF
        for (k, bits) in [("kCGPDFContextAllowsPrinting", UInt32(3)), ("kCGPDFContextAllowsCopying", 48)] { if let y = said[k] as? NSNumber, !y.boolValue { may &= ~bits } }
        var p: UInt32 = 0xFFFF_F0C0
        for (bit, place) in [3, 12, 4, 11, 5, 10, 6, 9].enumerated() where may >> UInt32(bit) & 1 == 1 { p |= 1 << UInt32(place - 1) }
        id = (0..<16).map { _ in UInt8.random(in: 128...255) }
        lock = PDFKey(user: user ?? [], owner: owner ?? [], allowed: Int32(bitPattern: p), id: id)
    }
    public static let maker = "iOS \(ProcessInfo.processInfo.operatingSystemVersionString) Quartz PDFContext"
    /// The first version that has what is in it.
    public func needs(version v: UInt8) { if bytes[7] < 48 + v { bytes[7] = 48 + v } }
    /// The number of a thing that comes later.
    public func number() -> Int { places.append(0); return places.count }
    @discardableResult public func put(_ t: PDFThing, as own: Int? = nil) -> PDFThing {
        let n = own ?? number()
        (places[n - 1], now) = (bytes.count, n)
        bytes += Array("\(n) 0 obj\n".utf8)
        write(t)
        bytes += Array("\nendobj\n".utf8)
        return .ref(n, 0)
    }
    /// Bytes, packed where that makes them fewer.
    @discardableResult public func put(_ d: [String: PDFThing], _ b: [UInt8], as own: Int? = nil) -> PDFThing {
        var d = d, b = b
        if b.count > 64, d["Filter"] == nil { let small = Painter.zlib(b); if small.count < b.count { b = small; d["Filter"] = .name("FlateDecode") } }
        return put(.stream(PDFStream(PDFDict(d), bytes: b)), as: own)
    }
    /// A number with no more digits than anybody can see.
    static func say(_ x: CGFloat, _ out: inout [UInt8]) {
        guard x.isFinite, abs(x) < 1e12 else { return out.append(48) }
        var v = Int((abs(x) * 100_000).rounded())
        if x < 0, v > 0 { out.append(45) }
        var rest = v % 100_000
        v /= 100_000
        if v < 10 { out.append(48 + UInt8(v)) } else { out += Array(String(v).utf8) }
        guard rest > 0 else { return }
        out.append(46)
        var unit = 10_000
        while rest > 0 { out.append(48 + UInt8(rest / unit)); rest %= unit; unit /= 10 }
    }
    static func say(name: String, _ out: inout [UInt8]) {
        out.append(47)
        for c in name.utf8 { if c > 32, c < 127, !"()<>[]{}/%#".utf8.contains(c) { out.append(c) } else { out.append(35); out += Array(String(format: "%02X", Int(c)).utf8) } }
    }
    private func write(_ t: PDFThing) {
        switch t {
        case .null: bytes += Array("null".utf8)
        case .yes(let y): bytes += Array((y ? "true" : "false").utf8)
        case .whole(let n): bytes += Array(String(n).utf8)
        case .real(let x): Self.say(x, &bytes)
        case .name(let n): Self.say(name: n, &bytes)
        case .ref(let n, let g): bytes += Array("\(n) \(g) R".utf8)
        case .text(let b):
            let b = now == 0 ? b : lock?.open(b, now, 0, words: true) ?? b
            if b.allSatisfy({ $0 >= 32 && $0 < 127 }) { bytes.append(40); for c in b { if c == 40 || c == 41 || c == 92 { bytes.append(92) }; bytes.append(c) }; bytes.append(41) }
            else { bytes.append(60); for c in b { bytes += [Self.hex[Int(c >> 4)], Self.hex[Int(c & 15)]] }; bytes.append(62) }
        case .list(let l): bytes += [91, 32]; for i in l.items { write(i); bytes.append(32) }; bytes.append(93)
        case .dict(let d): write(d)
        case .stream(let s):
            let b = lock?.open(s.packed, now, 0, words: false) ?? s.packed
            s.dict.all["Length"] = .whole(b.count)
            write(s.dict)
            bytes += Array("\nstream\n".utf8) + b + Array("\nendstream".utf8)
        }
    }
    static let hex = Array("0123456789ABCDEF".utf8)
    private func write(_ d: PDFDict) {
        bytes += [60, 60, 32]
        for (k, v) in d.all.sorted(by: { ($0.key == "Type" ? "" : $0.key) < ($1.key == "Type" ? "" : $1.key) }) { Self.say(name: k, &bytes); bytes.append(32); write(v); bytes.append(32) }
        bytes += [62, 62]
    }
    /// Something of another file has this number here: whoever calls writes it, and what refers to it there does so here. 0 is for what is left out.
    public func keep(_ n: Int, of f: PDFFile, as own: Int) { copies[key(n, f)] = own }
    private func key(_ n: Int, _ f: PDFFile) -> String { "\(ObjectIdentifier(f).hashValue) \(n)" }
    /// A thing of another file, with all that it leads to.
    public func copy(_ t: PDFThing, from f: PDFFile) -> PDFThing {
        switch t {
        case .ref(let n, _):
            let key = key(n, f)
            if let c = copies[key] { return c == 0 ? .null : .ref(c, 0) }
            guard let real = f.real(t) else { return .null }
            let c = number()
            copies[key] = c
            if case .stream(let s) = real { _ = put(.stream(PDFStream(PDFDict(copy(s.dict, from: f)), bytes: s.packed)), as: c) } else { _ = put(copy(real, from: f), as: c) }
            return .ref(c, 0)
        case .list(let l): return .list(PDFList(l.items.map { copy($0, from: f) }))
        case .dict(let d): return .dict(PDFDict(copy(d, from: f)))
        case .stream(let s): return put(.stream(PDFStream(PDFDict(copy(s.dict, from: f)), bytes: s.packed)))
        default: return t
        }
    }
    public func copy(_ d: PDFDict, from f: PDFFile) -> [String: PDFThing] { d.all.mapValues { copy($0, from: f) } }
    public func end(root: PDFThing, info: PDFThing?) -> Data {
        now = 0
        let key = lock.map { k in lock = nil; needs(version: 4); return put(k.said) }
        let at = bytes.count
        var table = Array("xref\n0 \(places.count + 1)\n0000000000 65535 f \n".utf8)
        for p in places { let s = String(p); table += Array((String(repeating: "0", count: 10 - s.count) + s + (p == 0 ? " 65535 f \n" : " 00000 n \n")).utf8) }
        bytes += table
        var seed: UInt64 = 0xCBF2_9CE4_8422_2325, other: UInt64 = 0x9E37_79B9_7F4A_7C15
        for b in bytes { seed = (seed ^ UInt64(b)) &* 0x100_0000_01B3; other = (other ^ seed) &* 0xFF51_AFD7_ED55_8CCD }
        let id = PDFThing.text(key != nil ? self.id : (0..<16).map { UInt8(truncatingIfNeeded: ($0 < 8 ? seed : other) >> UInt64(8 * ($0 & 7))) | 0x80 })
        var d: [String: PDFThing] = ["Size": .whole(places.count + 1), "Root": root, "ID": .list(PDFList([id, id]))]
        if let info { d["Info"] = info }
        if let key { d["Encrypt"] = key }
        bytes += Array("trailer\n".utf8)
        write(PDFDict(d))
        bytes += Array("\nstartxref\n\(at)\n%%EOF\n".utf8)
        return Data(bytes)
    }
}
extension Painter {
    /// Bytes packed as zlib does.
    @_spi(Modules) public static func zlib(_ b: [UInt8]) -> [UInt8] { var problem = ""; guard let a = ask(.zlib, b, problem: &problem) else { unready("packing bytes: \(problem)") }; return a }
}

/// Says in the words of PDF what lists show.
final class PDFTeller {
    let out: PDFOutput
    /// What is seen, where y goes down as in the lists: `high` is where their y is 0, in the space of the page.
    private let seen: CGRect, high: CGFloat
    init(_ o: PDFOutput, seen: CGRect, high: CGFloat) { (out, self.seen, self.high) = (o, CGRect(x: seen.minX, y: high - seen.maxY, width: seen.width, height: seen.height), high) }

    /// What is kept from page to page, so that it is in the file once.
    final class Kept { var fonts: [String: Letters] = [:], pictures: [String: PDFThing] = [:], states: [String: PDFThing] = [:] }
    var kept = Kept()

    /// One stream and what it needs. `from` leads from its space to that of the page's lists.
    final class Sheet {
        var text: [UInt8] = [], has: [String: [String: PDFThing]] = [:], now = CGAffineTransform.identity, stack: [(CGAffineTransform, String, String)] = []
        /// How each level that is open was cut and turned, to open them again.
        var levels: [[UInt8]] = [[]]
        let from: CGAffineTransform, base: CGAffineTransform
        var color = "", state = ""
        init(from: CGAffineTransform, base: CGAffineTransform = .identity) { (self.from, self.base) = (from, base) }
        func say(_ n: CGFloat..., op: String) { for x in n { PDFOutput.say(x, &text); text.append(32) }; text += Array(op.utf8); text.append(10) }
        func save() { text += [113, 10]; stack.append((now, color, state)); levels.append([]) }
        func restore() { text += [81, 10]; if let s = stack.popLast() { (now, color, state) = s }; if levels.count > 1 { levels.removeLast() } }
        func turn(_ t: CGAffineTransform) { let at = text.count; say(t.a, t.b, t.c, t.d, t.tx, t.ty, op: "cm"); now = t.concatenating(now); levels[levels.count - 1] += text[at...] }
        func use(_ kind: String, _ name: String, _ t: PDFThing) { has[kind, default: [:]][name] = t }
        var needs: PDFThing { .dict(PDFDict(["ProcSet": .list(PDFList([.name("PDF"), .name("Text"), .name("ImageB"), .name("ImageC"), .name("ImageI")]))].merging(has.mapValues { .dict(PDFDict($0)) }) { a, _ in a })) }
    }
    private var sheet = Sheet(from: .identity), names = 0
    private func name(_ s: String) -> String { names += 1; return s + String(names) }

    /// The content of a page and what it needs.
    func page(_ l: DisplayList) -> (text: [UInt8], needs: PDFThing) {
        let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: high)
        sheet = Sheet(from: .identity, base: flip)
        sheet.say(1, 0, 0, -1, 0, high, op: "cm")
        sheet.levels = [sheet.text]
        sheet.save()
        let t = Told(l)
        if t.isPlain(0, l.words.count) { tell(t, 0, l.words.count) } else { picture(t, 0..<l.words.count) }
        while !sheet.stack.isEmpty { sheet.restore() }
        return (sheet.text, sheet.needs)
    }

    /// A list that is read again.
    final class Told {
        let list: DisplayList, words: [UInt32]
        /// Where what begins somewhere ends.
        private(set) var ends: [Int: Int] = [:]
        init(_ l: DisplayList) {
            (list, words) = (l, l.words)
            var open: [Int] = [], i = 0
            while i < words.count { if [1, 5, 6].contains(words[i]) { open.append(i) } else if words[i] == 2, let o = open.popLast() { ends[o] = i }; i += 2 + Int(words[i + 1]) }
        }
        func number(_ i: Int) -> CGFloat { CGFloat(Float(bitPattern: words[i])) }
        func rect(_ i: Int) -> CGRect { CGRect(x: number(i), y: number(i + 1), width: number(i + 2), height: number(i + 3)) }
        func matrix(_ i: Int) -> CGAffineTransform { CGAffineTransform(a: number(i), b: number(i + 1), c: number(i + 2), d: number(i + 3), tx: number(i + 4), ty: number(i + 5)) }
        /// Where an operation says how it is mixed with what is there.
        func blend(_ i: Int) -> Int? {
            switch words[i] {
            case 5: i + 2
            case 8: i + 3
            case 9: i + 8 + Int(words[i + 7])
            case 11: i + 12
            case 12: i + 5 + (words[i + 4] & 2 != 0 ? 1 : 0)
            case 13: i + 4
            default: nil
            }
        }
        /// Whether PDF can say it, but for what is in layers.
        func isPlain(_ from: Int, _ to: Int) -> Bool {
            var i = from
            while i < to {
                if [7, 14, 15, 16].contains(words[i]) { return false }
                if let b = blend(i), words[b] > 15, words[b] != 22 { return false }
                i = [5, 6].contains(words[i]) ? (ends[i] ?? to) + 2 : i + 2 + Int(words[i + 1])
            }
            return true
        }
        /// Whether it is the same by itself as on what is below it.
        func isLoose(_ from: Int, _ to: Int) -> Bool {
            var i = from
            while i < to { if let b = blend(i), words[b] != 0 { return false }; i = [5, 6].contains(words[i]) ? (ends[i] ?? to) + 2 : i + 2 + Int(words[i + 1]) }
            return true
        }
    }

    // MARK: What is drawn

    private func tell(_ t: Told, _ from: Int, _ to: Int) {
        var i = from
        while i < to {
            let w = t.words, code = w[i], b = i + 2, next = b + Int(w[i + 1])
            defer { i = [5, 6].contains(code) ? (t.ends[i] ?? to) + 2 : next }
            if let m = t.blend(i), w[m] == 22 { mask(t, i, next); continue }
            switch code {
            case 1: sheet.save()
            case 2: sheet.restore()
            case 3: sheet.turn(t.matrix(b))
            case 4: let at = sheet.text.count; var k = b + 1; shape(t, &k); sheet.text += Array((w[b] == 1 ? "W* n\n" : "W n\n").utf8); sheet.levels[sheet.levels.count - 1] += sheet.text[at...]
            case 5: layer(t, i, next, t.ends[i] ?? to)
            case 6: picture(t, i..<((t.ends[i] ?? to) + 2))
            case 8:
                var k = b + 3
                let ink = paint(t, &k), rule = w[b] == 1 ? "*" : ""
                fill(ink, t.number(b + 2), w[b + 1], t, i..<next, rule) { var k = k; self.shape(t, &k) }
            case 9: stroke(t, i, next)
            case 10: picture(t, i..<next)
            case 11: image(t, i, next)
            case 12: letters(t, i, next)
            case 13: glyphs(t, i, next)
            default: break
            }
        }
    }
    private func layer(_ t: Told, _ i: Int, _ from: Int, _ to: Int) {
        let w = t.words, blend = w[i + 2], opacity = t.number(i + 3)
        var k = i + 4, shadows: [Int] = []
        k += w[k] == 1 ? 5 : 1
        let many = Int(w[k])
        k += 1
        for _ in 0..<many { guard w[k] == 2 else { return picture(t, i..<(to + 2), blend: i + 2) }; shadows.append(k); k += 8 }
        guard t.isPlain(from, to) else { return picture(t, i..<(to + 2), blend: i + 2) }
        if blend == 0, opacity == 1, t.isLoose(from, to) {
            for s in shadows { shadow(t, s, from, to) }
            sheet.save(); tell(t, from, to); sheet.restore()
            return
        }
        let form = form(alike: false) { for s in shadows { self.shadow(t, s, from, to) }; self.tell(t, from, to) }
        sheet.save()
        look(opacity, blend)
        draw(form)
        sheet.restore()
    }
    /// A part that is drawn by itself, in the space that is here now; `bare` says how light it is instead.
    private func form(alike: Bool, _ body: () -> Void) -> PDFThing {
        let outer = sheet
        sheet = Sheet(from: outer.now.concatenating(outer.from))
        body()
        while !sheet.stack.isEmpty { sheet.restore() }
        defer { sheet = outer }
        return form(sheet)
    }
    private func form(_ s: Sheet) -> PDFThing {
        out.put(["Type": .name("XObject"), "Subtype": .name("Form"), "BBox": .box(seen.applying(s.from.inverted()).applying(s.base)), "Group": .dict(PDFDict(["S": .name("Transparency"), "I": .yes(true), "CS": .name("DeviceRGB")])), "Resources": s.needs], s.text)
    }
    private func draw(_ x: PDFThing) { let n = name("X"); sheet.use("XObject", n, x); sheet.say(op: "/\(n) Do") }
    /// What was drawn here so far is only seen where this is.
    private func mask(_ t: Told, _ i: Int, _ next: Int) {
        let inner = Sheet(from: sheet.from, base: sheet.base), outer = sheet, light = t.words[i] == 5 && { var k = i + 4; k += t.words[k] == 1 ? 5 : 1; return t.words[k] == 1 && t.words[k + 1] == 3 }()
        func again(_ s: Sheet) { for (n, l) in outer.levels.enumerated() { if n > 0 { s.save() }; s.text += l }; s.now = outer.now; s.levels = outer.levels; for k in s.stack.indices { s.stack[k].0 = outer.stack[k].0 } }
        sheet = inner
        again(inner)
        if t.words[i] == 5 { let to = t.ends[i] ?? next; if t.isPlain(next, to) { tell(t, next, to) } else { picture(t, next..<to) } }
        else { let all = DisplayList(t.list, i..<next, t.blend(i)!, keeps: true); tell(Told(all), 0, all.words.count) }
        while !inner.stack.isEmpty { inner.restore() }
        let through = form(inner)
        outer.text += Array(String(repeating: "Q\n", count: outer.levels.count - 1).utf8)
        // A page's own list is upside down, as its first words say; what is kept apart is not.
        let whole = form(outer), rest = Sheet(from: outer.from, base: outer.base), g = name("G")
        rest.save()
        out.needs(version: 4)
        rest.use("ExtGState", g, out.put(.dict(PDFDict(["Type": .name("ExtGState"), "SMask": .dict(PDFDict(["Type": .name("Mask"), "S": .name(light ? "Luminosity" : "Alpha"), "G": through]))]))))
        rest.say(op: "/\(g) gs")
        sheet = rest
        draw(whole)
        rest.restore()
        again(rest)
    }
    /// How much of it there is and how it is mixed with what is below.
    private static let blends = ["Normal", "Multiply", "Screen", "Overlay", "Darken", "Lighten", "ColorDodge", "ColorBurn", "SoftLight", "HardLight", "Difference", "Exclusion", "Hue", "Saturation", "Color", "Luminosity"]
    private func look(_ alpha: CGFloat, _ blend: UInt32) {
        let a = (max(0, min(1, alpha)) * 1000).rounded() / 1000, key = a == 1 && blend == 0 ? "" : "\(a) \(blend)"
        guard key != sheet.state else { return }
        sheet.state = key
        if a < 1 || blend != 0 { out.needs(version: 4) }
        let thing = kept.states[key] ?? out.put(.dict(PDFDict(["Type": .name("ExtGState"), "ca": .real(a), "CA": .real(a), "BM": .name(Self.blends[Int(blend)]), "AIS": .yes(false)])))
        kept.states[key] = thing
        let n = "G" + key.replacingOccurrences(of: " ", with: "_").replacingOccurrences(of: ".", with: "_")
        sheet.use("ExtGState", n, thing)
        sheet.say(op: "/\(n) gs")
    }

    // MARK: Shapes

    private func curve(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) { sheet.say(a.x, a.y, b.x, b.y, c.x, c.y, op: "c") }
    private func outline(_ p: CGPath) {
        var now = CGPoint.zero, start = CGPoint.zero
        for s in p.steps {
            switch s {
            case .move(let p): sheet.say(p.x, p.y, op: "m"); (now, start) = (p, p)
            case .line(let p): sheet.say(p.x, p.y, op: "l"); now = p
            case .quad(let p, let c): curve(CGPoint(x: now.x + (c.x - now.x) * 2 / 3, y: now.y + (c.y - now.y) * 2 / 3), CGPoint(x: p.x + (c.x - p.x) * 2 / 3, y: p.y + (c.y - p.y) * 2 / 3), p); now = p
            case .curve(let a, let b, let p): curve(a, b, p); now = p
            case .close: sheet.say(op: "h"); now = start
            }
        }
        if p.isEmpty { sheet.say(0, 0, 0, 0, op: "re") }
    }
    private func path(_ t: Told, _ k: inout Int) -> CGPath {
        let w = t.words, kind = w[k], p = CGMutablePath()
        k += 1
        switch kind {
        case 0: p.addRect(t.rect(k)); k += 4
        case 1:
            let r = t.rect(k), radii = (0..<4).map { t.number(k + 4 + $0) }
            if w[k + 8] == 1 { p.addSmoothRect(r, radii: radii) } else { p.addCorners(r, radii) }
            k += 9
        case 2: p.addEllipse(in: t.rect(k)); k += 4
        default:
            let steps = Int(w[k]), points = Int(w[k + 1])
            var at = k + 2 + (steps + 3) / 4
            func point() -> CGPoint { at += 2; return CGPoint(x: t.number(at - 2), y: t.number(at - 1)) }
            for s in 0..<steps {
                switch w[k + 2 + s / 4] >> UInt32(8 * (s & 3)) & 255 {
                case 0: p.move(to: point())
                case 1: p.addLine(to: point())
                case 2: let c = point(); p.addQuadCurve(to: point(), control: c)
                case 3: let a = point(), b = point(); p.addCurve(to: point(), control1: a, control2: b)
                default: p.closeSubpath()
                }
            }
            k += 2 + (steps + 3) / 4 + 2 * points
        }
        return p
    }
    private func shape(_ t: Told, _ k: inout Int) {
        if t.words[k] == 0 { let r = t.rect(k + 1); sheet.say(r.minX, r.minY, r.width, r.height, op: "re"); k += 5 } else { outline(path(t, &k)) }
    }

    // MARK: What shapes are filled with

    private enum Dyed { case color(CGFloat, CGFloat, CGFloat, CGFloat), shading(Int, [CGFloat], [(at: CGFloat, color: [CGFloat])], CGAffineTransform, before: Bool, after: Bool), tiles(CGImage, CGAffineTransform), round }
    private func paint(_ t: Told, _ k: inout Int) -> Dyed {
        let w = t.words, kind = w[k] & 0xFF
        k += 1
        if kind == 0 { defer { k += 4 }; return .color(t.number(k), t.number(k + 1), t.number(k + 2), t.number(k + 3)) }
        if kind == 4 { defer { k += 8 }; return .tiles(t.list.images[w[k]]!, t.matrix(k + 2)) }
        if kind == 5 {
            // What lies below through filters is for a picture, as what only filters it is.
            let filters = w[k]
            k += 1
            for _ in 0..<filters { k += 1 + [1, 20, 7, 0, 8, 2, 0, 0, 9][Int(w[k])] }
            k += 4
            return .round
        }
        let many = [1: 4, 2: 6, 3: 3][kind]!, places = (0..<many).map { t.number(k + $0) }, m = t.matrix(k + many), flags = w[k + many + 6], stops = Int(w[k + many + 7])
        k += many + 8
        defer { k += 5 * stops }
        return kind == 3 ? .round : .shading(Int(kind), places, (0..<stops).map { s in (t.number(k + 5 * s), (1...4).map { t.number(k + 5 * s + $0) }) }, m, before: flags & 1 != 0, after: flags & 2 != 0)
    }
    private func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) {
        let key = "\(r) \(g) \(b)"
        if key != sheet.color { sheet.color = key; sheet.say(r, g, b, op: "rg"); sheet.say(r, g, b, op: "RG") }
    }
    /// Fills what `cut` says, by the rule.
    private func fill(_ ink: Dyed, _ opacity: CGFloat, _ blend: UInt32, _ t: Told, _ all: Range<Int>, _ rule: String, by op: String? = nil, _ cut: () -> Void) {
        switch ink {
        case .color(let r, let g, let b, let a):
            look(a * opacity, blend)
            color(r, g, b)
            cut()
            if op == nil { sheet.say(op: "f" + rule) }
        case .tiles(let image, let m):
            look(opacity, blend)
            let n = name("P"), i = name("I"), w = CGFloat(image.width), h = CGFloat(image.height)
            let text = Array("q \(image.width) 0 0 -\(image.height) 0 \(image.height) cm /\(i) Do Q".utf8)
            sheet.use("Pattern", n, out.put(["Type": .name("Pattern"), "PatternType": .whole(1), "PaintType": .whole(1), "TilingType": .whole(1), "BBox": .box(CGRect(x: 0, y: 0, width: w, height: h)), "XStep": .real(w), "YStep": .real(h), "Matrix": Self.matrix(m.concatenating(sheet.now).concatenating(sheet.base)), "Resources": .dict(PDFDict(["XObject": .dict(PDFDict([i: picture(image)]))]))], text))
            sheet.color = n
            sheet.say(op: "/Pattern cs /\(n) scn")
            cut()
            if op == nil { sheet.say(op: "f" + rule) }
        case .shading(let kind, let places, let stops, let m, let before, let after):
            sheet.save()
            cut()
            if op == nil { sheet.say(op: "W\(rule) n") }
            sheet.turn(m)
            let isClear = stops.contains { $0.color[3] < 1 }
            look(opacity, blend)
            if isClear {
                let g = name("G"), n = name("S"), form = form(alike: true) { self.sheet.use("Shading", n, self.shading(kind, places, stops, before, after, alpha: true)); self.sheet.say(op: "/\(n) sh") }
                out.needs(version: 4)
                sheet.use("ExtGState", g, out.put(.dict(PDFDict(["Type": .name("ExtGState"), "SMask": .dict(PDFDict(["Type": .name("Mask"), "S": .name("Luminosity"), "G": form]))]))))
                sheet.say(op: "/\(g) gs")
            }
            let n = name("S")
            sheet.use("Shading", n, shading(kind, places, stops, before, after, alpha: false))
            sheet.say(op: "/\(n) sh")
            sheet.restore()
        case .round: picture(t, all, blend: t.blend(all.lowerBound))
        }
    }
    private static func matrix(_ t: CGAffineTransform) -> PDFThing { .numbers([t.a, t.b, t.c, t.d, t.tx, t.ty]) }
    private func shading(_ kind: Int, _ places: [CGFloat], _ stops: [(at: CGFloat, color: [CGFloat])], _ before: Bool, _ after: Bool, alpha: Bool) -> PDFThing {
        // Colours are mixed by how much there is of each, which a file can't say but by more places.
        var all: [(at: CGFloat, color: [CGFloat])] = []
        for (i, s) in stops.enumerated() {
            if i > 0, stops[i - 1].color[3] != s.color[3], s.at > stops[i - 1].at {
                let p = stops[i - 1]
                for k in 1..<8 { let f = CGFloat(k) / 8, a = p.color[3] + (s.color[3] - p.color[3]) * f; all.append((p.at + (s.at - p.at) * f, (0..<3).map { a > 0 ? (p.color[$0] * p.color[3] * (1 - f) + s.color[$0] * s.color[3] * f) / a : p.color[$0] } + [a])) }
            }
            // What can't be seen has the colour of what is beside it.
            let beside = s.color[3] > 0 ? nil : i + 1 < stops.count && (i == 0 || stops[i - 1].at == s.at) ? stops[i + 1] : i > 0 ? stops[i - 1] : nil
            all.append((s.at, beside.map { Array($0.color[0..<3]) + [0] } ?? s.color))
        }
        func says(_ c: [CGFloat]) -> PDFThing { .numbers(alpha ? [c[3]] : Array(c[0..<3])) }
        if all.isEmpty { all = [(0, [0, 0, 0, 0])] }
        if all[0].at > 0 { all.insert((0, all[0].color), at: 0) }
        if all[all.count - 1].at < 1 { all.append((1, all[all.count - 1].color)) }
        var parts: [PDFThing] = [], bounds: [CGFloat] = []
        for (a, b) in zip(all, all.dropFirst()) where b.at > a.at { if !parts.isEmpty { bounds.append(a.at) }; parts.append(.dict(PDFDict(["FunctionType": .whole(2), "Domain": .numbers([0, 1]), "C0": says(a.color), "C1": says(b.color), "N": .whole(1)]))) }
        let f: PDFThing = parts.count == 1 ? parts[0] : .dict(PDFDict(["FunctionType": .whole(3), "Domain": .numbers([0, 1]), "Functions": .list(PDFList(parts)), "Bounds": .numbers(bounds), "Encode": .numbers(parts.flatMap { _ in [0, 1] })]))
        return out.put(.dict(PDFDict(["ShadingType": .whole(kind == 1 ? 2 : 3), "ColorSpace": .name(alpha ? "DeviceGray" : "DeviceRGB"), "Coords": .numbers(places), "Domain": .numbers([0, 1]), "Function": f, "Extend": .list(PDFList([.yes(before), .yes(after)]))])))
    }
    private func stroke(_ t: Told, _ i: Int, _ next: Int) {
        let w = t.words, b = i + 2, width = t.number(b), miter = t.number(b + 1), cap = w[b + 2], join = w[b + 3], phase = t.number(b + 4), many = Int(w[b + 5]), dash = (0..<many).map { t.number(b + 6 + $0) }
        var k = b + 6 + many
        let blend = w[k], opacity = t.number(k + 1)
        k += 2
        let ink = paint(t, &k)
        guard case .color(let r, let g, let bl, let a) = ink else {
            let p = (dash.isEmpty ? path(t, &k) : path(t, &k).copy(dashingWithPhase: phase, lengths: dash)).copy(strokingWithWidth: width, lineCap: CGLineCap(rawValue: Int32(cap))!, lineJoin: CGLineJoin(rawValue: Int32(join))!, miterLimit: miter)
            return fill(ink, opacity, blend, t, i..<next, "") { outline(p) }
        }
        look(a * opacity, blend)
        color(r, g, bl)
        sheet.say(width, op: "w"); sheet.say(CGFloat(cap), op: "J"); sheet.say(CGFloat(join), op: "j"); sheet.say(max(1, miter), op: "M")
        sheet.text.append(91); for d in dash { PDFOutput.say(d, &sheet.text); sheet.text.append(32) }; sheet.text.append(93)
        sheet.say(phase, op: "d")
        shape(t, &k)
        sheet.say(op: "S")
    }

    // MARK: Pictures

    private func image(_ t: Told, _ i: Int, _ next: Int) {
        let w = t.words, b = i + 2, image = t.list.images[w[b]]!, from = t.rect(b + 1), to = t.rect(b + 5), blend = w[b + 10], opacity = t.number(b + 11)
        let tint = w[b + 12] == 1 ? (0..<4).map { t.number(b + 13 + $0) } : nil, sx = to.width / from.width, sy = to.height / from.height
        sheet.save()
        look(opacity * (tint?[3] ?? 1), blend)
        if from != CGRect(x: 0, y: 0, width: image.width, height: image.height) { sheet.say(to.minX, to.minY, to.width, to.height, op: "re W n") }
        sheet.turn(CGAffineTransform(a: CGFloat(image.width) * sx, b: 0, c: 0, d: -CGFloat(image.height) * sy, tx: to.minX - from.minX * sx, ty: to.minY + (CGFloat(image.height) - from.minY) * sy))
        draw(picture(image, tint, sharp: w[b + 9] == 0))
        sheet.restore()
    }
    private func picture(_ i: CGImage, _ tint: [CGFloat]? = nil, sharp: Bool = false) -> PDFThing {
        let key = "\(i.listNumber) \(tint.map { $0[0..<3].description } ?? "") \(sharp)"
        if let k = kept.pictures[key] { return k }
        var d: [String: PDFThing] = ["Type": .name("XObject"), "Subtype": .name("Image"), "Width": .whole(i.width), "Height": .whole(i.height), "BitsPerComponent": .whole(8)]
        if !sharp { d["Interpolate"] = .yes(true) }
        func keep(_ t: PDFThing) -> PDFThing { kept.pictures[key] = t; return t }
        if tint == nil, let file = i.file, file.starts(with: [0xFF, 0xD8]), [1, 3].contains(PDFPicture.jpegParts([UInt8](file))) {
            let parts = PDFPicture.jpegParts([UInt8](file))
            d["ColorSpace"] = .name(parts == 1 ? "DeviceGray" : "DeviceRGB"); d["Filter"] = .name("DCTDecode")
            return keep(out.put(d, [UInt8](file)))
        }
        let px = i.pixels, n = i.width * i.height
        var clear = [UInt8](repeating: 255, count: n), isClear = false, isGray = tint == nil
        for k in 0..<n { let a = px[4 * k + 3]; clear[k] = a; if a != 255 { isClear = true }; if isGray, px[4 * k] != px[4 * k + 1] || px[4 * k] != px[4 * k + 2] { isGray = false } }
        if let tint {
            // One colour everywhere, and as much of it as the picture has.
            (d["Width"], d["Height"]) = (.whole(1), .whole(1))
            d["ColorSpace"] = .name("DeviceRGB")
            out.needs(version: 4)
            d["SMask"] = out.put(["Type": .name("XObject"), "Subtype": .name("Image"), "Width": .whole(i.width), "Height": .whole(i.height), "BitsPerComponent": .whole(8), "ColorSpace": .name("DeviceGray"), "Interpolate": .yes(!sharp)], clear)
            return keep(out.put(d, tint[0..<3].map { UInt8(max(0, min(255, ($0 * 255).rounded()))) }))
        }
        let each = isGray ? 1 : 3
        var body = [UInt8](repeating: 0, count: n * each)
        for k in 0..<n { let a = Int(clear[k]); for c in 0..<each { let x = Int(px[4 * k + c]); body[k * each + c] = a == 255 ? UInt8(x) : a == 0 ? 0 : UInt8(min(255, (x * 255 + a / 2) / a)) } }
        d["ColorSpace"] = .name(isGray ? "DeviceGray" : "DeviceRGB")
        if isClear { out.needs(version: 4); d["SMask"] = out.put(["Type": .name("XObject"), "Subtype": .name("Image"), "Width": .whole(i.width), "Height": .whole(i.height), "BitsPerComponent": .whole(8), "ColorSpace": .name("DeviceGray"), "Interpolate": .yes(!sharp)], clear) }
        return keep(out.put(d, body))
    }
    /// What PDF has no words for, as px: three for a point, unless that would be too many. `blend` is where the word for its mixing lies, which then is the picture's.
    private func picture(_ t: Told, _ part: Range<Int>, blend: Int? = nil, by: (UInt32, CGFloat)? = nil) {
        let l = DisplayList(t.list, part, blend)
        place(l, blend.map { (t.words[$0], t.number($0 + 1)) } ?? (0, 1))
    }
    private func place(_ l: DisplayList, _ mixed: (UInt32, CGFloat)) {
        let k = min(3, 6000 / max(seen.width, seen.height)), all = DisplayList()
        all.transform(sheet.now.concatenating(sheet.from).concatenating(CGAffineTransform(translationX: -seen.minX, y: -seen.minY)))
        all.append(l)
        let w = Int((seen.width * k).rounded(.up)), h = Int((seen.height * k).rounded(.up)), made = all.image(width: w, height: h, scale: k), px = made.pixels
        // Only as much of it as there is something.
        var (x0, x1, y0, y1) = (w, -1, h, -1)
        for y in 0..<h { var x = y * w * 4 + 3; for c in 0..<w { if px[x] != 0 { if c < x0 { x0 = c }; if c > x1 { x1 = c }; if y < y0 { y0 = y }; y1 = y }; x += 4 } }
        guard x1 >= x0 else { return }
        let cut = made.cropping(to: CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1))!
        sheet.save()
        look(mixed.1, mixed.0)
        sheet.turn(sheet.now.concatenating(sheet.from).inverted())
        sheet.turn(CGAffineTransform(a: CGFloat(cut.width) / k, b: 0, c: 0, d: -CGFloat(cut.height) / k, tx: seen.minX + CGFloat(x0) / k, ty: seen.minY + CGFloat(y1 + 1) / k))
        draw(picture(cut))
        sheet.restore()
    }
    /// What a layer leaves under itself: its own shape in one colour, moved and without an edge.
    private func shadow(_ t: Told, _ s: Int, _ from: Int, _ to: Int) {
        let l = DisplayList(), c = (4...7).map { t.number(s + $0) }
        l.transform(CGAffineTransform(translationX: t.number(s + 1), y: t.number(s + 2)))
        l.layer(filters: [.colors([0, 0, 0, 0, c[0], 0, 0, 0, 0, c[1], 0, 0, 0, 0, c[2], 0, 0, 0, c[3], 0]), .blur(t.number(s + 3))])
        l.append(DisplayList(t.list, from..<to, nil))
        l.restore()
        place(l, (0, 1))
    }

    // MARK: Letters

    /// The letters of a font that the file has, each once: their shapes, how wide they are, and what they say.
    final class Letters {
        let font: any ListFont, name: String, place: Int
        private(set) var numbers: [String: Int] = [:], shapes: [CGPath] = [CGPath()], wide: [CGFloat] = [0], texts: [String] = [""]
        init(_ f: any ListFont, _ n: String, _ p: Int) { (font, name, place) = (f, n, p) }
        func number(_ key: String) -> Int? { numbers[key] }
        func add(_ key: String, _ s: CGPath, _ w: CGFloat, _ t: String) -> Int { shapes.append(s); wide.append(w); texts.append(t); numbers[key] = shapes.count - 1; return shapes.count - 1 }
    }
    private func font(_ f: any ListFont) -> Letters {
        if let l = kept.fonts[f.listName] { return l }
        let l = Letters(f, "F\(kept.fonts.count + 1)", out.number())
        kept.fonts[f.listName] = l
        return l
    }
    /// A run of them where they stand, each with its number.
    private func text(_ l: Letters, _ size: CGFloat, _ all: [(Int, CGPoint)], mode: Int) {
        sheet.use("Font", l.name, .ref(l.place, 0))
        sheet.say(op: "BT")
        if mode != 0 { sheet.say(CGFloat(mode), op: "Tr") }
        sheet.text += Array("/\(l.name) ".utf8)
        sheet.say(size, op: "Tf")
        var i = 0
        while i < all.count {
            var pen = all[i].1
            sheet.say(1, 0, 0, -1, pen.x, pen.y, op: "Tm")
            sheet.text += [91, 60]
            var k = i
            while k < all.count, abs(all[k].1.y - pen.y) < 1e-4 {
                let off = pen.x - all[k].1.x
                if abs(off) > size * 0.0005 { sheet.text.append(62); PDFOutput.say((off / size * 1000 * 100).rounded() / 100, &sheet.text); sheet.text.append(60); pen.x = all[k].1.x }
                let n = all[k].0
                sheet.text += [PDFOutput.hex[n >> 12 & 15], PDFOutput.hex[n >> 8 & 15], PDFOutput.hex[n >> 4 & 15], PDFOutput.hex[n & 15]]
                pen.x += l.wide[n] * size / 1000
                k += 1
            }
            sheet.text += Array(">] TJ\n".utf8)
            i = k
        }
        if mode != 0 { sheet.say(op: "0 Tr") }
        sheet.say(op: "ET")
    }
    private func write(_ l: Letters, _ size: CGFloat, _ all: [(Int, CGPoint)], _ ink: Dyed, _ opacity: CGFloat, _ blend: UInt32, line: CGFloat?, _ t: Told, _ whole: Range<Int>) {
        guard !all.isEmpty else { return }
        if let line {
            let p = CGMutablePath()
            for (n, at) in all { p.addPath(l.shapes[n], transform: CGAffineTransform(a: size / 1000, b: 0, c: 0, d: -size / 1000, tx: at.x, ty: at.y)) }
            let along = p.copy(strokingWithWidth: line, lineCap: .butt, lineJoin: .round, miterLimit: 10)
            fill(ink, opacity, blend, t, whole, "") { outline(along) }
            return text(l, size, all, mode: 3)
        }
        switch ink {
        case .color(_, _, _, 0): text(l, size, all, mode: 3)
        case .shading: fill(ink, opacity, blend, t, whole, "", by: "letters") { text(l, size, all, mode: 7) }
        case .round: fill(ink, opacity, blend, t, whole, "", by: "letters") {}; text(l, size, all, mode: 3)
        default: fill(ink, opacity, blend, t, whole, "", by: "letters") { text(l, size, all, mode: 0) }
        }
    }
    private func letters(_ t: Told, _ i: Int, _ next: Int) {
        let w = t.words, b = i + 2, font = t.list.fonts[w[b]]!, size = t.number(b + 1), flags = w[b + 2]
        var k = b + 3, line: CGFloat?
        if flags & 2 != 0 { line = t.number(k); k += 1 }
        let blend = w[k], opacity = t.number(k + 1)
        k += 2
        let ink = paint(t, &k), many = Int(w[k])
        k += 1
        let length = (0..<many).reduce(0) { $0 + Int(w[k + 4 * $1]) }, first = k + 4 * many
        var bytes: [UInt8] = []
        for n in 0..<((length + 3) / 4) { bytes += Painter.four(w[first + n]) }
        var at = 0, all: [(text: String, x: CGFloat, y: CGFloat, advance: CGFloat)] = []
        for n in 0..<many { let c = Int(w[k + 4 * n]); all.append((String(decoding: bytes[at..<(at + c)], as: UTF8.self), t.number(k + 4 * n + 1), t.number(k + 4 * n + 2), t.number(k + 4 * n + 3))); at += c }
        if flags & 4 != 0 { for o in all { emoji(font, o.text, o.x, o.y, o.advance, opacity, blend) }; return }
        let l = self.font(font), fits = flags & 1 != 0
        func key(_ o: (text: String, x: CGFloat, y: CGFloat, advance: CGFloat)) -> String { fits ? "\(Int((o.advance / size * 1000).rounded())) \(o.text)" : o.text }
        // Those that aren't there yet, all at once.
        var new: [(key: String, text: String, wide: CGFloat)] = [], seen: Set<String> = []
        for o in all { let k = key(o); if l.number(k) == nil, seen.insert(k).inserted { new.append((k, o.text, (o.advance / size * 1000).rounded())) } }
        if !new.isEmpty { for (n, s) in zip(new, DisplayList.clusters(font, size: 1000, new.map { ($0.text, fits ? $0.wide : 0) })) { if let s { _ = l.add(n.key, s, n.wide, n.text) } } }
        var run: [(Int, CGPoint)] = []
        for o in all { if let n = l.number(key(o)) { run.append((n, CGPoint(x: o.x, y: o.y))) } else { emoji(font, o.text, o.x + (o.advance - size) / 2, o.y + 0.15 * size, size, opacity, blend) } }
        write(l, size, run, ink, opacity, blend, line: line, t, i..<next)
    }
    private func emoji(_ font: any ListFont, _ text: String, _ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ opacity: CGFloat, _ blend: UInt32) {
        let key = "emoji \(text)"
        if kept.pictures[key] == nil {
            let l = DisplayList()
            l.pictures(font, text, 160)
            kept.pictures[key] = picture(l.image(width: 192, height: 192, scale: 1))
        }
        sheet.save()
        look(opacity, blend)
        let k = wide / 160
        sheet.turn(CGAffineTransform(a: 192 * k, b: 0, c: 0, d: -192 * k, tx: x - 16 * k, ty: y + 16 * k))
        draw(kept.pictures[key]!)
        sheet.restore()
    }
    private func glyphs(_ t: Told, _ i: Int, _ next: Int) {
        let w = t.words, b = i + 2, font = t.list.fonts[w[b]]!, size = t.number(b + 1), blend = w[b + 2], opacity = t.number(b + 3)
        var k = b + 4
        let ink = paint(t, &k), many = Int(w[k]), all = (0..<many).map { (glyph: CGGlyph(truncatingIfNeeded: w[k + 1 + 3 * $0]), at: CGPoint(x: t.number(k + 2 + 3 * $0), y: t.number(k + 3 + 3 * $0))) }
        let l = self.font(font)
        var new: [CGGlyph] = []
        for g in all where l.number("g\(g.glyph)") == nil && !new.contains(g.glyph) { new.append(g.glyph) }
        if !new.isEmpty {
            let f = OldFont.Tables(font.listFile), wide = f.widths(), said = PDFTeller.texts(font, f)
            for (g, s) in zip(new, DisplayList.outlines(font, size: 1000, new)) { _ = l.add("g\(g)", s, Int(g) < wide.count ? wide[Int(g)] : 0, said[g] ?? "") }
        }
        write(l, size, all.map { (l.number("g\($0.glyph)")!, $0.at) }, ink, opacity, blend, line: nil, t, i..<next)
    }
    /// What the glyphs of a font say, as far as it tells.
    private static func texts(_ font: any ListFont, _ f: OldFont.Tables) -> [CGGlyph: String] {
        if let p = font as? PDFFace, !p.says.isEmpty { return p.says }
        var out: [CGGlyph: String] = [:]
        for (u, g) in f.letters().windows.sorted(by: { $0.key < $1.key }) { let g = CGGlyph(truncatingIfNeeded: g); if out[g] == nil, let s = Unicode.Scalar(UInt32(u)) { out[g] = String(Character(s)) } }
        return out
    }
    /// Once all pages are there: the fonts, with the letters that they came to have.
    func end() {
        for l in kept.fonts.values.sorted(by: { $0.place < $1.place }) {
            let plain = l.font.listTitle.filter { !$0.isWhitespace }, tag = String((0..<6).map { Character(UnicodeScalar(UInt8(65 + (l.place / [1, 26, 676, 17576, 456_976, 11_881_376][5 - $0]) % 26))) }), name = "\(tag)+\(plain.hasPrefix(".") ? String(plain.dropFirst()) : plain)"
            let box = l.shapes.reduce(CGRect.null) { $1.isEmpty ? $0 : $0.union($1.boundingBox) }, file = out.put(["Subtype": .name("CIDFontType0C")], OldFont.compact(l.shapes, 1000, name: name))
            let about = out.put(.dict(PDFDict(["Type": .name("FontDescriptor"), "FontName": .name(name), "Flags": .whole(4), "FontBBox": .box(box.isNull ? .zero : box), "ItalicAngle": .whole(l.font.listSlant > 0 ? -12 : 0), "Ascent": .whole(952), "Descent": .whole(-213), "CapHeight": .whole(705), "StemV": .whole(l.font.listWeight > 500 ? 140 : 80), "FontFile3": file])))
            let own = out.put(.dict(PDFDict(["Type": .name("Font"), "Subtype": .name("CIDFontType0"), "BaseFont": .name(name), "CIDSystemInfo": .dict(PDFDict(["Registry": .words("Adobe"), "Ordering": .words("Identity"), "Supplement": .whole(0)])), "FontDescriptor": about, "DW": .whole(0), "W": .list(PDFList([.whole(0), .numbers(l.wide.map { ($0 * 100).rounded() / 100 })]))])))
            var map = "/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n/CMapName /Adobe-Identity-UCS def\n/CMapType 2 def\n1 begincodespacerange\n<0000> <FFFF>\nendcodespacerange\n"
            let said = l.texts.enumerated().filter { !$0.element.isEmpty }
            for from in stride(from: 0, to: said.count, by: 100) {
                let some = said[from..<min(said.count, from + 100)]
                map += "\(some.count) beginbfchar\n" + some.map { "<\(String(format: "%04X", $0.offset))> <\($0.element.utf16.map { String(format: "%04X", Int($0)) }.joined())>\n" }.joined() + "endbfchar\n"
            }
            map += "endcmap\nCMapName currentdict /CMap defineresource pop\nend\nend\n"
            out.put(.dict(PDFDict(["Type": .name("Font"), "Subtype": .name("Type0"), "BaseFont": .name(name), "Encoding": .name("Identity-H"), "DescendantFonts": .list(PDFList([own])), "ToUnicode": out.put([:], Array(map.utf8))])), as: l.place)
        }
        kept = Kept()
    }
}
extension CGMutablePath {
    /// Corners that are parts of circles, with radii from the top left clockwise.
    func addCorners(_ r: CGRect, _ radii: [CGFloat]) {
        var k: CGFloat = 1
        for (i, side) in [r.width, r.height, r.width, r.height].enumerated() { let both = radii[i] + radii[(i + 1) % 4]; if both > side { k = min(k, side / both) } }
        let a = radii.map { $0 * k }, c: CGFloat = 0.5522847498
        move(to: CGPoint(x: r.minX + a[0], y: r.minY))
        addLine(to: CGPoint(x: r.maxX - a[1], y: r.minY))
        addCurve(to: CGPoint(x: r.maxX, y: r.minY + a[1]), control1: CGPoint(x: r.maxX - a[1] * (1 - c), y: r.minY), control2: CGPoint(x: r.maxX, y: r.minY + a[1] * (1 - c)))
        addLine(to: CGPoint(x: r.maxX, y: r.maxY - a[2]))
        addCurve(to: CGPoint(x: r.maxX - a[2], y: r.maxY), control1: CGPoint(x: r.maxX, y: r.maxY - a[2] * (1 - c)), control2: CGPoint(x: r.maxX - a[2] * (1 - c), y: r.maxY))
        addLine(to: CGPoint(x: r.minX + a[3], y: r.maxY))
        addCurve(to: CGPoint(x: r.minX, y: r.maxY - a[3]), control1: CGPoint(x: r.minX + a[3] * (1 - c), y: r.maxY), control2: CGPoint(x: r.minX, y: r.maxY - a[3] * (1 - c)))
        addLine(to: CGPoint(x: r.minX, y: r.minY + a[0]))
        addCurve(to: CGPoint(x: r.minX + a[0], y: r.minY), control1: CGPoint(x: r.minX, y: r.minY + a[0] * (1 - c)), control2: CGPoint(x: r.minX + a[0] * (1 - c), y: r.minY))
        closeSubpath()
    }
}
