// Lengths of time in words and figures: `1:05:00`, `1h 5m`, `1 hour, 5 minutes`.

open class DateComponentsFormatter: Formatter, @unchecked Sendable {
    /// Reads nothing back.
    open override func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { false }
    @_foreign("NSDateComponentsFormatterUnitsStyle") public enum UnitsStyle: Int, Sendable { case positional, abbreviated, short, full, spellOut, brief }
    @_foreign("NSDateComponentsFormatterZeroFormattingBehavior") public struct ZeroFormattingBehavior: OptionSet, Hashable, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let `default` = Self(rawValue: 1), dropLeading = Self(rawValue: 2), dropMiddle = Self(rawValue: 4), dropTrailing = Self(rawValue: 8), dropAll = Self(rawValue: 14), pad = Self(rawValue: 1 << 16)
    }
    open var unitsStyle = UnitsStyle.positional
    open var allowedUnits: NSCalendar.Unit = []
    open var zeroFormattingBehavior = ZeroFormattingBehavior.default
    open var calendar: Calendar? = .current
    open var referenceDate: Date?
    /// Apple's has it, and says the same whatever it is.
    open var allowsFractionalUnits = false
    open var maximumUnitCount = 0
    open var collapsesLargestUnit = false
    open var includesApproximationPhrase = false
    open var includesTimeRemainingPhrase = false
    open var formattingContext = Formatter.Context.unknown
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    open override func string(for v: Any?) -> String? { (v as? DateComponents).flatMap(string(from:)) }
    open func string(from c: DateComponents) -> String? {
        let cal = calendar ?? .current, from = start
        // When it isn't said which units there may be, they are those that it came with.
        let own = (0..<7).filter { c.value(for: Unit.all[$0].one) != nil }
        return cal.date(byAdding: c, to: from).flatMap { string(from, $0, allowedUnits.isEmpty && !own.isEmpty ? own : allowed) }
    }
    open func string(from t: TimeInterval) -> String? {
        if !t.isFinite { fatalError("Invalid parameter not satisfying: isfinite(timeInterval) && !isnan(timeInterval)") }
        return string(from: start, to: start + t.rounded(.towardZero))
    }
    open class func localizedString(from c: DateComponents, unitsStyle: UnitsStyle) -> String? { let f = DateComponentsFormatter(); f.unitsStyle = unitsStyle; return f.string(from: c) }
    private var start: Date { referenceDate ?? Date(timeIntervalSinceReferenceDate: 0) }

    // MARK: Which units, and how many of each

    private struct Unit {
        let one: Calendar.Component, mask: NSCalendar.Unit, name: String, seconds: Int
        static let all = [Unit(one: .year, mask: .year, name: "year", seconds: 31_536_000), Unit(one: .month, mask: .month, name: "month", seconds: 2_592_000), Unit(one: .weekOfMonth, mask: .weekOfMonth, name: "week", seconds: 604_800), Unit(one: .day, mask: .day, name: "day", seconds: 86400),
                          Unit(one: .hour, mask: .hour, name: "hour", seconds: 3600), Unit(one: .minute, mask: .minute, name: "minute", seconds: 60), Unit(one: .second, mask: .second, name: "second", seconds: 1)]
    }
    private var allowed: [Int] { allowedUnits.isEmpty ? Array(0..<7) : (0..<7).filter { allowedUnits.contains(Unit.all[$0].mask) } }
    open func string(from: Date, to: Date) -> String? { string(from, to, allowed) }
    private func string(_ from: Date, _ to: Date, _ all: [Int]) -> String? {
        let cal = calendar ?? .current
        var units = all
        guard let first = units.first, let last = units.last else { return nil }
        if unitsStyle == .positional, last - first >= units.count { fatalError("Specifying positional units with gaps is ambiguous, and therefore unsupported") }
        let minus = to < from
        func count(_ units: [Int], _ to: Date) -> [Int] {
            let c = cal.dateComponents(Set(units.map { Unit.all[$0].one }), from: from, to: to)
            return units.map { abs(c.value(for: Unit.all[$0].one) ?? 0) }
        }
        var n = count(units, to)
        if collapsesLargestUnit { collapse(&units, &n) }
        while maximumUnitCount > 0, let cut = n.indices.filter({ n[$0] != 0 }).dropFirst(maximumUnitCount).first {
            // The last that stays is rounded, which may make one more of those before it.
            let rest = (cut..<n.count).reduce(0) { $0 + n[$1] * Unit.all[units[$1]].seconds }, up = rest * 2 >= Unit.all[units[cut - 1]].seconds
            units.removeLast(units.count - cut)
            n.removeLast(n.count - cut)
            guard up else { continue }
            n[cut - 1] += 1
            var c = DateComponents()
            for (i, u) in units.enumerated() { c.setValue(minus ? -n[i] : n[i], for: Unit.all[u].one) }
            n = count(units, cal.date(byAdding: c, to: from) ?? to)
            while n.count > 1, n.last == 0 { n.removeLast(); units.removeLast() }
        }
        drop(&units, &n)
        return phrase(text(units, n, minus && n.contains { $0 != 0 }, (cal.locale ?? .current).held, cal.locale ?? .current))
    }
    /// `65 minutes` reads better than `1 hour, 5 minutes`, but `1 hour, 10 minutes` is as good as `70 minutes`.
    private func collapse(_ units: inout [Int], _ n: inout [Int]) {
        guard let i = n.firstIndex(where: { $0 != 0 }), n[i] == 1, i + 1 < n.count else { return }
        let near: Bool, k = n[i + 1], big = units[i], small = units[i + 1]
        switch (big, small) {
        case (4, 5), (5, 6): near = k <= 5 || k >= 55
        case (3, 4): near = k <= 2 || k >= 22
        case (0, 1): near = k == 1 || k == 2
        case (1, 2): near = k == 1
        case (1, 3): near = k >= 1 && k <= 3 || k >= 27
        case (4, 6): near = k <= 5
        default: near = false
        }
        guard near else { return }
        // A month is as long as the one that it began in.
        let of = big == 0 ? 12 : big == 1 ? (small == 2 ? 4 : (calendar ?? .current).range(of: .day, in: .month, for: start)?.count ?? 31) : Unit.all[big].seconds / Unit.all[small].seconds
        n[i + 1] += of
        n[i] = 0
        units.removeFirst(i + 1)
        n.removeFirst(i + 1)
    }
    private func drop(_ units: inout [Int], _ n: inout [Int]) {
        var how = zeroFormattingBehavior
        if how.contains(.default) { how.formUnion(unitsStyle == .positional ? .dropLeading : .dropAll) }
        let first = n.firstIndex { $0 != 0 } ?? n.count - 1, last = n.lastIndex { $0 != 0 } ?? n.count - 1, none = !n.contains { $0 != 0 }
        var stays = n.indices.filter { i in
            if n[i] != 0 { return true }
            if i < first { return !(how.contains(.dropLeading) || how.contains(.dropMiddle)) }
            if i > last { return !(how.contains(.dropTrailing) || how.contains(.dropMiddle) && i < n.count - 1) }
            return none || !how.contains(.dropMiddle)
        }
        if none, how.contains(.dropTrailing) { stays = [n.count - 1] }
        units = stays.map { units[$0] }
        n = stays.map { n[$0] }
    }

    // MARK: Writing

    private func phrase(_ text: String) -> String {
        // What is written from the right stands apart in a phrase that isn't.
        let s = !(includesTimeRemainingPhrase || includesApproximationPhrase) || text.beginsFromRight != true ? text : "\u{2068}\(text)\u{2069}"
        let s = includesTimeRemainingPhrase ? s + " remaining" : s
        return includesApproximationPhrase ? "About " + s : s
    }
    private func text(_ units: [Int], _ n: [Int], _ minus: Bool, _ l: LocaleData, _ locale: Locale) -> String {
        func figures(_ i: Int, least: Int = 1) -> String { (i == 0 && minus ? l.symbols[4] : "") + Duration.number(Int128(n[i]), of: 0, l, least: least, fraction: 0, grouping: true) }
        func one(_ i: Int, _ key: String, _ s: String) -> String { (l.form(l.list(key + Unit.all[units[i]].name), Double(n[i])) ?? "{0}").replacingOccurrences(of: "{0}", with: s) }
        switch unitsStyle {
        case .full: return l.joined(n.indices.map { one($0, "uw", figures($0)) }, "luw")
        case .short: return l.joined(n.indices.map { one($0, "us", figures($0)) }, "lus")
        case .abbreviated: return l.joined(n.indices.map { one($0, "un", figures($0)) }, "lun")
        case .brief:
            // The short names, as close to their numbers as the narrow ones are.
            return l.joined(n.indices.map { i in let s = one(i, "us", figures(i)); return one(i, "un", "").unicodeScalars.contains { $0.properties.isWhitespace } ? s : s.replacingOccurrences(of: " ", with: "") }, "lun")
        case .spellOut:
            let f = NumberFormatter()
            f.numberStyle = .spellOut
            f.locale = locale
            return l.joined(n.indices.map { one($0, "uw", f.string(from: NSNumber(value: $0 == 0 && minus ? -n[$0] : n[$0])) ?? "") }, "luw")
        case .positional:
            let pad = zeroFormattingBehavior.contains(.pad)
            var out: [String] = [], days: [String] = [], i = 0
            while i < n.count {
                var j = i + 1
                if units[i] >= 4 { while j < n.count, units[j] == units[j - 1] + 1 { j += 1 } }
                if j - i > 1 || units[i] >= 4 && n.count == 1 && !includesTimeRemainingPhrase && !includesApproximationPhrase {
                    // `h:mm:ss`, or with a point between them, or with two figures for the first.
                    let way = l.list("ud"), form = j - i == 1 || way.count < 3 ? "h:m" : way[j - i == 3 ? 1 : units[i] == 4 ? 0 : 2]
                    out.append((i..<j).map { figures($0, least: pad || $0 > i || form.utf8.dropFirst().first == form.utf8.first ? 2 : 1) }.joined(separator: form.contains(".") ? "." : ":"))
                } else { days.append(one(i, "un", figures(i))) }
                i = j
            }
            // What stands before a time is a list of its own.
            return ((days.isEmpty ? [] : [l.joined(days, "lun")]) + out).joined(separator: " ")
        }
    }
}

extension NSCalendar {
    @_foreign("NSCalendarUnit") public struct Unit: OptionSet, Hashable, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let era = Self(rawValue: 1 << 1), year = Self(rawValue: 1 << 2), month = Self(rawValue: 1 << 3), day = Self(rawValue: 1 << 4), hour = Self(rawValue: 1 << 5), minute = Self(rawValue: 1 << 6), second = Self(rawValue: 1 << 7)
        public static let weekday = Self(rawValue: 1 << 9), weekdayOrdinal = Self(rawValue: 1 << 10), quarter = Self(rawValue: 1 << 11), weekOfMonth = Self(rawValue: 1 << 12), weekOfYear = Self(rawValue: 1 << 13), yearForWeekOfYear = Self(rawValue: 1 << 14)
        public static let nanosecond = Self(rawValue: 1 << 15), dayOfYear = Self(rawValue: 1 << 16), calendar = Self(rawValue: 1 << 20), timeZone = Self(rawValue: 1 << 21), isLeapMonth = Self(rawValue: 1 << 30), isRepeatedDay = Self(rawValue: 1 << 31)
        private static let all: [(Unit, Calendar.Component)] = [(.era, .era), (.year, .year), (.month, .month), (.day, .day), (.hour, .hour), (.minute, .minute), (.second, .second), (.weekday, .weekday), (.weekdayOrdinal, .weekdayOrdinal), (.quarter, .quarter), (.weekOfMonth, .weekOfMonth), (.weekOfYear, .weekOfYear), (.yearForWeekOfYear, .yearForWeekOfYear), (.nanosecond, .nanosecond), (.dayOfYear, .dayOfYear), (.calendar, .calendar), (.timeZone, .timeZone)]
        var components: Set<Calendar.Component> { Set(Unit.all.filter { contains($0.0) }.map { $0.1 }) }
        var component: Calendar.Component { components.count == 1 ? components.first! : { unready("NSCalendar.Unit \(rawValue) where one is wanted") }() }
    }
}
