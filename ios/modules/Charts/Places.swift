import SwiftUI

// A scale at work: from a value to its place in the plot, and back.

struct Scale {
    enum Law { case names([Datum], [Datum: Int]), straight, log, power(Double), symmetric(Double) }
    var law: Law, low = 0.0, high = 1.0
    /// Where its first value is, and its last one. Upwards the start is the larger one.
    var start: CGFloat = 0, end: CGFloat = 0
    var isMoment = false, isWhole = false
    /// The step of its marks when its ends are such marks: what is counted then is those around the data, not those of the scale.
    var step_: (about: Int, by: Double)?
    var calendar = Calendar.current
    /// Bars of days that lie are read as names are: the first is at the top.
    var sinks = false

    init(names: [Datum]) { var at: [Datum: Int] = [:]; for (i, n) in names.enumerated() { at[n] = i }; law = .names(names, at) }
    init(_ law: Law, _ low: Double, _ high: Double) { (self.law, self.low, self.high) = (law, low, high) }
    var isNames: Bool { if case .names = law { true } else { false } }
    var isLinear: Bool { if case .straight = law { true } else { false } }
    var names: [Datum] { if case .names(let all, _) = law { all } else { [] } }

    private func bent(_ v: Double) -> Double {
        switch law {
        case .names, .straight: v
        case .log: Foundation.log10(max(v, .leastNonzeroMagnitude))
        case .power(let e): v < 0 ? -pow(-v, e) : pow(v, e)
        case .symmetric(let c): (v < 0 ? -1 : 1) * log1p(abs(v) * c)
        }
    }
    private func unbent(_ v: Double) -> Double {
        switch law {
        case .names, .straight: v
        case .log: pow(10, v)
        case .power(let e): v < 0 ? -pow(-v, 1 / e) : pow(v, 1 / e)
        case .symmetric(let c): (v < 0 ? -1 : 1) * expm1(abs(v)) / c
        }
    }
    func at(_ v: Double) -> CGFloat {
        let a = bent(low), b = bent(high)
        guard a != b else { return (start + end) / 2 }
        return start + CGFloat((bent(v) - a) / (b - a)) * (end - start)
    }
    /// How long the step from one name to the next is.
    var step: CGFloat { if case .names(let all, _) = law { (end - start) / CGFloat(max(1, all.count)) } else { 0 } }
    func at(_ d: Datum) -> CGFloat? {
        if case .names(_, let index) = law { return index[d].map { start + (CGFloat($0) + 0.5) * step } }
        return d.along.map(at)
    }
    func at(_ t: Told) -> CGFloat? { isNames ? at(t.from) : t.middle.map(at) }
    /// From where to where the whole of a value goes: a name's step, a day.
    func band(_ t: Told) -> (CGFloat, CGFloat)? {
        if case .names(_, let index) = law { return index[t.from].map { (start + CGFloat($0) * step, start + CGFloat($0 + 1) * step) } }
        return t.span.map { (at($0.0), at($0.1)) }
    }
    func value(at p: CGFloat) -> Datum? {
        guard start != end else { return nil }
        if case .names(let all, _) = law { guard !all.isEmpty else { return nil }; let i = Int(((p - start) / step).rounded(.down)); return all.indices.contains(i) ? all[i] : nil }
        let a = bent(low), b = bent(high), v = unbent(a + Double((p - start) / (end - start)) * (b - a))
        return isMoment ? .moment(Date(timeIntervalSinceReferenceDate: v)) : .number(v)
    }
}
