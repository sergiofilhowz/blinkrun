let dates = [0.0, 731_337_845.5, 715_000_000, -3e9, 1.2e9, 4e8].map { Date(timeIntervalSinceReferenceDate: $0) }
let names = ["America/New_York","America/Sao_Paulo","Europe/Lisbon","Asia/Kolkata","GMT","UTC","Etc/UTC","Asia/Tokyo","Australia/Lord_Howe","GMT-0330","Europe/London","Europe/Dublin","Asia/Kathmandu","Africa/Cairo","America/Phoenix","PST8PDT","Pacific/Honolulu","America/Los_Angeles","America/Argentina/Buenos_Aires","Asia/Shanghai","US/Pacific","Pacific/Apia","Asia/Tehran","Z","est","EST","GMT+3","Nowhere","","EST5EDT","America/Santiago","Antarctica/Troll"]
for z in names {
    topic = z + " "
    guard let t = TimeZone(identifier: z) else { say("zone", nil); continue }
    say("zone", [t.identifier, "\(t.secondsFromGMT(for: dates[1]))"])
    for d in dates { say("\(d.timeIntervalSinceReferenceDate)", [t.secondsFromGMT(for: d), t.abbreviation(for: d) ?? "nil", t.isDaylightSavingTime(for: d), t.daylightSavingTimeOffset(for: d), t.nextDaylightSavingTimeTransition(after: d).map { "\($0.timeIntervalSinceReferenceDate)" } ?? "nil"] as [Any]) }
    if ["Asia/Kathmandu","Pacific/Apia","Asia/Tehran"].contains(z) { continue }
    for l in ["en_US","pt_BR","en_GB","ja_JP","de_DE"] { say(l, (0..<(l.hasPrefix("en") ? 6 : 4)).map { t.localizedName(for: NSTimeZone.NameStyle(rawValue: $0)!, locale: Locale(identifier: l)) ?? "nil" }) }
}
topic = "made "
for s in [-12600, 0, 90, 3600, -3601, 86399, 99999, 50400, -43200] { say("\(s)", TimeZone(secondsFromGMT: s).map { [$0.identifier, "\($0.secondsFromGMT())", $0.abbreviation() ?? "nil"] }) }
for a in ["PST","GMT+3","XXX","CEST","BRT","JST","UTC","GMT-03:30","pst","EDT","WET","IST"] { say(a, TimeZone(abbreviation: a)?.identifier) }
say("same", [TimeZone(identifier: "UTC") == TimeZone(identifier: "GMT"), TimeZone(secondsFromGMT: 0) == .gmt, TimeZone(secondsFromGMT: 3600) == TimeZone(identifier: "GMT+0100"), TimeZone(identifier: "Etc/UTC") == .gmt])
say("known", [TimeZone.knownTimeZoneIdentifiers.count > 400, TimeZone.knownTimeZoneIdentifiers.contains("America/Sao_Paulo")])
// Every hour or so of some years: where offsets change.
for z in ["America/New_York","Europe/London","America/Sao_Paulo","Australia/Lord_Howe","Asia/Tokyo"] {
    let t = TimeZone(identifier: z)!; var d = Date(timeIntervalSince1970: -2_000_000_000), last = Int.min, all: [String] = []
    while d.timeIntervalSince1970 < 2_300_000_000 { let o = t.secondsFromGMT(for: d); if o != last { all.append("\(Int(d.timeIntervalSince1970)):\(o)"); last = o }; d += 86400 * 3 }
    topic = z + " "; say("changes", [all.count, all.joined(separator: " ").hash == 0 ? 0 : 1]); say("list", all.suffix(140).joined(separator: " "))
}
topic = "coded "
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
say("zone", String(decoding: try! e.encode([TimeZone(identifier: "Asia/Tokyo")!]), as: UTF8.self))
trying("bad") { try JSONDecoder().decode([TimeZone].self, from: Data("[{\"identifier\":\"No/Where\"}]".utf8)) }
trying("good") { try JSONDecoder().decode([TimeZone].self, from: Data("[{\"identifier\":\"Asia/Tokyo\"}]".utf8)).map(\.identifier) }
