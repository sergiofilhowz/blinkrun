import CoreText
import Foundation

/// Where the lines of a German paragraph end, and those of a justified one in any language. The newer layout, labels and SwiftUI don't fill one line after the other
/// there: of all ways to part the whole paragraph they take the one that leaves the least free, and count what it costs to cut words. What each thing costs was
/// measured with a few hundred of Apple's paragraphs of both kinds: nearly all of their lines end where these do.
struct Evened {
    let units: [UInt16], range: Range<Int>, first: CGFloat, rest: CGFloat
    /// Whether what is left free goes to the blanks, which may also be made narrower than they are, so that a word more fits.
    var isJustified = false
    /// Whether words are cut only where they have to, as in centred text, and whether only between the words that one is made of, as in heavy letters.
    let keepsWords: Bool, isHeavy: Bool

    private struct Place { let at: Int, end: Int, cut: CGFloat?, hyphen: CGFloat }
    private static let never: CGFloat = 5, tooWide: CGFloat = 50
    /// For a line, for what it leaves free, and for what the last one does.
    private static let line: CGFloat = -0.1, free: CGFloat = 1.3, short: CGFloat = 0.08

    /// What a line of a justified paragraph costs: one whose blanks get narrower, by how much of their width, and one whose blanks get wider; a word alone in its line, by
    /// what is free beside it for its own width; and the last line, by how much of the room it leaves.
    private static let narrowed: [(CGFloat, CGFloat)] = [(0, 0.77), (0.1, 0.91), (0.2, 1.01)], alone: [(CGFloat, CGFloat)] = [(0, 0.74), (0.6, 0.76), (1, 2.99), (1.5, 5.51), (2, 10.36), (3, 17.34)],
        widened: [(CGFloat, CGFloat)] = [(0, 0.79), (2, 0.94), (4, 1.12), (6, 1.44), (6.5, 2.35), (8, 3.98), (10, 7.21), (12, 14.62), (16, 27.1), (25, 64)], ending: [(CGFloat, CGFloat)] = [(0, 1.27), (0.2, 1.04), (0.5, 0.86), (0.9, 0.47)]
    private static let lastNarrowed: CGFloat = 0.37
    /// How much of its width a blank may lose.
    static let most: CGFloat = 0.2
    private static func cost(_ law: [(CGFloat, CGFloat)], _ x: CGFloat) -> CGFloat {
        guard let i = law.firstIndex(where: { $0.0 >= x }), i > 0 else { let end = x <= law[0].0 ? law[0] : law[law.count - 1], more = max(0, x - end.0); return end.1 + more * more }
        let (a, b) = (law[i - 1], law[i])
        return a.1 + (b.1 - a.1) * (x - a.0) / (b.0 - a.0)
    }
    /// What a justified line costs that is so wide with blanks that take so much of it. Nothing where it can't be as narrow as its room.
    private func cost(_ wide: CGFloat, blanks: CGFloat, room: CGFloat, isLast: Bool) -> CGFloat? {
        let left = room - wide
        if left < 0 { return -left <= blanks * Self.most ? Self.cost(Self.narrowed, -left / blanks) + (isLast ? Self.lastNarrowed : 0) : nil }
        return isLast ? Self.cost(Self.ending, left / room) : blanks > 0 ? Self.cost(Self.widened, left / blanks) : Self.cost(Self.alone, left / max(wide, 0.01))
    }

    private func isLetter(_ i: Int) -> Bool { range.contains(i) && (UnicodeScalar(units[i])?.properties.isAlphabetic ?? true) }
    /// What a hyphen before the unit at `k` costs.
    private func cut(_ k: Int) -> CGFloat {
        if units[k - 1] == 0xAD { return 0.0075 }
        var (from, to) = (k, k)
        while isLetter(from - 1) { from -= 1 }
        while isLetter(to) { to += 1 }
        let before = k - from, behind = to - k
        // Lines that are filled anyway are as good with a word that is cut.
        if isJustified { return before < 3 ? 0.05 : 0.005 }
        let head = String(decoding: units[from..<k], as: UTF16.self).lowercased()
        // What these endings have an "s" behind is a word that another one follows.
        let isBetween = ["ungs", "heits", "keits", "schafts", "ions", "täts", "ings", "fahrts", "rechts"].contains { head.hasSuffix($0) }
        var cost: CGFloat = keepsWords ? 9 : 0.0075
        if !isBetween { cost += isHeavy ? 9 : 0.0165 }
        cost += before < 3 ? Self.never : before == 3 ? 0.002 : before == 4 ? 0.008 : 0
        return cost + (behind < 3 ? Self.never : behind == 3 ? 0.011 : behind == 4 ? 0.005 : 0)
    }
    /// The places where its lines end but the last one, which is there too where its blanks get narrower. Lines are told up to a word that is too wide for any. `pens` is how far each letter is from where the paragraph begins, `may` where lines may end, `cuts` where
    /// with a hyphen, and `hyphen` how much room one takes there.
    func ends(_ pens: [CGFloat], may: (Int) -> Bool, cuts: (Int) -> Bool, hyphen: (Int) -> CGFloat) -> [Int] {
        var places: [Place] = []
        for k in range.dropFirst() {
            let isCut = !may(k) || units[k - 1] == 0xAD
            if isCut, !cuts(k) { continue }
            var end = k
            while end > range.lowerBound, units[end - 1] == 0x20 { end -= 1 }
            places.append(Place(at: k, end: end, cut: isCut ? cut(k) : nil, hyphen: isCut ? hyphen(k) : 0))
        }
        places.append(Place(at: range.upperBound, end: range.upperBound, cut: nil, hyphen: 0))
        let last = places.count - 1
        // How much of the way to each letter is blanks.
        var blanks: [CGFloat] = isJustified ? [0] : []
        if isJustified { for k in range { let i = k - range.lowerBound; blanks.append(blanks[i] + (units[k] == 0x20 ? pens[i + 1] - pens[i] : 0)) } }
        // From the end: what the rest costs from each place, and where the line that begins there ends.
        var costs = [CGFloat](repeating: 0, count: places.count + 1), next = [Int](repeating: last, count: places.count + 1)
        for start in stride(from: last, through: 0, by: -1) {
            let from = start == 0 ? range.lowerBound : places[start - 1].at, room = start == 0 ? first : rest
            var best = CGFloat.infinity
            for i in start...last {
                let p = places[i], wide = pens[p.end - range.lowerBound] - pens[from - range.lowerBound] + p.hyphen, left = max(0, 1 - wide / room)
                let isOver = wide > room
                if isJustified {
                    guard let own = cost(wide, blanks: blanks[p.end - range.lowerBound] - blanks[from - range.lowerBound], room: room, isLast: i == last) else {
                        if best == .infinity { (best, next[start]) = (Self.tooWide + costs[i + 1], i) }
                        if p.cut == nil { break }
                        continue
                    }
                    let cost = own + (p.cut ?? 0) + costs[i + 1]
                    if cost < best { (best, next[start]) = (cost, i) }
                    continue
                }
                if isOver, best < .infinity { if p.cut == nil { break }; continue }
                let cost = Self.line + (i == last ? Self.short * left : Self.free * left * left) + (p.cut ?? 0) + (isOver ? Self.tooWide : 0) + costs[i + 1]
                if cost < best { (best, next[start]) = (cost, i) }
            }
            costs[start] = best
        }
        var found: [Int] = [], at = 0
        func isOver(_ from: Int, _ i: Int) -> Bool { pens[places[i].end - range.lowerBound] - pens[(from == 0 ? range.lowerBound : places[from - 1].at) - range.lowerBound] + places[i].hyphen > (from == 0 ? first : rest) }
        while at <= last, next[at] < last {
            if isJustified, isOver(at, next[at]), costs[at] - costs[next[at] + 1] > Self.tooWide - 1 { return found }
            found.append(places[next[at]].at); at = next[at] + 1
        }
        if isJustified, at <= last, isOver(at, last) { found.append(range.upperBound) }
        return found
    }
}
