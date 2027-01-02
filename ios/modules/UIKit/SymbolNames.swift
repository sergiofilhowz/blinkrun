import CoreGraphics

/// How the parts of a name lie, where the whole name has no drawing.
nonisolated struct SymbolMaker {
    /// How thick lines are, in points, how large a letter would be, and how bold it is.
    let line: CGFloat, per: CGFloat, weight: CGFloat
    /// The language whose digits and signs it has
    var tongue: Substring?
    private static let around: Set<Substring> = ["circle", "square", "rectangle", "capsule", "triangle", "diamond", "octagon", "hexagon", "pentagon", "shield", "seal", "app"]

    /// What an ink box of a name is in hundredths of the letter's size, for how large parts are beside each other.
    private func ink(_ name: String) -> CGSize {
        if let f = SymbolFacts.of(name) { let u = SymbolExtent.mixed(mix, f.thin, f.usual, f.bold); return CGSize(width: u.width * 100 * per, height: (u.up + u.down) * 100 * per) }
        // What is no symbol by itself, such as a number of a circle, is as large as it is drawn.
        let s = (drawn(name) ?? letters(name.split(separator: ".")))?.natural ?? CGSize(width: 99.6, height: 99.6)
        return CGSize(width: s.width * per, height: s.height * per)
    }
    /// What is covered of the room of one that is a part of another.
    private func covered(_ name: String, _ b: CGRect) -> CGRect { SymbolFacts.of(name)?.covered(b, mix, 100 * per, 100 * per) ?? b }
    private var mix: SymbolMix { SymbolMix(Symbol.Look(weight: weight)) }
    /// How much is cut out around a badge and a stroke: measured.
    private var gap: CGFloat { mix(3.83, 6.8, 8.23) * per }
    private func drawn(_ name: some StringProtocol) -> SymbolSketch? { SymbolSketch.read(name, weight: stem, zero: zero) }
    /// The weight of letters whose lines are as thick, when a capital is as high as seven tenths of a small circle.
    /// Those of other languages are thinner in the font than ours.
    private var stem: CGFloat { max(-0.4, min(0.62, weight + (tongue == nil ? 0.15 : 0.27))) }

    /// `outer` is the outline that the box of what is covered lies in, if that is known: it has room for what is cut out around a badge.
    func pieces(_ name: String, in box: CGRect, outer: CGRect? = nil, depth: Int = 0) -> [SymbolPiece]? {
        let all = made(name, in: box, outer: outer, depth: depth)
        return name == "questionmark" || name == "checkmark" ? all?.map { var p = $0; p.reads = (box.midX, name == "checkmark"); return p } : all
    }
    private func made(_ name: String, in box: CGRect, outer: CGRect?, depth: Int) -> [SymbolPiece]? {
        guard depth < 6, !name.isEmpty else { return nil }
        func part(_ n: String, _ b: CGRect) -> [SymbolPiece]? { pieces(n, in: b, depth: depth + 1) }
        func put(_ s: SymbolSketch) -> [SymbolPiece] { s.pieces(in: box, line: line, part) }
        if let tongue {
            if name == "character", let t = letters(["character"]) { return put(t) }
            // It is turned over there.
            if name == "questionmark", tongue == "ar", let s = drawn(name) { return Self.mirror(s.pieces(in: CGRect(x: -box.maxX, y: box.minY, width: box.width, height: box.height), line: line, part)) }
        }
        if let s = drawn(name) { return put(s) }
        let now = Symbol(name).plain
        if now != name { return part(now, box) }
        // The form for writing from right to left, by its own name, and the one of a language: the digits, or the mark, in its letters.
        if name.hasSuffix(".rtl") { return part(String(name.dropLast(4)), CGRect(x: -box.maxX, y: box.minY, width: box.width, height: box.height)).map(Self.mirror) }
        let words = name.split(separator: ".", omittingEmptySubsequences: false)
        guard words.allSatisfy({ !$0.isEmpty }) else { return nil }
        if words.count > 1, let l = words.last, Self.scripts[l] != nil {
            var m = self
            m.tongue = l
            return m.pieces(words.dropLast().joined(separator: "."), in: box, outer: outer, depth: depth + 1)
        }
        // x.badge.y, unless all of it is in a circle
        if name.contains(".badge."), let last = words.last(where: { $0 != "fill" }), last != "seal", Self.around.contains(last), Symbol.isKnown(name.hasSuffix(".fill") ? String(name.dropLast(6 + last.count)) : String(name.dropLast(1 + last.count))), let e = ring(words, box, depth) { return e }
        if let r = name.range(of: ".badge", options: .backwards), r.upperBound == name.endIndex || name[r.upperBound] == "." { return badge(String(name[..<r.lowerBound]), String(name[r.upperBound...].dropFirst()), box, outer ?? box, depth) }
        if let r = name.range(of: ".trianglebadge.exclamationmark") { return badge(String(name[..<r.lowerBound]) + String(name[r.upperBound...]), "exclamationmark.triangle", box, outer ?? box, depth) }
        if words.last == "slash", words.count > 1 { return slashed(name, String(name.dropLast(6)), box, outer ?? box, depth) }
        if name.hasSuffix(".slash.fill") { return slashed(name, name.dropLast(11) + ".fill", box, outer ?? box, depth) }
        if let e = ring(words, box, depth) { return e }
        if words.last == "fill", words.count > 1, let p = part(String(name.dropLast(5)), box) { return Self.filled(p, line) }
        if let t = letters(words) { return put(t) }
        return halved(words, box, depth) ?? pair(name, box, outer ?? box, depth) ?? neighbours(words, box, depth)
    }
    private static func mirror(_ all: [SymbolPiece]) -> [SymbolPiece] {
        all.map { p in let q = CGMutablePath(); q.addPath(p.path, transform: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 0, ty: 0)); var p = p; p.path = q; if let r = p.reads { p.reads = (-r.mid, r.tick) }; return p }
    }
    /// The first letters of a language, as the forms of `character` and of a book show them, and where its digits start.
    private static let scripts: [Substring: (letters: String, zero: UInt32)] = [
        "ar": ("\u{636}", 0x660), "hi": ("\u{905}", 0x966), "he": ("\u{5d0}", 0), "ja": ("\u{3042}", 0), "ko": ("\u{ac00}", 0), "th": ("\u{e01}", 0xe50), "zh": ("\u{6587}", 0), "bn": ("\u{985}", 0x9e6), "gu": ("\u{a85}", 0xae6),
        "kn": ("\u{c85}", 0xce6), "ml": ("\u{d05}", 0xd66), "mni": ("\u{abc0}", 0xabf0), "mr": ("\u{905}", 0x966), "or": ("\u{b05}", 0xb66), "pa": ("\u{a05}", 0xa66), "sat": ("\u{1c5a}", 0x1c50), "si": ("\u{d85}", 0),
        "ta": ("\u{b85}", 0), "te": ("\u{c05}", 0xc66), "el": ("\u{3b1}", 0), "ru": ("\u{430}", 0), "km": ("\u{1780}", 0x17e0), "my": ("\u{1000}", 0x1040), "am": ("\u{1200}", 0)]
    private var zero: UInt32 { tongue.flatMap { Self.scripts[$0]?.zero } ?? 0 }
    static func speaks(_ language: String) -> Bool { scripts[language[...]] != nil }
    /// A number, or a letter.
    private func letters(_ words: [Substring]) -> SymbolSketch? {
        // Where nothing of ours can write it, it is as in English.
        if let tongue, words.count == 1, words[0] == "character" || words[0] == "a", let s = Self.scripts[tongue].map({ SymbolSketch(Array("T\($0.letters) 50 50 70 f".utf8), weight: stem) }), s.writes { return s }
        guard words.count == 1 || words.count == 2 && words[1] == "alt", let w = words.first, w.utf8.count <= 2, w.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }) || w.utf8.count == 1 else { return nil }
        // In Arabic a zero is a dot, a small one in the font.
        if zero == 0x660, w == "0" { return SymbolSketch(Array("O 50 50 16 f".utf8), weight: stem) }
        // By themselves in a shape they are bolder.
        let stem = tongue == nil ? max(-0.4, min(0.62, weight + 0.28)) : stem
        // Two stand closer, a letter and a number higher too.
        let two = w.utf8.count > 1, key = two && w.utf8.first! > 57
        var s = SymbolSketch(Array("T\(w.uppercased()) 50 50 \(key ? 100 : two ? 74 : zero == 0x660 ? 84 : 82) f".utf8), weight: two ? min(0.62, stem + (key ? 0.3 : 0.06)) : stem, zero: zero)
        if two { s.squeeze(key ? 0.5 : 0.82) }
        return s
    }

    /// What stands for a name that has no drawing: a frame of its size.
    static func neutral(_ box: CGRect, _ line: CGFloat, full: Bool) -> [SymbolPiece] {
        let p = CGMutablePath(), r = 0.22 * min(box.width, box.height)
        p.addSmoothRect(box.insetBy(dx: line / 2, dy: line / 2), radii: [r, r, r, r])
        return [SymbolPiece(path: p, line: line, filled: full)]
    }

    // MARK: Around it

    /// Something in something else: the longest end of the name that is a shape, or whose drawing says where others go.
    private func ring(_ words: [Substring], _ box: CGRect, _ depth: Int) -> [SymbolPiece]? {
        var words = words, full = false
        if words.last == "fill" { words.removeLast(); full = true }
        guard words.count > 1 else { return nil }
        for i in 1..<words.count {
            let shape = words[i...].joined(separator: "."), simple = i == words.count - 1 && Self.around.contains(words[i])
            guard simple || shape == "rectangle.portrait" || drawn(shape)?.inside != nil else { continue }
            guard !["on", "and", "in", "below"].contains(words[i - 1]) else { return nil }
            // What lies in a shape is full where there is such a one.
            let bare = words[..<i].joined(separator: "."), solid = Symbol.isKnown(bare + ".fill") ? bare + ".fill" : bare
            guard let outside = pieces(full ? shape + ".fill" : shape, in: box, depth: depth + 1) else { continue }
            // How large it is in there: smaller than by itself, and never at the edge.
            let letter = bare.utf8.count == 1 ? letters(words[..<i].map { $0 }) : nil, sign = letter == nil ? drawn(solid)?.sign ?? drawn(bare)?.sign : nil, name = sign?.isOpen == true ? bare : solid
            let own = letter.map { CGSize(width: $0.natural.width * per, height: $0.natural.height * per) } ?? ink(name)
            var at = CGPoint(x: box.midX, y: box.midY), k: CGSize
            func even(_ most: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGSize { let k = min(most, w / max(0.01, own.width), h / max(0.01, own.height)); return CGSize(width: k, height: k) }
            if let h = drawn(shape)?.hole(in: box) {
                at = CGPoint(x: h.midX, y: h.midY)
                k = even(0.62, h.width, h.height)
            } else if let sign, shape == "circle" || shape == "square" {
                at.y += sign.down * 100 * per
                k = sign.size
            } else {
                let room: (CGFloat, CGFloat, CGFloat) = switch shape { case "triangle": (0.36, 0.5, 0.1); case "diamond": (0.5, 0.5, 0); case "shield": (0.56, 0.5, -0.03); case "capsule": (0.7, 0.55, 0); default: (0.6, 0.58, 0) }
                at.y += box.height * room.2
                k = even(sign?.size.width ?? 0.57, box.width * room.0, box.height * room.1)
            }
            let s = CGSize(width: own.width * k.width, height: own.height * k.height)
            let small = CGRect(x: at.x - s.width / 2, y: at.y - s.height / 2, width: s.width, height: s.height)
            // What is in it has lines that are a little thinner.
            let inner = SymbolMaker(line: line * (sign?.line ?? 0.87), per: per, weight: weight, tongue: tongue)
            guard let inside = letter?.pieces(in: small, line: inner.line, { _, _ in nil }) ?? inner.pieces(name, in: small, depth: depth + 1) else { continue }
            // A full shape is further back than a line around it, and seen again where something is taken out of what is in it.
            return Self.flat(outside, full ? 2 : 1) + Self.flat(inside, 0).flatMap { p in
                var p = p
                // The lines that are taken out of it get thinner as it gets smaller.
                if p.cut == .always, !p.filled { p.line *= min(1, max(0.5, k.width / (sign?.line ?? 0.87))) }
                guard full else { return [p] }
                if p.cut == .no { p.cut = .alone; return [p] }
                var back = p
                (back.cut, back.rank) = (.no, 2)
                return [p, back]
            }
        }
        return nil
    }

    // MARK: Filled

    /// What is closed is filled, and what was drawn in it is taken out; painted in colours it stands in front of a body that is further back than a line.
    static func filled(_ all: [SymbolPiece], _ line: CGFloat) -> [SymbolPiece] {
        var out: [SymbolPiece] = [], bodies: [(box: CGRect, at: Int)] = []
        for p in all.flatMap(apart) {
            var p = p
            // A line may go from side to side, and what is closed is a body of its own where it is as large.
            let b = p.box, d = p.filled || p.path.isClosed ? line * 0.4 : -line * 0.1
            if p.cut == .no, let body = bodies.first(where: { $0.box.insetBy(dx: d, dy: d).contains(b) }) {
                if !p.filled { p.line *= 0.9 }
                // What is of one colour has a hole in any way of painting.
                if out[body.at].rank > 0 { (out[body.at].rank, p.rank, p.cut) = (2, 0, .alone) } else { p.cut = .always }
            } else if p.cut == .no, !p.filled, p.path.isClosed { p.filled = true; bodies.append((b, out.count)) }
            out.append(p)
        }
        return out
    }

    /// Each of a stroked drawing's outlines by itself where some are closed, and those first.
    private static func apart(_ p: SymbolPiece) -> [SymbolPiece] {
        let steps = p.path.steps
        guard p.cut == .no, !p.filled, let first = steps.firstIndex(of: .close), first < steps.count - 1 else { return [p] }
        var closed: [SymbolPiece] = [], open = closed, path = CGMutablePath()
        func end() {
            guard path.steps.count > 1 else { return }
            var q = p
            q.path = path
            if path.isClosed { closed.append(q) } else { open.append(q) }
            path = CGMutablePath()
        }
        for s in steps {
            switch s {
            case .move(let a): end(); path.move(to: a)
            case .line(let a): path.addLine(to: a)
            case .quad(let a, let c): path.addQuadCurve(to: a, control: c)
            case .curve(let c, let d, let a): path.addCurve(to: a, control1: c, control2: d)
            case .close: path.closeSubpath()
            }
        }
        end()
        return closed + open
    }

    // MARK: A stroke through it

    private func slashed(_ name: String, _ bare: String, _ box: CGRect, _ all: CGRect, _ depth: Int) -> [SymbolPiece]? {
        // What is below is as large as by itself, in the middle; where the stroke is longer it goes past it.
        let s = ink(bare), w = min(s.width, all.width), h = min(s.height, all.height), b = CGRect(x: all.midX - w / 2, y: all.midY - h / 2, width: w, height: h)
        guard let below = pieces(bare, in: covered(bare, b), depth: depth + 1) else { return nil }
        let long = max(b.width, b.height) * 0.47, r = min(long, min(box.width, box.height) / 2 - line / 2)
        let p = CGMutablePath(), cut = CGMutablePath(), d = line * 1.15
        p.move(to: CGPoint(x: box.midX - r, y: box.midY - r)); p.addLine(to: CGPoint(x: box.midX + r, y: box.midY + r))
        cut.move(to: CGPoint(x: box.midX - r + d * 0.7, y: box.midY - r - d * 0.7)); cut.addLine(to: CGPoint(x: box.midX + r + d * 0.7, y: box.midY + r - d * 0.7))
        return Self.flat(below, 1) + [SymbolPiece(path: p, line: line + 2 * gap, filled: false, cut: .always), SymbolPiece(path: p, line: line, filled: false)]
    }

    // MARK: A badge

    /// Where a badge is that isn't at the bottom to the right, by what it is on, and how far it is from there, in hundredths of the letters' size.
    private static let corners: [Substring: (left: Bool, top: Bool, dx: CGFloat, dy: CGFloat)] = {
        var all: [Substring: (left: Bool, top: Bool, dx: CGFloat, dy: CGFloat)] = [:]
        for (names, left, top) in [
            ("bag cube document externaldrive gauge gauge.medium gauge.with.dots.needle.bottom.50percent inset.filled.center.rectangle inset.filled.leadingthird.rectangle inset.filled.rightthird.rectangle interface.window macwindow pencil.tip.crop.circle person.crop person.crop.circle person.crop.rectangle phone rectangle rectangle.center.inset.filled rectangle.portrait rectangle.stack square video waveform.path:0:7", true, false),
            ("airplay.audio airplay.video apple.intelligence at box.truck bubble.left.and.heart.bubble.right car.top.radiowaves.rear.right car.window.left lasso macmini.gen2 pointer.arrow.click text text.line.2.summary truck.box", true, true),
            ("appletv arrow.down.circle batteryblock.stack bell:5:0 car car.window.right cart character.textbox ellipsis.circle engine.combustion:0:6 fan folder heart info.circle lightbulb.min:0:8 macmini macmini.gen3 macpro.gen1 macpro.gen3 macpro.gen3.server macstudio message nosign recordingtape repeat speaker:0:18 square.grid.3x1.folder steeringwheel text.bubble thermometer.variable tire tray:11:0 vision.pro widget.extralarge widget.large widget.medium widget.small", false, true),
            ("mic:0:18 microphone:0:18 blood.pressure.cuff:0:10", false, false)] {
            for w in names.split(separator: " ") { let p = w.split(separator: ":"); all[p[0]] = (left, top, p.count > 1 ? CGFloat(Int(p[1])!) : 0, p.count > 2 ? CGFloat(Int(p[2])!) : 0) }
        }
        return all
    }()
    private func badge(_ base: String, _ mark: String, _ box: CGRect, _ all: CGRect, _ depth: Int) -> [SymbolPiece]? {
        var base = base, mark = mark
        if mark == "fill" { base += ".fill"; mark = "" } else if mark.hasSuffix(".fill"), !base.hasSuffix(".fill"), Symbol.isKnown(base + ".fill") { base += ".fill"; mark = String(mark.dropLast(5)) } else if mark.hasSuffix(".fill"), !Symbol.isKnown(mark) { mark = String(mark.dropLast(5)) }
        // What these are called where they stand by themselves
        mark = ["shield.checkmark": "checkmark.shield", "shield.exclamationmark": "exclamationmark.shield", "shield.half.filled": "shield.lefthalf.filled", "shield.leadinghalf": "shield.lefthalf.filled", "shield.trailinghalf": "shield.righthalf.filled", "person.crop": "person.crop.circle"][mark] ?? mark
        let plain = Symbol(base).plain, bare = plain.hasSuffix(".fill") ? plain.dropLast(5) : plain[...]
        var it = Self.corners[bare] ?? (false, mark.isEmpty, 0, 0)
        // More is free at the side where it is.
        let x = (box.minX - all.minX) - (all.maxX - box.maxX), y = (box.minY - all.minY) - (all.maxY - box.maxY)
        if abs(x) > gap * 0.4 { it.left = x > 0 }
        if abs(y) > gap * 0.4 { it.top = y > 0 }
        let s = ink(base), w = min(s.width, all.width), h = min(s.height, all.height), u = 100 * per
        let b = CGRect(x: it.left ? all.maxX - w : all.minX, y: it.top ? all.maxY - h : all.minY, width: w, height: h)
        guard let below = pieces(base, in: covered(base, b), depth: depth + 1) else { return nil }
        // A disc is half as large as a letter, and a third where there is nothing in it.
        let r = min((mark.isEmpty ? 0.17 : 0.248) * u, box.width * 0.3), dx = r + it.dx * per, dy = r + it.dy * per
        let c = CGPoint(x: it.left ? box.minX + dx : box.maxX - dx, y: it.top ? box.minY + dy : box.maxY - dy)
        let disc = CGPath(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r), transform: nil)
        var out = Self.flat(below, 1)
        out.append(SymbolPiece(path: disc, line: 2 * gap, filled: true, cut: .always))
        if mark.isEmpty { return out + [SymbolPiece(path: disc, line: 0, filled: true)] }
        // A sign is cut out of a disc, as are the hands of a clock; what is more than a sign stands by itself, and is full if there is such a one.
        let m = ink(mark), k = r * (mark == "clock" ? 2 : mark == "plus" || mark == "minus" ? 1.21 : mark == "exclamationmark.triangle" ? 1.16 : 1.07) / max(0.01, max(m.width, m.height)), signs: Set<String> = ["plus", "minus", "xmark", "checkmark", "exclamationmark", "questionmark", "ellipsis", "pause", "play", "clock", "star", "airplane", "gauge.with.needle", "a", "automatic"]
        let small = CGRect(x: c.x - m.width * k / 2, y: c.y - m.height * k / 2, width: m.width * k, height: m.height * k)
        if signs.contains(mark) || ["up", "down", "left", "right", "forward", "backward"].contains(where: { mark == "arrow." + $0 || mark == "chevron." + $0 }) || mark == "arrow.up.right" {
            out.append(SymbolPiece(path: disc, line: 0, filled: true))
            // Its lines are thinner, and a question mark has a curve that would close in such a small one.
            let inner = SymbolMaker(line: mark == "questionmark" ? min(line, r * 0.2) : mark == "clock" ? line : line * 0.74, per: per, weight: weight, tongue: tongue)
            return out + (inner.pieces(mark == "automatic" ? "a" : mark, in: small, depth: depth + 1) ?? []).filter { mark != "clock" || !$0.path.isClosed }.map { p in var p = p; p.cut = .sign; return p }
        }
        let g = CGRect(x: c.x - m.width * k * 0.95, y: c.y - m.height * k * 0.95, width: m.width * k * 1.9, height: m.height * k * 1.9)
        return out + Self.flat((Symbol.isKnown(mark + ".fill") ? pieces(mark + ".fill", in: g, depth: depth + 1) : nil) ?? pieces(mark, in: g, depth: depth + 1) ?? [SymbolPiece(path: disc, line: 0, filled: true)], 0).map { p in var p = p; if p.cut == .always { p.cut = .sign }; return p }
    }

    /// Where the parts that were put together don't fill the box, or go past it, they do so now; but what is round stays so. Of what is cut out of it nothing is known.
    static func fitted(_ all: [SymbolPiece], _ box: CGRect) -> [SymbolPiece] {
        guard !all.contains(where: { $0.cut == .always && $0.counts }) else { return all }
        var all = all
        for _ in 0..<2 {
            let r = all.reduce(CGRect.null) { $1.cut == .always || $1.path.isEmpty ? $0 : $0.union($1.path.boundingBoxOfPath.insetBy(dx: -$1.line / 2, dy: -$1.line / 2)) }
            guard r.width > 0, r.height > 0, max(abs(r.minX - box.minX), abs(r.maxX - box.maxX)) > box.width * 0.03 || max(abs(r.minY - box.minY), abs(r.maxY - box.maxY)) > box.height * 0.03 else { return all }
            var x = box.width / r.width, y = box.height / r.height
            // By little, or a narrow one by its width.
            if max(abs(box.width - r.width), abs(box.height - r.height)) > 0.14 * max(box.width, box.height) {
                x = min(x, y); y = x
                if x > 0.97 { return all }
            }
            var t = CGAffineTransform(a: x, b: 0, c: 0, d: y, tx: box.midX - r.midX * x, ty: box.midY - r.midY * y)
            for i in all.indices { if let p = all[i].path.copy(using: &t) { all[i].path = p }; if let r = all[i].reads { all[i].reads = (r.mid * x + t.tx, r.tick) } }
        }
        return all
    }

    // MARK: Its ranks

    /// The ranks that Apple's has, as far as ours came out with others: `has` is a letter for each, with a point for one that isn't there, and after
    /// them one for a sign in something full that has a colour where there are several.
    static func suited(_ all: [SymbolPiece], _ line: CGFloat, _ has: [UInt8]) -> [SymbolPiece] {
        guard has.count == 4 else { return all }
        let there = has.map { $0 != UInt8(ascii: ".") }, ours = Set(all.filter { $0.cut != .always && $0.cut != .sign }.map(\.rank))
        if there[0], !there[1], !there[2] { return ours == [0] && !there[3] ? all : holed(ours == [0] ? all : flat(all, 0), line) { there[3] ? $1.cut = .sign : () } }
        var out = all
        if there[0], !there[1], there[2], ours != [0, 2] {
            if ours.contains(1) { for i in out.indices where out[i].rank == 1 { out[i].rank = 2 } } else if !ours.contains(2) { out = holed(all, line) { $0.rank = 2; $1.cut = .alone } }
        } else if !there[2], ours.contains(2) {
            for i in out.indices where out[i].rank == 2 { out[i].rank = 1 }
        }
        return there[3] && !out.contains { $0.cut == .sign } ? holed(out, line) { if $0.rank == 0 { $1.cut = .sign } } : out
    }
    /// Does something with what is taken out of the middle of something full, and not for a gap around what comes after.
    private static func holed(_ all: [SymbolPiece], _ line: CGFloat, _ what: (inout SymbolPiece, inout SymbolPiece) -> Void) -> [SymbolPiece] {
        var out = all
        for i in all.indices where all[i].cut == .always {
            let b = all[i].box
            guard let j = all[..<i].lastIndex(where: { $0.cut == .no && $0.filled && $0.box.insetBy(dx: line * 0.2, dy: line * 0.2).contains(b) }),
                  !all[(i + 1)...].contains(where: { $0.cut != .always && b.contains($0.box) && $0.box.insetBy(dx: -1.6 * line, dy: -1.6 * line).contains(b) }) else { continue }
            var body = out[j]
            what(&body, &out[i])
            out[j] = body
        }
        return out
    }

    // MARK: Two beside or behind each other

    /// `a.on.b` is b behind, to the left and above; `a.and.b` are beside each other, or above each other where the box is high. Where that would make
    /// them small, b is at a's corner: the one below to the right, unless more is free at the other side.
    private func pair(_ name: String, _ box: CGRect, _ all: CGRect, _ depth: Int) -> [SymbolPiece]? {
        let full = name.hasSuffix(".fill")
        for (word, behind) in [(".on.", true), (".and.", false)] {
            guard let r = name.range(of: word) else { continue }
            var a = String(name[..<r.lowerBound]), b = String(name[r.upperBound...])
            if full, !a.hasSuffix(".fill"), Symbol.isKnown(a + ".fill") { a += ".fill" }
            if !Symbol.isKnown(b), full { b = String(b.dropLast(5)) }
            guard Symbol.isKnown(a), Symbol.isKnown(b) else { continue }
            let p = ink(a), q = ink(b)
            if behind {
                // As large as leaves a step of a quarter between them.
                let k = min(1, box.width * 0.8 / p.width, box.height * 0.8 / p.height), l = min(1, box.width * 0.8 / q.width, box.height * 0.8 / q.height)
                let front = CGRect(x: box.maxX - p.width * k, y: box.maxY - p.height * k, width: p.width * k, height: p.height * k)
                guard let under = pieces(b, in: CGRect(x: box.minX, y: box.minY, width: q.width * l, height: q.height * l), depth: depth + 1), let over = pieces(a, in: front, depth: depth + 1) else { return nil }
                return Self.flat(under, 1) + Self.rim(over, line) + Self.flat(over, 0)
            }
            let beside = (p.width + q.width) / max(p.height, q.height) < box.width / box.height * 2.4, gap = line * 1.1
            let k = beside ? (box.width - gap) / (p.width + q.width) : (box.height - gap) / (p.height + q.height)
            if k < 0.72, p.width < all.width * 1.1, p.height < all.height * 1.1 {
                let w = min(p.width, all.width), h = min(p.height, all.height), left = box.minX - all.minX > all.maxX - box.maxX + gap / 2, top = box.minY - all.minY > all.maxY - box.maxY + gap / 2
                let s = min(0.8, box.width * 0.58 / q.width, box.height * 0.58 / q.height), size = CGSize(width: q.width * s, height: q.height * s)
                let first = CGRect(x: left ? all.maxX - w : all.minX, y: top ? all.maxY - h : all.minY, width: w, height: h)
                guard let under = pieces(a, in: covered(a, first), depth: depth + 1), let over = pieces(b, in: CGRect(origin: CGPoint(x: left ? box.minX : box.maxX - size.width, y: top ? box.minY : box.maxY - size.height), size: size), depth: depth + 1) else { return nil }
                return Self.flat(under, 1) + Self.rim(over, gap * 1.2) + Self.flat(over, 0)
            }
            let one = CGSize(width: min(box.width, p.width * k), height: min(box.height, p.height * k)), two = CGSize(width: min(box.width, q.width * k), height: min(box.height, q.height * k))
            let first = beside ? CGRect(x: box.minX, y: box.midY - one.height / 2, width: one.width, height: one.height) : CGRect(x: box.midX - one.width / 2, y: box.minY, width: one.width, height: one.height)
            let second = beside ? CGRect(x: box.maxX - two.width, y: box.midY - two.height / 2, width: two.width, height: two.height) : CGRect(x: box.midX - two.width / 2, y: box.maxY - two.height, width: two.width, height: two.height)
            guard let x = pieces(a, in: first, depth: depth + 1), let y = pieces(b, in: second, depth: depth + 1) else { return nil }
            return Self.flat(x, 0) + Self.flat(y, 1)
        }
        return nil
    }
    /// `shape.lefthalf.filled` is full to one side, and `inset.filled.shape` has a full one in it.
    private func halved(_ words: [Substring], _ box: CGRect, _ depth: Int) -> [SymbolPiece]? {
        if words.starts(with: ["inset", "filled"]), words.count > 2 {
            let shape = words[2...].joined(separator: "."), d = line * 2.2
            guard let around = pieces(shape, in: box, depth: depth + 1), let first = around.first, first.path.isClosed, let inner = pieces(shape, in: box.insetBy(dx: d, dy: d), depth: depth + 1)?.first else { return nil }
            return Self.flat(around, 1) + [SymbolPiece(path: inner.path, line: 0, filled: true)]
        }
        guard words.count > 2, words.last == "filled", let side = words.dropLast().last, side.hasSuffix("half") else { return nil }
        let rest: (CGFloat, CGFloat, CGFloat, CGFloat)
        switch side.dropLast(4) { case "left", "leading": rest = (0.5, 0, 0.5, 1); case "right", "trailing": rest = (0, 0, 0.5, 1); case "top": rest = (0, 0.5, 1, 0.5); case "bottom": rest = (0, 0, 1, 0.5); default: return nil }
        guard let around = pieces(words.dropLast(2).joined(separator: "."), in: box, depth: depth + 1), let first = around.first, first.path.isClosed else { return nil }
        let other = CGPath(rect: CGRect(x: box.minX + box.width * rest.0, y: box.minY + box.height * rest.1, width: box.width * rest.2, height: box.height * rest.3), transform: nil)
        return [SymbolPiece(path: first.path, line: 0, filled: true), SymbolPiece(path: other, line: 0, filled: true, cut: .always)] + around
    }
    /// Two names one after the other, where nothing says how they are to each other: the second is smaller, in the room that the first leaves, above it or at its right.
    private func neighbours(_ words: [Substring], _ box: CGRect, _ depth: Int) -> [SymbolPiece]? {
        guard depth < 3 else { return nil }
        let full = words.last == "fill", words = full ? words.dropLast() : words[...]
        for k in stride(from: words.count - 1, to: 0, by: -1) {
            let a = words[..<k].joined(separator: "."), rest = words[k...], b = (["and", "with"].contains(rest.first) ? rest.dropFirst() : rest).joined(separator: ".")
            guard !b.isEmpty, Symbol.isKnown(a) || drawn(a) != nil, Symbol.isKnown(b) else { continue }
            let p = ink(a), q = ink(b), gap = line * 1.5, free = CGSize(width: box.width - p.width - gap, height: box.height - p.height - gap)
            let beside = free.width > free.height
            guard max(free.width, free.height) > 0.12 * min(box.width, box.height) else { continue }
            let room = beside ? CGRect(x: box.maxX - free.width, y: box.minY, width: free.width, height: box.height) : CGRect(x: box.minX, y: box.minY, width: box.width, height: free.height)
            let s = min(room.width / q.width, room.height / q.height, 1), at = CGRect(x: room.midX - q.width * s / 2, y: room.midY - q.height * s / 2, width: q.width * s, height: q.height * s)
            let own = beside ? CGRect(x: box.minX, y: box.midY - min(p.height, box.height) / 2, width: p.width, height: min(p.height, box.height)) : CGRect(x: box.midX - min(p.width, box.width) / 2, y: box.maxY - p.height, width: min(p.width, box.width), height: p.height)
            guard let x = pieces(full ? a + ".fill" : a, in: own, depth: depth + 1), let y = pieces(b, in: at, depth: depth + 1) else { continue }
            return Self.flat(x, 1) + Self.flat(y, 0)
        }
        return nil
    }
    /// For one that has no drawing what its name begins with, as large as that is: a car for what some lamp of a car is called.
    func near(_ name: String, in box: CGRect) -> (String, [SymbolPiece])? {
        var words = name.split(separator: ".")
        let full = words.last == "fill"
        if full { words.removeLast() }
        while words.count > 1 {
            words.removeLast()
            let n = words.joined(separator: ".") + (full ? ".fill" : "")
            guard Symbol.isKnown(n) || drawn(n) != nil else { continue }
            let s = ink(n), k = min(1, box.width / s.width, box.height / s.height)
            if let p = pieces(n, in: CGRect(x: box.midX - s.width * k / 2, y: box.midY - s.height * k / 2, width: s.width * k, height: s.height * k)) { return (n, p) }
        }
        return nil
    }
    /// All of it in one rank: what would stand in front of something full is taken out of it, and what only a colour of its own shows, as a screen, isn't there.
    static func flat(_ all: [SymbolPiece], _ rank: Int) -> [SymbolPiece] {
        all.compactMap { p in
            var p = p
            if p.cut == .alone { if p.rank == 2 { return nil }; p.cut = .always }
            if p.cut == .sign { p.cut = .always }
            (p.rank, p.colour) = (rank, 0)
            return p
        }
    }
    /// What has to go from behind something so that there is a gap around it.
    static func rim(_ all: [SymbolPiece], _ line: CGFloat) -> [SymbolPiece] {
        all.compactMap { p in p.cut == .no ? SymbolPiece(path: p.path, line: p.line + 1.5 * line, filled: p.filled || p.path.isClosed, cut: .always, counts: false) : nil }
    }
}
