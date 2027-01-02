import CoreText
import Foundation

/// Where the lines of a German paragraph end. For this language the newer layout, labels and SwiftUI don't fill one line after the other: of all ways to part the
/// whole paragraph they take the one that leaves the least free, and count what it costs to cut words. What each thing costs was measured with a few hundred of
/// Apple's paragraphs: nearly all of their lines end where these do.
struct Evened {
    let units: [UInt16], range: Range<Int>, first: CGFloat, rest: CGFloat
    /// Whether words are cut only where they have to, as in centred text, and whether only between the words that one is made of, as in heavy letters.
    let keepsWords: Bool, isHeavy: Bool

    private struct Place { let at: Int, end: Int, cut: CGFloat?, hyphen: CGFloat }
    private static let never: CGFloat = 5, tooWide: CGFloat = 50
    /// For a line, for what it leaves free, and for what the last one does.
    private static let line: CGFloat = -0.1, free: CGFloat = 1.3, short: CGFloat = 0.08

    private func isLetter(_ i: Int) -> Bool { range.contains(i) && (UnicodeScalar(units[i])?.properties.isAlphabetic ?? true) }
    /// What a hyphen before the unit at `k` costs.
    private func cut(_ k: Int) -> CGFloat {
        if units[k - 1] == 0xAD { return 0.0075 }
        var (from, to) = (k, k)
        while isLetter(from - 1) { from -= 1 }
        while isLetter(to) { to += 1 }
        let head = String(decoding: units[from..<k], as: UTF16.self).lowercased(), before = k - from, behind = to - k
        // What these endings have an "s" behind is a word that another one follows.
        let isBetween = ["ungs", "heits", "keits", "schafts", "ions", "täts", "ings", "fahrts", "rechts"].contains { head.hasSuffix($0) }
        var cost: CGFloat = keepsWords ? 9 : 0.0075
        if !isBetween { cost += isHeavy ? 9 : 0.0165 }
        cost += before < 3 ? Self.never : before == 3 ? 0.002 : before == 4 ? 0.008 : 0
        return cost + (behind < 3 ? Self.never : behind == 3 ? 0.011 : behind == 4 ? 0.005 : 0)
    }
    /// The places where its lines end but the last one. `pens` is how far each letter is from where the paragraph begins, `may` where lines may end, `cuts` where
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
        // From the end: what the rest costs from each place, and where the line that begins there ends.
        var costs = [CGFloat](repeating: 0, count: places.count + 1), next = [Int](repeating: last, count: places.count + 1)
        for start in stride(from: last, through: 0, by: -1) {
            let from = start == 0 ? range.lowerBound : places[start - 1].at, room = start == 0 ? first : rest
            var best = CGFloat.infinity
            for i in start...last {
                let p = places[i], wide = pens[p.end - range.lowerBound] - pens[from - range.lowerBound] + p.hyphen, left = max(0, 1 - wide / room)
                let isOver = wide > room
                if isOver, best < .infinity { if p.cut == nil { break }; continue }
                let cost = Self.line + (i == last ? Self.short * left : Self.free * left * left) + (p.cut ?? 0) + (isOver ? Self.tooWide : 0) + costs[i + 1]
                if cost < best { (best, next[start]) = (cost, i) }
            }
            costs[start] = best
        }
        var found: [Int] = [], at = 0
        while at <= last, next[at] < last { found.append(places[next[at]].at); at = next[at] + 1 }
        return found
    }
}
