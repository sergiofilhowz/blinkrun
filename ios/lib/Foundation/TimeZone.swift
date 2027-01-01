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
    public var description: String { auto ? "autoupdating \(identifier)" : identifier.hasPrefix("GMT") ? "GMT (\(secondsFromGMT()))" : identifier }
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
            // Ireland's summer is its standard time, and its winter the one that is moved.
            if offset < winter.offset { let w = winter; winter = Kind(offset: offset, summer: false, short: second); summer = Kind(offset: w.offset, summer: true, short: first); swap(&start, &end) }
        }
    }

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
        if wide == 8 { rule = Rule(Substring(decoding: file[(names + char + leap * 12 + isstd + isut + 1)...].prefix { $0 != 10 }, as: UTF8.self)) }
        turn()
        // Of what a place did before 1900 a phone knows nothing but the last of it, which is as Apple has it.
    }

    /// Ireland's winter, and the Ramadan of Morocco, may be told as the time that is moved, with less than the standard one. Here, as on a phone, it is always the later clock that is the moved one.
    private func turn() {
        func kind(_ k: Kind, _ summer: Bool) -> UInt8 {
            if let i = kinds.firstIndex(where: { $0.offset == k.offset && $0.summer == summer && $0.short == k.short }) { return UInt8(i) }
            guard kinds.count < 256 else { return 0 }
            kinds.append(Kind(offset: k.offset, summer: summer, short: k.short))
            return UInt8(kinds.count - 1)
        }
        for i in times.indices.dropFirst() {
            let low = kinds[Int(after[i])], high = kinds[Int(after[i - 1])]
            guard low.summer, low.offset < high.offset else { continue }
            after[i] = kind(low, false)
            // One that lasted for years was no summer.
            if !high.summer, times[i] - times[i - 1] < 366 * 86400 { after[i - 1] = kind(high, true) }
        }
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
    static let folders = ["/usr/share/zoneinfo/", "/usr/share/lib/zoneinfo/", "/usr/lib/zoneinfo/"]
    static func of(_ id: String) -> Zone? {
        if let z = known[id] { return z }
        var made: Zone?
        if id == "GMT" || id == "UTC" { made = fixed(0) } else if !id.isEmpty, id.utf8.allSatisfy({ URLParts.allowed($0, 16) || $0 == 95 || $0 == 47 }), !id.contains("..") {
            read: for name in [id, links[id], linked(id)] { for f in folders { if let name, let bytes = Files.read(f + name), let z = Zone(id: id, file: bytes) { made = z; break read } } }
            if made == nil, let said = builtin(links[id] ?? id), let rule = Rule(said) { made = Zone(id: id, kind: rule.winter); made!.rule = rule }
        }
        guard let z = made ?? (id.hasPrefix("GMT") ? offset(id) : nil) else { return nil }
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
    /// What another name is for, by the list that comes with the files: they may be without the old names themselves.
    private static func linked(_ id: String) -> String? {
        for f in folders {
            guard let b = Files.read(f + "tzdata.zi") else { continue }
            let end = Array((" " + id).utf8)
            for line in b.split(separator: 10) where line.first == 76 && line.count > end.count + 2 && line.suffix(end.count).elementsEqual(end) { return String(decoding: line.dropFirst(2).dropLast(end.count), as: UTF8.self) }
        }
        return nil
    }
    static func reset() { found = nil }
    nonisolated(unsafe) private static var found: Zone?
    static var system: Zone {
        if let found { return found }
        var z: Zone?
        if let tz = ProcessInfo.processInfo.environment["TZ"], !tz.isEmpty {
            let name = tz.hasPrefix(":") ? String(tz.dropFirst()) : tz
            z = of(folders.first { name.hasPrefix($0) }.map { String(name.dropFirst($0.count)) } ?? name)
        }
        if z == nil {
            let real = Paths.real("/etc/localtime")
            if let r = real.range(of: "zoneinfo/", options: [.literal, .backwards]) { z = of(String(real[r.upperBound...])) }
        }
        found = z ?? fixed(0)
        return found!
    }
    static var version: String {
        for f in folders { if let b = Files.read(f + "tzdata.zi") { return String(decoding: b.prefix { $0 != 10 }.dropFirst("# version ".utf8.count), as: UTF8.self) } }
        return "2026a"
    }
    static let all: [String] = {
        for f in folders {
            guard let b = Files.read(f + "tzdata.zi") else { continue }
            var out: [String] = []
            for line in b.split(separator: 10) where line.first == 90 || line.first == 76 {
                let words = line.split(separator: 32), name = String(decoding: words[line.first == 90 ? 1 : 2], as: UTF8.self)
                if let slash = name.firstIndex(of: "/"), !["Etc", "SystemV", "US", "Canada", "Brazil", "Chile", "Mexico"].contains(name[..<slash]) { out.append(name) }
            }
            return (out + ["GMT"]).sorted()
        }
        return rules.split(separator: "\n").flatMap { $0.split(separator: " ").dropFirst().map(String.init) }.sorted()
    }()

    // MARK: Without the system's files

    private static func builtin(_ id: String) -> Substring? { rules.split(separator: "\n").first { $0.split(separator: " ").dropFirst().contains { $0 == id } }?.prefix { $0 != " " } }
    /// The rule of now for the places that most people are in.
    private static let rules = """
        EST5EDT,M3.2.0,M11.1.0 America/New_York America/Detroit America/Toronto
        EST5 America/Panama America/Jamaica America/Cancun
        CST6CDT,M3.2.0,M11.1.0 America/Chicago America/Winnipeg
        CST6 America/Mexico_City America/Costa_Rica America/Guatemala America/El_Salvador America/Managua America/Regina
        MST7MDT,M3.2.0,M11.1.0 America/Denver America/Edmonton
        MST7 America/Phoenix America/Hermosillo
        PST8PDT,M3.2.0,M11.1.0 America/Los_Angeles America/Vancouver America/Tijuana
        AKST9AKDT,M3.2.0,M11.1.0 America/Anchorage America/Juneau
        HST10 Pacific/Honolulu
        AST4ADT,M3.2.0,M11.1.0 America/Halifax Atlantic/Bermuda
        AST4 America/Puerto_Rico America/Santo_Domingo
        NST3:30NDT,M3.2.0,M11.1.0 America/St_Johns
        <-02>2 America/Noronha Atlantic/South_Georgia
        <-03>3 America/Sao_Paulo America/Bahia America/Fortaleza America/Recife America/Belem America/Maceio America/Araguaina America/Argentina/Buenos_Aires America/Buenos_Aires America/Montevideo America/Asuncion
        <-04>4 America/Manaus America/Cuiaba America/Campo_Grande America/Porto_Velho America/Boa_Vista America/La_Paz America/Caracas
        <-04>4<-03>,M9.1.6/24,M4.1.6/24 America/Santiago
        <-05>5 America/Bogota America/Lima America/Guayaquil America/Rio_Branco
        GMT0BST,M3.5.0/1,M10.5.0 Europe/London Europe/Belfast
        IST-1GMT0,M10.5.0,M3.5.0/1 Europe/Dublin
        WET0WEST,M3.5.0/1,M10.5.0 Europe/Lisbon Atlantic/Canary Atlantic/Madeira
        <-01>1<+00>,M3.5.0/0,M10.5.0/1 Atlantic/Azores
        CET-1CEST,M3.5.0,M10.5.0/3 Europe/Paris Europe/Berlin Europe/Madrid Europe/Rome Europe/Amsterdam Europe/Brussels Europe/Vienna Europe/Zurich Europe/Stockholm Europe/Oslo Europe/Copenhagen Europe/Warsaw Europe/Prague Europe/Budapest Europe/Belgrade Europe/Zagreb Europe/Ljubljana Europe/Luxembourg Europe/Monaco Europe/Malta
        EET-2EEST,M3.5.0/3,M10.5.0/4 Europe/Athens Europe/Helsinki Europe/Kiev Europe/Kyiv Europe/Bucharest Europe/Sofia Europe/Riga Europe/Tallinn Europe/Vilnius Asia/Nicosia
        EET-2 Africa/Tripoli Europe/Kaliningrad
        EET-2EEST,M4.5.5/0,M10.5.4/24 Africa/Cairo
        MSK-3 Europe/Moscow Europe/Minsk Europe/Simferopol
        <+03>-3 Europe/Istanbul Asia/Riyadh Asia/Baghdad Asia/Kuwait Asia/Qatar
        IST-2IDT,M3.4.4/26,M10.5.0 Asia/Jerusalem Asia/Tel_Aviv
        <+0330>-3:30 Asia/Tehran
        <+04>-4 Asia/Dubai Asia/Muscat Asia/Baku Asia/Tbilisi Asia/Yerevan
        <+0430>-4:30 Asia/Kabul
        PKT-5 Asia/Karachi
        <+05>-5 Asia/Tashkent Asia/Almaty Asia/Yekaterinburg
        IST-5:30 Asia/Kolkata Asia/Calcutta
        <+0530>-5:30 Asia/Colombo
        <+0545>-5:45 Asia/Kathmandu Asia/Katmandu
        <+06>-6 Asia/Dhaka
        <+0630>-6:30 Asia/Yangon Asia/Rangoon
        <+07>-7 Asia/Bangkok Asia/Ho_Chi_Minh Asia/Saigon Asia/Novosibirsk
        WIB-7 Asia/Jakarta
        CST-8 Asia/Shanghai Asia/Taipei Asia/Macau
        HKT-8 Asia/Hong_Kong
        PST-8 Asia/Manila
        <+08>-8 Asia/Singapore Asia/Kuala_Lumpur
        AWST-8 Australia/Perth
        JST-9 Asia/Tokyo
        KST-9 Asia/Seoul
        ACST-9:30 Australia/Darwin
        ACST-9:30ACDT,M10.1.0,M4.1.0/3 Australia/Adelaide Australia/Broken_Hill
        AEST-10 Australia/Brisbane Australia/Lindeman
        AEST-10AEDT,M10.1.0,M4.1.0/3 Australia/Sydney Australia/Melbourne Australia/Hobart Australia/Canberra
        <+1030>-10:30<+11>-11,M10.1.0,M4.1.0 Australia/Lord_Howe
        <+10>-10 Asia/Vladivostok
        NZST-12NZDT,M9.5.0,M4.1.0/3 Pacific/Auckland Antarctica/McMurdo
        <+1245>-12:45<+1345>,M9.5.0/2:45,M4.1.0/3:45 Pacific/Chatham
        <+12>-12 Pacific/Fiji
        <+13>-13 Pacific/Tongatapu Pacific/Apia
        <+14>-14 Pacific/Kiritimati
        SAST-2 Africa/Johannesburg
        CAT-2 Africa/Harare Africa/Maputo
        WAT-1 Africa/Lagos Africa/Luanda
        EAT-3 Africa/Nairobi Africa/Addis_Ababa
        GMT0 Africa/Abidjan Africa/Accra Africa/Dakar Atlantic/Reykjavik
        CET-1 Africa/Algiers Africa/Tunis
        <+01>-1 Africa/Casablanca
        UTC0 Etc/UTC Etc/GMT Etc/UCT Zulu
        """

    // MARK: What they are called

    private lazy var meta: String? = id == "GMT" ? "GMT" : LocaleTables.metas.split(separator: "\n").first { $0.drop { $0 != "=" }.dropFirst().split(separator: "|").contains { $0 == id || $0 == Zone.old[id] ?? "" || $0 == Zone.links[id] ?? "" } }.map { String($0.prefix { $0 != "=" }) }
    /// What it went by then, when that was another.
    private func meta(_ t: Int) -> String? {
        for (name, end) in formers where (t + 978_307_200) / 60 < end { return name.isEmpty ? nil : name }
        return meta
    }
    private lazy var formers: [(String, Int)] = {
        guard let at = LocaleTables.formers.range(of: "|\(Zone.old[id] ?? id)~", options: .literal) else { return [] }
        return LocaleTables.formers[at.upperBound...].prefix { $0 != "|" }.split(separator: ",").map { let p = $0.split(separator: "<", omittingEmptySubsequences: false); return (String(p[0]), Int(p[1])!) }
    }()
    /// CLDR has some places by the name that they had first.
    private static let old: [String: String] = ["Asia/Kolkata": "Asia/Calcutta", "Asia/Ho_Chi_Minh": "Asia/Saigon", "Asia/Kathmandu": "Asia/Katmandu", "Europe/Kyiv": "Europe/Kiev", "Asia/Yangon": "Asia/Rangoon", "America/Argentina/Buenos_Aires": "America/Buenos_Aires"]
    /// Other names of a place, that not every machine has a file for.
    private static let links: [String: String] = Dictionary(uniqueKeysWithValues: """
        US/Eastern America/New_York,US/Central America/Chicago,US/Mountain America/Denver,US/Pacific America/Los_Angeles,US/Alaska America/Anchorage,US/Hawaii Pacific/Honolulu,US/Arizona America/Phoenix,US/Michigan America/Detroit,\
        EST America/Panama,MST America/Phoenix,HST Pacific/Honolulu,Canada/Eastern America/Toronto,Canada/Pacific America/Vancouver,Canada/Atlantic America/Halifax,Brazil/East America/Sao_Paulo,Brazil/West America/Manaus,\
        GB Europe/London,Eire Europe/Dublin,Portugal Europe/Lisbon,Poland Europe/Warsaw,Turkey Europe/Istanbul,Israel Asia/Jerusalem,Iran Asia/Tehran,Egypt Africa/Cairo,Japan Asia/Tokyo,ROK Asia/Seoul,PRC Asia/Shanghai,\
        ROC Asia/Taipei,Hongkong Asia/Hong_Kong,Singapore Asia/Singapore,NZ Pacific/Auckland,Cuba America/Havana,Jamaica America/Jamaica,Iceland Atlantic/Reykjavik,Zulu Etc/UTC,Universal Etc/UTC,Greenwich Etc/GMT,\
        Asia/Calcutta Asia/Kolkata,Asia/Saigon Asia/Ho_Chi_Minh,Asia/Katmandu Asia/Kathmandu,Asia/Rangoon Asia/Yangon,Europe/Kiev Europe/Kyiv,America/Buenos_Aires America/Argentina/Buenos_Aires,America/Godthab America/Nuuk
        """.split(separator: ",").map { let p = $0.split(separator: " "); return (String(p[0]), String(p[1])) })

    func name(_ t: Int, short: Bool, generic: Bool, _ locale: Locale, summer wanted: Bool? = nil, place: Bool = false) -> String {
        let now = at(t), summer = wanted ?? now.summer
        let own = ["Etc/UTC": 0, "Europe/London": 1, "Europe/Dublin": 2][id]
        if own == 0, !summer, !generic { return short ? "UTC" : locale.held.list("zOwn")[0] }
        // Where the clock doesn't change within half a year, what it always shows is its name.
        let still = (next(t - 15_897_600) ?? .max) > t + 15_897_600
        if own ?? 0 > 0 {
            // `BST` is the only short one of the two.
            if summer, !(short && own == 2), let name = locale.held.find("zOwn")?[short ? 3 : own!], !name.isEmpty { return name }
        } else if id == "Pacific/Honolulu", short || summer {
            if short, !summer, ["en_US", "en"].contains(locale.held.identifier.prefix { $0 != "@" }) { return "HST" }
        } else if !place, let meta = meta(t), let all = locale.held.find("z" + meta) {
            let from = short ? 3 : 0
            if generic, still, !all[from + 1].isEmpty { return all[from + 1] }
            let one = all[from + (generic ? 0 : summer ? 2 : 1)]
            if !one.isEmpty { return one }
        } else if !short, meta == nil, id.contains("/"), !id.hasPrefix("Etc/") { unready("what \(id)'s time is called: it isn't among those in LocaleTables.swift") }
        if generic, let id = Zone.links[id] ?? (id.contains("/") ? id : nil), !id.hasPrefix("Etc/") { return Zone.place(id, locale) }
        var offset = now.offset
        if summer != now.summer, let n = next(t) { offset = at(n).offset }
        return Zone.gmtName(offset, short: short, locale)
    }
    /// By its country when that has no other, or else by its city.
    private static func place(_ id: String, _ locale: Locale) -> String {
        var name: String?
        if let at = LocaleTables.sole.range(of: "|" + (Zone.old[id] ?? id) + "~", options: .literal) ?? LocaleTables.sole.range(of: "|" + id + "~", options: .literal) { name = locale.held.name("Nr", String(LocaleTables.sole[at.upperBound...].prefix(2))) }
        if name == nil {
            guard locale.languageCode ?? "en" == "en" else { unready("what \(locale.identifier) calls \(id)") }
            name = ["America/Sao_Paulo": "São Paulo", "Australia/Lord_Howe": "Lord Howe Island", "Antarctica/Troll": "Troll Station"][id] ?? id.split(separator: "/").last!.replacingOccurrences(of: "_", with: " ")
        }
        return locale.held.list("z")[3].replacingOccurrences(of: "{0}", with: name!)
    }
    static func gmtName(_ s: Int, short: Bool, _ locale: Locale) -> String {
        let z = locale.held.list("z"), m = (abs(s) + 30) / 60
        let forms = z[2].split(separator: ";").map(String.init), form = s < 0 ? forms[1] : forms[0]
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        var text = form.replacingOccurrences(of: "HH", with: short ? "\(m / 60)" : two(m / 60)).replacingOccurrences(of: "H", with: "\(m / 60)").replacingOccurrences(of: "mm", with: two(m % 60))
        if short, m % 60 == 0 { text = String(form.prefix { $0 != "H" }) + "\(m / 60)" }
        return z[0].replacingOccurrences(of: "{0}", with: text)
    }
}

open class NSTimeZone: NSObject, NSCopying, @unchecked Sendable {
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
    open class func resetSystemTimeZone() { Zone.reset() }
    open class var system: TimeZone { TimeZone(identifier: Zone.system.id)! }
    open class var local: TimeZone { .autoupdatingCurrent }
    open class var `default`: TimeZone { get { .current } set { TimeZone.chosen = newValue } }
    open class var knownTimeZoneNames: [String] { TimeZone.knownTimeZoneIdentifiers }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSTimeZone)?.held == held }
    open override var hash: Int { held.hashValue }
    open override var description: String { held.description }
}
extension TimeZone: ObjectBridged { public func _bridgeToObjectiveC() -> NSTimeZone { NSTimeZone(self) }; public static func from(_ o: NSTimeZone) -> TimeZone? { o.held } }
