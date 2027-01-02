public struct TimeZone: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSTimeZone
    public typealias NameStyle = NSTimeZone.NameStyle
    let zone: Zone
    var auto = false

    public init?(identifier: String) { guard let z = Zone.of(identifier) else { return nil }; zone = z }
    public init?(secondsFromGMT s: Int) { guard abs(s) <= 18 * 3600 else { return nil }; zone = Zone.fixed(s) }
    public init?(abbreviation: String) { guard let id = TimeZone.abbreviationDictionary[abbreviation], let z = Zone.of(id) ?? Zone.offset(abbreviation) else { guard let z = Zone.offset(abbreviation) else { return nil }; zone = z; return }; zone = z }
    private init(_ z: Zone) { zone = z }

    public static let gmt = TimeZone(Zone.fixed(0))
    nonisolated(unsafe) static var chosen: TimeZone?
    public static var current: TimeZone { chosen ?? TimeZone(Zone.system) }
    public static var autoupdatingCurrent: TimeZone { var t = current; t.auto = true; return t }

    public var identifier: String { zone.id }
    public func secondsFromGMT(for d: Date = Date()) -> Int { zone.at(d.seconds).offset }
    public func isDaylightSavingTime(for d: Date = Date()) -> Bool { zone.at(d.seconds).summer }
    public func daylightSavingTimeOffset(for d: Date = Date()) -> TimeInterval { isDaylightSavingTime(for: d) ? Double(zone.saving(d.seconds)) : 0 }
    public func nextDaylightSavingTimeTransition(after d: Date) -> Date? { zone.next(d.seconds).map { Date(timeIntervalSinceReferenceDate: Double($0)) } }
    public var nextDaylightSavingTimeTransition: Date? { nextDaylightSavingTimeTransition(after: Date()) }
    /// By what the zone does today, though it did otherwise then.
    public func abbreviation(for d: Date = Date()) -> String? { zone.name(Date().seconds, short: true, generic: false, .current, summer: isDaylightSavingTime(for: d)) }
    public func localizedName(for style: NameStyle, locale: Locale?) -> String? {
        let l = locale ?? .current, now = Date().seconds
        switch style {
        case .standard: return zone.name(now, short: false, generic: false, l, summer: false)
        case .shortStandard: return zone.name(now, short: true, generic: false, l, summer: false)
        case .daylightSaving: return zone.name(now, short: false, generic: false, l, summer: true)
        case .shortDaylightSaving: return zone.name(now, short: true, generic: false, l, summer: true)
        case .generic: return zone.name(now, short: false, generic: true, l)
        case .shortGeneric: return zone.name(now, short: true, generic: true, l)
        }
    }
    public static var knownTimeZoneIdentifiers: [String] { Zone.all }
    public static var timeZoneDataVersion: String { Zone.version }
    nonisolated(unsafe) public static var abbreviationDictionary: [String: String] = Dictionary(uniqueKeysWithValues: """
        ADT America/Halifax,AKDT America/Juneau,AKST America/Juneau,ART America/Argentina/Buenos_Aires,AST America/Halifax,BDT Asia/Dhaka,BRST America/Sao_Paulo,BRT America/Sao_Paulo,BST Europe/London,CAT Africa/Harare,CDT America/Chicago,\
        CEST Europe/Paris,CET Europe/Paris,CLST America/Santiago,CLT America/Santiago,COT America/Bogota,CST America/Chicago,EAT Africa/Addis_Ababa,EDT America/New_York,EEST Europe/Athens,EET Europe/Athens,EST America/New_York,\
        GMT GMT,GST Asia/Dubai,HKT Asia/Hong_Kong,HST Pacific/Honolulu,ICT Asia/Bangkok,IRST Asia/Tehran,IST Asia/Kolkata,JST Asia/Tokyo,KST Asia/Seoul,MDT America/Denver,MSD Europe/Moscow,MSK Europe/Moscow,MST America/Phoenix,\
        NDT America/St_Johns,NST America/St_Johns,NZDT Pacific/Auckland,NZST Pacific/Auckland,PDT America/Los_Angeles,PET America/Lima,PHT Asia/Manila,PKT Asia/Karachi,PST America/Los_Angeles,SGT Asia/Singapore,TRT Europe/Istanbul,\
        UTC UTC,WAT Africa/Lagos,WEST Europe/Lisbon,WET Europe/Lisbon,WIT Asia/Jakarta
        """.split(separator: ",").map { let p = $0.split(separator: " "); return (String(p[0]), String(p[1])) })

    public static func == (a: TimeZone, b: TimeZone) -> Bool { a.auto == b.auto && (a.zone === b.zone || a.identifier == b.identifier) }
    public func hash(into h: inout Hasher) { h.combine(auto); if !auto { h.combine(identifier) } }
    public var description: String { auto ? "autoupdating \(identifier)" : identifier.hasPrefix("GMT") && identifier != "GMT0" ? "GMT (\(secondsFromGMT()))" : identifier }
    public var debugDescription: String { description }
    private enum Keys: String, CodingKey { case identifier, autoupdating }
    public init(from decoder: any Decoder) throws {
        let all = try decoder.container(keyedBy: Keys.self)
        if try all.decodeIfPresent(Bool.self, forKey: .autoupdating) == true { self = .autoupdatingCurrent; return }
        guard let t = TimeZone(identifier: try all.decode(String.self, forKey: .identifier)) else { throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Invalid TimeZone identifier.")) }
        self = t
    }
    public func encode(to encoder: any Encoder) throws { var all = encoder.container(keyedBy: Keys.self); try all.encode(identifier, forKey: .identifier); if auto { try all.encode(true, forKey: .autoupdating) } }
}
extension Date { var seconds: Int { let t = timeIntervalSinceReferenceDate; return t.isNaN ? 0 : t > 1e15 ? 1_000_000_000_000_000 : t < -1e15 ? -1_000_000_000_000_000 : Int(t.rounded(.down)) } }

/// The offsets that a place had, has and will have. All times are seconds from 2001 in GMT.
final class Zone: @unchecked Sendable {
    struct Kind { var offset: Int, summer: Bool, short: String }
    let id: String
    private var times: [Int64] = [], after: [UInt8] = [], kinds: [Kind] = []
    /// What goes on from the last of them.
    private var rule: Rule?

    struct Rule {
        struct Day { var month = 0, week = 0, weekday = 0, day = -1, time = 7200
            /// Seconds from the start of 2001 to it, by the clock on the wall.
            func at(_ year: Int) -> Int {
                let first: Int
                if month > 0 {
                    let one = Civil.day(year, month, 1, julian: false), skip = (weekday + 1 - Civil.weekday(one) + 7) % 7
                    var d = skip + 7 * (week - 1)
                    while d >= Civil.length(year, month, julian: false) { d -= 7 }
                    first = one + d
                } else { first = Civil.day(year, 1, 1, julian: false) + day }
                return first * 86400 + time
            }
        }
        var winter: Kind, summer: Kind?, start = Day(), end = Day()
        func at(_ t: Int) -> Kind {
            guard let summer else { return winter }
            let year = Civil.date(Civil.floor(t + winter.offset, 86400), julian: false).0
            let a = start.at(year) - winter.offset, b = end.at(year) - summer.offset
            return (a < b ? t >= a && t < b : t >= a || t < b) ? summer : winter
        }
        func next(_ t: Int) -> Int? {
            guard let summer else { return nil }
            let year = Civil.date(Civil.floor(t + winter.offset, 86400), julian: false).0
            return (year - 1...year + 1).flatMap { [start.at($0) - winter.offset, end.at($0) - summer.offset] }.sorted().first { $0 > t }
        }
        /// `EST5EDT,M3.2.0,M11.1.0`
        init?(_ said: Substring) {
            var s = said
            func name() -> String {
                if s.first == "<" { let n = s.dropFirst().prefix { $0 != ">" }; s = s.dropFirst(n.count + 2); return String(n) }
                let n = s.prefix { $0.isLetter }; s = s.dropFirst(n.count); return String(n)
            }
            func number() -> Int { let n = s.prefix { $0.isNumber }; s = s.dropFirst(n.count); return Int(n) ?? 0 }
            func time() -> Int {
                var sign = 1
                if s.first == "-" { sign = -1; s = s.dropFirst() } else if s.first == "+" { s = s.dropFirst() }
                var t = number() * 3600
                if s.first == ":" { s = s.dropFirst(); t += number() * 60; if s.first == ":" { s = s.dropFirst(); t += number() } }
                return sign * t
            }
            func day() -> Day {
                var d = Day()
                if s.first == "," { s = s.dropFirst() }
                if s.first == "M" { s = s.dropFirst(); d.month = number(); s = s.dropFirst(); d.week = number(); s = s.dropFirst(); d.weekday = number() }
                else if s.first == "J" { s = s.dropFirst(); d.day = number() - 1 } else { d.day = number() }
                if s.first == "/" { s = s.dropFirst(); d.time = time() }
                return d
            }
            let first = name()
            guard !s.isEmpty else { return nil }
            winter = Kind(offset: -time(), summer: false, short: first)
            guard !s.isEmpty else { return }
            let second = name()
            var offset = winter.offset + 3600
            if let c = s.first, c != "," { offset = -time() }
            summer = Kind(offset: offset, summer: true, short: second)
            start = day(); end = day()
        }
    }

    private static let summery: Set = ["America/Coyhaique", "America/Edmonton", "America/Inuvik", "America/Punta_Arenas", "America/Rainy_River", "America/Vancouver", "America/Winnipeg", "America/Yellowknife", "Canada/Central", "Canada/Mountain", "Canada/Pacific"]
    private init(id: String, kind: Kind) { self.id = id; kinds = [kind] }
    private init?(id: String, file: [UInt8]) {
        self.id = id
        func int(_ i: Int, _ n: Int) -> Int64 { var v: Int64 = file[i] >= 128 ? -1 : 0; for k in 0..<n { v = v << 8 | Int64(file[i + k]) }; return v }
        guard file.count > 44, file.starts(with: "TZif".utf8) else { return nil }
        var at = 0, wide = 4
        func counts() -> [Int] { (0..<6).map { Int(int(at + 20 + 4 * $0, 4)) } }
        var n = counts()
        if file[4] >= 50 {
            // The second half has the same with times of 64 bits.
            at = 44 + n[3] * 5 + n[4] * 6 + n[5] + n[2] * 8 + n[1] + n[0]; wide = 8
            guard file.count > at + 44 else { return nil }
            n = counts()
        }
        let (isut, isstd, leap, time, type, char) = (n[0], n[1], n[2], n[3], n[4], n[5])
        let from = at + 44, types = from + time * (wide + 1), names = types + type * 6
        guard file.count >= names + char + leap * (wide + 4) + isstd + isut, type > 0 else { return nil }
        times.reserveCapacity(time)
        for i in 0..<time { times.append(int(from + i * wide, wide) - 978307200) }
        after = Array(file[(from + time * wide)..<types])
        for i in 0..<type {
            let p = types + i * 6, name = names + Int(file[p + 5])
            kinds.append(Kind(offset: Int(int(p, 4)), summer: file[p + 4] != 0, short: String(decoding: file[name...].prefix { $0 != 0 }, as: UTF8.self)))
        }
        defer {
            // For an iPhone these go on in summer, where the law has made it the time of the whole year.
            if Zone.summery.contains(id), after.count > 1 { times.removeLast(); after.removeLast(); rule = nil }
        }
        if wide == 8 { rule = Rule(Substring(decoding: file[(names + char + leap * 12 + isstd + isut + 1)...].prefix { $0 != 10 }, as: UTF8.self)) }
    }

    private func place(_ t: Int) -> Int { var low = 0, high = times.count; while low < high { let m = (low + high) / 2; if Int(times[m]) <= t { low = m + 1 } else { high = m } }; return low }
    func at(_ t: Int) -> Kind {
        guard let last = times.last else { return rule?.at(t) ?? kinds[0] }
        if t >= Int(last), let rule { return rule.at(t) }
        let i = place(t)
        return i > 0 ? kinds[Int(after[i - 1])] : kinds.first { !$0.summer } ?? kinds[0]
    }
    /// When it changes after a time.
    func next(_ t: Int) -> Int? {
        var i = place(t)
        while i < times.count { let was = i > 0 ? kinds[Int(after[i - 1])] : kinds[0], new = kinds[Int(after[i])]; if was.offset != new.offset || was.summer != new.summer { return Int(times[i]) }; i += 1 }
        return rule?.next(max(t, times.last.map { Int($0) } ?? t))
    }
    /// When it last changed, by a time.
    private func last(_ t: Int) -> Int? {
        if let rule, rule.summer != nil, t >= Int(times.last ?? .min) { return [rule.next(t - 300 * 86400), rule.next(t - 200 * 86400), rule.next(t - 100 * 86400)].compactMap { $0 }.filter { $0 <= t }.max() }
        let i = place(t)
        return i > 0 ? Int(times[i - 1]) : nil
    }
    func saving(_ t: Int) -> Int {
        let now = at(t)
        guard now.summer else { return 0 }
        var probe = t
        for _ in 0..<4 { guard let n = next(probe) else { break }; let k = at(n); if !k.summer { return now.offset - k.offset }; probe = n }
        return 3600
    }
    /// From the clock on the wall to GMT. A time that comes twice is the first or the last; one that never comes is read by the offset before it.
    func gmt(_ wall: Int, last: Bool = false) -> Int {
        // No offset is of more than a day, so the ones that count are those of a day before and after.
        let a = at(wall - 86400).offset, b = at(wall + 86400).offset
        if a == b { let t = wall - a; if at(t).offset == a { return t } }
        let first = wall - max(a, b), second = wall - min(a, b)
        let fits = [first, second].filter { at($0).offset == wall - $0 }
        if let t = last ? fits.last : fits.first { return t }
        return wall - at(first).offset
    }

    // MARK: Where they come from

    nonisolated(unsafe) private static var known: [String: Zone] = [:]
    static func of(_ id: String) -> Zone? {
        if let z = known[id] { return z }
        var made: Zone?
        if ["GMT", "UTC", "GMT+0", "GMT-0"].contains(id) { made = fixed(0) } else if !id.isEmpty, id.utf8.allSatisfy({ URLParts.allowed($0, 16) || $0 == 95 || $0 == 47 }), !id.contains("..") {
            let file = _zoneBytes(0, id)
            if !file.isEmpty { made = Zone(id: id, file: file) }
        }
        guard let z = made ?? (id.hasPrefix("GMT") || id.hasPrefix("UTC") ? offset(id) : nil) else { return nil }
        known[id] = z
        return z
    }
    static func fixed(_ s: Int) -> Zone {
        let m = (abs(s) + 30) / 60, sign = s < 0 ? "-" : "+"
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        let id = m == 0 ? "GMT" : "GMT\(sign)\(two(m / 60))\(two(m % 60))"
        if let z = known[id], z.kinds[0].offset == s { return z }
        let z = Zone(id: id, kind: Kind(offset: s, summer: false, short: id))
        if s % 60 == 0 { known[id] = z }
        return z
    }
    /// `GMT-3`, `GMT+0530`, `GMT+5:30`
    static func offset(_ s: String) -> Zone? {
        var rest = s.utf8[...]
        guard rest.starts(with: "GMT".utf8) || rest.starts(with: "UTC".utf8) else { return nil }
        rest = rest.dropFirst(3)
        guard let sign = rest.popFirst() else { return fixed(0) }
        guard sign == 43 || sign == 45 else { return nil }
        let digits = rest.filter { $0 != 58 }
        guard !digits.isEmpty, digits.count <= 4, digits.allSatisfy({ $0 >= 48 && $0 <= 57 }) else { return nil }
        let v = digits.reduce(0) { $0 * 10 + Int($1 - 48) }, t = digits.count <= 2 ? v * 3600 : v / 100 * 3600 + v % 100 * 60
        return t % 3600 < 3600 && t <= 18 * 3600 ? fixed(sign == 45 ? -t : t) : nil
    }
    static func reset() { found = nil }
    nonisolated(unsafe) private static var found: Zone?
    static var system: Zone {
        if let found { return found }
        var z: Zone?
        if let tz = ProcessInfo.processInfo.environment["TZ"], !tz.isEmpty {
            let name = tz.hasPrefix(":") ? String(tz.dropFirst()) : tz
            z = of(name.range(of: "zoneinfo/", options: [.literal, .backwards]).map { String(name[$0.upperBound...]) } ?? name)
        }
        if z == nil {
            let real = Paths.real("/etc/localtime")
            if let r = real.range(of: "zoneinfo/", options: [.literal, .backwards]) { z = of(String(real[r.upperBound...])) }
        }
        found = z ?? fixed(0)
        return found!
    }
    static var version: String { String(decoding: _zoneBytes(2), as: UTF8.self) }
    static let all: [String] = String(decoding: _zoneBytes(1), as: UTF8.self).split(separator: "\n").map(String.init)

    // MARK: What they are called

    /// What CLDR calls it, which is often the name that it had first.
    lazy var known: String = LocaleText.world("zones", id) ?? id
    private lazy var meta: String? = id == "GMT" || id == "GMT0" ? "GMT" : LocaleText.world("metas").first { $0.drop { $0 != "~" }.dropFirst().split(separator: ",").contains { $0 == known } }.map { String($0.prefix { $0 != "~" }) }
    /// What it went by then, when that was another.
    private func meta(_ t: Int) -> String? {
        for (name, end) in formers where (t + 978_307_200) / 60 < end { return name.isEmpty ? nil : name }
        return meta
    }
    private lazy var formers: [(String, Int)] = (LocaleText.world("formers", known) ?? "").split(separator: ",").map { let p = $0.split(separator: "<", omittingEmptySubsequences: false); return (String(p[0]), Int(p[1])!) }

    func name(_ t: Int, short: Bool, generic: Bool, _ locale: Locale, summer wanted: Bool? = nil, place: Bool = false) -> String {
        let now = at(t), summer = wanted ?? now.summer, somewhere = known.contains("/") && !known.hasPrefix("Etc/")
        let from = short ? 3 : 0, slot = from + (generic ? 0 : summer ? 2 : 1)
        if known == "Etc/UTC", short, !generic, !summer { return "UTC" }
        // A few have a name that no other has, as British Summer Time, and then none by what they share with others.
        if !place, let own = locale.held.find("z/" + known), !own[generic && known == "Pacific/Honolulu" ? from + 1 : slot].isEmpty { return own[generic && known == "Pacific/Honolulu" ? from + 1 : slot] }
        let alone = ["Europe/London", "Europe/Dublin", "Europe/Guernsey", "Europe/Isle_of_Man", "Europe/Jersey"].contains(known) || known == "Pacific/Honolulu" && (short || summer)
        if !place, !alone, let meta = meta(t), let all = locale.held.find("z" + meta) {
            if generic, somewhere || !all[from].isEmpty || !all[from + 1].isEmpty {
                // Where the clock hasn't moved within half a year and won't, what it always shows is its name.
                let reach = 15_897_600, moved = now.summer || last(t).map { t - $0 < reach && at($0 - 1).summer } ?? false || next(t).map { $0 - t < reach && at($0).summer } ?? false
                if !moved, !all[from + 1].isEmpty, all[from + 1] != all[from] { return all[from + 1] }
                guard !all[from].isEmpty else { return Zone.place(known, locale) }
                // One whose clock shows something else than most of them do says where it is.
                let whose = Zone.whose[meta + "~" + (locale.held.region ?? LocaleData.likely(locale.held.language ?? "en", nil, nil)[2])] ?? Zone.whose[meta + "~001"]
                guard let whose, whose != known, let golden = Zone.of(whose), golden.at(golden.gmt(t + now.offset)).offset != now.offset || golden.at(golden.gmt(t + now.offset)).summer != now.summer else { return all[from] }
                let country = Zone.whose.first { $0.value == known && $0.key.hasPrefix(meta + "~") && !$0.key.hasSuffix("~001") }.map { String($0.key.dropFirst(meta.count + 1)) }
                let name = country.flatMap { locale.held.name("Nr", $0) } ?? Zone.city(known, locale)
                return locale.held.list("z")[6].replacingOccurrences(of: "{0}", with: name).replacingOccurrences(of: "{1}", with: all[from])
            }
            if !all[slot].isEmpty { return all[slot] }
        }
        if generic, somewhere { return Zone.place(known, locale) }
        // What it goes by in summer, when it has any nowadays.
        let plain = now.offset - (now.summer ? saving(t) : 0)
        return Zone.gmtName(wanted == nil ? now.offset : summer ? next(t).map { max(now.offset, at($0).offset) } ?? plain : plain, short: short, locale)
    }
    /// Whose clock tells the time of a name that many share: by that name, `~` and the country, 001 for the world.
    private static let whose = Dictionary(uniqueKeysWithValues: LocaleText.world("meant").map { let p = $0.split(separator: "~").map(String.init); return (p[0] + "~" + p[1], p[2]) })
    /// By its country when that has no other, or else by its city.
    private static func place(_ id: String, _ locale: Locale) -> String {
        let name = soles[id].flatMap { locale.held.name("Nr", $0) } ?? city(id, locale)
        return locale.held.list("z")[3].replacingOccurrences(of: "{0}", with: name)
    }
    /// The country of each zone that is its only one, by what CLDR calls the zone.
    private static let soles = Dictionary(uniqueKeysWithValues: LocaleText.world("sole").map { let p = $0.split(separator: "~").map(String.init); return (LocaleText.world("zones", p[0]) ?? p[0], p[1]) })
    static func city(_ id: String, _ locale: Locale) -> String { locale.held.name("zc", id.contains("/") && !id.hasPrefix("Etc/") && !id.hasPrefix("SystemV/") ? id : "Etc/Unknown") ?? id.split(separator: "/").last!.replacingOccurrences(of: "_", with: " ") }
    static func gmtName(_ s: Int, short: Bool, _ locale: Locale) -> String {
        let z = locale.held.list("z"), m = (abs(s) + 30) / 60
        let forms = z[2].split(separator: ";").map(String.init), form = s < 0 ? forms[1] : forms[0]
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        var text = form.replacingOccurrences(of: "HH", with: short ? "\(m / 60)" : two(m / 60)).replacingOccurrences(of: "H", with: "\(m / 60)").replacingOccurrences(of: "mm", with: two(m % 60))
        if short, m % 60 == 0 { text = String(form.prefix { $0 != "H" }) + "\(m / 60)" }
        if let digits = locale.held.digits { text = String(decoding: text.utf8.flatMap { $0 >= 48 && $0 <= 57 ? digits[Int($0) - 48] : [$0] }, as: UTF8.self) }
        return z[0].replacingOccurrences(of: "{0}", with: text)
    }
}

open class NSTimeZone: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("a time zone from an archive") }
    open func encode(with c: NSCoder) { unready("a time zone in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    @_foreign("NSTimeZoneNameStyle") public enum NameStyle: Int, Sendable { case standard, shortStandard, daylightSaving, shortDaylightSaving, generic, shortGeneric }
    let held: TimeZone
    init(_ t: TimeZone) { held = t }
    public convenience init?(name: String) { guard let t = TimeZone(identifier: name) else { return nil }; self.init(t) }
    public convenience init?(abbreviation: String) { guard let t = TimeZone(abbreviation: abbreviation) else { return nil }; self.init(t) }
    public convenience init(forSecondsFromGMT s: Int) { self.init(TimeZone(secondsFromGMT: s) ?? .gmt) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open var name: String { held.identifier }
    open var secondsFromGMT: Int { held.secondsFromGMT() }
    open func secondsFromGMT(for d: Date) -> Int { held.secondsFromGMT(for: d) }
    open var abbreviation: String? { held.abbreviation() }
    open var isDaylightSavingTime: Bool { held.isDaylightSavingTime() }
    open var daylightSavingTimeOffset: TimeInterval { held.daylightSavingTimeOffset() }
    open var nextDaylightSavingTimeTransition: Date? { held.nextDaylightSavingTimeTransition }
    open func abbreviation(for d: Date) -> String? { held.abbreviation(for: d) }
    open func isDaylightSavingTime(for d: Date) -> Bool { held.isDaylightSavingTime(for: d) }
    open func daylightSavingTimeOffset(for d: Date) -> TimeInterval { held.daylightSavingTimeOffset(for: d) }
    open func nextDaylightSavingTimeTransition(after d: Date) -> Date? { held.nextDaylightSavingTimeTransition(after: d) }
    open func localizedName(_ s: NameStyle, locale: Locale?) -> String? { held.localizedName(for: s, locale: locale) }
    open func isEqual(to t: TimeZone) -> Bool { held == t }
    open class func resetSystemTimeZone() { Zone.reset() }
    open class var system: TimeZone { TimeZone(identifier: Zone.system.id)! }
    open class var local: TimeZone { .autoupdatingCurrent }
    open class var `default`: TimeZone { get { .current } set { TimeZone.chosen = newValue } }
    open class var knownTimeZoneNames: [String] { TimeZone.knownTimeZoneIdentifiers }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSTimeZone)?.held == held }
    open override var hash: Int { held.hashValue }
    open override var description: String { "\(name) (\(abbreviation ?? "")) offset \(secondsFromGMT)\(isDaylightSavingTime ? " (Daylight)" : "")" }
}
extension TimeZone: ObjectBridged { public func _bridgeToObjectiveC() -> NSTimeZone { NSTimeZone(self) }; public static func from(_ o: NSTimeZone) -> TimeZone? { o.held } }
