public typealias TimeInterval = Double

public struct Date: Hashable, Comparable, Strideable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSDate
    /// Seconds from the start of 2001, in GMT.
    public var timeIntervalSinceReferenceDate: TimeInterval
    public static let timeIntervalBetween1970AndReferenceDate: TimeInterval = 978307200

    public init() { timeIntervalSinceReferenceDate = Date.timeIntervalSinceReferenceDate }
    public init(timeIntervalSinceReferenceDate t: TimeInterval) { timeIntervalSinceReferenceDate = t }
    public init(timeIntervalSince1970 t: TimeInterval) { timeIntervalSinceReferenceDate = t - Date.timeIntervalBetween1970AndReferenceDate }
    public init(timeIntervalSinceNow t: TimeInterval) { timeIntervalSinceReferenceDate = t + Date.timeIntervalSinceReferenceDate }
    public init(timeInterval t: TimeInterval, since d: Date) { timeIntervalSinceReferenceDate = t + d.timeIntervalSinceReferenceDate }

    public static var now: Date { Date() }
    public static var timeIntervalSinceReferenceDate: TimeInterval { let n = _native_now(); return Double(n / 1_000_000_000 - 978307200) + Double(n % 1_000_000_000) / 1e9 }
    public static let distantFuture = Date(timeIntervalSinceReferenceDate: 63113904000), distantPast = Date(timeIntervalSinceReferenceDate: -63114076800)

    public var timeIntervalSince1970: TimeInterval { timeIntervalSinceReferenceDate + Date.timeIntervalBetween1970AndReferenceDate }
    public var timeIntervalSinceNow: TimeInterval { timeIntervalSinceReferenceDate - Date.timeIntervalSinceReferenceDate }
    public func timeIntervalSince(_ d: Date) -> TimeInterval { timeIntervalSinceReferenceDate - d.timeIntervalSinceReferenceDate }
    public func addingTimeInterval(_ t: TimeInterval) -> Date { self + t }
    public mutating func addTimeInterval(_ t: TimeInterval) { self += t }
    public func distance(to d: Date) -> TimeInterval { d.timeIntervalSince(self) }
    public func advanced(by t: TimeInterval) -> Date { self + t }
    public func compare(_ d: Date) -> ComparisonResult { self < d ? .orderedAscending : self > d ? .orderedDescending : .orderedSame }

    public static func == (a: Date, b: Date) -> Bool { a.timeIntervalSinceReferenceDate == b.timeIntervalSinceReferenceDate }
    public static func < (a: Date, b: Date) -> Bool { a.timeIntervalSinceReferenceDate < b.timeIntervalSinceReferenceDate }
    public static func + (a: Date, t: TimeInterval) -> Date { Date(timeIntervalSinceReferenceDate: a.timeIntervalSinceReferenceDate + t) }
    public static func - (a: Date, t: TimeInterval) -> Date { Date(timeIntervalSinceReferenceDate: a.timeIntervalSinceReferenceDate - t) }
    public static func += (a: inout Date, t: TimeInterval) { a.timeIntervalSinceReferenceDate += t }
    public static func -= (a: inout Date, t: TimeInterval) { a.timeIntervalSinceReferenceDate -= t }
    public func hash(into h: inout Hasher) { h.combine(timeIntervalSinceReferenceDate) }

    /// `2024-03-05 14:07:09 +0000`
    public var description: String {
        let t = timeIntervalSinceReferenceDate
        guard t.isFinite, abs(t) < 1e13 else { return "<description unavailable>" }
        let s = Int(t.rounded(.down)), days = Civil.floor(s, 86400), left = s - days * 86400, (y, m, d) = Civil.date(days, julian: true)
        var out: [UInt8] = []
        Civil.put(y, 4, &out); out.append(45); Civil.put(m, 2, &out); out.append(45); Civil.put(d, 2, &out); out.append(32)
        Civil.put(left / 3600, 2, &out); out.append(58); Civil.put(left / 60 % 60, 2, &out); out.append(58); Civil.put(left % 60, 2, &out)
        return String(decoding: out, as: UTF8.self) + " +0000"
    }
    public var debugDescription: String { description }
    public func description(with locale: Locale?) -> String {
        guard let locale else { return description }
        let f = DateFormatter()
        (f.locale, f.dateStyle, f.timeStyle) = (locale, .full, .full)
        return f.string(from: self)
    }

    public init(from decoder: any Decoder) throws { timeIntervalSinceReferenceDate = try decoder.singleValueContainer().decode(Double.self) }
    public func encode(to encoder: any Encoder) throws { var one = encoder.singleValueContainer(); try one.encode(timeIntervalSinceReferenceDate) }
}
open class NSDate: NSObject, NSCopying, NSSecureCoding, Comparable, @unchecked Sendable {
    public let timeIntervalSinceReferenceDate: TimeInterval
    var held: Date { Date(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate) }
    public override init() { timeIntervalSinceReferenceDate = Date.timeIntervalSinceReferenceDate }
    public init(timeIntervalSinceReferenceDate t: TimeInterval) { timeIntervalSinceReferenceDate = t }
    public convenience init(timeIntervalSince1970 t: TimeInterval) { self.init(timeIntervalSinceReferenceDate: Date(timeIntervalSince1970: t).timeIntervalSinceReferenceDate) }
    public convenience init(timeIntervalSinceNow t: TimeInterval) { self.init(timeIntervalSinceReferenceDate: Date(timeIntervalSinceNow: t).timeIntervalSinceReferenceDate) }
    public required init?(coder: NSCoder) { timeIntervalSinceReferenceDate = coder.decodeDouble(forKey: "NS.time") }
    public func encode(with coder: NSCoder) { coder.encode(timeIntervalSinceReferenceDate, forKey: "NS.time") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open func description(with locale: Any?) -> String { held.description(with: locale as? Locale) }
    open class var distantFuture: Date { .distantFuture }
    open class var distantPast: Date { .distantPast }
    open var timeIntervalSince1970: TimeInterval { held.timeIntervalSince1970 }
    open var timeIntervalSinceNow: TimeInterval { held.timeIntervalSinceNow }
    open func timeIntervalSince(_ d: Date) -> TimeInterval { held.timeIntervalSince(d) }
    open func addingTimeInterval(_ t: TimeInterval) -> NSDate { NSDate(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate + t) }
    open func compare(_ d: Date) -> ComparisonResult { held.compare(d) }
    open func earlierDate(_ d: Date) -> Date { min(held, d) }
    open func laterDate(_ d: Date) -> Date { max(held, d) }
    open func isEqual(to d: Date) -> Bool { held == d }
    public static func < (a: NSDate, b: NSDate) -> Bool { a.held < b.held }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSDate)?.held == held || o as? Date == held }
    open override var hash: Int { held.hashValue }
    open override var description: String { held.description }
}

public struct DateInterval: Hashable, Comparable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public var start: Date, duration: TimeInterval
    public var end: Date { get { start + duration } set { duration = newValue.timeIntervalSince(start) } }
    public init() { (start, duration) = (Date(), 0) }
    public init(start: Date, end: Date) { precondition(end >= start, "Reverse intervals are not allowed"); (self.start, duration) = (start, end.timeIntervalSince(start)) }
    public init(start: Date, duration: TimeInterval) { precondition(duration >= 0, "Negative durations are not allowed"); (self.start, self.duration) = (start, duration) }
    public func compare(_ b: DateInterval) -> ComparisonResult { let r = start.compare(b.start); return r != .orderedSame ? r : duration < b.duration ? .orderedAscending : duration > b.duration ? .orderedDescending : .orderedSame }
    public static func < (a: DateInterval, b: DateInterval) -> Bool { a.compare(b) == .orderedAscending }
    public func contains(_ d: Date) -> Bool { d >= start && d <= end }
    public func intersects(_ b: DateInterval) -> Bool { contains(b.start) || contains(b.end) || b.contains(start) || b.contains(end) }
    public func intersection(with b: DateInterval) -> DateInterval? { intersects(b) ? DateInterval(start: max(start, b.start), end: min(end, b.end)) : nil }
    public var description: String { "\(start) to \(end)" }
    public var debugDescription: String { description }
}
open class NSDateInterval: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let held: DateInterval
    public override init() { held = DateInterval() }
    public static var supportsSecureCoding: Bool { true }
    public required init?(coder: NSCoder) { guard let a = coder.decodeObject(forKey: "NS.startDate") as? Date else { return nil }; held = DateInterval(start: a, duration: coder.decodeDouble(forKey: "NS.duration")) }
    public func encode(with c: NSCoder) { c.encode(held.start as NSDate, forKey: "NS.startDate"); c.encode(held.duration, forKey: "NS.duration") }
    init(_ d: DateInterval) { held = d }
    public init(start: Date, end: Date) { held = DateInterval(start: start, end: end) }
    public init(start: Date, duration: TimeInterval) { held = DateInterval(start: start, duration: duration) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open var startDate: Date { held.start }
    open var endDate: Date { held.end }
    open var duration: TimeInterval { held.duration }
    open func contains(_ d: Date) -> Bool { held.contains(d) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSDateInterval)?.held == held }
    open override var hash: Int { held.hashValue }
}
extension DateInterval: ObjectBridged { public func _bridgeToObjectiveC() -> NSDateInterval { NSDateInterval(self) }; public static func from(_ o: NSDateInterval) -> DateInterval? { o.held } }

/// Days counted from the start of 2001 and what a calendar calls them.
enum Civil {
    static func floor(_ a: Int, _ b: Int) -> Int { let q = a / b; return a % b < 0 ? q - 1 : q }
    /// The first day of the calendar that is in use now, 15 October 1582. Before it is the Julian one.
    static let change = -152_750

    static func date(_ day: Int, julian: Bool) -> (Int, Int, Int) {
        if julian, day < change {
            // 1 March of the year 0, as the Julian calendar has it.
            let z = day + 730_793, era = floor(z, 1461), doe = z - era * 1461, yoe = min(doe / 365, 3), doy = doe - 365 * yoe, mp = (5 * doy + 2) / 153, m = mp < 10 ? mp + 3 : mp - 9
            return (era * 4 + yoe + (m <= 2 ? 1 : 0), m, doy - (153 * mp + 2) / 5 + 1)
        }
        let z = day + 730_791, era = floor(z, 146_097), doe = z - era * 146_097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146_096) / 365, doy = doe - (365 * yoe + yoe / 4 - yoe / 100), mp = (5 * doy + 2) / 153, m = mp < 10 ? mp + 3 : mp - 9
        return (era * 400 + yoe + (m <= 2 ? 1 : 0), m, doy - (153 * mp + 2) / 5 + 1)
    }
    static func day(_ year: Int, _ month: Int, _ day: Int, julian: Bool) -> Int {
        let y = month <= 2 ? year - 1 : year, doy = (153 * (month > 2 ? month - 3 : month + 9) + 2) / 5 + day - 1
        if julian, year < 1582 || year == 1582 && (month < 10 || month == 10 && day < 15) {
            let era = floor(y, 4), yoe = y - era * 4
            return era * 1461 + yoe * 365 + doy - 730_793
        }
        let era = floor(y, 400), yoe = y - era * 400
        return era * 146_097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 730_791
    }
    static func isLeap(_ y: Int, julian: Bool) -> Bool { y % 4 == 0 && (julian && y < 1582 || y % 100 != 0 || y % 400 == 0) }
    static func length(_ y: Int, _ m: Int, julian: Bool) -> Int { m == 2 ? isLeap(y, julian: julian) ? 29 : 28 : m == 4 || m == 6 || m == 9 || m == 11 ? 30 : 31 }
    /// 1 is Sunday.
    static func weekday(_ day: Int) -> Int { let w = (day + 1) % 7; return (w < 0 ? w + 7 : w) + 1 }

    static func put(_ v: Int, _ width: Int, _ out: inout [UInt8]) {
        if width == 2, v >= 0, v < 100 { out.append(48 + UInt8(v / 10)); out.append(48 + UInt8(v % 10)); return }
        let s = String(abs(v)).utf8
        if v < 0 { out.append(45) }
        for _ in 0..<max(0, width - s.count) { out.append(48) }
        out += s
    }
}
