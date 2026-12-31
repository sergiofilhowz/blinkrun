// Lengths of time in words, by DateComponentsFormatter.
let us = Locale(identifier: "en_US")
var home = Calendar(identifier: .gregorian); home.timeZone = TimeZone(identifier: "UTC")!; home.locale = us
let all: [(String, NSCalendar.Unit)] = [("hms", [.hour, .minute, .second]), ("ms", [.minute, .second]), ("dh", [.day, .hour]), ("ymd", [.year, .month, .day]), ("all", [.year, .month, .weekOfMonth, .day, .hour, .minute, .second]), ("h", [.hour]), ("none", []), ("s", [.second]), ("wd", [.weekOfMonth, .day])]
let styles: [(String, DateComponentsFormatter.UnitsStyle)] = [("positional", .positional), ("abbreviated", .abbreviated), ("short", .short), ("full", .full), ("spellOut", .spellOut), ("brief", .brief)]
let spans: [TimeInterval] = [0, 1, 59, 60, 61, 3599, 3600, 3661, 5400, 86399, 86400, 90061, 604800, 2_592_000, 31_536_000, 34_300_861, 0.4, 0.6, 1.5, -61, -3661, 119.9]
func shown(_ f: DateComponentsFormatter, _ t: TimeInterval) -> String { f.string(from: t) ?? "nil" }
let plain = DateComponentsFormatter()
say("defaults", ["\(plain.unitsStyle.rawValue)", "\(plain.allowedUnits.rawValue)", "\(plain.maximumUnitCount)", "\(plain.zeroFormattingBehavior.rawValue)", "\(plain.allowsFractionalUnits)", "\(plain.collapsesLargestUnit)", "\(plain.includesApproximationPhrase)", "\(plain.includesTimeRemainingPhrase)", "\(plain.referenceDate == nil)", "\(plain.formattingContext.rawValue)"])
say("raw values", styles.map { $0.1.rawValue }); say("zeros", [DateComponentsFormatter.ZeroFormattingBehavior.default, .dropLeading, .dropMiddle, .dropTrailing, .dropAll, .pad].map { $0.rawValue })
for t in spans { say("plain \(t)", shown(plain, t)) }
for (sn, s) in styles {
    // Numbers in a row with one left out would mislead, and Apple stops there.
    let whole = s == .positional
    for (un, u) in all where !whole || un != "ymd" { let f = DateComponentsFormatter(); f.calendar = home; f.unitsStyle = s; f.allowedUnits = u; say("\(sn) \(un)", spans.map { shown(f, $0) }) }
    for n in 1...3 { let f = DateComponentsFormatter(); f.calendar = home; f.unitsStyle = s; f.allowedUnits = [.day, .hour, .minute, .second]; f.maximumUnitCount = n; say("\(sn) most \(n)", spans.map { shown(f, $0) }) }
    for (zn, z) in [("default", DateComponentsFormatter.ZeroFormattingBehavior.default), ("leading", .dropLeading), ("middle", .dropMiddle), ("trailing", .dropTrailing), ("drop", .dropAll), ("pad", .pad), ("none", []), ("both", [.dropLeading, .dropTrailing]), ("padAnd", [.pad, .dropLeading])] {
        let f = DateComponentsFormatter(); f.calendar = home; f.unitsStyle = s; f.allowedUnits = [.day, .hour, .minute, .second]; f.zeroFormattingBehavior = z
        say("\(sn) zeros \(zn)", [0, 5, 60, 3600, 3605, 86400, 90000, 86405, 90061].map { shown(f, $0) })
    }
    let f = DateComponentsFormatter(); f.calendar = home; f.unitsStyle = s; f.allowedUnits = [.hour, .minute]
    f.includesApproximationPhrase = true; say("\(sn) about", spans.map { shown(f, $0) })
    f.includesTimeRemainingPhrase = true; say("\(sn) about remaining", spans.map { shown(f, $0) })
    f.includesApproximationPhrase = false; say("\(sn) remaining", spans.map { shown(f, $0) })
    f.includesTimeRemainingPhrase = false; f.collapsesLargestUnit = true; say("\(sn) collapsed", [59, 61, 3599, 3600, 3660, 5400, 7199, 7200, 7260, 86400].map { shown(f, $0) })
    f.collapsesLargestUnit = false; f.allowsFractionalUnits = true; f.allowedUnits = [.hour]; say("\(sn) fractions", [1800, 5400, 3600, 4000, 9000].map { shown(f, $0) })
    f.allowsFractionalUnits = false; f.allowedUnits = whole ? [.year, .month, .weekOfMonth, .day, .hour, .minute, .second] : [.year, .month, .day, .hour, .minute, .second]
    say("\(sn) from components", [DateComponents(hour: 1, minute: 2), DateComponents(day: 3, hour: 25), DateComponents(minute: 90), DateComponents(year: 1, month: 14), DateComponents(second: 0), DateComponents(), DateComponents(hour: -1), DateComponents(weekOfMonth: 2)].map { f.string(from: $0) ?? "nil" })
    let a = Date(timeIntervalSince1970: 1_709_164_800), later: [TimeInterval] = [0, 1, 172_800, 2_678_400, 31_626_061, -86400]; say("\(sn) between", later.map { f.string(from: a, to: a + $0) ?? "nil" })
    f.referenceDate = a; f.allowedUnits = whole ? [.day] : [.month, .day]; say("\(sn) reference", [2_419_200, 2_505_600, 5_184_000, 31_536_000].map { shown(f, $0) })
    say("\(sn) once", DateComponentsFormatter.localizedString(from: DateComponents(day: 1, hour: 2, minute: 3), unitsStyle: s) ?? "nil")
}
for id in ["pt_BR", "de_DE", "fr_FR", "es_ES", "ja_JP", "en_GB", "it_IT", "ru_RU", "zh_CN", "ko_KR", "nl_NL", "pl_PL", "sv_SE"] {
    var c = home; c.locale = Locale(identifier: id)
    for (sn, s) in styles where sn != "spellOut" {
        let f = DateComponentsFormatter(); f.calendar = c; f.unitsStyle = s; f.allowedUnits = s == .positional ? [.day, .hour, .minute, .second] : [.year, .month, .day, .hour, .minute, .second]
        say("\(id) \(sn)", [0, 1, 61, 3661, 7322, 90061, 34_300_861].map { shown(f, $0) })
        f.allowedUnits = s == .positional ? [.hour, .minute] : [.weekOfMonth, .hour]; f.includesTimeRemainingPhrase = true; say("\(id) \(sn) remaining", [3600, 7200, 612_000].map { shown(f, $0) })
        f.includesTimeRemainingPhrase = false; f.includesApproximationPhrase = true; say("\(id) \(sn) about", [3600, 7200, 612_000].map { shown(f, $0) })
    }
}
say("for", [plain.string(for: 61.0) ?? "nil", plain.string(for: DateComponents(minute: 2)) ?? "nil", plain.string(for: "x") ?? "nil", plain.string(for: NSNumber(value: 5)) ?? "nil", plain.string(for: nil) ?? "nil"])
do { let f = DateComponentsFormatter(); f.calendar = home; f.allowedUnits = [.hour, .minute]; say("changed", [f.string(from: 100) ?? "nil"]); f.allowedUnits = [.day]; say("changed again", [f.string(from: 100) ?? "nil"]) }
