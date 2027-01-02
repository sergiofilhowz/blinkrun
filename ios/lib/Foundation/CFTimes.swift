// Core Foundation's dates, calendars, time zones, places and what writes and reads dates and numbers. Foundation does all of it; the two
// formatters are of a class of their own, for one is not the other for free.

public typealias CFTimeZone = NSTimeZone
public typealias CFCalendar = NSCalendar
private func order(_ c: ComparisonResult) -> CFComparisonResult { CFComparisonResult(rawValue: c.rawValue)! }
private func date(_ t: CFAbsoluteTime) -> Date { Date(timeIntervalSinceReferenceDate: t) }
/// Where there is nothing, place and length are both the same number.
private func core(_ r: NSRange) -> CFRange { r.location == NSNotFound ? CFRange(location: kCFNotFound, length: kCFNotFound) : CFRange(location: r.location, length: r.length) }

// MARK: Dates

public func CFDateCreate(_ allocator: CFAllocator!, _ at: CFAbsoluteTime) -> CFDate! { NSDate(timeIntervalSinceReferenceDate: at) }
public func CFDateGetAbsoluteTime(_ theDate: CFDate!) -> CFAbsoluteTime { theDate.timeIntervalSinceReferenceDate }
public func CFDateGetTimeIntervalSinceDate(_ theDate: CFDate!, _ otherDate: CFDate!) -> CFTimeInterval { theDate.timeIntervalSinceReferenceDate - otherDate.timeIntervalSinceReferenceDate }
public func CFDateCompare(_ theDate: CFDate!, _ otherDate: CFDate!, _ context: UnsafeMutableRawPointer!) -> CFComparisonResult { order(theDate.compare(otherDate as Date)) }
public struct CFGregorianUnitFlags: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let unitsYears = Self(rawValue: 1), unitsMonths = Self(rawValue: 2), unitsDays = Self(rawValue: 4), unitsHours = Self(rawValue: 8), unitsMinutes = Self(rawValue: 16), unitsSeconds = Self(rawValue: 32), allUnits = Self(rawValue: 0xFFFFFF)
}

// MARK: Time zones

public enum CFTimeZoneNameStyle: CFIndex, Sendable { case standard, shortStandard, daylightSaving, shortDaylightSaving, generic, shortGeneric }
public func CFTimeZoneCopySystem() -> CFTimeZone! { NSTimeZone.system as NSTimeZone }
public func CFTimeZoneResetSystem() { NSTimeZone.resetSystemTimeZone() }
public func CFTimeZoneCopyDefault() -> CFTimeZone! { NSTimeZone.default as NSTimeZone }
public func CFTimeZoneSetDefault(_ tz: CFTimeZone!) { NSTimeZone.default = tz as TimeZone }
public func CFTimeZoneCopyKnownNames() -> CFArray! { NSTimeZone.knownTimeZoneNames as CFArray }
public func CFTimeZoneCopyAbbreviationDictionary() -> CFDictionary! { TimeZone.abbreviationDictionary as CFDictionary }
public func CFTimeZoneSetAbbreviationDictionary(_ dict: CFDictionary!) { TimeZone.abbreviationDictionary = dict as? [String: String] ?? [:] }
public func CFTimeZoneCreate(_ allocator: CFAllocator!, _ name: CFString!, _ data: CFData!) -> CFTimeZone! { if data != nil { unready("CFTimeZoneCreate with rules of its own") }; return NSTimeZone(name: name as String) }
public func CFTimeZoneCreateWithName(_ allocator: CFAllocator!, _ name: CFString!, _ tryAbbrev: Bool) -> CFTimeZone! { (tryAbbrev ? TimeZone.abbreviationDictionary[name as String].flatMap { NSTimeZone(name: $0) } : nil) ?? NSTimeZone(name: name as String) }
public func CFTimeZoneCreateWithTimeIntervalFromGMT(_ allocator: CFAllocator!, _ ti: CFTimeInterval) -> CFTimeZone! { TimeZone(secondsFromGMT: Int(ti)) as NSTimeZone? }
public func CFTimeZoneGetName(_ tz: CFTimeZone!) -> CFString! { tz.name as CFString }
public func CFTimeZoneGetData(_ tz: CFTimeZone!) -> CFData! { unready("CFTimeZoneGetData: the rules of a time zone as a file") }
public func CFTimeZoneGetSecondsFromGMT(_ tz: CFTimeZone!, _ at: CFAbsoluteTime) -> CFTimeInterval { CFTimeInterval(tz.secondsFromGMT(for: date(at))) }
public func CFTimeZoneCopyAbbreviation(_ tz: CFTimeZone!, _ at: CFAbsoluteTime) -> CFString! { tz.abbreviation(for: date(at)) as CFString? }
public func CFTimeZoneIsDaylightSavingTime(_ tz: CFTimeZone!, _ at: CFAbsoluteTime) -> Bool { tz.isDaylightSavingTime(for: date(at)) }
public func CFTimeZoneGetDaylightSavingTimeOffset(_ tz: CFTimeZone!, _ at: CFAbsoluteTime) -> CFTimeInterval { tz.daylightSavingTimeOffset(for: date(at)) }
public func CFTimeZoneGetNextDaylightSavingTimeTransition(_ tz: CFTimeZone!, _ at: CFAbsoluteTime) -> CFAbsoluteTime { tz.nextDaylightSavingTimeTransition(after: date(at))?.timeIntervalSinceReferenceDate ?? 0 }
public func CFTimeZoneCopyLocalizedName(_ tz: CFTimeZone!, _ style: CFTimeZoneNameStyle, _ locale: CFLocale!) -> CFString! { tz.localizedName(NSTimeZone.NameStyle(rawValue: style.rawValue)!, locale: locale as Locale?) as CFString? }

// MARK: Calendars

public struct CFCalendarIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: CFString
    public init(_ s: CFString) { rawValue = s }
    public init(rawValue s: CFString) { rawValue = s }
    public static let gregorianCalendar: Self! = Self("gregorian" as CFString), buddhistCalendar: Self! = Self("buddhist" as CFString), chineseCalendar: Self! = Self("chinese" as CFString), hebrewCalendar: Self! = Self("hebrew" as CFString)
    public static let islamicCalendar: Self! = Self("islamic" as CFString), islamicCivilCalendar: Self! = Self("islamic-civil" as CFString), islamicTabularCalendar: Self! = Self("islamic-tbla" as CFString), islamicUmmAlQuraCalendar: Self! = Self("islamic-umalqura" as CFString)
    public static let japaneseCalendar: Self! = Self("japanese" as CFString), republicOfChinaCalendar: Self! = Self("roc" as CFString), persianCalendar: Self! = Self("persian" as CFString), indianCalendar: Self! = Self("indian" as CFString), cfiso8601Calendar: Self! = Self("iso8601" as CFString)
    public static let banglaCalendar: Self! = Self("bangla" as CFString), gujaratiCalendar: Self! = Self("gujarati" as CFString), kannadaCalendar: Self! = Self("kannada" as CFString), malayalamCalendar: Self! = Self("malayalam" as CFString), marathiCalendar: Self! = Self("marathi" as CFString)
    public static let odiaCalendar: Self! = Self("odia" as CFString), tamilCalendar: Self! = Self("tamil" as CFString), teluguCalendar: Self! = Self("telugu" as CFString), vikramCalendar: Self! = Self("vikram" as CFString), dangiCalendar: Self! = Self("dangi" as CFString), vietnameseCalendar: Self! = Self("vietnamese" as CFString)
}
public struct CFCalendarUnit: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let era = Self(rawValue: 2), year = Self(rawValue: 4), month = Self(rawValue: 8), day = Self(rawValue: 16), hour = Self(rawValue: 32), minute = Self(rawValue: 64), second = Self(rawValue: 128), weekday = Self(rawValue: 512)
    public static let weekdayOrdinal = Self(rawValue: 1024), quarter = Self(rawValue: 2048), weekOfMonth = Self(rawValue: 4096), weekOfYear = Self(rawValue: 8192), yearForWeekOfYear = Self(rawValue: 16384), dayOfYear = Self(rawValue: 65536)
    fileprivate var own: NSCalendar.Unit { NSCalendar.Unit(rawValue: rawValue) }
}
public var kCFCalendarComponentsWrap: CFOptionFlags { 1 }
public func CFCalendarCopyCurrent() -> CFCalendar! { NSCalendar.current as NSCalendar }
public func CFCalendarCreateWithIdentifier(_ allocator: CFAllocator!, _ identifier: CFCalendarIdentifier!) -> CFCalendar! { NSCalendar(calendarIdentifier: NSCalendar.Identifier(identifier.rawValue as String)) }
public func CFCalendarGetIdentifier(_ calendar: CFCalendar!) -> CFCalendarIdentifier! { CFCalendarIdentifier(calendar.calendarIdentifier.rawValue as CFString) }
public func CFCalendarCopyLocale(_ calendar: CFCalendar!) -> CFLocale! { calendar.locale as CFLocale? }
public func CFCalendarCopyTimeZone(_ calendar: CFCalendar!) -> CFTimeZone! { calendar.timeZone as NSTimeZone }
public func CFCalendarSetTimeZone(_ calendar: CFCalendar!, _ tz: CFTimeZone!) { calendar.timeZone = tz as TimeZone }
public func CFCalendarGetFirstWeekday(_ calendar: CFCalendar!) -> CFIndex { calendar.firstWeekday }
public func CFCalendarSetFirstWeekday(_ calendar: CFCalendar!, _ wkdy: CFIndex) { calendar.firstWeekday = wkdy }
public func CFCalendarGetMinimumDaysInFirstWeek(_ calendar: CFCalendar!) -> CFIndex { calendar.minimumDaysInFirstWeek }
public func CFCalendarSetMinimumDaysInFirstWeek(_ calendar: CFCalendar!, _ mwd: CFIndex) { calendar.minimumDaysInFirstWeek = mwd }
public func CFCalendarGetMinimumRangeOfUnit(_ calendar: CFCalendar!, _ unit: CFCalendarUnit) -> CFRange { core(calendar.minimumRange(of: unit.own)) }
public func CFCalendarGetMaximumRangeOfUnit(_ calendar: CFCalendar!, _ unit: CFCalendarUnit) -> CFRange { core(calendar.maximumRange(of: unit.own)) }
public func CFCalendarGetRangeOfUnit(_ calendar: CFCalendar!, _ smallerUnit: CFCalendarUnit, _ biggerUnit: CFCalendarUnit, _ at: CFAbsoluteTime) -> CFRange { core(calendar.range(of: smallerUnit.own, in: biggerUnit.own, for: date(at))) }
public func CFCalendarGetOrdinalityOfUnit(_ calendar: CFCalendar!, _ smallerUnit: CFCalendarUnit, _ biggerUnit: CFCalendarUnit, _ at: CFAbsoluteTime) -> CFIndex { let n = calendar.ordinality(of: smallerUnit.own, in: biggerUnit.own, for: date(at)); return n == NSNotFound ? kCFNotFound : n }
public func CFCalendarGetTimeRangeOfUnit(_ calendar: CFCalendar!, _ unit: CFCalendarUnit, _ at: CFAbsoluteTime, _ startp: UnsafeMutablePointer<CFAbsoluteTime>!, _ tip: UnsafeMutablePointer<CFTimeInterval>!) -> Bool {
    guard let i = calendar.held.dateInterval(of: unit.own.component, for: date(at)) else { return false }
    startp?.pointee = i.start.timeIntervalSinceReferenceDate
    tip?.pointee = i.duration
    return true
}

// MARK: Places

public struct CFLocaleKey: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: CFString
    public init(_ s: CFString) { rawValue = s }
    public init(rawValue s: CFString) { rawValue = s }
    private init(of k: NSLocale.Key) { rawValue = k.rawValue as CFString }
    fileprivate var own: NSLocale.Key { NSLocale.Key(rawValue: rawValue as String) }
    public static let identifier: Self! = Self(of: .identifier), languageCode: Self! = Self(of: .languageCode), countryCode: Self! = Self(of: .countryCode), scriptCode: Self! = Self(of: .scriptCode), variantCode: Self! = Self(of: .variantCode)
    public static let exemplarCharacterSet: Self! = Self(of: .exemplarCharacterSet), calendarIdentifier: Self! = Self("calendar" as CFString), calendar: Self! = Self(of: .calendar), collationIdentifier: Self! = Self(of: .collationIdentifier), usesMetricSystem: Self! = Self(of: .usesMetricSystem)
    public static let measurementSystem: Self! = Self(of: .measurementSystem), decimalSeparator: Self! = Self(of: .decimalSeparator), groupingSeparator: Self! = Self(of: .groupingSeparator), currencySymbol: Self! = Self(of: .currencySymbol), currencyCode: Self! = Self(of: .currencyCode)
    public static let collatorIdentifier: Self! = Self(of: .collatorIdentifier), quotationBeginDelimiterKey: Self! = Self(of: .quotationBeginDelimiterKey), quotationEndDelimiterKey: Self! = Self(of: .quotationEndDelimiterKey)
    public static let alternateQuotationBeginDelimiterKey: Self! = Self(of: .alternateQuotationBeginDelimiterKey), alternateQuotationEndDelimiterKey: Self! = Self(of: .alternateQuotationEndDelimiterKey)
}
public enum CFLocaleLanguageDirection: CFIndex, Sendable { case unknown, leftToRight, rightToLeft, topToBottom, bottomToTop }
private func name(_ s: String) -> CFLocaleIdentifier { CFLocaleIdentifier(s as CFString) }
public func CFLocaleCopyAvailableLocaleIdentifiers() -> CFArray! { Locale.availableIdentifiers as CFArray }
public func CFLocaleCopyISOLanguageCodes() -> CFArray! { NSLocale.isoLanguageCodes as CFArray }
public func CFLocaleCopyISOCountryCodes() -> CFArray! { NSLocale.isoCountryCodes as CFArray }
public func CFLocaleCopyISOCurrencyCodes() -> CFArray! { NSLocale.isoCurrencyCodes as CFArray }
public func CFLocaleCopyCommonISOCurrencyCodes() -> CFArray! { NSLocale.commonISOCurrencyCodes as CFArray }
public func CFLocaleCreateCanonicalLanguageIdentifierFromString(_ allocator: CFAllocator!, _ localeIdentifier: CFString!) -> CFLocaleIdentifier! { name(NSLocale.canonicalLanguageIdentifier(from: localeIdentifier as String)) }
public func CFLocaleCreateCanonicalLocaleIdentifierFromString(_ allocator: CFAllocator!, _ localeIdentifier: CFString!) -> CFLocaleIdentifier! { name(NSLocale.canonicalLocaleIdentifier(from: localeIdentifier as String)) }
public func CFLocaleCreateCanonicalLocaleIdentifierFromScriptManagerCodes(_ allocator: CFAllocator!, _ lcode: LangCode, _ rcode: RegionCode) -> CFLocaleIdentifier! { unready("the numbers that Mac OS 9 had for languages") }
public func CFLocaleCreateLocaleIdentifierFromWindowsLocaleCode(_ allocator: CFAllocator!, _ lcid: UInt32) -> CFLocaleIdentifier! { NSLocale.localeIdentifier(fromWindowsLocaleCode: lcid).map(name) }
public func CFLocaleGetWindowsLocaleCodeFromLocaleIdentifier(_ localeIdentifier: CFLocaleIdentifier!) -> UInt32 { NSLocale.windowsLocaleCode(fromLocaleIdentifier: localeIdentifier.rawValue as String) }
public func CFLocaleGetLanguageCharacterDirection(_ isoLangCode: CFString!) -> CFLocaleLanguageDirection { CFLocaleLanguageDirection(rawValue: CFIndex(NSLocale.characterDirection(forLanguage: isoLangCode as String).rawValue))! }
public func CFLocaleGetLanguageLineDirection(_ isoLangCode: CFString!) -> CFLocaleLanguageDirection { CFLocaleLanguageDirection(rawValue: CFIndex(NSLocale.lineDirection(forLanguage: isoLangCode as String).rawValue))! }
public func CFLocaleCreateComponentsFromLocaleIdentifier(_ allocator: CFAllocator!, _ localeID: CFLocaleIdentifier!) -> CFDictionary! { NSLocale.components(fromLocaleIdentifier: localeID.rawValue as String) as CFDictionary }
public func CFLocaleCreateLocaleIdentifierFromComponents(_ allocator: CFAllocator!, _ dictionary: CFDictionary!) -> CFLocaleIdentifier! { name(NSLocale.localeIdentifier(fromComponents: dictionary as? [String: String] ?? [:])) }
public func CFLocaleCreateCopy(_ allocator: CFAllocator!, _ locale: CFLocale!) -> CFLocale! { locale }
public func CFLocaleGetValue(_ locale: CFLocale!, _ key: CFLocaleKey!) -> CFTypeRef! { (key == .calendarIdentifier ? locale.calendarIdentifier : locale.object(forKey: key.own)) as CFTypeRef? }
public func CFLocaleCopyDisplayNameForPropertyValue(_ displayLocale: CFLocale!, _ key: CFLocaleKey!, _ value: CFString!) -> CFString! { displayLocale.displayName(forKey: key == .calendarIdentifier ? .calendar : key.own, value: value as String) as CFString? }

// MARK: What writes and reads dates

public enum CFDateFormatterStyle: CFIndex, Sendable { case noStyle, shortStyle, mediumStyle, longStyle, fullStyle }
public struct CFISO8601DateFormatOptions: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    private init(_ o: ISO8601DateFormatter.Options) { rawValue = o.rawValue }
    public static let withYear = Self(.withYear), withMonth = Self(.withMonth), withWeekOfYear = Self(.withWeekOfYear), withDay = Self(.withDay), withTime = Self(.withTime), withTimeZone = Self(.withTimeZone), withSpaceBetweenDateAndTime = Self(.withSpaceBetweenDateAndTime)
    public static let withDashSeparatorInDate = Self(.withDashSeparatorInDate), withColonSeparatorInTime = Self(.withColonSeparatorInTime), withColonSeparatorInTimeZone = Self(.withColonSeparatorInTimeZone), withFractionalSeconds = Self(.withFractionalSeconds)
    public static let withFullDate = Self(.withFullDate), withFullTime = Self(.withFullTime), withInternetDateTime = Self(.withInternetDateTime)
}
public struct CFDateFormatterKey: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: CFString
    public init(_ s: CFString) { rawValue = s }
    public init(rawValue s: CFString) { rawValue = s }
    private init(of s: String) { rawValue = ("kCFDateFormatter" + s) as CFString }
    public static let isLenient: Self! = Self(of: "IsLenientKey"), timeZone: Self! = Self(of: "TimeZoneKey"), calendarName: Self! = Self(of: "CalendarIdentifierKey"), calendar: Self! = Self(of: "CalendarKey"), defaultFormat: Self! = Self(of: "DefaultFormatKey"), twoDigitStartDate: Self! = Self(of: "TwoDigitStartDateKey")
    public static let defaultDate: Self! = Self(of: "DefaultDateKey"), gregorianStartDate: Self! = Self(of: "GregorianStartDateKey"), doesRelativeDateFormattingKey: Self! = Self(of: "DoesRelativeDateFormattingKey"), eraSymbols: Self! = Self(of: "EraSymbolsKey"), longEraSymbols: Self! = Self(of: "LongEraSymbolsKey")
    public static let monthSymbols: Self! = Self(of: "MonthSymbolsKey"), shortMonthSymbols: Self! = Self(of: "ShortMonthSymbolsKey"), veryShortMonthSymbols: Self! = Self(of: "VeryShortMonthSymbolsKey"), standaloneMonthSymbols: Self! = Self(of: "StandaloneMonthSymbolsKey")
    public static let shortStandaloneMonthSymbols: Self! = Self(of: "ShortStandaloneMonthSymbolsKey"), veryShortStandaloneMonthSymbols: Self! = Self(of: "VeryShortStandaloneMonthSymbolsKey"), weekdaySymbols: Self! = Self(of: "WeekdaySymbolsKey"), shortWeekdaySymbols: Self! = Self(of: "ShortWeekdaySymbolsKey")
    public static let veryShortWeekdaySymbols: Self! = Self(of: "VeryShortWeekdaySymbolsKey"), standaloneWeekdaySymbols: Self! = Self(of: "StandaloneWeekdaySymbolsKey"), shortStandaloneWeekdaySymbols: Self! = Self(of: "ShortStandaloneWeekdaySymbolsKey"), veryShortStandaloneWeekdaySymbols: Self! = Self(of: "VeryShortStandaloneWeekdaySymbolsKey")
    public static let quarterSymbols: Self! = Self(of: "QuarterSymbolsKey"), shortQuarterSymbols: Self! = Self(of: "ShortQuarterSymbolsKey"), standaloneQuarterSymbols: Self! = Self(of: "StandaloneQuarterSymbolsKey"), shortStandaloneQuarterSymbols: Self! = Self(of: "ShortStandaloneQuarterSymbolsKey")
    public static let amSymbol: Self! = Self(of: "AMSymbolKey"), pmSymbol: Self! = Self(of: "PMSymbolKey")
}
public final class CFDateFormatter: _CFKind, @unchecked Sendable {
    fileprivate let own: DateFormatter, iso: ISO8601DateFormatter?, format: String
    fileprivate init(_ f: DateFormatter, _ i: ISO8601DateFormatter? = nil) { (own, iso, format) = (f, i, f.dateFormat) }
    public var _cfType: CFTypeID { CFDateFormatterGetTypeID() }
}
private let dateLists: [CFDateFormatterKey: ReferenceWritableKeyPath<DateFormatter, [String]?>] = [
    .eraSymbols: \.eraSymbols, .longEraSymbols: \.longEraSymbols, .monthSymbols: \.monthSymbols, .shortMonthSymbols: \.shortMonthSymbols, .veryShortMonthSymbols: \.veryShortMonthSymbols, .standaloneMonthSymbols: \.standaloneMonthSymbols,
    .shortStandaloneMonthSymbols: \.shortStandaloneMonthSymbols, .veryShortStandaloneMonthSymbols: \.veryShortStandaloneMonthSymbols, .weekdaySymbols: \.weekdaySymbols, .shortWeekdaySymbols: \.shortWeekdaySymbols, .veryShortWeekdaySymbols: \.veryShortWeekdaySymbols,
    .standaloneWeekdaySymbols: \.standaloneWeekdaySymbols, .shortStandaloneWeekdaySymbols: \.shortStandaloneWeekdaySymbols, .veryShortStandaloneWeekdaySymbols: \.veryShortStandaloneWeekdaySymbols, .quarterSymbols: \.quarterSymbols,
    .shortQuarterSymbols: \.shortQuarterSymbols, .standaloneQuarterSymbols: \.standaloneQuarterSymbols, .shortStandaloneQuarterSymbols: \.shortStandaloneQuarterSymbols,
]
public func CFDateFormatterCreate(_ allocator: CFAllocator!, _ locale: CFLocale!, _ dateStyle: CFDateFormatterStyle, _ timeStyle: CFDateFormatterStyle) -> CFDateFormatter! {
    let f = DateFormatter()
    (f.locale, f.dateStyle, f.timeStyle) = (locale as Locale?, DateFormatter.Style(rawValue: UInt(dateStyle.rawValue))!, DateFormatter.Style(rawValue: UInt(timeStyle.rawValue))!)
    return CFDateFormatter(f)
}
public func CFDateFormatterCreateISO8601Formatter(_ allocator: CFAllocator!, _ formatOptions: CFISO8601DateFormatOptions) -> CFDateFormatter! {
    let i = ISO8601DateFormatter(), f = DateFormatter()
    i.formatOptions = ISO8601DateFormatter.Options(rawValue: formatOptions.rawValue)
    return CFDateFormatter(f, i)
}
public func CFDateFormatterCreateDateFormatFromTemplate(_ allocator: CFAllocator!, _ tmplate: CFString!, _ options: CFOptionFlags, _ locale: CFLocale!) -> CFString! { DateFormatter.dateFormat(fromTemplate: tmplate as String, options: Int(options), locale: locale as Locale?) as CFString? }
public func CFDateFormatterGetLocale(_ formatter: CFDateFormatter!) -> CFLocale! { formatter.own.locale as CFLocale? }
public func CFDateFormatterGetDateStyle(_ formatter: CFDateFormatter!) -> CFDateFormatterStyle { CFDateFormatterStyle(rawValue: CFIndex(formatter.own.dateStyle.rawValue))! }
public func CFDateFormatterGetTimeStyle(_ formatter: CFDateFormatter!) -> CFDateFormatterStyle { CFDateFormatterStyle(rawValue: CFIndex(formatter.own.timeStyle.rawValue))! }
public func CFDateFormatterGetFormat(_ formatter: CFDateFormatter!) -> CFString! { formatter.own.dateFormat as CFString? }
public func CFDateFormatterSetFormat(_ formatter: CFDateFormatter!, _ formatString: CFString!) { if let formatString { formatter.own.dateFormat = formatString as String } }
public func CFDateFormatterCreateStringWithDate(_ allocator: CFAllocator!, _ formatter: CFDateFormatter!, _ date: CFDate!) -> CFString! { (formatter.iso?.string(from: date as Date) ?? formatter.own.string(from: date as Date)) as CFString }
public func CFDateFormatterCreateStringWithAbsoluteTime(_ allocator: CFAllocator!, _ formatter: CFDateFormatter!, _ at: CFAbsoluteTime) -> CFString! { CFDateFormatterCreateStringWithDate(allocator, formatter, CFDateCreate(nil, at)) }
/// The range says where to read, and then what was read.
public func CFDateFormatterGetAbsoluteTimeFromString(_ formatter: CFDateFormatter!, _ string: CFString!, _ rangep: UnsafeMutablePointer<CFRange>!, _ atp: UnsafeMutablePointer<CFAbsoluteTime>!) -> Bool {
    let r = rangep?.pointee ?? CFRange(location: 0, length: string.length)
    let text = string.substring(with: r.own)
    if let iso = formatter.iso {
        guard let d = iso.date(from: text) else { return false }
        atp?.pointee = d.timeIntervalSinceReferenceDate
        return true
    }
    // The longest beginning that is a date
    for n in (rangep == nil ? [r.length] : Array((1...max(1, r.length)).reversed())) where n <= r.length {
        guard let d = formatter.own.date(from: (text as NSString).substring(to: n)) else { continue }
        rangep?.pointee.length = n
        atp?.pointee = d.timeIntervalSinceReferenceDate
        return true
    }
    return false
}
public func CFDateFormatterCreateDateFromString(_ allocator: CFAllocator!, _ formatter: CFDateFormatter!, _ string: CFString!, _ rangep: UnsafeMutablePointer<CFRange>!) -> CFDate! { var t = 0.0; return CFDateFormatterGetAbsoluteTimeFromString(formatter, string, rangep, &t) ? CFDateCreate(nil, t) : nil }
public func CFDateFormatterCopyProperty(_ formatter: CFDateFormatter!, _ key: CFDateFormatterKey!) -> CFTypeRef! {
    let f = formatter.own
    if let list = dateLists[key] { return f[keyPath: list] as CFTypeRef? }
    switch key {
    case .isLenient: return f.isLenient as CFTypeRef
    case .timeZone: return (formatter.iso?.timeZone ?? f.timeZone) as CFTypeRef?
    case .calendar: return f.calendar as CFTypeRef?
    case .calendarName: return (f.calendar as NSCalendar).calendarIdentifier.rawValue as CFTypeRef
    case .defaultFormat: return formatter.format as CFTypeRef
    case .twoDigitStartDate: return f.twoDigitStartDate as CFTypeRef?
    case .defaultDate: return f.defaultDate as CFTypeRef?
    case .gregorianStartDate: return f.gregorianStartDate as CFTypeRef?
    case .doesRelativeDateFormattingKey: return f.doesRelativeDateFormatting as CFTypeRef
    case .amSymbol: return f.amSymbol as CFTypeRef?
    case .pmSymbol: return f.pmSymbol as CFTypeRef?
    default: return nil
    }
}
public func CFDateFormatterSetProperty(_ formatter: CFDateFormatter!, _ key: CFString!, _ value: CFTypeRef!) {
    let f = formatter.own, key = CFDateFormatterKey(key)
    if let list = dateLists[key] { f[keyPath: list] = value as? [String]; return }
    switch key {
    case .isLenient: f.isLenient = value as? Bool ?? false
    case .timeZone: f.timeZone = value as? TimeZone; formatter.iso?.timeZone = value as? TimeZone
    case .calendar: f.calendar = value as? Calendar
    case .calendarName: if let s = value as? String { f.calendar = NSCalendar(calendarIdentifier: NSCalendar.Identifier(s)) as Calendar? }
    case .twoDigitStartDate: f.twoDigitStartDate = value as? Date
    case .defaultDate: f.defaultDate = value as? Date
    case .gregorianStartDate: f.gregorianStartDate = value as? Date
    case .doesRelativeDateFormattingKey: f.doesRelativeDateFormatting = value as? Bool ?? false
    case .amSymbol: f.amSymbol = value as? String
    case .pmSymbol: f.pmSymbol = value as? String
    // The usual format of its styles can only be read.
    default: break
    }
}

// MARK: What writes and reads numbers

public enum CFNumberFormatterStyle: CFIndex, Sendable { case noStyle, decimalStyle, currencyStyle, percentStyle, scientificStyle, spellOutStyle, ordinalStyle, currencyISOCodeStyle = 8, currencyPluralStyle, currencyAccountingStyle }
public enum CFNumberFormatterRoundingMode: CFIndex, Sendable { case roundCeiling, roundFloor, roundDown, roundUp, roundHalfEven, roundHalfDown, roundHalfUp }
public enum CFNumberFormatterPadPosition: CFIndex, Sendable { case beforePrefix, afterPrefix, beforeSuffix, afterSuffix }
public struct CFNumberFormatterOptionFlags: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let parseIntegersOnly = Self(rawValue: 1) }
public struct CFNumberFormatterKey: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: CFString
    public init(_ s: CFString) { rawValue = s }
    public init(rawValue s: CFString) { rawValue = s }
    private init(of s: String) { rawValue = ("kCFNumberFormatter" + s) as CFString }
    public static let currencyCode: Self! = Self(of: "CurrencyCodeKey"), decimalSeparator: Self! = Self(of: "DecimalSeparatorKey"), currencyDecimalSeparator: Self! = Self(of: "CurrencyDecimalSeparatorKey"), alwaysShowDecimalSeparator: Self! = Self(of: "AlwaysShowDecimalSeparatorKey")
    public static let groupingSeparator: Self! = Self(of: "GroupingSeparatorKey"), useGroupingSeparator: Self! = Self(of: "UseGroupingSeparatorKey"), percentSymbol: Self! = Self(of: "PercentSymbolKey"), zeroSymbol: Self! = Self(of: "ZeroSymbolKey"), naNSymbol: Self! = Self(of: "NaNSymbolKey")
    public static let infinitySymbol: Self! = Self(of: "InfinitySymbolKey"), minusSign: Self! = Self(of: "MinusSignKey"), plusSign: Self! = Self(of: "PlusSignKey"), currencySymbol: Self! = Self(of: "CurrencySymbolKey"), exponentSymbol: Self! = Self(of: "ExponentSymbolKey")
    public static let minIntegerDigits: Self! = Self(of: "MinIntegerDigitsKey"), maxIntegerDigits: Self! = Self(of: "MaxIntegerDigitsKey"), minFractionDigits: Self! = Self(of: "MinFractionDigitsKey"), maxFractionDigits: Self! = Self(of: "MaxFractionDigitsKey"), groupingSize: Self! = Self(of: "GroupingSizeKey")
    public static let secondaryGroupingSize: Self! = Self(of: "SecondaryGroupingSizeKey"), roundingMode: Self! = Self(of: "RoundingModeKey"), roundingIncrement: Self! = Self(of: "RoundingIncrementKey"), formatWidth: Self! = Self(of: "FormatWidthKey"), paddingPosition: Self! = Self(of: "PaddingPositionKey")
    public static let paddingCharacter: Self! = Self(of: "PaddingCharacterKey"), defaultFormat: Self! = Self(of: "DefaultFormatKey"), multiplier: Self! = Self(of: "MultiplierKey"), positivePrefix: Self! = Self(of: "PositivePrefixKey"), positiveSuffix: Self! = Self(of: "PositiveSuffixKey")
    public static let negativePrefix: Self! = Self(of: "NegativePrefixKey"), negativeSuffix: Self! = Self(of: "NegativeSuffixKey"), perMillSymbol: Self! = Self(of: "PerMillSymbolKey"), internationalCurrencySymbol: Self! = Self(of: "InternationalCurrencySymbolKey")
    public static let currencyGroupingSeparator: Self! = Self(of: "CurrencyGroupingSeparatorKey"), isLenient: Self! = Self(of: "IsLenientKey"), useSignificantDigits: Self! = Self(of: "UseSignificantDigitsKey"), minSignificantDigits: Self! = Self(of: "MinSignificantDigitsKey")
    public static let maxSignificantDigits: Self! = Self(of: "MaxSignificantDigitsKey"), minGroupingDigits: Self! = Self(of: "MinGroupingDigitsKey")
}
public final class CFNumberFormatter: _CFKind, @unchecked Sendable {
    fileprivate let own = NumberFormatter(), format: String
    fileprivate init(_ l: Locale?, _ s: NumberFormatter.Style) { (own.locale, own.numberStyle) = (l, s); format = own.positiveFormat ?? "" }
    public var _cfType: CFTypeID { CFNumberFormatterGetTypeID() }
}
private let numberTexts: [CFNumberFormatterKey: ReferenceWritableKeyPath<NumberFormatter, String?>] = [
    .currencyCode: \.currencyCode, .decimalSeparator: \.decimalSeparator, .currencyDecimalSeparator: \.currencyDecimalSeparator, .groupingSeparator: \.groupingSeparator, .percentSymbol: \.percentSymbol, .zeroSymbol: \.zeroSymbol, .naNSymbol: \.notANumberSymbol,
    .minusSign: \.minusSign, .plusSign: \.plusSign, .currencySymbol: \.currencySymbol, .exponentSymbol: \.exponentSymbol, .paddingCharacter: \.paddingCharacter, .positivePrefix: \.positivePrefix, .positiveSuffix: \.positiveSuffix,
    .negativePrefix: \.negativePrefix, .negativeSuffix: \.negativeSuffix, .perMillSymbol: \.perMillSymbol, .internationalCurrencySymbol: \.internationalCurrencySymbol, .currencyGroupingSeparator: \.currencyGroupingSeparator,
]
private let numberCounts: [CFNumberFormatterKey: ReferenceWritableKeyPath<NumberFormatter, Int>] = [
    .minIntegerDigits: \.minimumIntegerDigits, .maxIntegerDigits: \.maximumIntegerDigits, .minFractionDigits: \.minimumFractionDigits, .maxFractionDigits: \.maximumFractionDigits, .groupingSize: \.groupingSize, .secondaryGroupingSize: \.secondaryGroupingSize,
    .formatWidth: \.formatWidth, .minSignificantDigits: \.minimumSignificantDigits, .maxSignificantDigits: \.maximumSignificantDigits, .minGroupingDigits: \.minimumGroupingDigits,
]
private let numberSwitches: [CFNumberFormatterKey: ReferenceWritableKeyPath<NumberFormatter, Bool>] = [.alwaysShowDecimalSeparator: \.alwaysShowsDecimalSeparator, .useGroupingSeparator: \.usesGroupingSeparator, .isLenient: \.isLenient, .useSignificantDigits: \.usesSignificantDigits]
public func CFNumberFormatterCreate(_ allocator: CFAllocator!, _ locale: CFLocale!, _ style: CFNumberFormatterStyle) -> CFNumberFormatter! { CFNumberFormatter(locale as Locale?, NumberFormatter.Style(rawValue: UInt(style.rawValue))!) }
public func CFNumberFormatterGetLocale(_ formatter: CFNumberFormatter!) -> CFLocale! { formatter.own.locale as CFLocale? }
public func CFNumberFormatterGetStyle(_ formatter: CFNumberFormatter!) -> CFNumberFormatterStyle { CFNumberFormatterStyle(rawValue: CFIndex(formatter.own.numberStyle.rawValue))! }
public func CFNumberFormatterGetFormat(_ formatter: CFNumberFormatter!) -> CFString! { formatter.own.format as CFString }
public func CFNumberFormatterSetFormat(_ formatter: CFNumberFormatter!, _ formatString: CFString!) { formatter.own.format = formatString as String }
public func CFNumberFormatterCreateStringWithNumber(_ allocator: CFAllocator!, _ formatter: CFNumberFormatter!, _ number: CFNumber!) -> CFString! { formatter.own.string(from: number) as CFString? }
public func CFNumberFormatterCreateStringWithValue(_ allocator: CFAllocator!, _ formatter: CFNumberFormatter!, _ numberType: CFNumberType, _ valuePtr: UnsafeRawPointer!) -> CFString! { formatter.own.string(from: CFNumberCreate(nil, numberType, valuePtr)) as CFString? }
/// The range says where to read, and then what was read.
public func CFNumberFormatterCreateNumberFromString(_ allocator: CFAllocator!, _ formatter: CFNumberFormatter!, _ string: CFString!, _ rangep: UnsafeMutablePointer<CFRange>!, _ options: CFOptionFlags) -> CFNumber! {
    let f = formatter.own, r = rangep?.pointee ?? CFRange(location: 0, length: string.length), floats = f.allowsFloats
    if options & 1 != 0 { f.allowsFloats = false }
    defer { f.allowsFloats = floats }
    var out: AnyObject?, read = NSRange(location: 0, length: r.length)
    guard (try? f.getObjectValue(&out, for: string.substring(with: r.own), range: &read)) != nil, let n = out as? NSNumber else { return nil }
    rangep?.pointee = CFRange(location: r.location + read.location, length: read.length)
    return n
}
public func CFNumberFormatterGetValueFromString(_ formatter: CFNumberFormatter!, _ string: CFString!, _ rangep: UnsafeMutablePointer<CFRange>!, _ numberType: CFNumberType, _ valuePtr: UnsafeMutableRawPointer!) -> Bool {
    guard let n = CFNumberFormatterCreateNumberFromString(nil, formatter, string, rangep, 0) else { return false }
    return CFNumberGetValue(n, numberType, valuePtr)
}
/// How many digits money of a kind has behind the point, and to what it is rounded
public func CFNumberFormatterGetDecimalInfoForCurrencyCode(_ currencyCode: CFString!, _ defaultFractionDigits: UnsafeMutablePointer<Int32>!, _ roundingIncrement: UnsafeMutablePointer<Double>!) -> Bool {
    let f = NumberFormatter()
    (f.locale, f.numberStyle, f.currencyCode) = (Locale(identifier: "en_US"), .currency, currencyCode as String)
    defaultFractionDigits?.pointee = Int32(f.maximumFractionDigits)
    roundingIncrement?.pointee = f.roundingIncrement.doubleValue
    return true
}
public func CFNumberFormatterCopyProperty(_ formatter: CFNumberFormatter!, _ key: CFNumberFormatterKey!) -> CFTypeRef! {
    let f = formatter.own
    if let k = numberTexts[key] { return f[keyPath: k] as CFTypeRef? }
    if let k = numberCounts[key] { return f[keyPath: k] as CFTypeRef }
    if let k = numberSwitches[key] { return f[keyPath: k] as CFTypeRef }
    switch key {
    case .infinitySymbol: return f.positiveInfinitySymbol as CFTypeRef
    case .roundingMode: return Int(f.roundingMode.rawValue) as CFTypeRef
    case .paddingPosition: return Int(f.paddingPosition.rawValue) as CFTypeRef
    case .roundingIncrement: return f.roundingIncrement
    case .multiplier: return f.multiplier
    case .defaultFormat: return formatter.format as CFTypeRef
    default: return nil
    }
}
public func CFNumberFormatterSetProperty(_ formatter: CFNumberFormatter!, _ key: CFNumberFormatterKey!, _ value: CFTypeRef!) {
    let f = formatter.own, n = value as? NSNumber
    if let k = numberTexts[key] { f[keyPath: k] = value as? String; return }
    if let k = numberCounts[key] { if let n { f[keyPath: k] = n.intValue }; return }
    if let k = numberSwitches[key] { if let n { f[keyPath: k] = n.boolValue }; return }
    switch key {
    case .infinitySymbol: if let s = value as? String { (f.positiveInfinitySymbol, f.negativeInfinitySymbol) = (s, f.minusSign + s) }
    case .roundingMode: if let n, let m = NumberFormatter.RoundingMode(rawValue: UInt(n.intValue)) { f.roundingMode = m }
    case .paddingPosition: if let n, let p = NumberFormatter.PadPosition(rawValue: UInt(n.intValue)) { f.paddingPosition = p }
    case .roundingIncrement: f.roundingIncrement = n
    case .multiplier: f.multiplier = n
    // The usual format of its style can only be read.
    default: break
    }
}
