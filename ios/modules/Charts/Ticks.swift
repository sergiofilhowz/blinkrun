import SwiftUI

// Which values an axis has marks for when nobody says: round numbers, and round times of a calendar.

enum Ticks {
    /// Steps are 1, 2 or 5 of a power of ten: the one that gives about as many as are wanted.
    static func step(_ length: Double, about n: Int, least: Double = 0) -> Double {
        let raw = length / Double(max(1, n))
        guard raw > 0, raw.isFinite else { return 1 }
        let power = pow(10, log10(raw).rounded(.down)), part = raw / power
        let k: Double = part >= 50.0.squareRoot() ? 10 : part >= 10.0.squareRoot() ? 5 : part >= 2.0.squareRoot() ? 2 : 1
        return max(least, k * power)
    }
    /// The whole multiples of a step that lie from `a` to `b`, or around them.
    static func multiples(_ step: Double, _ a: Double, _ b: Double, outside: (Bool, Bool) = (false, false)) -> [Double] {
        guard step > 0, b >= a else { return [a] }
        let first = outside.0 ? (a / step + 1e-9).rounded(.down) : (a / step - 1e-9).rounded(.up), last = outside.1 ? (b / step - 1e-9).rounded(.up) : (b / step + 1e-9).rounded(.down)
        guard last >= first, last - first < 10_000 else { return [] }
        // By division where a step is less than one: 3 / 10 is nearer to what is written 0.3 than 3 · 0.1.
        let turned = step < 1 ? (1 / step).rounded() : 0
        return (0...Int(last - first)).map { let k = first + Double($0); return turned > 0 && abs(turned * step - 1) < 1e-9 ? k / turned : k * step }
    }
    static func numbers(_ a: Double, _ b: Double, about n: Int, least: Double = 0, outside: Bool = false) -> [Double] { multiples(step(b - a, about: n, least: least), a, b, outside: (outside, outside)) }
    /// How many bins so many values are put into.
    static func bins(_ n: Int) -> Int { max(1, Int((log2(Double(max(1, n))) + 1).rounded(.up))) }

    // MARK: Times

    struct Pace { let part: Calendar.Component, count: Int, seconds: Double }
    static let paces: [Pace] = [
        (.second, 1, 1), (.second, 5, 5), (.second, 15, 15), (.second, 30, 30), (.minute, 1, 60), (.minute, 5, 300), (.minute, 15, 900), (.minute, 30, 1800), (.hour, 1, 3600), (.hour, 3, 10800), (.hour, 6, 21600), (.hour, 12, 43200),
        (.day, 1, 86400), (.day, 2, 172800), (.weekOfYear, 1, 604800), (.month, 1, 2_629_746), (.month, 3, 7_889_238), (.year, 1, 31_556_952),
    ].map { Pace(part: $0.0, count: $0.1, seconds: $0.2) }
    static func pace(_ length: Double, about n: Int) -> Pace {
        let want = length / Double(max(1, n))
        if want >= 31_556_952 { let k = max(1, step(length / 31_556_952, about: n)); return Pace(part: .year, count: Int(k), seconds: k * 31_556_952) }
        return paces.min { abs(log($0.seconds / want)) < abs(log($1.seconds / want)) }!
    }
    static func moments(_ a: Date, _ b: Date, _ p: Pace, _ c: Calendar, outside: Bool = false) -> [Date] {
        guard var at = floor(a, p, c) else { return [a] }
        var out: [Date] = []
        while out.count < 10_000 {
            if at > b { if outside { out.append(at) }; break }
            if at >= a || outside { out.append(at) }
            guard let next = c.date(byAdding: p.part, value: p.count, to: at), next > at else { break }
            at = next
        }
        return out
    }
    static func moments(_ a: Date, _ b: Date, about n: Int, _ c: Calendar, outside: Bool = false) -> (all: [Date], pace: Pace) { let p = pace(b.timeIntervalSince(a), about: n); return (moments(a, b, p, c, outside: outside), p) }
    /// The last round time at or before this one.
    static func floor(_ d: Date, _ p: Pace, _ c: Calendar) -> Date? {
        guard let start = c.dateInterval(of: p.part, for: d)?.start else { return nil }
        guard p.count > 1 else { return start }
        let of: Calendar.Component, first: Int
        switch p.part {
        case .second: (of, first) = (.minute, 0); case .minute: (of, first) = (.hour, 0); case .hour: (of, first) = (.day, 0); case .month: (of, first) = (.year, 1)
        case .year: let y = c.component(.year, from: d); return c.date(byAdding: .year, value: -(y % p.count), to: start)
        default: (of, first) = (.month, 1)
        }
        _ = of
        return c.date(byAdding: p.part, value: -((c.component(p.part, from: d) - first) % p.count), to: start)
    }
}
