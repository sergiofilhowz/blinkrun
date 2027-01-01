@_spi(Modules) import CoreGraphics
import Foundation

// What a page says: its letters in the order that somebody reads them, and the room that each has.

nonisolated final class PDFWords {
    let string: String, text: NSString
    /// For each unit of the string its room on the page and the size of its font; what was put between words has none.
    let boxes: [CGRect], looks: [Int32]
    let lines: [NSRange]
    private(set) var fonts: [(PDFFont, CGFloat, CGColor?)] = []

    /// Letters that were written in one go along one line.
    private struct Piece {
        var letters: [PDFLetter], from: CGFloat, to: CGFloat, foot: CGFloat, size: CGFloat, turn: Int
        var low: CGFloat { foot - size * 0.2 }
        var high: CGFloat { foot + size * 0.8 }
    }
    /// Where something is when the page is turned so that its letters stand: how far along their line, and how high.
    private static func place(_ l: PDFLetter) -> (turn: Int, x: CGFloat, y: CGFloat, size: CGFloat, wide: CGFloat) {
        let w = l.way, long = (w.a * w.a + w.b * w.b).squareRoot(), high = long == 0 ? 0 : abs(w.a * w.d - w.b * w.c) / long
        let turn = Int((atan2(w.b, w.a) * 180 / .pi).rounded()), t = CGFloat(turn) * .pi / 180, (c, s) = turn == 0 ? (1, 0) : (cos(t), sin(t))
        return (turn, w.tx * c + w.ty * s, w.ty * c - w.tx * s, high * l.size, l.wide * long)
    }

    init(_ letters: [PDFLetter]) {
        var pieces: [Piece] = []
        for l in letters {
            let p = Self.place(l)
            if let k = pieces.indices.last, pieces[k].turn == p.turn, abs(pieces[k].foot - p.y) < 0.35 * max(pieces[k].size, p.size), p.x - pieces[k].to < 0.9 * max(pieces[k].size, p.size), p.x - pieces[k].to > -0.5 * pieces[k].size {
                pieces[k].letters.append(l)
                pieces[k].to = max(pieces[k].to, p.x + p.wide)
                if p.size > pieces[k].size { (pieces[k].size, pieces[k].foot) = (p.size, p.y) }
            } else { pieces.append(Piece(letters: [l], from: p.x, to: p.x + p.wide, foot: p.y, size: p.size, turn: p.turn)) }
        }
        pieces.removeAll { $0.letters.allSatisfy { $0.text.allSatisfy(\.isWhitespace) } }
        var s = "", boxes: [CGRect] = [], looks: [Int32] = [], lines: [NSRange] = [], known: [String: Int32] = [:], fonts: [(PDFFont, CGFloat, CGColor?)] = []
        func put(_ t: String, _ r: CGRect, _ look: Int32) { s += t; let n = t.utf16.count; for i in 0..<n { boxes.append(n == 1 || r.isNull ? r : CGRect(x: r.minX + r.width * CGFloat(i) / CGFloat(n), y: r.minY, width: r.width / CGFloat(n), height: r.height)); looks.append(look) } }
        for turn in Set(pieces.map(\.turn)).sorted(by: { (abs($0), $0) < (abs($1), $1) }) {
            for row in Self.rows(pieces.filter { $0.turn == turn }) {
                if !boxes.isEmpty { put("\n", .null, -1) }
                let begin = boxes.count
                var all: [(String, CGRect, Int32, CGFloat, CGFloat, CGFloat)] = []
                for l in row.flatMap(\.letters) {
                    let p = Self.place(l), key = "\(ObjectIdentifier(l.font).hashValue) \(p.size)"
                    let look = known[key] ?? { fonts.append((l.font, p.size, nil)); known[key] = Int32(fonts.count - 1); return Int32(fonts.count - 1) }()
                    all.append((l.text == "\u{a0}" || l.text == "\t" ? " " : l.text, l.box, look, p.x, p.x + p.wide, p.size))
                }
                all.sort { $0.3 < $1.3 }
                // Letters that go the other way lie there as they are seen: each row of them is read from its right end.
                if all.contains(where: { Self.goesLeft($0.0) }) {
                    var i = 0
                    while i < all.count {
                        guard Self.goesLeft(all[i].0) else { i += 1; continue }
                        var j = i, last = i
                        while j + 1 < all.count, Self.goesLeft(all[j + 1].0) || all[j + 1].0 == " " { j += 1; if all[j].0 != " " { last = j } }
                        all[i...last].reverse()
                        i = last + 1
                    }
                }
                var end: (CGFloat, CGFloat)?, space = true
                for a in all {
                    let blank = a.0.allSatisfy(\.isWhitespace)
                    if let e = end, !space, !blank, max(a.3 - e.1, e.0 - a.4) > 0.15 * a.5 { put(" ", .null, a.2); space = true }
                    if blank { if !space { put(" ", a.1, a.2); space = true } } else { put(a.0, a.1, a.2); space = false }
                    end = (a.3, a.4)
                }
                while s.last == " " { s.removeLast(); boxes.removeLast(); looks.removeLast() }
                lines.append(NSRange(location: begin, length: boxes.count - begin))
            }
        }
        (string, text, self.boxes, self.looks, self.lines, self.fonts) = (s, s as NSString, boxes, looks, lines, fonts)
    }
    private static func goesLeft(_ s: String) -> Bool { s.unicodeScalars.contains { (0x590...0x8FF).contains($0.value) && !(0x660...0x669).contains($0.value) || (0xFB1D...0xFDFF).contains($0.value) || (0xFE70...0xFEFC).contains($0.value) } }

    /// Lines from the top down; where a page has columns of running text, one column after the other.
    private static func rows(_ p: [Piece], deep: Int = 0) -> [[Piece]] {
        guard p.count > 1 else { return p.isEmpty ? [] : [p] }
        if deep < 12, p.count > 3 {
            // A way from top to bottom that no letter is in, between words enough on both sides
            let all = p.sorted { $0.from < $1.from }
            var to = all[0].to, best: (CGFloat, CGFloat)?
            for q in all.dropFirst() { if q.from - to > (best.map { $0.1 - $0.0 } ?? 0.8 * q.size) { best = (to, q.from) }; to = max(to, q.to) }
            if let best {
                let (a, b) = (p.filter { $0.from < best.1 }, p.filter { $0.from >= best.1 })
                func runs(_ x: [Piece]) -> Bool { x.count > 1 && x.reduce(0) { $0 + $1.letters.count } >= 18 * x.count }
                if runs(a), runs(b) { return rows(a, deep: deep + 1) + rows(b, deep: deep + 1) }
            }
            // Or a way across, above or below which there may be one
            let down = p.sorted { $0.high > $1.high }
            var low = down[0].low
            var cuts: [(CGFloat, CGFloat)] = []
            for q in down.dropFirst() { if low - q.high > 0.5 * q.size { cuts.append((low - q.high, (low + q.high) / 2)) }; low = min(low, q.low) }
            if let cut = cuts.max(by: { $0.0 < $1.0 }) { return rows(p.filter { $0.low > cut.1 }, deep: deep + 1) + rows(p.filter { $0.low <= cut.1 }, deep: deep + 1) }
        }
        var out: [[Piece]] = []
        for q in p.sorted(by: { $0.foot > $1.foot }) {
            if let k = out.indices.last, let f = out[k].max(by: { $0.size < $1.size }), min(f.high, q.high) - max(f.low, q.low) > 0.5 * min(f.size, q.size) { out[k].append(q) } else { out.append([q]) }
        }
        return out.map { $0.sorted { $0.from < $1.from } }
    }

    func find(_ w: String, _ o: NSString.CompareOptions) -> [NSRange] {
        guard !w.isEmpty else { return [] }
        let all = string.replacingOccurrences(of: "\n", with: " ") as NSString
        var out: [NSRange] = [], at = 0
        while at < all.length {
            let r = all.range(of: w, options: o.subtracting(.backwards), range: NSRange(location: at, length: all.length - at))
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
