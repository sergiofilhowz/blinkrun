// Styles that go with the clock: a timer, a stopwatch, how far it is to a date, and the texts that show them.

import Foundation
@_spi(Modules) import Foundation

public enum SystemFormatStyle: Sendable {
    /// What is left of a stretch of time, or how much of it has gone by.
    public struct Timer: DiscreteFormatStyle, Sendable {
        var start: Date, end: Date, down: Bool, clock: Clock
        init(start: Date, end: Date, down: Bool, clock: Clock) { (self.start, self.end, self.down, self.clock) = (start, end, down, clock) }
        public init(countingUpIn r: Range<Date>, showsHours: Bool = true, maxFieldCount: Int = 3, maxPrecision: Duration = .seconds(1)) { self = .timer(countingUpIn: r, showsHours: showsHours, maxFieldCount: maxFieldCount, maxPrecision: maxPrecision) }
        public init(countingDownIn r: Range<Date>, showsHours: Bool = true, maxFieldCount: Int = 3, maxPrecision: Duration = .seconds(1)) { self = .timer(countingDownIn: r, showsHours: showsHours, maxFieldCount: maxFieldCount, maxPrecision: maxPrecision) }
        public func locale(_ l: Locale) -> Self { var s = self; s.clock.locale = l; return s }
        /// How much is shown at a moment, and how much of the stretch has gone by.
        private func at(_ d: Date) -> (shown: Double, gone: Double, whole: Double) { let whole = end.timeIntervalSince(start), gone = min(whole, max(0, d.timeIntervalSince(start))); return (down ? whole - gone : gone, gone, whole) }
        public func format(_ d: Date) -> AttributedString { clock.say(at(d).shown, roundsUp: down) }
        public func discreteInput(after d: Date) -> Date? {
            let (shown, gone, whole) = at(d), step = clock.step(shown)
            if gone >= whole { return nil }
            guard down else { let n = (shown / step + 1e-7).rounded(.down) + 1; return n * step > whole ? nil : start.moved(n * step, .up) }
            // A clock goes on when the next second is reached, words when the minute that they tell is over.
            if clock.isClock(shown) { return start.moved(max(0, whole - ((shown / step - 1e-7).rounded(.up) - 1) * step), .up) }
            let left = ((shown + 6e-8) / step).rounded(.down) * step
            return left <= 0 ? nil : start.moved(whole - left, .up, past: true)
        }
        public func discreteInput(before d: Date) -> Date? {
            let (shown, gone, whole) = at(d), step = clock.step(shown)
            let from: Double = !down ? (shown / step + 1e-7).rounded(.down) * step : clock.isClock(shown) ? whole - (shown / step - 1e-7).rounded(.up) * step : whole - (((shown + 6e-8) / step).rounded(.down) + 1) * step
            return gone <= 0 || from <= 0 ? nil : start.moved(from, .down, past: !down || clock.isClock(shown))
        }
    }
    /// How much time has gone by since a moment, to the hundredth.
    public struct Stopwatch: DiscreteFormatStyle, Sendable {
        var start: Date, clock: Clock
        init(start: Date, clock: Clock) { (self.start, self.clock) = (start, clock) }
        public init(startingAt d: Date, showsHours: Bool = true, maxFieldCount: Int = 4, maxPrecision: Duration = .milliseconds(10)) { self = .stopwatch(startingAt: d, showsHours: showsHours, maxFieldCount: maxFieldCount, maxPrecision: maxPrecision) }
        public func locale(_ l: Locale) -> Self { var s = self; s.clock.locale = l; return s }
        public func format(_ d: Date) -> AttributedString { clock.say(max(0, d.timeIntervalSince(start)), pads: true) }
        public func discreteInput(after d: Date) -> Date? { let gone = max(0, d.timeIntervalSince(start)), step = clock.step(gone); return start.moved(((gone / step + 1e-7).rounded(.down) + 1) * step, .up) }
        public func discreteInput(before d: Date) -> Date? { let gone = max(0, d.timeIntervalSince(start)), step = clock.step(gone), from = (gone / step + 1e-7).rounded(.down) * step; return from <= 0 ? nil : start.moved(from, .down, past: true) }
    }
    /// How far a moment is from a date, in the largest units that it has: `1 hour, 12 minutes`
    public struct DateOffset: DiscreteFormatStyle, Sendable {
        public typealias Field = Date.ComponentsFormatStyle.Field
        private static let fields: [(Field, Calendar.Component)] = [(.year, .year), (.month, .month), (.week, .weekOfYear), (.day, .day), (.hour, .hour), (.minute, .minute), (.second, .second)]
        var anchor: Date, allowed: Set<Field>, most: Int, sign: NumberFormatStyleConfiguration.SignDisplayStrategy, locale = Locale.autoupdatingCurrent, calendar = Calendar.autoupdatingCurrent
        public init(to d: Date, allowedFields: Set<Field> = [.year, .month, .week, .day, .hour, .minute, .second], maxFieldCount: Int = 2, sign: NumberFormatStyleConfiguration.SignDisplayStrategy = .automatic) { (anchor, allowed, most, self.sign) = (d, allowedFields.isEmpty ? [.second] : allowedFields, maxFieldCount, sign) }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        public func calendar(_ c: Calendar) -> Self { var s = self; s.calendar = c; return s }
        public func timeZone(_ z: TimeZone) -> Self { var s = self; s.calendar.timeZone = z; return s }
        /// Each allowed unit from the largest, how many there are of it, and which of them are shown.
        private func parts(_ d: Date) -> (all: [(at: Int, n: Int)], shown: Range<Int>) {
            let at = Self.fields.indices.filter { allowed.contains(Self.fields[$0].0) }, c = calendar.dateComponents(Set(at.map { Self.fields[$0].1 }), from: anchor, to: d)
            let all = at.map { ($0, abs(c.value(for: Self.fields[$0].1) ?? 0)) }, first = all.firstIndex { $0.1 != 0 } ?? max(0, all.count - 1)
            return (all, first..<min(all.count, first + max(1, most)))
        }
        public func format(_ d: Date) -> AttributedString {
            let (all, shown) = parts(d), minus = d < anchor
            // Of minutes and seconds, with or without hours, all of them are said as on a clock, where as many are asked for as there are.
            if allowed == [.minute, .second] && most == 2 || allowed == [.hour, .minute, .second] && most == 3 {
                let gone = Duration.seconds(abs(all.reduce(0) { $0 * 60 + $1.n })), hours = allowed.count == 3 && all[0].n > 0
                // Thousands of minutes are written without a mark between them.
                return said(AttributedString(gone.formatted(.time(pattern: hours ? .hourMinuteSecond : .minuteSecond).locale(locale)).replacingOccurrences(of: locale.groupingSeparator ?? ",", with: "")), minus)
            }
            // A day without hours is a day; an hour without minutes says so.
            return said(locale.spans(all[shown].enumerated().filter { $0.offset == 0 || $0.element.n != 0 || $0.element.at > 4 && all[shown.lowerBound].at > 3 }.map { ($0.element.at, $0.element.n) }), minus)
        }
        private func said(_ said: AttributedString, _ minus: Bool) -> AttributedString {
            let mark = sign == .never ? "" : minus ? "\u{2212}" : sign == .automatic ? "" : "+"
            if mark.isEmpty { return said }
            return locale.language.characterDirection == .rightToLeft ? AttributedString(mark + "\u{2068}") + said + AttributedString("\u{2069}\u{200F}") : AttributedString(mark) + said
        }
        /// The same with one more of one of its units, and none of the smaller: the nearest of those is where the text changes.
        private func more(_ p: (all: [(at: Int, n: Int)], shown: Range<Int>), _ minus: Bool) -> Date? {
            let all = (0..<p.shown.upperBound).compactMap { i -> Date? in
                var c = DateComponents()
                for j in 0...i { c.setValue((p.all[j].n + (i == j ? 1 : 0)) * (minus ? -1 : 1), for: Self.fields[p.all[j].at].1) }
                return calendar.date(byAdding: c, to: anchor)
            }
            return minus ? all.max() : all.min()
        }
        private func begun(_ p: (all: [(at: Int, n: Int)], shown: Range<Int>), _ minus: Bool) -> Date? {
            var c = DateComponents()
            for one in p.all[..<p.shown.upperBound] { c.setValue(minus ? -one.n : one.n, for: Self.fields[one.at].1) }
            return calendar.date(byAdding: c, to: anchor)
        }
        public func discreteInput(after d: Date) -> Date? {
            let p = parts(d)
            if p.all.isEmpty { return nil }
            guard d < anchor else { return more(p, false) }
            return begun(p, true).map { $0 >= anchor ? anchor : p.all[p.shown.lowerBound].at > 3 ? $0.moved(0, .up, past: true) : $0.moved(0, .up, past: true).moved(0, .up, past: true) }
        }
        public func discreteInput(before d: Date) -> Date? {
            let p = parts(d)
            if p.all.isEmpty { return nil }
            if d <= anchor { return more(p, true) }
            return begun(p, false).map { p.all[p.shown.lowerBound].at > 3 ? $0 : $0.moved(0, .down, past: true).moved(0, .down, past: true) }
        }
    }

    /// A date as one speaks of it: by how far it is while that isn't far, and by its name from there on.
    public struct DateReference: DiscreteFormatStyle, Sendable {
        public typealias Field = Date.RelativeFormatStyle.Field
        private static let units: [(field: Field, part: Calendar.Component)] = [(.year, .year), (.month, .month), (.week, .weekOfYear), (.day, .day), (.hour, .hour), (.minute, .minute), (.second, .second)]
        /// The zone is that of the words; where a day begins is the calendar's.
        var near: Date.AnchoredRelativeFormatStyle, far: Field, most: Int, zone = TimeZone.autoupdatingCurrent
        public init(to d: Date, allowedFields: Set<Field> = [.year, .month, .day, .hour, .minute], maxFieldCount: Int = 2, thresholdField: Field = .day) {
            near = Date.AnchoredRelativeFormatStyle(anchor: d, allowedFields: allowedFields.union([thresholdField]), presentation: .named)
            (far, most) = (thresholdField, maxFieldCount)
        }
        public func locale(_ l: Locale) -> Self { var s = self; s.near.locale = l; return s }
        public func calendar(_ c: Calendar) -> Self { var s = self; s.near.calendar = c; return s }
        public func timeZone(_ z: TimeZone) -> Self { var s = self; s.near.calendar.timeZone = z; s.zone = z; return s }
        /// What is allowed and longer than the field from which on a date has its name
        private var longer: [(field: Field, part: Calendar.Component)] { Self.units.filter { $0.field.rawValue < far.rawValue && near.allowedFields.contains($0.field) } }
        /// The largest of them that isn't the same now as on the date
        private func other(_ now: Date) -> Field? { longer.first { !near.calendar.isDate(now, equalTo: near.anchor, toGranularity: $0.part) }?.field }
        /// From which field on its name is said, and nothing while it is near: in the same month, and by hours and less as soon as they are so many, whatever day it is.
        private func start(_ now: Date) -> Field? {
            guard !longer.isEmpty else { return nil }
            let round = near.anchor + (now.timeIntervalSinceReferenceDate - near.anchor.timeIntervalSinceReferenceDate).rounded(), first = other(round)
            guard first.map({ $0.rawValue < Field.day.rawValue }) ?? false || near.unit(now).map({ $0.rawValue < far.rawValue && $0.rawValue >= Field.day.rawValue }) ?? false else { return nil }
            return other(now) ?? first ?? longer.last?.field
        }
        private func name(_ from: Field) -> AttributedString {
            let said = Set(Self.units.map(\.field).filter { $0.rawValue >= from.rawValue && near.allowedFields.contains($0) }.prefix(max(1, most)))
            var s = Date.FormatStyle(locale: near.locale, calendar: near.calendar, timeZone: zone)
            if said.contains(.year) { s = s.year() }
            if said.contains(.month) { s = s.month(.wide) }
            if said.contains(.week) { s = s.week(said.contains(.month) ? .weekOfMonth : .defaultDigits) }
            if said.contains(.day), from != .year || said.contains(.month) { s = s.day(); if from != .year { s = s.weekday(.wide) } }
            if said.contains(.hour) { s = s.hour() }
            if said.contains(.minute) { s = s.minute() }
            if said.contains(.second) { s = s.second() }
            return s.attributedStyle.format(near.anchor)
        }
        /// It is now from half a minute before it to half a minute after, where no seconds are told.
        private func isNow(_ d: Date) -> Bool { near.unit(d) == .minute && -29.5..<30.5 ~= d.timeIntervalSinceReferenceDate - near.anchor.timeIntervalSinceReferenceDate + 1e-8 }
        private func said(_ now: Date) -> AttributedString {
            guard isNow(now) else { return AttributedString(near.format(now)) }
            var s = AttributedString(Date.AnchoredRelativeFormatStyle(anchor: now, allowedFields: [.second], presentation: .named, locale: near.locale, calendar: near.calendar).format(now))
            s.languageIdentifier = near.locale.language.languageCode?.identifier
            return s
        }
        private func close(_ d: Date, _ way: Int) -> Date? {
            let edge = isNow(d) ? near.anchor.addingTimeInterval(way > 0 ? (d < near.anchor ? 30.5 : 29.5) : d > near.anchor ? -30.5 : -29.5) : way > 0 ? near.discreteInput(after: d) : near.discreteInput(before: d)
            // A minute after it is there half a second later than a minute before it was.
            return edge.map { way > 0 && !isNow(d) && isNow($0) || $0 < d && isNow($0) ? (way > 0 ? $0 : min($0, near.anchor.addingTimeInterval(30.5).moved(0, .down, past: true))) : $0 }
        }
        public func format(_ now: Date) -> AttributedString { start(now).map(name) ?? said(now) }
        /// Where the year, the month and so on of the date begin or end, as far as its name depends on them
        private func edges(_ ends: Bool) -> [Date] { longer.compactMap { near.calendar.dateInterval(of: $0.part, for: near.anchor).map { ends ? $0.end : $0.start } } }
        /// The nearest moment after which it is said from another field on, or by how far it is
        public func discreteInput(after d: Date) -> Date? {
            let now = start(d)
            func isOther(_ x: Date) -> Bool { start(x) != now }
            var all = edges(d > near.anchor).filter { $0 > d }.flatMap { [$0.addingTimeInterval(-0.5).moved(0, .up, past: d < near.anchor), $0.moved(0, .up, past: d > near.anchor)] }
            let soon = now == nil ? close(d, 1) : nil
            if let soon { all.append(soon) } else if now != nil, d < near.anchor {
                // It is near from some number of hours, minutes or seconds on.
                all += [84599.5, 3569.5, 59.5].map { near.anchor.addingTimeInterval(-$0).moved(0, .up, past: true) }
            }
            return all.filter { $0 > d && (now == nil && (isNow(d) && $0 == soon || said($0) != said(d)) || isOther($0)) }.min()
        }
        public func discreteInput(before d: Date) -> Date? {
            let now = start(d)
            func isOther(_ x: Date) -> Bool { start(x) != now }
            var all = edges(d > near.anchor).filter { $0 <= d }.flatMap { [$0, $0.moved(0, .down, past: true), $0.addingTimeInterval(-0.5).moved(0, .down, past: true)] }
            let soon = now == nil ? close(d, -1) : nil
            if let soon { all.append(soon) } else if now != nil, d > near.anchor {
                all += [84599.5, 3569.5, 59.5].map { near.anchor.addingTimeInterval($0).moved(0, .down, past: true) }
            }
            let last = all.filter { $0 < d && (now == nil && (isNow(d) && $0 == soon || said($0) != said(d)) || isOther($0)) }.max()
            // Where its name began to be said that moment itself is told.
            guard now != nil, d > near.anchor, let last, let edge = edges(true).filter({ $0 <= d }).max(), abs(edge.timeIntervalSince(last)) < 1 else { return last }
            return edge
        }
    }

    /// What a length of time looks like: as on a clock down to seconds, and in words where minutes are the least that is shown.
    struct Clock: Codable, Hashable, Sendable {
        var hours: Bool, most: Int, finest: Duration, locale = Locale.autoupdatingCurrent
        /// The units from hours or minutes on, as many as may be shown, and how long the last of them is. What isn't exact to the second is so to the minute, or to the hour.
        private func units(_ v: Double) -> (hours: Bool, count: Int, step: Double) {
            let least = Double(finest.components.seconds) + Double(finest.components.attoseconds) / 1e18
            if least > 60 { return (true, 1, 3600) }
            let first = hours && v >= 3600 - 6e-8 ? 0 : 1, last = min(least > 1 ? 1 : 3, first + max(1, most) - 1)
            return (first == 0, last - first + 1, last == 3 ? least : [3600, 60, 1][last])
        }
        func step(_ v: Double) -> Double { units(v).step }
        func isClock(_ v: Double) -> Bool { units(v).step < 60 }
        func say(_ v: Double, roundsUp: Bool = false, pads: Bool = false) -> AttributedString {
            let u = units(v), clock = u.step < 60, n = clock ? ((v / u.step) + (roundsUp ? -1e-7 : 1e-7)).rounded(roundsUp ? .up : .down) : ((v + 6e-8) / u.step).rounded(.down), rest = Duration.seconds(n * u.step + 1e-7)
            // The last second of an hour is that hour, in its words.
            if clock, roundsUp, hours, !u.hours, n * u.step >= 3600 { return say(n * u.step) }
            guard clock else {
                let m = Int((n * u.step / 60).rounded(.down))
                return locale.spans(u.hours ? [(4, m / 60)] + (u.count > 1 && u.step < 3600 ? [(5, m % 60)] : []) : [(5, m)])
            }
            var digits = 0, tenth = 1.0
            while digits < 9, u.step < tenth - 1e-12 { tenth /= 10; digits += 1 }
            let long = u.hours || hours && n * u.step >= 3600
            var said = Duration.TimeFormatStyle(pattern: long ? .hourMinuteSecond(padHourToLength: pads ? 2 : 1, fractionalSecondsLength: digits, roundFractionalSeconds: .down) : .minuteSecond(padMinuteToLength: pads ? 2 : 1, fractionalSecondsLength: digits, roundFractionalSeconds: .down), locale: locale).grouping(.never).attributed.format(rest)
            said[AttributeScopes.SwiftUIAttributes.EvenDigitsAttribute.self] = true
            return said
        }
    }
}
extension AttributeScopes.SwiftUIAttributes {
    /// The digits are as wide as each other, whatever the font.
    enum EvenDigitsAttribute: AttributedStringKey { typealias Value = Bool; static let name = "SwiftUI.EvenDigits" }
}
extension Date {
    /// The moment so many seconds later. A `Date` can't be any moment: this is the first that isn't before it, or the last that isn't after it; with `past` it isn't at it either.
    func moved(_ s: Double, _ way: FloatingPointRoundingRule, past: Bool = false) -> Date {
        let t = timeIntervalSinceReferenceDate, x = t + s, off = (x - t) - s
        if way == .up { return Date(timeIntervalSinceReferenceDate: off < 0 || past && off == 0 ? x.nextUp : x) }
        return Date(timeIntervalSinceReferenceDate: off > 0 || past && off == 0 ? x.nextDown : x)
    }
}
extension DiscreteFormatStyle where Self == SystemFormatStyle.Timer {
    public static func timer(countingUpIn r: Range<Date>, showsHours: Bool = true, maxFieldCount: Int = 3, maxPrecision: Duration = .seconds(1)) -> Self { Self(start: r.lowerBound, end: r.upperBound, down: false, clock: .init(hours: showsHours, most: maxFieldCount, finest: maxPrecision)) }
    public static func timer(countingDownIn r: Range<Date>, showsHours: Bool = true, maxFieldCount: Int = 3, maxPrecision: Duration = .seconds(1)) -> Self { Self(start: r.lowerBound, end: r.upperBound, down: true, clock: .init(hours: showsHours, most: maxFieldCount, finest: maxPrecision)) }
}
extension DiscreteFormatStyle where Self == SystemFormatStyle.Stopwatch {
    public static func stopwatch(startingAt d: Date, showsHours: Bool = true, maxFieldCount: Int = 4, maxPrecision: Duration = .milliseconds(10)) -> Self { Self(start: d, clock: .init(hours: showsHours, most: maxFieldCount, finest: maxPrecision)) }
}
extension DiscreteFormatStyle where Self == SystemFormatStyle.DateOffset {
    public static func offset(to d: Date, allowedFields: Set<Date.ComponentsFormatStyle.Field> = [.year, .month, .day, .hour, .minute, .second], maxFieldCount: Int = 2, sign: NumberFormatStyleConfiguration.SignDisplayStrategy = .automatic) -> Self { Self(to: d, allowedFields: allowedFields, maxFieldCount: maxFieldCount, sign: sign) }
}
extension DiscreteFormatStyle where Self == SystemFormatStyle.DateReference {
    public static func reference(to d: Date, allowedFields: Set<Date.RelativeFormatStyle.Field> = [.year, .month, .day, .hour, .minute], maxFieldCount: Int = 2, thresholdField: Date.RelativeFormatStyle.Field = .day) -> Self { Self(to: d, allowedFields: allowedFields, maxFieldCount: maxFieldCount, thresholdField: thresholdField) }
}
