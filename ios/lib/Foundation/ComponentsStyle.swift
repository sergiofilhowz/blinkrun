// The time from one date to another in words: `1 day, 2 hours`, as DateComponentsFormatter counts and writes it.

extension Date {
    public struct ComponentsFormatStyle: Foundation.FormatStyle, Sendable {
        public struct Field: Codable, Hashable, Sendable {
            let option: Int
            public static var year: Self { Self(option: 0) }
            public static var month: Self { Self(option: 1) }
            public static var week: Self { Self(option: 2) }
            public static var day: Self { Self(option: 3) }
            public static var hour: Self { Self(option: 4) }
            public static var minute: Self { Self(option: 5) }
            public static var second: Self { Self(option: 6) }
            fileprivate var unit: NSCalendar.Unit { [.year, .month, .weekOfMonth, .day, .hour, .minute, .second][option] }
        }
        public struct Style: Codable, Hashable, Sendable {
            private enum Option: Int, Codable { case wide, abbreviated, condensedAbbreviated, narrow, spellOut, positional }
            private let option: Option
            public static var wide: Self { Self(option: .wide) }
            public static var abbreviated: Self { Self(option: .abbreviated) }
            public static var condensedAbbreviated: Self { Self(option: .condensedAbbreviated) }
            public static var narrow: Self { Self(option: .narrow) }
            public static var spellOut: Self { Self(option: .spellOut) }
            /// As a clock shows it, which has no name for others.
            fileprivate static var positional: Self { Self(option: .positional) }
            fileprivate var units: DateComponentsFormatter.UnitsStyle { [.full, .short, .brief, .abbreviated, .spellOut, .positional][option.rawValue] }
        }
        public var style: Style, locale: Locale, calendar: Calendar, fields: Set<Field>?
        /// Whether it is the time from the earlier to the later, and not back
        public var isPositive = true
        public init(style: Style, locale: Locale = .autoupdatingCurrent, calendar: Calendar = .autoupdatingCurrent, fields: Set<Field>? = nil) { (self.style, self.locale, self.calendar, self.fields) = (style, locale, calendar, fields) }
        public func format(_ v: Range<Date>) -> String {
            let f = DateComponentsFormatter()
            var c = calendar
            c.locale = locale
            f.calendar = c; f.unitsStyle = style.units
            if let fields { f.allowedUnits = fields.reduce(into: []) { $0.formUnion($1.unit) } }
            return (isPositive ? f.string(from: v.lowerBound, to: v.upperBound) : f.string(from: v.upperBound, to: v.lowerBound)) ?? ""
        }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        public func calendar(_ c: Calendar) -> Self { var s = self; s.calendar = c; return s }
    }
}
extension FormatStyle where Self == Date.ComponentsFormatStyle {
    public static var timeDuration: Self { Self(style: .positional, fields: [.hour, .minute, .second]) }
    public static func components(style: Date.ComponentsFormatStyle.Style, fields: Set<Date.ComponentsFormatStyle.Field>? = nil) -> Self { Self(style: style, fields: fields) }
}
