// A style whose text stays the same for a while: it says from which value on there is another.

public protocol DiscreteFormatStyle<FormatInput, FormatOutput>: FormatStyle {
    func discreteInput(before input: FormatInput) -> FormatInput?
    func discreteInput(after input: FormatInput) -> FormatInput?
    func input(before input: FormatInput) -> FormatInput?
    func input(after input: FormatInput) -> FormatInput?
}
extension DiscreteFormatStyle {
    public func input(before x: FormatInput) -> FormatInput? { nil }
    public func input(after x: FormatInput) -> FormatInput? { nil }
}
extension DiscreteFormatStyle where FormatInput: BinaryInteger {
    public func input(before x: FormatInput) -> FormatInput? { x.addingUnlessOver(-1) }
    public func input(after x: FormatInput) -> FormatInput? { x.addingUnlessOver(1) }
}
extension DiscreteFormatStyle where FormatInput: BinaryFloatingPoint {
    public func input(before x: FormatInput) -> FormatInput? { x > -FormatInput.infinity ? x.nextDown : nil }
    public func input(after x: FormatInput) -> FormatInput? { x < FormatInput.infinity ? x.nextUp : nil }
}
extension DiscreteFormatStyle where FormatInput == Date {
    public func input(before x: Date) -> Date? { x.timeIntervalSinceReferenceDate > -.infinity ? Date(timeIntervalSinceReferenceDate: x.timeIntervalSinceReferenceDate.nextDown) : nil }
    public func input(after x: Date) -> Date? { x.timeIntervalSinceReferenceDate < .infinity ? Date(timeIntervalSinceReferenceDate: x.timeIntervalSinceReferenceDate.nextUp) : nil }
}
extension DiscreteFormatStyle where FormatInput == Duration {
    public func input(before x: Duration) -> Duration? { x - Duration(secondsComponent: 0, attosecondsComponent: 1) }
    public func input(after x: Duration) -> Duration? { x + Duration(secondsComponent: 0, attosecondsComponent: 1) }
}
private extension BinaryInteger {
    func addingUnlessOver(_ n: Int) -> Self? { guard let f = self as? any FixedWidthInteger else { return n < 0 ? self - 1 : self + 1 }; func at<T: FixedWidthInteger>(_ x: T) -> Bool { n < 0 ? x == T.min : x == T.max }; return at(f) ? nil : n < 0 ? self - 1 : self + 1 }
}

// MARK: Lengths of time

private extension Duration {
    init(atoms a: Int128) { self.init(secondsComponent: Int64(a / 1_000_000_000_000_000_000), attosecondsComponent: Int64(a % 1_000_000_000_000_000_000)) }
    /// The first length after this one that is rounded to another number of steps, or the last one before it.
    func beyond(_ step: Int128, _ rule: FloatingPointRoundingRule, _ way: Int128) -> Duration {
        func steps(_ v: Int128) -> Int128 { v < 0 ? -Duration.rounded(-v, to: step, rule, minus: true) : Duration.rounded(v, to: step, rule, minus: false) }
        let v = atoms, own = steps(v), from = own * step
        return Duration(atoms: [way, way * (step / 2), way * (step / 2 + 1), way * step, way * (step + 1)].map { from + $0 }.first { ($0 - v) * way > 0 && steps($0) != own } ?? v + way * step)
    }
}
extension Duration.TimeFormatStyle: DiscreteFormatStyle {
    private var step: Int128 { var s: Int128 = pattern.seconds ? 1_000_000_000_000_000_000 : 60_000_000_000_000_000_000; for _ in 0..<(pattern.seconds ? pattern.digits : 0) { s /= 10 }; return s }
    public func discreteInput(before v: Duration) -> Duration? { v.beyond(step, pattern.rounding, -1) }
    public func discreteInput(after v: Duration) -> Duration? { v.beyond(step, pattern.rounding, 1) }
}
extension Duration.UnitsFormatStyle: DiscreteFormatStyle {
    private func beyond(_ v: Duration, _ way: Int128) -> Duration? {
        let (units, _, step) = split(v)
        guard let last = units.last else { return nil }
        let near = v.beyond(step, fractionalPartDisplay.roundingRule, way), all = v.atoms
        // Nearer to nothing, the first of a unit may have been more than half of it in smaller ones: `1m` comes after `59s`.
        guard maximumUnitCount != nil, (all < 0) == (way > 0), all != 0, abs(all) < 2 * last.size, let less = allowedUnits.filter({ $0.size < last.size }).max(by: { $0.size < $1.size }) else { return near }
        return Duration(atoms: way < 0 ? last.size : -last.size).beyond(less.size, fractionalPartDisplay.roundingRule, way)
    }
    public func discreteInput(before v: Duration) -> Duration? { beyond(v, -1) }
    public func discreteInput(after v: Duration) -> Duration? { beyond(v, 1) }
}
extension Duration.TimeFormatStyle.Attributed: DiscreteFormatStyle {
    public func discreteInput(before v: Duration) -> Duration? { style.discreteInput(before: v) }
    public func discreteInput(after v: Duration) -> Duration? { style.discreteInput(after: v) }
}
extension Duration.UnitsFormatStyle.Attributed: DiscreteFormatStyle {
    public func discreteInput(before v: Duration) -> Duration? { style.discreteInput(before: v) }
    public func discreteInput(after v: Duration) -> Duration? { style.discreteInput(after: v) }
}

// MARK: Dates

private extension DatePattern {
    /// Where what the smallest field says began, and where it ends. The day of the year and a zone never do, as an iPhone has them.
    func stay(_ d: Date, _ c: Calendar) -> (from: Date, to: Date?)? {
        var least = 99, digits = 0
        for case let .field(letter, n) in pieces {
            let at = switch letter {
            case UInt8(ascii: "S"): 0
            case UInt8(ascii: "A"): 1
            case UInt8(ascii: "s"): 2
            case UInt8(ascii: "m"): 3
            case UInt8(ascii: "h"), UInt8(ascii: "H"), UInt8(ascii: "k"), UInt8(ascii: "K"), UInt8(ascii: "a"), UInt8(ascii: "b"), UInt8(ascii: "B"): 4
            case UInt8(ascii: "d"), UInt8(ascii: "E"), UInt8(ascii: "e"), UInt8(ascii: "c"), UInt8(ascii: "F"), UInt8(ascii: "g"): 5
            case UInt8(ascii: "w"), UInt8(ascii: "W"): 6
            case UInt8(ascii: "M"), UInt8(ascii: "L"): 7
            case UInt8(ascii: "Q"), UInt8(ascii: "q"): 8
            case UInt8(ascii: "Y"): 9
            case UInt8(ascii: "y"), UInt8(ascii: "u"), UInt8(ascii: "r"), UInt8(ascii: "U"): 10
            case UInt8(ascii: "G"): 11
            default: 99
            }
            if at < least { (least, digits) = (at, at == 1 ? 3 : n) }
        }
        if least == 99 { return nil }
        if least < 3 {
            var parts = 1.0
            if least < 2 { for _ in 0..<min(digits, 9) { parts *= 10 } }
            let n = (d.timeIntervalSinceReferenceDate * parts).rounded(.down)
            return (Date(timeIntervalSinceReferenceDate: n / parts), Date(timeIntervalSinceReferenceDate: (n + 1) / parts))
        }
        let all = c.dateInterval(of: [.minute, .hour, .day, .weekOfYear, .month, .quarter, .yearForWeekOfYear, .year, .era][least - 3], for: d)
        return all.map { ($0.start, least == 11 && $0.duration > 1e11 ? nil : $0.end) }
    }
}
private extension Date { var before: Date { Date(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate.nextDown) } }
extension Date.FormatStyle: DiscreteFormatStyle {
    public func discreteInput(before d: Date) -> Date? { pattern.stay(d, used)?.from.before }
    public func discreteInput(after d: Date) -> Date? { pattern.stay(d, used)?.to }
}
extension Date.FormatStyle.Attributed: DiscreteFormatStyle {
    public func discreteInput(before d: Date) -> Date? { base.discreteInput(before: d) }
    public func discreteInput(after d: Date) -> Date? { base.discreteInput(after: d) }
}
extension Date.ComponentsFormatStyle: DiscreteFormatStyle {
    private func unmeasured() -> Never { unready("from when on a Date.ComponentsFormatStyle says something else") }
    public func discreteInput(before r: Range<Date>) -> Range<Date>? { unmeasured() }
    public func discreteInput(after r: Range<Date>) -> Range<Date>? { unmeasured() }
    public func input(before r: Range<Date>) -> Range<Date>? { unmeasured() }
    public func input(after r: Range<Date>) -> Range<Date>? { unmeasured() }
}
extension Date.VerbatimFormatStyle: DiscreteFormatStyle {
    private func stay(_ d: Date) -> (from: Date, to: Date?)? { var c = calendar; c.timeZone = timeZone; return DatePattern.held(formatPattern).stay(d, c) }
    public func discreteInput(before d: Date) -> Date? { stay(d)?.from.before }
    public func discreteInput(after d: Date) -> Date? { stay(d)?.to }
}
extension Date.VerbatimFormatStyle.Attributed: DiscreteFormatStyle {
    public func discreteInput(before d: Date) -> Date? { base.discreteInput(before: d) }
    public func discreteInput(after d: Date) -> Date? { base.discreteInput(after: d) }
}
extension Date.AnchoredRelativeFormatStyle: DiscreteFormatStyle {
    /// What it counts at a moment
    @_spi(Modules) public func unit(_ d: Date) -> Field? { style.far(anchor, from: whole(d))?.unit }
    /// It only grows with time: so many of a unit, after all there are of the smaller ones.
    private func rank(_ d: Date) -> Int { guard let (n, unit) = style.far(anchor, from: whole(d)) else { return 0 }; return n == 0 ? 0 : -n + (n < 0 ? 1 : -1) * (7 - unit.rawValue) << 50 }
    /// The nearest moment of another text is between one that is twice as far each time, and that before it.
    private func beyond(_ d: Date, _ way: Double) -> Date? {
        let own = rank(d)
        var near = d.timeIntervalSinceReferenceDate, far = near, by = way
        while rank(Date(timeIntervalSinceReferenceDate: far)) == own { near = far; far += by; by *= 2; if abs(by) > 1e12 { return nil } }
        while true {
            let half = near + (far - near) / 2
            if half == near || half == far { return Date(timeIntervalSinceReferenceDate: far) }
            if rank(Date(timeIntervalSinceReferenceDate: half)) == own { near = half } else { far = half }
        }
    }
    public func discreteInput(before d: Date) -> Date? { beyond(d, -1) }
    public func discreteInput(after d: Date) -> Date? { beyond(d, 1) }
}

extension Locale {
    /// `1 year, 3 months`: so many of each unit, from 0 years to 6 seconds, with the marks of what is a number and what a name
    @_spi(Modules) public func spans(_ all: [(unit: Int, n: Int)]) -> AttributedString {
        let l = held, names = ["year", "month", "week", "day", "hour", "minute", "second"]
        let said = all.map { u, n in
            let form = (l.form(l.list("uw" + names[u]), Double(n), digits: 0) ?? "{0}").filled(Duration.number(Int128(n), of: 0, l, least: 1, fraction: 0))
            return u < 2 ? form : form.marked(u - 2)
        }
        return AttributedString(marked: l.joined(said, "luw"), l)
    }
}
