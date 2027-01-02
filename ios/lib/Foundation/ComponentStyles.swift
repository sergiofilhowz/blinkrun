// The parts of a date as ISO 8601 and HTTP write them, where no moment is made of them: what a text says is what one gets.

extension DateComponents {
    public struct ISO8601FormatStyle: ParseableFormatStyle, ParseStrategy, Sendable {
        private var date: Date.ISO8601FormatStyle
        public init(dateSeparator: Date.ISO8601FormatStyle.DateSeparator = .dash, dateTimeSeparator: Date.ISO8601FormatStyle.DateTimeSeparator = .standard, timeSeparator: Date.ISO8601FormatStyle.TimeSeparator = .colon, timeZoneSeparator: Date.ISO8601FormatStyle.TimeZoneSeparator = .omitted, includingFractionalSeconds: Bool = false, timeZone: TimeZone = .gmt) {
            date = Date.ISO8601FormatStyle(dateSeparator: dateSeparator, dateTimeSeparator: dateTimeSeparator, timeSeparator: timeSeparator, timeZoneSeparator: timeZoneSeparator, includingFractionalSeconds: includingFractionalSeconds, timeZone: timeZone)
        }
        init(_ d: Date.ISO8601FormatStyle) { date = d }
        public var dateSeparator: Date.ISO8601FormatStyle.DateSeparator { get { date.dateSeparator } set { date.dateSeparator = newValue } }
        public var dateTimeSeparator: Date.ISO8601FormatStyle.DateTimeSeparator { get { date.dateTimeSeparator } set { date.dateTimeSeparator = newValue } }
        public var timeSeparator: Date.ISO8601FormatStyle.TimeSeparator { get { date.timeSeparator } set { date.timeSeparator = newValue } }
        public var timeZoneSeparator: Date.ISO8601FormatStyle.TimeZoneSeparator { get { date.timeZoneSeparator } set { date.timeZoneSeparator = newValue } }
        public var includingFractionalSeconds: Bool { get { date.includingFractionalSeconds } set { date.includingFractionalSeconds = newValue } }
        public var timeZone: TimeZone { get { date.timeZone } set { date.timeZone = newValue } }
        public func year() -> Self { Self(date.year()) }
        public func month() -> Self { Self(date.month()) }
        public func day() -> Self { Self(date.day()) }
        public func weekOfYear() -> Self { Self(date.weekOfYear()) }
        public func time(includingFractionalSeconds f: Bool) -> Self { Self(date.time(includingFractionalSeconds: f)) }
        public func timeZone(separator s: Date.ISO8601FormatStyle.TimeZoneSeparator) -> Self { Self(date.timeZone(separator: s)) }
        public func dateSeparator(_ s: Date.ISO8601FormatStyle.DateSeparator) -> Self { Self(date.dateSeparator(s)) }
        public func dateTimeSeparator(_ s: Date.ISO8601FormatStyle.DateTimeSeparator) -> Self { Self(date.dateTimeSeparator(s)) }
        public func timeSeparator(_ s: Date.ISO8601FormatStyle.TimeSeparator) -> Self { Self(date.timeSeparator(s)) }
        public func timeZoneSeparator(_ s: Date.ISO8601FormatStyle.TimeZoneSeparator) -> Self { Self(date.timeZoneSeparator(s)) }

        /// Nothing is reckoned: what isn't there is the first of 1970, and the zone is the style's, whatever zone the parts are of.
        public func format(_ c: DateComponents) -> String {
            let o = date.options, dash = dateSeparator == .dash, year = { (y: Int) in c.era == 0 ? 1 - y : y }
            var out: [UInt8] = []
            func sep() { if dash, !out.isEmpty { out.append(45) } }
            if o.contains(.withWeekOfYear) {
                if o.contains(.withYear) { Civil.put(year(c.yearForWeekOfYear ?? c.year ?? 1970), 4, &out) }
                sep(); out.append(87); Civil.put(c.weekOfYear ?? 1, 2, &out)
                // Days are counted from Sunday here, which is 0.
                if o.contains(.withDay) { sep(); Civil.put((c.weekday ?? 1) - 1, 2, &out) }
            } else {
                if o.contains(.withYear) { Civil.put(year(c.year ?? 1970), 4, &out) }
                if o.contains(.withMonth) { sep(); Civil.put(c.month ?? 1, 2, &out) }
                if o.contains(.withDay) { sep(); if o.contains(.withMonth) { Civil.put(c.day ?? 1, 2, &out) } else { Civil.put(c.dayOfYear ?? 1, 3, &out) } }
            }
            if o.contains(.withTime) {
                if !out.isEmpty { out.append(dateTimeSeparator == .space ? 32 : 84) }
                let colon = timeSeparator == .colon
                Civil.put(c.hour ?? 0, 2, &out); if colon { out.append(58) }; Civil.put(c.minute ?? 0, 2, &out); if colon { out.append(58) }; Civil.put(c.second ?? 0, 2, &out)
                if includingFractionalSeconds { out.append(46); Civil.put((c.nanosecond ?? 0) / 1_000_000, 3, &out) }
            }
            if o.contains(.withTimeZone) {
                var g = Calendar(identifier: .gregorian), there = c
                (g.timeZone, there.timeZone, there.calendar) = (timeZone, nil, nil)
                let all = g.date(from: there).map { timeZone.secondsFromGMT(for: $0) } ?? 0, z = abs(all)
                if all == 0 { out.append(90) } else {
                    out.append(all < 0 ? 45 : 43); Civil.put(z / 3600, 2, &out); if timeZoneSeparator == .colon { out.append(58) }; Civil.put(z / 60 % 60, 2, &out)
                    if z % 60 != 0 { if timeZoneSeparator == .colon { out.append(58) }; Civil.put(z % 60, 2, &out) }
                }
            }
            return String(decoding: out, as: UTF8.self)
        }
        public init(from d: any Decoder) throws { date = try Date.ISO8601FormatStyle(from: d) }
        public func encode(to e: any Encoder) throws { try date.encode(to: e) }
        public var parseStrategy: Self { self }
        public func parse(_ s: String) throws -> DateComponents { guard let (_, c) = start(s) else { throw unformatted(s, date.format(.now)) }; return c }
        func start(_ s: String) -> (end: Int, value: DateComponents)? {
            var r = ISOReader(Array(s.utf8), date.options, timeZone, strict: true)
            guard case (var c, let fraction)? = r.parts() else { return nil }
            var g = Calendar(identifier: .iso8601)
            g.timeZone = c.timeZone ?? timeZone
            (c.timeZone, c.calendar) = (g.timeZone, g)
            if fraction != 0 { c.nanosecond = Int((fraction * 1e9).rounded()) }
            return (r.i, c)
        }
    }
    /// `Tue, 15 Nov 1994 08:12:31 GMT`
    public struct HTTPFormatStyle: ParseableFormatStyle, ParseStrategy, Sendable {
        public init() {}
        /// As the parts are: a Sunday in January of 2000, if they don't tell.
        public func format(_ c: DateComponents) -> String {
            func two(_ n: Int?, _ usual: Int = 0) -> String { let n = n ?? usual; return n < 10 ? "0\(n)" : "\(n)" }
            let month = c.month.flatMap { 1...12 ~= $0 ? $0 : nil } ?? 1, year = c.year ?? 2000, day = c.weekday.flatMap { 1...7 ~= $0 ? $0 : nil } ?? 1
            return "\(Date.HTTPFormatStyle.days[day - 1]), \(two(c.day, 1)) \(Date.HTTPFormatStyle.months[month - 1]) \(String(repeating: "0", count: max(0, 4 - "\(year)".count)))\(year) \(two(c.hour)):\(two(c.minute)):\(two(c.second)) GMT"
        }
        public var parseStrategy: Self { self }
        public func parse(_ s: String) throws -> DateComponents { guard let (_, c) = start(s) else { throw unformatted(s, Date.HTTPFormatStyle().format(.now)) }; return c }
        func start(_ s: String) -> (end: Int, value: DateComponents)? { Date.HTTPFormatStyle.parts(s).map { var c = $0.value, g = Calendar(identifier: .gregorian); g.timeZone = .gmt; (c.timeZone, c.calendar) = (.gmt, g); return ($0.end, c) } }
    }
    public init<T: ParseStrategy>(_ s: T.ParseInput, strategy: T) throws where T.ParseOutput == DateComponents { self = try strategy.parse(s) }
    public init<T: ParseStrategy, Value: StringProtocol>(_ s: Value, strategy: T) throws where T.ParseOutput == DateComponents, T.ParseInput == String { self = try strategy.parse(String(s)) }
}
extension FormatStyle where Self == DateComponents.ISO8601FormatStyle { public static var iso8601: Self { Self() } }
extension ParseableFormatStyle where Self == DateComponents.ISO8601FormatStyle { public static var iso8601: Self { Self() } }
extension ParseStrategy where Self == DateComponents.ISO8601FormatStyle { @_disfavoredOverload public static var iso8601: Self { Self() } }
extension FormatStyle where Self == DateComponents.HTTPFormatStyle { public static var http: Self { Self() } }
extension ParseableFormatStyle where Self == DateComponents.HTTPFormatStyle { public static var http: Self { Self() } }
extension ParseStrategy where Self == DateComponents.HTTPFormatStyle { @_disfavoredOverload public static var http: Self { Self() } }

extension DateComponents.ISO8601FormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = DateComponents
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: DateComponents)? { reading(input, index, bounds, start) }
}
extension DateComponents.HTTPFormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = DateComponents
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: DateComponents)? { reading(input, index, bounds, start) }
}
extension RegexComponent where Self == DateComponents.ISO8601FormatStyle {
    public static var iso8601Components: Self { Self() }
    public static func iso8601ComponentsWithTimeZone(includingFractionalSeconds f: Bool = false, dateSeparator: Date.ISO8601FormatStyle.DateSeparator = .dash, dateTimeSeparator: Date.ISO8601FormatStyle.DateTimeSeparator = .standard, timeSeparator: Date.ISO8601FormatStyle.TimeSeparator = .colon, timeZoneSeparator: Date.ISO8601FormatStyle.TimeZoneSeparator = .omitted) -> Self {
        Self(dateSeparator: dateSeparator, dateTimeSeparator: dateTimeSeparator, timeSeparator: timeSeparator, timeZoneSeparator: timeZoneSeparator, includingFractionalSeconds: f)
    }
    public static func iso8601Components(timeZone: TimeZone, includingFractionalSeconds f: Bool = false, dateSeparator: Date.ISO8601FormatStyle.DateSeparator = .dash, dateTimeSeparator: Date.ISO8601FormatStyle.DateTimeSeparator = .standard, timeSeparator: Date.ISO8601FormatStyle.TimeSeparator = .colon) -> Self {
        Self(dateSeparator: dateSeparator, dateTimeSeparator: dateTimeSeparator, timeSeparator: timeSeparator, timeZone: timeZone).year().month().day().time(includingFractionalSeconds: f)
    }
    public static func iso8601DateComponents(timeZone: TimeZone, dateSeparator: Date.ISO8601FormatStyle.DateSeparator = .dash) -> Self { Self(dateSeparator: dateSeparator, timeZone: timeZone).year().month().day() }
}
extension RegexComponent where Self == DateComponents.HTTPFormatStyle { public static var httpComponents: Self { Self() } }
