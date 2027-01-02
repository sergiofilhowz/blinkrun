@_spi(Modules) import CoreGraphics
import Foundation

// What a page says: its letters in the order in which the page writes them, and the room that each has.

nonisolated final class PDFWords {
    struct Look { let font: PDFFont, size: CGFloat, ink: CGColor?, rise: CGFloat }
    let string: String, text: NSString
    /// For each unit of the string its room on the page and its look; what was put between words has none.
    let boxes: [CGRect], looks: [Int32], fonts: [Look]
    let lines: [NSRange]
    /// Which letter of the page each unit is of: -1 for what was put between them.
    private let origin: [Int], letters: [PDFLetter]

    /// Letters that were written one after the other along one line
    private struct Row { var letters: [(at: Int, x: CGFloat, to: CGFloat, foot: CGFloat, size: CGFloat)], foot: CGFloat, size: CGFloat, turn: Int }
    /// Where something is when the page is turned so that its letters stand: how far along their line, and how high.
    private static func place(_ l: PDFLetter) -> (turn: Int, x: CGFloat, y: CGFloat, size: CGFloat, wide: CGFloat, stretched: CGFloat) {
        let w = l.way, long = (w.a * w.a + w.b * w.b).squareRoot(), high = long == 0 ? 0 : abs(w.a * w.d - w.b * w.c) / long
        let turn = Int((atan2(w.b, w.a) * 180 / .pi).rounded()), t = CGFloat(turn) * .pi / 180, (c, s) = turn == 0 ? (1, 0) : (cos(t), sin(t))
        return (turn, w.tx * c + w.ty * s, w.ty * c - w.tx * s, high * l.size, l.wide * long, (high + long) / 2 * l.size)
    }

    init(_ letters: [PDFLetter]) {
        var rows: [Row] = [], known: [String: Int32] = [:], fonts: [Look] = []
        for (i, l) in letters.enumerated() {
            let p = Self.place(l), one = (at: i, x: p.x, to: p.x + p.wide, foot: p.y, size: p.size)
            if let k = rows.indices.last, rows[k].turn == p.turn, abs(rows[k].foot - p.y) < 0.35 * max(rows[k].size, p.size) {
                rows[k].letters.append(one)
                if p.size > rows[k].size { (rows[k].size, rows[k].foot) = (p.size, p.y) }
            } else { rows.append(Row(letters: [one], foot: p.y, size: p.size, turn: p.turn)) }
        }
        rows.removeAll { $0.letters.allSatisfy { letters[$0.at].text.allSatisfy(\.isWhitespace) } }
        var s = "", boxes: [CGRect] = [], looks: [Int32] = [], lines: [NSRange] = [], origin: [Int] = []
        /// How high it stands is said from the highest of its line (measured).
        func look(_ l: PDFLetter, _ foot: CGFloat, _ top: CGFloat) -> Int32 {
            let size = (Self.place(l).stretched * 100).rounded() / 100, rise = ((foot - top) * 100).rounded() / 100, key = "\(ObjectIdentifier(l.font).hashValue) \(size) \(rise) \(l.ink?.components ?? [])"
            return known[key] ?? { fonts.append(Look(font: l.font, size: size, ink: l.ink, rise: rise)); known[key] = Int32(fonts.count - 1); return Int32(fonts.count - 1) }()
        }
        func put(_ t: String, _ r: CGRect, _ look: Int32, _ from: Int) { s += t; let n = t.utf16.count; for i in 0..<n { boxes.append(n == 1 || r.isNull ? r : CGRect(x: r.minX + r.width * CGFloat(i) / CGFloat(n), y: r.minY, width: r.width / CGFloat(n), height: r.height)); looks.append(look); origin.append(from) } }
        for row in rows {
            if !boxes.isEmpty { put("\n", .null, -1, -1) }
            let begin = boxes.count, top = row.letters.map(\.foot).max()!
            var all = row.letters.map { l in let t = letters[l.at].text; return (text: t == "\u{a0}" || t == "\t" ? " " : t, l: l) }
            all.sort { $0.l.x < $1.l.x }
            // Letters that go the other way lie there as they are seen: each row of them is read from its right end.
            if all.contains(where: { Self.goesLeft($0.text) }) {
                var i = 0
                while i < all.count {
                    guard Self.goesLeft(all[i].text) else { i += 1; continue }
                    var j = i, last = i
                    while j + 1 < all.count, Self.goesLeft(all[j + 1].text) || all[j + 1].text == " " { j += 1; if all[j].text != " " { last = j } }
                    all[i...last].reverse()
                    i = last + 1
                }
            }
            var end: (CGFloat, CGFloat)?, space = true
            for a in all {
                let blank = a.text.allSatisfy(\.isWhitespace), look = look(letters[a.l.at], a.l.foot, top)
                if let e = end, !space, !blank, max(a.l.x - e.1, e.0 - a.l.to) > 0.2 * a.l.size { put(" ", .null, look, -1); space = true }
                if blank { if !space { put(" ", letters[a.l.at].box, look, a.l.at); space = true } } else { put(a.text, letters[a.l.at].box, look, a.l.at); space = false }
                end = (a.l.x, a.l.to)
            }
            while s.last == " " { s.removeLast(); boxes.removeLast(); looks.removeLast(); origin.removeLast() }
            lines.append(NSRange(location: begin, length: boxes.count - begin))
        }
        (string, text, self.boxes, self.looks, self.lines, self.fonts, self.origin, self.letters) = (s, s as NSString, boxes, looks, lines, fonts, origin, letters)
    }

    /// Who asks for a letter by its number doesn't count the ends of lines, and who is told one neither (measured).
    func place(ofLetter i: Int) -> Int? { guard i >= 0, let n = lines.indices.first(where: { i + $0 < NSMaxRange(lines[$0]) }) else { return nil }; return i + n }
    func letter(at place: Int) -> Int { place - lines.filter { NSMaxRange($0) <= place }.count }
    /// From the middle between one letter's ink and the next's to the next such middle, and as high as its ink.
    private(set) lazy var rooms: [CGRect] = {
        let inks = PDFLetter.inks(letters)
        var out = [CGRect](repeating: .zero, count: boxes.count)
        for l in lines {
            let all = l.location..<NSMaxRange(l)
            if all.contains(where: { origin[$0] >= 0 && (letters[origin[$0]].way.b != 0 || letters[origin[$0]].way.a <= 0) }) { for i in all where !boxes[i].isNull { out[i] = boxes[i] }; continue }
            func ink(_ i: Int) -> CGRect? { origin[i] < 0 ? nil : inks[origin[i]].map { k in let n = letters[origin[i]].text.utf16.count; return n == 1 ? k : CGRect(x: boxes[i].minX, y: k.minY, width: boxes[i].width, height: k.height) } }
            var from: CGFloat = 0, last = CGRect.zero
            for i in all {
                let k = ink(i), foot = origin[i] < 0 ? last.minY : letters[origin[i]].way.ty, own = k ?? CGRect(x: boxes[i].isNull ? last.maxX : boxes[i].minX, y: foot, width: boxes[i].isNull ? 0 : boxes[i].width, height: boxes[i].isNull ? last.height : 0)
                if i == l.location { from = own.minX }
                var to = own.maxX
                if i + 1 < all.upperBound { let next = ink(i + 1)?.minX ?? (boxes[i + 1].isNull ? own.maxX : boxes[i + 1].minX); to = k == nil ? next : (own.maxX + next) / 2 }
                out[i] = CGRect(x: from, y: own.minY, width: to - from, height: own.height)
                (from, last) = (to, own)
            }
        }
        return out
    }()
    private static func goesLeft(_ s: String) -> Bool { s.unicodeScalars.contains { (0x590...0x8FF).contains($0.value) && !(0x660...0x669).contains($0.value) || (0xFB1D...0xFDFF).contains($0.value) || (0xFE70...0xFEFC).contains($0.value) } }

    func find(_ w: String, _ o: NSString.CompareOptions) -> [NSRange] {
        guard !w.isEmpty else { return [] }
        var out: [NSRange] = [], at = 0
        while at < text.length {
            let r = text.range(of: w, options: o.subtracting(.backwards), range: NSRange(location: at, length: text.length - at))
            guard r.location != NSNotFound, r.length > 0 else { break }
            out.append(r)
            at = NSMaxRange(r)
        }
        return out
    }
    func index(at p: CGPoint) -> Int? { boxes.firstIndex { $0.contains(p) } }
    /// The one that is closest, for who draws a finger over the page.
    func nearest(_ p: CGPoint) -> Int? {
        var best: (CGFloat, Int)?
        for (i, b) in boxes.enumerated() where !b.isNull { let dx = max(b.minX - p.x, 0, p.x - b.maxX), dy = max(b.minY - p.y, 0, p.y - b.maxY), d = dx * dx + 9 * dy * dy; if d < best?.0 ?? .infinity { best = (d, i) } }
        return best?.1
    }
    /// Before which letter somebody points: after one whose middle is passed.
    func caret(_ p: CGPoint) -> Int? { nearest(p).map { p.x > boxes[$0].midX ? $0 + 1 : $0 } }
    /// The end of its line goes with what reaches it.
    func whole(_ r: NSRange) -> NSRange { NSMaxRange(r) < text.length && text.character(at: NSMaxRange(r)) == 10 ? NSRange(location: r.location, length: r.length + 1) : r }
    func line(_ i: Int) -> NSRange? { lines.first { NSLocationInRange(i, $0) } }
    func word(_ i: Int) -> NSRange? {
        guard i < text.length, let l = line(i) else { return nil }
        func is_(_ k: Int) -> Int { let c = text.character(at: k); guard let u = UnicodeScalar(c) else { return 1 }; return CharacterSet.whitespacesAndNewlines.contains(u) ? 0 : CharacterSet.alphanumerics.contains(u) || c == 39 || c == 0x2019 ? 1 : 2 }
        let kind = is_(i)
        guard kind == 1 else { return kind == 0 ? nil : NSRange(location: i, length: 1) }
        var (a, b) = (i, i + 1)
        while a > l.location, is_(a - 1) == 1 { a -= 1 }
        while b < NSMaxRange(l), is_(b) == 1 { b += 1 }
        return NSRange(location: a, length: b - a)
    }
    func bounds(_ r: NSRange) -> CGRect { boxes[max(0, r.location)..<min(boxes.count, NSMaxRange(r))].reduce(.null) { $0.union($1) } }
    /// Each line that a range goes through has its own part of it.
    func parts(_ r: NSRange) -> [NSRange] { lines.map { NSIntersectionRange($0, r) }.filter { $0.length > 0 } }
}
