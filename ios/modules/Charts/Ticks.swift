import SwiftUI

// Which values an axis has marks for when nobody says: round numbers, and round times of a calendar.

enum Ticks {
    /// Steps are 1, 2 or 5 of a power of ten, or 25, 250 and so on: the one whose marks are nearest in number to those that are wanted, and of two the smaller.
    /// What counts is the marks that there will be: with those around the ends (`outside`), or only those between them.
    static func step(_ a: Double, _ b: Double, about n: Int, least: Double = 0, outside: Bool = false) -> Double {
        let raw = (b - a) / Double(max(1, n))
        guard raw > 0, raw.isFinite else { return max(1, least) }
        let power = pow(10, log10(raw).rounded(.down))
        func count(_ s: Double) -> Int { let (p, q) = ends(s, a, b, (outside, outside)); return Int(q - p) + 1 }
        let all = [0.5, 1, 2, 2.5, 5, 10, 20].map { $0 * power }.filter { s in s >= least && (s >= 10 || abs(s / power - 2.5) > 0.01) }
        return all.min { abs(count($0) - n) < abs(count($1) - n) } ?? least
    }
    private static func ends(_ step: Double, _ a: Double, _ b: Double, _ outside: (Bool, Bool)) -> (Double, Double) { (outside.0 ? (a / step + 1e-9).rounded(.down) : (a / step - 1e-9).rounded(.up), outside.1 ? (b / step - 1e-9).rounded(.up) : (b / step + 1e-9).rounded(.down)) }
    /// The whole multiples of a step that lie from `a` to `b`, or around them.
    static func multiples(_ step: Double, _ a: Double, _ b: Double, outside: (Bool, Bool) = (false, false)) -> [Double] {
        guard step > 0, b >= a else { return [a] }
        let (first, last) = ends(step, a, b, outside)
        guard last >= first, last - first < 10_000 else { return [] }
        return (0...Int(last - first)).map { (first + Double($0)) * step }
    }
    static func numbers(_ a: Double, _ b: Double, about n: Int, least: Double = 0) -> [Double] { multiples(step(a, b, about: n, least: least, outside: true), a, b, outside: (true, true)) }
    /// The powers of ten on both sides of zero, from the first that is larger than what a symmetric scale takes for small.
    static func powers(_ a: Double, _ b: Double, past c: Double, outside: Bool = false) -> [Double] {
        func side(_ far: Double) -> [Double] {
            guard far > 0 else { return [] }
            var out: [Double] = [], p = pow(10, log10(max(c, .leastNormalMagnitude)).rounded(.down) + 1)
            while p <= far * (1 + 1e-9) { out.append(p); p *= 10 }
            if outside, (out.last ?? 0) < far * (1 - 1e-9) { out.append(p) }
            return out
        }
        return side(-a).reversed().map { -$0 } + (a <= 0 && b >= 0 ? [0] : []) + side(b)
    }
    /// How many bins so many values are put into.
    static func bins(_ n: Int) -> Int { max(1, Int((log2(Double(max(1, n))) + 1).rounded(.up))) }

    // MARK: Times

    struct Pace { let part: Calendar.Component, count: Int, seconds: Double }
    static let paces: [Pace] = [
        (.second, 1, 1), (.second, 5, 5), (.second, 15, 15), (.second, 30, 30), (.minute, 1, 60), (.minute, 5, 300), (.minute, 15, 900), (.minute, 30, 1800), (.hour, 1, 3600), (.hour, 3, 10800), (.hour, 6, 21600), (.hour, 12, 43200),
        (.day, 1, 86400), (.day, 2, 172800), (.weekOfYear, 1, 604800), (.weekOfYear, 2, 1_209_600), (.month, 1, 2_629_746), (.month, 2, 5_259_492), (.month, 3, 7_889_238), (.month, 6, 15_778_476),
    ].map { Pace(part: $0.0, count: $0.1, seconds: $0.2) } + [1, 10, 100, 1000].flatMap { ten in [1, 2, 5].map { Pace(part: .year, count: $0 * ten, seconds: Double($0 * ten) * 31_556_952) } }
    /// The one of which so many go into a length, as nearly as can be.
    static func pace(of length: Double, near n: Double) -> Pace { paces.min { abs(length / $0.seconds - n) < abs(length / $1.seconds - n) }! }
    /// As with numbers: as many marks as wanted, or as near to it as can be, and of two paces the smaller.
    static func pace(_ a: Date, _ b: Date, about n: Int, _ c: Calendar) -> Pace {
        let length = b.timeIntervalSince(a), some = paces.filter { length / $0.seconds < Double(4 * n + 8) }
        return some.map { ($0, abs(moments(a, b, $0, c).count - n)) }.min { $0.1 < $1.1 }?.0 ?? paces.last!
    }
    /// Steps go on from the last whole second, hour or month before the first moment, whatever its number is: by three hours from 09:41 they are 12, 15 and 18 o'clock, by six 15 and 21.
    static func moments(_ a: Date, _ b: Date, _ p: Pace, _ c: Calendar, outside: Bool = false) -> [Date] {
        guard let first = c.dateInterval(of: p.part, for: a)?.start else { return [a] }
        var out: [Date] = [], k = 0
        while out.count < 10_000, let at = c.date(byAdding: p.part, value: k * p.count, to: first) {
            if at > b { if outside { out.append(at) }; break }
            if at >= a || outside { out.append(at) }
            k += 1
        }
        return out
    }
    static func moments(_ a: Date, _ b: Date, about n: Int, _ c: Calendar, outside: Bool = false) -> (all: [Date], pace: Pace) { let p = pace(a, b, about: n, c); return (moments(a, b, p, c, outside: outside), p) }
}
