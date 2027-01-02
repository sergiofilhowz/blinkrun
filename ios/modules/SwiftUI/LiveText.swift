// Texts that go with the clock: what they are made of, and when their words are others.

@_spi(Modules) import Foundation

/// Words that are others at another moment
final class Live: Equatable, @unchecked Sendable {
    private let key: AnyHashable
    let say: (Date, Whereabouts) -> AttributedString, next: (Date, Whereabouts) -> Date?
    init<V, F: DiscreteFormatStyle>(_ source: TimeDataSource<V>, _ style: F, _ write: @escaping (F.FormatOutput) -> AttributedString) where F.FormatInput == V {
        func at(_ w: Whereabouts) -> F { style.taken(to: w.locale, w.zone, w.calendar) }
        key = AnyHashable([AnyHashable(source.key), AnyHashable(style)])
        say = { write(at($1).format(source.value($0))) }
        next = { now, w in at(w).discreteInput(after: source.value(now)).flatMap(source.moment) }
    }
    /// What says the same at any time, in the language around it.
    init<F: FormatStyle>(_ v: F.FormatInput, _ style: F) where F.FormatOutput == AttributedString {
        key = AnyHashable([AnyHashable(style.format(v)), AnyHashable(style)])
        say = { style.taken(to: $1.locale, $1.zone, $1.calendar).format(v) }
        next = { _, _ in nil }
    }
    static func == (a: Live, b: Live) -> Bool { a === b || a.key == b.key }
}

/// Where a text gets a value that goes with the clock: the time itself, or how far it is from another.
public struct TimeDataSource<Value>: Sendable {
    fileprivate struct Key: Hashable, Sendable { let kind: Int, date: Date? }
    fileprivate let key: Key, value: @Sendable (Date) -> Value, moment: @Sendable (Value) -> Date?
}
extension TimeDataSource where Value == Date { public static var currentDate: Self { Self(key: .init(kind: 0, date: nil), value: { $0 }, moment: { $0 }) } }
extension TimeDataSource where Value == Duration {
    public static func durationOffset(to d: Date) -> Self { Self(key: .init(kind: 1, date: d), value: { .seconds($0.timeIntervalSince(d)) }, moment: { d.moved(Double($0.components.seconds) + Double($0.components.attoseconds) / 1e18, .up) }) }
}
extension TimeDataSource where Value == Range<Date> {
    public static func dateRange(startingAt d: Date) -> Self { Self(key: .init(kind: 2, date: d), value: { d..<max(d, $0) }, moment: { $0.upperBound }) }
    public static func dateRange(endingAt d: Date) -> Self { Self(key: .init(kind: 3, date: d), value: { min(d, $0)..<d }, moment: { $0.lowerBound }) }
}

extension Text {
    public nonisolated init<V, F: DiscreteFormatStyle>(_ source: TimeDataSource<V>, format: F) where F.FormatInput == V, F.FormatOutput == AttributedString { self.init(.live(Live(source, format) { $0 })) }
    public nonisolated init<V, F: DiscreteFormatStyle>(_ source: TimeDataSource<V>, format: F) where F.FormatInput == V, F.FormatOutput == String { self.init(.live(Live(source, format) { AttributedString($0) })) }
    /// When its words are others, if time alone makes them so.
    nonisolated func changes(after now: Date, _ w: Whereabouts) -> Date? {
        switch own {
        case .live(let l): return l.next(now, w)
        case .key(let k): return k.texts.compactMap { $0.changes(after: now, w) }.min()
        case .both(let a, let b): return [a, b].compactMap { $0.changes(after: now, w) }.min()
        // Each second that is whole from there
        case .date(let d, let style) where style == .relative || style == .offset || style == .timer: return now + 1 - (now.timeIntervalSince(d) - now.timeIntervalSince(d).rounded(.down))
        case .span(let r, let pause, _, _):
            if pause != nil || now >= r.upperBound { return nil }
            return now < r.lowerBound ? r.lowerBound + 1 : now + 1 - (now.timeIntervalSince(r.lowerBound) - now.timeIntervalSince(r.lowerBound).rounded(.down))
        default: return nil
        }
    }
}
extension LocalizedStringKey.StringInterpolation {
    public mutating func appendInterpolation<V, F: DiscreteFormatStyle>(_ source: TimeDataSource<V>, format: F) where F.FormatInput == V, F.FormatOutput == AttributedString { appendInterpolation(Text(source, format: format)) }
    public mutating func appendInterpolation<V, F: DiscreteFormatStyle>(_ source: TimeDataSource<V>, format: F) where F.FormatInput == V, F.FormatOutput == String { appendInterpolation(Text(source, format: format)) }
}
