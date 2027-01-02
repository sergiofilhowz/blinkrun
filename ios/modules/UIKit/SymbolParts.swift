import CoreGraphics
import CoreText

// How a symbol of our own is put together: a drawing is a line of packages/ios/symbols/drawings.txt, and a name that has none is taken apart,
// `folder.badge.plus.fill` into a folder, a plus and a disc below it.
//
// A drawing is in any unit, x to the right and y down: it is stretched until what it paints fills the box that Apple's ink takes.
//   M x y  L x y  H x  V y  Q x y x y  C x y x y x y  Z   a path, as in SVG; more numbers go on with the same letter
//   O x y r   E x y rx ry   R x y w h r                   a circle, an oval, a rectangle with round corners
//   A x y r from to                                       a part of a circle, in degrees, clockwise from the right
//   Ttext x y h                                           letters, by their middle and how high a capital is
//   Utext x y h                                           the same in thin lines, as signs of money have them
// and what becomes of it:
//   s, t, w k     stroked: as thick as the weight says, four fifths of that, k times that
//   f, g r        filled; filled and grown by half of r all around, with round corners
//   x, y, z k     taken out of what is there: filled, stroked four fifths thick, stroked k times
//   i, j, k k     like these where there is one colour, otherwise painted as what stands in front
//   h             taken out together with a rim around it, and there still to be painted
//   @name x y w h another drawing in this box;  x@name  taken out,  h@name  with a rim around it,  i@name  as by `i`
//   #n, #nc       what follows is of the n-th rank, and of the colour c where a symbol has its own
//   #0            what follows are other drawings that keep their ranks
//   %k/n          what follows is the k-th of n steps of a variable value
//   ~             what follows goes past the box and doesn't count for it
//   $ x y w h     where another symbol goes, if the name begins with one: `plus.folder`
//   & k l d       what it is in something else, as in `star.circle`: k hundredths as large as by itself, with lines l hundredths as thick as those
//                 around it, and d hundredths of the letters' size below the middle; with a fourth number, so many hundredths as high. Where k is
//                 negative it is in there as it is by itself, and not the full one that there is too

/// One thing that is painted, or taken out of what is there, where it is on the screen.
nonisolated struct SymbolPiece {
    /// Whether it is taken out of what is there: never, always, where there is one colour, or where it has no colours of its own.
    enum Cut { case no, always, alone, sign }
    var path: CGPath
    /// How thick its line is; 0 where it is only filled.
    var line: CGFloat, filled: Bool, cut = Cut.no, rank = 0, colour: UInt8 = 0, counts = true
    /// What is read, or is a tick, and the middle that it is turned over about where all else is: it stays as it was.
    var reads: (mid: CGFloat, tick: Bool)?
    /// It is lit by a variable value above this.
    var from: CGFloat?
    /// A colour that an app's symbol has for it, and how strong it is
    var dye: UIColor?, share: CGFloat = 1
    var box: CGRect { path.boundingBoxOfPath.insetBy(dx: -line / 2, dy: -line / 2) }
}

extension CGPath { nonisolated var isClosed: Bool { steps.last == .close } }

/// Reads a drawing and puts it into a box.
nonisolated struct SymbolSketch {
    /// What is painted, in the drawing's own unit: `line` is in lines of the symbol, `grown` in the unit.
    struct Mark { var path: CGMutablePath, line: CGFloat = 0, grown: CGFloat = 0, filled = false, cut = SymbolPiece.Cut.no, rim = false, rank = 0, colour: UInt8 = 0, step: (at: Int, of: Int)?, counts = true, other: (name: String, box: CGRect)?, reads = false }
    var marks: [Mark] = []
    /// Where something else may be, in parts of the whole.
    var inside: CGRect?
    /// What it is in something else: how large beside what it is by itself, how thick its lines are beside those around it, and how far it is below the middle.
    var sign: (size: CGSize, line: CGFloat, down: CGFloat, isOpen: Bool)?

    /// A line that starts with = is another one, turned by a quarter for each >, seen in a mirror with |.
    static func read(_ name: some StringProtocol, weight: CGFloat, zero: UInt32 = 0, depth: Int = 0) -> SymbolSketch? {
        guard let l = SymbolFacts.drawing(String(name)) else { return nil }
        guard l.first == UInt8(ascii: "="), depth < 4 else { return SymbolSketch(l, weight: weight, zero: zero) }
        let words = l.dropFirst().split(separator: 32)
        guard var s = read(String(decoding: words[0], as: UTF8.self), weight: weight, zero: zero, depth: depth + 1) else { return nil }
        for c in words.dropFirst().joined() { s.turn(c == UInt8(ascii: "|") ? CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 0, ty: 0) : CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 0, ty: 0)) }
        return s
    }
    /// Narrower, and as high.
    mutating func squeeze(_ k: CGFloat) { turn(CGAffineTransform(scaleX: k, y: 1)) }
    private mutating func turn(_ t: CGAffineTransform) {
        for i in marks.indices { let p = CGMutablePath(); p.addPath(marks[i].path, transform: t); marks[i].path = p; if let o = marks[i].other { marks[i].other = (o.name, o.box.applying(t)) } }
        inside = inside?.applying(t)
        sign?.down = 0
    }
    /// Where its digits start, if it writes them as another language does.
    init(_ text: [UInt8], weight: CGFloat, zero: UInt32 = 0) {
        var i = 0, path = CGMutablePath(), now = CGPoint.zero, rank = 0, colour: UInt8 = 0, step: (at: Int, of: Int)?, counts = true, reads = false
        func blanks() { while i < text.count, text[i] == 32 || text[i] == 44 { i += 1 } }
        func isNumber() -> Bool { blanks(); return i < text.count && (text[i] >= 48 && text[i] <= 57 || text[i] == 45 || text[i] == 46) }
        func n() -> CGFloat {
            blanks()
            var minus = false, whole: CGFloat = 0, part: CGFloat = 0
            if i < text.count, text[i] == 45 { minus = true; i += 1 }
            while i < text.count {
                let c = text[i]
                if c >= 48, c <= 57 { if part == 0 { whole = whole * 10 + CGFloat(c - 48) } else { whole += CGFloat(c - 48) * part; part /= 10 } } else if c == 46, part == 0 { part = 0.1 } else { break }
                i += 1
            }
            return minus ? -whole : whole
        }
        func at() -> CGPoint { let x = n(); return CGPoint(x: x, y: n()) }
        func word() -> String { let from = i; while i < text.count, text[i] != 32 { i += 1 }; return String(decoding: text[from..<i], as: UTF8.self) }
        func end(_ line: CGFloat = 0, grown: CGFloat = 0, filled: Bool = false, cut: SymbolPiece.Cut = .no) {
            marks.append(Mark(path: path, line: line, grown: grown, filled: filled, cut: cut, rank: rank, colour: colour, step: step, counts: counts && cut != .always, reads: reads))
            (path, reads) = (CGMutablePath(), false)
        }
        while true {
            blanks()
            guard i < text.count else { break }
            let c = text[i]
            i += 1
            switch c {
            case UInt8(ascii: "M"): now = at(); path.move(to: now); while isNumber() { now = at(); path.addLine(to: now) }
            case UInt8(ascii: "L"): repeat { now = at(); path.addLine(to: now) } while isNumber()
            case UInt8(ascii: "H"): now.x = n(); path.addLine(to: now)
            case UInt8(ascii: "V"): now.y = n(); path.addLine(to: now)
            case UInt8(ascii: "Q"): repeat { let a = at(); now = at(); path.addQuadCurve(to: now, control: a) } while isNumber()
            case UInt8(ascii: "C"): repeat { let a = at(), b = at(); now = at(); path.addCurve(to: now, control1: a, control2: b) } while isNumber()
            case UInt8(ascii: "Z"): path.closeSubpath()
            case UInt8(ascii: "O"): let c = at(), r = n(); path.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            case UInt8(ascii: "E"): let c = at(), r = at(); path.addEllipse(in: CGRect(x: c.x - r.x, y: c.y - r.y, width: 2 * r.x, height: 2 * r.y))
            case UInt8(ascii: "R"): let o = at(), s = at(), r = n(); path.addSmoothRect(CGRect(x: o.x, y: o.y, width: s.x, height: s.y), radii: [r, r, r, r])
            case UInt8(ascii: "A"):
                let c = at(), r = n(), a = n() * .pi / 180, b = n() * .pi / 180
                path.move(to: CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a)))
                path.addArc(center: c, radius: r, startAngle: a, endAngle: b, clockwise: b < a)
            case UInt8(ascii: "T"), UInt8(ascii: "U"):
                var w = word()
                let m = at()
                if zero > 0 { w = String(String.UnicodeScalarView(w.unicodeScalars.map { $0.value >= 48 && $0.value <= 57 ? Unicode.Scalar($0.value - 48 + zero)! : $0 })) }
                Self.letters(w, m, n(), c == UInt8(ascii: "U") ? weight - 0.45 : weight, into: path)
                reads = true
            case UInt8(ascii: "s"): end(1)
            case UInt8(ascii: "t"): end(0.8)
            case UInt8(ascii: "w"): end(n())
            case UInt8(ascii: "f"): end(filled: true)
            case UInt8(ascii: "g"): end(grown: n(), filled: true)
            case UInt8(ascii: "x"), UInt8(ascii: "h"), UInt8(ascii: "i"):
                if i < text.count, text[i] == UInt8(ascii: "@") { i += 1; other(c) } else if c == UInt8(ascii: "h") { let keep = path; end(1, filled: true, cut: .always); marks[marks.count - 1].rim = true; path = CGMutablePath(); path.addPath(keep) } else { end(filled: true, cut: c == UInt8(ascii: "x") ? .always : .alone) }
            case UInt8(ascii: "y"): end(0.8, cut: .always)
            case UInt8(ascii: "z"): end(n(), cut: .always)
            case UInt8(ascii: "j"): end(0.8, cut: .alone)
            case UInt8(ascii: "k"): end(n(), cut: .alone)
            case UInt8(ascii: "@"): other(0)
            case UInt8(ascii: "#"): rank = Int(n()) - 1; colour = 0; if i < text.count, text[i] != 32 { colour = text[i]; i += 1 }
            case UInt8(ascii: "%"): let k = Int(n()); i += 1; step = (k, Int(n()))
            case UInt8(ascii: "~"): counts = false
            case UInt8(ascii: "&"): let k = at(), down = n(); sign = (CGSize(width: abs(k.x) / 100, height: (isNumber() ? n() : abs(k.x)) / 100), k.y / 100, down / 100, k.x < 0)
            case UInt8(ascii: "$"): let o = at(), s = at(); inside = CGRect(x: o.x, y: o.y, width: s.x, height: s.y)
            default: unready("a drawing of a symbol with \(Character(Unicode.Scalar(c)))")
            }
        }
        func other(_ c: UInt8) {
            let name = word(), o = at(), s = at()
            marks.append(Mark(path: CGMutablePath(), cut: c == UInt8(ascii: "x") ? .always : c == UInt8(ascii: "i") ? .alone : .no, rim: c == UInt8(ascii: "h"), rank: rank, colour: colour, step: step, counts: counts && c != UInt8(ascii: "x"), other: (name, CGRect(x: o.x, y: o.y, width: s.x, height: s.y))))
        }
    }
    /// Letters of the system's font, or of the one that has those it hasn't, in the middle of a point, `high` from the foot of a capital to its top. `weight` is how thick their lines are to be, in parts of that.
    private static func letters(_ text: String, _ middle: CGPoint, _ high: CGFloat, _ weight: CGFloat, into path: CGMutablePath) {
        let size: CGFloat = 100, main = UIFont.systemFont(ofSize: size, weight: UIFont.Weight(rawValue: weight)), font = CTFontCreateForString(main, text as CFString, CFRange(location: 0, length: text.utf16.count))
        var units = Array(text.utf16), glyphs = [CGGlyph](repeating: 0, count: units.count), wide = [CGSize](repeating: .zero, count: units.count)
        guard CTFontGetGlyphsForCharacters(font, &units, &glyphs, units.count) else { return }
        let k = high / CTFontGetCapHeight(main), all = CTFontGetAdvancesForGlyphs(font, .horizontal, glyphs, &wide, units.count)
        var x = middle.x - CGFloat(all) * k / 2
        for (g, w) in zip(glyphs, wide) {
            if let p = CTFontCreatePathForGlyph(font, g, nil) { path.addPath(p, transform: CGAffineTransform(a: k, b: 0, c: 0, d: -k, tx: x, ty: middle.y + high / 2)) }
            x += w.width * k
        }
    }

    /// Where a length from `from` to `to` of a drawing goes, so that all it paints fills `low` to `high`.
    private static func fit(_ all: [(from: CGFloat, to: CGFloat, line: CGFloat, grown: CGFloat)], _ low: CGFloat, _ high: CGFloat, _ line: CGFloat) -> (k: CGFloat, off: CGFloat)? {
        guard let a = all.map(\.from).min(), let b = all.map(\.to).max() else { return nil }
        let wide = b - a
        func ends(_ k: CGFloat) -> (CGFloat, CGFloat) { var l = CGFloat.infinity, h = -CGFloat.infinity; for m in all { let e = m.line * line / 2 + m.grown * k / 2; l = min(l, m.from * k - e); h = max(h, m.to * k + e) }; return (l, h) }
        guard wide > 0.01 else { return nil }
        var k = max(0, high - low) / wide
        for _ in 0..<5 { let (l, h) = ends(k); k = max(k * 0.2, k + (high - low - (h - l)) / wide) }
        let (l, h) = ends(k)
        return (k, (low + high - l - h) / 2)
    }
    /// In whole hundredths, as on a phone: the last of three is lit from above 0.67 on.
    private static func above(_ s: (at: Int, of: Int)) -> CGFloat { (CGFloat(s.at - 1) / CGFloat(s.of) * 100).rounded() / 100 }
    /// How large it is in its own unit, a hundredth of the letters' size in most, without the lines' thickness
    var natural: CGSize { let b = marks.filter(\.counts).map { $0.other?.box ?? $0.path.boundingBoxOfPath }.reduce(CGRect.null) { $0.union($1) }; return b.isNull ? .zero : b.size }
    /// Whether there was a letter for everything that it writes.
    var writes: Bool { marks.allSatisfy { $0.other != nil || !$0.path.isEmpty } }
    /// Where something else goes when it fills this box: about right, as lines are left out of it.
    func hole(in box: CGRect) -> CGRect? {
        guard let inside else { return nil }
        let all = marks.filter(\.counts).map { $0.other?.box ?? $0.path.boundingBoxOfPath }.reduce(CGRect.null) { $0.union($1) }
        guard !all.isNull else { return nil }
        let x = box.width / all.width, y = box.height / all.height
        return CGRect(x: box.minX + (inside.minX - all.minX) * x, y: box.minY + (inside.minY - all.minY) * y, width: inside.width * x, height: inside.height * y)
    }
    /// The drawing in a box, with lines this thick.
    func pieces(in box: CGRect, line: CGFloat, _ part: (String, CGRect) -> [SymbolPiece]?) -> [SymbolPiece] {
        var wide: [(from: CGFloat, to: CGFloat, line: CGFloat, grown: CGFloat)] = [], high = wide
        for m in marks where m.counts { let b = m.other?.box ?? m.path.boundingBoxOfPath; if b.isNull || b.isInfinite { continue }; wide.append((b.minX, b.maxX, m.line, m.grown)); high.append((b.minY, b.maxY, m.line, m.grown)) }
        var x = Self.fit(wide, box.minX, box.maxX, line), y = Self.fit(high, box.minY, box.maxY, line)
        // What has no width, or no height, is in the middle.
        if x == nil, let k = y?.k ?? Optional(1) { x = (k, box.midX - (wide.first?.from ?? 0) * k) }
        if y == nil, let k = x?.k { y = (k, box.midY - (high.first?.from ?? 0) * k) }
        // Where lines are nearly as thick as the box is wide, what is full would have no width left: then it goes a little past the box.
        func atLeast(_ f: inout (k: CGFloat, off: CGFloat)?, _ other: CGFloat, _ all: [(from: CGFloat, to: CGFloat, line: CGFloat, grown: CGFloat)], _ middle: CGFloat) {
            guard f!.k < other * 0.7, let a = all.map(\.from).min(), let b = all.map(\.to).max() else { return }
            f = (other * 0.7, middle - (a + b) / 2 * other * 0.7)
        }
        atLeast(&x, y!.k, wide, box.midX)
        atLeast(&y, x!.k, high, box.midY)
        let t = CGAffineTransform(a: x!.k, b: 0, c: 0, d: y!.k, tx: x!.off, ty: y!.off), k = (x!.k + y!.k) / 2
        var out: [SymbolPiece] = []
        for m in marks {
            if let (name, b) = m.other {
                guard var all = part(name, b.applying(t)).map({ m.rank < 0 ? $0 : SymbolMaker.flat($0, m.rank) }) else { continue }
                if m.rim { out += all.compactMap { p in p.cut == .no ? SymbolPiece(path: p.path, line: p.line + 1.5 * line, filled: p.filled, cut: .always, counts: false) : nil } }
                for i in all.indices {
                    if m.cut == .always { all[i].cut = all[i].cut == .no ? .always : .no } else if m.cut == .alone, all[i].cut == .no { all[i].cut = .alone }
                    (all[i].colour, all[i].from) = (m.colour == 0 ? all[i].colour : m.colour, m.step.map(Self.above) ?? all[i].from)
                }
                out += all
                continue
            }
            let p = CGMutablePath()
            p.addPath(m.path, transform: t)
            out.append(SymbolPiece(path: p, line: m.rim ? 2.4 * line : m.line * line + m.grown * k, filled: m.filled, cut: m.cut, rank: m.rank, colour: m.colour, counts: m.counts, reads: m.reads ? (p.boundingBoxOfPath.midX, false) : nil, from: m.step.map(Self.above)))
        }
        return out
    }
}
